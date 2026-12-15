-- 052: turnos de programa. Cada reunión regular por venir la dirige una unidad, en un orden que se repite.
-- Los turnos forman una fila: al cancelar, mover o agregar reuniones la fila se vuelve a repartir entre las
-- fechas vigentes, sin perder intercambios. Lo que ya pasó no cambia.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.turnos_orden(
 id_unidad uuid PRIMARY KEY REFERENCES public.unidades(id_unidad) ON DELETE CASCADE,
 orden integer NOT NULL
);
-- toca: a quién le corresponde por el orden; id_unidad: quién dirige (distinta si intercambiaron).
-- Sin id_reunion, el turno espera la siguiente fecha que se programe.
CREATE TABLE IF NOT EXISTS privado.turnos(
 id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo) ON DELETE CASCADE,
 posicion integer NOT NULL,
 toca uuid NOT NULL REFERENCES public.unidades(id_unidad) ON DELETE CASCADE,
 id_unidad uuid NOT NULL REFERENCES public.unidades(id_unidad) ON DELETE CASCADE,
 id_reunion uuid UNIQUE REFERENCES privado.reuniones(id) ON DELETE CASCADE,
 PRIMARY KEY(id_ciclo,posicion)
);
ALTER TABLE privado.turnos_orden ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.turnos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.turnos_orden,privado.turnos FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.turno_pasado(p_reunion uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM privado.reuniones WHERE id=p_reunion AND fecha<(now() AT TIME ZONE 'America/Mexico_City')::date);
$$;

-- Agrega al final de la fila el turno de la unidad que sigue.
CREATE OR REPLACE FUNCTION privado.turno_agregar(p_ciclo uuid,p_reunion uuid) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ultimo integer; sigue uuid; BEGIN
 SELECT o.orden INTO ultimo FROM privado.turnos t LEFT JOIN privado.turnos_orden o ON o.id_unidad=t.toca WHERE t.id_ciclo=p_ciclo ORDER BY t.posicion DESC LIMIT 1;
 SELECT o.id_unidad INTO sigue FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) WHERE u.id_ciclo=p_ciclo AND u.es_activa
 ORDER BY (o.orden>coalesce(ultimo,-1)) DESC,o.orden,o.id_unidad LIMIT 1;
 IF sigue IS NOT NULL THEN
  INSERT INTO privado.turnos(id_ciclo,posicion,toca,id_unidad,id_reunion) SELECT p_ciclo,coalesce(max(posicion),0)+1,sigue,sigue,p_reunion FROM privado.turnos WHERE id_ciclo=p_ciclo;
 END IF;
 RETURN sigue;
END $$;

-- rehacer: se empieza de nuevo la fila por venir, porque cambió el orden o las unidades.
CREATE OR REPLACE FUNCTION privado.turnos_repartir(p_rehacer boolean DEFAULT false) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; rehacer boolean:=p_rehacer; fila integer[]; r record; BEGIN
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL THEN RETURN;END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('turnos',52));
 DELETE FROM privado.turnos_orden o USING public.unidades u WHERE u.id_unidad=o.id_unidad AND u.id_ciclo=ciclo AND NOT u.es_activa;
 rehacer:=rehacer OR FOUND;
 INSERT INTO privado.turnos_orden(id_unidad,orden)
 SELECT u.id_unidad,(SELECT coalesce(max(orden),0) FROM privado.turnos_orden)+row_number() OVER(ORDER BY u.nombre,u.id_unidad)
 FROM public.unidades u WHERE u.id_ciclo=ciclo AND u.es_activa AND NOT EXISTS(SELECT 1 FROM privado.turnos_orden o WHERE o.id_unidad=u.id_unidad);
 rehacer:=rehacer OR FOUND;
 IF rehacer THEN DELETE FROM privado.turnos WHERE id_ciclo=ciclo AND (id_reunion IS NULL OR NOT privado.turno_pasado(id_reunion));
 ELSE UPDATE privado.turnos SET id_reunion=NULL WHERE id_ciclo=ciclo AND id_reunion IS NOT NULL AND NOT privado.turno_pasado(id_reunion);END IF;
 SELECT coalesce(array_agg(posicion ORDER BY posicion),'{}') INTO fila FROM privado.turnos WHERE id_ciclo=ciclo AND id_reunion IS NULL;
 FOR r IN SELECT m.id,row_number() OVER(ORDER BY m.fecha,m.hora,m.numero) n FROM privado.reuniones m
  WHERE m.id_ciclo=ciclo AND m.tipo='regular' AND m.estado<>'anulada' AND NOT m.eliminado AND NOT privado.turno_pasado(m.id) ORDER BY n LOOP
  IF r.n<=cardinality(fila) THEN UPDATE privado.turnos SET id_reunion=r.id WHERE id_ciclo=ciclo AND posicion=fila[r.n];
  ELSE PERFORM privado.turno_agregar(ciclo,r.id);END IF;
 END LOOP;
