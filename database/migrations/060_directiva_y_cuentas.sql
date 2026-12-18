-- 060: Directiva visible para todos, estado real de cada cuenta y aviso claro a quien no puede entrar.
-- No cambia datos. Se puede repetir.
BEGIN;

-- Los directivos no se inscriben al ciclo: por eso faltaban en el directorio de consejeros, capitanes y conquistadores.
CREATE OR REPLACE FUNCTION public.directorio_portal()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, rol text, unidad text, clase text, url_foto text, foto_path text, es_activo boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    u.id_usuario,
    u.nombres::TEXT,
    u.apellido::TEXT,
    CASE
      WHEN privado.es_directiva()
        OR u.id_usuario = privado.mi_id()
      THEN u.rol::TEXT
    END,
    un.nombre::TEXT,
    cl.nombre::TEXT,
    u.url_foto::TEXT,
    u.foto_path,
    u.es_activo
  FROM public.usuarios u
  LEFT JOIN public.unidades un
    ON un.id_unidad = u.id_unidad
  LEFT JOIN public.clases cl
    ON cl.id_clase = u.id_clase
  WHERE privado.mi_id() IS NOT NULL
    AND (u.es_activo OR privado.es_directiva())
    AND (
      privado.es_directiva()
      OR u.id_usuario = privado.mi_id()
      OR u.rol = 'directiva'
      OR EXISTS (
        SELECT 1
        FROM public.ciclos c
        WHERE c.id_ciclo = u.id_ciclo
          AND c.es_activo
      )
    );
$function$;

-- La invitación vincula el perfil y abrir su enlace ya inicia sesión, aunque falte crear la contraseña.
CREATE OR REPLACE FUNCTION privado.cuenta_estado(p_usuario uuid)
 RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
 SELECT CASE
  WHEN EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas b WHERE b.id_usuario=p_usuario) THEN 'Bloqueada'
  WHEN i.estado='Invitación enviada' AND EXISTS(SELECT 1 FROM auth.users a WHERE a.id=i.auth_id AND a.last_sign_in_at IS NOT NULL) THEN 'Falta crear su contraseña'
  ELSE coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=p_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) END
 FROM (SELECT 1) x LEFT JOIN privado.invitaciones_cuenta i ON i.id_usuario=p_usuario
$function$;

CREATE OR REPLACE FUNCTION public.perfil_personales(p_usuario uuid)
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE acceso text:=privado.acceso_expediente(p_usuario); c privado.usuarios_contacto%ROWTYPE; s privado.usuarios_salud%ROWTYPE; BEGIN
 IF acceso IS NULL THEN RAISE EXCEPTION 'No tienes acceso a estos datos.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM privado.usuarios_contacto WHERE id_usuario=p_usuario;
 SELECT * INTO s FROM privado.usuarios_salud WHERE id_usuario=p_usuario;
 -- Consejero y capitán: solo lo urgente. Al resto ni siquiera se le envía.
 IF acceso<>'directiva' THEN
  RETURN jsonb_build_object('acceso',acceso,'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,'tipo_sangre',s.tipo_sangre,
   'emergencia_telefono',coalesce(c.celular_tutor,c.emergencia_telefono),'parentesco',c.emergencia_parentesco);
 END IF;
 RETURN jsonb_build_object('acceso',acceso,'correo_personal',c.correo_personal,'telefono_personal',c.celular,'telefono_casa',c.telefono_casa,
  'fecha_nacimiento',c.fecha_nacimiento,'nombre_tutor',c.nombre_tutor,'telefono_tutor',c.celular_tutor,'parentesco',c.emergencia_parentesco,
  'domicilio_calle',c.domicilio_calle,'domicilio_ciudad',c.domicilio_ciudad,'domicilio_estado',c.domicilio_estado,'domicilio_cp',c.domicilio_cp,
  'bautizado',CASE c.bautizado WHEN true THEN 'si' WHEN false THEN 'no' END,'iglesia',c.iglesia,
  'emergencia_telefono',coalesce(c.celular_tutor,c.emergencia_telefono),
  'version_salud',coalesce(s.version,0),'seguro',s.seguro,'padecimientos',s.padecimientos,'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,
  'medicamentos',s.medicamentos,'tipo_sangre',s.tipo_sangre,'historial',to_jsonb(s.historial),'historial_otro',s.historial_otro,
  'salud_actualizada_en',s.actualizado_en,'salud_origen',s.origen,'salud_aceptada_en',s.aceptada_en,
  'salud_actualizada_por',(SELECT x.nombres||' '||x.apellido FROM public.usuarios x WHERE x.id_usuario=s.actualizado_por),
  'ficha_completa',privado.ficha_completa(p_usuario),
  'cuenta_estado',privado.cuenta_estado(p_usuario));
END $function$;

-- Situación de quien abre sesión. Solo habla de la propia cuenta.
-- Entrar con contraseña demuestra que ya la creó: la invitación queda como vinculada.
CREATE OR REPLACE FUNCTION public.cuenta_situacion()
 RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE yo uuid:=auth.uid(); con_clave boolean; BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE auth_id=yo) THEN RETURN 'bloqueada';END IF;
 IF privado.mi_id() IS NULL THEN
  RETURN CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros WHERE auth_id=yo) THEN 'inactiva' ELSE 'sin_perfil' END;
 END IF;
 con_clave:=coalesce(nullif(current_setting('request.jwt.claims',true),'')::jsonb->'amr' @> '[{"method":"password"}]'::jsonb,false);
 IF con_clave THEN
  UPDATE privado.invitaciones_cuenta SET estado='Cuenta vinculada',actualizado_en=now() WHERE auth_id=yo AND estado='Invitación enviada';
 ELSIF EXISTS(SELECT 1 FROM privado.invitaciones_cuenta WHERE auth_id=yo AND estado='Invitación enviada') THEN RETURN 'sin_clave';
 END IF;
 RETURN 'activa';
END $function$;

REVOKE ALL ON FUNCTION privado.cuenta_estado(uuid),public.cuenta_situacion() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.cuenta_situacion() TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('060_directiva_y_cuentas') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
