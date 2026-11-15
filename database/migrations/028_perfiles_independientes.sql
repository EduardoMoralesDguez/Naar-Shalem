-- Perfiles independientes; id_ciclo es solo la proyección opcional de la inscripción.
BEGIN;
SET LOCAL lock_timeout='5s';
SELECT pg_advisory_xact_lock(728401);
SELECT pg_advisory_xact_lock(728402);
SELECT pg_advisory_xact_lock(728403);
SELECT pg_advisory_xact_lock(728404);
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.migraciones WHERE version='027_resultado_anual_al_cierre') THEN RAISE EXCEPTION 'Aplica primero la migración 027.'; END IF;
END $$;
ALTER TABLE public.usuarios ALTER COLUMN id_ciclo DROP NOT NULL;
ALTER TABLE public.usuarios DROP CONSTRAINT usuarios_id_ciclo_fkey;
ALTER TABLE public.usuarios ADD CONSTRAINT usuarios_id_ciclo_fkey FOREIGN KEY(id_ciclo) REFERENCES public.ciclos(id_ciclo) ON DELETE SET NULL;


CREATE OR REPLACE FUNCTION privado.validar_inscripcion()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM pg_advisory_xact_lock(728403);
 IF NEW.id_ciclo IS NULL THEN
  NEW.id_unidad:=NULL;NEW.id_clase:=NULL;
  RETURN NEW;
 END IF;
 IF NEW.id_unidad IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.unidades WHERE id_unidad=NEW.id_unidad AND id_ciclo=NEW.id_ciclo AND es_activa) THEN
 RAISE EXCEPTION 'Selecciona una unidad activa del ciclo actual.' USING ERRCODE='22023'; END IF;
 IF NEW.id_clase IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=NEW.id_clase AND es_activa) THEN
 RAISE EXCEPTION 'Selecciona una clase activa.' USING ERRCODE='22023'; END IF;
 IF NEW.es_activo AND NEW.rol='capitan' AND NEW.id_unidad IS NULL THEN
 RAISE EXCEPTION 'Asigna una unidad al capitán.' USING ERRCODE='22023'; END IF;
 IF NEW.es_activo AND NEW.rol='capitan' AND (SELECT count(*) FROM privado.inscripciones i WHERE i.id_ciclo=NEW.id_ciclo AND i.id_unidad=NEW.id_unidad AND i.rol='capitan' AND i.activo AND i.id_usuario<>NEW.id_usuario)>=2 THEN
 RAISE EXCEPTION 'La unidad ya tiene dos capitanes. Revoca un cargo antes de nombrar otro.' USING ERRCODE='23505'; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_guardar_integrante(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_actual public.usuarios%ROWTYPE;
  v_ciclos UUID[];
  v_nombres TEXT := btrim(p_nombres);
  v_apellido TEXT := btrim(p_apellido);
  v_foto TEXT := nullif(btrim(p_url_foto), '');
BEGIN
  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'Solo la directiva puede administrar integrantes.';
  END IF;

  IF p_id_usuario IS NULL
    OR coalesce(length(v_nombres), 0) NOT BETWEEN 1 AND 100
    OR coalesce(length(v_apellido), 0) NOT BETWEEN 1 AND 100
    OR p_rol IS NULL
    OR p_rol NOT IN (
      'directiva',
      'consejero',
      'capitan', 'subcapitan',
      'conquistador'
    )
  THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'Revisa el nombre, los apellidos y el rol del integrante.';
  END IF;

  IF v_foto IS NOT NULL AND (
    length(v_foto) > 500
    OR NOT (
      v_foto ~ '^https://[^[:space:]]+$'
      OR (
        v_foto ~ '^img/[[:alnum:]_./%-]+$'
        AND v_foto !~ '(^|/)\.\.(/|$)'
      )
    )
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La foto debe ser una URL https:// o una ruta dentro de img/, de hasta 500 caracteres.';
  END IF;

  IF p_id_unidad IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.unidades
    WHERE id_unidad = p_id_unidad
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La unidad seleccionada ya no existe.';
  END IF;

  IF p_id_clase IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.clases
    WHERE id_clase = p_id_clase
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La clase seleccionada ya no existe.';
  END IF;

  IF p_version IS NULL THEN
    IF p_id_unidad IS NOT NULL OR p_id_clase IS NOT NULL THEN RAISE EXCEPTION 'Registra el perfil sin asignaciones e inscríbelo desde Administración.' USING ERRCODE='22023'; END IF;

    -- Un reintento con el mismo identificador no duplica el registro.
    IF EXISTS (
      SELECT 1
      FROM public.usuarios
      WHERE id_usuario = p_id_usuario
    ) THEN
      RAISE EXCEPTION USING
        ERRCODE = '23505',
        MESSAGE = 'Este registro ya existe. Cierra el formulario y recarga la página para comprobarlo.';
    END IF;

    INSERT INTO public.usuarios (
      id_usuario,
      id_ciclo,
      nombres,
      apellido,
      rol,
      id_unidad,
      id_clase,
      url_foto,
      es_activo
    )
    VALUES (
      p_id_usuario,
      NULL,
      v_nombres,
      v_apellido,
      p_rol,
      p_id_unidad,
      p_id_clase,
      v_foto,
      TRUE
    );

    INSERT INTO privado.usuarios_contacto (id_usuario)
    VALUES (p_id_usuario);

    INSERT INTO privado.usuarios_salud (id_usuario)
    VALUES (p_id_usuario);
  ELSE
    SELECT *
    INTO v_actual
    FROM public.usuarios
    WHERE id_usuario = p_id_usuario
    FOR UPDATE;

    IF NOT FOUND OR NOT v_actual.es_activo THEN
      RAISE EXCEPTION USING
        ERRCODE = '22023',
        MESSAGE = 'El integrante no existe o está inactivo.';
    END IF;

    IF v_actual.version_perfil <> p_version THEN
      RAISE EXCEPTION USING
        ERRCODE = '40001',
        MESSAGE = 'El perfil cambió mientras lo editabas. Cierra y vuelve a abrir el formulario.';
    END IF;

    IF v_actual.rol = 'directiva' AND p_rol <> 'directiva' THEN
      RAISE EXCEPTION USING
        ERRCODE = '22023',
        MESSAGE = 'El rol de una cuenta de directiva no se cambia desde este formulario.';
    END IF;

    UPDATE public.usuarios
    SET
      nombres = v_nombres,
      apellido = v_apellido,
      rol = p_rol,
      id_unidad = p_id_unidad,
      id_clase = p_id_clase,
      url_foto = v_foto
    WHERE id_usuario = p_id_usuario;
  END IF;

  INSERT INTO privado.historial_perfiles (
    id_usuario,
    auth_id,
    accion
  )
  VALUES (
    p_id_usuario,
    auth.uid(),
    CASE
      WHEN p_version IS NULL THEN 'crear'
      ELSE 'editar'
    END
  );

  RETURN p_id_usuario;
END;
$function$;

CREATE OR REPLACE FUNCTION privado.organizacion_panel_025(p_ciclo uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; actor public.usuarios%ROWTYPE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 ciclo:=coalesce(p_ciclo,(SELECT id_ciclo FROM public.ciclos WHERE es_activo));
 IF ciclo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND (es_activo OR actor.rol='directiva')) THEN RAISE EXCEPTION 'Ciclo no disponible.' USING ERRCODE='42501'; END IF;
 RETURN jsonb_build_object('id_ciclo',ciclo,'vigente',EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND es_activo),'rol',actor.rol,
 'ciclos',coalesce((SELECT jsonb_agg(to_jsonb(c) ORDER BY anio DESC) FROM public.ciclos c WHERE es_activo OR actor.rol='directiva'),'[]'::jsonb),
 'unidades',coalesce((SELECT jsonb_agg(to_jsonb(u)||jsonb_build_object('editable',privado.editar_unidad(u.id_unidad),
 'asistencia',(SELECT jsonb_build_object('total',count(*),'asistencias',count(*) FILTER(WHERE a.estado='asistencia'),'justificados',count(*) FILTER(WHERE a.estado='justificado'),'faltas',count(*) FILTER(WHERE a.estado='falta'),'porcentaje',CASE WHEN count(*)>0 THEN round(100.0*count(*) FILTER(WHERE a.estado IN ('asistencia','justificado'))/count(*)) ELSE NULL END)
 FROM privado.convocados_asistencia a JOIN privado.reuniones r ON r.id=a.reunion
 WHERE a.id_unidad=u.id_unidad AND r.id_ciclo=ciclo AND r.tipo='regular' AND r.estado='cerrada' AND NOT r.eliminado)) ORDER BY nombre) FROM public.unidades u WHERE id_ciclo=ciclo),'[]'::jsonb),
 'clases',coalesce((SELECT jsonb_agg(to_jsonb(c)||jsonb_build_object('nombre',CASE WHEN EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND es_activo) THEN c.nombre ELSE coalesce((SELECT i.nombre_clase FROM privado.inscripciones i WHERE i.id_ciclo=ciclo AND i.id_clase=c.id_clase LIMIT 1),c.nombre) END) ORDER BY nombre) FROM public.clases c),'[]'::jsonb),
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',i.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',i.id_unidad,'id_clase',i.id_clase,'rol',i.rol,'activo',i.activo,'version',u.version_perfil,'unidad',i.nombre_unidad,'clase',i.nombre_clase) ORDER BY u.apellido,u.nombres)
 FROM privado.inscripciones i JOIN public.usuarios u USING(id_usuario) WHERE i.id_ciclo=ciclo AND (i.activo OR actor.rol='directiva')),'[]'::jsonb));
END $function$;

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
 UPDATE public.usuarios SET id_ciclo=NULL,id_unidad=NULL,id_clase=NULL,rol=CASE WHEN rol IN ('capitan','subcapitan') THEN 'conquistador' ELSE rol END;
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
END $function$;

-- Desvincula solo proyecciones sin inscripción; no borra perfiles ni historial.
UPDATE public.usuarios u SET id_ciclo=NULL WHERE id_ciclo IS NOT NULL
AND NOT EXISTS(SELECT 1 FROM privado.inscripciones i WHERE i.id_usuario=u.id_usuario AND i.id_ciclo=u.id_ciclo);
INSERT INTO privado.migraciones(version) VALUES('028_perfiles_independientes') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
