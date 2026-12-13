-- 038: cobros del capitán sin lista de asistencia y sin conexión.
-- El cobro conserva la fecha de su reunión aunque llegue hasta tres días después; `creado_en` guarda cuándo se envió.
-- Lo que ya no puede aplicarse solo queda en privado.cobros_revision para que Directiva lo resuelva.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.cobros_revision(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 operacion uuid NOT NULL,
 reunion uuid NOT NULL REFERENCES privado.reuniones(id) ON DELETE CASCADE,
 id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario) ON DELETE CASCADE,
 importe integer NOT NULL CHECK(importe>0),
 motivo text NOT NULL CHECK(motivo IN ('fuera_plazo','reunion_cancelada','reunion_cerrada','periodo_cerrado','abono_previo','integrante')),
 auth_id uuid NOT NULL,
 enviado_en timestamptz NOT NULL DEFAULT now(),
 estado text NOT NULL DEFAULT 'pendiente' CHECK(estado IN ('pendiente','aplicado','descartado')),
 resuelto_por uuid,
 resuelto_en timestamptz
);
-- Dos capitanes pueden reportar el mismo dinero: solo queda una revisión abierta.
CREATE UNIQUE INDEX IF NOT EXISTS cobros_revision_pendiente ON privado.cobros_revision(reunion,id_usuario) WHERE estado='pendiente';
ALTER TABLE privado.cobros_revision ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.cobros_revision FROM PUBLIC,anon,authenticated;

-- Lo que falta por pagar de una cuota vigente; NULL si el integrante no la debe.
CREATE OR REPLACE FUNCTION privado.cuota_pendiente(p_periodo uuid,p_usuario uuid) RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT c.importe-coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)::integer
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.periodo=p_periodo AND c.id_usuario=p_usuario AND NOT p.cancelado;
$$;

CREATE OR REPLACE FUNCTION privado.cuota_version(p_usuario uuid,p_ciclo uuid) RETURNS bigint LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce((SELECT version FROM privado.cuota_cuentas WHERE id_usuario=p_usuario AND id_ciclo=p_ciclo),1);
$$;

-- El cobro no depende de la asistencia. Se ejecuta con los candados de reunion_integrada_guardar.
CREATE OR REPLACE FUNCTION privado.capitan_cobrar(p_operacion uuid,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; a privado.competencia_operaciones%ROWTYPE; x jsonb; v_usuario uuid; falta int; v_motivo text; general text; cancelada boolean;
 hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 SELECT * INTO a FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
  IF a.auth_id IS DISTINCT FROM auth.uid() OR a.accion<>'capitan_cobrar' OR a.datos<>p_datos THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 IF p_operacion IS NULL OR (p_datos->>'epoca')::uuid IS DISTINCT FROM (SELECT token FROM privado.cuota_epoca) THEN RAISE EXCEPTION 'Los datos se reiniciaron. Descarta este cobro anterior.' USING ERRCODE='40001';END IF;
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
 SELECT * INTO r FROM privado.reuniones WHERE id=(p_datos->>'reunion')::uuid;
 IF u.rol IS DISTINCT FROM 'capitan' OR u.id_unidad IS NULL OR r.id IS NULL OR r.id_ciclo IS DISTINCT FROM u.id_ciclo
  OR NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=r.id_ciclo AND es_activo) THEN RAISE EXCEPTION 'Sin permiso para esta reunión.' USING ERRCODE='42501';END IF;
 IF jsonb_typeof(p_datos->'pagos') IS DISTINCT FROM 'array' OR jsonb_array_length(p_datos->'pagos')=0 THEN RAISE EXCEPTION 'Marca a quién le cobraste.' USING ERRCODE='22023';END IF;
 cancelada:=r.eliminado OR r.estado='anulada';
 general:=CASE WHEN cancelada THEN 'reunion_cancelada'
  WHEN hoy NOT BETWEEN r.fecha AND r.fecha+3 THEN 'fuera_plazo'
  WHEN EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=r.id_ciclo AND r.fecha BETWEEN p.desde AND p.hasta AND p.corte IS NOT NULL) OR EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=r.id_ciclo) THEN 'periodo_cerrado'
  WHEN EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=r.id AND cerrado) THEN 'reunion_cerrada' END;
 FOR x IN SELECT value FROM jsonb_array_elements(p_datos->'pagos') LOOP
  v_usuario:=(x->>'id_usuario')::uuid;
  IF (x->>'importe')::int IS DISTINCT FROM 1000 OR NOT EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=r.id AND c.id_usuario=v_usuario AND c.id_unidad=u.id_unidad) THEN RAISE EXCEPTION 'Cobro inválido.' USING ERRCODE='42501';END IF;
  falta:=privado.cuota_pendiente(r.periodo_cuota,v_usuario);
  -- Alguien más ya registró esta cuota: es el mismo dinero y no se cobra dos veces.
  CONTINUE WHEN NOT cancelada AND falta<=0;
  v_motivo:=coalesce(general,CASE
   WHEN falta IS NULL OR NOT EXISTS(SELECT 1 FROM public.usuarios m JOIN privado.cuota_cargos c ON c.id_usuario=m.id_usuario AND c.periodo=r.periodo_cuota
    WHERE m.id_usuario=v_usuario AND m.es_activo AND m.id_ciclo=r.id_ciclo AND m.id_unidad=u.id_unidad AND c.id_unidad=u.id_unidad) THEN 'integrante'
   WHEN falta<>1000 THEN 'abono_previo'
   WHEN EXISTS(SELECT 1 FROM privado.cuota_cargos WHERE periodo=r.periodo_cuota AND id_usuario=v_usuario AND cerrado) THEN 'reunion_cerrada' END);
  IF v_motivo IS NULL THEN
   PERFORM public.cuotas_operar(gen_random_uuid(),'pago',jsonb_build_object('id_usuario',v_usuario,'importe',1000,'version',privado.cuota_version(v_usuario,r.id_ciclo),'id_ciclo',r.id_ciclo,'epoca',p_datos->'epoca','periodos',jsonb_build_array(r.periodo_cuota),'fecha',r.fecha));
  ELSE
   INSERT INTO privado.cobros_revision(operacion,reunion,id_usuario,importe,motivo,auth_id) VALUES(p_operacion,r.id,v_usuario,1000,v_motivo,auth.uid()) ON CONFLICT DO NOTHING;
  END IF;
 END LOOP;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),'capitan_cobrar',p_datos);
