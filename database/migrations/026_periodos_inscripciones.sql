-- 026: periodos obligatorios e inscripciones explícitas por ciclo.
-- Ejecutar después de 025. Conserva integrantes, cuentas e historial.
BEGIN;
SET LOCAL lock_timeout='5s';
SELECT pg_advisory_xact_lock(728401);
SELECT pg_advisory_xact_lock(728402);
SELECT pg_advisory_xact_lock(728403);
SELECT pg_advisory_xact_lock(728404);
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.migraciones WHERE version='025_lecturas_por_vista') THEN RAISE EXCEPTION 'Aplica primero 025_lecturas_por_vista.sql'; END IF;
END $$;
ALTER TABLE privado.inscripciones ADD COLUMN IF NOT EXISTS fecha_incorporacion date;
ALTER TABLE privado.inscripciones ADD COLUMN IF NOT EXISTS fecha_baja date;
UPDATE privado.inscripciones i SET fecha_incorporacion=make_date(c.anio,1,1) FROM public.ciclos c WHERE c.id_ciclo=i.id_ciclo AND i.fecha_incorporacion IS NULL;
ALTER TABLE privado.inscripciones ALTER COLUMN fecha_incorporacion SET NOT NULL;
CREATE TABLE IF NOT EXISTS privado.inscripcion_tramos(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),id_usuario uuid NOT NULL,id_ciclo uuid NOT NULL,
 desde date NOT NULL,hasta date, CHECK(hasta IS NULL OR hasta>=desde),
 FOREIGN KEY(id_usuario,id_ciclo) REFERENCES privado.inscripciones(id_usuario,id_ciclo)
);
CREATE INDEX IF NOT EXISTS inscripcion_tramos_fecha ON privado.inscripcion_tramos(id_ciclo,id_usuario,desde,hasta);
ALTER TABLE privado.inscripcion_tramos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.inscripcion_tramos FROM PUBLIC,anon,authenticated;
INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde,hasta)
 SELECT i.id_usuario,i.id_ciclo,i.fecha_incorporacion,CASE WHEN NOT i.activo THEN least(make_date(c.anio,12,31),greatest(i.fecha_incorporacion,(now() AT TIME ZONE 'America/Mexico_City')::date)) END
 FROM privado.inscripciones i JOIN public.ciclos c USING(id_ciclo)
 WHERE NOT EXISTS(SELECT 1 FROM privado.inscripcion_tramos t WHERE t.id_usuario=i.id_usuario AND t.id_ciclo=i.id_ciclo);
CREATE OR REPLACE FUNCTION privado.participa_ciclo(p_usuario uuid,p_ciclo uuid,p_fecha date) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM privado.inscripcion_tramos t WHERE t.id_usuario=p_usuario AND t.id_ciclo=p_ciclo AND p_fecha>=t.desde AND (t.hasta IS NULL OR p_fecha<t.hasta));
$$;
-- Registrar/editar un perfil no crea inscripciones. Actualiza únicamente la proyección vigente.
CREATE OR REPLACE FUNCTION privado.sincronizar_inscripcion() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 UPDATE privado.inscripciones SET id_unidad=NEW.id_unidad,id_clase=NEW.id_clase,rol=NEW.rol,
 nombre_unidad=(SELECT nombre FROM public.unidades WHERE id_unidad=NEW.id_unidad),
 nombre_clase=(SELECT nombre FROM public.clases WHERE id_clase=NEW.id_clase)
 WHERE id_usuario=NEW.id_usuario AND id_ciclo=NEW.id_ciclo AND activo;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS alta_incorporar_reuniones ON public.usuarios;
CREATE OR REPLACE FUNCTION privado.filtrar_convocatoria_ciclo() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; dia date; BEGIN
 IF TG_TABLE_NAME='convocados' THEN SELECT id_ciclo,fecha INTO ciclo,dia FROM privado.reuniones WHERE id=NEW.reunion;
 ELSE SELECT id_ciclo,fecha INTO ciclo,dia FROM privado.cuota_periodos WHERE id=NEW.periodo; END IF;
 IF NOT privado.participa_ciclo(NEW.id_usuario,ciclo,dia) THEN RETURN NULL; END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS inscripcion_convocatoria ON privado.convocados;
