-- 059: ficha de salud completa, domicilio, tutor, iglesia y fecha de nacimiento obligatoria al registrar.
-- La ficha completa, el bautismo y la iglesia solo los ve Directiva. Consejeros (de unidad o de clase) y el capitán
-- de la unidad solo reciben alergias, alergia a medicamentos, tipo de sangre y el teléfono de emergencia.
-- En los campos de texto de la ficha, NULL es «sin registrar» y '' es «no».
BEGIN;

-- Datos personales nuevos.
ALTER TABLE privado.usuarios_contacto
 ADD COLUMN IF NOT EXISTS telefono_casa varchar(20),
 ADD COLUMN IF NOT EXISTS domicilio_calle varchar(200),
 ADD COLUMN IF NOT EXISTS domicilio_ciudad varchar(100),
 ADD COLUMN IF NOT EXISTS domicilio_estado varchar(60),
 ADD COLUMN IF NOT EXISTS domicilio_cp varchar(5),
 ADD COLUMN IF NOT EXISTS bautizado boolean,
 ADD COLUMN IF NOT EXISTS iglesia varchar(150);
ALTER TABLE privado.usuarios_contacto DROP CONSTRAINT IF EXISTS contacto_cp;
ALTER TABLE privado.usuarios_contacto ADD CONSTRAINT contacto_cp CHECK (domicilio_cp ~ '^[0-9]{5}$');

-- Ficha de salud nueva. padecimientos pasa a ser «lesión o enfermedad que limite su participación».
ALTER TABLE privado.usuarios_salud
 ADD COLUMN IF NOT EXISTS seguro varchar(60),
 ADD COLUMN IF NOT EXISTS alergia_medicamentos text,
 ADD COLUMN IF NOT EXISTS historial text[],
 ADD COLUMN IF NOT EXISTS historial_otro varchar(200),
 ADD COLUMN IF NOT EXISTS origen text,
 ADD COLUMN IF NOT EXISTS aceptada_en timestamptz;
ALTER TABLE privado.usuarios_salud DROP CONSTRAINT IF EXISTS salud_origen;
ALTER TABLE privado.usuarios_salud ADD CONSTRAINT salud_origen CHECK (origen IN ('solicitud'));

-- El tutor es también el contacto de emergencia: se igualan los dos lugares donde se guardaba.
-- Los números ya estaban revisados en la otra columna, así que se copian sin volver a revisarlos.
ALTER TABLE privado.usuarios_contacto DISABLE TRIGGER a_revisar_telefonos;
UPDATE privado.usuarios_contacto SET nombre_tutor=coalesce(nombre_tutor,contacto_emergencia),celular_tutor=coalesce(celular_tutor,emergencia_telefono),
 contacto_emergencia=coalesce(contacto_emergencia,nombre_tutor),emergencia_telefono=coalesce(emergencia_telefono,celular_tutor)
WHERE (nombre_tutor IS NULL)<>(contacto_emergencia IS NULL) OR (celular_tutor IS NULL)<>(emergencia_telefono IS NULL);
ALTER TABLE privado.usuarios_contacto ENABLE TRIGGER a_revisar_telefonos;
DROP TRIGGER IF EXISTS a_revisar_telefonos ON privado.usuarios_contacto;
CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF celular, celular_tutor, emergencia_telefono, telefono_casa ON privado.usuarios_contacto
 FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('celular','celular_tutor','emergencia_telefono','telefono_casa');

-- Solicitud del padre en tres pasos.
ALTER TABLE public.solicitudes_ingreso ALTER COLUMN correo DROP NOT NULL;
ALTER TABLE public.solicitudes_ingreso
 ADD COLUMN IF NOT EXISTS parentesco varchar(40),
 ADD COLUMN IF NOT EXISTS telefono_casa varchar(20),
 ADD COLUMN IF NOT EXISTS domicilio_calle varchar(200),
 ADD COLUMN IF NOT EXISTS domicilio_ciudad varchar(100),
 ADD COLUMN IF NOT EXISTS domicilio_estado varchar(60),
 ADD COLUMN IF NOT EXISTS domicilio_cp varchar(5),
 ADD COLUMN IF NOT EXISTS bautizado boolean,
 ADD COLUMN IF NOT EXISTS iglesia varchar(150),
 ADD COLUMN IF NOT EXISTS clase varchar(30),
 ADD COLUMN IF NOT EXISTS ficha jsonb;
