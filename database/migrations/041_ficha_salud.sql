-- 041: ficha de salud y contacto de emergencia.
-- En alergias, padecimientos y medicamentos: NULL = no registrado, '' = ninguno, texto = cuáles.
-- Directiva edita. Consultan el capitán (su unidad, sin padecimientos ni medicamentos)
-- y el consejero (su unidad y su clase, completa).
BEGIN;

ALTER TABLE privado.usuarios_salud ADD COLUMN IF NOT EXISTS padecimientos text,ADD COLUMN IF NOT EXISTS medicamentos text,
 ADD COLUMN IF NOT EXISTS version bigint NOT NULL DEFAULT 0,ADD COLUMN IF NOT EXISTS actualizado_en timestamptz,ADD COLUMN IF NOT EXISTS actualizado_por uuid;
ALTER TABLE privado.usuarios_contacto ADD COLUMN IF NOT EXISTS emergencia_parentesco varchar(60),ADD COLUMN IF NOT EXISTS emergencia_telefono varchar(20);
-- Un vacío anterior no significaba «ninguna»: nadie lo había confirmado.
UPDATE privado.usuarios_salud SET alergias=NULL WHERE btrim(alergias)='';

-- Devuelve con qué permiso se consulta el expediente, o NULL si no hay acceso.
CREATE OR REPLACE FUNCTION privado.acceso_expediente(p_usuario uuid) RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT CASE WHEN privado.es_directiva() THEN 'directiva' ELSE (
  SELECT a.rol::text FROM public.usuarios a JOIN privado.inscripciones ia ON ia.id_usuario=a.id_usuario
  JOIN public.ciclos c ON c.id_ciclo=ia.id_ciclo AND c.es_activo
  JOIN privado.inscripciones ib ON ib.id_ciclo=c.id_ciclo AND ib.id_usuario=p_usuario
  JOIN public.usuarios objetivo ON objetivo.id_usuario=ib.id_usuario AND objetivo.es_activo
  WHERE a.id_usuario=privado.mi_id() AND a.es_activo AND ia.activo AND ib.activo AND ia.rol=a.rol
  AND ia.fecha_incorporacion<=CURRENT_DATE AND ib.fecha_incorporacion<=CURRENT_DATE
  AND ((a.rol='capitan' AND ia.id_unidad=ib.id_unidad)
   OR (a.rol='consejero' AND ib.rol IN ('conquistador','capitan','subcapitan') AND (ia.id_unidad=ib.id_unidad OR ia.id_clase=ib.id_clase)))
  LIMIT 1) END;
