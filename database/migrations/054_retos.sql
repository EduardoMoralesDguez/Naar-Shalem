-- 054: retos con fechas, meta y premio.
-- La meta es por integrante: una unidad necesita meta × sus conquistadores y capitanes.
-- El avance se anota a mano o sale de las asistencias cerradas. Nada suma puntos hasta que
-- Directiva termina el reto: entonces el premio se agrega como extra en la reunión que elige.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.retos(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 nombre text NOT NULL CHECK(length(btrim(nombre)) BETWEEN 1 AND 80),
 desde date NOT NULL,hasta date NOT NULL CHECK(hasta>=desde),
 tipo text NOT NULL CHECK(tipo IN ('unidad','integrante')),
 fuente text NOT NULL CHECK(fuente IN ('manual','asistencia')),
 medida text NOT NULL CHECK(length(btrim(medida)) BETWEEN 1 AND 40),
 meta integer NOT NULL CHECK(meta BETWEEN 1 AND 10000),
 premio_puntos integer CHECK(premio_puntos BETWEEN 1 AND 10000),
 premio_texto text CHECK(length(btrim(premio_texto)) BETWEEN 1 AND 100),
 version bigint NOT NULL DEFAULT 1,
 eliminado boolean NOT NULL DEFAULT false,
 creado_por uuid,creado_en timestamptz NOT NULL DEFAULT now(),
 terminado_en timestamptz,terminado_por uuid,
 filas jsonb,ganadores uuid[],premio_reunion uuid,
 CHECK(premio_puntos IS NULL OR premio_texto IS NULL),
 CHECK((terminado_en IS NULL)=(filas IS NULL))
);
-- El nombre identifica los extras del premio dentro de una reunión.
CREATE UNIQUE INDEX IF NOT EXISTS retos_nombre ON privado.retos(id_ciclo,lower(btrim(nombre))) WHERE NOT eliminado;
CREATE TABLE IF NOT EXISTS privado.reto_avances(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 operacion uuid NOT NULL,
 reto uuid NOT NULL REFERENCES privado.retos,
 id_usuario uuid NOT NULL REFERENCES public.usuarios,
 fecha date NOT NULL,
 cantidad integer NOT NULL CHECK(cantidad BETWEEN 1 AND 10000),
 anotado_por uuid,anotado_en timestamptz NOT NULL DEFAULT now(),
 quitado_por uuid,quitado_en timestamptz,
 UNIQUE(operacion,id_usuario)
);
CREATE INDEX IF NOT EXISTS reto_avances_reto ON privado.reto_avances(reto,id_usuario) WHERE quitado_en IS NULL;
ALTER TABLE privado.retos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.reto_avances ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.retos,privado.reto_avances FROM PUBLIC,anon,authenticated;

-- Unidad que el consejero con sesión tiene asignada en el ciclo activo.
CREATE OR REPLACE FUNCTION privado.reto_unidad_consejero() RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT i.id_unidad FROM privado.inscripciones i JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo
 JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo AND u.rol=i.rol
 WHERE i.id_usuario=privado.mi_id() AND i.activo AND i.rol='consejero';