END $$;

CREATE OR REPLACE FUNCTION privado.turnos_al_cambiar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN PERFORM privado.turnos_repartir();RETURN NULL;END $$;
DROP TRIGGER IF EXISTS turnos_reuniones ON privado.reuniones;
CREATE TRIGGER turnos_reuniones AFTER INSERT OR UPDATE OF fecha,hora,tipo,estado,eliminado ON privado.reuniones FOR EACH STATEMENT EXECUTE FUNCTION privado.turnos_al_cambiar();
DROP TRIGGER IF EXISTS turnos_unidades ON public.unidades;
CREATE TRIGGER turnos_unidades AFTER INSERT OR UPDATE OF es_activa,id_ciclo ON public.unidades FOR EACH STATEMENT EXECUTE FUNCTION privado.turnos_al_cambiar();

-- El motivo de una cancelación solo lo ve Directiva.
CREATE OR REPLACE FUNCTION public.turnos_listar() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'No tienes permiso.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object(
 'orden',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_unidad',u.id_unidad,'nombre',u.nombre) ORDER BY o.orden,o.id_unidad),'[]') FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) JOIN public.ciclos c ON c.id_ciclo=u.id_ciclo AND c.es_activo WHERE u.es_activa),
 'turnos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'fecha',r.fecha,'hora',to_char(r.hora,'HH24:MI'),'nombre',r.nombre,'cancelada',r.estado='anulada','id_unidad',u.id_unidad,'unidad',u.nombre,
  'mia',u.id_unidad IS NOT NULL AND u.id_unidad IS NOT DISTINCT FROM (SELECT yo.id_unidad FROM public.usuarios yo WHERE yo.id_usuario=privado.mi_id()),
  'motivo',CASE WHEN r.estado='anulada' AND privado.es_directiva() THEN (SELECT b.datos->>'motivo' FROM privado.bitacora_reuniones b WHERE b.reunion=r.id AND b.accion='anular' ORDER BY b.fecha DESC LIMIT 1) END) ORDER BY r.fecha,r.hora,r.numero),'[]')
  FROM privado.reuniones r JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo LEFT JOIN privado.turnos t ON t.id_reunion=r.id LEFT JOIN public.unidades u ON u.id_unidad=t.id_unidad
  WHERE r.tipo='regular' AND NOT r.eliminado AND NOT privado.turno_pasado(r.id)));
END $$;

-- Quién dirige cada reunión del rango, para la agenda: {reunión: unidad}.
CREATE OR REPLACE FUNCTION public.turnos_agenda(p_desde date,p_hasta date) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_object_agg(r.id,u.nombre),'{}') FROM privado.turnos t JOIN privado.reuniones r ON r.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN public.unidades u ON u.id_unidad=t.id_unidad
 WHERE privado.mi_id() IS NOT NULL AND r.fecha BETWEEN p_desde AND p_hasta AND r.tipo='regular' AND r.estado<>'anulada' AND NOT r.eliminado;
$$;

-- El turno de mi unidad en los próximos 7 días, o nulo.
CREATE OR REPLACE FUNCTION public.mi_turno() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT jsonb_build_object('id',r.id,'fecha',r.fecha,'hora',to_char(r.hora,'HH24:MI'),'nombre',r.nombre,'unidad',u.nombre)
 FROM public.usuarios yo JOIN public.unidades u ON u.id_unidad=yo.id_unidad JOIN privado.turnos t ON t.id_unidad=u.id_unidad JOIN privado.reuniones r ON r.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo
 WHERE yo.id_usuario=privado.mi_id() AND r.estado<>'anulada' AND NOT r.eliminado AND r.tipo='regular'
 AND r.fecha-(now() AT TIME ZONE 'America/Mexico_City')::date BETWEEN 0 AND 7 ORDER BY r.fecha,r.hora LIMIT 1;
$$;

