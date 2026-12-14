-- 046: cuadernillo de cada clase y avance por ciclo.
-- El consejero de la clase captura los requisitos y marca el avance; Directiva puede hacerlo en todas.
-- El alumno solo consulta lo suyo. El avance no da puntos de competencia.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.clase_requisitos(id uuid PRIMARY KEY,id_clase uuid NOT NULL REFERENCES public.clases(id_clase),
 seccion varchar(80) NOT NULL,texto varchar(500) NOT NULL,orden int NOT NULL,es_activo boolean NOT NULL DEFAULT true,version bigint NOT NULL DEFAULT 1,
 creado_en timestamptz NOT NULL DEFAULT now(),creado_por uuid);
CREATE INDEX IF NOT EXISTS clase_requisitos_clase ON privado.clase_requisitos(id_clase,orden);
CREATE TABLE IF NOT EXISTS privado.clase_avances(id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo),id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario),
 id_requisito uuid NOT NULL REFERENCES privado.clase_requisitos(id),fecha date NOT NULL,marcado_por uuid,marcado_en timestamptz NOT NULL DEFAULT now(),PRIMARY KEY(id_ciclo,id_usuario,id_requisito));
CREATE INDEX IF NOT EXISTS clase_avances_requisito ON privado.clase_avances(id_requisito);
CREATE TABLE IF NOT EXISTS privado.clases_historial(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),fecha timestamptz NOT NULL DEFAULT now(),autor uuid,accion text NOT NULL,
 id_clase uuid NOT NULL REFERENCES public.clases(id_clase),datos jsonb NOT NULL DEFAULT '{}'::jsonb);
CREATE INDEX IF NOT EXISTS clases_historial_clase ON privado.clases_historial(id_clase,fecha DESC);
ALTER TABLE privado.clase_requisitos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.clase_avances ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.clases_historial ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.clase_requisitos,privado.clase_avances,privado.clases_historial FROM PUBLIC,anon,authenticated;

-- Clase de la cuenta actual en el ciclo abierto, con su cargo.
CREATE OR REPLACE FUNCTION privado.mi_clase() RETURNS TABLE(id_clase uuid,rol text) LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT i.id_clase,u.rol::text FROM public.usuarios u JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo
 WHERE u.id_usuario=privado.mi_id() AND u.es_activo AND i.activo AND i.rol=u.rol AND i.id_clase IS NOT NULL AND i.fecha_incorporacion<=CURRENT_DATE;
$$;
CREATE OR REPLACE FUNCTION privado.dirige_clase(p_clase uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(privado.es_directiva(),false) OR EXISTS(SELECT 1 FROM privado.mi_clase() m WHERE m.id_clase=p_clase AND m.rol='consejero');
$$;
CREATE OR REPLACE FUNCTION privado.alumnos_clase(p_clase uuid) RETURNS TABLE(id_usuario uuid,id_unidad uuid,id_ciclo uuid) LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT i.id_usuario,i.id_unidad,i.id_ciclo FROM privado.inscripciones i JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo JOIN public.usuarios u ON u.id_usuario=i.id_usuario
 WHERE i.id_clase=p_clase AND i.activo AND u.es_activo AND i.rol IN ('conquistador','capitan','subcapitan');
$$;

CREATE OR REPLACE FUNCTION public.clases_cuadernillo() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',c.id_clase,'nombre',c.nombre,'color',c.color_distintivo,
  'requisitos',(SELECT count(*) FROM privado.clase_requisitos r WHERE r.id_clase=c.id_clase AND r.es_activo),
  'alumnos',CASE WHEN privado.dirige_clase(c.id_clase) THEN (SELECT count(*) FROM privado.alumnos_clase(c.id_clase)) END) ORDER BY c.nombre),'[]'::jsonb)
  FROM public.clases c WHERE (c.es_activa AND privado.es_directiva()) OR c.id_clase IN (SELECT m.id_clase FROM privado.mi_clase() m));
END $$;