ALTER TABLE public.solicitudes_ingreso DROP CONSTRAINT IF EXISTS solicitudes_cp;
ALTER TABLE public.solicitudes_ingreso ADD CONSTRAINT solicitudes_cp CHECK (domicilio_cp ~ '^[0-9]{5}$');
ALTER TABLE public.solicitudes_ingreso DROP CONSTRAINT IF EXISTS solicitudes_clase;
ALTER TABLE public.solicitudes_ingreso ADD CONSTRAINT solicitudes_clase CHECK (clase IN ('Amigo','Compañero','Explorador','Orientador','Viajero','Guía','No sé'));
ALTER TABLE public.solicitudes_ingreso DROP CONSTRAINT IF EXISTS solicitudes_ficha_tamano;
ALTER TABLE public.solicitudes_ingreso ADD CONSTRAINT solicitudes_ficha_tamano CHECK (octet_length(ficha::text)<=8000);
GRANT INSERT (parentesco,telefono_casa,domicilio_calle,domicilio_ciudad,domicilio_estado,domicilio_cp,bautizado,iglesia,clase,ficha) ON public.solicitudes_ingreso TO anon,authenticated;
DROP TRIGGER IF EXISTS a_revisar_telefonos ON public.solicitudes_ingreso;
CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF telefono, telefono_personal, telefono_casa ON public.solicitudes_ingreso
 FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('telefono','telefono_personal','telefono_casa');

-- Las opciones del historial son las del documento del club; el frontend usa la misma lista (lib/ficha.js).
CREATE OR REPLACE FUNCTION privado.historial_opciones()
 RETURNS text[] LANGUAGE sql IMMUTABLE SET search_path TO '' AS $function$
 SELECT ARRAY['Infecciones de oído recurrentes','Dolores de cabeza','Mareos o desmayos','Parálisis, adormecimiento u hormigueo','Epilepsia o convulsiones',
 'Enfermedad ocular (glaucoma, etc.)','Usa lentes','Cirugía para corregir la visión','Falta de visión en un ojo','Dolores en el pecho','Problemas del corazón',
 'Presión alta','Presión baja','Fiebre reumática','Atención psiquiátrica u hospitalización','Enfermedad mental','Falta de aire (ahogo)',
 'Sangrado excesivo tras operación o dentista','Asma','Neumonía','Tos crónica','Enfermedad pulmonar','Indigestión frecuente','Estómago, hígado o intestinos',
 'Hepatitis o ictericia','Enfermedad de los riñones','Enfermedad de la vejiga','Hernia o ruptura','Tuberculosis o prueba positiva','Discapacidad física o motriz',
 'Resfriados frecuentes','Problemas de la piel','Diabetes','Colesterol alto','Anemia o problemas de la sangre','Ataque cerebral','Cáncer','Tumor benigno']::text[]
$function$;

-- Revisa y limpia una ficha. Todas las claves deben venir: una que falta no se toma como borrado.
CREATE OR REPLACE FUNCTION privado.ficha_normalizar(p jsonb)
 RETURNS jsonb LANGUAGE plpgsql IMMUTABLE SET search_path TO '' AS $function$
DECLARE r jsonb:='{}'::jsonb; campo text; valor text; lista text[]; BEGIN
 IF jsonb_typeof(p) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'La ficha está incompleta. Vuelve a abrirla.' USING ERRCODE='22023';END IF;
 FOREACH campo IN ARRAY ARRAY['seguro','padecimientos','alergias','alergia_medicamentos','medicamentos','tipo_sangre','historial','historial_otro'] LOOP
  IF NOT p ? campo THEN RAISE EXCEPTION 'La ficha está incompleta. Vuelve a abrirla.' USING ERRCODE='22023';END IF;
 END LOOP;
 FOREACH campo IN ARRAY ARRAY['padecimientos','alergias','alergia_medicamentos','medicamentos'] LOOP
  IF jsonb_typeof(p->campo) NOT IN ('null','string') THEN RAISE EXCEPTION 'Revisa la ficha de salud.' USING ERRCODE='22023';END IF;
  valor:=btrim(p->>campo);
  IF length(valor)>500 THEN RAISE EXCEPTION 'Usa hasta 500 caracteres por respuesta.' USING ERRCODE='22023';END IF;
  r:=r||jsonb_build_object(campo,valor);
 END LOOP;
 valor:=nullif(btrim(p->>'seguro'),'');
 IF length(valor)>60 THEN RAISE EXCEPTION 'Revisa el seguro médico.' USING ERRCODE='22023';END IF;
 valor:=nullif(btrim(p->>'tipo_sangre'),'');
 IF valor IS NOT NULL AND valor NOT IN ('A+','A-','B+','B-','AB+','AB-','O+','O-','No sé') THEN RAISE EXCEPTION 'Tipo de sangre inválido.' USING ERRCODE='22023';END IF;
 r:=r||jsonb_build_object('seguro',nullif(btrim(p->>'seguro'),''),'tipo_sangre',valor);
 IF jsonb_typeof(p->'historial')='array' THEN
  SELECT coalesce(array_agg(DISTINCT x ORDER BY x),'{}') INTO lista FROM jsonb_array_elements_text(p->'historial') x;
  IF NOT lista <@ privado.historial_opciones() THEN RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
  r:=r||jsonb_build_object('historial',to_jsonb(lista));
 ELSIF jsonb_typeof(p->'historial')='null' THEN r:=r||jsonb_build_object('historial',NULL);
 ELSE RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
 valor:=nullif(btrim(p->>'historial_otro'),'');
 IF length(valor)>200 THEN RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
 RETURN r||jsonb_build_object('historial_otro',valor);
