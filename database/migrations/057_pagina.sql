-- 057: administración de la página.
-- El administrador conserva su cargo de Directiva y además decide quién es Directiva, cuida las cuentas y revisa el estado.
-- Mientras nadie sea administrador todo sigue como antes: se nombra con database/admin/nombrar_administrador.sql.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.administradores(
 id_usuario uuid PRIMARY KEY REFERENCES public.usuarios ON DELETE RESTRICT,
 principal boolean NOT NULL DEFAULT false,
 creado_en timestamptz NOT NULL DEFAULT now()
);
-- Uno principal y, si se quiere, uno de respaldo.
CREATE UNIQUE INDEX IF NOT EXISTS administradores_uno ON privado.administradores(principal);
-- Bloquear aparta el vínculo con la cuenta: todos los permisos pasan por él y se cortan al instante.
CREATE TABLE IF NOT EXISTS privado.cuentas_bloqueadas(
 id_usuario uuid PRIMARY KEY REFERENCES public.usuarios ON DELETE RESTRICT,
 auth_id uuid NOT NULL UNIQUE REFERENCES auth.users ON DELETE RESTRICT,
 vinculado_en timestamptz NOT NULL,
 bloqueado_en timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS privado.pagina_bitacora(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 autor uuid,accion text NOT NULL,afectado uuid,
 datos jsonb NOT NULL DEFAULT '{}',
 creado_en timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS pagina_bitacora_fecha ON privado.pagina_bitacora(creado_en DESC);
ALTER TABLE privado.avisos_servidor ADD COLUMN IF NOT EXISTS visto_en timestamptz;
ALTER TABLE privado.administradores ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.cuentas_bloqueadas ENABLE ROW LEVEL SECURITY;ALTER TABLE privado.pagina_bitacora ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.administradores,privado.cuentas_bloqueadas,privado.pagina_bitacora FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.es_administrador() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM privado.administradores a JOIN public.usuarios u USING(id_usuario) WHERE a.id_usuario=privado.mi_id() AND u.rol='directiva') $$;
-- Sin sesión son el SQL Editor y los procesos del servidor.
CREATE OR REPLACE FUNCTION privado.falta_administrador() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT auth.uid() IS NOT NULL AND EXISTS(SELECT 1 FROM privado.administradores) AND NOT privado.es_administrador() $$;
CREATE OR REPLACE FUNCTION privado.exigir_administrador() RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_administrador() THEN RAISE EXCEPTION 'Esa sección es solo para el administrador de la página.' USING ERRCODE='42501';END IF;
 RETURN privado.mi_id();
END $$;
CREATE OR REPLACE FUNCTION privado.pagina_anotar(p_accion text,p_afectado uuid,p_datos jsonb DEFAULT '{}') RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 INSERT INTO privado.pagina_bitacora(autor,accion,afectado,datos) VALUES(privado.mi_id(),p_accion,p_afectado,p_datos) $$;

-- La regla vive en la tabla: vale para Asignaciones, Registrar, Editar, Desactivar y cualquier pantalla futura.
CREATE OR REPLACE FUNCTION privado.proteger_directiva() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE antes boolean:=false; BEGIN
 IF TG_OP='UPDATE' THEN
  antes:=OLD.rol='directiva';
  IF auth.uid() IS NOT NULL AND (NEW.rol<>'directiva' OR NOT NEW.es_activo) AND EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=NEW.id_usuario) THEN
   RAISE EXCEPTION 'Es administrador de la página. Primero quítale ese permiso.' USING ERRCODE='22023';END IF;
 END IF;
 IF (antes IS DISTINCT FROM (NEW.rol='directiva') OR (antes AND OLD.es_activo<>NEW.es_activo)) AND privado.falta_administrador() THEN
  RAISE EXCEPTION 'Solo el administrador de la página nombra o quita directivos.' USING ERRCODE='42501';END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS proteger_directiva ON public.usuarios;
CREATE TRIGGER proteger_directiva BEFORE INSERT OR UPDATE OF rol,es_activo ON public.usuarios FOR EACH ROW EXECUTE FUNCTION privado.proteger_directiva();
CREATE OR REPLACE FUNCTION privado.proteger_anio_cerrado() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.falta_administrador() THEN RAISE EXCEPTION 'Solo el administrador de la página reabre un año cerrado.' USING ERRCODE='42501';END IF;
 RETURN OLD;