$$;
-- Quiénes participan y cuánto llevan. Al terminar, queda fijo.
CREATE OR REPLACE FUNCTION privado.reto_filas(p_reto uuid) RETURNS TABLE(id_usuario uuid,nombre text,id_unidad uuid,unidad text,valor bigint) LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT u.id_usuario,u.nombres||' '||u.apellido,un.id_unidad,un.nombre::text,
  CASE WHEN t.fuente='manual' THEN (SELECT coalesce(sum(a.cantidad),0) FROM privado.reto_avances a WHERE a.reto=t.id AND a.id_usuario=u.id_usuario AND a.quitado_en IS NULL)
  ELSE (SELECT count(*) FROM public.asistencias a JOIN privado.reuniones r ON r.id=a.id_reunion WHERE a.id_usuario=u.id_usuario AND a.estado='asistencia'
   AND r.id_ciclo=t.id_ciclo AND r.tipo='regular' AND r.estado='cerrada' AND NOT r.eliminado AND r.fecha BETWEEN t.desde AND t.hasta) END
 FROM privado.retos t JOIN privado.inscripciones i ON i.id_ciclo=t.id_ciclo AND i.activo AND i.rol IN ('conquistador','capitan','subcapitan')
 JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo LEFT JOIN public.unidades un ON un.id_unidad=i.id_unidad AND un.es_activa
 WHERE t.id=p_reto AND t.filas IS NULL AND (t.tipo='integrante' OR un.id_unidad IS NOT NULL)
 UNION ALL
 SELECT f.* FROM privado.retos t CROSS JOIN LATERAL jsonb_to_recordset(t.filas) AS f(id_usuario uuid,nombre text,id_unidad uuid,unidad text,valor bigint) WHERE t.id=p_reto;
$$;
CREATE OR REPLACE FUNCTION privado.reto_ganadores(p_reto uuid) RETURNS uuid[] LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(array_agg(g.id ORDER BY g.id),'{}') FROM (
  SELECT f.id_unidad id FROM privado.retos t CROSS JOIN LATERAL privado.reto_filas(t.id) f WHERE t.id=p_reto AND t.tipo='unidad' GROUP BY f.id_unidad,t.meta HAVING sum(f.valor)>=t.meta*count(*)
  UNION ALL SELECT f.id_usuario FROM privado.retos t CROSS JOIN LATERAL privado.reto_filas(t.id) f WHERE t.id=p_reto AND t.tipo='integrante' AND f.valor>=t.meta) g;
$$;
-- Reuniones con puntos guardados cuyo periodo y ciclo siguen abiertos.
CREATE OR REPLACE FUNCTION privado.reto_reuniones() RETURNS TABLE(id uuid,nombre text,fecha date) LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT r.id,r.nombre,r.fecha FROM privado.reuniones r JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN privado.competencia_hojas h ON h.reunion=r.id
 WHERE r.tipo='regular' AND NOT r.eliminado AND NOT r.importada AND r.estado<>'anulada'
 AND NOT EXISTS(SELECT 1 FROM privado.competencia_cortes k WHERE k.id_ciclo=r.id_ciclo AND r.fecha BETWEEN k.desde AND k.hasta)
 AND NOT EXISTS(SELECT 1 FROM privado.competencia_finales f WHERE f.id_ciclo=r.id_ciclo);
$$;

-- Las barras de unidad las ve todo el club. De cada persona: lo propio; el consejero, su unidad; Directiva, todos.
CREATE OR REPLACE FUNCTION public.retos_listar() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('hoy',hoy,'admin',es_admin,'anio',(SELECT anio FROM public.ciclos WHERE es_activo),
 'reuniones',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.fecha DESC,x.nombre) FROM privado.reto_reuniones() x),'[]'::jsonb) ELSE '[]'::jsonb END,
 'retos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'version',t.version,'nombre',t.nombre,'desde',t.desde,'hasta',t.hasta,'tipo',t.tipo,'fuente',t.fuente,'medida',t.medida,'meta',t.meta,
  'premio_puntos',t.premio_puntos,'premio_texto',t.premio_texto,'terminado',t.terminado_en IS NOT NULL,
  'puede_anotar',t.fuente='manual' AND t.terminado_en IS NULL AND t.desde<=hoy AND (es_admin OR mia IS NOT NULL),
  'barras',CASE WHEN t.tipo='unidad' THEN (SELECT coalesce(jsonb_agg(to_jsonb(b) ORDER BY b.nombre),'[]'::jsonb) FROM (
   SELECT f.id_unidad,f.unidad nombre,sum(f.valor) valor,t.meta*count(*) meta,coalesce(f.id_unidad=(SELECT u.id_unidad FROM public.usuarios u WHERE u.id_usuario=yo),false) mia FROM privado.reto_filas(t.id) f GROUP BY f.id_unidad,f.unidad) b) END,
  'mio',(SELECT f.valor FROM privado.reto_filas(t.id) f WHERE f.id_usuario=yo),
  'integrantes',CASE WHEN es_admin OR mia IS NOT NULL THEN (SELECT coalesce(jsonb_agg(to_jsonb(f) ORDER BY f.unidad NULLS LAST,f.nombre,f.id_usuario),'[]'::jsonb) FROM privado.reto_filas(t.id) f WHERE es_admin OR f.id_unidad=mia) END,
  'ganadores',CASE WHEN es_admin THEN to_jsonb(coalesce(t.ganadores,privado.reto_ganadores(t.id))) END
  ) ORDER BY t.hasta,t.nombre),'[]'::jsonb) FROM privado.retos t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo WHERE NOT t.eliminado));
