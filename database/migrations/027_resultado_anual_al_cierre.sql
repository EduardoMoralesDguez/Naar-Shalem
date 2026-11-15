-- El anual solo se publica al finalizar el ciclo; no hay destacados anuales.
BEGIN;
CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL,p_desde date DEFAULT NULL,p_hasta date DEFAULT NULL,p_seccion text DEFAULT 'todo') RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE j jsonb; p privado.competencia_periodos%ROWTYPE; actual privado.competencia_periodos%ROWTYPE; ciclo uuid; anio int; r privado.reuniones%ROWTYPE; BEGIN
 j:=privado.competencia_vista_025(p_reunion,p_desde,p_hasta,p_seccion);
 ciclo:=(j->>'id_ciclo')::uuid;anio:=(j->>'anio')::int;
 SELECT * INTO actual FROM privado.competencia_periodos WHERE id_ciclo=ciclo AND (now() AT TIME ZONE 'America/Mexico_City')::date BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodos_version',26,'periodo_actual',CASE WHEN actual.id IS NOT NULL THEN jsonb_build_object('id',actual.id,'nombre',actual.nombre,'desde',actual.desde,'hasta',actual.hasta,'cerrado',actual.corte IS NOT NULL) END);
 IF p_reunion IS NOT NULL AND j->'captura'<>'null'::jsonb THEN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id_ciclo=r.id_ciclo AND r.fecha BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodo_captura',CASE WHEN p.id IS NOT NULL THEN jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) END);
 j:=jsonb_set(j,'{captura}',(j->'captura')||jsonb_build_object('periodo_bloqueado',p.id IS NULL OR p.corte IS NOT NULL OR coalesce((j->>'ciclo_finalizado')::boolean,false)));
 END IF;
 IF p_seccion IN ('resultados','todo') THEN
 j:=j||jsonb_build_object('destacados_periodo',jsonb_build_object('destacados',CASE WHEN actual.id IS NOT NULL THEN privado.competencia_ranking(ciclo,actual.desde,actual.hasta,false)->'destacados' ELSE '[]'::jsonb END));
 IF privado.es_directiva() THEN
 j:=j||jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(to_jsonb(pp) ORDER BY pp.desde) FROM privado.competencia_periodos pp WHERE pp.id_ciclo=ciclo),'[]'));
 IF p_desde IS NULL AND actual.id IS NOT NULL THEN
 j:=j||jsonb_build_object('desde',actual.desde,'hasta',actual.hasta,'resultados',privado.competencia_ranking(ciclo,actual.desde,actual.hasta,true));
 END IF;END IF;
 END IF;
 RETURN j;
END $$;
INSERT INTO privado.migraciones(version) VALUES('027_resultado_anual_al_cierre') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