END $$;
DROP TRIGGER IF EXISTS proteger_anio_cerrado ON privado.competencia_finales;
CREATE TRIGGER proteger_anio_cerrado BEFORE DELETE ON privado.competencia_finales FOR EACH ROW EXECUTE FUNCTION privado.proteger_anio_cerrado();
-- Una cuenta bloqueada no se vuelve a vincular por otro camino.
CREATE OR REPLACE FUNCTION privado.impedir_cuenta_bloqueada() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE id_usuario=NEW.id_usuario OR auth_id=NEW.auth_id) THEN RAISE EXCEPTION 'La cuenta está bloqueada.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS impedir_cuenta_bloqueada ON privado.cuentas_miembros;
CREATE TRIGGER impedir_cuenta_bloqueada BEFORE INSERT ON privado.cuentas_miembros FOR EACH ROW EXECUTE FUNCTION privado.impedir_cuenta_bloqueada();

-- Historial de lo que antes no quedaba escrito. De salud se anota quién y de quién, nunca los datos.
CREATE OR REPLACE FUNCTION privado.pagina_al_cambiar() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF TG_TABLE_NAME='usuarios_salud' THEN PERFORM privado.pagina_anotar('salud',NEW.id_usuario);
 ELSIF TG_TABLE_NAME='invitaciones_cuenta' THEN PERFORM privado.pagina_anotar(CASE NEW.estado WHEN 'Aprobada' THEN 'cuenta_aprobar' ELSE 'cuenta_rechazar' END,NEW.id_usuario);
 ELSE PERFORM privado.pagina_anotar('cargo',NEW.id_usuario,jsonb_build_object('antes',CASE WHEN TG_OP='UPDATE' THEN OLD.rol END,'ahora',NEW.rol));END IF;
 RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS pagina_cargo_nuevo ON public.usuarios;
CREATE TRIGGER pagina_cargo_nuevo AFTER INSERT ON public.usuarios FOR EACH ROW WHEN (NEW.rol IN ('directiva','consejero')) EXECUTE FUNCTION privado.pagina_al_cambiar();
DROP TRIGGER IF EXISTS pagina_cargo ON public.usuarios;
CREATE TRIGGER pagina_cargo AFTER UPDATE OF rol ON public.usuarios FOR EACH ROW WHEN (OLD.rol IS DISTINCT FROM NEW.rol AND (OLD.rol IN ('directiva','consejero') OR NEW.rol IN ('directiva','consejero'))) EXECUTE FUNCTION privado.pagina_al_cambiar();
DROP TRIGGER IF EXISTS pagina_salud ON privado.usuarios_salud;
CREATE TRIGGER pagina_salud AFTER UPDATE ON privado.usuarios_salud FOR EACH ROW WHEN (NEW.version IS DISTINCT FROM OLD.version) EXECUTE FUNCTION privado.pagina_al_cambiar();
DROP TRIGGER IF EXISTS pagina_cuentas ON privado.invitaciones_cuenta;
CREATE TRIGGER pagina_cuentas AFTER INSERT OR UPDATE OF estado ON privado.invitaciones_cuenta FOR EACH ROW WHEN (NEW.estado IN ('Aprobada','Rechazada')) EXECUTE FUNCTION privado.pagina_al_cambiar();

-- Deja constancia de cada vuelta de la función de avisos.
DO $$ BEGIN
 IF to_regprocedure('privado.avisos_tomar_056(uuid)') IS NULL THEN
  ALTER FUNCTION public.avisos_tomar(uuid) SET SCHEMA privado;ALTER FUNCTION privado.avisos_tomar(uuid) RENAME TO avisos_tomar_056;
 END IF;