END $$;

CREATE OR REPLACE FUNCTION public.reto_guardar(p_id uuid,p_version bigint,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.retos%ROWTYPE; c public.ciclos%ROWTYPE; n privado.retos%ROWTYPE; BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva crea retos.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 IF c.id_ciclo IS NULL THEN RAISE EXCEPTION 'Abre primero un ciclo.' USING ERRCODE='22023';END IF;
 n.nombre:=btrim(p_datos->>'nombre');n.desde:=(p_datos->>'desde')::date;n.hasta:=(p_datos->>'hasta')::date;n.tipo:=p_datos->>'tipo';n.fuente:=p_datos->>'fuente';
 n.medida:=CASE WHEN n.fuente='asistencia' THEN 'asistencias' ELSE btrim(p_datos->>'medida') END;n.meta:=(p_datos->>'meta')::int;n.premio_puntos:=(p_datos->>'premio_puntos')::int;n.premio_texto:=nullif(btrim(p_datos->>'premio_texto'),'');
 IF coalesce(length(n.nombre),0) NOT BETWEEN 1 AND 80 THEN RAISE EXCEPTION 'Escribe el nombre del reto.' USING ERRCODE='22023';END IF;
 IF n.desde IS NULL OR n.hasta IS NULL OR n.hasta<n.desde OR extract(year FROM n.desde)<>c.anio OR extract(year FROM n.hasta)<>c.anio THEN RAISE EXCEPTION 'Revisa las fechas: deben ser de % y terminar después de empezar.',c.anio USING ERRCODE='22023';END IF;
 IF coalesce(n.tipo NOT IN ('unidad','integrante'),true) OR coalesce(n.fuente NOT IN ('manual','asistencia'),true) OR coalesce(length(n.medida),0) NOT BETWEEN 1 AND 40 THEN RAISE EXCEPTION 'Revisa quién compite y qué se cuenta.' USING ERRCODE='22023';END IF;
 IF coalesce(n.meta,0) NOT BETWEEN 1 AND 10000 THEN RAISE EXCEPTION 'La meta va de 1 a 10000.' USING ERRCODE='22023';END IF;
 IF n.premio_puntos NOT BETWEEN 1 AND 10000 OR length(n.premio_texto)>100 OR (n.premio_puntos IS NOT NULL AND n.premio_texto IS NOT NULL) THEN RAISE EXCEPTION 'Revisa el premio.' USING ERRCODE='22023';END IF;
 SELECT * INTO t FROM privado.retos WHERE id=p_id FOR UPDATE;
 -- Repetir el mismo envío no crea otro.
 IF t.id IS NOT NULL AND p_version IS NULL AND t.creado_por=privado.mi_id() AND t.version=1 AND NOT t.eliminado THEN RETURN;END IF;
 IF t.id IS NULL AND p_version IS NOT NULL OR t.id IS NOT NULL AND (t.eliminado OR t.version IS DISTINCT FROM p_version) THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.retos x WHERE x.id_ciclo=c.id_ciclo AND x.id<>p_id AND NOT x.eliminado AND lower(btrim(x.nombre))=lower(n.nombre)) THEN RAISE EXCEPTION 'Ya hay un reto con ese nombre este año.' USING ERRCODE='22023';END IF;
 IF t.id IS NULL THEN
  INSERT INTO privado.retos(id,id_ciclo,nombre,desde,hasta,tipo,fuente,medida,meta,premio_puntos,premio_texto,creado_por) VALUES(p_id,c.id_ciclo,n.nombre,n.desde,n.hasta,n.tipo,n.fuente,n.medida,n.meta,n.premio_puntos,n.premio_texto,privado.mi_id());
  RETURN;
 END IF;
 IF t.terminado_en IS NOT NULL OR t.id_ciclo<>c.id_ciclo THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.reto_avances a WHERE a.reto=p_id AND a.quitado_en IS NULL AND (n.fuente<>'manual' OR a.fecha NOT BETWEEN n.desde AND n.hasta)) THEN RAISE EXCEPTION 'Ya hay avance anotado fuera de ese cambio. Quítalo antes o conserva las fechas y lo que se cuenta.' USING ERRCODE='22023';END IF;
 UPDATE privado.retos SET nombre=n.nombre,desde=n.desde,hasta=n.hasta,tipo=n.tipo,fuente=n.fuente,medida=n.medida,meta=n.meta,premio_puntos=n.premio_puntos,premio_texto=n.premio_texto,version=version+1 WHERE id=p_id;
