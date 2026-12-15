-- 049: los teléfonos se guardan con 10 dígitos, como 921 123 45 67 y sin clave de país.
-- Se aplica al guardar. No modifica lo que ya existe: un número anterior de otra longitud se conserva mientras nadie lo cambie.
BEGIN;

-- NULL si no son 10 dígitos. Acepta +52 y el antiguo +52 1.
CREATE OR REPLACE FUNCTION privado.telefono_mexico(p_texto text) RETURNS text LANGUAGE sql IMMUTABLE SET search_path='' AS $$
 SELECT CASE WHEN n ~ '^[0-9]{10}$' THEN substr(n,1,3)||' '||substr(n,4,3)||' '||substr(n,7,2)||' '||substr(n,9,2) END
 FROM (SELECT CASE WHEN d ~ '^(52|521)[0-9]{10}$' THEN right(d,10) ELSE d END n
  FROM (SELECT regexp_replace(coalesce(p_texto,''),'[^0-9]','','g') d) x) y;
$$;

-- Los argumentos del disparador son las columnas de teléfono de cada tabla.
CREATE OR REPLACE FUNCTION privado.revisar_telefonos() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE campo text; valor text; limpio text; digitos text; nuevo jsonb:=to_jsonb(NEW); anterior jsonb; BEGIN
 IF TG_OP='UPDATE' THEN anterior:=to_jsonb(OLD);
 -- INSERT … ON CONFLICT pasa primero por aquí, aunque la fila ya exista.
 ELSIF TG_TABLE_NAME='usuarios_contacto' THEN SELECT to_jsonb(c) INTO anterior FROM privado.usuarios_contacto c WHERE c.id_usuario=(nuevo->>'id_usuario')::uuid;
 ELSIF TG_TABLE_NAME='directiva_publica' THEN SELECT to_jsonb(d) INTO anterior FROM privado.directiva_publica d WHERE d.id_usuario=(nuevo->>'id_usuario')::uuid;
 END IF;
 FOREACH campo IN ARRAY TG_ARGV LOOP
  valor:=nuevo->>campo;
  CONTINUE WHEN btrim(coalesce(valor,''))='';
  limpio:=privado.telefono_mexico(valor);
  IF limpio IS NULL THEN
   digitos:=regexp_replace(valor,'[^0-9]','','g');
   IF digitos<>'' AND digitos=regexp_replace(coalesce(anterior->>campo,''),'[^0-9]','','g') THEN limpio:=anterior->>campo;
   -- Una solicitud recibida antes de esta regla todavía se puede aceptar o ligar.
   ELSIF digitos<>'' AND TG_TABLE_NAME='usuarios_contacto' AND EXISTS(SELECT 1 FROM public.solicitudes_ingreso s
    WHERE digitos IN (regexp_replace(s.telefono,'[^0-9]','','g'),regexp_replace(coalesce(s.telefono_personal,''),'[^0-9]','','g'))) THEN limpio:=valor;
   ELSE RAISE EXCEPTION 'El teléfono debe tener 10 dígitos.' USING ERRCODE='22023';END IF;
  END IF;
  NEW:=jsonb_populate_record(NEW,jsonb_build_object(campo,limpio));
 END LOOP;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION privado.telefono_mexico(text),privado.revisar_telefonos() FROM PUBLIC,anon,authenticated;

-- La «a_» importa: los disparadores corren en orden alfabético y este debe ir antes que limitar_solicitudes (040),
-- que reconoce las solicitudes repetidas comparando el teléfono ya guardado.
DROP TRIGGER IF EXISTS a_revisar_telefonos ON public.solicitudes_ingreso;
CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF telefono,telefono_personal ON public.solicitudes_ingreso
 FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('telefono','telefono_personal');
DROP TRIGGER IF EXISTS a_revisar_telefonos ON privado.usuarios_contacto;
CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF celular,celular_tutor,emergencia_telefono ON privado.usuarios_contacto
 FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('celular','celular_tutor','emergencia_telefono');
DROP TRIGGER IF EXISTS a_revisar_telefonos ON privado.directiva_publica;
CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF telefono ON privado.directiva_publica
 FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('telefono');

INSERT INTO privado.migraciones(version) VALUES('049_telefonos_mexico') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