-- La lista de alumnos, sus avances y el historial solo llegan a quien dirige la clase.
CREATE OR REPLACE FUNCTION public.cuadernillo_clase(p_clase uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE dirige boolean:=privado.dirige_clase(p_clase); yo uuid:=privado.mi_id(); ciclo public.ciclos%ROWTYPE; alumno boolean; BEGIN
 alumno:=EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=yo);
 IF NOT dirige AND NOT alumno THEN RAISE EXCEPTION 'No tienes acceso a este cuadernillo.' USING ERRCODE='42501';END IF;
 SELECT * INTO ciclo FROM public.ciclos WHERE es_activo;
 RETURN (SELECT jsonb_build_object('id',c.id_clase,'nombre',c.nombre,'color',c.color_distintivo,'anio',ciclo.anio,'dirijo',dirige,'soy_alumno',alumno,
  'requisitos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'seccion',r.seccion,'texto',r.texto,'version',r.version,
    'mio',CASE WHEN alumno THEN (SELECT a.fecha FROM privado.clase_avances a WHERE a.id_requisito=r.id AND a.id_usuario=yo AND a.id_ciclo=ciclo.id_ciclo) END) ORDER BY r.orden,r.creado_en,r.id),'[]'::jsonb)
   FROM privado.clase_requisitos r WHERE r.id_clase=p_clase AND r.es_activo),
  'alumnos',CASE WHEN dirige THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',l.id_usuario,'nombre',privado.nombre_de(l.id_usuario),'unidad',un.nombre,
    'avances',(SELECT coalesce(jsonb_object_agg(a.id_requisito,a.fecha),'{}'::jsonb) FROM privado.clase_avances a JOIN privado.clase_requisitos r ON r.id=a.id_requisito AND r.id_clase=p_clase AND r.es_activo WHERE a.id_usuario=l.id_usuario AND a.id_ciclo=l.id_ciclo))
    ORDER BY privado.nombre_de(l.id_usuario)),'[]'::jsonb) FROM privado.alumnos_clase(p_clase) l LEFT JOIN public.unidades un ON un.id_unidad=l.id_unidad) END,
  'historial',CASE WHEN dirige THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('fecha',h.fecha,'accion',h.accion,'autor',privado.nombre_de(h.autor),'datos',h.datos) ORDER BY h.fecha DESC),'[]'::jsonb)
   FROM (SELECT * FROM privado.clases_historial x WHERE x.id_clase=p_clase ORDER BY x.fecha DESC LIMIT 50) h) END)
  FROM public.clases c WHERE c.id_clase=p_clase);
END $$;

-- Los identificadores los pone la página: un reintento no duplica.
CREATE OR REPLACE FUNCTION public.cuadernillo_agregar(p_clase uuid,p_seccion text,p_requisitos jsonb) RETURNS int LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_seccion text:=btrim(coalesce(p_seccion,'')); base int; nuevos int; BEGIN
 IF NOT privado.dirige_clase(p_clase) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=p_clase AND es_activa) THEN RAISE EXCEPTION 'Elige una clase activa.' USING ERRCODE='22023';END IF;
 IF length(v_seccion) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Escribe la sección.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_requisitos) IS DISTINCT FROM 'array' OR jsonb_array_length(p_requisitos) NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'Agrega entre 1 y 100 requisitos a la vez.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_requisitos) x WHERE length(btrim(coalesce(x->>'texto',''))) NOT BETWEEN 2 AND 500 OR x->>'id' IS NULL) THEN RAISE EXCEPTION 'Cada requisito lleva de 2 a 500 caracteres.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_clase::text,46));
 -- «historia» y «Historia» son la misma sección.
 SELECT r.seccion INTO v_seccion FROM privado.clase_requisitos r WHERE r.id_clase=p_clase AND r.es_activo AND lower(r.seccion)=lower(v_seccion) LIMIT 1;
 v_seccion:=coalesce(v_seccion,btrim(p_seccion));
 SELECT coalesce(max(orden),0) INTO base FROM privado.clase_requisitos WHERE id_clase=p_clase;
 INSERT INTO privado.clase_requisitos(id,id_clase,seccion,texto,orden,creado_por)
 SELECT (x->>'id')::uuid,p_clase,v_seccion,btrim(x->>'texto'),base+n::int,privado.mi_id() FROM jsonb_array_elements(p_requisitos) WITH ORDINALITY t(x,n) ON CONFLICT(id) DO NOTHING;
 GET DIAGNOSTICS nuevos=ROW_COUNT;
 IF nuevos>0 THEN INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'agregar',p_clase,jsonb_build_object('seccion',v_seccion,'cuantos',nuevos));END IF;
 RETURN nuevos;
END $$;

