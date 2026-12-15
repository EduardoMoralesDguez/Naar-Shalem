-- 055: Tesorería. Cobros con fecha límite, pagos en abonos, becas, encargos de parches y gastos.
-- Solo registra lo que ya se recibió o se gastó; no mueve dinero. Todo es exclusivo de Directiva.
-- Los importes van en centavos. Los $10 por reunión siguen en cuota_ingresos y aquí solo se suman.
BEGIN;
CREATE TABLE IF NOT EXISTS privado.tesoreria_cobros(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 nombre text NOT NULL CHECK(length(btrim(nombre)) BETWEEN 1 AND 80),
 importe integer NOT NULL CHECK(importe BETWEEN 1 AND 10000000),
 limite date NOT NULL,
 version bigint NOT NULL DEFAULT 1,
 eliminado boolean NOT NULL DEFAULT false,
 creado_por uuid,creado_en timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS tesoreria_cobros_nombre ON privado.tesoreria_cobros(id_ciclo,lower(btrim(nombre))) WHERE NOT eliminado;
-- Con motivo es una beca: conserva su importe aunque cambie el del cobro.
CREATE TABLE IF NOT EXISTS privado.tesoreria_cargos(
 cobro uuid NOT NULL REFERENCES privado.tesoreria_cobros,
 id_usuario uuid NOT NULL REFERENCES public.usuarios,
 importe integer NOT NULL CHECK(importe BETWEEN 0 AND 10000000),
 motivo text CHECK(length(btrim(motivo)) BETWEEN 1 AND 200),
 PRIMARY KEY(cobro,id_usuario)
);
CREATE TABLE IF NOT EXISTS privado.tesoreria_parches(
 id uuid PRIMARY KEY,
 nombre text NOT NULL CHECK(length(btrim(nombre)) BETWEEN 1 AND 60),
 precio integer NOT NULL CHECK(precio BETWEEN 1 AND 1000000),
 activo boolean NOT NULL DEFAULT true
);
CREATE UNIQUE INDEX IF NOT EXISTS tesoreria_parches_nombre ON privado.tesoreria_parches(lower(btrim(nombre))) WHERE activo;
CREATE TABLE IF NOT EXISTS privado.tesoreria_compras(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 fecha date NOT NULL,
 importe integer NOT NULL CHECK(importe BETWEEN 1 AND 10000000),
 anotado_por uuid,anotado_en timestamptz NOT NULL DEFAULT now(),
 deshecho_por uuid,deshecho_en timestamptz
);
CREATE TABLE IF NOT EXISTS privado.tesoreria_encargos(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 id_usuario uuid NOT NULL REFERENCES public.usuarios,
 estado text NOT NULL DEFAULT 'encargado' CHECK(estado IN ('encargado','comprado','entregado')),
 compra uuid REFERENCES privado.tesoreria_compras,
 version bigint NOT NULL DEFAULT 1,
 eliminado boolean NOT NULL DEFAULT false,
 creado_por uuid,creado_en timestamptz NOT NULL DEFAULT now(),
 CHECK((estado='encargado')=(compra IS NULL))
);
-- El precio queda fijo al encargar: cambiarlo después no altera lo que ya debe nadie.
CREATE TABLE IF NOT EXISTS privado.tesoreria_piezas(
 encargo uuid NOT NULL REFERENCES privado.tesoreria_encargos,
 parche uuid NOT NULL REFERENCES privado.tesoreria_parches,
 cantidad integer NOT NULL CHECK(cantidad BETWEEN 1 AND 100),
 precio integer NOT NULL CHECK(precio BETWEEN 1 AND 1000000),
 PRIMARY KEY(encargo,parche)
);
-- Un pago no se edita: se anula y, si hacía falta corregirlo, otro lo reemplaza.
CREATE TABLE IF NOT EXISTS privado.tesoreria_pagos(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 id_usuario uuid NOT NULL REFERENCES public.usuarios,
 fecha date NOT NULL,
 forma text NOT NULL CHECK(forma IN ('transferencia','efectivo')),
 referencia text CHECK(length(referencia) BETWEEN 1 AND 40),
 corrige uuid REFERENCES privado.tesoreria_pagos,
 anotado_por uuid,anotado_en timestamptz NOT NULL DEFAULT now(),
 anulado_por uuid,anulado_en timestamptz
);
CREATE INDEX IF NOT EXISTS tesoreria_pagos_ciclo ON privado.tesoreria_pagos(id_ciclo,id_usuario);
CREATE TABLE IF NOT EXISTS privado.tesoreria_aplicaciones(
 pago uuid NOT NULL REFERENCES privado.tesoreria_pagos,
 cobro uuid REFERENCES privado.tesoreria_cobros,
 encargo uuid REFERENCES privado.tesoreria_encargos,
 importe integer NOT NULL CHECK(importe>0),
 CHECK((cobro IS NULL)<>(encargo IS NULL)),
 UNIQUE(pago,cobro),UNIQUE(pago,encargo)
);
CREATE INDEX IF NOT EXISTS tesoreria_aplicaciones_cobro ON privado.tesoreria_aplicaciones(cobro);
CREATE INDEX IF NOT EXISTS tesoreria_aplicaciones_encargo ON privado.tesoreria_aplicaciones(encargo);
CREATE TABLE IF NOT EXISTS privado.tesoreria_gastos(
 id uuid PRIMARY KEY,
 id_ciclo uuid NOT NULL REFERENCES public.ciclos,
 concepto text NOT NULL CHECK(length(btrim(concepto)) BETWEEN 1 AND 100),
 importe integer NOT NULL CHECK(importe BETWEEN 1 AND 10000000),
 fecha date NOT NULL,
 cobro uuid REFERENCES privado.tesoreria_cobros,
 area text CHECK(area IN ('reuniones','general')),
 version bigint NOT NULL DEFAULT 1,
 eliminado boolean NOT NULL DEFAULT false,
 anotado_por uuid,anotado_en timestamptz NOT NULL DEFAULT now(),
 CHECK((cobro IS NULL)<>(area IS NULL))
);
-- Quién hizo cada cambio y con qué datos.
CREATE TABLE IF NOT EXISTS privado.tesoreria_bitacora(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 autor uuid,accion text NOT NULL,datos jsonb NOT NULL,creado_en timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE privado.tesoreria_cobros ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_cargos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_parches ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_compras ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_encargos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_piezas ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_pagos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_aplicaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_gastos ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.tesoreria_bitacora ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.tesoreria_cobros,privado.tesoreria_cargos,privado.tesoreria_parches,privado.tesoreria_compras,privado.tesoreria_encargos,privado.tesoreria_piezas,privado.tesoreria_pagos,privado.tesoreria_aplicaciones,privado.tesoreria_gastos,privado.tesoreria_bitacora FROM PUBLIC,anon,authenticated;

-- Toda escritura empieza aquí: permiso, una a la vez, ciclo abierto y bitácora.
CREATE OR REPLACE FUNCTION privado.tesoreria_escribir(p_accion text,p_datos jsonb) RETURNS public.ciclos LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva administra la tesorería.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728455);
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 IF c.id_ciclo IS NULL THEN RAISE EXCEPTION 'Abre primero un ciclo.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.tesoreria_bitacora(autor,accion,datos) VALUES(privado.mi_id(),p_accion,p_datos);
 RETURN c;
END $$;
CREATE OR REPLACE FUNCTION privado.tesoreria_fecha_valida(p_fecha date,p_anio integer) RETURNS void LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF p_fecha IS NULL OR p_fecha>(now() AT TIME ZONE 'America/Mexico_City')::date OR p_fecha<make_date(p_anio-1,1,1) THEN RAISE EXCEPTION 'Revisa la fecha: no puede ser futura ni tan antigua.' USING ERRCODE='22023';END IF;
END $$;
CREATE OR REPLACE FUNCTION privado.tesoreria_pagado_cobro(p_cobro uuid,p_usuario uuid) RETURNS bigint LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.cobro=p_cobro AND p.id_usuario=p_usuario;
$$;
CREATE OR REPLACE FUNCTION privado.tesoreria_pagado_encargo(p_encargo uuid) RETURNS bigint LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.encargo=p_encargo;
$$;
CREATE OR REPLACE FUNCTION privado.tesoreria_total_encargo(p_encargo uuid) RETURNS bigint LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(sum(z.cantidad*z.precio),0) FROM privado.tesoreria_piezas z WHERE z.encargo=p_encargo;
$$;
CREATE OR REPLACE FUNCTION privado.tesoreria_inscrito(p_usuario uuid,p_ciclo uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM privado.inscripciones i JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo WHERE i.id_usuario=p_usuario AND i.id_ciclo=p_ciclo AND i.activo AND i.rol<>'directiva');
$$;

CREATE OR REPLACE FUNCTION public.tesoreria_panel() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva consulta la tesorería.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 RETURN jsonb_build_object('hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'anio',c.anio,
 'integrantes',(SELECT coalesce(jsonb_agg(to_jsonb(x) ORDER BY x.nombres,x.apellido,x.id_usuario),'[]'::jsonb) FROM (
  SELECT u.id_usuario,u.nombres,u.apellido,un.nombre unidad,cl.nombre clase,i.rol,privado.tesoreria_inscrito(u.id_usuario,c.id_ciclo) inscrito,k.nombre_tutor tutor,k.celular_tutor telefono
  FROM public.usuarios u LEFT JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.id_ciclo=c.id_ciclo
  LEFT JOIN public.unidades un ON un.id_unidad=i.id_unidad LEFT JOIN public.clases cl ON cl.id_clase=i.id_clase LEFT JOIN privado.usuarios_contacto k ON k.id_usuario=u.id_usuario
  WHERE privado.tesoreria_inscrito(u.id_usuario,c.id_ciclo)
  OR EXISTS(SELECT 1 FROM privado.tesoreria_cargos g JOIN privado.tesoreria_cobros b ON b.id=g.cobro AND b.id_ciclo=c.id_ciclo AND NOT b.eliminado WHERE g.id_usuario=u.id_usuario)
  OR EXISTS(SELECT 1 FROM privado.tesoreria_encargos e WHERE e.id_usuario=u.id_usuario AND e.id_ciclo=c.id_ciclo AND NOT e.eliminado)
  OR EXISTS(SELECT 1 FROM privado.tesoreria_pagos p WHERE p.id_usuario=u.id_usuario AND p.id_ciclo=c.id_ciclo)) x),
 'cobros',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',b.id,'version',b.version,'nombre',b.nombre,'importe',b.importe,'limite',b.limite,
  'cargos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',g.id_usuario,'importe',g.importe,'motivo',g.motivo,'pagado',privado.tesoreria_pagado_cobro(b.id,g.id_usuario))),'[]'::jsonb) FROM privado.tesoreria_cargos g WHERE g.cobro=b.id)
  ) ORDER BY b.limite,b.nombre),'[]'::jsonb) FROM privado.tesoreria_cobros b WHERE b.id_ciclo=c.id_ciclo AND NOT b.eliminado),
 'parches',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'precio',p.precio) ORDER BY p.nombre),'[]'::jsonb) FROM privado.tesoreria_parches p WHERE p.activo),
 'encargos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',e.id,'version',e.version,'id_usuario',e.id_usuario,'estado',e.estado,'fecha',(e.creado_en AT TIME ZONE 'America/Mexico_City')::date,'importe',privado.tesoreria_total_encargo(e.id),'pagado',privado.tesoreria_pagado_encargo(e.id),
  'piezas',(SELECT jsonb_agg(jsonb_build_object('parche',z.parche,'nombre',p.nombre,'cantidad',z.cantidad,'precio',z.precio) ORDER BY p.nombre) FROM privado.tesoreria_piezas z JOIN privado.tesoreria_parches p ON p.id=z.parche WHERE z.encargo=e.id)
  ) ORDER BY e.creado_en,e.id),'[]'::jsonb) FROM privado.tesoreria_encargos e WHERE e.id_ciclo=c.id_ciclo AND NOT e.eliminado),
 'compras',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',k.id,'fecha',k.fecha,'importe',k.importe,'autor',privado.nombre_de(k.anotado_por),'entregados',(SELECT count(*) FROM privado.tesoreria_encargos e WHERE e.compra=k.id AND e.estado='entregado')) ORDER BY k.fecha DESC,k.anotado_en DESC),'[]'::jsonb) FROM privado.tesoreria_compras k WHERE k.id_ciclo=c.id_ciclo AND k.deshecho_en IS NULL),
 'pagos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',p.id,'id_usuario',p.id_usuario,'fecha',p.fecha,'forma',p.forma,'referencia',p.referencia,'autor',privado.nombre_de(p.anotado_por),'anulado',p.anulado_en IS NOT NULL,'anulo',privado.nombre_de(p.anulado_por),
  'aplica',(SELECT coalesce(jsonb_agg(jsonb_build_object('cobro',a.cobro,'encargo',a.encargo,'importe',a.importe)),'[]'::jsonb) FROM privado.tesoreria_aplicaciones a WHERE a.pago=p.id)
  ) ORDER BY p.fecha DESC,p.anotado_en DESC),'[]'::jsonb) FROM privado.tesoreria_pagos p WHERE p.id_ciclo=c.id_ciclo),
 'gastos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',g.id,'version',g.version,'concepto',g.concepto,'importe',g.importe,'fecha',g.fecha,'cobro',g.cobro,'area',g.area,'autor',privado.nombre_de(g.anotado_por)) ORDER BY g.fecha DESC,g.anotado_en DESC),'[]'::jsonb) FROM privado.tesoreria_gastos g WHERE g.id_ciclo=c.id_ciclo AND NOT g.eliminado),
 'cuotas',(SELECT coalesce(jsonb_agg(to_jsonb(x) ORDER BY x.mes),'[]'::jsonb) FROM (SELECT to_char(i.fecha,'YYYY-MM') mes,sum(i.importe) importe FROM privado.cuota_ingresos i WHERE i.id_ciclo=c.id_ciclo AND NOT i.anulado GROUP BY 1) x));
