-- Portada pública, solicitudes y directorio publicado de manera explícita.
BEGIN;
CREATE TABLE public.solicitudes_ingreso (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 nombre_tutor varchar(150) NOT NULL CHECK(length(btrim(nombre_tutor)) BETWEEN 2 AND 150),
 nombre_menor varchar(200) NOT NULL CHECK(length(btrim(nombre_menor)) BETWEEN 2 AND 200),
 edad smallint NOT NULL CHECK(edad BETWEEN 1 AND 99),
 telefono varchar(20) NOT NULL CHECK(telefono ~ '^\+?[0-9 ()-]{7,20}$' AND length(regexp_replace(telefono,'[^0-9]','','g')) BETWEEN 7 AND 15),
 correo varchar(254) NOT NULL CHECK(correo ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'),
 mensaje varchar(2000) NOT NULL DEFAULT '',
 sitio_web text NOT NULL DEFAULT '' CHECK(sitio_web=''),
 estado text NOT NULL DEFAULT 'Pendiente' CHECK(estado IN ('Pendiente','Aceptada','Rechazada')),
 creado_en timestamptz NOT NULL DEFAULT now(),
 resuelto_en timestamptz,
 resuelto_por uuid REFERENCES public.usuarios(id_usuario),
 id_usuario uuid UNIQUE REFERENCES public.usuarios(id_usuario)
);
ALTER TABLE public.solicitudes_ingreso ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.solicitudes_ingreso FROM PUBLIC,anon,authenticated;
GRANT INSERT(nombre_tutor,nombre_menor,edad,telefono,correo,mensaje,sitio_web) ON public.solicitudes_ingreso TO anon,authenticated;
GRANT SELECT ON public.solicitudes_ingreso TO authenticated;
CREATE POLICY solicitudes_insertar ON public.solicitudes_ingreso FOR INSERT TO anon,authenticated
 WITH CHECK(estado='Pendiente' AND id_usuario IS NULL AND resuelto_por IS NULL AND resuelto_en IS NULL AND sitio_web='');
CREATE POLICY solicitudes_directiva ON public.solicitudes_ingreso FOR SELECT TO authenticated USING(privado.es_directiva());
CREATE INDEX solicitudes_estado_fecha ON public.solicitudes_ingreso(estado,creado_en DESC);

CREATE TABLE privado.directiva_publica (
 id_usuario uuid PRIMARY KEY REFERENCES public.usuarios(id_usuario) ON DELETE CASCADE,
 cargo varchar(80) NOT NULL DEFAULT 'Directiva',
 telefono varchar(20) NOT NULL DEFAULT '' CHECK(telefono='' OR (telefono ~ '^\+?[0-9 ()-]{7,20}$' AND length(regexp_replace(telefono,'[^0-9]','','g')) BETWEEN 7 AND 15)),
 foto_path text,
 visible boolean NOT NULL DEFAULT false
);
ALTER TABLE privado.directiva_publica ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.directiva_publica FROM PUBLIC,anon,authenticated;
INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 VALUES('directiva-publica','directiva-publica',true,2097152,ARRAY['image/webp','image/jpeg','image/png'])
 ON CONFLICT(id) DO NOTHING;
CREATE POLICY directiva_foto_insertar ON storage.objects FOR INSERT TO authenticated
 WITH CHECK(bucket_id='directiva-publica' AND privado.es_directiva());
CREATE POLICY directiva_foto_leer ON storage.objects FOR SELECT TO authenticated
 USING(bucket_id='directiva-publica' AND privado.es_directiva());
CREATE POLICY directiva_foto_borrar ON storage.objects FOR DELETE TO authenticated
 USING(bucket_id='directiva-publica' AND privado.es_directiva());

CREATE FUNCTION public.directiva_publicada() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'cargo',d.cargo,'telefono',d.telefono,'foto_path',d.foto_path) ORDER BY d.cargo,u.nombres),'[]')
 FROM privado.directiva_publica d JOIN public.usuarios u USING(id_usuario)
 WHERE d.visible AND u.es_activo AND u.rol='directiva';
$$;
CREATE FUNCTION public.admin_directiva_publica() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501'; END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'cargo',coalesce(d.cargo,'Directiva'),'telefono',coalesce(d.telefono,''),'foto_path',d.foto_path,'visible',coalesce(d.visible,false))
 ORDER BY u.nombres),'[]') FROM public.usuarios u LEFT JOIN privado.directiva_publica d USING(id_usuario)
 WHERE u.rol='directiva' AND u.es_activo);
END $$;
CREATE FUNCTION public.admin_publicar_directivo(p_usuario uuid,p_cargo text,p_telefono text,p_foto text,p_visible boolean)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=p_usuario AND rol='directiva' AND es_activo) THEN
 RAISE EXCEPTION 'Elige un directivo activo.' USING ERRCODE='22023'; END IF;
 IF length(btrim(p_cargo)) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Revisa el cargo.' USING ERRCODE='22023'; END IF;
 IF p_foto IS NOT NULL AND (split_part(p_foto,'/',1)<>p_usuario::text OR NOT EXISTS(
 SELECT 1 FROM storage.objects WHERE bucket_id='directiva-publica' AND name=p_foto)) THEN
 RAISE EXCEPTION 'La foto no pertenece al directivo.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.directiva_publica(id_usuario,cargo,telefono,foto_path,visible)
 VALUES(p_usuario,btrim(p_cargo),btrim(p_telefono),p_foto,p_visible)
 ON CONFLICT(id_usuario) DO UPDATE SET cargo=excluded.cargo,telefono=excluded.telefono,foto_path=excluded.foto_path,visible=excluded.visible;
END $$;
CREATE FUNCTION public.admin_resolver_solicitud(p_solicitud uuid,p_accion text,p_nombres text DEFAULT NULL,p_apellido text DEFAULT NULL)
 RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE s public.solicitudes_ingreso%ROWTYPE; miembro uuid;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva puede gestionar solicitudes.' USING ERRCODE='42501'; END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023'; END IF;
 IF p_accion NOT IN ('Aceptar','Rechazar') OR p_accion IS NULL THEN RAISE EXCEPTION 'Acción inválida.' USING ERRCODE='22023'; END IF;
 IF s.estado<>'Pendiente' THEN RETURN s.id_usuario; END IF;
 IF p_accion='Aceptar' THEN
 miembro:=gen_random_uuid();
 PERFORM public.admin_guardar_integrante(miembro,NULL,p_nombres,p_apellido,'conquistador',NULL,NULL,NULL);
 UPDATE privado.usuarios_contacto SET nombre_tutor=s.nombre_tutor,celular_tutor=s.telefono WHERE id_usuario=miembro;
 END IF;
 UPDATE public.solicitudes_ingreso SET estado=CASE WHEN p_accion='Aceptar' THEN 'Aceptada' ELSE 'Rechazada' END,
 resuelto_en=now(),resuelto_por=(SELECT id_usuario FROM privado.cuentas_miembros WHERE auth_id=auth.uid()),id_usuario=miembro WHERE id=s.id;
 RETURN miembro;
END $$;
REVOKE ALL ON FUNCTION public.directiva_publicada(),public.admin_directiva_publica(),public.admin_publicar_directivo(uuid,text,text,text,boolean),public.admin_resolver_solicitud(uuid,text,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.directiva_publicada() TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_directiva_publica(),public.admin_publicar_directivo(uuid,text,text,text,boolean),public.admin_resolver_solicitud(uuid,text,text,text) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('031_portada_solicitudes') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