CREATE OR REPLACE FUNCTION public.cuadernillo_editar(p_id uuid,p_version bigint,p_seccion text,p_texto text) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE r privado.clase_requisitos%ROWTYPE; v_seccion text:=btrim(coalesce(p_seccion,'')); v_texto text:=btrim(coalesce(p_texto,'')); BEGIN
 SELECT * INTO r FROM privado.clase_requisitos WHERE id=p_id FOR UPDATE;
 IF NOT coalesce(privado.dirige_clase(r.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 IF NOT r.es_activo OR r.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este requisito.' USING ERRCODE='40001';END IF;
 IF length(v_seccion) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Escribe la sección.' USING ERRCODE='22023';END IF;
 IF length(v_texto) NOT BETWEEN 2 AND 500 THEN RAISE EXCEPTION 'El requisito lleva de 2 a 500 caracteres.' USING ERRCODE='22023';END IF;
 v_seccion:=coalesce((SELECT x.seccion FROM privado.clase_requisitos x WHERE x.id_clase=r.id_clase AND x.es_activo AND x.id<>p_id AND lower(x.seccion)=lower(v_seccion) LIMIT 1),v_seccion);
 UPDATE privado.clase_requisitos SET seccion=v_seccion,texto=v_texto,version=version+1 WHERE id=p_id;
 IF v_texto<>r.texto THEN INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'editar',r.id_clase,jsonb_build_object('requisito',v_texto,'antes',r.texto));END IF;
 RETURN r.version+1;
END $$;

-- Con avances registrados se retira sin borrar: el trabajo de otros años se conserva.
CREATE OR REPLACE FUNCTION public.cuadernillo_quitar(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE r privado.clase_requisitos%ROWTYPE; BEGIN
 SELECT * INTO r FROM privado.clase_requisitos WHERE id=p_id FOR UPDATE;
 IF r.id IS NULL AND privado.mi_id() IS NOT NULL THEN RETURN;END IF;
 IF NOT coalesce(privado.dirige_clase(r.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 IF NOT r.es_activo THEN RETURN;END IF;
 IF EXISTS(SELECT 1 FROM privado.clase_avances WHERE id_requisito=p_id) THEN UPDATE privado.clase_requisitos SET es_activo=false,version=version+1 WHERE id=p_id;
 ELSE DELETE FROM privado.clase_requisitos WHERE id=p_id;END IF;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'quitar',r.id_clase,jsonb_build_object('requisito',r.texto));
END $$;

CREATE OR REPLACE FUNCTION public.cuadernillo_ordenar(p_clase uuid,p_ids uuid[]) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.dirige_clase(p_clase) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_clase::text,46));
 IF (SELECT array_agg(id ORDER BY id) FROM privado.clase_requisitos WHERE id_clase=p_clase AND es_activo) IS DISTINCT FROM (SELECT array_agg(x ORDER BY x) FROM unnest(p_ids) x) THEN
  RAISE EXCEPTION 'Otra persona cambió el cuadernillo.' USING ERRCODE='40001';END IF;
 UPDATE privado.clase_requisitos r SET orden=t.n FROM unnest(p_ids) WITH ORDINALITY t(id,n) WHERE r.id=t.id AND r.id_clase=p_clase;
END $$;

-- p_marcar y p_quitar son listas de {requisito,usuario}. Solo se envía lo que cambió: dos personas pueden capturar a la vez
-- y repetir el envío da lo mismo. Un avance ya marcado conserva su primera fecha.
CREATE OR REPLACE FUNCTION public.cuadernillo_avance(p_clase uuid,p_fecha date,p_marcar jsonb,p_quitar jsonb) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo public.ciclos%ROWTYPE; marcados int; quitados int; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF NOT privado.dirige_clase(p_clase) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva marcan el avance.' USING ERRCODE='42501';END IF;
 SELECT * INTO ciclo FROM public.ciclos WHERE es_activo FOR SHARE;
 IF ciclo.id_ciclo IS NULL THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
 p_marcar:=coalesce(p_marcar,'[]'::jsonb);p_quitar:=coalesce(p_quitar,'[]'::jsonb);
 IF jsonb_typeof(p_marcar)<>'array' OR jsonb_typeof(p_quitar)<>'array' OR jsonb_array_length(p_marcar)+jsonb_array_length(p_quitar) NOT BETWEEN 1 AND 2000 THEN RAISE EXCEPTION 'No hay cambios por guardar.' USING ERRCODE='22023';END IF;
 IF jsonb_array_length(p_marcar)>0 AND (p_fecha IS NULL OR p_fecha>hoy OR p_fecha<make_date(ciclo.anio-1,1,1)) THEN RAISE EXCEPTION 'Revisa la fecha: no puede ser futura.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_marcar||p_quitar) x WHERE NOT EXISTS(SELECT 1 FROM privado.clase_requisitos r WHERE r.id=(x->>'requisito')::uuid AND r.id_clase=p_clase AND r.es_activo)) THEN
  RAISE EXCEPTION 'Uno de los requisitos ya no está en el cuadernillo.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_marcar||p_quitar) x WHERE NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=(x->>'usuario')::uuid)) THEN
  RAISE EXCEPTION 'Uno de los integrantes ya no está en esta clase.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.clase_avances(id_ciclo,id_usuario,id_requisito,fecha,marcado_por)
 SELECT DISTINCT ciclo.id_ciclo,(x->>'usuario')::uuid,(x->>'requisito')::uuid,p_fecha,privado.mi_id() FROM jsonb_array_elements(p_marcar) x ON CONFLICT DO NOTHING;
 GET DIAGNOSTICS marcados=ROW_COUNT;
 WITH fuera AS (DELETE FROM privado.clase_avances a USING jsonb_array_elements(p_quitar) x WHERE a.id_ciclo=ciclo.id_ciclo AND a.id_usuario=(x->>'usuario')::uuid AND a.id_requisito=(x->>'requisito')::uuid RETURNING a.id_usuario,a.id_requisito)
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) SELECT privado.mi_id(),'desmarcar',p_clase,jsonb_build_object('integrante',privado.nombre_de(f.id_usuario),'requisito',r.texto) FROM fuera f JOIN privado.clase_requisitos r ON r.id=f.id_requisito;
 GET DIAGNOSTICS quitados=ROW_COUNT;
 RETURN jsonb_build_object('marcados',marcados,'quitados',quitados);
