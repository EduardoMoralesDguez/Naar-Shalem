-- EJECUCIÓN MANUAL, después de 035. Hacer respaldo antes.
-- Borra registros del club (incluidos otros perfiles, ciclos, unidades y clases).
-- Conserva únicamente el perfil, contactos, salud y vínculo de Ezequiel.
-- NO elimina tablas, funciones, cuentas auth.users ni archivos Storage.
-- Las otras cuentas Auth quedan sin vínculo y no pueden entrar al portal.
-- Al terminar, nombrar otra vez al administrador con database/admin/nombrar_administrador.sql.
BEGIN;
SET LOCAL lock_timeout='5s';
SELECT pg_advisory_xact_lock(728401);
SELECT pg_advisory_xact_lock(728402);
SELECT pg_advisory_xact_lock(728403);
SELECT pg_advisory_xact_lock(728404);
CREATE TEMP TABLE conservar_usuario ON COMMIT DROP AS
 SELECT u.* FROM public.usuarios u JOIN privado.cuentas_miembros m USING(id_usuario)
 JOIN auth.users a ON a.id=m.auth_id
 WHERE u.es_activo AND u.rol='directiva' AND lower(u.nombres) ~ '^ezequiel( |$)';
DO $$ BEGIN
 IF (SELECT count(*) FROM conservar_usuario)<>1 THEN
 RAISE EXCEPTION 'Se necesita exactamente un Ezequiel activo, Directiva y vinculado a Auth. No se borró nada.';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.migraciones WHERE version='057_pagina') THEN RAISE EXCEPTION 'Aplica primero 057.';END IF;
END $$;
CREATE TEMP TABLE conservar_contacto ON COMMIT DROP AS SELECT * FROM privado.usuarios_contacto WHERE id_usuario IN(SELECT id_usuario FROM conservar_usuario);
CREATE TEMP TABLE conservar_salud ON COMMIT DROP AS SELECT * FROM privado.usuarios_salud WHERE id_usuario IN(SELECT id_usuario FROM conservar_usuario);
CREATE TEMP TABLE conservar_cuenta ON COMMIT DROP AS SELECT * FROM privado.cuentas_miembros WHERE id_usuario IN(SELECT id_usuario FROM conservar_usuario);
CREATE TEMP TABLE conservar_publico ON COMMIT DROP AS SELECT * FROM privado.directiva_publica WHERE id_usuario IN(SELECT id_usuario FROM conservar_usuario);
UPDATE conservar_usuario SET id_ciclo=NULL,id_unidad=NULL,id_clase=NULL,version_perfil=version_perfil+1;
-- Lista explícita: RESTRICT evita alcanzar tablas ajenas a este reinicio.
TRUNCATE TABLE
 privado.administradores,privado.cuentas_bloqueadas,privado.pagina_bitacora,
 public.asistencias,public.ciclos,public.clases,public.conquistador_especialidades,
 public.cuotas,public.especialidades,public.solicitudes_ingreso,public.unidades,public.usuarios,
 privado.asistencia_operaciones,privado.avisos,privado.avisos_destinos,privado.avisos_dispositivos,privado.avisos_envios,privado.avisos_preferencias,privado.bitacora_reuniones,privado.cobros_revision,privado.competencia_config,
 privado.competencia_cortes,privado.competencia_criterios,privado.competencia_extras,
 privado.competencia_finales,privado.competencia_hojas,privado.competencia_marcas,
 privado.competencia_operaciones,privado.competencia_periodos,privado.competencia_reaperturas,
 privado.convocados,privado.cuentas_miembros,privado.cuota_aplicaciones,privado.cuota_cargos,
 privado.cuota_cuentas,privado.cuota_epoca,privado.cuota_ingresos,privado.cuota_operaciones,
 privado.cuota_periodos,privado.directiva_publica,privado.historial_asistencias,
 privado.clase_avances,privado.clase_cierres,privado.clase_entregas,privado.clase_requisitos,privado.clase_tareas,privado.clases_historial,privado.clases_terminadas,privado.especialidad_alumnos,privado.especialidad_cursos,privado.especialidad_materiales,privado.especialidades_historial,privado.historial_calendario,privado.historial_organizacion,privado.historial_perfiles,
 privado.historial_vinculaciones,privado.hojas_salud,privado.inscripcion_tramos,privado.inscripciones,
 privado.invitaciones_cuenta,privado.resultados_lecturas,privado.resultados_publicaciones,
 privado.reto_avances,privado.retos,privado.reuniones,privado.tesoreria_aplicaciones,privado.tesoreria_bitacora,privado.tesoreria_cargos,privado.tesoreria_cobros,privado.tesoreria_compras,privado.tesoreria_encargos,privado.tesoreria_gastos,privado.tesoreria_pagos,privado.tesoreria_parches,privado.tesoreria_piezas,
 privado.turnos,privado.turnos_orden,privado.unidades_revisadas,privado.usuarios_contacto,privado.usuarios_salud RESTRICT;
INSERT INTO public.usuarios SELECT * FROM conservar_usuario;
INSERT INTO privado.usuarios_contacto SELECT * FROM conservar_contacto;
INSERT INTO privado.usuarios_salud SELECT * FROM conservar_salud;
INSERT INTO privado.cuentas_miembros SELECT * FROM conservar_cuenta;
INSERT INTO privado.directiva_publica SELECT * FROM conservar_publico;
-- Configuración inicial necesaria para que el portal siga funcionando.
INSERT INTO privado.competencia_config(id) VALUES(true);
INSERT INTO privado.competencia_criterios(nombre,fuente) VALUES
 ('Biblia','manual'),('Puntualidad','manual'),('Versículo','manual'),('Cuadernillo','manual'),
 ('Limpieza','manual'),('Asistencia','asistencia'),('Cuota','cuota');
INSERT INTO privado.cuota_epoca(unica,exigir) VALUES(true,true);
SELECT id_usuario,nombres,apellido,rol FROM public.usuarios;
COMMIT;
