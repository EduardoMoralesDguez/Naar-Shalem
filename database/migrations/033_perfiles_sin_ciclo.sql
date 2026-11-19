BEGIN;
CREATE OR REPLACE FUNCTION public.directorio_portal()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, rol text, unidad text, clase text, url_foto text, foto_path text, es_activo boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    u.id_usuario,
    u.nombres::TEXT,
    u.apellido::TEXT,
    CASE
      WHEN privado.es_directiva()
        OR u.id_usuario = privado.mi_id()
      THEN u.rol::TEXT
    END,
    un.nombre::TEXT,
    cl.nombre::TEXT,
    u.url_foto::TEXT,
    u.foto_path,
    u.es_activo
  FROM public.usuarios u
  LEFT JOIN public.unidades un
    ON un.id_unidad = u.id_unidad
  LEFT JOIN public.clases cl
    ON cl.id_clase = u.id_clase
  WHERE privado.mi_id() IS NOT NULL
    AND (u.es_activo OR privado.es_directiva())
    AND (
      privado.es_directiva()
      OR u.id_usuario = privado.mi_id()
      OR EXISTS (
        SELECT 1
        FROM public.ciclos c
        WHERE c.id_ciclo = u.id_ciclo
          AND c.es_activo
      )
    );
$function$;
INSERT INTO privado.migraciones(version) VALUES('033_perfiles_sin_ciclo') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
