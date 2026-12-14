-- 044: biblioteca de materiales por especialidad (PDF privado o enlace).
-- Directiva agrega y quita. Directiva y consejeros consultan todo; los demás, lo marcado para
-- todo el club y lo de las especialidades que llevan o ya tienen.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.especialidad_materiales(id uuid PRIMARY KEY,id_especialidad uuid NOT NULL REFERENCES public.especialidades(id_especialidad),
 titulo varchar(120) NOT NULL,audiencia text NOT NULL DEFAULT 'alumnos' CHECK(audiencia IN ('alumnos','club')),
 archivo text UNIQUE,tamano bigint,enlace varchar(500),creado_en timestamptz NOT NULL DEFAULT now(),creado_por uuid,
 CHECK((archivo IS NULL)<>(enlace IS NULL)));
CREATE INDEX IF NOT EXISTS especialidad_materiales_especialidad ON privado.especialidad_materiales(id_especialidad);
ALTER TABLE privado.especialidad_materiales ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.especialidad_materiales FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.ve_material(p_especialidad uuid,p_audiencia text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.usuarios u WHERE u.id_usuario=privado.mi_id() AND u.es_activo AND (u.rol IN ('directiva','consejero') OR p_audiencia='club'
  OR EXISTS(SELECT 1 FROM public.conquistador_especialidades x WHERE x.id_especialidad=p_especialidad AND x.id_usuario=u.id_usuario)
  OR EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN privado.especialidad_alumnos a ON a.id_curso=c.id WHERE c.id_especialidad=p_especialidad AND c.estado IN ('abierto','propuesto') AND a.id_usuario=u.id_usuario)));