CREATE TRIGGER inscripcion_convocatoria BEFORE INSERT ON privado.convocados FOR EACH ROW EXECUTE FUNCTION privado.filtrar_convocatoria_ciclo();
DROP TRIGGER IF EXISTS inscripcion_cargo ON privado.cuota_cargos;
CREATE TRIGGER inscripcion_cargo BEFORE INSERT ON privado.cuota_cargos FOR EACH ROW EXECUTE FUNCTION privado.filtrar_convocatoria_ciclo();
-- Las reuniones programadas no generan cargos ni faltas antes de la incorporación.
CREATE OR REPLACE FUNCTION privado.incorporar_integrante_pendientes(p_usuario UUID,p_desde DATE)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE u public.usuarios%ROWTYPE; r RECORD; nombre_unidad TEXT; filas INTEGER;
BEGIN
 PERFORM pg_advisory_xact_lock(728401);
 PERFORM pg_advisory_xact_lock(728402);
 PERFORM pg_advisory_xact_lock(728403);
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=p_usuario;
 IF NOT EXISTS(SELECT 1 FROM privado.inscripciones i WHERE i.id_usuario=p_usuario AND i.id_ciclo=u.id_ciclo AND i.activo) OR u.id_usuario IS NULL OR NOT u.es_activo OR u.rol='directiva'
 OR NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=u.id_ciclo AND es_activo) THEN RETURN; END IF;
 SELECT coalesce((SELECT nombre FROM public.unidades WHERE id_unidad=u.id_unidad),'Sin unidad') INTO nombre_unidad;
 FOR r IN SELECT * FROM privado.reuniones
 WHERE id_ciclo=u.id_ciclo AND fecha>=p_desde AND tipo='regular'
 AND NOT eliminado AND NOT importada AND estado<>'anulada' ORDER BY fecha,id LOOP
  IF r.estado='borrador' THEN
   INSERT INTO privado.convocados(reunion,id_usuario,id_unidad,unidad)
   VALUES(r.id,u.id_usuario,u.id_unidad,nombre_unidad) ON CONFLICT DO NOTHING;
   GET DIAGNOSTICS filas=ROW_COUNT;
   IF filas>0 THEN
    INSERT INTO privado.unidades_revisadas(reunion,clave,nombre,revisada)
    VALUES(r.id,coalesce(u.id_unidad::text,'sin-unidad'),nombre_unidad,false)
    ON CONFLICT(reunion,clave) DO UPDATE SET revisada=false;
    UPDATE privado.reuniones SET version=version+1 WHERE id=r.id;
    INSERT INTO privado.bitacora_reuniones(reunion,auth_id,accion,datos)
    VALUES(r.id,auth.uid(),'incorporar',jsonb_build_object('id_usuario',u.id_usuario,'motivo','Alta en reunión pendiente'));
   END IF;
  END IF;
  -- El cierre de cuotas es independiente del pase de asistencia y se realiza por unidad.
  IF u.rol IN ('conquistador','capitan','subcapitan') AND EXISTS(
   SELECT 1 FROM privado.cuota_periodos p WHERE p.id=r.periodo_cuota AND p.actividad=r.id
   AND NOT p.cancelado AND NOT p.legado
  ) AND NOT EXISTS(
   SELECT 1 FROM privado.cuota_cargos c WHERE c.periodo=r.periodo_cuota
   AND c.id_unidad IS NOT DISTINCT FROM u.id_unidad AND c.cerrado
  ) THEN
   INSERT INTO privado.cuota_cargos(periodo,id_usuario,id_unidad,importe)
   VALUES(r.periodo_cuota,u.id_usuario,u.id_unidad,1000) ON CONFLICT DO NOTHING;
   GET DIAGNOSTICS filas=ROW_COUNT;
   IF filas>0 THEN
    INSERT INTO privado.cuota_cuentas(id_usuario,id_ciclo) VALUES(u.id_usuario,u.id_ciclo)
    ON CONFLICT(id_usuario,id_ciclo) DO UPDATE SET version=privado.cuota_cuentas.version+1;
   END IF;
  END IF;
 END LOOP;
