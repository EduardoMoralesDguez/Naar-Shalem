-- 056: avisos en el celular.
-- Cada cambio crea un aviso con sus destinatarios; la función enviar-avisos los manda cada pocos minutos.
-- Los textos se leen con el celular bloqueado: nunca llevan dinero, salud ni datos personales.
-- Un error al avisar no impide guardar la reunión, la tarea ni la solicitud.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.avisos(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 clave text NOT NULL UNIQUE, -- Evita repetir el mismo aviso.
 tipo text NOT NULL CHECK(tipo IN ('reuniones','turnos','tareas','resultados','solicitudes')),
 titulo text NOT NULL CHECK(length(titulo) BETWEEN 1 AND 160),
 texto text NOT NULL CHECK(length(texto) BETWEEN 1 AND 200),
 ruta text NOT NULL,
 referencia uuid NOT NULL,
 en_campana boolean NOT NULL DEFAULT true, -- Turnos y resultados ya tienen su lugar en la campana.
 creado_en timestamptz NOT NULL DEFAULT now(),
 enviar_desde timestamptz NOT NULL DEFAULT now(),
 caduca timestamptz NOT NULL
);
CREATE INDEX IF NOT EXISTS avisos_referencia ON privado.avisos(referencia);
CREATE TABLE IF NOT EXISTS privado.avisos_destinos(
 aviso uuid NOT NULL REFERENCES privado.avisos ON DELETE CASCADE,
 id_usuario uuid NOT NULL REFERENCES public.usuarios ON DELETE CASCADE,
 leido_en timestamptz,
 PRIMARY KEY(aviso,id_usuario)
);
CREATE INDEX IF NOT EXISTS avisos_destinos_usuario ON privado.avisos_destinos(id_usuario);
CREATE TABLE IF NOT EXISTS privado.avisos_dispositivos(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 id_usuario uuid NOT NULL REFERENCES public.usuarios ON DELETE CASCADE,
 direccion text NOT NULL UNIQUE,
 p256dh text NOT NULL,auth text NOT NULL,
 creado_en timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS avisos_dispositivos_usuario ON privado.avisos_dispositivos(id_usuario);
CREATE TABLE IF NOT EXISTS privado.avisos_envios(
 aviso uuid NOT NULL REFERENCES privado.avisos ON DELETE CASCADE,
 dispositivo uuid NOT NULL REFERENCES privado.avisos_dispositivos ON DELETE CASCADE,
 intentos integer NOT NULL DEFAULT 1,
 tomado_en timestamptz NOT NULL DEFAULT now(),
 enviado_en timestamptz,
 PRIMARY KEY(aviso,dispositivo)
);
CREATE INDEX IF NOT EXISTS avisos_envios_dispositivo ON privado.avisos_envios(dispositivo);
CREATE TABLE IF NOT EXISTS privado.avisos_preferencias(
 id_usuario uuid PRIMARY KEY REFERENCES public.usuarios ON DELETE CASCADE,
 apagados text[] NOT NULL DEFAULT '{}'
);
-- La función crea aquí sus claves la primera vez. La privada nunca sale hacia el navegador.
CREATE TABLE IF NOT EXISTS privado.avisos_servidor(
 unico boolean PRIMARY KEY DEFAULT true CHECK(unico),
 llave uuid NOT NULL DEFAULT gen_random_uuid(),
 publica text,privada jsonb
);
ALTER TABLE privado.avisos ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.avisos_destinos ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.avisos_dispositivos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.avisos_envios ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.avisos_preferencias ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.avisos_servidor ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.avisos,privado.avisos_destinos,privado.avisos_dispositivos,privado.avisos_envios,privado.avisos_preferencias,privado.avisos_servidor FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.avisos_fecha(p date) RETURNS text LANGUAGE sql IMMUTABLE SET search_path='' AS $$
 SELECT (ARRAY['domingo','lunes','martes','miércoles','jueves','viernes','sábado'])[extract(dow FROM p)::int+1]||' '||extract(day FROM p)::int||' de '||
 (ARRAY['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'])[extract(month FROM p)::int] $$;
CREATE OR REPLACE FUNCTION privado.avisos_momento(p_fecha date,p_hora time) RETURNS timestamptz LANGUAGE sql STABLE SET search_path='' AS $$
 SELECT (p_fecha+p_hora) AT TIME ZONE 'America/Mexico_City' $$;
-- A quienes les toca una actividad: todo el club o, si es parcial, su unidad o su clase.
CREATE OR REPLACE FUNCTION privado.avisos_convocados(p_tipo text,p_unidad uuid,p_clase uuid) RETURNS uuid[] LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(array_agg(id_usuario),'{}') FROM public.usuarios WHERE es_activo AND (p_tipo<>'parcial' OR id_unidad=p_unidad OR id_clase=p_clase) $$;
-- Quien hace el cambio ya lo sabe: no recibe el aviso.
CREATE OR REPLACE FUNCTION privado.avisar(p_clave text,p_tipo text,p_titulo text,p_texto text,p_ruta text,p_referencia uuid,p_caduca timestamptz,p_usuarios uuid[],p_espera interval DEFAULT '0',p_campana boolean DEFAULT true)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_id uuid;autor uuid:=privado.mi_id(); BEGIN
 IF p_caduca<=now() THEN RETURN;END IF;
 INSERT INTO privado.avisos(clave,tipo,titulo,texto,ruta,referencia,caduca,enviar_desde,en_campana)
 VALUES(p_clave,p_tipo,left(p_titulo,160),left(p_texto,200),p_ruta,p_referencia,p_caduca,now()+p_espera,p_campana) ON CONFLICT(clave) DO NOTHING RETURNING id INTO v_id;
 IF v_id IS NULL THEN RETURN;END IF;
 INSERT INTO privado.avisos_destinos(aviso,id_usuario) SELECT v_id,u.id_usuario FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.id_usuario=ANY(p_usuarios) AND u.es_activo AND u.id_usuario IS DISTINCT FROM autor;
END $$;

CREATE OR REPLACE FUNCTION privado.avisos_al_cambiar_reunion() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE cancela boolean:=NEW.estado='anulada' AND OLD.estado<>'anulada';avisada boolean;titulo text; BEGIN
 BEGIN
  IF NOT cancela AND (NEW.estado='anulada' OR NEW.eliminado OR (NEW.fecha,NEW.hora)=(OLD.fecha,OLD.hora)) THEN RETURN NULL;END IF;
  IF NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=NEW.id_ciclo AND es_activo) THEN RETURN NULL;END IF;
  avisada:=EXISTS(SELECT 1 FROM privado.avisos WHERE referencia=NEW.id AND enviar_desde<=now());
  DELETE FROM privado.avisos WHERE referencia=NEW.id; -- Lo anterior ya no es cierto.
  IF cancela THEN
   -- Eliminar es corregir un error de captura: solo se avisa si ya se había anunciado algo.
   IF NEW.eliminado AND NOT avisada THEN RETURN NULL;END IF;
   titulo:=CASE NEW.tipo WHEN 'evento' THEN 'Evento cancelado' WHEN 'practica' THEN 'Práctica cancelada' ELSE 'Reunión cancelada' END;
   PERFORM privado.avisar('cancela:'||NEW.id,'reuniones',titulo,NEW.nombre||', '||privado.avisos_fecha(OLD.fecha),'calendario/'||OLD.fecha,NEW.id,
    privado.avisos_momento(OLD.fecha,OLD.hora),privado.avisos_convocados(NEW.tipo,NEW.destinatario_unidad,NEW.destinatario_clase),'5 minutes');
  ELSE
   PERFORM privado.avisar('cambio:'||NEW.id||':'||NEW.version,'reuniones',CASE WHEN NEW.fecha<>OLD.fecha THEN 'Cambió de fecha: ' ELSE 'Cambió de hora: ' END||NEW.nombre,
    privado.avisos_fecha(NEW.fecha)||', '||to_char(NEW.hora,'HH24:MI'),'calendario/'||NEW.fecha,NEW.id,
    privado.avisos_momento(NEW.fecha,NEW.hora),privado.avisos_convocados(NEW.tipo,NEW.destinatario_unidad,NEW.destinatario_clase),'5 minutes');
  END IF;
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de reunión: %',SQLERRM;END;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS avisos_reuniones ON privado.reuniones;
CREATE TRIGGER avisos_reuniones AFTER UPDATE OF fecha,hora,estado,eliminado ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_cambiar_reunion();

