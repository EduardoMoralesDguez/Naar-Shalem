-- 058: las seis clases del club con su color.
-- Si ya existe una clase con el mismo nombre (sin importar acentos ni mayúsculas) se le pone el color y se activa;
-- si no, se crea. No toca otras clases, integrantes, cuadernillos ni tareas. Se puede repetir.
-- Guía y Orientador van más oscuros que en los parches: el color también pinta nombres sobre fondo blanco.
BEGIN;
DO $$
DECLARE c record;existente uuid;
BEGIN
 FOR c IN SELECT * FROM (VALUES
  ('b0000000-0000-4000-8000-000000000001'::uuid,'Amigo','#1E6FD9'),
  ('b0000000-0000-4000-8000-000000000002'::uuid,'Compañero','#D7261E'),
  ('b0000000-0000-4000-8000-000000000003'::uuid,'Explorador','#2E7D1E'),
  ('b0000000-0000-4000-8000-000000000004'::uuid,'Orientador','#6B6B6B'),
  ('b0000000-0000-4000-8000-000000000005'::uuid,'Viajero','#7B1FA2'),
  ('b0000000-0000-4000-8000-000000000006'::uuid,'Guía','#9C7F00')) AS x(id,nombre,color)
 LOOP
  SELECT id_clase INTO existente FROM public.clases
  WHERE translate(lower(btrim(nombre)),'áéíóúñ','aeioun')=translate(lower(c.nombre),'áéíóúñ','aeioun') ORDER BY es_activa DESC,id_clase LIMIT 1;
  IF existente IS NULL THEN
   INSERT INTO public.clases(id_clase,nombre,color_distintivo) VALUES(c.id,c.nombre,c.color) ON CONFLICT(id_clase) DO NOTHING;
  ELSE
   UPDATE public.clases SET color_distintivo=c.color,es_activa=true,version=version+1
   WHERE id_clase=existente AND (color_distintivo IS DISTINCT FROM c.color OR NOT es_activa);
  END IF;
 END LOOP;
END $$;
INSERT INTO privado.migraciones(version) VALUES('058_clases_del_club') ON CONFLICT DO NOTHING;
NOTIFY pgrst,'reload schema';
COMMIT;