END $$;

-- Guarda las implementaciones anteriores como helpers sin acceso RPC.
DO $$ BEGIN
 IF to_regprocedure('privado.organizacion_guardar_025(text,jsonb)') IS NULL THEN
 ALTER FUNCTION public.organizacion_guardar(text,jsonb) RENAME TO organizacion_guardar_025;
 ALTER FUNCTION public.organizacion_guardar_025(text,jsonb) SET SCHEMA privado;
 ALTER FUNCTION public.organizacion_panel(uuid) RENAME TO organizacion_panel_025;
 ALTER FUNCTION public.organizacion_panel_025(uuid) SET SCHEMA privado;
 ALTER FUNCTION public.competencia_guardar(uuid,text,jsonb) RENAME TO competencia_guardar_025;
 ALTER FUNCTION public.competencia_guardar_025(uuid,text,jsonb) SET SCHEMA privado;
 ALTER FUNCTION public.reunion_integrada_guardar(uuid,text,jsonb) RENAME TO reunion_integrada_guardar_025;
 ALTER FUNCTION public.reunion_integrada_guardar_025(uuid,text,jsonb) SET SCHEMA privado;
 ALTER FUNCTION public.competencia_vista(uuid,date,date,text) RENAME TO competencia_vista_025;
 ALTER FUNCTION public.competencia_vista_025(uuid,date,date,text) SET SCHEMA privado;
 END IF;
