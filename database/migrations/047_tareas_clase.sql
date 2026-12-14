-- 047: tareas de clase. Las deja quien dirige la clase; el alumno avisa que la hizo y, si quiere, pone un enlace.
-- Solo quien dirige la clase la da por entregada o la devuelve. No se guardan archivos.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.clase_tareas(id uuid PRIMARY KEY,id_clase uuid NOT NULL REFERENCES public.clases(id_clase),id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo),
 titulo varchar(120) NOT NULL,indicaciones varchar(1000),enlace varchar(500),entrega date NOT NULL,id_requisito uuid REFERENCES privado.clase_requisitos(id) ON DELETE SET NULL,
 version bigint NOT NULL DEFAULT 1,creado_en timestamptz NOT NULL DEFAULT now(),creado_por uuid);
CREATE INDEX IF NOT EXISTS clase_tareas_clase ON privado.clase_tareas(id_ciclo,id_clase,entrega);
CREATE INDEX IF NOT EXISTS clase_tareas_requisito ON privado.clase_tareas(id_requisito);
-- Sin fila, la tarea está pendiente.
CREATE TABLE IF NOT EXISTS privado.clase_entregas(id_tarea uuid NOT NULL REFERENCES privado.clase_tareas(id) ON DELETE CASCADE,id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario),
 estado text NOT NULL CHECK(estado IN ('enviada','devuelta','entregada')),enlace varchar(500),nota varchar(300),enviada_en timestamptz,revisada_en timestamptz,revisada_por uuid,PRIMARY KEY(id_tarea,id_usuario));
CREATE INDEX IF NOT EXISTS clase_entregas_usuario ON privado.clase_entregas(id_usuario);
ALTER TABLE privado.clase_tareas ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.clase_entregas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.clase_tareas,privado.clase_entregas FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.enlace_valido(p_enlace text) RETURNS text LANGUAGE plpgsql IMMUTABLE SET search_path='' AS $$
DECLARE v text:=nullif(btrim(coalesce(p_enlace,'')),''); BEGIN
 IF v IS NOT NULL AND (length(v)>500 OR v !~ '^https://[^[:space:]/]+\.[^[:space:]]+$') THEN RAISE EXCEPTION 'El enlace debe empezar con https://' USING ERRCODE='22023';END IF;
 RETURN v;
END $$;

-- El alumno solo recibe su propia entrega; la lista completa es de quien dirige la clase.
CREATE OR REPLACE FUNCTION public.clase_tareas(p_clase uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE dirige boolean:=privado.dirige_clase(p_clase); yo uuid:=privado.mi_id(); alumno boolean; BEGIN
 alumno:=EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=yo);
 IF NOT dirige AND NOT alumno THEN RAISE EXCEPTION 'No tienes acceso a estas tareas.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'titulo',t.titulo,'indicaciones',t.indicaciones,'enlace',t.enlace,'entrega',t.entrega,'version',t.version,'id_requisito',r.id,'requisito',r.texto,
   'mia',CASE WHEN alumno THEN (SELECT coalesce((SELECT jsonb_build_object('estado',e.estado,'enlace',e.enlace,'nota',e.nota) FROM privado.clase_entregas e WHERE e.id_tarea=t.id AND e.id_usuario=yo),jsonb_build_object('estado','pendiente'))) END,
   'alumnos',CASE WHEN dirige THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',a.id_usuario,'nombre',privado.nombre_de(a.id_usuario),'estado',coalesce(e.estado,'pendiente'),'enlace',e.enlace,'nota',e.nota) ORDER BY privado.nombre_de(a.id_usuario)),'[]'::jsonb)
     FROM privado.alumnos_clase(p_clase) a LEFT JOIN privado.clase_entregas e ON e.id_tarea=t.id AND e.id_usuario=a.id_usuario) END) ORDER BY t.entrega DESC,t.creado_en DESC),'[]'::jsonb)
  FROM privado.clase_tareas t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo LEFT JOIN privado.clase_requisitos r ON r.id=t.id_requisito AND r.es_activo WHERE t.id_clase=p_clase);
END $$;