CREATE OR REPLACE FUNCTION privado.avisos_al_dejar_tarea() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 BEGIN
  IF TG_OP='DELETE' THEN DELETE FROM privado.avisos WHERE referencia=OLD.id;RETURN NULL;END IF;
  PERFORM privado.avisar('tarea:'||NEW.id,'tareas','Nueva tarea de '||(SELECT nombre FROM public.clases WHERE id_clase=NEW.id_clase),'Para el '||privado.avisos_fecha(NEW.entrega),'clases/'||NEW.id_clase||'/tareas',NEW.id,
   privado.avisos_momento(NEW.entrega,'23:59'),(SELECT array_agg(id_usuario) FROM privado.alumnos_clase(NEW.id_clase)),'5 minutes');
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de tarea: %',SQLERRM;END;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS avisos_tareas ON privado.clase_tareas;
CREATE TRIGGER avisos_tareas AFTER INSERT OR DELETE ON privado.clase_tareas FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_dejar_tarea();

CREATE OR REPLACE FUNCTION privado.avisos_al_crear_reto() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('reto:'||NEW.id,'resultados','Nuevo reto',NEW.nombre||', hasta el '||privado.avisos_fecha(NEW.hasta),'competencia/retos',NEW.id,
   privado.avisos_momento(NEW.hasta,'23:59'),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo),'5 minutes');
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de reto: %',SQLERRM;END;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS avisos_retos ON privado.retos;
CREATE TRIGGER avisos_retos AFTER INSERT ON privado.retos FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_crear_reto();
DROP TRIGGER IF EXISTS avisos_retos_quitar ON privado.retos;
CREATE TRIGGER avisos_retos_quitar AFTER UPDATE OF eliminado ON privado.retos FOR EACH ROW WHEN (NEW.eliminado AND NOT OLD.eliminado) EXECUTE FUNCTION privado.avisos_al_crear_reto();

