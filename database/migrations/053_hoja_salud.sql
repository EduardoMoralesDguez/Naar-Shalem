-- 053: hoja de salud para campamentos. Solo Directiva la genera y cada vez queda registrado
-- quién, cuándo, para qué actividad y de cuántas personas. No se guardan los datos ni la lista.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.hojas_salud(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 generada_por uuid,
 generada_en timestamptz NOT NULL DEFAULT now(),
 actividad text,
 cuantos integer NOT NULL
);
ALTER TABLE privado.hojas_salud ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.hojas_salud FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.admin_hoja_salud(p_usuarios uuid[],p_actividad uuid DEFAULT NULL) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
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
  'alergias',s.alergias,'padecimientos',s.padecimientos,'medicamentos',s.medicamentos,
  'contacto_emergencia',c.contacto_emergencia,'emergencia_parentesco',c.emergencia_parentesco,'emergencia_telefono',c.emergencia_telefono)
  ORDER BY un.nombre NULLS LAST,u.rol='directiva',u.nombres,u.apellido,u.id_usuario)
  FROM public.usuarios u LEFT JOIN public.unidades un ON un.id_unidad=u.id_unidad
  LEFT JOIN privado.usuarios_salud s ON s.id_usuario=u.id_usuario LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario WHERE u.id_usuario=ANY(ids)));
END $$;
REVOKE ALL ON FUNCTION public.admin_hoja_salud(uuid[],uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.admin_hoja_salud(uuid[],uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('053_hoja_salud') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
