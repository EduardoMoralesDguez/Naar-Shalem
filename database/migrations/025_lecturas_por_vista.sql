-- 025: lecturas por vista. No modifica personas, pagos ni capturas.
-- Compatible con clientes anteriores: conserva todas las RPC existentes.
BEGIN;
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.migraciones WHERE version='024_capitanes_fotos') THEN
  RAISE EXCEPTION 'Aplica primero 024_capitanes_fotos y sus predecesoras.';
 END IF;
END $$;


CREATE OR REPLACE FUNCTION privado.competencia_base_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo')
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; es_admin BOOLEAN; hoy DATE:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 desde DATE; hasta DATE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; justificados BOOLEAN; captura JSONB; publicado privado.competencia_cortes%ROWTYPE;
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 es_admin:=privado.es_directiva();
 SELECT id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'No hay ciclo activo.' USING ERRCODE='22023'; END IF;
 desde:=coalesce(p_desde,(SELECT max(c.hasta)+1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),greatest(make_date(anio,1,1),least(date_trunc('month',hoy)::date,make_date(anio,12,1))));
 IF p_desde IS NULL AND desde>make_date(anio,12,31) THEN desde:=make_date(anio,1,1); END IF;
 hasta:=coalesce(p_hasta,greatest(desde,least(hoy,make_date(anio,12,31))));
 IF desde<make_date(anio,1,1) OR hasta>make_date(anio,12,31) OR hasta<desde THEN RAISE EXCEPTION 'Selecciona fechas del ciclo actual.' USING ERRCODE='22023'; END IF;
 IF NOT es_admin THEN
  IF p_reunion IS NOT NULL THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO publicado FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND c.publicado_hasta>now() ORDER BY c.creado_en DESC,c.id LIMIT 1;
  RETURN jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',publicado.desde,'hasta',publicado.hasta,'captura',NULL,
   'reuniones','[]'::jsonb,'unidades','[]'::jsonb,'cortes','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,
   'mi_puntaje',public.competencia_perfil(privado.mi_id()),'publicacion',CASE WHEN publicado.id IS NOT NULL THEN jsonb_build_object('nombre',publicado.nombre,'desde',publicado.desde,'hasta',publicado.hasta,'hasta_publicacion',publicado.publicado_hasta) END,
   'resultados',privado.competencia_ranking(ciclo,publicado.desde,publicado.hasta,false),
   'estadisticas',privado.competencia_estadisticas(ciclo,publicado.desde,publicado.hasta,false));
 END IF;
 IF p_reunion IS NOT NULL THEN
  IF NOT es_admin THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion AND id_ciclo=ciclo AND tipo='regular' AND NOT eliminado AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
  SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
  SELECT coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb),
   coalesce(h.justificados,c.justificados) INTO criterios,justificados FROM privado.competencia_config c;
  captura:=jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'version',coalesce(h.version,0),'version_reunion',r.version,
   'version_config',(SELECT version FROM privado.competencia_config),'criterios',criterios,'justificados',justificados,
   'cerrada',EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND r.fecha BETWEEN c.desde AND c.hasta),
   'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,
    'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),'cumplidos',CASE WHEN m.automaticos_corte IS NOT NULL THEN coalesce(m.cumplidos,'{}'::uuid[]) ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k)) END,'automaticos',coalesce(to_jsonb(m.automaticos_corte),(SELECT jsonb_agg(k->>'id') FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',justificados)),'[]'::jsonb),
    'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos cc JOIN privado.cuota_periodos pp ON pp.id=cc.periodo WHERE cc.periodo=r.periodo_cuota AND cc.id_usuario=u.id_usuario AND NOT pp.cancelado)
   ) ORDER BY c.unidad,u.apellido,u.nombres,u.id_usuario) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario)
   LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario WHERE c.reunion=r.id),'[]'::jsonb),
   'extras',coalesce((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.id) FROM privado.competencia_extras e WHERE e.reunion=r.id),'[]'::jsonb));
 END IF;
 RETURN jsonb_build_object('admin',es_admin,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',desde,'hasta',hasta,'captura',captura,
  'version_config',CASE WHEN es_admin THEN (SELECT version FROM privado.competencia_config) END,
  'justificados',CASE WHEN es_admin THEN (SELECT c.justificados FROM privado.competencia_config c) END,
  'criterios',CASE WHEN es_admin THEN (SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k) ELSE '[]'::jsonb END,
  'reuniones',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',rr.id,'nombre',rr.nombre,'fecha',rr.fecha,'hora',rr.hora,'guardada',hh.reunion IS NOT NULL) ORDER BY rr.fecha DESC,rr.hora,rr.numero)
    FROM privado.reuniones rr LEFT JOIN privado.competencia_hojas hh ON hh.reunion=rr.id WHERE rr.id_ciclo=ciclo AND rr.tipo='regular' AND NOT rr.eliminado AND NOT rr.importada AND rr.estado<>'anulada'),'[]'::jsonb) ELSE '[]'::jsonb END,
  'unidades',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id_unidad,'nombre',nombre) ORDER BY nombre) FROM public.unidades WHERE id_ciclo=ciclo AND es_activa),'[]'::jsonb),
  'cortes',CASE WHEN p_seccion='todo' OR p_seccion IN ('resultados','cortes') THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'desde',c.desde,'hasta',c.hasta,'unidades',privado.competencia_ranking(ciclo,c.desde,c.hasta,false)->'unidades') ORDER BY c.hasta DESC) FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),'[]'::jsonb) ELSE '[]'::jsonb END,
  'periodos',CASE WHEN p_seccion='todo' OR p_seccion='cortes' THEN coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.desde DESC) FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo),'[]'::jsonb) ELSE '[]'::jsonb END,
  'estadisticas',CASE WHEN p_seccion='todo' OR p_seccion='estadisticas' THEN privado.competencia_estadisticas(ciclo,desde,hasta,true) ELSE '[]'::jsonb END,
  'estadisticas_consejeros',CASE WHEN p_seccion='todo' OR p_seccion='estadisticas' THEN privado.competencia_estadisticas(ciclo,desde,hasta,true,true) ELSE '[]'::jsonb END,
  'resultados',CASE WHEN p_seccion='todo' OR p_seccion='resultados' THEN privado.competencia_ranking(ciclo,desde,hasta,es_admin) ELSE '{}'::jsonb END,
  'anual',CASE WHEN p_seccion='todo' OR p_seccion='resultados' THEN CASE WHEN es_admin THEN privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),true) ELSE NULL END ELSE '{}'::jsonb END,
  'bitacora',CASE WHEN p_seccion='todo' OR p_seccion='bitacora' THEN CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',o.id,'fecha',o.fecha,'accion',o.accion,'autor',coalesce(u.nombres||' '||u.apellido,'Directiva')) ORDER BY o.fecha DESC,o.id)
   FROM privado.competencia_operaciones o LEFT JOIN privado.cuentas_miembros cm ON cm.auth_id=o.auth_id LEFT JOIN public.usuarios u USING(id_usuario) WHERE o.datos->>'id_ciclo'=ciclo::text),'[]'::jsonb) ELSE '[]'::jsonb END ELSE '[]'::jsonb END);