CREATE OR REPLACE FUNCTION privado.avisos_al_publicar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('resultados:'||NEW.id,'resultados','Resultados: '||NEW.nombre,'Ya puedes verlos en Competencia','competencia/resultados',NEW.id,
   coalesce(NEW.publicado_hasta,now()+interval '3 days'),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo),'5 minutes',false);
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de resultados: %',SQLERRM;END;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS avisos_resultados ON privado.resultados_publicaciones;
CREATE TRIGGER avisos_resultados AFTER INSERT ON privado.resultados_publicaciones FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_publicar();
DROP TRIGGER IF EXISTS avisos_resultados_quitar ON privado.resultados_publicaciones;
CREATE TRIGGER avisos_resultados_quitar AFTER UPDATE OF retirado_en ON privado.resultados_publicaciones FOR EACH ROW WHEN (NEW.retirado_en IS NOT NULL) EXECUTE FUNCTION privado.avisos_al_publicar();

CREATE OR REPLACE FUNCTION privado.avisos_al_solicitar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('solicitud:'||NEW.id,'solicitudes','Nueva solicitud de ingreso','Revísala en Administración','administracion/solicitudes',NEW.id,
   now()+interval '30 days',(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo AND rol='directiva'));
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de solicitud: %',SQLERRM;END;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS avisos_solicitudes ON public.solicitudes_ingreso;
CREATE TRIGGER avisos_solicitudes AFTER INSERT ON public.solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_solicitar();
DROP TRIGGER IF EXISTS avisos_solicitudes_quitar ON public.solicitudes_ingreso;
CREATE TRIGGER avisos_solicitudes_quitar AFTER UPDATE OF estado ON public.solicitudes_ingreso FOR EACH ROW WHEN (NEW.estado IS DISTINCT FROM OLD.estado) EXECUTE FUNCTION privado.avisos_al_solicitar();