END $$;
CREATE OR REPLACE FUNCTION public.organizacion_panel(p_ciclo uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE p jsonb; ciclo uuid; BEGIN
 p:=privado.organizacion_panel_025(p_ciclo);ciclo:=(p->>'id_ciclo')::uuid;
 p:=jsonb_set(p,'{integrantes}',coalesce((SELECT jsonb_agg(x||jsonb_build_object('fecha_incorporacion',i.fecha_incorporacion,'fecha_baja',i.fecha_baja,'inscrito',i.activo,'activo_club',u.es_activo)) FROM jsonb_array_elements(p->'integrantes') x JOIN privado.inscripciones i ON i.id_usuario=(x->>'id_usuario')::uuid AND i.id_ciclo=ciclo JOIN public.usuarios u USING(id_usuario)),'[]'));
 IF privado.es_directiva() THEN
 p:=p||jsonb_build_object('catalogo_integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'rol',coalesce(i.rol,u.rol),'activo_club',u.es_activo,'version',u.version_perfil,'inscrito',coalesce(i.activo,false),'fecha_incorporacion',i.fecha_incorporacion,'fecha_baja',i.fecha_baja,'id_unidad',i.id_unidad,'id_clase',i.id_clase) ORDER BY u.apellido,u.nombres) FROM public.usuarios u LEFT JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.id_ciclo=ciclo),'[]'));
 END IF;
 RETURN p||jsonb_build_object('ciclos_version',26);
END $$;
CREATE OR REPLACE FUNCTION public.organizacion_guardar(p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; nuevo uuid; u public.usuarios%ROWTYPE; i privado.inscripciones%ROWTYPE; dia date; anio int; ids uuid[]; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() AND p_accion IN ('inscribir','baja','ciclo','asignar') THEN RAISE EXCEPTION 'Solo Directiva administra inscripciones y ciclos.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'Cambió el ciclo. Actualiza.' USING ERRCODE='40001';END IF;
 IF p_accion='ciclo' THEN
 IF NOT EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'Finaliza y publica el ciclo actual antes de iniciar otro.' USING ERRCODE='22023'; END IF;
 IF jsonb_typeof(p_datos->'integrantes') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Selecciona los integrantes del nuevo ciclo.' USING ERRCODE='22023';END IF;
 SELECT coalesce(array_agg(value::uuid),'{}') INTO ids FROM jsonb_array_elements_text(p_datos->'integrantes');
 IF EXISTS(SELECT 1 FROM unnest(ids) x WHERE NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=x AND es_activo)) THEN RAISE EXCEPTION 'Selecciona integrantes activos en el club.' USING ERRCODE='22023';END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
 SELECT id_ciclo INTO nuevo FROM public.ciclos WHERE es_activo;
 FOR u IN SELECT * FROM public.usuarios WHERE id_usuario=ANY(ids) LOOP
 INSERT INTO privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) VALUES(u.id_usuario,nuevo,u.rol,true,make_date((p_datos->>'anio')::int,1,1));
 INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde) VALUES(u.id_usuario,nuevo,make_date((p_datos->>'anio')::int,1,1));
 END LOOP;
 -- Invalida pendientes de otro ciclo sin modificar sus movimientos históricos.
 UPDATE privado.cuota_epoca SET token=gen_random_uuid(),exigir=true;
 RETURN;
 ELSIF p_accion IN ('inscribir','baja') THEN
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=(p_datos->>'id')::uuid FOR UPDATE;
 IF u.id_usuario IS NULL OR u.version_perfil IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'El integrante cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 SELECT * INTO i FROM privado.inscripciones WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 dia:=coalesce(nullif(p_datos->>'fecha','')::date,hoy);
 IF dia<make_date(anio,1,1) OR dia>make_date(anio,12,31) THEN RAISE EXCEPTION 'La fecha debe pertenecer al ciclo.' USING ERRCODE='22023';END IF;
 IF p_accion='inscribir' THEN
 IF NOT u.es_activo OR coalesce(i.activo,false) THEN RAISE EXCEPTION 'El integrante debe estar activo en el club y sin inscripción activa.' USING ERRCODE='22023';END IF;
 IF i.fecha_baja IS NOT NULL AND dia<i.fecha_baja THEN RAISE EXCEPTION 'La reincorporación no puede preceder a la baja.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) VALUES(u.id_usuario,ciclo,CASE WHEN u.rol='capitan' THEN 'conquistador' ELSE u.rol END,true,dia)
 ON CONFLICT(id_usuario,id_ciclo) DO UPDATE SET activo=true,fecha_baja=NULL;
 INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde) VALUES(u.id_usuario,ciclo,dia);
 IF u.rol<>'directiva' AND coalesce(p_datos->>'rol','conquistador') NOT IN ('conquistador','consejero','capitan') THEN RAISE EXCEPTION 'Selecciona un cargo válido.' USING ERRCODE='22023';END IF;
 UPDATE public.usuarios SET id_ciclo=ciclo,id_unidad=CASE WHEN u.rol='directiva' THEN NULL ELSE nullif(p_datos->>'unidad','')::uuid END,id_clase=CASE WHEN u.rol='directiva' THEN NULL ELSE nullif(p_datos->>'clase','')::uuid END,rol=CASE WHEN u.rol='directiva' THEN 'directiva' ELSE coalesce(p_datos->>'rol','conquistador') END WHERE id_usuario=u.id_usuario;
 PERFORM privado.incorporar_integrante_pendientes(u.id_usuario,dia);
 ELSE
 IF NOT coalesce(i.activo,false) OR dia<>hoy OR dia<i.fecha_incorporacion THEN RAISE EXCEPTION 'La baja se registra con fecha de hoy, dentro de una inscripción activa.' USING ERRCODE='22023';END IF;
 -- No se borran reuniones evaluadas ni pagos. Requieren revisión antes de dar de baja.
 IF EXISTS(SELECT 1 FROM privado.competencia_marcas m JOIN privado.reuniones r ON r.id=m.reunion WHERE m.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia)
 OR EXISTS(SELECT 1 FROM privado.cuota_aplicaciones a JOIN privado.cuota_cargos c ON c.periodo=a.periodo AND c.id_usuario=a.id_usuario JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia)
 OR EXISTS(SELECT 1 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia AND c.cerrado)
 OR EXISTS(SELECT 1 FROM privado.convocados c JOIN privado.reuniones r ON r.id=c.reunion WHERE c.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia AND (r.estado='cerrada' OR c.estado<>'falta')) THEN RAISE EXCEPTION 'Hay registros desde esa fecha. Elige una baja posterior para conservarlos.' USING ERRCODE='22023'; END IF;
 DELETE FROM privado.convocados c USING privado.reuniones r WHERE c.reunion=r.id AND c.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia AND r.estado='borrador';
 DELETE FROM privado.cuota_cargos c USING privado.cuota_periodos p WHERE c.periodo=p.id AND c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia AND NOT c.cerrado;
 DELETE FROM privado.unidades_revisadas g USING privado.reuniones r WHERE g.reunion=r.id AND r.id_ciclo=ciclo AND r.fecha>=dia AND r.estado='borrador' AND NOT EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=r.id AND coalesce(c.id_unidad::text,'sin-unidad')=g.clave);
 UPDATE privado.reuniones SET version=version+1 WHERE id_ciclo=ciclo AND fecha>=dia AND estado='borrador';
 UPDATE privado.cuota_cuentas SET version=version+1 WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 UPDATE privado.inscripcion_tramos SET hasta=dia WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo AND hasta IS NULL;
 UPDATE privado.inscripciones SET activo=false,fecha_baja=dia WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 UPDATE public.usuarios SET id_unidad=NULL,id_clase=NULL,rol=CASE WHEN rol='capitan' THEN 'conquistador' ELSE rol END WHERE id_usuario=u.id_usuario;
 END IF;
 INSERT INTO privado.historial_organizacion(auth_id,accion,datos) VALUES(auth.uid(),p_accion,p_datos);RETURN;
 ELSIF p_accion='asignar' AND NOT EXISTS(SELECT 1 FROM privado.inscripciones WHERE id_usuario=(p_datos->>'id')::uuid AND id_ciclo=ciclo AND activo) THEN RAISE EXCEPTION 'Inscribe primero al integrante en el ciclo.' USING ERRCODE='22023';
 END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