-- El identificador lo pone la página: un reintento no duplica.
CREATE OR REPLACE FUNCTION public.clase_tarea_guardar(p_id uuid,p_version bigint,p_datos jsonb) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.clase_tareas%ROWTYPE; v_clase uuid:=(p_datos->>'id_clase')::uuid; v_titulo text:=btrim(coalesce(p_datos->>'titulo','')); v_indicaciones text:=nullif(btrim(coalesce(p_datos->>'indicaciones','')),'');
 v_enlace text; v_entrega date:=(p_datos->>'entrega')::date; v_requisito uuid:=nullif(p_datos->>'id_requisito','')::uuid; ciclo uuid; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,47));
 SELECT * INTO t FROM privado.clase_tareas WHERE id=p_id FOR UPDATE;
 v_clase:=coalesce(t.id_clase,v_clase);
 IF NOT coalesce(privado.dirige_clase(v_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva dejan tareas.' USING ERRCODE='42501';END IF;
 IF p_version IS NULL AND t.id IS NOT NULL THEN RETURN t.version;END IF;
 IF p_version IS NOT NULL AND t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta tarea.' USING ERRCODE='40001';END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL OR (t.id IS NOT NULL AND t.id_ciclo<>ciclo) THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=v_clase AND es_activa) THEN RAISE EXCEPTION 'Elige una clase activa.' USING ERRCODE='22023';END IF;
 IF length(v_titulo) NOT BETWEEN 2 AND 120 THEN RAISE EXCEPTION 'Escribe el título de la tarea.' USING ERRCODE='22023';END IF;
 IF length(v_indicaciones)>1000 THEN RAISE EXCEPTION 'Usa hasta 1000 caracteres en las indicaciones.' USING ERRCODE='22023';END IF;
 v_enlace:=privado.enlace_valido(p_datos->>'enlace');
 -- Una fecha que ya pasó se puede conservar, no elegir.
 IF v_entrega IS NULL OR (v_entrega IS DISTINCT FROM t.entrega AND (v_entrega<hoy OR v_entrega>hoy+366)) THEN RAISE EXCEPTION 'La fecha de entrega debe ser de hoy en adelante.' USING ERRCODE='22023';END IF;
 IF v_requisito IS NOT NULL AND NOT EXISTS(SELECT 1 FROM privado.clase_requisitos WHERE id=v_requisito AND id_clase=v_clase AND es_activo) THEN RAISE EXCEPTION 'Ese requisito ya no está en el cuadernillo.' USING ERRCODE='22023';END IF;
 IF t.id IS NULL THEN
  INSERT INTO privado.clase_tareas(id,id_clase,id_ciclo,titulo,indicaciones,enlace,entrega,id_requisito,creado_por) VALUES(p_id,v_clase,ciclo,v_titulo,v_indicaciones,v_enlace,v_entrega,v_requisito,privado.mi_id());
  INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'tarea_crear',v_clase,jsonb_build_object('tarea',v_titulo));
 ELSE UPDATE privado.clase_tareas SET titulo=v_titulo,indicaciones=v_indicaciones,enlace=v_enlace,entrega=v_entrega,id_requisito=v_requisito,version=version+1 WHERE id=p_id;END IF;
 RETURN coalesce(t.version,0)+1;
END $$;

CREATE OR REPLACE FUNCTION public.clase_tarea_quitar(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.clase_tareas%ROWTYPE; BEGIN
 SELECT * INTO t FROM privado.clase_tareas WHERE id=p_id FOR UPDATE;
 IF t.id IS NULL AND privado.mi_id() IS NOT NULL THEN RETURN;END IF;
 IF NOT coalesce(privado.dirige_clase(t.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva quitan tareas.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.clase_tareas WHERE id=p_id;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'tarea_quitar',t.id_clase,jsonb_build_object('tarea',t.titulo));
END $$;

-- El alumno avisa que la hizo. Una tarea ya entregada no cambia.
CREATE OR REPLACE FUNCTION public.clase_tarea_enviar(p_id uuid,p_enlace text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.clase_tareas%ROWTYPE; yo uuid:=privado.mi_id(); v_enlace text; BEGIN
 SELECT x.* INTO t FROM privado.clase_tareas x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR SHARE OF x;
 IF yo IS NOT NULL AND t.id IS NULL THEN RAISE EXCEPTION 'Esta tarea ya no existe.' USING ERRCODE='40001';END IF;
 IF yo IS NULL OR NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(t.id_clase) a WHERE a.id_usuario=yo) THEN RAISE EXCEPTION 'Esta tarea no es de tu clase.' USING ERRCODE='42501';END IF;
 v_enlace:=privado.enlace_valido(p_enlace);
 INSERT INTO privado.clase_entregas AS e(id_tarea,id_usuario,estado,enlace,enviada_en) VALUES(p_id,yo,'enviada',v_enlace,now())
 ON CONFLICT(id_tarea,id_usuario) DO UPDATE SET estado='enviada',enlace=excluded.enlace,nota=NULL,enviada_en=now() WHERE e.estado<>'entregada';
 IF NOT FOUND THEN RAISE EXCEPTION 'Esta tarea ya está entregada.' USING ERRCODE='22023';END IF;
END $$;

-- entregada | devuelta (con nota) | pendiente (corrige un error). Entregar marca el requisito ligado; deshacer no lo desmarca.
CREATE OR REPLACE FUNCTION public.clase_tarea_revisar(p_id uuid,p_usuarios uuid[],p_estado text,p_nota text) RETURNS int LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.clase_tareas%ROWTYPE; v_nota text:=nullif(btrim(coalesce(p_nota,'')),''); cambios int; BEGIN
 SELECT x.* INTO t FROM privado.clase_tareas x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL AND privado.mi_id() IS NOT NULL THEN RAISE EXCEPTION 'Esta tarea ya no existe.' USING ERRCODE='40001';END IF;
 IF NOT coalesce(privado.dirige_clase(t.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva revisan tareas.' USING ERRCODE='42501';END IF;
 IF coalesce(cardinality(p_usuarios),0) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un alumno.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM unnest(p_usuarios) x WHERE NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(t.id_clase) a WHERE a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los integrantes ya no está en esta clase.' USING ERRCODE='22023';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF p_estado='pendiente' THEN
  WITH fuera AS (DELETE FROM privado.clase_entregas WHERE id_tarea=p_id AND id_usuario=ANY(p_usuarios) RETURNING id_usuario)
  INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) SELECT privado.mi_id(),'tarea_deshacer',t.id_clase,jsonb_build_object('integrante',privado.nombre_de(id_usuario),'tarea',t.titulo) FROM fuera;
  GET DIAGNOSTICS cambios=ROW_COUNT;RETURN cambios;
 ELSIF p_estado='devuelta' THEN IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe qué falta.' USING ERRCODE='22023';END IF;
 ELSIF p_estado='entregada' THEN v_nota:=NULL;
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.clase_entregas AS e(id_tarea,id_usuario,estado,nota,revisada_en,revisada_por) SELECT DISTINCT p_id,x,p_estado,v_nota,now(),privado.mi_id() FROM unnest(p_usuarios) x
 ON CONFLICT(id_tarea,id_usuario) DO UPDATE SET estado=excluded.estado,nota=excluded.nota,revisada_en=now(),revisada_por=excluded.revisada_por WHERE (e.estado,e.nota) IS DISTINCT FROM (excluded.estado,excluded.nota);
 GET DIAGNOSTICS cambios=ROW_COUNT;
 IF p_estado='entregada' THEN
  INSERT INTO privado.clase_avances(id_ciclo,id_usuario,id_requisito,fecha,marcado_por) SELECT DISTINCT t.id_ciclo,x,r.id,(now() AT TIME ZONE 'America/Mexico_City')::date,privado.mi_id()
  FROM unnest(p_usuarios) x JOIN privado.clase_requisitos r ON r.id=t.id_requisito AND r.es_activo ON CONFLICT DO NOTHING;
 END IF;
 RETURN cambios;
END $$;

-- Para Inicio: lo que le toca a cada quien en su clase. Directiva no recibe avisos: revisa el consejero.
CREATE OR REPLACE FUNCTION public.mis_tareas() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT jsonb_build_object('id_clase',m.id_clase,
  'por_revisar',CASE WHEN m.rol='consejero' THEN (SELECT count(*) FROM privado.clase_entregas e JOIN privado.clase_tareas t ON t.id=e.id_tarea JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo JOIN privado.alumnos_clase(m.id_clase) a ON a.id_usuario=e.id_usuario WHERE t.id_clase=m.id_clase AND e.estado='enviada') ELSE 0 END,
  'por_hacer',CASE WHEN m.rol='consejero' THEN '[]'::jsonb ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('titulo',t.titulo,'entrega',t.entrega,'devuelta',e.estado IS NOT NULL) ORDER BY t.entrega,t.creado_en),'[]'::jsonb)
   FROM privado.clase_tareas t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo LEFT JOIN privado.clase_entregas e ON e.id_tarea=t.id AND e.id_usuario=privado.mi_id() WHERE t.id_clase=m.id_clase AND coalesce(e.estado,'devuelta')='devuelta') END)
 FROM privado.mi_clase() m WHERE m.rol IN ('consejero','conquistador','capitan','subcapitan');
$$;

REVOKE ALL ON FUNCTION privado.enlace_valido(text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.clase_tareas(uuid),public.clase_tarea_guardar(uuid,bigint,jsonb),public.clase_tarea_quitar(uuid),public.clase_tarea_enviar(uuid,text),public.clase_tarea_revisar(uuid,uuid[],text,text),public.mis_tareas() FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.clase_tareas(uuid),public.clase_tarea_guardar(uuid,bigint,jsonb),public.clase_tarea_quitar(uuid),public.clase_tarea_enviar(uuid,text),public.clase_tarea_revisar(uuid,uuid[],text,text),public.mis_tareas() TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('047_tareas_clase') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
