-- 048: cierre de clase. Quien dirige la clase propone quiénes la terminaron; Directiva confirma o devuelve.
-- Lo confirmado queda en el historial de clases terminadas de cada persona. No da puntos.
BEGIN;

-- Propuesta vigente de cada clase en el ciclo. Sin fila, no hay propuesta.
CREATE TABLE IF NOT EXISTS privado.clase_cierres(id_clase uuid NOT NULL REFERENCES public.clases(id_clase),id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo),
 estado text NOT NULL CHECK(estado IN ('propuesto','devuelto','confirmado')),usuarios uuid[] NOT NULL DEFAULT '{}',nota varchar(300),version bigint NOT NULL DEFAULT 1,
 propuesto_por uuid,propuesto_en timestamptz,resuelto_por uuid,resuelto_en timestamptz,PRIMARY KEY(id_clase,id_ciclo));
-- Una persona termina cada clase una sola vez.
CREATE TABLE IF NOT EXISTS privado.clases_terminadas(id_usuario uuid NOT NULL REFERENCES public.usuarios(id_usuario),id_clase uuid NOT NULL REFERENCES public.clases(id_clase),
 id_ciclo uuid NOT NULL REFERENCES public.ciclos(id_ciclo),fecha date NOT NULL,confirmado_por uuid,confirmado_en timestamptz NOT NULL DEFAULT now(),PRIMARY KEY(id_usuario,id_clase));
CREATE INDEX IF NOT EXISTS clases_terminadas_clase ON privado.clases_terminadas(id_clase);
ALTER TABLE privado.clase_cierres ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.clases_terminadas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE privado.clase_cierres,privado.clases_terminadas FROM PUBLIC,anon,authenticated;

-- Quien dirige ve la propuesta y quiénes de sus alumnos ya terminaron; el alumno, solo si él la terminó.
CREATE OR REPLACE FUNCTION public.clase_cierre(p_clase uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE dirige boolean:=privado.dirige_clase(p_clase); yo uuid:=privado.mi_id(); c privado.clase_cierres%ROWTYPE; BEGIN
 IF NOT dirige AND NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=yo) THEN RAISE EXCEPTION 'No tienes acceso a esta clase.' USING ERRCODE='42501';END IF;
 IF NOT dirige THEN RETURN jsonb_build_object('mia',(SELECT t.fecha FROM privado.clases_terminadas t WHERE t.id_usuario=yo AND t.id_clase=p_clase));END IF;
 SELECT x.* INTO c FROM privado.clase_cierres x JOIN public.ciclos k ON k.id_ciclo=x.id_ciclo AND k.es_activo WHERE x.id_clase=p_clase;
 RETURN jsonb_build_object('estado',c.estado,'version',c.version,'nota',c.nota,'usuarios',to_jsonb(coalesce(c.usuarios,'{}')),'propuesto_por',privado.nombre_de(c.propuesto_por),'propuesto_en',c.propuesto_en,
  'terminados',(SELECT coalesce(jsonb_object_agg(t.id_usuario,t.fecha),'{}'::jsonb) FROM privado.clases_terminadas t JOIN privado.alumnos_clase(p_clase) a ON a.id_usuario=t.id_usuario WHERE t.id_clase=p_clase));
END $$;

CREATE OR REPLACE FUNCTION privado.validar_cierre(p_clase uuid,p_usuarios uuid[]) RETURNS void LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF coalesce(cardinality(p_usuarios),0) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Marca quién terminó la clase.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM unnest(p_usuarios) u WHERE NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=u)) THEN RAISE EXCEPTION 'Uno de los integrantes ya no está en esta clase.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.clases_terminadas t WHERE t.id_clase=p_clase AND t.id_usuario=ANY(p_usuarios)) THEN RAISE EXCEPTION 'Alguien de la lista ya terminó esta clase.' USING ERRCODE='40001';END IF;
END $$;