END $$;
-- Una fecha pertenece como máximo a un periodo; bloqueo común también para inserciones concurrentes.
CREATE OR REPLACE FUNCTION privado.validar_periodo_026() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE anio int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 SELECT c.anio INTO anio FROM public.ciclos c WHERE c.id_ciclo=NEW.id_ciclo;
 IF NEW.desde<make_date(anio,1,1) OR NEW.hasta>make_date(anio,12,31) OR NEW.hasta<NEW.desde THEN RAISE EXCEPTION 'Las fechas del periodo deben estar dentro del ciclo.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=NEW.id_ciclo AND p.id<>NEW.id AND p.desde<=NEW.hasta AND p.hasta>=NEW.desde) THEN RAISE EXCEPTION 'Las fechas ya pertenecen a otro periodo.' USING ERRCODE='22023'; END IF;
 RETURN NEW;
END $$;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos a JOIN privado.competencia_periodos b ON a.id_ciclo=b.id_ciclo AND a.id<b.id AND a.desde<=b.hasta AND a.hasta>=b.desde) THEN RAISE EXCEPTION 'Hay periodos históricos superpuestos. Revisa sus fechas antes de aplicar 026; no se han modificado datos.';END IF;
END $$;
DROP TRIGGER IF EXISTS validar_periodo_026 ON privado.competencia_periodos;
CREATE TRIGGER validar_periodo_026 BEFORE INSERT OR UPDATE ON privado.competencia_periodos FOR EACH ROW EXECUTE FUNCTION privado.validar_periodo_026();
ALTER TABLE privado.competencia_hojas ADD COLUMN IF NOT EXISTS periodo_id uuid REFERENCES privado.competencia_periodos;
-- Conserva puntajes existentes: cada tramo histórico sin periodo recibe uno explícito.
DO $$ DECLARE c record; h record; inicio date; fin date; BEGIN
 FOR c IN SELECT * FROM public.ciclos LOOP
 FOR h IN SELECT fecha FROM privado.competencia_hojas hh WHERE hh.id_ciclo=c.id_ciclo AND NOT EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=c.id_ciclo AND hh.fecha BETWEEN p.desde AND p.hasta) ORDER BY fecha LOOP
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=c.id_ciclo AND h.fecha BETWEEN p.desde AND p.hasta) THEN CONTINUE;END IF;
 inicio:=coalesce((SELECT max(hasta)+1 FROM privado.competencia_periodos WHERE id_ciclo=c.id_ciclo AND hasta<h.fecha),make_date(c.anio,1,1));
 fin:=coalesce((SELECT min(desde)-1 FROM privado.competencia_periodos WHERE id_ciclo=c.id_ciclo AND desde>h.fecha),make_date(c.anio,12,31));
 SELECT min(fecha),max(fecha) INTO inicio,fin FROM privado.competencia_hojas WHERE id_ciclo=c.id_ciclo AND fecha BETWEEN inicio AND fin;
 INSERT INTO privado.competencia_periodos(id_ciclo,nombre,desde,hasta) VALUES(c.id_ciclo,'Histórico '||inicio||' — '||fin,inicio,fin);
 END LOOP;END LOOP;