END $$;

CREATE OR REPLACE FUNCTION public.reto_eliminar(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva elimina retos.' USING ERRCODE='42501';END IF;
 UPDATE privado.retos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND terminado_en IS NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
END $$;

-- p_avances: {"id_usuario": cantidad}. Repetir la misma operación no suma dos veces.
CREATE OR REPLACE FUNCTION public.reto_anotar(p_operacion uuid,p_reto uuid,p_fecha date,p_avances jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.retos%ROWTYPE; es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); BEGIN
 IF NOT es_admin AND mia IS NULL THEN RAISE EXCEPTION 'Solo Directiva y el consejero de la unidad anotan avances.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_reto AND NOT x.eliminado FOR UPDATE OF x;
 IF t.id IS NULL OR t.terminado_en IS NOT NULL THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.reto_avances WHERE operacion=p_operacion) THEN
  IF EXISTS(SELECT 1 FROM privado.reto_avances WHERE operacion=p_operacion AND (reto<>p_reto OR anotado_por IS DISTINCT FROM privado.mi_id())) THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 IF t.fuente<>'manual' THEN RAISE EXCEPTION 'Este reto se cuenta solo con las asistencias.' USING ERRCODE='22023';END IF;
 IF p_operacion IS NULL OR p_fecha IS NULL OR p_fecha NOT BETWEEN t.desde AND least(t.hasta,(now() AT TIME ZONE 'America/Mexico_City')::date) THEN RAISE EXCEPTION 'La fecha debe estar dentro del reto y no ser futura.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_avances) IS DISTINCT FROM 'object' OR p_avances='{}'::jsonb OR EXISTS(SELECT 1 FROM jsonb_each_text(p_avances) e WHERE e.value IS NULL OR e.value !~ '^[0-9]{1,5}$' OR e.value::int NOT BETWEEN 1 AND 10000) THEN RAISE EXCEPTION 'Escribe cuánto avanzó al menos una persona.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_object_keys(p_avances) k WHERE NOT EXISTS(SELECT 1 FROM privado.reto_filas(p_reto) f WHERE f.id_usuario::text=k AND (es_admin OR f.id_unidad=mia))) THEN RAISE EXCEPTION 'Alguien de la lista no participa o no es de tu unidad.' USING ERRCODE='42501';END IF;
 INSERT INTO privado.reto_avances(operacion,reto,id_usuario,fecha,cantidad,anotado_por) SELECT p_operacion,p_reto,e.key::uuid,p_fecha,e.value::int,privado.mi_id() FROM jsonb_each_text(p_avances) e;