-- Proponer de nuevo reemplaza la lista. Sin integrantes, retira la propuesta.
CREATE OR REPLACE FUNCTION public.clase_cierre_proponer(p_clase uuid,p_version bigint,p_usuarios uuid[],p_nota text) RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ciclo uuid; c privado.clase_cierres%ROWTYPE; v_nota text:=nullif(btrim(p_nota),''); lista uuid[]:=ARRAY(SELECT DISTINCT x FROM unnest(coalesce(p_usuarios,'{}')) x); BEGIN
 IF NOT privado.dirige_clase(p_clase) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva proponen el cierre.' USING ERRCODE='42501';END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo FOR SHARE;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_clase::text,48));
 SELECT * INTO c FROM privado.clase_cierres WHERE id_clase=p_clase AND id_ciclo=ciclo FOR UPDATE;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió el cierre de esta clase.' USING ERRCODE='40001';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF cardinality(lista)=0 THEN
  IF c.estado IS DISTINCT FROM 'propuesto' THEN RAISE EXCEPTION 'No hay propuesta por retirar.' USING ERRCODE='22023';END IF;
  UPDATE privado.clase_cierres SET estado='devuelto',usuarios='{}',nota=NULL,version=version+1 WHERE id_clase=p_clase AND id_ciclo=ciclo;
  INSERT INTO privado.clases_historial(autor,accion,id_clase) VALUES(privado.mi_id(),'cierre_retirar',p_clase);
  RETURN c.version+1;
 END IF;
 PERFORM privado.validar_cierre(p_clase,lista);
 INSERT INTO privado.clase_cierres AS x(id_clase,id_ciclo,estado,usuarios,nota,propuesto_por,propuesto_en) VALUES(p_clase,ciclo,'propuesto',lista,v_nota,privado.mi_id(),now())
 ON CONFLICT(id_clase,id_ciclo) DO UPDATE SET estado='propuesto',usuarios=lista,nota=v_nota,propuesto_por=privado.mi_id(),propuesto_en=now(),resuelto_por=NULL,resuelto_en=NULL,version=x.version+1;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'cierre_proponer',p_clase,jsonb_build_object('cuantos',cardinality(lista)));
 RETURN coalesce(c.version,0)+1;
END $$;

-- Directiva confirma la lista que elija (puede no haber propuesta) o la devuelve con nota.
CREATE OR REPLACE FUNCTION public.clase_cierre_resolver(p_clase uuid,p_version bigint,p_accion text,p_usuarios uuid[],p_fecha date,p_nota text) RETURNS int LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE k public.ciclos%ROWTYPE; c privado.clase_cierres%ROWTYPE; v_nota text:=nullif(btrim(p_nota),''); lista uuid[]:=ARRAY(SELECT DISTINCT x FROM unnest(coalesce(p_usuarios,'{}')) x); nuevas int;
 hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva confirma el cierre de una clase.' USING ERRCODE='42501';END IF;
 SELECT * INTO k FROM public.ciclos WHERE es_activo FOR SHARE;
 IF k.id_ciclo IS NULL THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_clase::text,48));
 SELECT * INTO c FROM privado.clase_cierres WHERE id_clase=p_clase AND id_ciclo=k.id_ciclo FOR UPDATE;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió el cierre de esta clase.' USING ERRCODE='40001';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF p_accion='devolver' THEN
  IF c.estado IS DISTINCT FROM 'propuesto' THEN RAISE EXCEPTION 'No hay propuesta por devolver.' USING ERRCODE='22023';END IF;
  IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe qué falta.' USING ERRCODE='22023';END IF;
  UPDATE privado.clase_cierres SET estado='devuelto',nota=v_nota,resuelto_por=privado.mi_id(),resuelto_en=now(),version=version+1 WHERE id_clase=p_clase AND id_ciclo=k.id_ciclo;
  INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'cierre_devolver',p_clase,jsonb_build_object('motivo',v_nota));
  RETURN 0;
 ELSIF p_accion IS DISTINCT FROM 'confirmar' THEN RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023';END IF;
 IF p_fecha IS NULL OR p_fecha>hoy OR p_fecha<make_date(k.anio,1,1) THEN RAISE EXCEPTION 'Revisa la fecha: del año del ciclo y no futura.' USING ERRCODE='22023';END IF;
 PERFORM privado.validar_cierre(p_clase,lista);
 INSERT INTO privado.clases_terminadas(id_usuario,id_clase,id_ciclo,fecha,confirmado_por) SELECT u,p_clase,k.id_ciclo,p_fecha,privado.mi_id() FROM unnest(lista) u;
 GET DIAGNOSTICS nuevas=ROW_COUNT;
 INSERT INTO privado.clase_cierres AS x(id_clase,id_ciclo,estado,usuarios,propuesto_por,propuesto_en,resuelto_por,resuelto_en) VALUES(p_clase,k.id_ciclo,'confirmado',lista,privado.mi_id(),now(),privado.mi_id(),now())
 ON CONFLICT(id_clase,id_ciclo) DO UPDATE SET estado='confirmado',usuarios=lista,nota=NULL,resuelto_por=privado.mi_id(),resuelto_en=now(),version=x.version+1;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'cierre_confirmar',p_clase,jsonb_build_object('cuantos',nuevas));
 RETURN nuevas;
