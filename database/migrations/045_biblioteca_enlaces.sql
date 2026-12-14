-- 045: la biblioteca guarda solo enlaces. Retira los PDF de Storage que agregó la 044, por espacio.
BEGIN;

DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM privado.especialidad_materiales WHERE enlace IS NULL) THEN
  RAISE EXCEPTION 'Hay materiales con PDF en Supabase. Cámbialos por un enlace antes de aplicar 045. No se modificó nada.';
 END IF;
END $$;

DROP POLICY IF EXISTS material_leer ON storage.objects;
DROP POLICY IF EXISTS material_subir ON storage.objects;
DROP POLICY IF EXISTS material_limpiar ON storage.objects;
-- Cambian el tipo devuelto: hay que reemplazarlas.
DROP FUNCTION IF EXISTS public.admin_material(uuid,jsonb);
DROP FUNCTION IF EXISTS public.admin_quitar_material(uuid);
DROP FUNCTION IF EXISTS privado.ve_archivo_material(text);
DROP FUNCTION IF EXISTS privado.archivo_material_libre(text);
ALTER TABLE privado.especialidad_materiales DROP COLUMN IF EXISTS archivo,DROP COLUMN IF EXISTS tamano,ALTER COLUMN enlace SET NOT NULL;

CREATE OR REPLACE FUNCTION public.materiales_especialidades(p_especialidad uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',m.id,'id_especialidad',m.id_especialidad,'especialidad',e.nombre,'titulo',m.titulo,'audiencia',m.audiencia,'enlace',m.enlace) ORDER BY e.nombre,m.titulo),'[]'::jsonb)
  FROM privado.especialidad_materiales m JOIN public.especialidades e USING(id_especialidad)
  WHERE (p_especialidad IS NULL OR m.id_especialidad=p_especialidad) AND privado.ve_material(m.id_especialidad,m.audiencia));
END $$;

-- El identificador lo pone la página: un reintento no duplica. «editar» evita revivir uno que ya se quitó.
CREATE OR REPLACE FUNCTION public.admin_material(p_id uuid,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE existe boolean; v_titulo text:=btrim(coalesce(p_datos->>'titulo','')); v_audiencia text:=p_datos->>'audiencia';
 v_enlace text:=btrim(coalesce(p_datos->>'enlace','')); v_especialidad uuid:=(p_datos->>'id_especialidad')::uuid; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 IF length(v_titulo) NOT BETWEEN 2 AND 120 THEN RAISE EXCEPTION 'Escribe el título del material.' USING ERRCODE='22023';END IF;
 IF v_audiencia IS NULL OR v_audiencia NOT IN ('alumnos','club') THEN RAISE EXCEPTION 'Elige quién puede verlo.' USING ERRCODE='22023';END IF;
 IF length(v_enlace)>500 OR v_enlace !~ '^https://[^[:space:]/]+\.[^[:space:]]+$' THEN RAISE EXCEPTION 'El enlace debe empezar con https://' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,44));
 SELECT true INTO existe FROM privado.especialidad_materiales WHERE id=p_id FOR UPDATE;
 IF existe THEN UPDATE privado.especialidad_materiales SET titulo=v_titulo,audiencia=v_audiencia,enlace=v_enlace WHERE id=p_id;RETURN;END IF;
 IF coalesce((p_datos->>'editar')::boolean,false) THEN RAISE EXCEPTION 'Ese material ya no existe.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.especialidades WHERE id_especialidad=v_especialidad) THEN RAISE EXCEPTION 'Elige la especialidad.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.especialidad_materiales(id,id_especialidad,titulo,audiencia,enlace,creado_por) VALUES(p_id,v_especialidad,v_titulo,v_audiencia,v_enlace,privado.mi_id());
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_agregar',v_especialidad,jsonb_build_object('material',v_titulo));
END $$;

CREATE OR REPLACE FUNCTION public.admin_quitar_material(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE previo privado.especialidad_materiales%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.especialidad_materiales WHERE id=p_id RETURNING * INTO previo;
 IF previo.id IS NULL THEN RETURN;END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_quitar',previo.id_especialidad,jsonb_build_object('material',previo.titulo,'enlace',previo.enlace));
END $$;

REVOKE ALL ON FUNCTION public.materiales_especialidades(uuid),public.admin_material(uuid,jsonb),public.admin_quitar_material(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.materiales_especialidades(uuid),public.admin_material(uuid,jsonb),public.admin_quitar_material(uuid) TO authenticated;

-- Supabase puede impedir borrar buckets por SQL. Sin políticas nadie lo usa; se elimina desde Storage.
DO $$ BEGIN
 DELETE FROM storage.buckets WHERE id='especialidades-materiales';
EXCEPTION WHEN OTHERS THEN
 RAISE NOTICE 'Borra el bucket vacío especialidades-materiales desde Storage.';
END $$;

INSERT INTO privado.migraciones(version) VALUES('045_biblioteca_enlaces') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