-- Recordatorios del día: lo de mañana y el programa que le toca a cada unidad en la próxima semana.
CREATE OR REPLACE FUNCTION privado.avisos_preparar() RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;r record; BEGIN
 DELETE FROM privado.avisos WHERE caduca<now()-interval '30 days';
 FOR r IN SELECT m.* FROM privado.reuniones m JOIN public.ciclos c USING(id_ciclo) WHERE c.es_activo AND m.fecha=hoy+1 AND m.estado<>'anulada' AND NOT m.eliminado ORDER BY m.hora LOOP
  PERFORM privado.avisar('manana:'||r.id||':'||r.fecha,'reuniones',CASE r.tipo WHEN 'evento' THEN 'Mañana: '||r.nombre WHEN 'practica' THEN 'Mañana hay práctica' ELSE 'Mañana hay reunión' END,
   CASE WHEN r.tipo='evento' THEN to_char(r.hora,'HH24:MI') ELSE r.nombre||', '||to_char(r.hora,'HH24:MI') END,'calendario/'||r.fecha,r.id,privado.avisos_momento(hoy,'21:00'),privado.avisos_convocados(r.tipo,r.destinatario_unidad,r.destinatario_clase));
 END LOOP;
 FOR r IN SELECT m.id,m.fecha,m.hora,t.id_unidad FROM privado.turnos t JOIN privado.reuniones m ON m.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=m.id_ciclo
  WHERE c.es_activo AND m.tipo='regular' AND m.estado<>'anulada' AND NOT m.eliminado AND m.fecha BETWEEN hoy+1 AND hoy+7 LOOP
  PERFORM privado.avisar('turno:'||r.id||':'||r.fecha||':'||r.id_unidad,'turnos','Tu unidad dirige el programa',privado.avisos_fecha(r.fecha)||', '||to_char(r.hora,'HH24:MI'),'calendario/turnos',r.id,
   privado.avisos_momento(r.fecha,r.hora),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo AND id_unidad=r.id_unidad),'0',false);
 END LOOP;
END $$;

-- —— Para cada persona ——
CREATE OR REPLACE FUNCTION public.avisos_panel() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('llave',(SELECT publica FROM privado.avisos_servidor),'apagados',coalesce((SELECT to_jsonb(apagados) FROM privado.avisos_preferencias WHERE id_usuario=yo),'[]'::jsonb),
  'tipos',to_jsonb(ARRAY['reuniones','turnos','tareas','resultados']||CASE WHEN privado.es_directiva() THEN ARRAY['solicitudes'] ELSE '{}'::text[] END),
  'avisos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',x.id,'titulo',x.titulo,'texto',x.texto,'ruta',x.ruta,'creado_en',x.creado_en,'leido',x.leido_en IS NOT NULL) ORDER BY x.creado_en DESC,x.id),'[]'::jsonb) FROM (
   SELECT a.*,d.leido_en FROM privado.avisos_destinos d JOIN privado.avisos a ON a.id=d.aviso WHERE d.id_usuario=yo AND a.en_campana AND a.caduca>now() AND (a.tipo<>'solicitudes' OR privado.es_directiva()) ORDER BY a.creado_en DESC LIMIT 30) x));