END $function$;

CREATE OR REPLACE FUNCTION privado.ficha_respondida(f jsonb)
 RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path TO '' AS $function$
 SELECT f->>'seguro' IS NOT NULL AND f->>'padecimientos' IS NOT NULL AND f->>'alergias' IS NOT NULL AND f->>'alergia_medicamentos' IS NOT NULL
  AND f->>'medicamentos' IS NOT NULL AND f->>'tipo_sangre' IS NOT NULL AND jsonb_typeof(f->'historial')='array'
$function$;

CREATE OR REPLACE FUNCTION privado.ficha_completa(p_usuario uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
 SELECT coalesce((SELECT s.seguro IS NOT NULL AND s.padecimientos IS NOT NULL AND s.alergias IS NOT NULL AND s.alergia_medicamentos IS NOT NULL
  AND s.medicamentos IS NOT NULL AND s.tipo_sangre IS NOT NULL AND s.historial IS NOT NULL FROM privado.usuarios_salud s WHERE s.id_usuario=p_usuario),false)
 AND coalesce((SELECT coalesce(c.celular_tutor,c.emergencia_telefono) IS NOT NULL FROM privado.usuarios_contacto c WHERE c.id_usuario=p_usuario),false)
$function$;

-- La ficha de la solicitud llega completa y limpia; el resto de los campos nuevos se recorta.
CREATE OR REPLACE FUNCTION privado.revisar_solicitud_ficha()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
BEGIN
 IF NEW.ficha IS NOT NULL THEN
  NEW.ficha:=privado.ficha_normalizar(NEW.ficha);
  IF NOT privado.ficha_respondida(NEW.ficha) THEN RAISE EXCEPTION 'Responde todas las preguntas de la ficha de salud.' USING ERRCODE='22023';END IF;
 END IF;
 NEW.correo:=nullif(lower(btrim(NEW.correo)),'');
 NEW.parentesco:=nullif(btrim(NEW.parentesco),'');NEW.iglesia:=nullif(btrim(NEW.iglesia),'');
 NEW.domicilio_calle:=nullif(btrim(NEW.domicilio_calle),'');NEW.domicilio_ciudad:=nullif(btrim(NEW.domicilio_ciudad),'');
 NEW.domicilio_estado:=nullif(btrim(NEW.domicilio_estado),'');NEW.domicilio_cp:=nullif(btrim(NEW.domicilio_cp),'');
 RETURN NEW;
END $function$;
DROP TRIGGER IF EXISTS a_revisar_ficha ON public.solicitudes_ingreso;
CREATE TRIGGER a_revisar_ficha BEFORE INSERT ON public.solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.revisar_solicitud_ficha();

DROP POLICY IF EXISTS "solicitudes_insertar" ON public.solicitudes_ingreso;
CREATE POLICY "solicitudes_insertar" ON "public"."solicitudes_ingreso" AS PERMISSIVE FOR INSERT TO "anon","authenticated" WITH CHECK (((estado = 'Pendiente'::text) AND (id_usuario IS NULL) AND (resuelto_por IS NULL) AND (resuelto_en IS NULL) AND (sitio_web = ''::text) AND (privacidad_aceptada IS TRUE) AND (privacidad_version = ANY (ARRAY['2026-11-18'::text, '2026-12-14'::text, '2026-12-17'::text])) AND ((ficha IS NULL AND parentesco IS NULL AND domicilio_calle IS NULL AND iglesia IS NULL AND clase IS NULL AND telefono_casa IS NULL) OR privacidad_version = '2026-12-17'::text) AND (privacidad_version <> '2026-12-17'::text OR ficha IS NOT NULL) AND (privacidad_aceptada_en IS NOT NULL) AND ((fecha_nacimiento >= '1900-01-01'::date) AND (fecha_nacimiento <= CURRENT_DATE)) AND ((telefono_personal IS NULL) OR ((telefono_personal)::text = ''::text) OR (((telefono_personal)::text ~ '^\+?[0-9 ()-]{7,20}$'::text) AND ((length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) >= 7) AND (length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) <= 15))))));