END $$;
CREATE OR REPLACE FUNCTION public.avisos_tomar(p_llave uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN UPDATE privado.avisos_servidor SET visto_en=now() WHERE llave=p_llave;RETURN privado.avisos_tomar_056(p_llave);END $$;

-- —— Consultas ——
CREATE OR REPLACE FUNCTION public.pagina_permiso() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('administrador',privado.es_administrador(),'cargos',privado.es_directiva() AND NOT privado.falta_administrador());
END $$;
-- Última vez que se usó la cuenta y dispositivos con la sesión abierta.
CREATE OR REPLACE FUNCTION privado.pagina_uso(p_auth uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 RETURN (SELECT jsonb_build_object('entro',greatest(a.last_sign_in_at,(SELECT max(s.updated_at) FROM auth.sessions s WHERE s.user_id=p_auth)),'dispositivos',(SELECT count(*) FROM auth.sessions s WHERE s.user_id=p_auth)) FROM auth.users a WHERE a.id=p_auth);
END $$;
CREATE OR REPLACE FUNCTION public.pagina_directiva() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.exigir_administrador(); BEGIN
 RETURN jsonb_build_object('yo',yo,'principal',(SELECT principal FROM privado.administradores WHERE id_usuario=yo),
 'directiva',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'version',u.version_perfil,'cuenta',c.auth_id IS NOT NULL,'bloqueada',b.auth_id IS NOT NULL,'entro',privado.pagina_uso(coalesce(c.auth_id,b.auth_id))->'entro') ORDER BY u.id_usuario<>yo,u.nombres,u.apellido),'[]'::jsonb)
  FROM public.usuarios u LEFT JOIN privado.cuentas_miembros c USING(id_usuario) LEFT JOIN privado.cuentas_bloqueadas b USING(id_usuario) WHERE u.es_activo AND u.rol='directiva'),
 'administradores',(SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'principal',a.principal) ORDER BY a.principal DESC) FROM privado.administradores a JOIN public.usuarios u USING(id_usuario)),
 'candidatos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'version',u.version_perfil,'rol',u.rol,'unidad',n.nombre,'clase',k.nombre) ORDER BY u.rol<>'consejero',u.nombres,u.apellido),'[]'::jsonb)
  FROM public.usuarios u LEFT JOIN public.unidades n ON n.id_unidad=u.id_unidad LEFT JOIN public.clases k ON k.id_clase=u.id_clase WHERE u.es_activo AND u.rol<>'directiva'));
END $$;
CREATE OR REPLACE FUNCTION public.pagina_cuentas() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.exigir_administrador();
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'rol',u.rol,'bloqueada',x.bloqueada,'protegida',a.id_usuario IS NOT NULL,'principal',coalesce(a.principal,false))||privado.pagina_uso(x.auth_id) ORDER BY u.nombres,u.apellido),'[]'::jsonb)
  FROM (SELECT id_usuario,auth_id,false bloqueada FROM privado.cuentas_miembros UNION ALL SELECT id_usuario,auth_id,true FROM privado.cuentas_bloqueadas) x
  JOIN public.usuarios u USING(id_usuario) LEFT JOIN privado.administradores a USING(id_usuario) WHERE u.es_activo);
END $$;
CREATE OR REPLACE FUNCTION public.pagina_estado() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE hoy timestamptz:=date_trunc('day',now() AT TIME ZONE 'America/Mexico_City') AT TIME ZONE 'America/Mexico_City';mes timestamptz:=date_trunc('month',now() AT TIME ZONE 'America/Mexico_City') AT TIME ZONE 'America/Mexico_City'; BEGIN
 PERFORM privado.exigir_administrador();
 RETURN jsonb_build_object(
 'avisos',jsonb_build_object('visto',(SELECT visto_en FROM privado.avisos_servidor),'al_dia',coalesce((SELECT visto_en>now()-interval '20 minutes' FROM privado.avisos_servidor),false),
  'enviados',(SELECT count(*) FROM privado.avisos_envios WHERE enviado_en>=hoy),'fallas',(SELECT count(*) FROM privado.avisos_envios WHERE enviado_en IS NULL AND intentos>=3 AND tomado_en>=hoy),'dispositivos',(SELECT count(*) FROM privado.avisos_dispositivos)),
 'correos',jsonb_build_object('ultimo',(SELECT max(h.creado_en) FROM privado.historial_vinculaciones h JOIN privado.invitaciones_cuenta i USING(id_usuario)),
  'mes',(SELECT count(*) FROM privado.historial_vinculaciones h JOIN privado.invitaciones_cuenta i USING(id_usuario) WHERE h.creado_en>=mes),
  'pendientes',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido) ORDER BY i.actualizado_en),'[]'::jsonb) FROM privado.invitaciones_cuenta i JOIN public.usuarios u USING(id_usuario) WHERE i.estado='Aprobada' AND u.es_activo)),
 'espacio',jsonb_build_object('datos',pg_database_size(current_database()),'fotos',(SELECT coalesce(sum((to_jsonb(o)->'metadata'->>'size')::bigint),0) FROM storage.objects o)),
 'version',(SELECT max(version) FROM privado.migraciones));