END $function$;


REVOKE ALL ON FUNCTION privado.competencia_base_025(uuid,date,date,text) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.competencia_lectura_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo')
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE p JSONB; pub JSONB; resultado JSONB; ciclo UUID; anio INTEGER; actor public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; desde DATE; hasta DATE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF p_seccion IN ('todo','resultados') THEN pub:=public.competencia_publicacion(); END IF;
 IF actor.rol='directiva' THEN
 p:=privado.competencia_base_025(p_reunion,p_desde,p_hasta,p_seccion);
 p:=p||jsonb_build_object('ciclo_finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo));
 IF (p->>'ciclo_finalizado')::boolean AND p->'captura'<>'null'::jsonb THEN p:=jsonb_set(p,'{captura,cerrada}','true'); END IF;
 -- Cada celda es un total por reunión, con la unidad histórica de ese pase.
 IF p_seccion IN ('todo','historial') THEN
 p:=p||jsonb_build_object('historial_puntos',coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY fecha,nombre) FROM (
 SELECT r.id reunion,r.fecha,r.nombre reunion_nombre,m.id_usuario,m.nombre,m.id_unidad,m.unidad,
 coalesce((SELECT sum((k->>'valor')::int) FROM jsonb_array_elements(h.criterios) k WHERE CASE WHEN k->>'fuente'='manual' THEN (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,m.id_usuario,m.rol,k)) ELSE CASE WHEN m.automaticos_corte IS NOT NULL THEN (k->>'id')::uuid=ANY(m.automaticos_corte) ELSE privado.competencia_auto(r.id,m.id_usuario,k->>'fuente',h.justificados) END END),0)
 +coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=m.id_usuario),0) puntos
 FROM privado.competencia_marcas m JOIN privado.competencia_hojas h ON h.reunion=m.reunion JOIN privado.reuniones r ON r.id=m.reunion WHERE h.id_ciclo=ciclo AND NOT r.eliminado AND r.estado<>'anulada') t),'[]'::jsonb));
 END IF;
 ELSE
 p:=jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'desde',make_date(anio,1,1),'hasta',make_date(anio,12,31),'cortes','[]'::jsonb,'periodos','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,'unidades','[]'::jsonb,'captura',NULL,'historial_puntos','[]'::jsonb,
 'reuniones',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'fecha',fecha,'hora',hora,'guardada',EXISTS(SELECT 1 FROM privado.competencia_hojas h WHERE h.reunion=r.id)) ORDER BY fecha DESC,hora DESC,numero DESC) FROM privado.competencia_reuniones_visibles() r),'[]'::jsonb));
 IF p_reunion IS NOT NULL THEN
 SELECT * INTO r FROM privado.competencia_reuniones_visibles() WHERE id=p_reunion;
 IF r.id IS NULL THEN RAISE EXCEPTION 'Solo puedes ver la última reunión calificada de tu unidad y las posteriores.' USING ERRCODE='42501'; END IF;
 SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
 criterios:=coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY fuente,nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb);
 p:=p||jsonb_build_object('captura',jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'cerrada',true,'solo_lectura',true,'criterios',criterios,'extras','[]'::jsonb,
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),
 'cumplidos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k))) END,
 'automaticos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE coalesce(m.automaticos_corte,ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',h.justificados))) END,
 'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos WHERE periodo=r.periodo_cuota AND id_usuario=u.id_usuario),
 'extras_puntos',coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=u.id_usuario),0))) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario) LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario
 WHERE c.reunion=r.id AND (actor.id_unidad IS NOT NULL AND c.id_unidad=actor.id_unidad OR actor.id_unidad IS NULL AND c.id_usuario=actor.id_usuario)),'[]'::jsonb)));
 END IF;
 -- Siempre hay Top 15 en curso, sin puntuación ni posición. No acepta filtros arbitrarios para inferirlos.
 IF p_seccion IN ('todo','resultados') THEN
 resultado:=privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),false);
 p:=p||jsonb_build_object('resultados',resultado||jsonb_build_object('unidades','[]'::jsonb),'estadisticas','[]'::jsonb,'mi_puntaje',public.competencia_perfil(actor.id_usuario));
 END IF;
 END IF;
 IF pub IS NOT NULL THEN
 desde:=(pub->>'desde')::date;hasta:=(pub->>'hasta')::date;
 resultado:=privado.competencia_ranking(ciclo,desde,hasta,true);
 -- Solo durante la publicación se muestran puntuaciones y orden del Top 15 y consejeros.
 p:=p||jsonb_build_object('publicados',resultado-'individual','estadisticas_publicadas',privado.competencia_estadisticas(ciclo,desde,hasta,false));
 END IF;
 RETURN p||jsonb_build_object('publicacion',pub);
