-- 042: catálogo de especialidades y otorgamiento de insignias.
-- Solo Directiva edita el catálogo, otorga y quita. Todo integrante con cuenta consulta.
-- Una insignia no da puntos en la competencia.
BEGIN;

ALTER TABLE public.especialidades ALTER COLUMN url_imagen DROP NOT NULL,
 ADD COLUMN IF NOT EXISTS categoria varchar(60),ADD COLUMN IF NOT EXISTS es_activa boolean NOT NULL DEFAULT true,ADD COLUMN IF NOT EXISTS version bigint NOT NULL DEFAULT 1;
-- instructor es un nombre y no una cuenta: puede impartirla alguien ajeno al club.
ALTER TABLE public.conquistador_especialidades ADD COLUMN IF NOT EXISTS instructor varchar(150),
 ADD COLUMN IF NOT EXISTS otorgada_por uuid,ADD COLUMN IF NOT EXISTS otorgada_en timestamptz;

-- Guarda los nombres del momento: el registro se entiende aunque cambie el perfil o el catálogo.
CREATE TABLE IF NOT EXISTS privado.especialidades_historial(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),fecha timestamptz NOT NULL DEFAULT now(),
 autor uuid,accion text NOT NULL,id_especialidad uuid NOT NULL,id_usuario uuid,datos jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX IF NOT EXISTS especialidades_historial_consulta ON privado.especialidades_historial(id_especialidad,fecha DESC);
ALTER TABLE privado.especialidades_historial ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.especialidades_historial FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.nombre_de(p_usuario uuid) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT btrim(u.nombres||' '||u.apellido) FROM public.usuarios u WHERE u.id_usuario=p_usuario;
$$;

CREATE OR REPLACE FUNCTION public.especialidades_catalogo() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=privado.es_directiva(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',e.id_especialidad,'nombre',e.nombre,'categoria',e.categoria,'url_imagen',e.url_imagen,
  'es_activa',e.es_activa,'version',e.version,'mia',m.fecha_obtencion,
  'total',(SELECT count(*) FROM public.conquistador_especialidades t JOIN public.usuarios u USING(id_usuario) WHERE t.id_especialidad=e.id_especialidad AND u.es_activo)) ORDER BY e.nombre),'[]'::jsonb)
  FROM public.especialidades e LEFT JOIN public.conquistador_especialidades m ON m.id_especialidad=e.id_especialidad AND m.id_usuario=yo
  WHERE e.es_activa OR es_admin OR m.id_usuario IS NOT NULL);
END $$;

CREATE OR REPLACE FUNCTION public.especialidad_detalle(p_especialidad uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE es_admin boolean:=privado.es_directiva(); BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('integrantes',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',btrim(u.nombres||' '||u.apellido),'fecha',c.fecha_obtencion,'instructor',c.instructor) ORDER BY u.nombres,u.apellido),'[]'::jsonb)
   FROM public.conquistador_especialidades c JOIN public.usuarios u USING(id_usuario) WHERE c.id_especialidad=p_especialidad AND (u.es_activo OR es_admin)),
  'historial',CASE WHEN es_admin THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('fecha',h.fecha,'accion',h.accion,'autor',privado.nombre_de(h.autor),'datos',h.datos) ORDER BY h.fecha DESC),'[]'::jsonb)
   FROM (SELECT * FROM privado.especialidades_historial WHERE id_especialidad=p_especialidad ORDER BY fecha DESC LIMIT 40) h) ELSE '[]'::jsonb END);
END $$;

