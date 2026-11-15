-- Periodos personalizados, cierre anticipado y anuncios por integrante.
BEGIN;
SET LOCAL lock_timeout='5s';
SELECT pg_advisory_xact_lock(728401);
SELECT pg_advisory_xact_lock(728402);
SELECT pg_advisory_xact_lock(728403);
SELECT pg_advisory_xact_lock(728404);
DO $$ BEGIN IF NOT EXISTS(SELECT 1 FROM privado.migraciones WHERE version='028_perfiles_independientes') THEN RAISE EXCEPTION 'Aplica primero 028.';END IF;END $$;

CREATE OR REPLACE FUNCTION public.competencia_guardar(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p privado.competencia_periodos%ROWTYPE; vista jsonb; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion) THEN
 IF p_accion IN ('captura','cerrar_puntajes','reabrir_puntajes') THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid);END IF;
 IF p_accion IN ('finalizar','finalizar_ciclo') THEN
 vista:=public.periodo_previsualizar(CASE WHEN p_accion='finalizar' THEN (p_datos->>'periodo')::uuid ELSE NULL END);
 IF NOT (vista->>'puede_cerrar')::boolean THEN RAISE EXCEPTION '%',vista->>'bloqueo' USING ERRCODE='22023';END IF;
 IF p_datos->>'revision' IS DISTINCT FROM vista->>'revision' THEN RAISE EXCEPTION 'Los resultados cambiaron. Revisa la vista previa nuevamente.' USING ERRCODE='40001';END IF;
 END IF;
 IF p_accion='finalizar' THEN
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid;
 IF p.id IS NOT NULL AND p.corte IS NULL THEN
 UPDATE privado.competencia_periodos SET hasta=least(hasta,(now() AT TIME ZONE 'America/Mexico_City')::date) WHERE id=p.id;
 END IF;
 END IF;
 IF p_accion='finalizar_ciclo' AND EXISTS(SELECT 1 FROM privado.competencia_periodos WHERE id_ciclo=(p_datos->>'id_ciclo')::uuid AND corte IS NULL) THEN RAISE EXCEPTION 'Cierra todos los periodos antes de publicar el resultado anual.' USING ERRCODE='22023';END IF;
 END IF;
 PERFORM privado.competencia_guardar_025(p_operacion,p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.ganadores_periodo(p_ranking jsonb) RETURNS jsonb
LANGUAGE sql IMMUTABLE SET search_path='' AS $$
 SELECT jsonb_object_agg(categoria,coalesce((SELECT jsonb_agg(f ORDER BY f->>'nombre') FROM jsonb_array_elements(coalesce(p_ranking->clave,'[]')) f
 WHERE (f->>'puntos')::numeric>0 AND (f->>'puntos')::numeric=(SELECT max((x->>'puntos')::numeric) FROM jsonb_array_elements(coalesce(p_ranking->clave,'[]')) x)),'[]'))
 FROM (VALUES ('conquistadores','individual'),('consejeros','consejeros'),('unidades','unidades')) categorias(categoria,clave);
$$;

CREATE OR REPLACE FUNCTION public.periodo_previsualizar(p_periodo uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; anio int; p privado.competencia_periodos%ROWTYPE; inicio date; fin date; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 resultado jsonb; pendientes jsonb; bloqueo text; contenido jsonb;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva puede consultar la vista previa.' USING ERRCODE='42501';END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'Crea primero un ciclo en Administración → Ciclos.' USING ERRCODE='22023';END IF;
 IF p_periodo IS NULL THEN
 inicio:=make_date(anio,1,1);fin:=make_date(anio,12,31);
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos WHERE id_ciclo=ciclo AND corte IS NULL) THEN bloqueo:='Cierra todos los periodos antes de publicar el resultado anual.';END IF;
 ELSE
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=p_periodo AND id_ciclo=ciclo;
 IF p.id IS NULL THEN RAISE EXCEPTION 'Periodo no disponible.' USING ERRCODE='22023';END IF;
 inicio:=p.desde;fin:=CASE WHEN p.corte IS NOT NULL THEN p.hasta ELSE least(p.hasta,hoy) END;
 IF p.corte IS NOT NULL THEN bloqueo:='El periodo ya está cerrado.';
 ELSIF inicio>hoy THEN bloqueo:='El periodo aún no comienza.';
 ELSIF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id AND fecha>fin) THEN bloqueo:='Hay puntajes guardados en fechas futuras. Corrige esas capturas antes del cierre anticipado para conservar su periodo.';END IF;
 END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN bloqueo:='El ciclo ya está cerrado.';END IF;
 resultado:=privado.competencia_ranking(ciclo,inicio,greatest(inicio,fin),true)-'destacados';
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha) ORDER BY r.fecha,r.id),'[]') INTO pendientes
 FROM privado.reuniones r LEFT JOIN privado.competencia_hojas h ON h.reunion=r.id
 WHERE r.id_ciclo=ciclo AND r.tipo='regular' AND NOT r.eliminado AND r.estado<>'anulada' AND r.fecha BETWEEN inicio AND fin AND NOT coalesce(h.cerrado,false);
 contenido:=jsonb_build_object('id_ciclo',ciclo,'periodo',p_periodo,'nombre',coalesce(p.nombre,'Ciclo '||anio),'desde',inicio,'hasta',fin,'hasta_prevista',p.hasta,'anual',p_periodo IS NULL,
 'anticipado',p_periodo IS NOT NULL AND fin<p.hasta,'resultados',resultado,'ganadores',privado.ganadores_periodo(resultado),'pendientes',pendientes,'bloqueo',bloqueo,'puede_cerrar',bloqueo IS NULL);
 RETURN contenido||jsonb_build_object('revision',md5(contenido::text));
