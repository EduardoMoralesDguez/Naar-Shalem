-- 037: aviso de ciclo, periodos mensuales y competencia de unidades por periodo.
-- No modifica puntajes, cortes ni periodos existentes. El año es la suma de sus periodos.
BEGIN;

-- Crea los meses del ciclo que todavía no terminan y no chocan con otro periodo.
CREATE OR REPLACE FUNCTION privado.crear_meses_ciclo(p_ciclo uuid) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE anio int; mes int; inicio date; fin date; creados int:=0; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 nombres text[]:=ARRAY['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre']; BEGIN
 SELECT c.anio INTO anio FROM public.ciclos c WHERE c.id_ciclo=p_ciclo;
 FOR mes IN 1..12 LOOP
  inicio:=make_date(anio,mes,1);fin:=(inicio+interval '1 month'-interval '1 day')::date;
  CONTINUE WHEN fin<hoy OR EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=p_ciclo AND p.desde<=fin AND p.hasta>=inicio);
  INSERT INTO privado.competencia_periodos(id_ciclo,nombre,desde,hasta) VALUES(p_ciclo,nombres[mes],inicio,fin);
  creados:=creados+1;
 END LOOP;
 RETURN creados;
END $$;

-- Situación del ciclo para avisos y navegación. Fechas y nombres de periodos, sin puntajes.
CREATE OR REPLACE FUNCTION public.estado_ciclo() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; actual int:=extract(year FROM hoy)::int; BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 RETURN jsonb_build_object('hoy',hoy,'anio_actual',actual,'id_ciclo',c.id_ciclo,'anio',c.anio,
 'situacion',CASE WHEN c.id_ciclo IS NULL THEN 'sin_ciclo' WHEN c.anio<actual THEN 'vencido' ELSE 'vigente' END,
 'finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales f WHERE f.id_ciclo=c.id_ciclo),
 'periodos',coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) ORDER BY p.desde) FROM privado.competencia_periodos p WHERE p.id_ciclo=c.id_ciclo),'[]'));
END $$;

-- Un año equivocado (2036 en lugar de 2027) impediría abrir los ciclos siguientes.
DO $$ BEGIN
 IF to_regprocedure('privado.organizacion_guardar_036(text,jsonb)') IS NULL THEN
  ALTER FUNCTION public.organizacion_guardar(text,jsonb) SET SCHEMA privado;
  ALTER FUNCTION privado.organizacion_guardar(text,jsonb) RENAME TO organizacion_guardar_036;
 END IF;
 IF to_regprocedure('privado.competencia_vista_036(uuid,date,date,text)') IS NULL THEN
  ALTER FUNCTION public.competencia_vista(uuid,date,date,text) SET SCHEMA privado;
  ALTER FUNCTION privado.competencia_vista(uuid,date,date,text) RENAME TO competencia_vista_036;
 END IF;
END $$;
CREATE OR REPLACE FUNCTION public.organizacion_guardar(p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE actual int:=extract(year FROM now() AT TIME ZONE 'America/Mexico_City')::int; BEGIN
 IF p_accion='ciclo' AND privado.es_directiva() AND coalesce((p_datos->>'anio')::int,0) NOT IN (actual,actual+1) THEN
  RAISE EXCEPTION 'El ciclo debe ser del año % o %.',actual,actual+1 USING ERRCODE='22023';END IF;
 PERFORM privado.organizacion_guardar_036(p_accion,p_datos);
 IF p_accion='ciclo' AND coalesce((p_datos->>'meses')::boolean,false) THEN
  PERFORM privado.crear_meses_ciclo(id_ciclo) FROM public.ciclos WHERE es_activo;
 END IF;
END $$;

-- Crear meses, cambiar o eliminar periodos abiertos. No mueve puntajes entre periodos.
CREATE OR REPLACE FUNCTION public.periodo_administrar(p_operacion uuid,p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; anterior privado.competencia_operaciones%ROWTYPE; p privado.competencia_periodos%ROWTYPE; v_desde date; v_hasta date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos.' USING ERRCODE='42501';END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
  IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL OR ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'El ciclo cambió. Actualiza.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'Reabre el ciclo antes de cambiar sus periodos.' USING ERRCODE='22023';END IF;
 IF p_accion='periodo_meses' THEN
  IF privado.crear_meses_ciclo(ciclo)=0 THEN RAISE EXCEPTION 'No hay meses disponibles por crear.' USING ERRCODE='22023';END IF;
 ELSIF p_accion IN ('periodo_editar','periodo_eliminar') THEN
  SELECT * INTO p FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid AND id_ciclo=ciclo FOR UPDATE;
  IF p.id IS NULL OR p.corte IS NOT NULL THEN RAISE EXCEPTION 'Solo se pueden cambiar periodos abiertos.' USING ERRCODE='22023';END IF;
  -- Evita sobrescribir un cambio hecho desde otro dispositivo.
  IF p.nombre IS DISTINCT FROM p_datos->'anterior'->>'nombre' OR p.desde IS DISTINCT FROM (p_datos->'anterior'->>'desde')::date OR p.hasta IS DISTINCT FROM (p_datos->'anterior'->>'hasta')::date THEN
   RAISE EXCEPTION 'El periodo cambió. Actualiza antes de guardar.' USING ERRCODE='40001';END IF;
  IF p_accion='periodo_eliminar' THEN
   IF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id) THEN RAISE EXCEPTION 'Este periodo tiene puntajes guardados y no se puede eliminar.' USING ERRCODE='22023';END IF;
   DELETE FROM privado.competencia_periodos WHERE id=p.id;
  ELSE
   v_desde:=(p_datos->>'desde')::date;v_hasta:=(p_datos->>'hasta')::date;
   IF v_desde IS NULL OR v_hasta IS NULL OR v_hasta<v_desde OR length(btrim(coalesce(p_datos->>'nombre',''))) NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'Revisa el nombre y las fechas del periodo.' USING ERRCODE='22023';END IF;
   IF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id AND fecha NOT BETWEEN v_desde AND v_hasta) THEN RAISE EXCEPTION 'Hay puntajes guardados fuera de esas fechas. El periodo debe incluirlos.' USING ERRCODE='22023';END IF;
   -- validar_periodo_026 comprueba el año y que no se superponga con otro.
   UPDATE privado.competencia_periodos SET nombre=btrim(p_datos->>'nombre'),desde=v_desde,hasta=v_hasta WHERE id=p.id;
  END IF;
 ELSE RAISE EXCEPTION 'Acción no disponible.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $$;

