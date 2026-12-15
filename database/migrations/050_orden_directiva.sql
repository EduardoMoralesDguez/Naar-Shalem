-- 050: Directiva decide en qué orden aparece en la página pública.
-- Quien no tiene lugar (por ejemplo, un directivo nuevo) va al final, por cargo y nombre como antes.
BEGIN;
ALTER TABLE privado.directiva_publica ADD COLUMN IF NOT EXISTS orden integer;

CREATE OR REPLACE FUNCTION public.directiva_publicada() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'cargo',coalesce(d.cargo,'Directiva'),'telefono',coalesce(d.telefono,''),'foto_path',u.foto_path,'url_foto',u.url_foto)
 ORDER BY d.orden NULLS LAST,coalesce(d.cargo,'Directiva'),u.nombres,u.id_usuario),'[]')
 FROM public.usuarios u LEFT JOIN privado.directiva_publica d USING(id_usuario)
 WHERE u.es_activo AND u.rol='directiva'
 AND EXISTS(SELECT 1 FROM privado.cuentas_miembros c WHERE c.id_usuario=u.id_usuario);
$$;

-- Recibe la lista completa, de primero a último.
CREATE OR REPLACE FUNCTION public.admin_ordenar_directiva(p_ids uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE actuales uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('directiva_publica',50));
 SELECT coalesce(array_agg((x->>'id_usuario')::uuid ORDER BY x->>'id_usuario'),'{}') INTO actuales FROM jsonb_array_elements(public.directiva_publicada()) x;
 IF actuales IS DISTINCT FROM (SELECT coalesce(array_agg(i ORDER BY i::text),'{}') FROM unnest(p_ids) i) THEN
  RAISE EXCEPTION 'La Directiva cambió. Revisa la lista y vuelve a ordenarla.' USING ERRCODE='40001';END IF;
 INSERT INTO privado.directiva_publica(id_usuario,orden) SELECT i,n FROM unnest(p_ids) WITH ORDINALITY t(i,n)
 ON CONFLICT(id_usuario) DO UPDATE SET orden=excluded.orden;
END $$;
REVOKE ALL ON FUNCTION public.admin_ordenar_directiva(uuid[]) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_ordenar_directiva(uuid[]) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('050_orden_directiva') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
