-- Directorio de cuentas vinculadas de Directiva y aceptación del aviso.
BEGIN;
CREATE OR REPLACE FUNCTION public.directiva_publicada() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'cargo',coalesce(d.cargo,'Directiva'),'telefono',coalesce(d.telefono,''),'foto_path',u.foto_path,'url_foto',u.url_foto)
 ORDER BY coalesce(d.cargo,'Directiva'),u.nombres),'[]')
 FROM public.usuarios u LEFT JOIN privado.directiva_publica d USING(id_usuario)
 WHERE u.es_activo AND u.rol='directiva'
 AND EXISTS(SELECT 1 FROM privado.cuentas_miembros c WHERE c.id_usuario=u.id_usuario);
$$;
CREATE OR REPLACE FUNCTION public.admin_directiva_publica() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501'; END IF;
 RETURN public.directiva_publicada();
END $$;
-- Permite firmar únicamente las fotos de los perfiles que aparecen en el directorio.
CREATE FUNCTION public.es_foto_directiva_publica(p_path text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.rol='directiva' AND u.es_activo AND u.foto_path=p_path AND p_path IS NOT NULL);
$$;
REVOKE ALL ON FUNCTION public.es_foto_directiva_publica(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.es_foto_directiva_publica(text) TO anon,authenticated;
CREATE POLICY fotos_directiva_visita ON storage.objects FOR SELECT TO anon,authenticated
 USING(bucket_id='integrantes-fotos' AND public.es_foto_directiva_publica(name));
CREATE FUNCTION public.admin_contacto_directiva(p_usuario uuid,p_cargo text,p_telefono text)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.id_usuario=p_usuario AND u.rol='directiva' AND u.es_activo) THEN
 RAISE EXCEPTION 'Elige un directivo con cuenta vinculada.' USING ERRCODE='22023'; END IF;
 IF coalesce(length(btrim(p_cargo)),0) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Revisa el cargo.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.directiva_publica(id_usuario,cargo,telefono,visible)
 VALUES(p_usuario,btrim(p_cargo),btrim(p_telefono),true)
 ON CONFLICT(id_usuario) DO UPDATE SET cargo=excluded.cargo,telefono=excluded.telefono,visible=true;
END $$;
REVOKE ALL ON FUNCTION public.admin_contacto_directiva(uuid,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_contacto_directiva(uuid,text,text) TO authenticated;

-- Los registros anteriores conservan NULL: no se presume consentimiento retroactivo.
ALTER TABLE public.solicitudes_ingreso
 ADD COLUMN privacidad_aceptada boolean,
 ADD COLUMN privacidad_version text,
 ADD COLUMN privacidad_aceptada_en timestamptz;
ALTER TABLE public.solicitudes_ingreso ALTER COLUMN privacidad_aceptada_en SET DEFAULT now();
GRANT INSERT(privacidad_aceptada,privacidad_version) ON public.solicitudes_ingreso TO anon,authenticated;
DROP POLICY solicitudes_insertar ON public.solicitudes_ingreso;
CREATE POLICY solicitudes_insertar ON public.solicitudes_ingreso FOR INSERT TO anon,authenticated
 WITH CHECK(estado='Pendiente' AND id_usuario IS NULL AND resuelto_por IS NULL AND resuelto_en IS NULL
 AND sitio_web='' AND privacidad_aceptada IS TRUE AND privacidad_version='2026-11-15' AND privacidad_aceptada_en IS NOT NULL);
INSERT INTO privado.migraciones(version) VALUES('032_directiva_privacidad') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