END $$;
UPDATE privado.competencia_hojas h SET periodo_id=p.id FROM privado.competencia_periodos p WHERE p.id_ciclo=h.id_ciclo AND h.fecha BETWEEN p.desde AND p.hasta AND h.periodo_id IS NULL;
ALTER TABLE privado.competencia_hojas ALTER COLUMN periodo_id SET NOT NULL;
CREATE OR REPLACE FUNCTION privado.asignar_periodo_hoja() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 SELECT id INTO NEW.periodo_id FROM privado.competencia_periodos WHERE id_ciclo=NEW.id_ciclo AND NEW.fecha BETWEEN desde AND hasta;
 IF NEW.periodo_id IS NULL THEN RAISE EXCEPTION 'Crea un periodo en Administración que incluya la fecha de la reunión.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS asignar_periodo_hoja ON privado.competencia_hojas;
CREATE TRIGGER asignar_periodo_hoja BEFORE INSERT OR UPDATE OF fecha,id_ciclo ON privado.competencia_hojas FOR EACH ROW EXECUTE FUNCTION privado.asignar_periodo_hoja();
CREATE OR REPLACE FUNCTION privado.exigir_periodo_abierto(p_reunion uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE r privado.reuniones%ROWTYPE; p privado.competencia_periodos%ROWTYPE; BEGIN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id_ciclo=r.id_ciclo AND r.fecha BETWEEN desde AND hasta;
 IF p.id IS NULL THEN RAISE EXCEPTION 'No hay un periodo para esta reunión. Directiva debe crearlo en Administración → Periodos.' USING ERRCODE='22023'; END IF;
 IF p.corte IS NOT NULL OR EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=r.id_ciclo) THEN RAISE EXCEPTION 'Reabre el periodo o ciclo antes de corregir sus puntajes.' USING ERRCODE='22023'; END IF;
END $$;
CREATE OR REPLACE FUNCTION public.competencia_guardar(p_operacion uuid,p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE p privado.competencia_periodos%ROWTYPE; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion) THEN
 IF p_accion IN ('captura','cerrar_puntajes','reabrir_puntajes') THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid);END IF;
 IF p_accion='finalizar' THEN
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid;
 IF p.hasta>(now() AT TIME ZONE 'America/Mexico_City')::date THEN RAISE EXCEPTION 'El periodo debe terminar antes de publicar sus resultados definitivos.' USING ERRCODE='22023';END IF;
 END IF;
 IF p_accion='finalizar_ciclo' AND EXISTS(SELECT 1 FROM privado.competencia_periodos WHERE id_ciclo=(p_datos->>'id_ciclo')::uuid AND corte IS NULL) THEN RAISE EXCEPTION 'Cierra todos los periodos antes de publicar el resultado anual.' USING ERRCODE='22023';END IF;
 END IF;
 PERFORM privado.competencia_guardar_025(p_operacion,p_accion,p_datos);