-- p_version NULL crea; el identificador lo pone la página para que un reintento no duplique.
CREATE OR REPLACE FUNCTION public.admin_especialidad(p_id uuid,p_version bigint,p_datos jsonb) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE anterior public.especialidades%ROWTYPE; v_nombre text:=regexp_replace(btrim(coalesce(p_datos->>'nombre','')),'\s+',' ','g');
 v_categoria text:=nullif(btrim(p_datos->>'categoria'),''); v_imagen text:=nullif(btrim(p_datos->>'url_imagen'),''); v_activa boolean:=coalesce((p_datos->>'es_activa')::boolean,true); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita las especialidades.' USING ERRCODE='42501';END IF;
 IF p_id IS NULL OR length(v_nombre) NOT BETWEEN 2 AND 100 THEN RAISE EXCEPTION 'Escribe el nombre de la especialidad.' USING ERRCODE='22023';END IF;
 IF length(v_categoria)>60 THEN RAISE EXCEPTION 'Usa hasta 60 caracteres en la categoría.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(728442);
 SELECT * INTO anterior FROM public.especialidades WHERE id_especialidad=p_id FOR UPDATE;
 IF p_version IS NULL AND anterior.id_especialidad IS NOT NULL THEN
  IF anterior.nombre=v_nombre THEN RETURN anterior.version;END IF;
  RAISE EXCEPTION 'Otra persona cambió esta especialidad.' USING ERRCODE='40001';
 END IF;
 IF p_version IS NOT NULL AND anterior.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta especialidad.' USING ERRCODE='40001';END IF;
 IF v_imagen IS NOT NULL AND v_imagen IS DISTINCT FROM anterior.url_imagen AND v_imagen !~ '^img/especialidades/[A-Za-z0-9_-]+\.(webp|png|jpg|jpeg)$' THEN RAISE EXCEPTION 'Usa img/especialidades/archivo.webp, png o jpg; sin espacios ni acentos.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM public.especialidades e WHERE lower(e.nombre)=lower(v_nombre) AND e.id_especialidad<>p_id) THEN RAISE EXCEPTION 'Ya hay una especialidad con ese nombre.' USING ERRCODE='22023';END IF;
 IF p_version IS NULL THEN
  INSERT INTO public.especialidades(id_especialidad,nombre,categoria,url_imagen,es_activa) VALUES(p_id,v_nombre,v_categoria,v_imagen,v_activa);
 ELSE
  UPDATE public.especialidades SET nombre=v_nombre,categoria=v_categoria,url_imagen=v_imagen,es_activa=v_activa,version=version+1 WHERE id_especialidad=p_id;
 END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),CASE WHEN p_version IS NULL THEN 'crear' WHEN anterior.es_activa<>v_activa THEN CASE WHEN v_activa THEN 'reactivar' ELSE 'desactivar' END ELSE 'editar' END,p_id,jsonb_build_object('nombre',v_nombre));
 RETURN coalesce(p_version,0)+1;
END $$;

-- Punto único para dar una insignia; lo usan la entrega directa y el cierre de cursos.
CREATE OR REPLACE FUNCTION privado.otorgar_especialidad(p_especialidad uuid,p_usuarios uuid[],p_fecha date,p_instructor text) RETURNS int LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE nuevas uuid[]; BEGIN
 IF p_fecha IS NULL OR p_fecha>(now() AT TIME ZONE 'America/Mexico_City')::date OR p_fecha<DATE '1950-01-01' THEN RAISE EXCEPTION 'Revisa la fecha: no puede ser futura.' USING ERRCODE='22023';END IF;
 IF length(p_instructor)>150 THEN RAISE EXCEPTION 'Usa hasta 150 caracteres en el instructor.' USING ERRCODE='22023';END IF;
 WITH alta AS (INSERT INTO public.conquistador_especialidades(id_usuario,id_especialidad,fecha_obtencion,instructor,otorgada_por,otorgada_en)
  SELECT DISTINCT x,p_especialidad,p_fecha,nullif(btrim(p_instructor),''),privado.mi_id(),now() FROM unnest(p_usuarios) x ON CONFLICT DO NOTHING RETURNING id_usuario)
 SELECT array_agg(id_usuario) INTO nuevas FROM alta;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,id_usuario,datos)
  SELECT privado.mi_id(),'otorgar',p_especialidad,x,jsonb_build_object('integrante',privado.nombre_de(x),'fecha',p_fecha) FROM unnest(nuevas) x;
 RETURN coalesce(cardinality(nuevas),0);