CREATE OR REPLACE FUNCTION privado.limitar_solicitudes()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; v_sal text; conexion text; v_clave text; en_hora int; en_dia int; total int; BEGIN
 -- Solo lo que llega por la página; una carga manual desde el SQL Editor no se limita.
 IF nullif(current_setting('request.headers',true),'') IS NULL THEN RETURN NEW;END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('solicitudes_ingreso',40));
 -- La misma solicitud enviada otra vez no crea una segunda pendiente.
 IF EXISTS(SELECT 1 FROM public.solicitudes_ingreso s WHERE s.estado='Pendiente' AND lower(s.correo) IS NOT DISTINCT FROM lower(NEW.correo)
  AND lower(btrim(s.nombre_menor))=lower(btrim(NEW.nombre_menor)) AND lower(btrim(s.nombre_tutor))=lower(btrim(NEW.nombre_tutor))
  AND s.telefono=NEW.telefono AND coalesce(s.telefono_personal,'')=coalesce(NEW.telefono_personal,'')
  AND s.fecha_nacimiento IS NOT DISTINCT FROM NEW.fecha_nacimiento AND coalesce(s.mensaje,'')=coalesce(NEW.mensaje,'')) THEN RETURN NULL;END IF;
 DELETE FROM privado.solicitudes_sal WHERE dia<>hoy;
 DELETE FROM privado.solicitudes_envios WHERE (creado_en AT TIME ZONE 'America/Mexico_City')::date<>hoy;
 INSERT INTO privado.solicitudes_sal(dia,sal) VALUES(hoy,gen_random_uuid()::text||gen_random_uuid()::text) ON CONFLICT DO NOTHING;
 SELECT sal INTO v_sal FROM privado.solicitudes_sal WHERE dia=hoy;
 conexion:=privado.conexion_solicitud();
 IF conexion IS NOT NULL THEN v_clave:=encode(sha256(convert_to(v_sal||conexion,'UTF8')),'hex');END IF;
 SELECT count(*) FILTER(WHERE clave=v_clave AND creado_en>now()-interval '1 hour'),count(*) FILTER(WHERE clave=v_clave),
  count(*) FILTER(WHERE creado_en>now()-interval '1 hour') INTO en_hora,en_dia,total FROM privado.solicitudes_envios;
 IF en_hora>=3 OR en_dia>=10 OR total>=30 THEN
  RAISE EXCEPTION 'Ya recibimos varias solicitudes. Inténtalo más tarde.' USING ERRCODE='PT429'; -- PostgREST responde 429.
 END IF;
 INSERT INTO privado.solicitudes_envios(clave) VALUES(v_clave);
 RETURN NEW;
END $function$;