-- Puntos de cada unidad por periodo y total del año, con la unidad histórica de cada captura.
CREATE OR REPLACE FUNCTION privado.competencia_resumen_anual(p_ciclo uuid,p_anio int) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 WITH filas AS (SELECT d.id_unidad,d.unidad,d.puntos,p.id periodo FROM privado.competencia_detalle(p_ciclo,make_date(p_anio,1,1),make_date(p_anio,12,31)) d
  LEFT JOIN privado.competencia_periodos p ON p.id_ciclo=p_ciclo AND d.fecha BETWEEN p.desde AND p.hasta WHERE d.id_unidad IS NOT NULL),
 celdas AS (SELECT id_unidad,periodo,sum(puntos) puntos FROM filas WHERE periodo IS NOT NULL GROUP BY id_unidad,periodo),
 totales AS (SELECT id_unidad id,max(unidad) nombre,sum(puntos) total FROM filas GROUP BY id_unidad)
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'nombre',t.nombre,'total',t.total,
  'periodos',coalesce((SELECT jsonb_object_agg(c.periodo,c.puntos) FROM celdas c WHERE c.id_unidad=t.id),'{}'::jsonb)) ORDER BY t.total DESC,t.nombre,t.id),'[]'::jsonb) FROM totales t;
$$;

CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL,p_desde date DEFAULT NULL,p_hasta date DEFAULT NULL,p_seccion text DEFAULT 'todo') RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE j jsonb; ciclo uuid; BEGIN
 j:=privado.competencia_vista_036(p_reunion,p_desde,p_hasta,p_seccion);ciclo:=(j->>'id_ciclo')::uuid;
 IF ciclo IS NULL THEN RETURN j;END IF;
 j:=j||jsonb_build_object('periodos_ciclo',coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) ORDER BY p.desde) FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo),'[]'));
 IF p_seccion IN ('resultados','todo') THEN
  -- Solo nombres en orden alfabético: lugares y puntos se conocen al cerrar el periodo.
  j:=j||jsonb_build_object('unidades_compiten',coalesce((SELECT jsonb_agg(u.nombre ORDER BY u.nombre) FROM public.unidades u WHERE u.id_ciclo=ciclo AND u.es_activa),'[]'));
  IF privado.es_directiva() THEN j:=j||jsonb_build_object('resumen_anual',privado.competencia_resumen_anual(ciclo,(j->>'anio')::int));END IF;
 END IF;
 RETURN j;
END $$;

REVOKE ALL ON FUNCTION privado.crear_meses_ciclo(uuid),privado.organizacion_guardar_036(text,jsonb),privado.competencia_vista_036(uuid,date,date,text),privado.competencia_resumen_anual(uuid,int) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.estado_ciclo(),public.organizacion_guardar(text,jsonb),public.periodo_administrar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.estado_ciclo(),public.organizacion_guardar(text,jsonb),public.periodo_administrar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('037_ciclo_y_competencia_por_periodo') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