END $$;
CREATE OR REPLACE FUNCTION public.avisos_leer(p_ids uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_destinos SET leido_en=now() WHERE id_usuario=privado.mi_id() AND aviso=ANY(p_ids) AND leido_en IS NULL;
END $$;
CREATE OR REPLACE FUNCTION public.avisos_elegir(p_apagados text[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_apagados IS NULL OR NOT p_apagados<@ARRAY['reuniones','turnos','tareas','resultados','solicitudes'] OR cardinality(p_apagados)>5 THEN RAISE EXCEPTION 'Revisa los avisos elegidos.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.avisos_preferencias(id_usuario,apagados) VALUES(yo,p_apagados) ON CONFLICT(id_usuario) DO UPDATE SET apagados=excluded.apagados;
END $$;
-- El servidor escribe a esta dirección: solo se aceptan los servicios de avisos de los navegadores.
CREATE OR REPLACE FUNCTION public.avisos_activar(p_direccion text,p_p256dh text,p_auth text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_direccion IS NULL OR length(p_direccion)>1000 OR p_direccion !~ '^https://(fcm\.googleapis\.com|([a-z0-9-]+\.)+push\.apple\.com|([a-z0-9-]+\.)+notify\.windows\.com|([a-z0-9-]+\.)*push\.services\.mozilla\.com)/[^\s]+$'
  OR p_p256dh IS NULL OR p_p256dh !~ '^[A-Za-z0-9_-]{87}$' OR p_auth IS NULL OR p_auth !~ '^[A-Za-z0-9_-]{22}$' THEN RAISE EXCEPTION 'Este navegador no permite activar las notificaciones.' USING ERRCODE='22023';END IF;
 -- El mismo celular con otra cuenta deja de recibir lo de la anterior.
 DELETE FROM privado.avisos_dispositivos WHERE direccion=p_direccion AND (id_usuario<>yo OR p256dh<>p_p256dh OR auth<>p_auth);
 INSERT INTO privado.avisos_dispositivos(id_usuario,direccion,p256dh,auth) VALUES(yo,p_direccion,p_p256dh,p_auth) ON CONFLICT(direccion) DO NOTHING;
 DELETE FROM privado.avisos_dispositivos WHERE id IN(SELECT id FROM privado.avisos_dispositivos WHERE id_usuario=yo ORDER BY creado_en DESC,id OFFSET 5);
END $$;
CREATE OR REPLACE FUNCTION public.avisos_desactivar(p_direccion text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.avisos_dispositivos WHERE direccion=p_direccion AND id_usuario=privado.mi_id();
END $$;

-- —— Para la función que envía: solo service_role y con la llave del programador ——
CREATE OR REPLACE FUNCTION public.avisos_tomar(p_llave uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE s privado.avisos_servidor%ROWTYPE;ahora timestamp:=now() AT TIME ZONE 'America/Mexico_City';lista jsonb; BEGIN
 SELECT * INTO s FROM privado.avisos_servidor WHERE llave=p_llave;
 IF NOT FOUND THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 IF s.privada IS NULL THEN RETURN jsonb_build_object('llaves',NULL,'envios','[]'::jsonb);END IF;
 -- De 9 de la noche a 8 de la mañana no se molesta a nadie.
 IF extract(hour FROM ahora) NOT BETWEEN 8 AND 20 THEN RETURN jsonb_build_object('llaves',NULL,'envios','[]'::jsonb,'pausa',true);END IF;
 PERFORM pg_advisory_xact_lock(728456);PERFORM privado.avisos_preparar();
 WITH pendientes AS (
  SELECT a.id aviso,v.id dispositivo FROM privado.avisos a JOIN privado.avisos_destinos d ON d.aviso=a.id JOIN privado.avisos_dispositivos v ON v.id_usuario=d.id_usuario
  JOIN public.usuarios u ON u.id_usuario=d.id_usuario LEFT JOIN privado.avisos_preferencias p ON p.id_usuario=d.id_usuario LEFT JOIN privado.avisos_envios e ON e.aviso=a.id AND e.dispositivo=v.id
  WHERE now()>=a.enviar_desde AND a.caduca>now() AND a.creado_en>=v.creado_en AND d.leido_en IS NULL AND u.es_activo AND NOT a.tipo=ANY(coalesce(p.apagados,'{}'))
  AND (a.tipo<>'solicitudes' OR u.rol='directiva') AND (e.aviso IS NULL OR e.enviado_en IS NULL AND e.intentos<3 AND e.tomado_en<now()-interval '10 minutes')
  ORDER BY a.creado_en,v.id LIMIT 200),
 tomados AS (INSERT INTO privado.avisos_envios(aviso,dispositivo) SELECT aviso,dispositivo FROM pendientes ON CONFLICT(aviso,dispositivo) DO UPDATE SET intentos=avisos_envios.intentos+1,tomado_en=now() RETURNING aviso,dispositivo)
 SELECT coalesce(jsonb_agg(jsonb_build_object('aviso',a.id,'dispositivo',v.id,'direccion',v.direccion,'p256dh',v.p256dh,'auth',v.auth,'vence',greatest(60,least(86400,extract(epoch FROM a.caduca-now())::int)),
  'mensaje',jsonb_build_object('id',a.id,'titulo',a.titulo,'texto',a.texto,'ruta',a.ruta))),'[]'::jsonb) INTO lista FROM tomados t JOIN privado.avisos a ON a.id=t.aviso JOIN privado.avisos_dispositivos v ON v.id=t.dispositivo;
 RETURN jsonb_build_object('llaves',jsonb_build_object('publica',s.publica,'privada',s.privada),'envios',lista);
END $$;
CREATE OR REPLACE FUNCTION public.avisos_llaves(p_llave uuid,p_publica text,p_privada jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.avisos_servidor WHERE llave=p_llave) THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_servidor SET publica=p_publica,privada=p_privada WHERE llave=p_llave AND privada IS NULL AND p_publica ~ '^[A-Za-z0-9_-]{87}$';
END $$;
CREATE OR REPLACE FUNCTION public.avisos_resultado(p_llave uuid,p_resultados jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.avisos_servidor WHERE llave=p_llave) THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_envios e SET enviado_en=now() FROM jsonb_array_elements(p_resultados) r WHERE r->>'estado'='enviado' AND e.aviso=(r->>'aviso')::uuid AND e.dispositivo=(r->>'dispositivo')::uuid;
 -- El celular quitó el permiso o borró la app: su dirección ya no sirve.
 DELETE FROM privado.avisos_dispositivos WHERE id IN(SELECT (r->>'dispositivo')::uuid FROM jsonb_array_elements(p_resultados) r WHERE r->>'estado'='baja');
END $$;

REVOKE ALL ON FUNCTION privado.avisos_fecha(date),privado.avisos_momento(date,time),privado.avisos_convocados(text,uuid,uuid),privado.avisar(text,text,text,text,text,uuid,timestamptz,uuid[],interval,boolean),privado.avisos_al_cambiar_reunion(),privado.avisos_al_dejar_tarea(),privado.avisos_al_crear_reto(),privado.avisos_al_publicar(),privado.avisos_al_solicitar(),privado.avisos_preparar() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.avisos_panel(),public.avisos_leer(uuid[]),public.avisos_elegir(text[]),public.avisos_activar(text,text,text),public.avisos_desactivar(text),public.avisos_tomar(uuid),public.avisos_llaves(uuid,text,jsonb),public.avisos_resultado(uuid,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.avisos_panel(),public.avisos_leer(uuid[]),public.avisos_elegir(text[]),public.avisos_activar(text,text,text),public.avisos_desactivar(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.avisos_tomar(uuid),public.avisos_llaves(uuid,text,jsonb),public.avisos_resultado(uuid,jsonb) TO service_role;

INSERT INTO privado.migraciones(version) VALUES('056_notificaciones') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