END $$;

-- Si el capitán se adelantó, la captura de Directiva no repite el cobro ni se pierde por un cambio de versión.
CREATE OR REPLACE FUNCTION privado.pagos_vigentes(p_datos jsonb) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(CASE WHEN t.falta=1000 THEN t.x||jsonb_build_object('version',privado.cuota_version((t.x->>'id_usuario')::uuid,t.id_ciclo)) ELSE t.x END ORDER BY t.n),'[]'::jsonb)
 FROM (SELECT e.x,e.n,r.id_ciclo,privado.cuota_pendiente(r.periodo_cuota,(e.x->>'id_usuario')::uuid) falta
  FROM jsonb_array_elements(p_datos->'pagos') WITH ORDINALITY e(x,n) JOIN privado.reuniones r ON r.id=(p_datos->>'reunion')::uuid) t
 WHERE t.falta IS NULL OR t.falta>0;
$$;

CREATE OR REPLACE FUNCTION public.reunion_integrada_guardar(p_operacion uuid,p_accion text,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE nueva boolean; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 IF p_accion='capitan_cobrar' THEN PERFORM privado.capitan_cobrar(p_operacion,p_datos);RETURN;END IF;
 nueva:=NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion);
 IF nueva AND p_accion IN ('unidad_integrada','cerrar_integrada','captura') THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid); END IF;
 IF nueva AND p_accion='unidad_integrada' AND privado.es_directiva() AND jsonb_typeof(p_datos->'pagos')='array' THEN
  PERFORM privado.reunion_integrada_guardar_025(p_operacion,p_accion,p_datos||jsonb_build_object('pagos',privado.pagos_vigentes(p_datos)));
  -- Un reintento trae los datos originales: se conservan para reconocerlo.
  UPDATE privado.competencia_operaciones SET datos=p_datos WHERE id=p_operacion;
  RETURN;
 END IF;
 PERFORM privado.reunion_integrada_guardar_025(p_operacion,p_accion,p_datos);
END $$;

CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL,p_desde date DEFAULT NULL,p_hasta date DEFAULT NULL,p_seccion text DEFAULT 'todo') RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE j jsonb; ciclo uuid; dia date; abierto boolean; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 j:=privado.competencia_vista_036(p_reunion,p_desde,p_hasta,p_seccion);ciclo:=(j->>'id_ciclo')::uuid;
 IF ciclo IS NULL THEN RETURN j;END IF;
 j:=j||jsonb_build_object('periodos_ciclo',coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) ORDER BY p.desde) FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo),'[]'));
 -- El teléfono guarda el plazo para permitir el cobro sin conexión. Solo el capitán de la unidad recibe estos datos.
 IF j ? 'capitan_captura' THEN
  dia:=(j->'captura'->>'fecha')::date;
  abierto:=NOT coalesce((j->'captura'->>'puntaje_cerrado')::boolean,false) AND NOT coalesce((j->'captura'->>'periodo_bloqueado')::boolean,true);
  j:=j||jsonb_build_object('capitan_captura',abierto AND hoy BETWEEN dia AND dia+3,
   'cobro_capitan',CASE WHEN abierto THEN jsonb_build_object('desde',dia,'hasta',dia+3) END,
   'cobros_en_revision',coalesce((SELECT jsonb_agg(v.id_usuario) FROM privado.cobros_revision v JOIN privado.convocados c ON c.reunion=v.reunion AND c.id_usuario=v.id_usuario
    WHERE v.reunion=p_reunion AND v.estado='pendiente' AND c.id_unidad=(SELECT id_unidad FROM public.usuarios WHERE id_usuario=privado.mi_id())),'[]'));
 END IF;
 IF p_seccion IN ('resultados','todo') THEN
  -- Solo nombres en orden alfabético: lugares y puntos se conocen al cerrar el periodo.
  j:=j||jsonb_build_object('unidades_compiten',coalesce((SELECT jsonb_agg(u.nombre ORDER BY u.nombre) FROM public.unidades u WHERE u.id_ciclo=ciclo AND u.es_activa),'[]'));
  IF privado.es_directiva() THEN j:=j||jsonb_build_object('resumen_anual',privado.competencia_resumen_anual(ciclo,(j->>'anio')::int));END IF;
 END IF;
 RETURN j;