END $$;

-- Para corregir un error. Solo Directiva.
CREATE OR REPLACE FUNCTION public.clase_terminada_quitar(p_usuario uuid,p_clase uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva corrige las clases terminadas.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.clases_terminadas WHERE id_usuario=p_usuario AND id_clase=p_clase;
 IF FOUND THEN INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'terminada_quitar',p_clase,jsonb_build_object('integrante',privado.nombre_de(p_usuario)));END IF;
END $$;

-- Aviso de Inicio: a Directiva, lo que espera confirmación; al consejero, su cierre devuelto.
CREATE OR REPLACE FUNCTION public.cierres_pendientes() RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_clase',c.id_clase,'nombre',l.nombre,'estado',c.estado,'nota',c.nota,'cuantos',cardinality(c.usuarios)) ORDER BY l.nombre),'[]'::jsonb)
 FROM privado.clase_cierres c JOIN public.ciclos k ON k.id_ciclo=c.id_ciclo AND k.es_activo JOIN public.clases l ON l.id_clase=c.id_clase
 WHERE (c.estado='propuesto' AND privado.es_directiva()) OR (c.estado='devuelto' AND c.nota IS NOT NULL AND NOT privado.es_directiva() AND c.id_clase IN (SELECT m.id_clase FROM privado.mi_clase() m WHERE m.rol='consejero'));
$$;

-- Historial del perfil, con el mismo alcance que sus insignias.
CREATE OR REPLACE FUNCTION public.clases_terminadas(p_usuario uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_clase',l.id_clase,'nombre',l.nombre,'color',l.color_distintivo,'anio',k.anio,'fecha',t.fecha) ORDER BY t.fecha,l.nombre),'[]'::jsonb)
 FROM privado.clases_terminadas t JOIN public.clases l ON l.id_clase=t.id_clase JOIN public.ciclos k ON k.id_ciclo=t.id_ciclo
 WHERE t.id_usuario=p_usuario AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_usuario);
$$;

REVOKE ALL ON FUNCTION privado.validar_cierre(uuid,uuid[]) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.clase_cierre(uuid),public.clase_cierre_proponer(uuid,bigint,uuid[],text),public.clase_cierre_resolver(uuid,bigint,text,uuid[],date,text),public.clase_terminada_quitar(uuid,uuid),public.cierres_pendientes(),public.clases_terminadas(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.clase_cierre(uuid),public.clase_cierre_proponer(uuid,bigint,uuid[],text),public.clase_cierre_resolver(uuid,bigint,text,uuid[],date,text),public.clase_terminada_quitar(uuid,uuid),public.cierres_pendientes(),public.clases_terminadas(uuid) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('048_cierre_clase') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