END $function$;


REVOKE ALL ON FUNCTION privado.competencia_lectura_025(uuid,date,date,text) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.competencia_cierre_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo')
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p JSONB; h privado.competencia_hojas%ROWTYPE; bloqueado BOOLEAN; BEGIN
 p:=privado.competencia_lectura_025(p_reunion,p_desde,p_hasta,p_seccion);
 p:=p||jsonb_build_object('api_version',21);
 p:=jsonb_set(p,'{reuniones}',coalesce((SELECT jsonb_agg(x||jsonb_build_object('puntaje_cerrado',coalesce(hh.cerrado,false)) ORDER BY n)
 FROM jsonb_array_elements(p->'reuniones') WITH ORDINALITY a(x,n) LEFT JOIN privado.competencia_hojas hh ON hh.reunion=(x->>'id')::uuid),'[]'::jsonb));
 IF p_reunion IS NOT NULL AND p->'captura'<>'null'::jsonb THEN
 SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=p_reunion;
 bloqueado:=coalesce((p->'captura'->>'cerrada')::boolean,false);
 p:=jsonb_set(p,'{captura}',(p->'captura')||jsonb_build_object('puntaje_cerrado',coalesce(h.cerrado,false),'guardada',h.reunion IS NOT NULL,
 'cerrada',bloqueado OR coalesce(h.cerrado,false),
 'puede_reabrir',privado.es_directiva() AND NOT bloqueado AND coalesce(h.cerrado,false)));
 END IF;
 RETURN p;
END $function$;


REVOKE ALL ON FUNCTION privado.competencia_cierre_025(uuid,date,date,text) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION privado.competencia_integrada_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo')
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p JSONB; BEGIN
 p:=privado.competencia_cierre_025(p_reunion,p_desde,p_hasta,p_seccion)||jsonb_build_object('api_version',22);
 IF p_reunion IS NOT NULL THEN p:=jsonb_set(p,'{captura,unidades_guardadas}',to_jsonb(coalesce((SELECT unidades_guardadas FROM privado.competencia_hojas WHERE reunion=p_reunion),'{}'::text[])));END IF;
 IF p_reunion IS NOT NULL AND privado.es_directiva() THEN
 p:=p||jsonb_build_object('periodo_cuota',(SELECT periodo_cuota FROM privado.reuniones WHERE id=p_reunion),'pase',public.reunion_panel(p_reunion),'finanzas',CASE WHEN p_seccion='todo' THEN public.cuotas_panel() ELSE privado.cuotas_reunion_025(p_reunion) END,'epoca',(SELECT token FROM privado.cuota_epoca));
 END IF;
 RETURN p;
