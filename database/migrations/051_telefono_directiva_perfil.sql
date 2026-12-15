-- 051: el contacto de cada directivo propone el teléfono de su perfil.
-- Es una propuesta que solo ve Directiva: no se publica hasta guardar el contacto. Se puede cambiar por otro o dejar vacío.
BEGIN;
-- Distingue «nadie lo ha decidido» de «se dejó vacío a propósito».
ALTER TABLE privado.directiva_publica ADD COLUMN IF NOT EXISTS telefono_decidido boolean NOT NULL DEFAULT false;
UPDATE privado.directiva_publica SET telefono_decidido=true WHERE telefono<>'' AND NOT telefono_decidido;

-- El teléfono del perfil va aparte y solo en esta función; directiva_publicada, que es pública, no lo incluye.
CREATE OR REPLACE FUNCTION public.admin_directiva_publica() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(x.d||jsonb_build_object('telefono_perfil',
   CASE WHEN x.d->>'telefono'='' AND NOT coalesce(p.telefono_decidido,false) THEN privado.telefono_mexico(c.celular) END) ORDER BY x.n),'[]')
  FROM jsonb_array_elements(public.directiva_publicada()) WITH ORDINALITY x(d,n)
  LEFT JOIN privado.directiva_publica p ON p.id_usuario=(x.d->>'id_usuario')::uuid
  LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=(x.d->>'id_usuario')::uuid);
END $$;

CREATE OR REPLACE FUNCTION public.admin_contacto_directiva(p_usuario uuid,p_cargo text,p_telefono text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.id_usuario=p_usuario AND u.rol='directiva' AND u.es_activo) THEN
 RAISE EXCEPTION 'Elige un directivo con cuenta vinculada.' USING ERRCODE='22023';END IF;
 IF coalesce(length(btrim(p_cargo)),0) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Revisa el cargo.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.directiva_publica(id_usuario,cargo,telefono,visible,telefono_decidido)
 VALUES(p_usuario,btrim(p_cargo),btrim(p_telefono),true,true)
 ON CONFLICT(id_usuario) DO UPDATE SET cargo=excluded.cargo,telefono=excluded.telefono,visible=true,telefono_decidido=true;
END $$;
REVOKE ALL ON FUNCTION public.admin_directiva_publica(),public.admin_contacto_directiva(uuid,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_directiva_publica(),public.admin_contacto_directiva(uuid,text,text) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('051_telefono_directiva_perfil') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