END $$;

CREATE OR REPLACE FUNCTION public.reto_movimientos(p_reto uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); BEGIN
 IF NOT es_admin AND mia IS NULL THEN RAISE EXCEPTION 'No tienes acceso a estos avances.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',a.id,'nombre',u.nombres||' '||u.apellido,'fecha',a.fecha,'cantidad',a.cantidad,'autor',q.nombres||' '||q.apellido) ORDER BY a.fecha DESC,a.anotado_en DESC,u.nombres,a.id),'[]'::jsonb)
  FROM privado.reto_avances a JOIN privado.retos t ON t.id=a.reto AND NOT t.eliminado JOIN public.usuarios u ON u.id_usuario=a.id_usuario LEFT JOIN public.usuarios q ON q.id_usuario=a.anotado_por
  WHERE a.reto=p_reto AND a.quitado_en IS NULL AND (es_admin OR EXISTS(SELECT 1 FROM privado.reto_filas(p_reto) f WHERE f.id_usuario=a.id_usuario AND f.id_unidad=mia)));
END $$;
CREATE OR REPLACE FUNCTION public.reto_quitar_avance(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE a privado.reto_avances%ROWTYPE; t privado.retos%ROWTYPE; BEGIN
 SELECT * INTO a FROM privado.reto_avances WHERE id=p_id;
 SELECT * INTO t FROM privado.retos WHERE id=a.reto FOR UPDATE;
 IF NOT coalesce(privado.es_directiva(),false) AND NOT EXISTS(SELECT 1 FROM privado.reto_filas(a.reto) f WHERE f.id_usuario=a.id_usuario AND f.id_unidad=privado.reto_unidad_consejero()) THEN RAISE EXCEPTION 'No puedes corregir este avance.' USING ERRCODE='42501';END IF;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NOT NULL THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 UPDATE privado.reto_avances SET quitado_por=privado.mi_id(),quitado_en=now() WHERE id=p_id AND quitado_en IS NULL;
END $$;

-- p_ganadores es lo que Directiva vio antes de confirmar: si cambió, no se entrega nada.
CREATE OR REPLACE FUNCTION public.reto_terminar(p_id uuid,p_version bigint,p_ganadores uuid[],p_reunion uuid DEFAULT NULL) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.retos%ROWTYPE; g uuid[]; n int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva termina retos.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NOT NULL OR t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF t.desde>(now() AT TIME ZONE 'America/Mexico_City')::date THEN RAISE EXCEPTION 'El reto todavía no empieza.' USING ERRCODE='22023';END IF;
 g:=privado.reto_ganadores(p_id);
 IF g IS DISTINCT FROM (SELECT coalesce(array_agg(x ORDER BY x),'{}') FROM unnest(p_ganadores) x) THEN RAISE EXCEPTION 'El avance cambió.' USING ERRCODE='40001';END IF;
 IF t.premio_puntos IS NOT NULL AND cardinality(g)>0 THEN
  IF p_reunion IS NULL OR NOT EXISTS(SELECT 1 FROM privado.reto_reuniones() r WHERE r.id=p_reunion) THEN RAISE EXCEPTION 'Elige una reunión con puntos guardados y el periodo abierto.' USING ERRCODE='22023';END IF;
  IF t.tipo='unidad' THEN
   INSERT INTO privado.competencia_extras(reunion,id_unidad,unidad,puntos,motivo) SELECT p_reunion,u.id_unidad,u.nombre,t.premio_puntos,'Reto: '||t.nombre FROM public.unidades u WHERE u.id_unidad=ANY(g);
  ELSE
   INSERT INTO privado.competencia_extras(reunion,id_usuario,id_unidad,nombre,unidad,puntos,motivo) SELECT p_reunion,m.id_usuario,m.id_unidad,m.nombre,m.unidad,t.premio_puntos,'Reto: '||t.nombre FROM privado.competencia_marcas m WHERE m.reunion=p_reunion AND m.id_usuario=ANY(g);
  END IF;
  GET DIAGNOSTICS n=ROW_COUNT;
  IF n<>cardinality(g) THEN RAISE EXCEPTION 'Alguien que lo logró no está en la lista de esa reunión. Elige otra.' USING ERRCODE='22023';END IF;
  UPDATE privado.competencia_hojas SET version=version+1 WHERE reunion=p_reunion;
 ELSE p_reunion:=NULL;END IF;
 UPDATE privado.retos SET filas=(SELECT coalesce(jsonb_agg(to_jsonb(f)),'[]'::jsonb) FROM privado.reto_filas(p_id) f),ganadores=g,premio_reunion=p_reunion,terminado_en=now(),terminado_por=privado.mi_id(),version=version+1 WHERE id=p_id;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(gen_random_uuid(),auth.uid(),'reto_terminar',jsonb_build_object('id_ciclo',t.id_ciclo,'reto',p_id,'reunion',p_reunion));
END $$;
-- Deshace un término por error: retira los puntos entregados mientras el periodo siga abierto.
CREATE OR REPLACE FUNCTION public.reto_reabrir(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE t privado.retos%ROWTYPE; n int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva reabre retos.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NULL OR t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF t.premio_reunion IS NOT NULL THEN
  IF NOT EXISTS(SELECT 1 FROM privado.reto_reuniones() r WHERE r.id=t.premio_reunion) THEN RAISE EXCEPTION 'Los puntos ya están en un periodo cerrado. Reabre primero el periodo.' USING ERRCODE='22023';END IF;
  DELETE FROM privado.competencia_extras WHERE reunion=t.premio_reunion AND motivo='Reto: '||t.nombre AND puntos=t.premio_puntos
   AND (t.tipo='unidad' AND id_usuario IS NULL AND id_unidad=ANY(t.ganadores) OR t.tipo='integrante' AND id_usuario=ANY(t.ganadores));
  GET DIAGNOSTICS n=ROW_COUNT;
  IF n<>cardinality(t.ganadores) THEN RAISE EXCEPTION 'Los puntos de este reto se cambiaron en la reunión. Corrígelos ahí.' USING ERRCODE='22023';END IF;
  UPDATE privado.competencia_hojas SET version=version+1 WHERE reunion=t.premio_reunion;
 END IF;
 UPDATE privado.retos SET filas=NULL,ganadores=NULL,premio_reunion=NULL,terminado_en=NULL,terminado_por=NULL,version=version+1 WHERE id=p_id;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(gen_random_uuid(),auth.uid(),'reto_reabrir',jsonb_build_object('id_ciclo',t.id_ciclo,'reto',p_id));
END $$;

REVOKE ALL ON FUNCTION privado.reto_unidad_consejero(),privado.reto_filas(uuid),privado.reto_ganadores(uuid),privado.reto_reuniones() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.retos_listar(),public.reto_guardar(uuid,bigint,jsonb),public.reto_eliminar(uuid,bigint),public.reto_anotar(uuid,uuid,date,jsonb),public.reto_movimientos(uuid),public.reto_quitar_avance(uuid),public.reto_terminar(uuid,bigint,uuid[],uuid),public.reto_reabrir(uuid,bigint) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.retos_listar(),public.reto_guardar(uuid,bigint,jsonb),public.reto_eliminar(uuid,bigint),public.reto_anotar(uuid,uuid,date,jsonb),public.reto_movimientos(uuid),public.reto_quitar_avance(uuid),public.reto_terminar(uuid,bigint,uuid[],uuid),public.reto_reabrir(uuid,bigint) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('054_retos') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
