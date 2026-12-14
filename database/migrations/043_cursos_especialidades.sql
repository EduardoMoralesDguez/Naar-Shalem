-- 043: cursos de especialidades con instructor y alumnos.
-- Directiva abre, edita, confirma y cancela. El instructor marca el avance de su curso y lo propone;
-- nadie recibe una insignia hasta que Directiva confirma.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.especialidad_cursos(
 id uuid PRIMARY KEY,id_especialidad uuid NOT NULL REFERENCES public.especialidades(id_especialidad),id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo),
 id_instructor uuid NOT NULL REFERENCES public.usuarios(id_usuario),inicio date NOT NULL,
 estado text NOT NULL DEFAULT 'abierto' CHECK(estado IN ('abierto','propuesto','terminado','cancelado')),
 nota text,version bigint NOT NULL DEFAULT 1,creado_en timestamptz NOT NULL DEFAULT now(),resuelto_en timestamptz,resuelto_por uuid);
CREATE TABLE IF NOT EXISTS privado.especialidad_alumnos(id_curso uuid NOT NULL REFERENCES privado.especialidad_cursos(id) ON DELETE CASCADE,
 id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario),completo boolean NOT NULL DEFAULT false,PRIMARY KEY(id_curso,id_usuario));
CREATE INDEX IF NOT EXISTS especialidad_alumnos_usuario ON privado.especialidad_alumnos(id_usuario);
ALTER TABLE privado.especialidad_cursos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.especialidad_alumnos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.especialidad_cursos,privado.especialidad_alumnos FROM PUBLIC,anon,authenticated;

-- El instructor conserva el permiso mientras siga activo y sea consejero o Directiva.
CREATE OR REPLACE FUNCTION privado.instruye_curso(p_curso uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN public.usuarios u ON u.id_usuario=c.id_instructor
  WHERE c.id=p_curso AND u.id_usuario=privado.mi_id() AND u.es_activo AND u.rol IN ('consejero','directiva'));
$$;

-- La lista de alumnos y su avance solo llegan a Directiva y al instructor.
CREATE OR REPLACE FUNCTION public.cursos_especialidades() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=privado.es_directiva(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',x.id,'id_especialidad',x.id_especialidad,'nombre',x.nombre,'url_imagen',x.url_imagen,'id_instructor',x.id_instructor,
  'instructor',privado.nombre_de(x.id_instructor),'inicio',x.inicio,'estado',x.estado,'nota',CASE WHEN es_admin OR x.instruye THEN x.nota END,'version',x.version,'instruyo',x.instruye,'soy_alumno',x.alumno,
  'alumnos',CASE WHEN es_admin OR x.instruye THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',a.id_usuario,'nombre',privado.nombre_de(a.id_usuario),'completo',a.completo) ORDER BY privado.nombre_de(a.id_usuario)),'[]'::jsonb) FROM privado.especialidad_alumnos a WHERE a.id_curso=x.id) END)
  ORDER BY x.inicio DESC,x.creado_en DESC),'[]'::jsonb)
  FROM (SELECT c.*,e.nombre,e.url_imagen,k.es_activo AS vigente,privado.instruye_curso(c.id) AS instruye,EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=c.id AND a.id_usuario=yo) AS alumno
   FROM privado.especialidad_cursos c JOIN public.especialidades e USING(id_especialidad) JOIN public.ciclos k USING(id_ciclo)) x
  WHERE (es_admin OR x.instruye OR x.alumno) AND (x.estado IN ('abierto','propuesto') OR x.vigente));
END $$;