END $$;

-- p_datos.integrantes es la lista completa. Quien ya pagó algo no se puede quitar.
CREATE OR REPLACE FUNCTION public.tesoreria_cobro_guardar(p_id uuid,p_version bigint,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; b privado.tesoreria_cobros%ROWTYPE; n text:=btrim(p_datos->>'nombre'); monto int:=(p_datos->>'importe')::int; dia date:=(p_datos->>'limite')::date; ids uuid[]; BEGIN
 c:=privado.tesoreria_escribir('cobro',p_datos||jsonb_build_object('id',p_id));
 IF coalesce(length(n),0) NOT BETWEEN 1 AND 80 THEN RAISE EXCEPTION 'Escribe el nombre del cobro.' USING ERRCODE='22023';END IF;
 IF coalesce(monto,0) NOT BETWEEN 1 AND 10000000 THEN RAISE EXCEPTION 'Revisa cuánto paga cada quien.' USING ERRCODE='22023';END IF;
 IF dia IS NULL OR extract(year FROM dia) NOT BETWEEN c.anio-1 AND c.anio+1 THEN RAISE EXCEPTION 'Revisa la fecha límite.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_datos->'integrantes') IS DISTINCT FROM 'array' OR p_datos->'integrantes'='[]'::jsonb THEN RAISE EXCEPTION 'Elige al menos a un integrante.' USING ERRCODE='22023';END IF;
 SELECT array_agg(DISTINCT x::uuid) INTO ids FROM jsonb_array_elements_text(p_datos->'integrantes') x;
 SELECT * INTO b FROM privado.tesoreria_cobros WHERE id=p_id;
 -- Repetir el mismo envío no crea otro.
 IF b.id IS NOT NULL AND p_version IS NULL AND b.creado_por=privado.mi_id() AND b.version=1 AND NOT b.eliminado THEN RETURN;END IF;
 IF b.id IS NULL AND p_version IS NOT NULL OR b.id IS NOT NULL AND (b.eliminado OR b.id_ciclo<>c.id_ciclo OR b.version IS DISTINCT FROM p_version) THEN RAISE EXCEPTION 'El cobro cambió.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.tesoreria_cobros x WHERE x.id_ciclo=c.id_ciclo AND x.id<>p_id AND NOT x.eliminado AND lower(btrim(x.nombre))=lower(n)) THEN RAISE EXCEPTION 'Ya hay un cobro con ese nombre este año.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM unnest(ids) x WHERE NOT privado.tesoreria_inscrito(x,c.id_ciclo) AND NOT EXISTS(SELECT 1 FROM privado.tesoreria_cargos g WHERE g.cobro=p_id AND g.id_usuario=x)) THEN RAISE EXCEPTION 'Alguien de la lista ya no está inscrito este año.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.tesoreria_cargos g WHERE g.cobro=p_id AND NOT g.id_usuario=ANY(ids) AND privado.tesoreria_pagado_cobro(p_id,g.id_usuario)>0) THEN RAISE EXCEPTION 'No puedes quitar a alguien que ya pagó. Anula primero su pago.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.tesoreria_cargos g WHERE g.cobro=p_id AND g.id_usuario=ANY(ids) AND (g.motivo IS NULL AND privado.tesoreria_pagado_cobro(p_id,g.id_usuario)>monto OR g.motivo IS NOT NULL AND g.importe>=monto)) THEN RAISE EXCEPTION 'Alguien ya pagó más que ese monto o tiene una beca mayor. Corrígelo primero.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.tesoreria_cobros(id,id_ciclo,nombre,importe,limite,creado_por) VALUES(p_id,c.id_ciclo,n,monto,dia,privado.mi_id())
 ON CONFLICT(id) DO UPDATE SET nombre=n,importe=monto,limite=dia,version=tesoreria_cobros.version+1;
 DELETE FROM privado.tesoreria_cargos g WHERE g.cobro=p_id AND NOT g.id_usuario=ANY(ids);
 UPDATE privado.tesoreria_cargos SET importe=monto WHERE cobro=p_id AND motivo IS NULL;
 INSERT INTO privado.tesoreria_cargos(cobro,id_usuario,importe) SELECT p_id,x,monto FROM unnest(ids) x ON CONFLICT DO NOTHING;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_cobro_eliminar(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.tesoreria_escribir('cobro_eliminar',jsonb_build_object('id',p_id));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.cobro=p_id) OR EXISTS(SELECT 1 FROM privado.tesoreria_gastos WHERE cobro=p_id AND NOT eliminado) THEN RAISE EXCEPTION 'Este cobro ya tiene pagos o gastos.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_cobros SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado;
 IF NOT FOUND THEN RAISE EXCEPTION 'El cobro cambió.' USING ERRCODE='40001';END IF;
