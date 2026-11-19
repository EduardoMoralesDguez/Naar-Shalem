-- Corrige la creación de ciclos con la protección contra UPDATE sin WHERE.
BEGIN;
CREATE OR REPLACE FUNCTION public.organizacion_guardar_023(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_variable
<<org>>
DECLARE ciclo UUID; unidad public.unidades%ROWTYPE; clase public.clases%ROWTYPE; miembro public.usuarios%ROWTYPE; id UUID; nombre TEXT; nuevo UUID; anio INTEGER; BEGIN
 -- Mismo orden que calendario y cuotas; iniciar ciclo es atómico respecto a ambos.
 PERFORM pg_advisory_xact_lock(728401); PERFORM pg_advisory_xact_lock(728402); PERFORM pg_advisory_xact_lock(728403);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF (p_datos->>'id_ciclo')::uuid IS DISTINCT FROM ciclo THEN RAISE EXCEPTION 'Cambió el ciclo. Actualiza la pantalla.' USING ERRCODE='40001'; END IF;
 IF p_accion<>'identidad' AND NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva administra la organización.' USING ERRCODE='42501'; END IF;
 id:=(p_datos->>'id')::uuid; nombre:=nullif(btrim(p_datos->>'nombre'),'');
 IF p_accion IN ('unidad','identidad') THEN
 SELECT * INTO unidad FROM public.unidades WHERE id_unidad=id;
 IF p_accion='identidad' AND NOT privado.editar_unidad(id) THEN RAISE EXCEPTION 'Solo puedes editar la identidad de tu unidad.' USING ERRCODE='42501'; END IF;
 IF unidad.id_unidad IS NOT NULL AND (unidad.id_ciclo<>ciclo OR unidad.version IS DISTINCT FROM (p_datos->>'version')::bigint) THEN RAISE EXCEPTION 'La unidad cambió. Actualiza antes de guardar.' USING ERRCODE='40001'; END IF;
 IF p_accion='identidad' THEN nombre:=unidad.nombre; END IF;
 IF nombre IS NULL OR length(nombre)>100 OR length(coalesce(p_datos->>'lema',''))>255 OR length(coalesce(p_datos->>'porra',''))>5000 THEN RAISE EXCEPTION 'Revisa nombre, lema y porra.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.unidades WHERE id_ciclo=ciclo AND lower(btrim(unidades.nombre))=lower(nombre) AND id_unidad<>id) THEN RAISE EXCEPTION 'Ya existe una unidad con ese nombre.' USING ERRCODE='23505'; END IF;
 IF nullif(p_datos->>'foto_path','') IS NOT NULL AND (split_part(p_datos->>'foto_path','/',1)<>id::text OR NOT EXISTS(SELECT 1 FROM storage.objects WHERE bucket_id='unidades-fotos' AND name=p_datos->>'foto_path')) THEN RAISE EXCEPTION 'La foto no pertenece a esta unidad.' USING ERRCODE='22023'; END IF;
 IF unidad.id_unidad IS NULL THEN
 IF p_datos->'version' IS NOT NULL AND p_datos->'version'<>'null'::jsonb THEN RAISE EXCEPTION 'Unidad no disponible.' USING ERRCODE='40001'; END IF;
 INSERT INTO public.unidades(id_unidad,id_ciclo,nombre,lema,porra) VALUES(id,ciclo,nombre,p_datos->>'lema',p_datos->>'porra');
 ELSE
 UPDATE public.unidades SET nombre=org.nombre,lema=p_datos->>'lema',porra=p_datos->>'porra',foto_path=nullif(p_datos->>'foto_path',''),version=version+1 WHERE id_unidad=id;
 END IF;
 ELSIF p_accion='clase' THEN
 SELECT * INTO clase FROM public.clases WHERE id_clase=id;
 IF clase.id_clase IS NOT NULL AND clase.version IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'La clase cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF nombre IS NULL OR length(nombre)>100 OR length(coalesce(p_datos->>'color',''))>50 THEN RAISE EXCEPTION 'Revisa nombre y color.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.clases WHERE lower(btrim(clases.nombre))=lower(nombre) AND id_clase<>id) THEN RAISE EXCEPTION 'Ya existe esa clase.' USING ERRCODE='23505'; END IF;
 INSERT INTO public.clases(id_clase,nombre,color_distintivo) VALUES(id,nombre,p_datos->>'color')
 ON CONFLICT(id_clase) DO UPDATE SET nombre=excluded.nombre,color_distintivo=excluded.color_distintivo,version=public.clases.version+1;
 ELSIF p_accion IN ('estado_unidad','estado_clase') THEN
 IF p_accion='estado_unidad' THEN
 IF EXISTS(SELECT 1 FROM public.usuarios WHERE id_ciclo=ciclo AND id_unidad=id) THEN RAISE EXCEPTION 'Retira las asignaciones antes de desactivar la unidad.' USING ERRCODE='22023'; END IF;
 UPDATE public.unidades SET es_activa=(p_datos->>'activo')::boolean,version=version+1 WHERE id_unidad=id AND id_ciclo=ciclo AND version=(p_datos->>'version')::bigint;
 ELSE
 IF EXISTS(SELECT 1 FROM public.usuarios WHERE id_ciclo=ciclo AND id_clase=id) THEN RAISE EXCEPTION 'Retira las asignaciones antes de desactivar la clase.' USING ERRCODE='22023'; END IF;
 UPDATE public.clases SET es_activa=(p_datos->>'activo')::boolean,version=version+1 WHERE id_clase=id AND version=(p_datos->>'version')::bigint;
 END IF;
 IF NOT FOUND THEN RAISE EXCEPTION 'El registro cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 ELSIF p_accion='asignar' THEN
 SELECT * INTO miembro FROM public.usuarios WHERE id_usuario=id AND id_ciclo=ciclo FOR UPDATE;
 IF miembro.id_usuario IS NULL OR miembro.version_perfil IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'El integrante cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF miembro.rol='directiva' OR p_datos->>'rol' NOT IN ('conquistador','consejero','capitan','subcapitan') OR p_datos->>'rol' IS NULL THEN RAISE EXCEPTION 'Asigna un cargo de integrante válido.' USING ERRCODE='22023'; END IF;
 UPDATE public.usuarios SET rol=p_datos->>'rol',id_unidad=nullif(p_datos->>'unidad','')::uuid,id_clase=nullif(p_datos->>'clase','')::uuid WHERE id_usuario=id;
 ELSIF p_accion='ciclo' THEN
 anio:=(p_datos->>'anio')::integer;
 IF anio IS NULL OR anio NOT BETWEEN 2000 AND 2200 OR anio<=(SELECT ciclos.anio FROM public.ciclos WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'El nuevo año debe ser posterior al actual.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.ciclos WHERE ciclos.anio=org.anio) THEN RAISE EXCEPTION 'Ese ciclo ya existe.' USING ERRCODE='23505'; END IF;
 -- Fotos, expedientes, Auth, asistencias, ingresos e insignias no se eliminan.
 UPDATE privado.inscripciones i SET nombre_unidad=u.nombre,nombre_clase=c.nombre FROM public.usuarios m LEFT JOIN public.unidades u USING(id_unidad) LEFT JOIN public.clases c USING(id_clase) WHERE i.id_usuario=m.id_usuario AND i.id_ciclo=ciclo;
 UPDATE public.ciclos SET es_activo=false WHERE id_ciclo=ciclo;
 INSERT INTO public.ciclos(anio,es_activo) VALUES(anio,true) RETURNING id_ciclo INTO nuevo;
 UPDATE public.usuarios SET id_ciclo=NULL,id_unidad=NULL,id_clase=NULL,rol=CASE WHEN rol IN ('capitan','subcapitan') THEN 'conquistador' ELSE rol END
 WHERE id_ciclo IS NOT NULL OR id_unidad IS NOT NULL OR id_clase IS NOT NULL OR rol IN ('capitan','subcapitan');
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.historial_organizacion(auth_id,accion,datos) VALUES(auth.uid(),p_accion,p_datos);
END $function$;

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
 UPDATE privado.cuota_epoca SET token=gen_random_uuid(),exigir=true WHERE unica=true;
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
INSERT INTO privado.migraciones(version) VALUES('036_ciclos_actualizaciones_acotadas') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