-- Copia lo nuevo de una solicitud al perfil. Al ligarla a un perfil que ya existe solo llena lo vacío.
CREATE OR REPLACE FUNCTION privado.solicitud_copiar(p_solicitud uuid, p_usuario uuid, p_solo_vacios boolean)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; f jsonb; vacia boolean; BEGIN
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud;
 IF NOT FOUND THEN RETURN;END IF;
 INSERT INTO privado.usuarios_contacto(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 UPDATE privado.usuarios_contacto SET
  telefono_casa=CASE WHEN p_solo_vacios AND telefono_casa IS NOT NULL THEN telefono_casa ELSE coalesce(s.telefono_casa,telefono_casa) END,
  emergencia_parentesco=CASE WHEN p_solo_vacios AND emergencia_parentesco IS NOT NULL THEN emergencia_parentesco ELSE coalesce(s.parentesco,emergencia_parentesco) END,
  domicilio_calle=CASE WHEN p_solo_vacios AND domicilio_calle IS NOT NULL THEN domicilio_calle ELSE coalesce(s.domicilio_calle,domicilio_calle) END,
  domicilio_ciudad=CASE WHEN p_solo_vacios AND domicilio_ciudad IS NOT NULL THEN domicilio_ciudad ELSE coalesce(s.domicilio_ciudad,domicilio_ciudad) END,
  domicilio_estado=CASE WHEN p_solo_vacios AND domicilio_estado IS NOT NULL THEN domicilio_estado ELSE coalesce(s.domicilio_estado,domicilio_estado) END,
  domicilio_cp=CASE WHEN p_solo_vacios AND domicilio_cp IS NOT NULL THEN domicilio_cp ELSE coalesce(s.domicilio_cp,domicilio_cp) END,
  bautizado=CASE WHEN p_solo_vacios AND bautizado IS NOT NULL THEN bautizado ELSE coalesce(s.bautizado,bautizado) END,
  iglesia=CASE WHEN p_solo_vacios AND iglesia IS NOT NULL THEN iglesia ELSE coalesce(s.iglesia,iglesia) END
 WHERE id_usuario=p_usuario;
 IF s.ficha IS NULL THEN RETURN;END IF;
 f:=privado.ficha_normalizar(s.ficha);
 INSERT INTO privado.usuarios_salud(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 SELECT x.seguro IS NULL AND x.padecimientos IS NULL AND x.alergias IS NULL AND x.alergia_medicamentos IS NULL AND x.medicamentos IS NULL AND x.historial IS NULL
  INTO vacia FROM privado.usuarios_salud x WHERE x.id_usuario=p_usuario FOR UPDATE;
 IF p_solo_vacios AND NOT vacia THEN RETURN;END IF;
 UPDATE privado.usuarios_salud SET seguro=f->>'seguro',padecimientos=f->>'padecimientos',alergias=f->>'alergias',alergia_medicamentos=f->>'alergia_medicamentos',
  medicamentos=f->>'medicamentos',tipo_sangre=coalesce(f->>'tipo_sangre',tipo_sangre),historial=ARRAY(SELECT jsonb_array_elements_text(f->'historial')),historial_otro=f->>'historial_otro',
  origen='solicitud',aceptada_en=s.privacidad_aceptada_en,version=version+1,actualizado_en=now(),actualizado_por=privado.mi_id()
 WHERE id_usuario=p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_aceptar_solicitud(p_solicitud uuid, p_nombres text, p_apellido text, p_datos jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; miembro uuid;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.';END IF;
 IF s.estado<>'Pendiente' THEN RETURN s.id_usuario;END IF;
 IF nullif(p_datos->>'fecha_nacimiento','') IS NULL THEN RAISE EXCEPTION 'Indica la fecha de nacimiento.';END IF;
 UPDATE public.solicitudes_ingreso SET nombre_tutor=p_datos->>'nombre_tutor',telefono=p_datos->>'telefono_tutor',
 correo=nullif(lower(btrim(p_datos->>'correo_personal')),''),fecha_nacimiento=nullif(p_datos->>'fecha_nacimiento','')::date,
 telefono_personal=nullif(p_datos->>'telefono_personal',''),mensaje=coalesce(p_datos->>'mensaje','') WHERE id=p_solicitud;
 miembro:=privado.resolver_solicitud_base_035(p_solicitud,'Aceptar',p_nombres,p_apellido);
 PERFORM public.admin_personales(miembro,p_datos||jsonb_build_object('tipo_sangre',NULL));
 PERFORM privado.solicitud_copiar(p_solicitud,miembro,false);
 RETURN miembro;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_ligar_solicitud(p_solicitud uuid, p_usuario uuid, p_datos jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; activo boolean; actual jsonb; campo text; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023';END IF;
 IF s.estado<>'Pendiente' THEN
  IF s.estado='Aceptada' AND s.id_usuario=p_usuario THEN RETURN p_usuario;END IF; -- Reintento de la misma decisión.
  RAISE EXCEPTION 'Otra persona ya resolvió esta solicitud.' USING ERRCODE='40001';
 END IF;
 SELECT es_activo INTO activo FROM public.usuarios WHERE id_usuario=p_usuario FOR UPDATE;
 IF activo IS NULL THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 IF NOT activo THEN RAISE EXCEPTION 'Este perfil está inactivo. Actívalo antes de ligar la solicitud.' USING ERRCODE='22023';END IF;
 actual:=public.perfil_personales(p_usuario);
 FOREACH campo IN ARRAY ARRAY['fecha_nacimiento','correo_personal','telefono_personal','nombre_tutor','telefono_tutor'] LOOP
  IF NOT coalesce(p_datos,'{}'::jsonb) ? campo OR coalesce(actual->>campo,'') IS DISTINCT FROM coalesce(p_datos->'anterior'->>campo,'') THEN
   RAISE EXCEPTION 'Los datos del perfil cambiaron. Vuelve a revisar la solicitud.' USING ERRCODE='40001';END IF;
 END LOOP;
 PERFORM public.admin_personales(p_usuario,p_datos-'anterior');
 -- Lo nuevo de la solicitud solo llena lo que el perfil no tiene.
 PERFORM privado.solicitud_copiar(p_solicitud,p_usuario,true);
 UPDATE public.solicitudes_ingreso SET estado='Aceptada',resuelto_en=now(),resuelto_por=privado.mi_id(),id_usuario=p_usuario WHERE id=s.id;
 RETURN p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_personales(p_usuario uuid, p_datos jsonb)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE d jsonb:=coalesce(p_datos,'{}'::jsonb); v_correo text; nacimiento date; bautizo text:=nullif(d->>'bautizado',''); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita datos personales.' USING ERRCODE='42501';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=p_usuario) THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.usuarios_contacto(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 -- Solo cambia lo que viene: una clave ausente conserva el dato guardado.
 v_correo:=CASE WHEN d ? 'correo_personal' THEN nullif(lower(btrim(d->>'correo_personal')),'') ELSE (SELECT correo_personal FROM privado.usuarios_contacto WHERE id_usuario=p_usuario) END;
 nacimiento:=CASE WHEN d ? 'fecha_nacimiento' THEN nullif(d->>'fecha_nacimiento','')::date ELSE (SELECT fecha_nacimiento FROM privado.usuarios_contacto WHERE id_usuario=p_usuario) END;
 IF d ? 'correo_personal' THEN
  IF EXISTS(SELECT 1 FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE m.id_usuario=p_usuario AND lower(a.email) IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo debe coincidir con la cuenta vinculada.';END IF;
  IF v_correo IS NOT NULL THEN PERFORM pg_advisory_xact_lock(hashtextextended(v_correo,3518));END IF;
  IF EXISTS(SELECT 1 FROM privado.invitaciones_cuenta i WHERE i.id_usuario=p_usuario AND i.estado<>'Rechazada' AND i.correo IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo ya tiene una invitación o cuenta vinculada.';END IF;
  IF EXISTS(SELECT 1 FROM privado.usuarios_contacto c WHERE c.id_usuario<>p_usuario AND lower(c.correo_personal)=v_correo) THEN RAISE EXCEPTION 'El correo pertenece a otro perfil.';END IF;
 END IF;
 IF nacimiento IS NOT NULL AND (nacimiento>CURRENT_DATE OR nacimiento<DATE '1900-01-01') THEN RAISE EXCEPTION 'Revisa la fecha de nacimiento.';END IF;
 IF bautizo IS NOT NULL AND bautizo NOT IN ('si','no') THEN RAISE EXCEPTION 'Revisa si está bautizado.' USING ERRCODE='22023';END IF;
 IF nullif(btrim(d->>'domicilio_cp'),'') !~ '^[0-9]{5}$' THEN RAISE EXCEPTION 'El código postal lleva 5 dígitos.' USING ERRCODE='22023';END IF;
 IF greatest(length(d->>'domicilio_calle'),0)>200 OR greatest(length(d->>'domicilio_ciudad'),length(d->>'iglesia'),length(d->>'nombre_tutor'),0)>150
  OR greatest(length(d->>'domicilio_estado'),length(d->>'parentesco'),0)>60 THEN RAISE EXCEPTION 'Revisa la longitud de los datos.' USING ERRCODE='22023';END IF;
 UPDATE privado.usuarios_contacto c SET
  correo_personal=v_correo,fecha_nacimiento=nacimiento,
  celular=CASE WHEN d ? 'telefono_personal' THEN nullif(btrim(d->>'telefono_personal'),'') ELSE c.celular END,
  telefono_casa=CASE WHEN d ? 'telefono_casa' THEN nullif(btrim(d->>'telefono_casa'),'') ELSE c.telefono_casa END,
  nombre_tutor=CASE WHEN d ? 'nombre_tutor' THEN nullif(btrim(d->>'nombre_tutor'),'') ELSE c.nombre_tutor END,
  contacto_emergencia=CASE WHEN d ? 'nombre_tutor' THEN nullif(btrim(d->>'nombre_tutor'),'') ELSE c.contacto_emergencia END,
  celular_tutor=CASE WHEN d ? 'telefono_tutor' THEN nullif(btrim(d->>'telefono_tutor'),'') ELSE c.celular_tutor END,
  emergencia_telefono=CASE WHEN d ? 'telefono_tutor' THEN nullif(btrim(d->>'telefono_tutor'),'') ELSE c.emergencia_telefono END,
  emergencia_parentesco=CASE WHEN d ? 'parentesco' THEN nullif(btrim(d->>'parentesco'),'') ELSE c.emergencia_parentesco END,
  domicilio_calle=CASE WHEN d ? 'domicilio_calle' THEN nullif(btrim(d->>'domicilio_calle'),'') ELSE c.domicilio_calle END,
  domicilio_ciudad=CASE WHEN d ? 'domicilio_ciudad' THEN nullif(btrim(d->>'domicilio_ciudad'),'') ELSE c.domicilio_ciudad END,
  domicilio_estado=CASE WHEN d ? 'domicilio_estado' THEN nullif(btrim(d->>'domicilio_estado'),'') ELSE c.domicilio_estado END,
  domicilio_cp=CASE WHEN d ? 'domicilio_cp' THEN nullif(btrim(d->>'domicilio_cp'),'') ELSE c.domicilio_cp END,
  bautizado=CASE WHEN d ? 'bautizado' THEN bautizo='si' ELSE c.bautizado END,
  iglesia=CASE WHEN d ? 'iglesia' THEN nullif(btrim(d->>'iglesia'),'') ELSE c.iglesia END
 WHERE c.id_usuario=p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_salud(p_usuario uuid, p_version bigint, p_datos jsonb)
 RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
DECLARE actual bigint; f jsonb; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la ficha de salud.' USING ERRCODE='42501';END IF;
 f:=privado.ficha_normalizar(p_datos);
 PERFORM 1 FROM public.usuarios WHERE id_usuario=p_usuario FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.usuarios_salud(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 SELECT version INTO actual FROM privado.usuarios_salud WHERE id_usuario=p_usuario FOR UPDATE;
 IF actual IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta ficha. Revisa los datos nuevos.' USING ERRCODE='40001';END IF;
 UPDATE privado.usuarios_salud SET seguro=f->>'seguro',padecimientos=f->>'padecimientos',alergias=f->>'alergias',alergia_medicamentos=f->>'alergia_medicamentos',
  medicamentos=f->>'medicamentos',tipo_sangre=f->>'tipo_sangre',
  historial=CASE WHEN jsonb_typeof(f->'historial')='array' THEN ARRAY(SELECT jsonb_array_elements_text(f->'historial')) END,historial_otro=f->>'historial_otro',
  origen=NULL,version=version+1,actualizado_en=now(),actualizado_por=privado.mi_id() WHERE id_usuario=p_usuario;
 RETURN actual+1;
END $function$;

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
  'cuenta_estado',(SELECT coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=p_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END)
   FROM public.usuarios u LEFT JOIN privado.invitaciones_cuenta i USING(id_usuario) WHERE u.id_usuario=p_usuario));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_fichas_pendientes()
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(u.id_usuario ORDER BY u.id_usuario),'[]'::jsonb) FROM public.usuarios u
  JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.activo JOIN public.ciclos k ON k.id_ciclo=i.id_ciclo AND k.es_activo
  WHERE u.es_activo AND i.rol IN ('conquistador','capitan','subcapitan') AND NOT privado.ficha_completa(u.id_usuario));
END $function$;

-- Cualquier integrante activo sin fecha de nacimiento, también directivos y consejeros.
CREATE OR REPLACE FUNCTION public.admin_sin_nacimiento()
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO '' AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(u.id_usuario ORDER BY u.id_usuario),'[]'::jsonb) FROM public.usuarios u
  LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario WHERE u.es_activo AND c.fecha_nacimiento IS NULL);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_guardar_perfil(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  -- 059: un integrante nuevo se registra con su fecha de nacimiento (admin_registrar_integrante).
  IF p_version IS NULL AND coalesce(current_setting('privado.registro_con_fecha',true),'')<>'1' THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='Indica la fecha de nacimiento.';
  END IF;
  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'Solo la directiva puede guardar perfiles.';
  END IF;

  IF p_foto_path IS NOT NULL AND (
    split_part(p_foto_path, '/', 1) <> p_id_usuario::TEXT
    OR NOT EXISTS (
      SELECT 1
      FROM storage.objects
      WHERE bucket_id = 'integrantes-fotos'
        AND name = p_foto_path
    )
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La foto no pertenece a este perfil o no terminó de subirse.';
  END IF;

  PERFORM public.admin_guardar_integrante(
    p_id_usuario,
    p_version,
    p_nombres,
    p_apellido,
    p_rol,
    p_id_unidad,
    p_id_clase,
    p_url_foto
  );

  UPDATE public.usuarios
  SET foto_path = p_foto_path
  WHERE id_usuario = p_id_usuario
    AND foto_path IS DISTINCT FROM p_foto_path;

  RETURN p_id_usuario;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_registrar_integrante(p_id_usuario uuid, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid,
 p_url_foto text, p_foto_path text, p_fecha_nacimiento date)
 RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo la directiva puede guardar perfiles.' USING ERRCODE='42501';END IF;
 IF p_fecha_nacimiento IS NULL THEN RAISE EXCEPTION 'Indica la fecha de nacimiento.' USING ERRCODE='22023';END IF;
 IF p_fecha_nacimiento>CURRENT_DATE OR p_fecha_nacimiento<DATE '1900-01-01' THEN RAISE EXCEPTION 'Revisa la fecha de nacimiento.' USING ERRCODE='22023';END IF;
 PERFORM set_config('privado.registro_con_fecha','1',true);
 PERFORM public.admin_guardar_perfil(p_id_usuario,NULL,p_nombres,p_apellido,p_rol,p_id_unidad,p_id_clase,p_url_foto,p_foto_path);
 PERFORM set_config('privado.registro_con_fecha','',true);
 INSERT INTO privado.usuarios_contacto(id_usuario,fecha_nacimiento) VALUES(p_id_usuario,p_fecha_nacimiento)
 ON CONFLICT(id_usuario) DO UPDATE SET fecha_nacimiento=excluded.fecha_nacimiento;
 RETURN p_id_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_hoja_salud(p_usuarios uuid[], p_actividad uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ids uuid[]; r privado.reuniones%ROWTYPE; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva genera la hoja de salud.' USING ERRCODE='42501';END IF;
 SELECT coalesce(array_agg(DISTINCT x),'{}') INTO ids FROM unnest(p_usuarios) x WHERE x IS NOT NULL;
 IF cardinality(ids) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige de 1 a 300 integrantes.' USING ERRCODE='22023';END IF;
 IF (SELECT count(*) FROM public.usuarios WHERE id_usuario=ANY(ids) AND es_activo)<>cardinality(ids) THEN
  RAISE EXCEPTION 'Alguien de la lista ya no está activo. Revisa quiénes van.' USING ERRCODE='22023';END IF;
 IF p_actividad IS NOT NULL THEN
  SELECT * INTO r FROM privado.reuniones WHERE id=p_actividad AND NOT eliminado AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'La actividad ya no está en el calendario. Elige otra.' USING ERRCODE='22023';END IF;
 END IF;
 INSERT INTO privado.hojas_salud(generada_por,actividad,cuantos) VALUES(privado.mi_id(),r.nombre,cardinality(ids));
 RETURN jsonb_build_object(
 'actividad',CASE WHEN r.id IS NOT NULL THEN jsonb_build_object('nombre',r.nombre,'fecha',r.fecha,'fecha_fin',r.fecha_fin) END,
 'generada_por',(SELECT nombres||' '||apellido FROM public.usuarios WHERE id_usuario=privado.mi_id()),'fecha',hoy,
 'integrantes',(SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
  'grupo',coalesce(un.nombre,CASE WHEN u.rol='directiva' THEN 'Directiva' ELSE 'Sin unidad' END),
  'edad',extract(year FROM age(hoy,c.fecha_nacimiento))::int,'tipo_sangre',s.tipo_sangre,
  'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,'padecimientos',s.padecimientos,'medicamentos',s.medicamentos,
  'seguro',s.seguro,'historial',to_jsonb(s.historial),'historial_otro',s.historial_otro,
  'contacto_emergencia',coalesce(c.contacto_emergencia,c.nombre_tutor),'emergencia_parentesco',c.emergencia_parentesco,'emergencia_telefono',coalesce(c.emergencia_telefono,c.celular_tutor))
  ORDER BY un.nombre NULLS LAST,u.rol='directiva',u.nombres,u.apellido,u.id_usuario)
  FROM public.usuarios u LEFT JOIN public.unidades un ON un.id_unidad=u.id_unidad
  LEFT JOIN privado.usuarios_salud s ON s.id_usuario=u.id_usuario LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario WHERE u.id_usuario=ANY(ids)));
END $function$;

REVOKE ALL ON FUNCTION privado.historial_opciones(),privado.ficha_normalizar(jsonb),privado.ficha_respondida(jsonb),privado.ficha_completa(uuid),
 privado.revisar_solicitud_ficha(),privado.solicitud_copiar(uuid,uuid,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.admin_sin_nacimiento(),public.admin_registrar_integrante(uuid,text,text,text,uuid,uuid,text,text,date) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_sin_nacimiento(),public.admin_registrar_integrante(uuid,text,text,text,uuid,uuid,text,text,date) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('059_ficha_y_datos') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