END $$;

CREATE TABLE IF NOT EXISTS privado.resultados_publicaciones(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),id_ciclo uuid NOT NULL,nombre text NOT NULL,desde date NOT NULL,hasta date NOT NULL,
 anual boolean NOT NULL,corte uuid,creado_en timestamptz NOT NULL DEFAULT now(),publicado_hasta timestamptz,retirado_en timestamptz,ganadores jsonb NOT NULL
);
CREATE TABLE IF NOT EXISTS privado.resultados_lecturas(
 publicacion uuid NOT NULL REFERENCES privado.resultados_publicaciones(id) ON DELETE CASCADE,
 id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario),aviso_visto timestamptz,notificacion_leida timestamptz,
 PRIMARY KEY(publicacion,id_usuario)
);
ALTER TABLE privado.resultados_publicaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.resultados_lecturas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.resultados_publicaciones,privado.resultados_lecturas FROM PUBLIC,anon,authenticated;
CREATE UNIQUE INDEX IF NOT EXISTS resultados_publicacion_corte ON privado.resultados_publicaciones(corte) WHERE corte IS NOT NULL;
CREATE INDEX IF NOT EXISTS resultados_publicacion_fecha ON privado.resultados_publicaciones(creado_en DESC);

CREATE OR REPLACE FUNCTION privado.registrar_publicacion_resultados() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ranking jsonb; BEGIN
 IF TG_OP='INSERT' THEN
 ranking:=privado.competencia_ranking(NEW.id_ciclo,NEW.desde,NEW.hasta,true);
 IF TG_TABLE_NAME='competencia_cortes' THEN
 INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,corte,publicado_hasta,ganadores)
 VALUES(NEW.id_ciclo,NEW.nombre,NEW.desde,NEW.hasta,false,NEW.id,NEW.publicado_hasta,privado.ganadores_periodo(ranking));
 ELSE
 INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,ganadores)
 VALUES(NEW.id_ciclo,'Ciclo '||(SELECT anio FROM public.ciclos WHERE id_ciclo=NEW.id_ciclo),NEW.desde,NEW.hasta,true,privado.ganadores_periodo(ranking));
 END IF;
 ELSIF TG_TABLE_NAME='competencia_cortes' THEN
 IF TG_OP='DELETE' THEN UPDATE privado.resultados_publicaciones SET retirado_en=now() WHERE corte=OLD.id;
 ELSE UPDATE privado.resultados_publicaciones SET publicado_hasta=NEW.publicado_hasta WHERE corte=NEW.id;END IF;
 ELSE UPDATE privado.resultados_publicaciones SET retirado_en=now() WHERE id_ciclo=OLD.id_ciclo AND anual AND retirado_en IS NULL;
 END IF;
 RETURN coalesce(NEW,OLD);