END $$;
-- Con el monto normal, o sin motivo, se retira la beca.
CREATE OR REPLACE FUNCTION public.tesoreria_beca(p_cobro uuid,p_version bigint,p_usuario uuid,p_importe integer,p_motivo text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; b privado.tesoreria_cobros%ROWTYPE; m text:=nullif(btrim(p_motivo),''); BEGIN
 c:=privado.tesoreria_escribir('beca',jsonb_build_object('cobro',p_cobro,'id_usuario',p_usuario,'importe',p_importe,'motivo',m));
 SELECT * INTO b FROM privado.tesoreria_cobros WHERE id=p_cobro AND NOT eliminado AND id_ciclo=c.id_ciclo;
 IF b.id IS NULL OR b.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'El cobro cambió.' USING ERRCODE='40001';END IF;
 IF p_importe IS NULL OR p_importe NOT BETWEEN 0 AND b.importe THEN RAISE EXCEPTION 'La beca no puede pasar del monto normal.' USING ERRCODE='22023';END IF;
 IF p_importe=b.importe THEN m:=NULL;ELSIF m IS NULL OR length(m)>200 THEN RAISE EXCEPTION 'Escribe el motivo de la beca.' USING ERRCODE='22023';END IF;
 IF privado.tesoreria_pagado_cobro(p_cobro,p_usuario)>p_importe THEN RAISE EXCEPTION 'Ya pagó más que ese monto. Corrige primero su pago.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_cargos SET importe=p_importe,motivo=m WHERE cobro=p_cobro AND id_usuario=p_usuario;
 IF NOT FOUND THEN RAISE EXCEPTION 'Ese integrante no está en el cobro.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_cobros SET version=version+1 WHERE id=p_cobro;
END $$;

-- p_datos.aplica: [{cobro|encargo, importe}]. p_corrige anula ese pago en la misma operación.
CREATE OR REPLACE FUNCTION public.tesoreria_pago(p_id uuid,p_datos jsonb,p_corrige uuid DEFAULT NULL) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; quien uuid:=(p_datos->>'id_usuario')::uuid; dia date:=(p_datos->>'fecha')::date; ref text:=nullif(btrim(p_datos->>'referencia'),''); a record; falta bigint; titulo text; BEGIN
 c:=privado.tesoreria_escribir('pago',(p_datos-'referencia')||jsonb_build_object('id',p_id,'corrige',p_corrige));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_pagos WHERE id=p_id) THEN
  IF EXISTS(SELECT 1 FROM privado.tesoreria_pagos WHERE id=p_id AND anotado_por=privado.mi_id() AND id_usuario=quien) THEN RETURN;END IF;
  RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';
 END IF;
 PERFORM privado.tesoreria_fecha_valida(dia,c.anio);
 IF coalesce(p_datos->>'forma','') NOT IN ('transferencia','efectivo') THEN RAISE EXCEPTION 'Elige cómo pagó.' USING ERRCODE='22023';END IF;
 IF length(ref)>40 THEN RAISE EXCEPTION 'La referencia es muy larga.' USING ERRCODE='22023';END IF;
 -- Tarjetas (15 y 16 dígitos) y CLABE (18): no se guardan datos bancarios.
 IF regexp_replace(ref,'[ -]','','g') ~ '^([0-9]{15,16}|[0-9]{18})$' THEN RAISE EXCEPTION 'No guardes números de tarjeta ni de cuenta. Escribe solo la referencia.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_datos->'aplica') IS DISTINCT FROM 'array' OR p_datos->'aplica'='[]'::jsonb THEN RAISE EXCEPTION 'Escribe cuánto pagó.' USING ERRCODE='22023';END IF;
 IF p_corrige IS NOT NULL THEN
  UPDATE privado.tesoreria_pagos SET anulado_por=privado.mi_id(),anulado_en=now() WHERE id=p_corrige AND id_ciclo=c.id_ciclo AND anulado_en IS NULL;
  IF NOT FOUND THEN RAISE EXCEPTION 'El pago cambió.' USING ERRCODE='40001';END IF;
 END IF;
 INSERT INTO privado.tesoreria_pagos(id,id_ciclo,id_usuario,fecha,forma,referencia,corrige,anotado_por) VALUES(p_id,c.id_ciclo,quien,dia,p_datos->>'forma',ref,p_corrige,privado.mi_id());
 FOR a IN SELECT x.cobro,x.encargo,x.importe FROM jsonb_to_recordset(p_datos->'aplica') x(cobro uuid,encargo uuid,importe integer) LOOP
  IF coalesce(a.importe,0)<1 OR (a.cobro IS NULL)=(a.encargo IS NULL) THEN RAISE EXCEPTION 'Revisa cómo se reparte el pago.' USING ERRCODE='22023';END IF;
  falta:=NULL;
  IF a.cobro IS NOT NULL THEN
   SELECT g.importe-privado.tesoreria_pagado_cobro(b.id,quien),b.nombre INTO falta,titulo FROM privado.tesoreria_cobros b JOIN privado.tesoreria_cargos g ON g.cobro=b.id AND g.id_usuario=quien WHERE b.id=a.cobro AND b.id_ciclo=c.id_ciclo AND NOT b.eliminado;
  ELSE
   SELECT privado.tesoreria_total_encargo(e.id)-privado.tesoreria_pagado_encargo(e.id),'Parches' INTO falta,titulo FROM privado.tesoreria_encargos e WHERE e.id=a.encargo AND e.id_usuario=quien AND e.id_ciclo=c.id_ciclo AND NOT e.eliminado;
  END IF;
  IF falta IS NULL THEN RAISE EXCEPTION 'Lo que debe cambió.' USING ERRCODE='40001';END IF;
  IF a.importe>falta THEN RAISE EXCEPTION 'En % solo debe $%.',titulo,to_char(falta/100.0,'FM999,990.00') USING ERRCODE='22023';END IF;
  INSERT INTO privado.tesoreria_aplicaciones(pago,cobro,encargo,importe) VALUES(p_id,a.cobro,a.encargo,a.importe);
 END LOOP;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_pago_anular(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 c:=privado.tesoreria_escribir('pago_anular',jsonb_build_object('id',p_id));
 IF NOT EXISTS(SELECT 1 FROM privado.tesoreria_pagos WHERE id=p_id AND id_ciclo=c.id_ciclo) THEN RAISE EXCEPTION 'El pago no está disponible.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_pagos SET anulado_por=privado.mi_id(),anulado_en=now() WHERE id=p_id AND anulado_en IS NULL;
END $$;

-- Precios vigentes. p_parches es la lista completa: lo que falte deja de ofrecerse.
CREATE OR REPLACE FUNCTION public.tesoreria_parches_guardar(p_parches jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.tesoreria_escribir('parches',p_parches);
 IF jsonb_typeof(p_parches) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Revisa los parches.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_parches) x(id uuid,nombre text,precio integer) WHERE x.id IS NULL OR coalesce(length(btrim(x.nombre)),0) NOT BETWEEN 1 AND 60 OR coalesce(x.precio,0) NOT BETWEEN 1 AND 1000000) THEN RAISE EXCEPTION 'Cada parche necesita nombre y precio.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_parches) x(nombre text) GROUP BY lower(btrim(x.nombre)) HAVING count(*)>1) THEN RAISE EXCEPTION 'Hay un parche repetido.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_parches SET activo=false WHERE activo;
 INSERT INTO privado.tesoreria_parches(id,nombre,precio) SELECT x.id,btrim(x.nombre),x.precio FROM jsonb_to_recordset(p_parches) x(id uuid,nombre text,precio integer)
 ON CONFLICT(id) DO UPDATE SET nombre=excluded.nombre,precio=excluded.precio,activo=true;