CREATE OR REPLACE FUNCTION public.admin_curso(p_id uuid,p_version bigint,p_datos jsonb) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c privado.especialidad_cursos%ROWTYPE; ciclo public.ciclos%ROWTYPE; v_especialidad uuid:=(p_datos->>'id_especialidad')::uuid; v_instructor uuid:=(p_datos->>'id_instructor')::uuid; v_inicio date:=(p_datos->>'inicio')::date; alumnos uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva abre cursos.' USING ERRCODE='42501';END IF;
 SELECT array_agg(DISTINCT x::uuid) INTO alumnos FROM jsonb_array_elements_text(coalesce(p_datos->'alumnos','[]'::jsonb)) x;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,43));
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 -- Reintento de un alta que sí se guardó.
 IF p_version IS NULL AND c.id IS NOT NULL THEN RETURN c.version;END IF;
 IF p_version IS NOT NULL AND c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.id IS NOT NULL AND c.estado<>'abierto' THEN RAISE EXCEPTION 'Solo se edita un curso abierto.' USING ERRCODE='22023';END IF;
 v_especialidad:=coalesce(c.id_especialidad,v_especialidad);
 IF c.id IS NULL THEN
  SELECT * INTO ciclo FROM public.ciclos WHERE es_activo;
  IF ciclo.id_ciclo IS NULL THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
  IF NOT EXISTS(SELECT 1 FROM public.especialidades WHERE id_especialidad=v_especialidad AND es_activa) THEN RAISE EXCEPTION 'Elige una especialidad activa.' USING ERRCODE='22023';END IF;
 END IF;
 IF v_inicio IS NULL OR v_inicio NOT BETWEEN DATE '2000-01-01' AND DATE '2100-12-31' THEN RAISE EXCEPTION 'Revisa la fecha de inicio.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=v_instructor AND es_activo AND rol IN ('consejero','directiva')) THEN RAISE EXCEPTION 'El instructor debe ser consejero o de la Directiva.' USING ERRCODE='22023';END IF;
 IF coalesce(cardinality(alumnos),0) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un alumno.' USING ERRCODE='22023';END IF;
 IF v_instructor=ANY(alumnos) THEN RAISE EXCEPTION 'El instructor no puede ser alumno de su curso.' USING ERRCODE='22023';END IF;
 -- A quien ya estaba inscrito no se le exige seguir activo: Directiva decide si lo retira.
 IF EXISTS(SELECT 1 FROM unnest(alumnos) x WHERE NOT EXISTS(SELECT 1 FROM public.usuarios u WHERE u.id_usuario=x AND u.es_activo) AND NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_id AND a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los alumnos ya no está activo.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM public.conquistador_especialidades WHERE id_especialidad=v_especialidad AND id_usuario=ANY(alumnos) AND NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_id AND a.id_usuario=conquistador_especialidades.id_usuario)) THEN RAISE EXCEPTION 'Uno de los alumnos ya tiene esta especialidad.' USING ERRCODE='22023';END IF;
 IF c.id IS NULL THEN
  INSERT INTO privado.especialidad_cursos(id,id_especialidad,id_ciclo,id_instructor,inicio) VALUES(p_id,v_especialidad,ciclo.id_ciclo,v_instructor,v_inicio);
  INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'curso_abrir',v_especialidad,jsonb_build_object('instructor',privado.nombre_de(v_instructor)));
 ELSE
  UPDATE privado.especialidad_cursos SET id_instructor=v_instructor,inicio=v_inicio,version=version+1 WHERE id=p_id;
 END IF;
 DELETE FROM privado.especialidad_alumnos WHERE id_curso=p_id AND NOT id_usuario=ANY(alumnos);
 INSERT INTO privado.especialidad_alumnos(id_curso,id_usuario) SELECT p_id,x FROM unnest(alumnos) x ON CONFLICT DO NOTHING;
 RETURN coalesce(c.version,0)+1;
END $$;