END $$;
DROP TRIGGER IF EXISTS resultados_anuncio_periodo ON privado.competencia_cortes;
CREATE TRIGGER resultados_anuncio_periodo AFTER INSERT OR UPDATE OF publicado_hasta OR DELETE ON privado.competencia_cortes FOR EACH ROW EXECUTE FUNCTION privado.registrar_publicacion_resultados();
DROP TRIGGER IF EXISTS resultados_anuncio_anual ON privado.competencia_finales;
CREATE TRIGGER resultados_anuncio_anual AFTER INSERT OR DELETE ON privado.competencia_finales FOR EACH ROW EXECUTE FUNCTION privado.registrar_publicacion_resultados();

-- Conserva publicaciones existentes, sin volver a crear avisos al repetir la migración.
INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,corte,creado_en,publicado_hasta,ganadores)
SELECT c.id_ciclo,c.nombre,c.desde,c.hasta,false,c.id,c.creado_en,c.publicado_hasta,privado.ganadores_periodo(privado.competencia_ranking(c.id_ciclo,c.desde,c.hasta,true))
FROM privado.competencia_cortes c WHERE NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones p WHERE p.corte=c.id);
INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,creado_en,ganadores)
SELECT f.id_ciclo,'Ciclo '||c.anio,f.desde,f.hasta,true,f.creado_en,privado.ganadores_periodo(privado.competencia_ranking(f.id_ciclo,f.desde,f.hasta,true))
FROM privado.competencia_finales f JOIN public.ciclos c USING(id_ciclo) WHERE NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones p WHERE p.id_ciclo=f.id_ciclo AND p.anual AND p.retirado_en IS NULL);

CREATE OR REPLACE FUNCTION public.resultados_notificaciones() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE usuario uuid:=privado.mi_id();BEGIN
 IF usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'corte',p.corte,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',p.anual,'creado_en',p.creado_en,'publicado_hasta',p.publicado_hasta,
 'vigente',p.retirado_en IS NULL AND coalesce(c.es_activo,false) AND (p.anual OR p.publicado_hasta>now()),'retirada',p.retirado_en IS NOT NULL,
 'vista',l.aviso_visto IS NOT NULL,'leida',l.notificacion_leida IS NOT NULL,
 'ganadores',CASE WHEN p.retirado_en IS NULL AND c.es_activo AND (p.anual OR p.publicado_hasta>now()) THEN p.ganadores ELSE NULL END) ORDER BY p.creado_en DESC,p.id)
 FROM privado.resultados_publicaciones p LEFT JOIN public.ciclos c USING(id_ciclo) LEFT JOIN privado.resultados_lecturas l ON l.publicacion=p.id AND l.id_usuario=usuario),'[]');
END $$;

CREATE OR REPLACE FUNCTION public.resultados_marcar(p_publicacion uuid,p_tipo text) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE usuario uuid:=privado.mi_id();filas int; BEGIN
 IF usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_tipo NOT IN ('aviso','notificacion') OR p_tipo IS NULL THEN RAISE EXCEPTION 'Acción no válida.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones WHERE id=p_publicacion) THEN RETURN false;END IF;
 IF p_tipo='aviso' THEN
 IF NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones p JOIN public.ciclos c USING(id_ciclo) WHERE p.id=p_publicacion AND c.es_activo AND p.retirado_en IS NULL AND (p.anual OR p.publicado_hasta>now())) THEN RETURN false;END IF;
 INSERT INTO privado.resultados_lecturas(publicacion,id_usuario,aviso_visto) VALUES(p_publicacion,usuario,now())
 ON CONFLICT(publicacion,id_usuario) DO UPDATE SET aviso_visto=now() WHERE privado.resultados_lecturas.aviso_visto IS NULL;
 ELSE
 INSERT INTO privado.resultados_lecturas(publicacion,id_usuario,notificacion_leida) VALUES(p_publicacion,usuario,now())
 ON CONFLICT(publicacion,id_usuario) DO UPDATE SET notificacion_leida=now();
 END IF;
 GET DIAGNOSTICS filas=ROW_COUNT;RETURN filas>0;