END $$;

-- Resumen para el perfil: lo ven la propia persona, quien dirige su clase y Directiva. A los demás les llega NULL.
CREATE OR REPLACE FUNCTION public.cuadernillo_perfil(p_usuario uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT jsonb_build_object('id_clase',c.id_clase,'nombre',c.nombre,'color',c.color_distintivo,
  'total',(SELECT count(*) FROM privado.clase_requisitos r WHERE r.id_clase=c.id_clase AND r.es_activo),
  'cumplidos',(SELECT count(*) FROM privado.clase_avances a JOIN privado.clase_requisitos r ON r.id=a.id_requisito WHERE a.id_usuario=p_usuario AND a.id_ciclo=k.id_ciclo AND r.id_clase=c.id_clase AND r.es_activo))
 FROM privado.inscripciones i JOIN public.ciclos k ON k.id_ciclo=i.id_ciclo AND k.es_activo JOIN public.clases c ON c.id_clase=i.id_clase JOIN public.usuarios yo ON yo.id_usuario=privado.mi_id() AND yo.es_activo
 WHERE i.id_usuario=p_usuario AND i.activo AND i.rol IN ('conquistador','capitan','subcapitan') AND (yo.id_usuario=p_usuario OR privado.dirige_clase(c.id_clase));
$$;

REVOKE ALL ON FUNCTION privado.mi_clase(),privado.dirige_clase(uuid),privado.alumnos_clase(uuid) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.clases_cuadernillo(),public.cuadernillo_clase(uuid),public.cuadernillo_agregar(uuid,text,jsonb),public.cuadernillo_editar(uuid,bigint,text,text),public.cuadernillo_quitar(uuid),public.cuadernillo_ordenar(uuid,uuid[]),public.cuadernillo_avance(uuid,date,jsonb,jsonb),public.cuadernillo_perfil(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.clases_cuadernillo(),public.cuadernillo_clase(uuid),public.cuadernillo_agregar(uuid,text,jsonb),public.cuadernillo_editar(uuid,bigint,text,text),public.cuadernillo_quitar(uuid),public.cuadernillo_ordenar(uuid,uuid[]),public.cuadernillo_avance(uuid,date,jsonb,jsonb),public.cuadernillo_perfil(uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('046_cuadernillos') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