$$;
-- La usa la política de Storage: el archivo se autoriza igual que su ficha.
CREATE OR REPLACE FUNCTION privado.ve_archivo_material(p_archivo text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT privado.es_directiva() OR EXISTS(SELECT 1 FROM privado.especialidad_materiales m WHERE m.archivo=p_archivo AND privado.ve_material(m.id_especialidad,m.audiencia));
$$;
CREATE OR REPLACE FUNCTION privado.archivo_material_libre(p_archivo text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT privado.es_directiva() AND NOT EXISTS(SELECT 1 FROM privado.especialidad_materiales m WHERE m.archivo=p_archivo);
$$;

CREATE OR REPLACE FUNCTION public.materiales_especialidades(p_especialidad uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',m.id,'id_especialidad',m.id_especialidad,'especialidad',e.nombre,'titulo',m.titulo,'audiencia',m.audiencia,'archivo',m.archivo,'tamano',m.tamano,'enlace',m.enlace) ORDER BY e.nombre,m.titulo),'[]'::jsonb)
  FROM privado.especialidad_materiales m JOIN public.especialidades e USING(id_especialidad)
  WHERE (p_especialidad IS NULL OR m.id_especialidad=p_especialidad) AND privado.ve_material(m.id_especialidad,m.audiencia));
END $$;

-- Crea o cambia título y audiencia. El archivo o enlace no se reemplaza: se quita y se agrega otro.
-- Devuelve el archivo que quedó guardado, para que un reintento borre la copia sobrante.
CREATE OR REPLACE FUNCTION public.admin_material(p_id uuid,p_datos jsonb) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE previo privado.especialidad_materiales%ROWTYPE; v_titulo text:=btrim(coalesce(p_datos->>'titulo','')); v_audiencia text:=p_datos->>'audiencia';
 v_archivo text:=nullif(p_datos->>'archivo',''); v_enlace text:=nullif(btrim(p_datos->>'enlace'),''); v_especialidad uuid:=(p_datos->>'id_especialidad')::uuid; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 IF length(v_titulo) NOT BETWEEN 2 AND 120 THEN RAISE EXCEPTION 'Escribe el título del material.' USING ERRCODE='22023';END IF;
 IF v_audiencia IS NULL OR v_audiencia NOT IN ('alumnos','club') THEN RAISE EXCEPTION 'Elige quién puede verlo.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,44));
 SELECT * INTO previo FROM privado.especialidad_materiales WHERE id=p_id FOR UPDATE;
 IF previo.id IS NOT NULL THEN
  UPDATE privado.especialidad_materiales SET titulo=v_titulo,audiencia=v_audiencia WHERE id=p_id;
  RETURN previo.archivo;
 END IF;
 IF coalesce((p_datos->>'editar')::boolean,false) THEN RAISE EXCEPTION 'Ese material ya no existe.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.especialidades WHERE id_especialidad=v_especialidad) THEN RAISE EXCEPTION 'Elige la especialidad.' USING ERRCODE='22023';END IF;
 IF (v_archivo IS NULL)=(v_enlace IS NULL) THEN RAISE EXCEPTION 'Agrega un PDF o un enlace.' USING ERRCODE='22023';END IF;
 IF v_enlace IS NOT NULL AND (length(v_enlace)>500 OR v_enlace !~ '^https://[^[:space:]/]+\.[^[:space:]]+$') THEN RAISE EXCEPTION 'El enlace debe empezar con https://' USING ERRCODE='22023';END IF;
 IF v_archivo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM storage.objects WHERE bucket_id='especialidades-materiales' AND name=v_archivo) THEN RAISE EXCEPTION 'El archivo no terminó de subirse.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.especialidad_materiales(id,id_especialidad,titulo,audiencia,archivo,tamano,enlace,creado_por) VALUES(p_id,v_especialidad,v_titulo,v_audiencia,v_archivo,CASE WHEN v_archivo IS NOT NULL THEN (p_datos->>'tamano')::bigint END,v_enlace,privado.mi_id());
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_agregar',v_especialidad,jsonb_build_object('material',v_titulo));
 RETURN v_archivo;
END $$;

-- Primero se quita la ficha y después la página borra el archivo: así nunca queda un título sin archivo.
CREATE OR REPLACE FUNCTION public.admin_quitar_material(p_id uuid) RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE previo privado.especialidad_materiales%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.especialidad_materiales WHERE id=p_id RETURNING * INTO previo;
 IF previo.id IS NOT NULL THEN INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_quitar',previo.id_especialidad,jsonb_build_object('material',previo.titulo));END IF;
 RETURN previo.archivo;
END $$;

INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES('especialidades-materiales','especialidades-materiales',false,20971520,ARRAY['application/pdf'])
 ON CONFLICT(id) DO UPDATE SET public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
DROP POLICY IF EXISTS material_leer ON storage.objects;
CREATE POLICY material_leer ON storage.objects FOR SELECT TO authenticated USING(bucket_id='especialidades-materiales' AND privado.ve_archivo_material(name));
DROP POLICY IF EXISTS material_subir ON storage.objects;
CREATE POLICY material_subir ON storage.objects FOR INSERT TO authenticated WITH CHECK(bucket_id='especialidades-materiales' AND name ~ '^[0-9a-f-]{36}\.pdf$' AND privado.es_directiva());
DROP POLICY IF EXISTS material_limpiar ON storage.objects;
CREATE POLICY material_limpiar ON storage.objects FOR DELETE TO authenticated USING(bucket_id='especialidades-materiales' AND privado.archivo_material_libre(name));

REVOKE ALL ON FUNCTION privado.ve_material(uuid,text),privado.ve_archivo_material(text),privado.archivo_material_libre(text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION privado.ve_archivo_material(text),privado.archivo_material_libre(text) TO authenticated;
REVOKE ALL ON FUNCTION public.materiales_especialidades(uuid),public.admin_material(uuid,jsonb),public.admin_quitar_material(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.materiales_especialidades(uuid),public.admin_material(uuid,jsonb),public.admin_quitar_material(uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('044_biblioteca') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