END $$;

CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE j jsonb; p privado.competencia_periodos%ROWTYPE; actual privado.competencia_periodos%ROWTYPE; ciclo uuid; anio int; r privado.reuniones%ROWTYPE; BEGIN
 IF p_seccion='cortes' AND NOT EXISTS(SELECT 1 FROM public.ciclos WHERE es_activo) THEN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('admin',true,'id_ciclo',NULL,'anio',extract(year FROM now() AT TIME ZONE 'America/Mexico_City')::int,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'periodos','[]'::jsonb,'cortes','[]'::jsonb,'reuniones','[]'::jsonb,'api_version',22,'vista_version',25,'periodos_version',26,'gestion_periodos_version',29);
 END IF;

 j:=privado.competencia_vista_025(p_reunion,p_desde,p_hasta,p_seccion);
 ciclo:=(j->>'id_ciclo')::uuid;anio:=(j->>'anio')::int;
 SELECT * INTO actual FROM privado.competencia_periodos WHERE id_ciclo=ciclo AND (now() AT TIME ZONE 'America/Mexico_City')::date BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodos_version',26,'periodo_actual',CASE WHEN actual.id IS NOT NULL THEN jsonb_build_object('id',actual.id,'nombre',actual.nombre,'desde',actual.desde,'hasta',actual.hasta,'cerrado',actual.corte IS NOT NULL) END);
 IF p_reunion IS NOT NULL AND j->'captura'<>'null'::jsonb THEN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id_ciclo=r.id_ciclo AND r.fecha BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodo_captura',CASE WHEN p.id IS NOT NULL THEN jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) END);
 j:=jsonb_set(j,'{captura}',(j->'captura')||jsonb_build_object('periodo_bloqueado',p.id IS NULL OR p.corte IS NOT NULL OR coalesce((j->>'ciclo_finalizado')::boolean,false)));
 END IF;
 IF p_seccion IN ('resultados','todo') THEN
 j:=j||jsonb_build_object('destacados_periodo',jsonb_build_object('destacados',CASE WHEN actual.id IS NOT NULL THEN privado.competencia_ranking(ciclo,actual.desde,actual.hasta,false)->'destacados' ELSE '[]'::jsonb END));
 IF privado.es_directiva() THEN
 j:=j||jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(to_jsonb(pp) ORDER BY pp.desde) FROM privado.competencia_periodos pp WHERE pp.id_ciclo=ciclo),'[]'));
 IF p_desde IS NULL AND actual.id IS NOT NULL THEN
 j:=j||jsonb_build_object('desde',actual.desde,'hasta',actual.hasta,'resultados',privado.competencia_ranking(ciclo,actual.desde,actual.hasta,true));
 END IF;END IF;
 END IF;
 RETURN j||jsonb_build_object('gestion_periodos_version',29);
END $function$;

CREATE OR REPLACE FUNCTION public.resultados_detalle(p_publicacion uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE p privado.resultados_publicaciones%ROWTYPE;BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 SELECT r.* INTO p FROM privado.resultados_publicaciones r JOIN public.ciclos c USING(id_ciclo)
 WHERE r.id=p_publicacion AND c.es_activo AND r.retirado_en IS NULL AND (r.anual OR r.publicado_hasta>now());
 IF p.id IS NULL THEN RAISE EXCEPTION 'Esta publicación terminó o fue retirada.' USING ERRCODE='22023';END IF;
 RETURN jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',p.anual,'publicado_hasta',p.publicado_hasta,
 'resultados',privado.competencia_ranking(p.id_ciclo,p.desde,p.hasta,true)-'destacados','ganadores',p.ganadores);
END $$;
REVOKE ALL ON FUNCTION public.resultados_detalle(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.resultados_detalle(uuid) TO authenticated;
REVOKE ALL ON FUNCTION privado.ganadores_periodo(jsonb),privado.registrar_publicacion_resultados() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.periodo_previsualizar(uuid),public.resultados_notificaciones(),public.resultados_marcar(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.periodo_previsualizar(uuid),public.resultados_notificaciones(),public.resultados_marcar(uuid,text) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('029_periodos_publicaciones') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