END $$;

CREATE OR REPLACE FUNCTION public.admin_otorgar_especialidad(p_especialidad uuid,p_usuarios uuid[],p_fecha date,p_instructor text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE pedidos int; nuevas int; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva otorga especialidades.' USING ERRCODE='42501';END IF;
 SELECT count(DISTINCT x) INTO pedidos FROM unnest(p_usuarios) x;
 IF pedidos NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un integrante.' USING ERRCODE='22023';END IF;
 PERFORM 1 FROM public.especialidades WHERE id_especialidad=p_especialidad AND es_activa FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Esta especialidad está desactivada.' USING ERRCODE='22023';END IF;
 -- Todos o ninguno: un integrante inválido no deja una entrega a medias.
 IF (SELECT count(*) FROM public.usuarios WHERE id_usuario=ANY(p_usuarios) AND es_activo)<>pedidos THEN RAISE EXCEPTION 'Uno de los integrantes ya no está activo. Vuelve a elegirlos.' USING ERRCODE='22023';END IF;
 nuevas:=privado.otorgar_especialidad(p_especialidad,p_usuarios,p_fecha,p_instructor);
 RETURN jsonb_build_object('otorgadas',nuevas,'ya_tenian',pedidos-nuevas);
END $$;

CREATE OR REPLACE FUNCTION public.admin_quitar_especialidad(p_especialidad uuid,p_usuario uuid,p_motivo text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE previa public.conquistador_especialidades%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva quita especialidades.' USING ERRCODE='42501';END IF;
 IF length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 3 AND 300 THEN RAISE EXCEPTION 'Escribe el motivo.' USING ERRCODE='22023';END IF;
 DELETE FROM public.conquistador_especialidades WHERE id_especialidad=p_especialidad AND id_usuario=p_usuario RETURNING * INTO previa;
 -- Repetir la petición no es un error: la insignia ya no está.
 IF previa.id_usuario IS NULL THEN RETURN;END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,id_usuario,datos)
  VALUES(privado.mi_id(),'quitar',p_especialidad,p_usuario,jsonb_build_object('integrante',privado.nombre_de(p_usuario),'motivo',btrim(p_motivo),'fecha',previa.fecha_obtencion,'instructor',previa.instructor));
END $$;

-- Cambia el tipo devuelto: hay que reemplazarla.
DROP FUNCTION IF EXISTS public.especialidades_visibles(uuid);
CREATE FUNCTION public.especialidades_visibles(p_id_usuario uuid) RETURNS TABLE(id_especialidad uuid,nombre text,url_imagen text,fecha date,instructor text) LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT e.id_especialidad,e.nombre::text,e.url_imagen::text,ce.fecha_obtencion,ce.instructor::text
 FROM public.conquistador_especialidades ce JOIN public.especialidades e ON e.id_especialidad=ce.id_especialidad
 WHERE ce.id_usuario=p_id_usuario AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_id_usuario);
$$;

REVOKE ALL ON FUNCTION privado.nombre_de(uuid),privado.otorgar_especialidad(uuid,uuid[],date,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.especialidades_catalogo(),public.especialidad_detalle(uuid),public.admin_especialidad(uuid,bigint,jsonb),public.admin_otorgar_especialidad(uuid,uuid[],date,text),public.admin_quitar_especialidad(uuid,uuid,text),public.especialidades_visibles(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.especialidades_catalogo(),public.especialidad_detalle(uuid),public.admin_especialidad(uuid,bigint,jsonb),public.admin_otorgar_especialidad(uuid,uuid[],date,text),public.admin_quitar_especialidad(uuid,uuid,text),public.especialidades_visibles(uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('042_especialidades') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
