-- 040: frena el envío masivo del formulario público.
-- Por conexión: 3 solicitudes por hora y 10 al día. En total: 30 por hora.
-- No se guarda la dirección IP, solo una clave derivada con una sal diaria; ambas se borran
-- con la primera solicitud del día siguiente.
BEGIN;

CREATE TABLE IF NOT EXISTS privado.solicitudes_sal(dia date PRIMARY KEY,sal text NOT NULL);
CREATE TABLE IF NOT EXISTS privado.solicitudes_envios(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),clave text,creado_en timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS solicitudes_envios_clave ON privado.solicitudes_envios(clave,creado_en);
ALTER TABLE privado.solicitudes_sal ENABLE ROW LEVEL SECURITY;
ALTER TABLE privado.solicitudes_envios ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON privado.solicitudes_sal,privado.solicitudes_envios FROM PUBLIC,anon,authenticated;

-- Cloudflare escribe cf-connecting-ip; el visitante no puede cambiarlo. En IPv6 cuenta la red /64 del hogar.
CREATE OR REPLACE FUNCTION privado.conexion_solicitud() RETURNS text LANGUAGE plpgsql STABLE SET search_path='' AS $$
DECLARE cabeceras jsonb; ip inet; BEGIN
 cabeceras:=nullif(current_setting('request.headers',true),'')::jsonb;
 ip:=btrim(coalesce(nullif(cabeceras->>'cf-connecting-ip',''),split_part(cabeceras->>'x-forwarded-for',',',1)))::inet;
 IF family(ip)=6 THEN ip:=network(set_masklen(ip,64));END IF;
 RETURN ip::text;
EXCEPTION WHEN OTHERS THEN RETURN NULL; -- Sin una dirección válida solo aplica el tope general.
END $$;

CREATE OR REPLACE FUNCTION privado.limitar_solicitudes() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; v_sal text; conexion text; v_clave text; en_hora int; en_dia int; total int; BEGIN
 -- Solo lo que llega por la página; una carga manual desde el SQL Editor no se limita.
 IF nullif(current_setting('request.headers',true),'') IS NULL THEN RETURN NEW;END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('solicitudes_ingreso',40));
 -- La misma solicitud enviada otra vez no crea una segunda pendiente.
 IF EXISTS(SELECT 1 FROM public.solicitudes_ingreso s WHERE s.estado='Pendiente' AND lower(s.correo)=lower(NEW.correo)
  AND lower(btrim(s.nombre_menor))=lower(btrim(NEW.nombre_menor)) AND lower(btrim(s.nombre_tutor))=lower(btrim(NEW.nombre_tutor))
  AND s.telefono=NEW.telefono AND coalesce(s.telefono_personal,'')=coalesce(NEW.telefono_personal,'')
  AND s.fecha_nacimiento IS NOT DISTINCT FROM NEW.fecha_nacimiento AND coalesce(s.mensaje,'')=coalesce(NEW.mensaje,'')) THEN RETURN NULL;END IF;
 DELETE FROM privado.solicitudes_sal WHERE dia<>hoy;
 DELETE FROM privado.solicitudes_envios WHERE (creado_en AT TIME ZONE 'America/Mexico_City')::date<>hoy;
 INSERT INTO privado.solicitudes_sal(dia,sal) VALUES(hoy,gen_random_uuid()::text||gen_random_uuid()::text) ON CONFLICT DO NOTHING;
 SELECT sal INTO v_sal FROM privado.solicitudes_sal WHERE dia=hoy;
 conexion:=privado.conexion_solicitud();
 IF conexion IS NOT NULL THEN v_clave:=encode(sha256(convert_to(v_sal||conexion,'UTF8')),'hex');END IF;
 SELECT count(*) FILTER(WHERE clave=v_clave AND creado_en>now()-interval '1 hour'),count(*) FILTER(WHERE clave=v_clave),
  count(*) FILTER(WHERE creado_en>now()-interval '1 hour') INTO en_hora,en_dia,total FROM privado.solicitudes_envios;
 IF en_hora>=3 OR en_dia>=10 OR total>=30 THEN
  RAISE EXCEPTION 'Ya recibimos varias solicitudes. Inténtalo más tarde.' USING ERRCODE='PT429'; -- PostgREST responde 429.
 END IF;
 INSERT INTO privado.solicitudes_envios(clave) VALUES(v_clave);
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION privado.conexion_solicitud(),privado.limitar_solicitudes() FROM PUBLIC,anon,authenticated;

DROP TRIGGER IF EXISTS limitar_solicitudes ON public.solicitudes_ingreso;
CREATE TRIGGER limitar_solicitudes BEFORE INSERT ON public.solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.limitar_solicitudes();

INSERT INTO privado.migraciones(version) VALUES('040_limite_solicitudes') ON CONFLICT DO NOTHING;
COMMIT;
