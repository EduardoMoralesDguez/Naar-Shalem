-- nombrar_administrador.sql
-- Nombra al administrador principal de la página. Ejecutar en el SQL Editor DESPUÉS de la migración 057.
-- 1. Escribe el correo con el que esa persona entra al portal. Debe tener cuenta y cargo de Directiva.
-- 2. Ejecuta todo. Si el correo no coincide, no cambia nada.
-- También sirve para recuperar la administración si se pierde la cuenta principal: el anterior deja de serlo.
BEGIN;
DO $$
DECLARE correo text:='ESCRIBE_AQUI_EL_CORREO';elegido uuid; BEGIN
 SELECT u.id_usuario INTO elegido FROM auth.users a JOIN privado.cuentas_miembros c ON c.auth_id=a.id JOIN public.usuarios u USING(id_usuario)
 WHERE lower(a.email)=lower(btrim(correo)) AND u.es_activo AND u.rol='directiva';
 IF elegido IS NULL THEN RAISE EXCEPTION 'No hay un directivo activo con ese correo. No se cambió nada.';END IF;
 DELETE FROM privado.administradores WHERE principal OR id_usuario=elegido;
 INSERT INTO privado.administradores(id_usuario,principal) VALUES(elegido,true);
END $$;
COMMIT;
SELECT u.nombres,u.apellido,CASE WHEN a.principal THEN 'Principal' ELSE 'Respaldo' END AS permiso FROM privado.administradores a JOIN public.usuarios u USING(id_usuario) ORDER BY a.principal DESC;