END $$;
-- Reúne las bitácoras que ya existían. El nombre se conserva aunque la cuenta esté bloqueada.
CREATE OR REPLACE FUNCTION public.pagina_historial(p_grupo text DEFAULT NULL,p_antes timestamptz DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.exigir_administrador();
 RETURN (WITH cuentas AS (SELECT id_usuario,auth_id FROM privado.cuentas_miembros UNION ALL SELECT id_usuario,auth_id FROM privado.cuentas_bloqueadas),
 hechos AS (
  SELECT CASE WHEN b.accion IN ('cargo','respaldo','respaldo_quitar') THEN 'cargos' WHEN b.accion='salud' THEN 'salud' ELSE 'cuentas' END grupo,b.creado_en fecha,b.autor,b.afectado,
   CASE b.accion WHEN 'cargo' THEN CASE WHEN b.datos->>'ahora'='directiva' THEN 'Nombró directivo a %' WHEN b.datos->>'antes'='directiva' THEN 'Quitó el cargo de Directiva a %' WHEN b.datos->>'ahora'='consejero' THEN 'Nombró consejero a %' ELSE 'Quitó el cargo de consejero a %' END
    WHEN 'respaldo' THEN 'Eligió de respaldo a %' WHEN 'respaldo_quitar' THEN 'Quitó de respaldo a %' WHEN 'salud' THEN 'Cambió la ficha de salud de %' WHEN 'bloquear' THEN 'Bloqueó la cuenta de %' WHEN 'desbloquear' THEN 'Desbloqueó la cuenta de %'
    WHEN 'sesiones' THEN 'Cerró las sesiones de %' WHEN 'cuenta_aprobar' THEN 'Invitó a %' ELSE 'Rechazó la cuenta de %' END texto
  FROM privado.pagina_bitacora b
  UNION ALL SELECT 'cuentas',h.creado_en,c.id_usuario,h.id_usuario,CASE h.accion WHEN 'activar' THEN 'Reactivó a %' ELSE 'Desactivó a %' END FROM privado.historial_perfiles h LEFT JOIN cuentas c USING(auth_id) WHERE h.accion IN ('activar','desactivar')
  UNION ALL SELECT 'salud',h.generada_en,h.generada_por,NULL,'Generó la hoja de salud de '||h.cuantos||CASE h.cuantos WHEN 1 THEN ' integrante' ELSE ' integrantes' END FROM privado.hojas_salud h
  UNION ALL SELECT 'dinero',p.anulado_en,p.anulado_por,p.id_usuario,CASE WHEN EXISTS(SELECT 1 FROM privado.tesoreria_pagos n WHERE n.corrige=p.id) THEN 'Corrigió' ELSE 'Anuló' END||' un pago de '||to_char((SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a WHERE a.pago=p.id)/100.0,'FM"$"999,990.00')||' de %' FROM privado.tesoreria_pagos p WHERE p.anulado_en IS NOT NULL
  UNION ALL SELECT 'dinero',t.creado_en,t.autor,(t.datos->>'id_usuario')::uuid,'Cambió la beca de %' FROM privado.tesoreria_bitacora t WHERE t.accion='beca'
  UNION ALL SELECT 'dinero',t.creado_en,t.autor,NULL,CASE t.accion WHEN 'cobro_eliminar' THEN 'Eliminó el cobro '||coalesce((SELECT nombre FROM privado.tesoreria_cobros WHERE id=(t.datos->>'id')::uuid),'') ELSE 'Eliminó el gasto '||coalesce((SELECT concepto FROM privado.tesoreria_gastos WHERE id=(t.datos->>'id')::uuid),'') END FROM privado.tesoreria_bitacora t WHERE t.accion IN ('cobro_eliminar','gasto_eliminar')
  UNION ALL SELECT 'anios',o.fecha,c.id_usuario,NULL,CASE o.accion WHEN 'finalizar_ciclo' THEN 'Cerró el año ' WHEN 'reabrir_ciclo' THEN 'Reabrió el año ' ELSE 'Reabrió un periodo de ' END||coalesce((SELECT anio::text FROM public.ciclos WHERE id_ciclo::text=o.datos->>'id_ciclo'),'') FROM privado.competencia_operaciones o LEFT JOIN cuentas c USING(auth_id) WHERE o.accion IN ('finalizar_ciclo','reabrir_ciclo','reabrir_corte')
  UNION ALL SELECT 'anios',h.fecha,c.id_usuario,NULL,'Abrió el año '||coalesce(h.datos->>'anio','') FROM privado.historial_organizacion h LEFT JOIN cuentas c USING(auth_id) WHERE h.accion='ciclo'),
 elegidos AS (SELECT * FROM hechos WHERE (p_grupo IS NULL OR grupo=p_grupo) AND (p_antes IS NULL OR fecha<p_antes) ORDER BY fecha DESC LIMIT 51)
 SELECT jsonb_build_object('mas',(SELECT count(*)>50 FROM elegidos),'hechos',coalesce(jsonb_agg(jsonb_build_object('fecha',e.fecha,'texto',replace(e.texto,'%',coalesce(x.nombres||' '||x.apellido,'alguien')),'autor',u.nombres||' '||u.apellido) ORDER BY e.fecha DESC),'[]'::jsonb))
 FROM (SELECT * FROM elegidos ORDER BY fecha DESC LIMIT 50) e LEFT JOIN public.usuarios x ON x.id_usuario=e.afectado LEFT JOIN public.usuarios u ON u.id_usuario=e.autor);
END $$;

-- —— Cambios ——
CREATE OR REPLACE FUNCTION privado.pagina_integrante(p_id uuid,p_version bigint) RETURNS public.usuarios LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE u public.usuarios%ROWTYPE; BEGIN
 PERFORM privado.exigir_administrador();PERFORM pg_advisory_xact_lock(728401);
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=p_id AND es_activo FOR UPDATE;
 IF u.id_usuario IS NULL THEN RAISE EXCEPTION 'El integrante ya no está activo.' USING ERRCODE='22023';END IF;
 IF p_version IS DISTINCT FROM u.version_perfil THEN RAISE EXCEPTION 'El perfil cambió.' USING ERRCODE='40001';END IF;
 RETURN u;
END $$;
CREATE OR REPLACE FUNCTION public.pagina_nombrar(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE u public.usuarios%ROWTYPE:=privado.pagina_integrante(p_id,p_version); BEGIN
 IF u.rol='directiva' THEN RETURN;END IF;
 UPDATE public.usuarios SET rol='directiva',id_unidad=NULL,id_clase=NULL WHERE id_usuario=p_id;
 INSERT INTO privado.historial_perfiles(id_usuario,auth_id,accion) VALUES(p_id,auth.uid(),'editar');
END $$;
CREATE OR REPLACE FUNCTION public.pagina_quitar_cargo(p_id uuid,p_version bigint,p_rol text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE u public.usuarios%ROWTYPE:=privado.pagina_integrante(p_id,p_version); BEGIN
 IF p_rol IS NULL OR p_rol NOT IN ('consejero','conquistador') THEN RAISE EXCEPTION 'Elige el nuevo cargo.' USING ERRCODE='22023';END IF;
 IF u.rol<>'directiva' THEN RAISE EXCEPTION 'Ya no es parte de la Directiva.' USING ERRCODE='40001';END IF;
 UPDATE public.usuarios SET rol=p_rol,id_unidad=NULL,id_clase=NULL WHERE id_usuario=p_id;
 INSERT INTO privado.historial_perfiles(id_usuario,auth_id,accion) VALUES(p_id,auth.uid(),'editar');
END $$;
-- El respaldo tiene la misma sección, pero no puede quitar al principal.
CREATE OR REPLACE FUNCTION public.pagina_respaldo(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.exigir_administrador();anterior uuid; BEGIN
 PERFORM pg_advisory_xact_lock(728401);
 IF NOT (SELECT principal FROM privado.administradores WHERE id_usuario=yo) THEN RAISE EXCEPTION 'Solo el administrador principal elige el respaldo.' USING ERRCODE='42501';END IF;
 IF p_id=yo THEN RAISE EXCEPTION 'El respaldo debe ser otra persona.' USING ERRCODE='22023';END IF;
 IF p_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros USING(id_usuario) WHERE u.id_usuario=p_id AND u.es_activo AND u.rol='directiva') THEN RAISE EXCEPTION 'Elige a un directivo con cuenta.' USING ERRCODE='22023';END IF;
 SELECT id_usuario INTO anterior FROM privado.administradores WHERE NOT principal;
 IF anterior IS NOT DISTINCT FROM p_id THEN RETURN;END IF;
 DELETE FROM privado.administradores WHERE NOT principal;
 IF p_id IS NULL THEN PERFORM privado.pagina_anotar('respaldo_quitar',anterior);
 ELSE INSERT INTO privado.administradores(id_usuario) VALUES(p_id);PERFORM privado.pagina_anotar('respaldo',p_id);END IF;
END $$;
CREATE OR REPLACE FUNCTION public.pagina_cerrar_sesiones(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE yo uuid:=privado.exigir_administrador();cuenta uuid; BEGIN
 IF EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=p_id AND principal) AND p_id<>yo THEN RAISE EXCEPTION 'Solo el administrador principal cierra sus propias sesiones.' USING ERRCODE='42501';END IF;
 SELECT auth_id INTO cuenta FROM privado.cuentas_miembros WHERE id_usuario=p_id;
 IF cuenta IS NULL THEN RAISE EXCEPTION 'Esa cuenta ya no está disponible.' USING ERRCODE='22023';END IF;
 DELETE FROM auth.sessions WHERE user_id=cuenta;
 DELETE FROM privado.avisos_dispositivos WHERE id_usuario=p_id;
 PERFORM privado.pagina_anotar('sesiones',p_id);
END $$;
CREATE OR REPLACE FUNCTION public.pagina_bloquear(p_id uuid,p_bloquear boolean) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c privado.cuentas_miembros%ROWTYPE;b privado.cuentas_bloqueadas%ROWTYPE; BEGIN
 PERFORM privado.exigir_administrador();PERFORM pg_advisory_xact_lock(728401);
 IF p_bloquear IS NULL THEN RAISE EXCEPTION 'Revisa la cuenta.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=p_id) THEN RAISE EXCEPTION 'No se bloquea a un administrador de la página.' USING ERRCODE='22023';END IF;
 IF p_bloquear THEN
  DELETE FROM privado.cuentas_miembros WHERE id_usuario=p_id RETURNING * INTO c;
  IF c.id_usuario IS NULL THEN
   IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE id_usuario=p_id) THEN RETURN;END IF;
   RAISE EXCEPTION 'Esa persona no tiene cuenta.' USING ERRCODE='22023';END IF;
  INSERT INTO privado.cuentas_bloqueadas(id_usuario,auth_id,vinculado_en) VALUES(c.id_usuario,c.auth_id,c.vinculado_en);
  DELETE FROM auth.sessions WHERE user_id=c.auth_id;
  DELETE FROM privado.avisos_dispositivos WHERE id_usuario=p_id;
 ELSE
  DELETE FROM privado.cuentas_bloqueadas WHERE id_usuario=p_id RETURNING * INTO b;
  IF b.id_usuario IS NULL THEN RETURN;END IF;
  INSERT INTO privado.cuentas_miembros(id_usuario,auth_id,vinculado_en) VALUES(b.id_usuario,b.auth_id,b.vinculado_en);
 END IF;
 PERFORM privado.pagina_anotar(CASE WHEN p_bloquear THEN 'bloquear' ELSE 'desbloquear' END,p_id);
END $$;

REVOKE ALL ON FUNCTION privado.es_administrador(),privado.falta_administrador(),privado.exigir_administrador(),privado.pagina_anotar(text,uuid,jsonb),privado.proteger_directiva(),privado.proteger_anio_cerrado(),privado.impedir_cuenta_bloqueada(),privado.pagina_al_cambiar(),privado.pagina_uso(uuid),privado.pagina_integrante(uuid,bigint),privado.avisos_tomar_056(uuid) FROM PUBLIC,anon,authenticated,service_role;
REVOKE ALL ON FUNCTION public.avisos_tomar(uuid),public.pagina_permiso(),public.pagina_directiva(),public.pagina_cuentas(),public.pagina_estado(),public.pagina_historial(text,timestamptz),public.pagina_nombrar(uuid,bigint),public.pagina_quitar_cargo(uuid,bigint,text),public.pagina_respaldo(uuid),public.pagina_cerrar_sesiones(uuid),public.pagina_bloquear(uuid,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.pagina_permiso(),public.pagina_directiva(),public.pagina_cuentas(),public.pagina_estado(),public.pagina_historial(text,timestamptz),public.pagina_nombrar(uuid,bigint),public.pagina_quitar_cargo(uuid,bigint,text),public.pagina_respaldo(uuid),public.pagina_cerrar_sesiones(uuid),public.pagina_bloquear(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.avisos_tomar(uuid) TO service_role;

INSERT INTO privado.migraciones(version) VALUES('057_pagina') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
