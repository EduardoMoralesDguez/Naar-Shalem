
BEGIN;
ALTER TABLE privado.usuarios_contacto ADD COLUMN correo_personal text, ADD COLUMN fecha_nacimiento date;
ALTER TABLE privado.usuarios_contacto ADD CONSTRAINT correo_personal_formato CHECK(correo_personal IS NULL OR correo_personal ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$');
ALTER TABLE public.solicitudes_ingreso ADD COLUMN fecha_nacimiento date, ADD COLUMN telefono_personal varchar(20);
ALTER TABLE public.solicitudes_ingreso ALTER COLUMN edad DROP NOT NULL;
GRANT INSERT(fecha_nacimiento,telefono_personal) ON public.solicitudes_ingreso TO anon,authenticated;
DROP POLICY solicitudes_insertar ON public.solicitudes_ingreso;
CREATE POLICY solicitudes_insertar ON public.solicitudes_ingreso FOR INSERT TO anon,authenticated WITH CHECK(
 estado='Pendiente' AND id_usuario IS NULL AND resuelto_por IS NULL AND resuelto_en IS NULL AND sitio_web=''
 AND privacidad_aceptada IS TRUE AND privacidad_version='2026-11-18' AND privacidad_aceptada_en IS NOT NULL
 AND fecha_nacimiento BETWEEN DATE '1900-01-01' AND CURRENT_DATE
 AND (telefono_personal IS NULL OR telefono_personal='' OR (telefono_personal ~ '^\+?[0-9 ()-]{7,20}$' AND length(regexp_replace(telefono_personal,'[^0-9]','','g')) BETWEEN 7 AND 15)));
-- Recupera lo conocido; no deduce fechas a partir de edades antiguas.
UPDATE privado.usuarios_contacto c SET correo_personal=lower(s.correo),nombre_tutor=s.nombre_tutor,celular_tutor=s.telefono
 FROM public.solicitudes_ingreso s WHERE s.id_usuario=c.id_usuario AND s.estado='Aceptada';

UPDATE privado.usuarios_contacto c SET correo_personal=lower(a.email)
 FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE c.id_usuario=m.id_usuario AND a.email IS NOT NULL;
CREATE TABLE privado.invitaciones_cuenta(
 id_usuario uuid PRIMARY KEY REFERENCES public.usuarios(id_usuario),
 correo text NOT NULL UNIQUE, estado text NOT NULL CHECK(estado IN ('Aprobada','Rechazada','Invitación enviada','Cuenta vinculada')),
 auth_id uuid UNIQUE, actualizado_en timestamptz NOT NULL DEFAULT now());
ALTER TABLE privado.invitaciones_cuenta ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.invitaciones_cuenta FROM PUBLIC,anon,authenticated;

CREATE FUNCTION privado.puede_ver_personales(p_usuario uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT privado.es_directiva() OR EXISTS(
 SELECT 1 FROM public.usuarios a JOIN privado.inscripciones ia ON ia.id_usuario=a.id_usuario
 JOIN public.ciclos c ON c.id_ciclo=ia.id_ciclo AND c.es_activo
 JOIN privado.inscripciones ib ON ib.id_ciclo=c.id_ciclo AND ib.id_usuario=p_usuario
 JOIN public.usuarios objetivo ON objetivo.id_usuario=ib.id_usuario AND objetivo.es_activo
 WHERE a.id_usuario=privado.mi_id() AND a.es_activo AND a.rol='capitan'
 AND ia.fecha_incorporacion<=CURRENT_DATE AND ib.fecha_incorporacion<=CURRENT_DATE AND ia.activo AND ib.activo AND ia.rol='capitan' AND ia.id_unidad IS NOT NULL AND ia.id_unidad=ib.id_unidad);
$$;
CREATE FUNCTION public.perfil_personales(p_usuario uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.puede_ver_personales(p_usuario) THEN RAISE EXCEPTION 'No tienes acceso a estos datos.' USING ERRCODE='42501';END IF;
 RETURN (SELECT jsonb_build_object('correo_personal',c.correo_personal,'telefono_personal',c.celular,'nombre_tutor',c.nombre_tutor,
 'telefono_tutor',c.celular_tutor,'fecha_nacimiento',c.fecha_nacimiento,'tipo_sangre',s.tipo_sangre,
 'cuenta_estado',CASE WHEN privado.es_directiva() THEN coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=p_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) END)
 FROM public.usuarios u LEFT JOIN privado.usuarios_contacto c USING(id_usuario)
 LEFT JOIN privado.usuarios_salud s USING(id_usuario) LEFT JOIN privado.invitaciones_cuenta i USING(id_usuario) WHERE u.id_usuario=p_usuario);
END $$;
CREATE FUNCTION public.admin_personales(p_usuario uuid,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_correo text:=nullif(lower(btrim(p_datos->>'correo_personal')),''); nacimiento date:=nullif(p_datos->>'fecha_nacimiento','')::date; sangre text:=nullif(p_datos->>'tipo_sangre','');
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita datos personales.' USING ERRCODE='42501';END IF;
 IF EXISTS(SELECT 1 FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE m.id_usuario=p_usuario AND lower(a.email) IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo debe coincidir con la cuenta vinculada.';END IF;
 IF coalesce(p_datos->>'telefono_personal','')<>'' AND ((p_datos->>'telefono_personal') !~ '^\+?[0-9 ()-]{7,20}$' OR length(regexp_replace(p_datos->>'telefono_personal','[^0-9]','','g')) NOT BETWEEN 7 AND 15) THEN RAISE EXCEPTION 'Revisa el teléfono personal.';END IF;
 IF coalesce(p_datos->>'telefono_tutor','')<>'' AND ((p_datos->>'telefono_tutor') !~ '^\+?[0-9 ()-]{7,20}$' OR length(regexp_replace(p_datos->>'telefono_tutor','[^0-9]','','g')) NOT BETWEEN 7 AND 15) THEN RAISE EXCEPTION 'Revisa el teléfono del tutor.';END IF;
 IF v_correo IS NOT NULL THEN PERFORM pg_advisory_xact_lock(hashtextextended(v_correo,3518));END IF;
 IF nacimiento IS NOT NULL AND (nacimiento>CURRENT_DATE OR nacimiento<DATE '1900-01-01') THEN RAISE EXCEPTION 'Revisa la fecha de nacimiento.';END IF;
 IF sangre IS NOT NULL AND sangre NOT IN ('A+','A-','B+','B-','AB+','AB-','O+','O-') THEN RAISE EXCEPTION 'Tipo de sangre inválido.';END IF;
 IF EXISTS(SELECT 1 FROM privado.invitaciones_cuenta i WHERE i.id_usuario=p_usuario AND i.estado<>'Rechazada' AND i.correo IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo ya tiene una invitación o cuenta vinculada.';END IF;
 IF EXISTS(SELECT 1 FROM privado.usuarios_contacto c WHERE c.id_usuario<>p_usuario AND lower(c.correo_personal)=v_correo) THEN RAISE EXCEPTION 'El correo pertenece a otro perfil.';END IF;
 INSERT INTO privado.usuarios_contacto(id_usuario,correo_personal,celular,nombre_tutor,celular_tutor,fecha_nacimiento)
 VALUES(p_usuario,v_correo,nullif(p_datos->>'telefono_personal',''),p_datos->>'nombre_tutor',p_datos->>'telefono_tutor',nacimiento)
 ON CONFLICT(id_usuario) DO UPDATE SET correo_personal=excluded.correo_personal,celular=excluded.celular,nombre_tutor=excluded.nombre_tutor,celular_tutor=excluded.celular_tutor,fecha_nacimiento=excluded.fecha_nacimiento;
 INSERT INTO privado.usuarios_salud(id_usuario,tipo_sangre) VALUES(p_usuario,sangre)
 ON CONFLICT(id_usuario) DO UPDATE SET tipo_sangre=excluded.tipo_sangre;
END $$;
-- El endpoint anterior solo mantiene el rechazo; aceptar siempre copia todos los datos.
ALTER FUNCTION public.admin_resolver_solicitud(uuid,text,text,text) SET SCHEMA privado;
ALTER FUNCTION privado.admin_resolver_solicitud(uuid,text,text,text) RENAME TO resolver_solicitud_base_035;
REVOKE ALL ON FUNCTION privado.resolver_solicitud_base_035(uuid,text,text,text) FROM PUBLIC,anon,authenticated;
CREATE FUNCTION public.admin_resolver_solicitud(p_solicitud uuid,p_accion text,p_nombres text DEFAULT NULL,p_apellido text DEFAULT NULL) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 IF p_accion IS DISTINCT FROM 'Rechazar' THEN RAISE EXCEPTION 'Revisa todos los datos antes de aceptar la solicitud.';END IF;
 RETURN privado.resolver_solicitud_base_035(p_solicitud,p_accion,p_nombres,p_apellido);
END $$;
REVOKE ALL ON FUNCTION public.admin_resolver_solicitud(uuid,text,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_resolver_solicitud(uuid,text,text,text) TO authenticated;
CREATE FUNCTION public.admin_aceptar_solicitud(p_solicitud uuid,p_nombres text,p_apellido text,p_datos jsonb) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE s public.solicitudes_ingreso%ROWTYPE; miembro uuid;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.';END IF;
 IF s.estado<>'Pendiente' THEN RETURN s.id_usuario;END IF;
 IF nullif(p_datos->>'fecha_nacimiento','') IS NULL THEN RAISE EXCEPTION 'Indica la fecha de nacimiento.';END IF;
 UPDATE public.solicitudes_ingreso SET nombre_tutor=p_datos->>'nombre_tutor',telefono=p_datos->>'telefono_tutor',
 correo=lower(p_datos->>'correo_personal'),fecha_nacimiento=nullif(p_datos->>'fecha_nacimiento','')::date,
 telefono_personal=nullif(p_datos->>'telefono_personal',''),mensaje=coalesce(p_datos->>'mensaje','') WHERE id=p_solicitud;
 miembro:=privado.resolver_solicitud_base_035(p_solicitud,'Aceptar',p_nombres,p_apellido);
 PERFORM public.admin_personales(miembro,p_datos||jsonb_build_object('tipo_sangre',NULL));
 RETURN miembro;
END $$;
CREATE FUNCTION public.admin_decidir_cuenta(p_usuario uuid,p_aprobar boolean) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_correo text;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT lower(c.correo_personal) INTO v_correo FROM privado.usuarios_contacto c JOIN public.usuarios u USING(id_usuario) WHERE u.id_usuario=p_usuario AND u.es_activo FOR UPDATE;
 IF v_correo IS NULL THEN RAISE EXCEPTION 'Guarda primero el correo personal.';END IF;
 IF EXISTS(SELECT 1 FROM privado.cuentas_miembros WHERE id_usuario=p_usuario) THEN RAISE EXCEPTION 'El perfil ya tiene cuenta vinculada.';END IF;
 IF EXISTS(SELECT 1 FROM privado.usuarios_contacto WHERE correo_personal=v_correo AND id_usuario<>p_usuario) THEN RAISE EXCEPTION 'Correo compartido con otro perfil.';END IF;
 IF EXISTS(SELECT 1 FROM auth.users WHERE lower(email)=v_correo) THEN RAISE EXCEPTION 'Ese correo ya tiene una cuenta. Revisa su vinculación antes de invitar.';END IF;
 INSERT INTO privado.invitaciones_cuenta(id_usuario,correo,estado) VALUES(p_usuario,v_correo,CASE WHEN p_aprobar THEN 'Aprobada' ELSE 'Rechazada' END)
 ON CONFLICT(id_usuario) DO UPDATE SET estado=excluded.estado,correo=excluded.correo,actualizado_en=now();
 RETURN jsonb_build_object('correo',v_correo);
END $$;
CREATE FUNCTION public.cuenta_invitacion_preparar(p_usuario uuid) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 RETURN (SELECT jsonb_build_object('correo',i.correo,'auth_id',i.auth_id) FROM privado.invitaciones_cuenta i JOIN public.usuarios u USING(id_usuario)
 WHERE i.id_usuario=p_usuario AND u.es_activo AND i.estado IN ('Aprobada','Invitación enviada'));
END $$;
CREATE FUNCTION public.cuenta_invitacion_vincular(p_usuario uuid,p_auth uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE i privado.invitaciones_cuenta%ROWTYPE;
BEGIN
 SELECT * INTO i FROM privado.invitaciones_cuenta WHERE id_usuario=p_usuario FOR UPDATE;
 IF i.estado NOT IN ('Aprobada','Invitación enviada') OR i.id_usuario IS NULL THEN RAISE EXCEPTION 'Invitación no aprobada.';END IF;
 IF NOT EXISTS(SELECT 1 FROM auth.users WHERE id=p_auth AND lower(email)=i.correo) THEN RAISE EXCEPTION 'La cuenta no coincide con el correo aprobado.';END IF;
 PERFORM privado.vincular_cuenta(p_usuario,p_auth);
 UPDATE privado.invitaciones_cuenta SET estado='Invitación enviada',auth_id=p_auth,actualizado_en=now() WHERE id_usuario=p_usuario;
END $$;
CREATE FUNCTION public.cuenta_activada() RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 UPDATE privado.invitaciones_cuenta SET estado='Cuenta vinculada',actualizado_en=now() WHERE auth_id=auth.uid();
$$;
REVOKE ALL ON FUNCTION privado.puede_ver_personales(uuid),public.perfil_personales(uuid),public.admin_personales(uuid,jsonb),public.admin_aceptar_solicitud(uuid,text,text,jsonb),public.admin_decidir_cuenta(uuid,boolean),public.cuenta_activada(),public.cuenta_invitacion_preparar(uuid),public.cuenta_invitacion_vincular(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.perfil_personales(uuid),public.admin_personales(uuid,jsonb),public.admin_aceptar_solicitud(uuid,text,text,jsonb),public.admin_decidir_cuenta(uuid,boolean),public.cuenta_activada() TO authenticated;
GRANT USAGE ON SCHEMA public TO service_role;
GRANT EXECUTE ON FUNCTION public.cuenta_invitacion_preparar(uuid),public.cuenta_invitacion_vincular(uuid,uuid) TO service_role;
INSERT INTO privado.migraciones(version) VALUES('035_datos_cuentas');
NOTIFY pgrst,'reload schema';
COMMIT;
