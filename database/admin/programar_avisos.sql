-- programar_avisos.sql
-- Pone a trabajar la función enviar-avisos cada 5 minutos. No borra nada y se puede repetir.
-- Ejecutar en el SQL Editor DESPUÉS de la migración 056 y de desplegar la función.
-- La llave que protege la función se crea sola y se queda en la base: no hay que copiarla.
CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net;
INSERT INTO privado.avisos_servidor DEFAULT VALUES ON CONFLICT DO NOTHING;
SELECT cron.schedule('naar-avisos','*/5 * * * *',$tarea$
 SELECT net.http_post(
  url:='https://azjakonzmibocgxszujj.supabase.co/functions/v1/enviar-avisos',
  headers:=jsonb_build_object('Content-Type','application/json','x-avisos-llave',(SELECT llave FROM privado.avisos_servidor)),
  body:='{}'::jsonb,timeout_milliseconds:=60000);
$tarea$);
-- El programador guarda un renglón por vuelta: se conserva solo la última semana.
SELECT cron.schedule('naar-avisos-limpieza','30 9 * * *',$tarea$ DELETE FROM cron.job_run_details WHERE end_time<now()-interval '7 days'; $tarea$);
SELECT jobname,schedule,active FROM cron.job WHERE jobname LIKE 'naar-avisos%';

-- Para comprobar, unos 10 minutos después (debe decir 200 y «lista»):
--   SELECT status_code,content,created FROM net._http_response ORDER BY created DESC LIMIT 3;
--   SELECT CASE WHEN publica IS NULL THEN 'falta' ELSE 'lista' END FROM privado.avisos_servidor;
-- Para detener los avisos:
--   SELECT cron.unschedule('naar-avisos');
