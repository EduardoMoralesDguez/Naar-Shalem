BEGIN;
CREATE OR REPLACE FUNCTION public.organizacion_guardar(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; nuevo uuid; u public.usuarios%ROWTYPE; i privado.inscripciones%ROWTYPE; dia date; anio int; ids uuid[]; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() AND p_accion IN ('inscribir','baja','ciclo','asignar') THEN RAISE EXCEPTION 'Solo Directiva administra inscripciones y ciclos.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'Cambió el ciclo. Actualiza.' USING ERRCODE='40001';END IF;
 IF p_accion='ciclo' THEN
 IF ciclo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'Finaliza y publica el ciclo actual antes de iniciar otro.' USING ERRCODE='22023'; END IF;
 IF jsonb_typeof(p_datos->'integrantes') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Selecciona los integrantes del nuevo ciclo.' USING ERRCODE='22023';END IF;
 SELECT coalesce(array_agg(value::uuid),'{}') INTO ids FROM jsonb_array_elements_text(p_datos->'integrantes');
 IF EXISTS(SELECT 1 FROM unnest(ids) x WHERE NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=x AND es_activo)) THEN RAISE EXCEPTION 'Selecciona integrantes activos en el club.' USING ERRCODE='22023';END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
 SELECT id_ciclo INTO nuevo FROM public.ciclos WHERE es_activo;
 FOR u IN SELECT * FROM public.usuarios WHERE id_usuario=ANY(ids) LOOP
 UPDATE public.usuarios SET id_ciclo=nuevo WHERE id_usuario=u.id_usuario;
 INSERT INTO privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) VALUES(u.id_usuario,nuevo,u.rol,true,make_date((p_datos->>'anio')::int,1,1));
 INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde) VALUES(u.id_usuario,nuevo,make_date((p_datos->>'anio')::int,1,1));
 END LOOP;
 -- Invalida pendientes de otro ciclo sin modificar sus movimientos históricos.
 UPDATE privado.cuota_epoca SET token=gen_random_uuid(),exigir=true;
 RETURN;
 ELSIF p_accion IN ('inscribir','baja') THEN
 IF ciclo IS NULL THEN RAISE EXCEPTION 'Crea primero un ciclo en Administración.' USING ERRCODE='22023';END IF;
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
 IF u.rol<>'directiva' AND coalesce(p_datos->>'rol','conquistador') NOT IN ('conquistador','consejero','capitan','directiva') THEN RAISE EXCEPTION 'Selecciona un cargo válido.' USING ERRCODE='22023';END IF;
 UPDATE public.usuarios SET id_ciclo=ciclo,id_unidad=CASE WHEN u.rol='directiva' OR p_datos->>'rol'='directiva' THEN NULL ELSE nullif(p_datos->>'unidad','')::uuid END,id_clase=CASE WHEN u.rol='directiva' OR p_datos->>'rol'='directiva' THEN NULL ELSE nullif(p_datos->>'clase','')::uuid END,rol=CASE WHEN u.rol='directiva' THEN 'directiva' ELSE coalesce(p_datos->>'rol','conquistador') END WHERE id_usuario=u.id_usuario;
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
 IF p_accion='asignar' AND p_datos->>'rol'='directiva' THEN
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=(p_datos->>'id')::uuid FOR UPDATE;
 PERFORM public.admin_guardar_integrante(u.id_usuario,(p_datos->>'version')::bigint,u.nombres,u.apellido,'directiva',NULL,NULL,u.url_foto);
 RETURN;
 END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
END $function$;
INSERT INTO privado.migraciones(version) VALUES('034_asignar_directiva') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;