CREATE OR REPLACE FUNCTION privado.marcar_avance(p_curso uuid,p_completos uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM unnest(p_completos) x WHERE NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_curso AND a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los marcados no es alumno de este curso.' USING ERRCODE='22023';END IF;
 UPDATE privado.especialidad_alumnos SET completo=id_usuario=ANY(coalesce(p_completos,'{}')) WHERE id_curso=p_curso;
END $$;

CREATE OR REPLACE FUNCTION public.curso_avance(p_id uuid,p_version bigint,p_completos uuid[],p_enviar boolean) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c privado.especialidad_cursos%ROWTYPE; BEGIN
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 IF NOT privado.es_directiva() AND NOT privado.instruye_curso(p_id) THEN RAISE EXCEPTION 'Solo el instructor marca el avance.' USING ERRCODE='42501';END IF;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.estado<>'abierto' THEN RAISE EXCEPTION 'Este curso ya no está abierto.' USING ERRCODE='22023';END IF;
 IF p_enviar AND coalesce(cardinality(p_completos),0)=0 THEN RAISE EXCEPTION 'Marca quién la completó antes de enviarla.' USING ERRCODE='22023';END IF;
 PERFORM privado.marcar_avance(p_id,p_completos);
 UPDATE privado.especialidad_cursos SET estado=CASE WHEN p_enviar THEN 'propuesto' ELSE estado END,nota=CASE WHEN p_enviar THEN NULL ELSE nota END,version=version+1 WHERE id=p_id;
 RETURN c.version+1;
END $$;

CREATE OR REPLACE FUNCTION public.admin_resolver_curso(p_id uuid,p_version bigint,p_accion text,p_completos uuid[],p_fecha date,p_nota text) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c privado.especialidad_cursos%ROWTYPE; nuevas int:=0; v_nota text:=nullif(btrim(p_nota),''); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva confirma un curso.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.estado NOT IN ('abierto','propuesto') THEN RAISE EXCEPTION 'Este curso ya está cerrado.' USING ERRCODE='22023';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF p_accion='confirmar' THEN
  IF coalesce(cardinality(p_completos),0)=0 THEN RAISE EXCEPTION 'Marca quién la completó.' USING ERRCODE='22023';END IF;
  IF p_fecha<c.inicio THEN RAISE EXCEPTION 'La fecha no puede ser anterior al inicio del curso.' USING ERRCODE='22023';END IF;
  PERFORM privado.marcar_avance(p_id,p_completos);
  nuevas:=privado.otorgar_especialidad(c.id_especialidad,p_completos,p_fecha,privado.nombre_de(c.id_instructor));
 ELSIF p_accion='devolver' THEN
  IF c.estado<>'propuesto' THEN RAISE EXCEPTION 'Este curso no está por confirmar.' USING ERRCODE='22023';END IF;
  IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe qué falta.' USING ERRCODE='22023';END IF;
 ELSIF p_accion='cancelar' THEN
  IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe el motivo.' USING ERRCODE='22023';END IF;
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023';
 END IF;
 UPDATE privado.especialidad_cursos SET estado=CASE p_accion WHEN 'confirmar' THEN 'terminado' WHEN 'devolver' THEN 'abierto' ELSE 'cancelado' END,nota=v_nota,version=version+1,
  resuelto_en=CASE WHEN p_accion<>'devolver' THEN now() END,resuelto_por=CASE WHEN p_accion<>'devolver' THEN privado.mi_id() END WHERE id=p_id;
 IF p_accion<>'devolver' THEN INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'curso_'||p_accion,c.id_especialidad,jsonb_strip_nulls(jsonb_build_object('instructor',privado.nombre_de(c.id_instructor),'motivo',v_nota)));END IF;
 RETURN jsonb_build_object('otorgadas',nuevas);
END $$;

CREATE OR REPLACE FUNCTION public.admin_cursos_por_confirmar() RETURNS int LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT count(*) FROM privado.especialidad_cursos WHERE estado='propuesto');
END $$;

-- Mismo alcance que las insignias del perfil; no dice cómo va el alumno.
CREATE OR REPLACE FUNCTION public.especialidades_en_curso(p_usuario uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_especialidad',e.id_especialidad,'nombre',e.nombre,'url_imagen',e.url_imagen) ORDER BY e.nombre),'[]'::jsonb)
 FROM public.especialidades e WHERE EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN privado.especialidad_alumnos a ON a.id_curso=c.id WHERE c.id_especialidad=e.id_especialidad AND a.id_usuario=p_usuario AND c.estado IN ('abierto','propuesto'))
 AND NOT EXISTS(SELECT 1 FROM public.conquistador_especialidades x WHERE x.id_especialidad=e.id_especialidad AND x.id_usuario=p_usuario)
 AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_usuario);
$$;

REVOKE ALL ON FUNCTION privado.instruye_curso(uuid),privado.marcar_avance(uuid,uuid[]) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.cursos_especialidades(),public.admin_curso(uuid,bigint,jsonb),public.curso_avance(uuid,bigint,uuid[],boolean),public.admin_resolver_curso(uuid,bigint,text,uuid[],date,text),public.admin_cursos_por_confirmar(),public.especialidades_en_curso(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.cursos_especialidades(),public.admin_curso(uuid,bigint,jsonb),public.curso_avance(uuid,bigint,uuid[],boolean),public.admin_resolver_curso(uuid,bigint,text,uuid[],date,text),public.admin_cursos_por_confirmar(),public.especialidades_en_curso(uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('043_cursos_especialidades') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
