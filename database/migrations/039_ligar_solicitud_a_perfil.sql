-- 039: una solicitud puede completar el perfil que ya existe en lugar de crear otro.
-- Directiva siempre confirma la identidad: nada se vincula ni se reemplaza de forma automática.
BEGIN;

-- Quien ingresó con una solicitud puede mandar otra después para pedir su cuenta.
ALTER TABLE public.solicitudes_ingreso DROP CONSTRAINT IF EXISTS solicitudes_ingreso_id_usuario_key;
CREATE INDEX IF NOT EXISTS solicitudes_ingreso_perfil ON public.solicitudes_ingreso(id_usuario) WHERE id_usuario IS NOT NULL;

-- Palabras de un nombre sin acentos ni partículas, para comparar «José de la Cruz» con «Jose Cruz».
CREATE OR REPLACE FUNCTION privado.palabras_nombre(p_texto text) RETURNS text[] LANGUAGE sql IMMUTABLE SET search_path='' AS $$
 SELECT coalesce(array_agg(DISTINCT w),'{}'::text[]) FROM unnest(regexp_split_to_array(translate(lower(coalesce(p_texto,'')),'áàäâéèëêíìïîóòöôúùüûñÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ','aaaaeeeeiiiioooouuuunaaaaeeeeiiiioooouuuun'),'[^a-z0-9]+')) w
 WHERE length(w)>=2 AND w NOT IN ('de','la','del','los','las');
$$;
-- Últimos diez dígitos: ignora espacios, guiones y la clave del país.
CREATE OR REPLACE FUNCTION privado.telefono_comparable(p_texto text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path='' AS $$
 SELECT nullif(right(regexp_replace(coalesce(p_texto,''),'[^0-9]','','g'),10),'');
$$;

-- Sin texto devuelve los perfiles parecidos a la solicitud; con texto, los que contienen ese nombre.
CREATE OR REPLACE FUNCTION public.admin_perfiles_solicitud(p_solicitud uuid,p_buscar text DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE s public.solicitudes_ingreso%ROWTYPE; buscadas text[]:=privado.palabras_nombre(p_buscar); pedidas text[]; resultado jsonb; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023';END IF;
 IF btrim(coalesce(p_buscar,''))<>'' AND cardinality(buscadas)=0 THEN RETURN '[]'::jsonb;END IF;
 pedidas:=privado.palabras_nombre(s.nombre_menor);
 WITH base AS (
  SELECT u.id_usuario,u.nombres||' '||u.apellido nombre,u.es_activo,un.nombre unidad,cl.nombre clase,c.correo_personal,c.celular,c.nombre_tutor,c.celular_tutor,c.fecha_nacimiento,
   coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=u.id_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) cuenta,
   (SELECT lower(a.email) FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE m.id_usuario=u.id_usuario) correo_cuenta,
   privado.palabras_nombre(u.nombres||' '||u.apellido) palabras
  FROM public.usuarios u LEFT JOIN public.unidades un USING(id_unidad) LEFT JOIN public.clases cl USING(id_clase)
  LEFT JOIN privado.usuarios_contacto c USING(id_usuario) LEFT JOIN privado.invitaciones_cuenta i USING(id_usuario)
 ), comparada AS (
  SELECT b.*,(SELECT count(*) FROM unnest(b.palabras) w WHERE w=ANY(pedidas)) comunes,
   coalesce(b.fecha_nacimiento=s.fecha_nacimiento,false) nacimiento,
   coalesce(privado.telefono_comparable(b.celular_tutor)=privado.telefono_comparable(s.telefono),false) telefono,
   coalesce(lower(b.correo_personal)=lower(s.correo),false) correo FROM base b
 ), puntuada AS (
  SELECT *,(comunes>=2)::int*3+correo::int*3+nacimiento::int*2+telefono::int*2 puntos FROM comparada
  WHERE CASE WHEN cardinality(buscadas)>0 THEN NOT EXISTS(SELECT 1 FROM unnest(buscadas) t WHERE NOT EXISTS(SELECT 1 FROM unnest(palabras) w WHERE w LIKE t||'%'))
   ELSE comunes>=2 OR correo OR telefono OR (nacimiento AND comunes>=1) END
  ORDER BY puntos DESC,comunes DESC,nombre,id_usuario LIMIT 8
 )
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',id_usuario,'nombre',nombre,'activo',es_activo,'unidad',unidad,'clase',clase,'cuenta',cuenta,'correo_cuenta',correo_cuenta,
  'coincide',to_jsonb(array_remove(ARRAY[CASE WHEN comunes>=2 THEN 'nombre' END,CASE WHEN nacimiento THEN 'fecha_nacimiento' END,CASE WHEN telefono THEN 'telefono_tutor' END,CASE WHEN correo THEN 'correo_personal' END],NULL)),
  'datos',jsonb_build_object('fecha_nacimiento',fecha_nacimiento,'correo_personal',correo_personal,'telefono_personal',celular,'nombre_tutor',nombre_tutor,'telefono_tutor',celular_tutor))
  ORDER BY puntos DESC,comunes DESC,nombre,id_usuario),'[]'::jsonb) INTO resultado FROM puntuada;
 RETURN resultado;
END $$;

-- p_datos trae los valores que Directiva eligió y, en «anterior», los que vio en el perfil.
CREATE OR REPLACE FUNCTION public.admin_ligar_solicitud(p_solicitud uuid,p_usuario uuid,p_datos jsonb) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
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
 PERFORM public.admin_personales(p_usuario,(p_datos-'anterior')||jsonb_build_object('tipo_sangre',actual->'tipo_sangre'));
 UPDATE public.solicitudes_ingreso SET estado='Aceptada',resuelto_en=now(),resuelto_por=privado.mi_id(),id_usuario=p_usuario WHERE id=s.id;
 RETURN p_usuario;
END $$;

REVOKE ALL ON FUNCTION privado.palabras_nombre(text),privado.telefono_comparable(text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.admin_perfiles_solicitud(uuid,text),public.admin_ligar_solicitud(uuid,uuid,jsonb) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_perfiles_solicitud(uuid,text),public.admin_ligar_solicitud(uuid,uuid,jsonb) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('039_ligar_solicitud_a_perfil') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