$$;
CREATE OR REPLACE FUNCTION privado.puede_ver_personales(p_usuario uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT privado.acceso_expediente(p_usuario) IS NOT NULL;
$$;

CREATE OR REPLACE FUNCTION public.perfil_personales(p_usuario uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE acceso text:=privado.acceso_expediente(p_usuario); BEGIN
 IF acceso IS NULL THEN RAISE EXCEPTION 'No tienes acceso a estos datos.' USING ERRCODE='42501';END IF;
 RETURN (SELECT jsonb_build_object('correo_personal',c.correo_personal,'telefono_personal',c.celular,'nombre_tutor',c.nombre_tutor,
 'telefono_tutor',c.celular_tutor,'fecha_nacimiento',c.fecha_nacimiento,'tipo_sangre',s.tipo_sangre,
 'alergias',s.alergias,'contacto_emergencia',c.contacto_emergencia,'emergencia_parentesco',c.emergencia_parentesco,'emergencia_telefono',c.emergencia_telefono,
 'version_salud',coalesce(s.version,0),'salud_actualizada_en',s.actualizado_en,
 'cuenta_estado',CASE WHEN acceso='directiva' THEN coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=p_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) END)
 -- Al capitán ni siquiera se le envían estos datos.
 ||CASE WHEN acceso IN ('directiva','consejero') THEN jsonb_build_object('padecimientos',s.padecimientos,'medicamentos',s.medicamentos) ELSE '{}'::jsonb END
 ||CASE WHEN acceso='directiva' THEN jsonb_build_object('salud_actualizada_por',(SELECT x.nombres||' '||x.apellido FROM public.usuarios x WHERE x.id_usuario=s.actualizado_por)) ELSE '{}'::jsonb END
 FROM public.usuarios u LEFT JOIN privado.usuarios_contacto c USING(id_usuario)
 LEFT JOIN privado.usuarios_salud s USING(id_usuario) LEFT JOIN privado.invitaciones_cuenta i USING(id_usuario) WHERE u.id_usuario=p_usuario);
END $$;

CREATE OR REPLACE FUNCTION public.admin_salud(p_usuario uuid,p_version bigint,p_datos jsonb) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE actual bigint; campo text; sangre text:=nullif(btrim(p_datos->>'tipo_sangre'),''); contacto text:=nullif(btrim(p_datos->>'contacto_emergencia'),'');
 parentesco text:=nullif(btrim(p_datos->>'emergencia_parentesco'),''); telefono text:=nullif(btrim(p_datos->>'emergencia_telefono'),''); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la ficha de salud.' USING ERRCODE='42501';END IF;
 -- Un campo ausente no se interpreta como borrado.
 FOREACH campo IN ARRAY ARRAY['tipo_sangre','alergias','padecimientos','medicamentos','contacto_emergencia','emergencia_parentesco','emergencia_telefono'] LOOP
  IF NOT coalesce(p_datos,'{}'::jsonb) ? campo THEN RAISE EXCEPTION 'La ficha está incompleta. Vuelve a abrir el perfil.' USING ERRCODE='22023';END IF;
 END LOOP;
 IF sangre IS NOT NULL AND sangre NOT IN ('A+','A-','B+','B-','AB+','AB-','O+','O-') THEN RAISE EXCEPTION 'Tipo de sangre inválido.' USING ERRCODE='22023';END IF;
 IF greatest(length(p_datos->>'alergias'),length(p_datos->>'padecimientos'),length(p_datos->>'medicamentos'))>500 THEN RAISE EXCEPTION 'Usa hasta 500 caracteres por campo.' USING ERRCODE='22023';END IF;
 IF (contacto IS NULL)<>(telefono IS NULL) THEN RAISE EXCEPTION 'Escribe el nombre y el teléfono del contacto de emergencia.' USING ERRCODE='22023';END IF;
 IF length(contacto)>150 OR length(parentesco)>60 THEN RAISE EXCEPTION 'Revisa el contacto de emergencia.' USING ERRCODE='22023';END IF;
 IF telefono IS NOT NULL AND (telefono !~ '^\+?[0-9 ()-]{7,20}$' OR length(regexp_replace(telefono,'[^0-9]','','g')) NOT BETWEEN 7 AND 15) THEN RAISE EXCEPTION 'Revisa el teléfono de emergencia.' USING ERRCODE='22023';END IF;
 PERFORM 1 FROM public.usuarios WHERE id_usuario=p_usuario FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.usuarios_salud(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 INSERT INTO privado.usuarios_contacto(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 SELECT version INTO actual FROM privado.usuarios_salud WHERE id_usuario=p_usuario FOR UPDATE;
 IF actual IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta ficha. Revisa los datos nuevos.' USING ERRCODE='40001';END IF;
 UPDATE privado.usuarios_salud SET tipo_sangre=sangre,alergias=btrim(p_datos->>'alergias'),padecimientos=btrim(p_datos->>'padecimientos'),medicamentos=btrim(p_datos->>'medicamentos'),
  version=version+1,actualizado_en=now(),actualizado_por=privado.mi_id() WHERE id_usuario=p_usuario;
 UPDATE privado.usuarios_contacto SET contacto_emergencia=contacto,emergencia_parentesco=parentesco,emergencia_telefono=telefono WHERE id_usuario=p_usuario;
 RETURN actual+1;
END $$;

-- Integrantes del ciclo activo a quienes falta algún dato. El tipo de sangre es opcional.
CREATE OR REPLACE FUNCTION public.admin_fichas_pendientes() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(u.id_usuario ORDER BY u.id_usuario),'[]'::jsonb) FROM public.usuarios u
  JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.activo JOIN public.ciclos k ON k.id_ciclo=i.id_ciclo AND k.es_activo
  LEFT JOIN privado.usuarios_salud s ON s.id_usuario=u.id_usuario LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario
  WHERE u.es_activo AND i.rol IN ('conquistador','capitan','subcapitan')
  AND (s.alergias IS NULL OR s.padecimientos IS NULL OR s.medicamentos IS NULL OR c.contacto_emergencia IS NULL OR c.emergencia_telefono IS NULL));
END $$;

CREATE OR REPLACE FUNCTION public.admin_personales(p_usuario uuid, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
 -- Sin la clave, el tipo de sangre se conserva: ahora pertenece a la ficha de salud.
 IF p_datos ? 'tipo_sangre' THEN
  INSERT INTO privado.usuarios_salud(id_usuario,tipo_sangre) VALUES(p_usuario,sangre)
  ON CONFLICT(id_usuario) DO UPDATE SET tipo_sangre=excluded.tipo_sangre,version=privado.usuarios_salud.version+1
  WHERE privado.usuarios_salud.tipo_sangre IS DISTINCT FROM excluded.tipo_sangre;
 END IF;
END $function$;
REVOKE ALL ON FUNCTION privado.acceso_expediente(uuid),privado.puede_ver_personales(uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.perfil_personales(uuid),public.admin_salud(uuid,bigint,jsonb),public.admin_fichas_pendientes(),public.admin_personales(uuid,jsonb) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.perfil_personales(uuid),public.admin_salud(uuid,bigint,jsonb),public.admin_fichas_pendientes(),public.admin_personales(uuid,jsonb) TO authenticated;

-- Aviso de privacidad 2026-12-14. Se acepta también el anterior para no rechazar páginas ya abiertas.
DROP POLICY IF EXISTS "solicitudes_insertar" ON public.solicitudes_ingreso;
CREATE POLICY "solicitudes_insertar" ON "public"."solicitudes_ingreso" AS PERMISSIVE FOR INSERT TO "anon","authenticated" WITH CHECK (((estado = 'Pendiente'::text) AND (id_usuario IS NULL) AND (resuelto_por IS NULL) AND (resuelto_en IS NULL) AND (sitio_web = ''::text) AND (privacidad_aceptada IS TRUE) AND (privacidad_version IN ('2026-11-18','2026-12-14')) AND (privacidad_aceptada_en IS NOT NULL) AND ((fecha_nacimiento >= '1900-01-01'::date) AND (fecha_nacimiento <= CURRENT_DATE)) AND ((telefono_personal IS NULL) OR ((telefono_personal)::text = ''::text) OR (((telefono_personal)::text ~ '^\+?[0-9 ()-]{7,20}$'::text) AND ((length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) >= 7) AND (length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) <= 15))))));

INSERT INTO privado.migraciones(version) VALUES('041_ficha_salud') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