END $$;

CREATE OR REPLACE FUNCTION public.cobros_por_revisar() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva revisa cobros.' USING ERRCODE='42501';END IF;
 RETURN coalesce((SELECT jsonb_agg(jsonb_build_object('id',v.id,'id_usuario',v.id_usuario,'nombre',u.nombres||' '||u.apellido,'importe',v.importe,'motivo',v.motivo,
  'reunion',r.nombre,'fecha',r.fecha,'enviado_en',v.enviado_en,'ya_pagada',coalesce(privado.cuota_pendiente(r.periodo_cuota,v.id_usuario)<=0,false),
  'cobro',coalesce((SELECT m.nombres||' '||m.apellido FROM privado.cuentas_miembros cm JOIN public.usuarios m USING(id_usuario) WHERE cm.auth_id=v.auth_id),'Cuenta anterior')) ORDER BY v.enviado_en,v.id)
  FROM privado.cobros_revision v JOIN privado.reuniones r ON r.id=v.reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN public.usuarios u ON u.id_usuario=v.id_usuario WHERE v.estado='pendiente'),'[]'::jsonb);
END $$;

-- «aplicar» registra el dinero con la fecha de la reunión; lo que no cubra esa cuota queda como saldo a favor.
CREATE OR REPLACE FUNCTION public.cobro_resolver(p_id uuid,p_accion text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v privado.cobros_revision%ROWTYPE; r privado.reuniones%ROWTYPE; falta int; decision text:=CASE p_accion WHEN 'aplicar' THEN 'aplicado' WHEN 'descartar' THEN 'descartado' END; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva revisa cobros.' USING ERRCODE='42501';END IF;
 IF decision IS NULL THEN RAISE EXCEPTION 'Acción no disponible.' USING ERRCODE='22023';END IF;
 SELECT * INTO v FROM privado.cobros_revision WHERE id=p_id FOR UPDATE;
 IF v.id IS NULL THEN RAISE EXCEPTION 'Este cobro ya no está por revisar.' USING ERRCODE='22023';END IF;
 IF v.estado<>'pendiente' THEN
  IF v.estado=decision THEN RETURN;END IF; -- Reintento de la misma decisión.
  RAISE EXCEPTION 'Otra persona ya resolvió este cobro.' USING ERRCODE='40001';
 END IF;
 IF p_accion='aplicar' THEN
  SELECT * INTO r FROM privado.reuniones WHERE id=v.reunion;
  falta:=privado.cuota_pendiente(r.periodo_cuota,v.id_usuario);
  PERFORM public.cuotas_operar(v.id,'pago',jsonb_build_object('id_usuario',v.id_usuario,'importe',v.importe,'version',privado.cuota_version(v.id_usuario,r.id_ciclo),'id_ciclo',r.id_ciclo,
   'epoca',(SELECT token FROM privado.cuota_epoca),'periodos',CASE WHEN falta>0 THEN jsonb_build_array(r.periodo_cuota) ELSE '[]'::jsonb END,'fecha',least(r.fecha,hoy),'nota','Cobro del capitán revisado por Directiva'));
 END IF;
 UPDATE privado.cobros_revision SET estado=decision,resuelto_por=auth.uid(),resuelto_en=now() WHERE id=v.id;
END $$;

REVOKE ALL ON FUNCTION privado.cuota_pendiente(uuid,uuid),privado.cuota_version(uuid,uuid),privado.capitan_cobrar(uuid,jsonb),privado.pagos_vigentes(jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.reunion_integrada_guardar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text),public.cobros_por_revisar(),public.cobro_resolver(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.reunion_integrada_guardar(uuid,text,jsonb),public.competencia_vista(uuid,date,date,text),public.cobros_por_revisar(),public.cobro_resolver(uuid,text) TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('038_cobros_capitan_sin_conexion') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