END $function$;


REVOKE ALL ON FUNCTION privado.competencia_integrada_025(uuid,date,date,text) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo')
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p jsonb; f jsonb; u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; BEGIN
IF p_seccion IS NULL OR p_seccion NOT IN ('todo','puntaje','historial','resultados','criterios','cortes','estadisticas','bitacora','finanzas','inicio') THEN
 RAISE EXCEPTION 'Vista desconocida.' USING ERRCODE='22023'; END IF;
IF p_seccion NOT IN ('todo','puntaje') THEN p_reunion:=NULL; END IF;
p:=privado.competencia_integrada_025(p_reunion,p_desde,p_hasta,p_seccion);
SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
IF u.rol='capitan' AND u.id_unidad IS NOT NULL AND r.id_ciclo=u.id_ciclo AND NOT r.eliminado AND r.estado<>'anulada' AND EXISTS(SELECT 1 FROM jsonb_array_elements(p->'captura'->'integrantes') x WHERE x->>'id_unidad'=u.id_unidad::text) THEN
p:=jsonb_set(p,'{captura,version_reunion}',to_jsonb(r.version));
f:=public.cuotas_panel();
p:=p||jsonb_build_object('capitan_captura',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date AND NOT coalesce((p->'captura'->>'puntaje_cerrado')::boolean,false),'capitan_justifica',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date,'periodo_cuota',r.periodo_cuota,'epoca',(SELECT token FROM privado.cuota_epoca),'finanzas',jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(x) FROM jsonb_array_elements(f->'periodos') x WHERE x->>'id'=r.periodo_cuota::text),'[]'),'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','periodo',x->'periodo','pagado',x->'pagado')) FROM jsonb_array_elements(f->'cargos') x WHERE x->>'periodo'=r.periodo_cuota::text),'[]'),'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','version',x->'version')) FROM jsonb_array_elements(f->'integrantes') x),'[]')));
END IF;RETURN p||jsonb_build_object('vista_version',25,'seccion',p_seccion);END $function$;


REVOKE ALL ON FUNCTION public.competencia_vista(uuid,date,date,text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION public.competencia_vista(uuid,date,date,text) TO authenticated;

-- Solo directiva: datos financieros mínimos para capturar una reunión.
CREATE OR REPLACE FUNCTION privado.cuotas_reunion_025(p_reunion uuid)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $function$
DECLARE r privado.reuniones%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva.' USING ERRCODE='42501'; END IF;
 SELECT rr.* INTO r FROM privado.reuniones rr JOIN public.ciclos c USING(id_ciclo)
 WHERE rr.id=p_reunion AND c.es_activo AND NOT rr.eliminado AND rr.estado<>'anulada';
 IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
 RETURN jsonb_build_object(
 'periodos',coalesce((SELECT jsonb_agg(to_jsonb(p)) FROM privado.cuota_periodos p WHERE p.id=r.periodo_cuota AND NOT p.cancelado),'[]'::jsonb),
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'version',coalesce(q.version,1)))
 FROM privado.convocados_asistencia u LEFT JOIN privado.cuota_cuentas q ON q.id_usuario=u.id_usuario AND q.id_ciclo=r.id_ciclo WHERE u.reunion=r.id),'[]'::jsonb),
 'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',c.id_usuario,'periodo',c.periodo,'pagado',
 coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)))
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.periodo=r.periodo_cuota AND NOT p.cancelado),'[]'::jsonb));
END $function$;
REVOKE ALL ON FUNCTION privado.cuotas_reunion_025(uuid) FROM PUBLIC,anon,authenticated;

-- Una lectura de directorio; conserva el mismo conjunto de filas y campos autorizados.
CREATE OR REPLACE FUNCTION public.directorio_completo()
RETURNS TABLE(id_usuario uuid,nombres text,apellido text,rol text,unidad text,clase text,
 url_foto text,foto_path text,es_activo boolean,es_directiva boolean,cobra_cuotas boolean,color_clase text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $function$
 SELECT d.*,u.rol='directiva',u.rol IN ('conquistador','capitan','subcapitan'),c.color_distintivo::text
 FROM public.directorio_portal() d JOIN public.usuarios u USING(id_usuario)
 LEFT JOIN public.clases c ON c.id_clase=u.id_clase;
$function$;
REVOKE ALL ON FUNCTION public.directorio_completo() FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.directorio_completo() TO authenticated;
INSERT INTO privado.migraciones(version) VALUES('025_lecturas_por_vista') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