END $$;
CREATE OR REPLACE FUNCTION public.reunion_integrada_guardar(p_operacion uuid,p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 IF p_accion IN ('unidad_integrada','cerrar_integrada','captura') AND NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion) THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid); END IF;
 PERFORM privado.reunion_integrada_guardar_025(p_operacion,p_accion,p_datos);
END $$;
CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL,p_desde date DEFAULT NULL,p_hasta date DEFAULT NULL,p_seccion text DEFAULT 'todo') RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE j jsonb; p privado.competencia_periodos%ROWTYPE; actual privado.competencia_periodos%ROWTYPE; ciclo uuid; anio int; r privado.reuniones%ROWTYPE; BEGIN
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
 j:=j||jsonb_build_object('destacados_anual',jsonb_build_object('destacados',privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),false)->'destacados'),
 'destacados_periodo',jsonb_build_object('destacados',CASE WHEN actual.id IS NOT NULL THEN privado.competencia_ranking(ciclo,actual.desde,actual.hasta,false)->'destacados' ELSE '[]'::jsonb END));
 IF privado.es_directiva() THEN
 j:=j||jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(to_jsonb(pp) ORDER BY pp.desde) FROM privado.competencia_periodos pp WHERE pp.id_ciclo=ciclo),'[]'));
 IF p_desde IS NULL AND actual.id IS NOT NULL THEN
 j:=j||jsonb_build_object('desde',actual.desde,'hasta',actual.hasta,'resultados',privado.competencia_ranking(ciclo,actual.desde,actual.hasta,true));
 END IF;END IF;
 END IF;
 RETURN j;
END $$;

-- Una reprogramación no puede trasladar faltas/cargos antes del alta ni mover puntajes entre periodos.
CREATE OR REPLACE FUNCTION privado.validar_fecha_inscripciones() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NEW.fecha<>OLD.fecha AND (EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=OLD.id)
 OR EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=OLD.id AND NOT privado.participa_ciclo(c.id_usuario,NEW.id_ciclo,NEW.fecha))) THEN
 RAISE EXCEPTION 'La nueva fecha cambia inscripciones o puntajes registrados. Cancela la actividad y programa otra para conservar el historial.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS validar_fecha_inscripciones ON privado.reuniones;
CREATE TRIGGER validar_fecha_inscripciones BEFORE UPDATE OF fecha ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.validar_fecha_inscripciones();
REVOKE ALL ON FUNCTION privado.validar_fecha_inscripciones() FROM PUBLIC,anon,authenticated;

-- Helpers versionados nunca quedan expuestos por PostgREST.
DO $$ DECLARE f record; BEGIN
 FOR f IN SELECT p.oid::regprocedure firma,n.nspname,p.proname FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE (n.nspname='privado' AND p.proname IN ('participa_ciclo','filtrar_convocatoria_ciclo','organizacion_guardar_025','organizacion_panel_025','competencia_guardar_025','reunion_integrada_guardar_025','competencia_vista_025','validar_periodo_026','asignar_periodo_hoja','exigir_periodo_abierto'))
 OR (n.nspname='public' AND p.proname ~ '_(019|020|021|022|023|025)$') LOOP EXECUTE 'REVOKE ALL ON FUNCTION '||f.firma||' FROM PUBLIC,anon,authenticated';END LOOP;
END $$;
REVOKE ALL ON FUNCTION public.organizacion_guardar(text,jsonb),public.organizacion_panel(uuid),public.competencia_guardar(uuid,text,jsonb),public.reunion_integrada_guardar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.organizacion_guardar(text,jsonb),public.organizacion_panel(uuid),public.competencia_guardar(uuid,text,jsonb),public.reunion_integrada_guardar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('026_periodos_inscripciones') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