END $$;
-- p_datos.piezas: [{parche, cantidad}] y, si el parche es nuevo, también nombre y precio.
CREATE OR REPLACE FUNCTION public.tesoreria_encargo_guardar(p_id uuid,p_version bigint,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; e privado.tesoreria_encargos%ROWTYPE; quien uuid:=(p_datos->>'id_usuario')::uuid; BEGIN
 c:=privado.tesoreria_escribir('encargo',p_datos||jsonb_build_object('id',p_id));
 SELECT * INTO e FROM privado.tesoreria_encargos WHERE id=p_id;
 IF e.id IS NOT NULL AND p_version IS NULL AND e.creado_por=privado.mi_id() AND e.version=1 AND NOT e.eliminado THEN RETURN;END IF;
 IF e.id IS NULL AND p_version IS NOT NULL OR e.id IS NOT NULL AND (e.eliminado OR e.id_ciclo<>c.id_ciclo OR e.version IS DISTINCT FROM p_version) THEN RAISE EXCEPTION 'El encargo cambió.' USING ERRCODE='40001';END IF;
 IF e.estado<>'encargado' THEN RAISE EXCEPTION 'Ese encargo ya se compró.' USING ERRCODE='22023';END IF;
 IF e.id IS NULL AND NOT coalesce(privado.tesoreria_inscrito(quien,c.id_ciclo),false) THEN RAISE EXCEPTION 'Elige a un integrante inscrito este año.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_datos->'piezas') IS DISTINCT FROM 'array' OR p_datos->'piezas'='[]'::jsonb THEN RAISE EXCEPTION 'Escribe cuántos parches encarga.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid,cantidad integer) WHERE x.parche IS NULL OR coalesce(x.cantidad,0) NOT BETWEEN 1 AND 100) OR EXISTS(SELECT 1 FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid) GROUP BY x.parche HAVING count(*)>1) THEN RAISE EXCEPTION 'Revisa las cantidades.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid,nombre text,precio integer) WHERE NOT EXISTS(SELECT 1 FROM privado.tesoreria_parches p WHERE p.id=x.parche)
  AND (coalesce(length(btrim(x.nombre)),0) NOT BETWEEN 1 AND 60 OR coalesce(x.precio,0) NOT BETWEEN 1 AND 1000000)) THEN RAISE EXCEPTION 'Cada parche necesita nombre y precio.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid,nombre text) JOIN privado.tesoreria_parches p ON p.activo AND p.id<>x.parche AND lower(btrim(p.nombre))=lower(btrim(x.nombre)) WHERE NOT EXISTS(SELECT 1 FROM privado.tesoreria_parches o WHERE o.id=x.parche)) THEN RAISE EXCEPTION 'Ese parche ya está en la lista.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.tesoreria_parches(id,nombre,precio) SELECT x.parche,btrim(x.nombre),x.precio FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid,nombre text,precio integer) WHERE NOT EXISTS(SELECT 1 FROM privado.tesoreria_parches p WHERE p.id=x.parche);
 INSERT INTO privado.tesoreria_encargos(id,id_ciclo,id_usuario,creado_por) VALUES(p_id,c.id_ciclo,coalesce(e.id_usuario,quien),privado.mi_id()) ON CONFLICT(id) DO UPDATE SET version=tesoreria_encargos.version+1;
 DELETE FROM privado.tesoreria_piezas z WHERE z.encargo=p_id AND NOT EXISTS(SELECT 1 FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid) WHERE x.parche=z.parche);
 INSERT INTO privado.tesoreria_piezas(encargo,parche,cantidad,precio) SELECT p_id,x.parche,x.cantidad,p.precio FROM jsonb_to_recordset(p_datos->'piezas') x(parche uuid,cantidad integer) JOIN privado.tesoreria_parches p ON p.id=x.parche
 ON CONFLICT(encargo,parche) DO UPDATE SET cantidad=excluded.cantidad;
 IF privado.tesoreria_pagado_encargo(p_id)>privado.tesoreria_total_encargo(p_id) THEN RAISE EXCEPTION 'Ya pagó más que ese total. Corrige primero su pago.' USING ERRCODE='22023';END IF;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_encargo_eliminar(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.tesoreria_escribir('encargo_eliminar',jsonb_build_object('id',p_id));
 IF privado.tesoreria_pagado_encargo(p_id)>0 THEN RAISE EXCEPTION 'Este encargo ya tiene un pago. Anúlalo primero.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_encargos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND estado='encargado';
 IF NOT FOUND THEN RAISE EXCEPTION 'El encargo cambió.' USING ERRCODE='40001';END IF;
END $$;
-- p_encargos: {"id": versión} de lo que se vio en la lista de compras. Si algo cambió, no se marca nada.
CREATE OR REPLACE FUNCTION public.tesoreria_comprar(p_id uuid,p_fecha date,p_importe integer,p_encargos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; n int; BEGIN
 c:=privado.tesoreria_escribir('compra',jsonb_build_object('id',p_id,'fecha',p_fecha,'importe',p_importe,'encargos',p_encargos));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_compras WHERE id=p_id AND anotado_por=privado.mi_id()) THEN RETURN;END IF;
 PERFORM privado.tesoreria_fecha_valida(p_fecha,c.anio);
 IF coalesce(p_importe,0) NOT BETWEEN 1 AND 10000000 THEN RAISE EXCEPTION 'Escribe cuánto costó la compra.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_encargos) IS DISTINCT FROM 'object' OR p_encargos='{}'::jsonb THEN RAISE EXCEPTION 'No hay encargos por comprar.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.tesoreria_compras(id,id_ciclo,fecha,importe,anotado_por) VALUES(p_id,c.id_ciclo,p_fecha,p_importe,privado.mi_id());
 UPDATE privado.tesoreria_encargos e SET estado='comprado',compra=p_id,version=e.version+1 FROM jsonb_each_text(p_encargos) x WHERE e.id=x.key::uuid AND e.version=x.value::bigint AND e.estado='encargado' AND NOT e.eliminado AND e.id_ciclo=c.id_ciclo;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>(SELECT count(*) FROM jsonb_object_keys(p_encargos)) THEN RAISE EXCEPTION 'Los encargos cambiaron.' USING ERRCODE='40001';END IF;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_compra_deshacer(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 c:=privado.tesoreria_escribir('compra_deshacer',jsonb_build_object('id',p_id));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_encargos WHERE compra=p_id AND estado='entregado') THEN RAISE EXCEPTION 'Ya se entregó parte de esa compra.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_compras SET deshecho_por=privado.mi_id(),deshecho_en=now() WHERE id=p_id AND id_ciclo=c.id_ciclo AND deshecho_en IS NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'La compra cambió.' USING ERRCODE='40001';END IF;
 UPDATE privado.tesoreria_encargos SET estado='encargado',compra=NULL,version=version+1 WHERE compra=p_id;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_entregar(p_id uuid,p_version bigint,p_entregado boolean) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.tesoreria_escribir('entregar',jsonb_build_object('id',p_id,'entregado',p_entregado));
 UPDATE privado.tesoreria_encargos SET estado=CASE WHEN p_entregado THEN 'entregado' ELSE 'comprado' END,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND estado=CASE WHEN p_entregado THEN 'comprado' ELSE 'entregado' END;
 IF NOT FOUND THEN RAISE EXCEPTION 'El encargo cambió.' USING ERRCODE='40001';END IF;
END $$;

CREATE OR REPLACE FUNCTION public.tesoreria_gasto_guardar(p_id uuid,p_version bigint,p_datos jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.ciclos%ROWTYPE; g privado.tesoreria_gastos%ROWTYPE; n text:=btrim(p_datos->>'concepto'); monto int:=(p_datos->>'importe')::int; dia date:=(p_datos->>'fecha')::date; de uuid:=(p_datos->>'cobro')::uuid; a text:=p_datos->>'area'; BEGIN
 c:=privado.tesoreria_escribir('gasto',p_datos||jsonb_build_object('id',p_id));
 IF coalesce(length(n),0) NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'Escribe en qué se gastó.' USING ERRCODE='22023';END IF;
 IF coalesce(monto,0) NOT BETWEEN 1 AND 10000000 THEN RAISE EXCEPTION 'Escribe cuánto se gastó.' USING ERRCODE='22023';END IF;
 PERFORM privado.tesoreria_fecha_valida(dia,c.anio);
 IF de IS NOT NULL THEN a:=NULL;
  IF NOT EXISTS(SELECT 1 FROM privado.tesoreria_cobros WHERE id=de AND id_ciclo=c.id_ciclo AND NOT eliminado) THEN RAISE EXCEPTION 'Ese cobro ya no está disponible.' USING ERRCODE='22023';END IF;
 ELSIF coalesce(a,'') NOT IN ('reuniones','general') THEN RAISE EXCEPTION 'Elige de qué es el gasto.' USING ERRCODE='22023';END IF;
 SELECT * INTO g FROM privado.tesoreria_gastos WHERE id=p_id;
 IF g.id IS NOT NULL AND p_version IS NULL AND g.anotado_por=privado.mi_id() AND g.version=1 AND NOT g.eliminado THEN RETURN;END IF;
 IF g.id IS NULL AND p_version IS NOT NULL OR g.id IS NOT NULL AND (g.eliminado OR g.id_ciclo<>c.id_ciclo OR g.version IS DISTINCT FROM p_version) THEN RAISE EXCEPTION 'El gasto cambió.' USING ERRCODE='40001';END IF;
 INSERT INTO privado.tesoreria_gastos(id,id_ciclo,concepto,importe,fecha,cobro,area,anotado_por) VALUES(p_id,c.id_ciclo,n,monto,dia,de,a,privado.mi_id())
 ON CONFLICT(id) DO UPDATE SET concepto=n,importe=monto,fecha=dia,cobro=de,area=a,version=tesoreria_gastos.version+1;
END $$;
CREATE OR REPLACE FUNCTION public.tesoreria_gasto_eliminar(p_id uuid,p_version bigint) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 PERFORM privado.tesoreria_escribir('gasto_eliminar',jsonb_build_object('id',p_id));
 UPDATE privado.tesoreria_gastos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado;
 IF NOT FOUND THEN RAISE EXCEPTION 'El gasto cambió.' USING ERRCODE='40001';END IF;
END $$;

-- Los integrantes ya no consultan sus cuotas. El capitán sigue recibiendo las de su unidad para cobrarlas.
CREATE OR REPLACE FUNCTION public.cuotas_resumen(p_usuario uuid) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva consulta las cuotas.' USING ERRCODE='42501';END IF;
 RETURN privado.cuotas_resumen_019(p_usuario);
END $$;
CREATE OR REPLACE FUNCTION public.cuotas_panel() RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE p JSONB; actor public.usuarios%ROWTYPE; fecha DATE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 p:=privado.cuotas_panel_019();
 IF actor.rol='directiva' THEN RETURN p; END IF;
 p:=p||jsonb_build_object('ingresos','[]'::jsonb,'aplicaciones','[]'::jsonb,'bitacora','[]'::jsonb);
 IF actor.rol NOT IN ('capitan','subcapitan') THEN
  RETURN p||jsonb_build_object('integrantes','[]'::jsonb,'cargos','[]'::jsonb,'periodos','[]'::jsonb,'cumplimiento',NULL);
 END IF;
 -- Solo el día de cobro vigente de su unidad; sin importes de reuniones históricas.
 SELECT max((x->>'fecha')::date) INTO fecha FROM jsonb_array_elements(p->'periodos') x
 WHERE NOT (x->>'legado')::boolean AND (x->>'fecha')::date<=(now() AT TIME ZONE 'America/Mexico_City')::date
 AND EXISTS(SELECT 1 FROM jsonb_array_elements(p->'cargos') c WHERE c->>'periodo'=x->>'id' AND (c->>'id_unidad')::uuid IS NOT DISTINCT FROM actor.id_unidad);
 p:=jsonb_set(p,'{periodos}',coalesce((SELECT jsonb_agg(x) FROM jsonb_array_elements(p->'periodos') x WHERE (x->>'fecha')::date=fecha AND NOT (x->>'legado')::boolean),'[]'::jsonb));
 p:=jsonb_set(p,'{cargos}',coalesce((SELECT jsonb_agg(x) FROM jsonb_array_elements(p->'cargos') x WHERE (x->>'id_unidad')::uuid IS NOT DISTINCT FROM actor.id_unidad AND EXISTS(SELECT 1 FROM jsonb_array_elements(p->'periodos') pp WHERE pp->>'id'=x->>'periodo')),'[]'::jsonb));
 RETURN jsonb_set(p,'{integrantes}',coalesce((SELECT jsonb_agg(x-'saldo') FROM jsonb_array_elements(p->'integrantes') x WHERE EXISTS(SELECT 1 FROM jsonb_array_elements(p->'cargos') c WHERE c->>'id_usuario'=x->>'id_usuario')),'[]'::jsonb));
END $$;

-- Los puntos por reunión tampoco muestran quién pagó, salvo a Directiva y al capitán que cobra.
CREATE OR REPLACE FUNCTION privado.sin_cuotas(p jsonb) RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $$
DECLARE ids jsonb; BEGIN
 IF jsonb_typeof(p->'captura') IS DISTINCT FROM 'object' OR EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=privado.mi_id() AND rol IN ('directiva','capitan','subcapitan')) THEN RETURN p;END IF;
 SELECT coalesce(jsonb_agg(k->'id'),'[]'::jsonb) INTO ids FROM jsonb_array_elements(p->'captura'->'criterios') k WHERE k->>'fuente'='cuota';
 RETURN jsonb_set(p,'{captura}',(p->'captura')||jsonb_build_object(
  'criterios',(SELECT coalesce(jsonb_agg(k ORDER BY n),'[]'::jsonb) FROM jsonb_array_elements(p->'captura'->'criterios') WITH ORDINALITY x(k,n) WHERE k->>'fuente'<>'cuota'),
  'integrantes',(SELECT coalesce(jsonb_agg(u||jsonb_build_object('cobra',false,'automaticos',(SELECT coalesce(jsonb_agg(a),'[]'::jsonb) FROM jsonb_array_elements(u->'automaticos') a WHERE NOT ids @> jsonb_build_array(a))) ORDER BY n),'[]'::jsonb) FROM jsonb_array_elements(p->'captura'->'integrantes') WITH ORDINALITY x(u,n))));
END $$;
CREATE OR REPLACE FUNCTION public.competencia_panel(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
DECLARE p JSONB; h privado.competencia_hojas%ROWTYPE; bloqueado BOOLEAN; BEGIN
 p:=privado.competencia_panel_020(p_reunion,p_desde,p_hasta);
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
 RETURN privado.sin_cuotas(p);
END $$;
CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $$
DECLARE j jsonb; ciclo uuid; dia date; abierto boolean; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 j:=privado.competencia_vista_036(p_reunion,p_desde,p_hasta,p_seccion);ciclo:=(j->>'id_ciclo')::uuid;
 IF ciclo IS NULL THEN RETURN privado.sin_cuotas(j);END IF;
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
 RETURN privado.sin_cuotas(j);
END $$;

REVOKE ALL ON FUNCTION privado.tesoreria_escribir(text,jsonb),privado.tesoreria_fecha_valida(date,integer),privado.tesoreria_pagado_cobro(uuid,uuid),privado.tesoreria_pagado_encargo(uuid),privado.tesoreria_total_encargo(uuid),privado.tesoreria_inscrito(uuid,uuid),privado.sin_cuotas(jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.tesoreria_panel(),public.tesoreria_cobro_guardar(uuid,bigint,jsonb),public.tesoreria_cobro_eliminar(uuid,bigint),public.tesoreria_beca(uuid,bigint,uuid,integer,text),public.tesoreria_pago(uuid,jsonb,uuid),public.tesoreria_pago_anular(uuid),public.tesoreria_parches_guardar(jsonb),public.tesoreria_encargo_guardar(uuid,bigint,jsonb),public.tesoreria_encargo_eliminar(uuid,bigint),public.tesoreria_comprar(uuid,date,integer,jsonb),public.tesoreria_compra_deshacer(uuid),public.tesoreria_entregar(uuid,bigint,boolean),public.tesoreria_gasto_guardar(uuid,bigint,jsonb),public.tesoreria_gasto_eliminar(uuid,bigint),public.cuotas_resumen(uuid),public.cuotas_panel(),public.competencia_panel(uuid,date,date),public.competencia_vista(uuid,date,date,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.tesoreria_panel(),public.tesoreria_cobro_guardar(uuid,bigint,jsonb),public.tesoreria_cobro_eliminar(uuid,bigint),public.tesoreria_beca(uuid,bigint,uuid,integer,text),public.tesoreria_pago(uuid,jsonb,uuid),public.tesoreria_pago_anular(uuid),public.tesoreria_parches_guardar(jsonb),public.tesoreria_encargo_guardar(uuid,bigint,jsonb),public.tesoreria_encargo_eliminar(uuid,bigint),public.tesoreria_comprar(uuid,date,integer,jsonb),public.tesoreria_compra_deshacer(uuid),public.tesoreria_entregar(uuid,bigint,boolean),public.tesoreria_gasto_guardar(uuid,bigint,jsonb),public.tesoreria_gasto_eliminar(uuid,bigint),public.cuotas_resumen(uuid),public.cuotas_panel(),public.competencia_panel(uuid,date,date),public.competencia_vista(uuid,date,date,text) TO authenticated;

INSERT INTO privado.migraciones(version) VALUES('055_tesoreria') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
