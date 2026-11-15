-- Consulta unificada y de solo lectura por ciclo. No cambia el ciclo activo.
BEGIN;
CREATE OR REPLACE FUNCTION public.periodos_ciclo(p_ciclo uuid DEFAULT NULL) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE p jsonb; ciclo uuid; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos y ciclos.' USING ERRCODE='42501';END IF;
 p:=public.organizacion_panel(p_ciclo);ciclo:=(p->>'id_ciclo')::uuid;
 RETURN p||jsonb_build_object('admin',true,'anio',(SELECT anio FROM public.ciclos WHERE id_ciclo=ciclo),
 'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'ciclo_finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo),
 'periodos',coalesce((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.desde) FROM privado.competencia_periodos x WHERE x.id_ciclo=ciclo),'[]'),
 'reuniones','[]'::jsonb,'cortes','[]'::jsonb);
END $$;
REVOKE ALL ON FUNCTION public.periodos_ciclo(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.periodos_ciclo(uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.periodos_resultado(p_periodo uuid) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE p privado.competencia_periodos%ROWTYPE;BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva consulta el archivo.' USING ERRCODE='42501';END IF;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=p_periodo;
 IF p.id IS NULL THEN RAISE EXCEPTION 'Periodo no disponible.' USING ERRCODE='22023';END IF;
 RETURN jsonb_build_object('nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',false,'pendientes','[]'::jsonb,'puede_cerrar',false,'resultados',privado.competencia_ranking(p.id_ciclo,p.desde,p.hasta,true));
END $$;
REVOKE ALL ON FUNCTION public.periodos_resultado(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.periodos_resultado(uuid) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('030_periodos_ciclos') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