-- Recibe todas las unidades, de primera a última.
CREATE OR REPLACE FUNCTION public.turnos_ordenar(p_ids uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE actuales uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva organiza los turnos.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);
 SELECT coalesce(array_agg(o.id_unidad ORDER BY o.id_unidad),'{}') INTO actuales FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) JOIN public.ciclos c ON c.id_ciclo=u.id_ciclo AND c.es_activo WHERE u.es_activa;
 IF actuales IS DISTINCT FROM (SELECT coalesce(array_agg(i ORDER BY i),'{}') FROM unnest(p_ids) i) THEN
  RAISE EXCEPTION 'Las unidades cambiaron. Revisa la lista y vuelve a ordenarla.' USING ERRCODE='40001';END IF;
 UPDATE privado.turnos_orden o SET orden=n.orden FROM unnest(p_ids) WITH ORDINALITY n(id,orden) WHERE o.id_unidad=n.id;
 PERFORM privado.turnos_repartir(true);
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'turnos_ordenar',jsonb_build_object('orden',p_ids));
END $$;

-- p_de y p_otra son lo que se veía en pantalla: si ya cambió, no se intercambia a ciegas.
-- Se cambia con el turno siguiente de la otra unidad; si no tiene, con el anterior, y si no, con el que aún no tiene fecha.
CREATE OR REPLACE FUNCTION public.turnos_intercambiar(p_reunion uuid,p_de uuid,p_unidad uuid,p_otra uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE a privado.turnos%ROWTYPE; b privado.turnos%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva organiza los turnos.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(hashtextextended('turnos',52));
 SELECT t.* INTO a FROM privado.turnos t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo WHERE t.id_reunion=p_reunion AND NOT privado.turno_pasado(p_reunion);
 IF a.posicion IS NULL OR a.id_unidad IS DISTINCT FROM p_de THEN RAISE EXCEPTION 'Los turnos cambiaron. Revisa la lista.' USING ERRCODE='40001';END IF;
 IF p_unidad IS NULL OR p_unidad=p_de OR NOT EXISTS(SELECT 1 FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) WHERE o.id_unidad=p_unidad AND u.id_ciclo=a.id_ciclo AND u.es_activa) THEN
  RAISE EXCEPTION 'Elige otra unidad activa.' USING ERRCODE='22023';END IF;
 WHILE NOT EXISTS(SELECT 1 FROM privado.turnos t WHERE t.id_ciclo=a.id_ciclo AND t.id_unidad=p_unidad AND (t.id_reunion IS NULL OR NOT privado.turno_pasado(t.id_reunion))) LOOP PERFORM privado.turno_agregar(a.id_ciclo,NULL);END LOOP;
 SELECT t.* INTO b FROM privado.turnos t WHERE t.id_ciclo=a.id_ciclo AND t.id_unidad=p_unidad AND (t.id_reunion IS NULL OR NOT privado.turno_pasado(t.id_reunion))
 ORDER BY t.id_reunion IS NULL,t.posicion<a.posicion,abs(t.posicion-a.posicion) LIMIT 1;
 IF b.id_reunion IS DISTINCT FROM p_otra THEN RAISE EXCEPTION 'Los turnos cambiaron. Revisa la lista.' USING ERRCODE='40001';END IF;
 UPDATE privado.turnos SET id_unidad=CASE WHEN posicion=a.posicion THEN p_unidad ELSE p_de END WHERE id_ciclo=a.id_ciclo AND posicion IN(a.posicion,b.posicion);
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'turnos_intercambiar',jsonb_build_object('reunion',p_reunion,'de',p_de,'a',p_unidad,'otra',p_otra));
END $$;

REVOKE ALL ON FUNCTION privado.turno_pasado(uuid),privado.turno_agregar(uuid,uuid),privado.turnos_repartir(boolean),privado.turnos_al_cambiar() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.turnos_listar(),public.turnos_agenda(date,date),public.mi_turno(),public.turnos_ordenar(uuid[]),public.turnos_intercambiar(uuid,uuid,uuid,uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.turnos_listar(),public.turnos_agenda(date,date),public.mi_turno(),public.turnos_ordenar(uuid[]),public.turnos_intercambiar(uuid,uuid,uuid,uuid) TO authenticated;

-- Las reuniones ya programadas reciben su turno al aplicar esta migración.
SELECT privado.turnos_repartir();
INSERT INTO privado.migraciones(version) VALUES('052_turnos_programa') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
