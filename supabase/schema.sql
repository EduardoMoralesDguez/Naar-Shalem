-- Naar-Shalem: instalación NUEVA, estado final de 001–057.
-- Generado desde catálogos PostgreSQL por scripts/consolidar-schema.mjs.
-- No ejecutar sobre una instalación existente. No incluye personas ni movimientos de prueba.
-- Supabase proporciona auth.uid(), auth.users, roles anon/authenticated y Storage.
BEGIN;
SET LOCAL check_function_bodies = false;
SET LOCAL search_path = public;
DO $$ BEGIN
 IF to_regclass('public.usuarios') IS NOT NULL OR to_regclass('privado.migraciones') IS NOT NULL THEN
 RAISE EXCEPTION 'La base ya contiene Naar-Shalem. Usa migraciones incrementales.';
 END IF;
 IF to_regclass('auth.users') IS NULL OR to_regclass('storage.objects') IS NULL THEN
 RAISE EXCEPTION 'Se requiere un proyecto Supabase con Auth y Storage.';
 END IF;
END $$;
CREATE SCHEMA IF NOT EXISTS privado;
-- UUID utiliza gen_random_uuid(), nativo de PostgreSQL 13+. No requiere extensión.


-- Tablas: columnas y nulabilidad finales.

CREATE TABLE "privado"."administradores" (
  "id_usuario" uuid NOT NULL,
  "principal" boolean NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."asistencia_operaciones" (
  "id" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "reunion" uuid NOT NULL,
  "version" bigint NOT NULL,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "epoca" uuid NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."avisos" (
  "id" uuid NOT NULL,
  "clave" text NOT NULL,
  "tipo" text NOT NULL,
  "titulo" text NOT NULL,
  "texto" text NOT NULL,
  "ruta" text NOT NULL,
  "referencia" uuid NOT NULL,
  "en_campana" boolean NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "enviar_desde" timestamp with time zone NOT NULL,
  "caduca" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."avisos_destinos" (
  "aviso" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "leido_en" timestamp with time zone
);

CREATE TABLE "privado"."avisos_dispositivos" (
  "id" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "direccion" text NOT NULL,
  "p256dh" text NOT NULL,
  "auth" text NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."avisos_envios" (
  "aviso" uuid NOT NULL,
  "dispositivo" uuid NOT NULL,
  "intentos" integer NOT NULL,
  "tomado_en" timestamp with time zone NOT NULL,
  "enviado_en" timestamp with time zone
);

CREATE TABLE "privado"."avisos_preferencias" (
  "id_usuario" uuid NOT NULL,
  "apagados" text[] NOT NULL
);

CREATE TABLE "privado"."avisos_servidor" (
  "unico" boolean NOT NULL,
  "llave" uuid NOT NULL,
  "publica" text,
  "privada" jsonb,
  "visto_en" timestamp with time zone
);

CREATE TABLE "privado"."bitacora_reuniones" (
  "id" uuid NOT NULL,
  "reunion" uuid NOT NULL,
  "auth_id" uuid,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "fecha" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."clase_avances" (
  "id_ciclo" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_requisito" uuid NOT NULL,
  "fecha" date NOT NULL,
  "marcado_por" uuid,
  "marcado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."clase_cierres" (
  "id_clase" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "estado" text NOT NULL,
  "usuarios" uuid[] NOT NULL,
  "nota" character varying(300),
  "version" bigint NOT NULL,
  "propuesto_por" uuid,
  "propuesto_en" timestamp with time zone,
  "resuelto_por" uuid,
  "resuelto_en" timestamp with time zone
);

CREATE TABLE "privado"."clase_entregas" (
  "id_tarea" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "estado" text NOT NULL,
  "enlace" character varying(500),
  "nota" character varying(300),
  "enviada_en" timestamp with time zone,
  "revisada_en" timestamp with time zone,
  "revisada_por" uuid
);

CREATE TABLE "privado"."clase_requisitos" (
  "id" uuid NOT NULL,
  "id_clase" uuid NOT NULL,
  "seccion" character varying(80) NOT NULL,
  "texto" character varying(500) NOT NULL,
  "orden" integer NOT NULL,
  "es_activo" boolean NOT NULL,
  "version" bigint NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "creado_por" uuid
);

CREATE TABLE "privado"."clase_tareas" (
  "id" uuid NOT NULL,
  "id_clase" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "titulo" character varying(120) NOT NULL,
  "indicaciones" character varying(1000),
  "enlace" character varying(500),
  "entrega" date NOT NULL,
  "id_requisito" uuid,
  "version" bigint NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "creado_por" uuid
);

CREATE TABLE "privado"."clases_historial" (
  "id" uuid NOT NULL,
  "fecha" timestamp with time zone NOT NULL,
  "autor" uuid,
  "accion" text NOT NULL,
  "id_clase" uuid NOT NULL,
  "datos" jsonb NOT NULL
);

CREATE TABLE "privado"."clases_terminadas" (
  "id_usuario" uuid NOT NULL,
  "id_clase" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "confirmado_por" uuid,
  "confirmado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."cobros_revision" (
  "id" uuid NOT NULL,
  "operacion" uuid NOT NULL,
  "reunion" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "importe" integer NOT NULL,
  "motivo" text NOT NULL,
  "auth_id" uuid NOT NULL,
  "enviado_en" timestamp with time zone NOT NULL,
  "estado" text NOT NULL,
  "resuelto_por" uuid,
  "resuelto_en" timestamp with time zone
);

CREATE TABLE "privado"."competencia_config" (
  "id" boolean NOT NULL,
  "version" bigint NOT NULL,
  "justificados" boolean NOT NULL
);

CREATE TABLE "privado"."competencia_cortes" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "nombre" text NOT NULL,
  "desde" date NOT NULL,
  "hasta" date NOT NULL,
  "resultados" jsonb NOT NULL,
  "auth_id" uuid NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "detalle" jsonb,
  "publicado_hasta" timestamp with time zone
);

CREATE TABLE "privado"."competencia_criterios" (
  "id" uuid NOT NULL,
  "nombre" text NOT NULL,
  "fuente" text NOT NULL,
  "valor" integer NOT NULL,
  "activo" boolean NOT NULL,
  "solo_conquistadores" boolean NOT NULL
);

CREATE TABLE "privado"."competencia_extras" (
  "id" uuid NOT NULL,
  "reunion" uuid NOT NULL,
  "id_usuario" uuid,
  "id_unidad" uuid,
  "nombre" text,
  "unidad" text NOT NULL,
  "puntos" integer NOT NULL,
  "motivo" text NOT NULL
);

CREATE TABLE "privado"."competencia_finales" (
  "id_ciclo" uuid NOT NULL,
  "desde" date NOT NULL,
  "hasta" date NOT NULL,
  "detalle" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."competencia_hojas" (
  "reunion" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "criterios" jsonb NOT NULL,
  "justificados" boolean NOT NULL,
  "version" bigint NOT NULL,
  "cerrado" boolean NOT NULL,
  "cerrado_en" timestamp with time zone,
  "unidades_guardadas" text[] NOT NULL,
  "periodo_id" uuid NOT NULL
);

CREATE TABLE "privado"."competencia_marcas" (
  "reunion" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_unidad" uuid,
  "nombre" text NOT NULL,
  "unidad" text NOT NULL,
  "cumplidos" uuid[] NOT NULL,
  "automaticos_corte" uuid[],
  "rol" text
);

CREATE TABLE "privado"."competencia_operaciones" (
  "id" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "fecha" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."competencia_periodos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "nombre" text NOT NULL,
  "desde" date NOT NULL,
  "hasta" date NOT NULL,
  "corte" uuid,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."competencia_reaperturas" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "datos" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."convocados" (
  "reunion" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_unidad" uuid,
  "unidad" text NOT NULL,
  "estado" text NOT NULL,
  "motivo" text,
  "exento_asistencia" boolean NOT NULL
);

CREATE TABLE "privado"."cuentas_bloqueadas" (
  "id_usuario" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "vinculado_en" timestamp with time zone NOT NULL,
  "bloqueado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."cuentas_miembros" (
  "id_usuario" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "vinculado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."cuota_aplicaciones" (
  "ingreso" uuid NOT NULL,
  "periodo" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "importe" integer NOT NULL
);

CREATE TABLE "privado"."cuota_cargos" (
  "periodo" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_unidad" uuid,
  "importe" integer NOT NULL,
  "cerrado" boolean NOT NULL
);

CREATE TABLE "privado"."cuota_cuentas" (
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "version" bigint NOT NULL
);

CREATE TABLE "privado"."cuota_epoca" (
  "unica" boolean NOT NULL,
  "token" uuid NOT NULL,
  "exigir" boolean NOT NULL
);

CREATE TABLE "privado"."cuota_ingresos" (
  "id" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "importe" integer NOT NULL,
  "fecha" date NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "auth_id" uuid,
  "anulado" boolean NOT NULL,
  "nota" text NOT NULL,
  "legado" boolean NOT NULL
);

CREATE TABLE "privado"."cuota_operaciones" (
  "id" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "resultado" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."cuota_periodos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "importe" integer NOT NULL,
  "legado" boolean NOT NULL,
  "cancelado" boolean NOT NULL,
  "gestionado_calendario" boolean NOT NULL,
  "actividad" uuid,
  "nombre" text NOT NULL,
  "hora" time without time zone NOT NULL
);

CREATE TABLE "privado"."directiva_publica" (
  "id_usuario" uuid NOT NULL,
  "cargo" character varying(80) NOT NULL,
  "telefono" character varying(20) NOT NULL,
  "foto_path" text,
  "visible" boolean NOT NULL,
  "orden" integer,
  "telefono_decidido" boolean NOT NULL
);

CREATE TABLE "privado"."especialidad_alumnos" (
  "id_curso" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "completo" boolean NOT NULL
);

CREATE TABLE "privado"."especialidad_cursos" (
  "id" uuid NOT NULL,
  "id_especialidad" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "id_instructor" uuid NOT NULL,
  "inicio" date NOT NULL,
  "estado" text NOT NULL,
  "nota" text,
  "version" bigint NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "resuelto_en" timestamp with time zone,
  "resuelto_por" uuid
);

CREATE TABLE "privado"."especialidad_materiales" (
  "id" uuid NOT NULL,
  "id_especialidad" uuid NOT NULL,
  "titulo" character varying(120) NOT NULL,
  "audiencia" text NOT NULL,
  "enlace" character varying(500) NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "creado_por" uuid
);

CREATE TABLE "privado"."especialidades_historial" (
  "id" uuid NOT NULL,
  "fecha" timestamp with time zone NOT NULL,
  "autor" uuid,
  "accion" text NOT NULL,
  "id_especialidad" uuid NOT NULL,
  "id_usuario" uuid,
  "datos" jsonb NOT NULL
);

CREATE TABLE "privado"."historial_asistencias" (
  "id_evento" uuid NOT NULL,
  "id_asistencia" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "estado_anterior" text,
  "estado_nuevo" text NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."historial_calendario" (
  "id" uuid NOT NULL,
  "auth_id" uuid,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."historial_organizacion" (
  "id" uuid NOT NULL,
  "auth_id" uuid,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "fecha" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."historial_perfiles" (
  "id_evento" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "accion" text NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."historial_vinculaciones" (
  "id_evento" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "auth_id" uuid NOT NULL,
  "accion" text NOT NULL,
  "ejecutado_por" text NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."hojas_salud" (
  "id" uuid NOT NULL,
  "generada_por" uuid,
  "generada_en" timestamp with time zone NOT NULL,
  "actividad" text,
  "cuantos" integer NOT NULL
);

CREATE TABLE "privado"."inscripcion_tramos" (
  "id" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "desde" date NOT NULL,
  "hasta" date
);

CREATE TABLE "privado"."inscripciones" (
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "id_unidad" uuid,
  "id_clase" uuid,
  "rol" text NOT NULL,
  "activo" boolean NOT NULL,
  "nombre_unidad" text,
  "nombre_clase" text,
  "fecha_incorporacion" date NOT NULL,
  "fecha_baja" date
);

CREATE TABLE "privado"."invitaciones_cuenta" (
  "id_usuario" uuid NOT NULL,
  "correo" text NOT NULL,
  "estado" text NOT NULL,
  "auth_id" uuid,
  "actualizado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."migraciones" (
  "version" text NOT NULL,
  "aplicada_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."pagina_bitacora" (
  "id" uuid NOT NULL,
  "autor" uuid,
  "accion" text NOT NULL,
  "afectado" uuid,
  "datos" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."resultados_lecturas" (
  "publicacion" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "aviso_visto" timestamp with time zone,
  "notificacion_leida" timestamp with time zone
);

CREATE TABLE "privado"."resultados_publicaciones" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "nombre" text NOT NULL,
  "desde" date NOT NULL,
  "hasta" date NOT NULL,
  "anual" boolean NOT NULL,
  "corte" uuid,
  "creado_en" timestamp with time zone NOT NULL,
  "publicado_hasta" timestamp with time zone,
  "retirado_en" timestamp with time zone,
  "ganadores" jsonb NOT NULL
);

CREATE TABLE "privado"."reto_avances" (
  "id" uuid NOT NULL,
  "operacion" uuid NOT NULL,
  "reto" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "fecha" date NOT NULL,
  "cantidad" integer NOT NULL,
  "anotado_por" uuid,
  "anotado_en" timestamp with time zone NOT NULL,
  "quitado_por" uuid,
  "quitado_en" timestamp with time zone
);

CREATE TABLE "privado"."retos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "nombre" text NOT NULL,
  "desde" date NOT NULL,
  "hasta" date NOT NULL,
  "tipo" text NOT NULL,
  "fuente" text NOT NULL,
  "medida" text NOT NULL,
  "meta" integer NOT NULL,
  "premio_puntos" integer,
  "premio_texto" text,
  "version" bigint NOT NULL,
  "eliminado" boolean NOT NULL,
  "creado_por" uuid,
  "creado_en" timestamp with time zone NOT NULL,
  "terminado_en" timestamp with time zone,
  "terminado_por" uuid,
  "filas" jsonb,
  "ganadores" uuid[],
  "premio_reunion" uuid
);

CREATE TABLE "privado"."reuniones" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "estado" text NOT NULL,
  "version" bigint NOT NULL,
  "importada" boolean NOT NULL,
  "nombre" text NOT NULL,
  "numero" integer NOT NULL,
  "hora" time without time zone NOT NULL,
  "periodo_cuota" uuid,
  "tipo" text NOT NULL,
  "fecha_fin" date NOT NULL,
  "destinatario_unidad" uuid,
  "destinatario_clase" uuid,
  "eliminado" boolean NOT NULL
);

CREATE TABLE "privado"."solicitudes_envios" (
  "id" uuid NOT NULL,
  "clave" text,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."solicitudes_sal" (
  "dia" date NOT NULL,
  "sal" text NOT NULL
);

CREATE TABLE "privado"."tesoreria_aplicaciones" (
  "pago" uuid NOT NULL,
  "cobro" uuid,
  "encargo" uuid,
  "importe" integer NOT NULL
);

CREATE TABLE "privado"."tesoreria_bitacora" (
  "id" uuid NOT NULL,
  "autor" uuid,
  "accion" text NOT NULL,
  "datos" jsonb NOT NULL,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."tesoreria_cargos" (
  "cobro" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "importe" integer NOT NULL,
  "motivo" text
);

CREATE TABLE "privado"."tesoreria_cobros" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "nombre" text NOT NULL,
  "importe" integer NOT NULL,
  "limite" date NOT NULL,
  "version" bigint NOT NULL,
  "eliminado" boolean NOT NULL,
  "creado_por" uuid,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."tesoreria_compras" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "importe" integer NOT NULL,
  "anotado_por" uuid,
  "anotado_en" timestamp with time zone NOT NULL,
  "deshecho_por" uuid,
  "deshecho_en" timestamp with time zone
);

CREATE TABLE "privado"."tesoreria_encargos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "estado" text NOT NULL,
  "compra" uuid,
  "version" bigint NOT NULL,
  "eliminado" boolean NOT NULL,
  "creado_por" uuid,
  "creado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."tesoreria_gastos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "concepto" text NOT NULL,
  "importe" integer NOT NULL,
  "fecha" date NOT NULL,
  "cobro" uuid,
  "area" text,
  "version" bigint NOT NULL,
  "eliminado" boolean NOT NULL,
  "anotado_por" uuid,
  "anotado_en" timestamp with time zone NOT NULL
);

CREATE TABLE "privado"."tesoreria_pagos" (
  "id" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "fecha" date NOT NULL,
  "forma" text NOT NULL,
  "referencia" text,
  "corrige" uuid,
  "anotado_por" uuid,
  "anotado_en" timestamp with time zone NOT NULL,
  "anulado_por" uuid,
  "anulado_en" timestamp with time zone
);

CREATE TABLE "privado"."tesoreria_parches" (
  "id" uuid NOT NULL,
  "nombre" text NOT NULL,
  "precio" integer NOT NULL,
  "activo" boolean NOT NULL
);

CREATE TABLE "privado"."tesoreria_piezas" (
  "encargo" uuid NOT NULL,
  "parche" uuid NOT NULL,
  "cantidad" integer NOT NULL,
  "precio" integer NOT NULL
);

CREATE TABLE "privado"."turnos" (
  "id_ciclo" uuid NOT NULL,
  "posicion" integer NOT NULL,
  "toca" uuid NOT NULL,
  "id_unidad" uuid NOT NULL,
  "id_reunion" uuid
);

CREATE TABLE "privado"."turnos_orden" (
  "id_unidad" uuid NOT NULL,
  "orden" integer NOT NULL
);

CREATE TABLE "privado"."unidades_revisadas" (
  "reunion" uuid NOT NULL,
  "clave" text NOT NULL,
  "nombre" text NOT NULL,
  "revisada" boolean NOT NULL
);

CREATE TABLE "privado"."usuarios_contacto" (
  "id_usuario" uuid NOT NULL,
  "celular" character varying(20),
  "contacto_emergencia" character varying(255),
  "nombre_tutor" character varying(150),
  "celular_tutor" character varying(20),
  "correo_personal" text,
  "fecha_nacimiento" date,
  "emergencia_parentesco" character varying(60),
  "emergencia_telefono" character varying(20),
  "telefono_casa" character varying(20),
  "domicilio_calle" character varying(200),
  "domicilio_ciudad" character varying(100),
  "domicilio_estado" character varying(60),
  "domicilio_cp" character varying(5),
  "bautizado" boolean,
  "iglesia" character varying(150)
);

CREATE TABLE "privado"."usuarios_salud" (
  "id_usuario" uuid NOT NULL,
  "tipo_sangre" character varying(5),
  "alergias" text,
  "padecimientos" text,
  "medicamentos" text,
  "version" bigint NOT NULL,
  "actualizado_en" timestamp with time zone,
  "actualizado_por" uuid,
  "seguro" character varying(60),
  "alergia_medicamentos" text,
  "historial" text[],
  "historial_otro" character varying(200),
  "origen" text,
  "aceptada_en" timestamp with time zone
);

CREATE TABLE "public"."asistencias" (
  "id_asistencia" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha" date NOT NULL,
  "estado" character varying(15) NOT NULL,
  "version" bigint NOT NULL,
  "id_reunion" uuid NOT NULL
);

CREATE TABLE "public"."ciclos" (
  "id_ciclo" uuid NOT NULL,
  "anio" integer NOT NULL,
  "es_activo" boolean NOT NULL
);

CREATE TABLE "public"."clases" (
  "id_clase" uuid NOT NULL,
  "nombre" character varying(100) NOT NULL,
  "color_distintivo" character varying(50),
  "url_foto" character varying(500),
  "es_activa" boolean NOT NULL,
  "version" bigint NOT NULL
);

CREATE TABLE "public"."conquistador_especialidades" (
  "id_usuario" uuid NOT NULL,
  "id_especialidad" uuid NOT NULL,
  "fecha_obtencion" date NOT NULL,
  "instructor" character varying(150),
  "otorgada_por" uuid,
  "otorgada_en" timestamp with time zone
);

CREATE TABLE "public"."cuotas" (
  "id_cuota" uuid NOT NULL,
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid NOT NULL,
  "fecha_semana" date NOT NULL,
  "monto_pagado" integer NOT NULL
);

CREATE TABLE "public"."especialidades" (
  "id_especialidad" uuid NOT NULL,
  "nombre" character varying(100) NOT NULL,
  "url_imagen" character varying(500),
  "categoria" character varying(60),
  "es_activa" boolean NOT NULL,
  "version" bigint NOT NULL
);

CREATE TABLE "public"."solicitudes_ingreso" (
  "id" uuid NOT NULL,
  "nombre_tutor" character varying(150) NOT NULL,
  "nombre_menor" character varying(200) NOT NULL,
  "edad" smallint,
  "telefono" character varying(20) NOT NULL,
  "correo" character varying(254),
  "mensaje" character varying(2000) NOT NULL,
  "sitio_web" text NOT NULL,
  "estado" text NOT NULL,
  "creado_en" timestamp with time zone NOT NULL,
  "resuelto_en" timestamp with time zone,
  "resuelto_por" uuid,
  "id_usuario" uuid,
  "privacidad_aceptada" boolean,
  "privacidad_version" text,
  "privacidad_aceptada_en" timestamp with time zone,
  "fecha_nacimiento" date,
  "telefono_personal" character varying(20),
  "parentesco" character varying(40),
  "telefono_casa" character varying(20),
  "domicilio_calle" character varying(200),
  "domicilio_ciudad" character varying(100),
  "domicilio_estado" character varying(60),
  "domicilio_cp" character varying(5),
  "bautizado" boolean,
  "iglesia" character varying(150),
  "clase" character varying(30),
  "ficha" jsonb
);

CREATE TABLE "public"."unidades" (
  "id_unidad" uuid NOT NULL,
  "nombre" character varying(100) NOT NULL,
  "lema" character varying(255),
  "porra" text,
  "url_foto" character varying(500),
  "id_ciclo" uuid NOT NULL,
  "es_activa" boolean NOT NULL,
  "version" bigint NOT NULL,
  "foto_path" text
);

CREATE TABLE "public"."usuarios" (
  "id_usuario" uuid NOT NULL,
  "id_ciclo" uuid,
  "id_unidad" uuid,
  "id_clase" uuid,
  "rol" character varying(20) NOT NULL,
  "nombres" character varying(100) NOT NULL,
  "apellido" character varying(100) NOT NULL,
  "url_foto" character varying(500),
  "es_activo" boolean NOT NULL,
  "version_perfil" bigint NOT NULL,
  "foto_path" text
);

-- Funciones finales: conserva SECURITY DEFINER, search_path y firma exactos.

CREATE OR REPLACE FUNCTION privado.acceso_expediente(p_usuario uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT CASE WHEN privado.es_directiva() THEN 'directiva' ELSE (
  SELECT a.rol::text FROM public.usuarios a JOIN privado.inscripciones ia ON ia.id_usuario=a.id_usuario
  JOIN public.ciclos c ON c.id_ciclo=ia.id_ciclo AND c.es_activo
  JOIN privado.inscripciones ib ON ib.id_ciclo=c.id_ciclo AND ib.id_usuario=p_usuario
  JOIN public.usuarios objetivo ON objetivo.id_usuario=ib.id_usuario AND objetivo.es_activo
  WHERE a.id_usuario=privado.mi_id() AND a.es_activo AND ia.activo AND ib.activo AND ia.rol=a.rol
  AND ia.fecha_incorporacion<=CURRENT_DATE AND ib.fecha_incorporacion<=CURRENT_DATE
  AND ((a.rol='capitan' AND ia.id_unidad=ib.id_unidad)
   OR (a.rol='consejero' AND ib.rol IN ('conquistador','capitan','subcapitan') AND (ia.id_unidad=ib.id_unidad OR ia.id_clase=ib.id_clase)))
  LIMIT 1) END;
$function$;

CREATE OR REPLACE FUNCTION privado.actividad_cobro(p_actividad uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.reuniones%ROWTYPE; p privado.cuota_periodos%ROWTYPE; u RECORD; BEGIN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_actividad;
 IF r.id IS NULL OR r.tipo<>'regular' OR r.eliminado THEN RAISE EXCEPTION 'Actividad no apta para cobro.' USING ERRCODE='22023'; END IF;
 SELECT * INTO p FROM privado.cuota_periodos WHERE id=r.periodo_cuota;
 IF p.id IS NULL THEN SELECT * INTO p FROM privado.cuota_periodos WHERE actividad=r.id; END IF;
 IF p.id IS NULL THEN
 INSERT INTO privado.cuota_periodos(id_ciclo,fecha,actividad,nombre,hora,gestionado_calendario)
 VALUES(r.id_ciclo,r.fecha,r.id,r.nombre,r.hora,true) RETURNING * INTO p;
 INSERT INTO privado.cuota_cargos(periodo,id_usuario,id_unidad,importe)
 SELECT p.id,c.id_usuario,c.id_unidad,1000 FROM privado.convocados_asistencia c
 JOIN public.usuarios miembro USING(id_usuario) WHERE c.reunion=r.id AND miembro.rol IN ('conquistador','capitan','subcapitan');
 END IF;
 IF p.actividad=r.id THEN
 UPDATE privado.cuota_periodos SET fecha=r.fecha,nombre=r.nombre,hora=r.hora WHERE id=p.id;
 ELSIF p.fecha<>r.fecha THEN
 RAISE EXCEPTION 'Este cobro antiguo se comparte. Desactívalo antes de mover la actividad.' USING ERRCODE='22023';
 END IF;
 IF p.cancelado THEN UPDATE privado.cuota_cargos SET cerrado=false WHERE periodo=p.id; END IF;
 UPDATE privado.cuota_periodos SET cancelado=false WHERE id=p.id;
 FOR u IN SELECT id_usuario FROM privado.cuota_cargos WHERE periodo=p.id LOOP
 INSERT INTO privado.cuota_cuentas(id_usuario,id_ciclo) VALUES(u.id_usuario,r.id_ciclo) ON CONFLICT DO NOTHING;
 UPDATE privado.cuota_cuentas SET version=version+1 WHERE id_usuario=u.id_usuario AND id_ciclo=r.id_ciclo;
 END LOOP;
 RETURN p.id;
END $function$;

CREATE OR REPLACE FUNCTION privado.actividad_fecha_fin()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ BEGIN
 IF NEW.fecha_fin IS NULL THEN NEW.fecha_fin:=NEW.fecha; END IF; RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.alumnos_clase(p_clase uuid)
 RETURNS TABLE(id_usuario uuid, id_unidad uuid, id_ciclo uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT i.id_usuario,i.id_unidad,i.id_ciclo FROM privado.inscripciones i JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo JOIN public.usuarios u ON u.id_usuario=i.id_usuario
 WHERE i.id_clase=p_clase AND i.activo AND u.es_activo AND i.rol IN ('conquistador','capitan','subcapitan');
$function$;

CREATE OR REPLACE FUNCTION privado.asignar_periodo_hoja()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 SELECT id INTO NEW.periodo_id FROM privado.competencia_periodos WHERE id_ciclo=NEW.id_ciclo AND NEW.fecha BETWEEN desde AND hasta;
 IF NEW.periodo_id IS NULL THEN RAISE EXCEPTION 'Crea un periodo en Administración que incluya la fecha de la reunión.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.asistencia_publicada(p_usuario uuid, p_ciclo uuid, p_fecha date)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM privado.reuniones r
    WHERE r.id_ciclo = p_ciclo
      AND r.fecha = p_fecha
      AND r.estado = 'cerrada'
      AND privado.ver_convocado(r.id, p_usuario)
  );
$function$;

CREATE OR REPLACE FUNCTION privado.avisar(p_clave text, p_tipo text, p_titulo text, p_texto text, p_ruta text, p_referencia uuid, p_caduca timestamp with time zone, p_usuarios uuid[], p_espera interval DEFAULT '00:00:00'::interval, p_campana boolean DEFAULT true)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_id uuid;autor uuid:=privado.mi_id(); BEGIN
 IF p_caduca<=now() THEN RETURN;END IF;
 INSERT INTO privado.avisos(clave,tipo,titulo,texto,ruta,referencia,caduca,enviar_desde,en_campana)
 VALUES(p_clave,p_tipo,left(p_titulo,160),left(p_texto,200),p_ruta,p_referencia,p_caduca,now()+p_espera,p_campana) ON CONFLICT(clave) DO NOTHING RETURNING id INTO v_id;
 IF v_id IS NULL THEN RETURN;END IF;
 INSERT INTO privado.avisos_destinos(aviso,id_usuario) SELECT v_id,u.id_usuario FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.id_usuario=ANY(p_usuarios) AND u.es_activo AND u.id_usuario IS DISTINCT FROM autor;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_al_cambiar_reunion()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE cancela boolean:=NEW.estado='anulada' AND OLD.estado<>'anulada';avisada boolean;titulo text; BEGIN
 BEGIN
  IF NOT cancela AND (NEW.estado='anulada' OR NEW.eliminado OR (NEW.fecha,NEW.hora)=(OLD.fecha,OLD.hora)) THEN RETURN NULL;END IF;
  IF NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=NEW.id_ciclo AND es_activo) THEN RETURN NULL;END IF;
  avisada:=EXISTS(SELECT 1 FROM privado.avisos WHERE referencia=NEW.id AND enviar_desde<=now());
  DELETE FROM privado.avisos WHERE referencia=NEW.id; -- Lo anterior ya no es cierto.
  IF cancela THEN
   -- Eliminar es corregir un error de captura: solo se avisa si ya se había anunciado algo.
   IF NEW.eliminado AND NOT avisada THEN RETURN NULL;END IF;
   titulo:=CASE NEW.tipo WHEN 'evento' THEN 'Evento cancelado' WHEN 'practica' THEN 'Práctica cancelada' ELSE 'Reunión cancelada' END;
   PERFORM privado.avisar('cancela:'||NEW.id,'reuniones',titulo,NEW.nombre||', '||privado.avisos_fecha(OLD.fecha),'calendario/'||OLD.fecha,NEW.id,
    privado.avisos_momento(OLD.fecha,OLD.hora),privado.avisos_convocados(NEW.tipo,NEW.destinatario_unidad,NEW.destinatario_clase),'5 minutes');
  ELSE
   PERFORM privado.avisar('cambio:'||NEW.id||':'||NEW.version,'reuniones',CASE WHEN NEW.fecha<>OLD.fecha THEN 'Cambió de fecha: ' ELSE 'Cambió de hora: ' END||NEW.nombre,
    privado.avisos_fecha(NEW.fecha)||', '||to_char(NEW.hora,'HH24:MI'),'calendario/'||NEW.fecha,NEW.id,
    privado.avisos_momento(NEW.fecha,NEW.hora),privado.avisos_convocados(NEW.tipo,NEW.destinatario_unidad,NEW.destinatario_clase),'5 minutes');
  END IF;
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de reunión: %',SQLERRM;END;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_al_crear_reto()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('reto:'||NEW.id,'resultados','Nuevo reto',NEW.nombre||', hasta el '||privado.avisos_fecha(NEW.hasta),'competencia/retos',NEW.id,
   privado.avisos_momento(NEW.hasta,'23:59'),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo),'5 minutes');
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de reto: %',SQLERRM;END;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_al_dejar_tarea()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 BEGIN
  IF TG_OP='DELETE' THEN DELETE FROM privado.avisos WHERE referencia=OLD.id;RETURN NULL;END IF;
  PERFORM privado.avisar('tarea:'||NEW.id,'tareas','Nueva tarea de '||(SELECT nombre FROM public.clases WHERE id_clase=NEW.id_clase),'Para el '||privado.avisos_fecha(NEW.entrega),'clases/'||NEW.id_clase||'/tareas',NEW.id,
   privado.avisos_momento(NEW.entrega,'23:59'),(SELECT array_agg(id_usuario) FROM privado.alumnos_clase(NEW.id_clase)),'5 minutes');
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de tarea: %',SQLERRM;END;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_al_publicar()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('resultados:'||NEW.id,'resultados','Resultados: '||NEW.nombre,'Ya puedes verlos en Competencia','competencia/resultados',NEW.id,
   coalesce(NEW.publicado_hasta,now()+interval '3 days'),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo),'5 minutes',false);
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de resultados: %',SQLERRM;END;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_al_solicitar()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 BEGIN
  IF TG_OP='UPDATE' THEN DELETE FROM privado.avisos WHERE referencia=NEW.id;RETURN NULL;END IF;
  PERFORM privado.avisar('solicitud:'||NEW.id,'solicitudes','Nueva solicitud de ingreso','Revísala en Administración','administracion/solicitudes',NEW.id,
   now()+interval '30 days',(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo AND rol='directiva'));
 EXCEPTION WHEN OTHERS THEN RAISE WARNING 'Aviso de solicitud: %',SQLERRM;END;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_convocados(p_tipo text, p_unidad uuid, p_clase uuid)
 RETURNS uuid[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(array_agg(id_usuario),'{}') FROM public.usuarios WHERE es_activo AND (p_tipo<>'parcial' OR id_unidad=p_unidad OR id_clase=p_clase) $function$;

CREATE OR REPLACE FUNCTION privado.avisos_fecha(p date)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT (ARRAY['domingo','lunes','martes','miércoles','jueves','viernes','sábado'])[extract(dow FROM p)::int+1]||' '||extract(day FROM p)::int||' de '||
 (ARRAY['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'])[extract(month FROM p)::int] $function$;

CREATE OR REPLACE FUNCTION privado.avisos_momento(p_fecha date, p_hora time without time zone)
 RETURNS timestamp with time zone
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 SELECT (p_fecha+p_hora) AT TIME ZONE 'America/Mexico_City' $function$;

CREATE OR REPLACE FUNCTION privado.avisos_preparar()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;r record; BEGIN
 DELETE FROM privado.avisos WHERE caduca<now()-interval '30 days';
 FOR r IN SELECT m.* FROM privado.reuniones m JOIN public.ciclos c USING(id_ciclo) WHERE c.es_activo AND m.fecha=hoy+1 AND m.estado<>'anulada' AND NOT m.eliminado ORDER BY m.hora LOOP
  PERFORM privado.avisar('manana:'||r.id||':'||r.fecha,'reuniones',CASE r.tipo WHEN 'evento' THEN 'Mañana: '||r.nombre WHEN 'practica' THEN 'Mañana hay práctica' ELSE 'Mañana hay reunión' END,
   CASE WHEN r.tipo='evento' THEN to_char(r.hora,'HH24:MI') ELSE r.nombre||', '||to_char(r.hora,'HH24:MI') END,'calendario/'||r.fecha,r.id,privado.avisos_momento(hoy,'21:00'),privado.avisos_convocados(r.tipo,r.destinatario_unidad,r.destinatario_clase));
 END LOOP;
 FOR r IN SELECT m.id,m.fecha,m.hora,t.id_unidad FROM privado.turnos t JOIN privado.reuniones m ON m.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=m.id_ciclo
  WHERE c.es_activo AND m.tipo='regular' AND m.estado<>'anulada' AND NOT m.eliminado AND m.fecha BETWEEN hoy+1 AND hoy+7 LOOP
  PERFORM privado.avisar('turno:'||r.id||':'||r.fecha||':'||r.id_unidad,'turnos','Tu unidad dirige el programa',privado.avisos_fecha(r.fecha)||', '||to_char(r.hora,'HH24:MI'),'calendario/turnos',r.id,
   privado.avisos_momento(r.fecha,r.hora),(SELECT array_agg(id_usuario) FROM public.usuarios WHERE es_activo AND id_unidad=r.id_unidad),'0',false);
 END LOOP;
END $function$;

CREATE OR REPLACE FUNCTION privado.avisos_tomar_056(p_llave uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s privado.avisos_servidor%ROWTYPE;ahora timestamp:=now() AT TIME ZONE 'America/Mexico_City';lista jsonb; BEGIN
 SELECT * INTO s FROM privado.avisos_servidor WHERE llave=p_llave;
 IF NOT FOUND THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 IF s.privada IS NULL THEN RETURN jsonb_build_object('llaves',NULL,'envios','[]'::jsonb);END IF;
 -- De 9 de la noche a 8 de la mañana no se molesta a nadie.
 IF extract(hour FROM ahora) NOT BETWEEN 8 AND 20 THEN RETURN jsonb_build_object('llaves',NULL,'envios','[]'::jsonb,'pausa',true);END IF;
 PERFORM pg_advisory_xact_lock(728456);PERFORM privado.avisos_preparar();
 WITH pendientes AS (
  SELECT a.id aviso,v.id dispositivo FROM privado.avisos a JOIN privado.avisos_destinos d ON d.aviso=a.id JOIN privado.avisos_dispositivos v ON v.id_usuario=d.id_usuario
  JOIN public.usuarios u ON u.id_usuario=d.id_usuario LEFT JOIN privado.avisos_preferencias p ON p.id_usuario=d.id_usuario LEFT JOIN privado.avisos_envios e ON e.aviso=a.id AND e.dispositivo=v.id
  WHERE now()>=a.enviar_desde AND a.caduca>now() AND a.creado_en>=v.creado_en AND d.leido_en IS NULL AND u.es_activo AND NOT a.tipo=ANY(coalesce(p.apagados,'{}'))
  AND (a.tipo<>'solicitudes' OR u.rol='directiva') AND (e.aviso IS NULL OR e.enviado_en IS NULL AND e.intentos<3 AND e.tomado_en<now()-interval '10 minutes')
  ORDER BY a.creado_en,v.id LIMIT 200),
 tomados AS (INSERT INTO privado.avisos_envios(aviso,dispositivo) SELECT aviso,dispositivo FROM pendientes ON CONFLICT(aviso,dispositivo) DO UPDATE SET intentos=avisos_envios.intentos+1,tomado_en=now() RETURNING aviso,dispositivo)
 SELECT coalesce(jsonb_agg(jsonb_build_object('aviso',a.id,'dispositivo',v.id,'direccion',v.direccion,'p256dh',v.p256dh,'auth',v.auth,'vence',greatest(60,least(86400,extract(epoch FROM a.caduca-now())::int)),
  'mensaje',jsonb_build_object('id',a.id,'titulo',a.titulo,'texto',a.texto,'ruta',a.ruta))),'[]'::jsonb) INTO lista FROM tomados t JOIN privado.avisos a ON a.id=t.aviso JOIN privado.avisos_dispositivos v ON v.id=t.dispositivo;
 RETURN jsonb_build_object('llaves',jsonb_build_object('publica',s.publica,'privada',s.privada),'envios',lista);
END $function$;

CREATE OR REPLACE FUNCTION privado.bloquear_alta_reuniones()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.calendario_liberar_cobro(p_periodo uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ DECLARE p privado.cuota_periodos%ROWTYPE; BEGIN
 IF p_periodo IS NULL THEN RETURN; END IF;
 SELECT * INTO p FROM privado.cuota_periodos WHERE id=p_periodo;
 IF p.cancelado OR NOT p.gestionado_calendario OR EXISTS(
 SELECT 1 FROM privado.reuniones WHERE periodo_cuota=p.id AND estado<>'anulada') THEN RETURN; END IF;
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'liberar_cobro',jsonb_build_object('periodo',p.id,'fecha',p.fecha,
 'aplicaciones',coalesce((SELECT jsonb_agg(to_jsonb(a)) FROM privado.cuota_aplicaciones a WHERE a.periodo=p.id),'[]'::jsonb)));
 DELETE FROM privado.cuota_aplicaciones WHERE periodo=p.id;
 UPDATE privado.cuota_periodos SET cancelado=true WHERE id=p.id;
 UPDATE privado.cuota_cuentas c SET version=version+1 WHERE c.id_ciclo=p.id_ciclo
 AND EXISTS(SELECT 1 FROM privado.cuota_cargos g WHERE g.periodo=p.id AND g.id_usuario=c.id_usuario);
END $function$;

CREATE OR REPLACE FUNCTION privado.capitan_cobrar(p_operacion uuid, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; a privado.competencia_operaciones%ROWTYPE; x jsonb; v_usuario uuid; falta int; v_motivo text; general text; cancelada boolean;
 hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 SELECT * INTO a FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
  IF a.auth_id IS DISTINCT FROM auth.uid() OR a.accion<>'capitan_cobrar' OR a.datos<>p_datos THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 IF p_operacion IS NULL OR (p_datos->>'epoca')::uuid IS DISTINCT FROM (SELECT token FROM privado.cuota_epoca) THEN RAISE EXCEPTION 'Los datos se reiniciaron. Descarta este cobro anterior.' USING ERRCODE='40001';END IF;
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
 SELECT * INTO r FROM privado.reuniones WHERE id=(p_datos->>'reunion')::uuid;
 IF u.rol IS DISTINCT FROM 'capitan' OR u.id_unidad IS NULL OR r.id IS NULL OR r.id_ciclo IS DISTINCT FROM u.id_ciclo
  OR NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=r.id_ciclo AND es_activo) THEN RAISE EXCEPTION 'Sin permiso para esta reunión.' USING ERRCODE='42501';END IF;
 IF jsonb_typeof(p_datos->'pagos') IS DISTINCT FROM 'array' OR jsonb_array_length(p_datos->'pagos')=0 THEN RAISE EXCEPTION 'Marca a quién le cobraste.' USING ERRCODE='22023';END IF;
 cancelada:=r.eliminado OR r.estado='anulada';
 general:=CASE WHEN cancelada THEN 'reunion_cancelada'
  WHEN hoy NOT BETWEEN r.fecha AND r.fecha+3 THEN 'fuera_plazo'
  WHEN EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=r.id_ciclo AND r.fecha BETWEEN p.desde AND p.hasta AND p.corte IS NOT NULL) OR EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=r.id_ciclo) THEN 'periodo_cerrado'
  WHEN EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=r.id AND cerrado) THEN 'reunion_cerrada' END;
 FOR x IN SELECT value FROM jsonb_array_elements(p_datos->'pagos') LOOP
  v_usuario:=(x->>'id_usuario')::uuid;
  IF (x->>'importe')::int IS DISTINCT FROM 1000 OR NOT EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=r.id AND c.id_usuario=v_usuario AND c.id_unidad=u.id_unidad) THEN RAISE EXCEPTION 'Cobro inválido.' USING ERRCODE='42501';END IF;
  falta:=privado.cuota_pendiente(r.periodo_cuota,v_usuario);
  -- Alguien más ya registró esta cuota: es el mismo dinero y no se cobra dos veces.
  CONTINUE WHEN NOT cancelada AND falta<=0;
  v_motivo:=coalesce(general,CASE
   WHEN falta IS NULL OR NOT EXISTS(SELECT 1 FROM public.usuarios m JOIN privado.cuota_cargos c ON c.id_usuario=m.id_usuario AND c.periodo=r.periodo_cuota
    WHERE m.id_usuario=v_usuario AND m.es_activo AND m.id_ciclo=r.id_ciclo AND m.id_unidad=u.id_unidad AND c.id_unidad=u.id_unidad) THEN 'integrante'
   WHEN falta<>1000 THEN 'abono_previo'
   WHEN EXISTS(SELECT 1 FROM privado.cuota_cargos WHERE periodo=r.periodo_cuota AND id_usuario=v_usuario AND cerrado) THEN 'reunion_cerrada' END);
  IF v_motivo IS NULL THEN
   PERFORM public.cuotas_operar(gen_random_uuid(),'pago',jsonb_build_object('id_usuario',v_usuario,'importe',1000,'version',privado.cuota_version(v_usuario,r.id_ciclo),'id_ciclo',r.id_ciclo,'epoca',p_datos->'epoca','periodos',jsonb_build_array(r.periodo_cuota),'fecha',r.fecha));
  ELSE
   INSERT INTO privado.cobros_revision(operacion,reunion,id_usuario,importe,motivo,auth_id) VALUES(p_operacion,r.id,v_usuario,1000,v_motivo,auth.uid()) ON CONFLICT DO NOTHING;
  END IF;
 END LOOP;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),'capitan_cobrar',p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_asistencia(p_reunion uuid, p_usuario uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT CASE WHEN r.estado='cerrada' OR coalesce(g.revisada,false) THEN c.estado ELSE NULL END
 FROM privado.convocados_asistencia c JOIN privado.reuniones r ON r.id=c.reunion
 LEFT JOIN privado.unidades_revisadas g ON g.reunion=c.reunion AND g.clave=coalesce(c.id_unidad::text,'sin-unidad')
 WHERE c.reunion=p_reunion AND c.id_usuario=p_usuario;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_auto(p_reunion uuid, p_usuario uuid, p_fuente text, p_justificados boolean)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT CASE p_fuente WHEN 'asistencia' THEN EXISTS(
  SELECT 1 FROM privado.reuniones r JOIN privado.convocados_asistencia c ON c.reunion=r.id
  WHERE r.id=p_reunion AND privado.competencia_asistencia(r.id,p_usuario) IS NOT NULL AND c.id_usuario=p_usuario
  AND (c.estado='asistencia' OR (p_justificados AND c.estado='justificado'))
 ) WHEN 'cuota' THEN EXISTS(
  SELECT 1 FROM privado.reuniones r JOIN privado.cuota_periodos p ON p.id=r.periodo_cuota
  JOIN privado.cuota_cargos c ON c.periodo=p.id
  WHERE r.id=p_reunion AND NOT p.cancelado AND c.id_usuario=p_usuario
  AND coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)>=c.importe
 ) ELSE false END;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_base_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; es_admin BOOLEAN; hoy DATE:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 desde DATE; hasta DATE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; justificados BOOLEAN; captura JSONB; publicado privado.competencia_cortes%ROWTYPE;
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 es_admin:=privado.es_directiva();
 SELECT id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'No hay ciclo activo.' USING ERRCODE='22023'; END IF;
 desde:=coalesce(p_desde,(SELECT max(c.hasta)+1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),greatest(make_date(anio,1,1),least(date_trunc('month',hoy)::date,make_date(anio,12,1))));
 IF p_desde IS NULL AND desde>make_date(anio,12,31) THEN desde:=make_date(anio,1,1); END IF;
 hasta:=coalesce(p_hasta,greatest(desde,least(hoy,make_date(anio,12,31))));
 IF desde<make_date(anio,1,1) OR hasta>make_date(anio,12,31) OR hasta<desde THEN RAISE EXCEPTION 'Selecciona fechas del ciclo actual.' USING ERRCODE='22023'; END IF;
 IF NOT es_admin THEN
  IF p_reunion IS NOT NULL THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO publicado FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND c.publicado_hasta>now() ORDER BY c.creado_en DESC,c.id LIMIT 1;
  RETURN jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',publicado.desde,'hasta',publicado.hasta,'captura',NULL,
   'reuniones','[]'::jsonb,'unidades','[]'::jsonb,'cortes','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,
   'mi_puntaje',public.competencia_perfil(privado.mi_id()),'publicacion',CASE WHEN publicado.id IS NOT NULL THEN jsonb_build_object('nombre',publicado.nombre,'desde',publicado.desde,'hasta',publicado.hasta,'hasta_publicacion',publicado.publicado_hasta) END,
   'resultados',privado.competencia_ranking(ciclo,publicado.desde,publicado.hasta,false),
   'estadisticas',privado.competencia_estadisticas(ciclo,publicado.desde,publicado.hasta,false));
 END IF;
 IF p_reunion IS NOT NULL THEN
  IF NOT es_admin THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion AND id_ciclo=ciclo AND tipo='regular' AND NOT eliminado AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
  SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
  SELECT coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb),
   coalesce(h.justificados,c.justificados) INTO criterios,justificados FROM privado.competencia_config c;
  captura:=jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'version',coalesce(h.version,0),'version_reunion',r.version,
   'version_config',(SELECT version FROM privado.competencia_config),'criterios',criterios,'justificados',justificados,
   'cerrada',EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND r.fecha BETWEEN c.desde AND c.hasta),
   'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,
    'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),'cumplidos',CASE WHEN m.automaticos_corte IS NOT NULL THEN coalesce(m.cumplidos,'{}'::uuid[]) ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k)) END,'automaticos',coalesce(to_jsonb(m.automaticos_corte),(SELECT jsonb_agg(k->>'id') FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',justificados)),'[]'::jsonb),
    'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos cc JOIN privado.cuota_periodos pp ON pp.id=cc.periodo WHERE cc.periodo=r.periodo_cuota AND cc.id_usuario=u.id_usuario AND NOT pp.cancelado)
   ) ORDER BY c.unidad,u.apellido,u.nombres,u.id_usuario) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario)
   LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario WHERE c.reunion=r.id),'[]'::jsonb),
   'extras',coalesce((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.id) FROM privado.competencia_extras e WHERE e.reunion=r.id),'[]'::jsonb));
 END IF;
 RETURN jsonb_build_object('admin',es_admin,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',desde,'hasta',hasta,'captura',captura,
  'version_config',CASE WHEN es_admin THEN (SELECT version FROM privado.competencia_config) END,
  'justificados',CASE WHEN es_admin THEN (SELECT c.justificados FROM privado.competencia_config c) END,
  'criterios',CASE WHEN es_admin THEN (SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k) ELSE '[]'::jsonb END,
  'reuniones',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',rr.id,'nombre',rr.nombre,'fecha',rr.fecha,'hora',rr.hora,'guardada',hh.reunion IS NOT NULL) ORDER BY rr.fecha DESC,rr.hora,rr.numero)
    FROM privado.reuniones rr LEFT JOIN privado.competencia_hojas hh ON hh.reunion=rr.id WHERE rr.id_ciclo=ciclo AND rr.tipo='regular' AND NOT rr.eliminado AND NOT rr.importada AND rr.estado<>'anulada'),'[]'::jsonb) ELSE '[]'::jsonb END,
  'unidades',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id_unidad,'nombre',nombre) ORDER BY nombre) FROM public.unidades WHERE id_ciclo=ciclo AND es_activa),'[]'::jsonb),
  'cortes',CASE WHEN p_seccion='todo' OR p_seccion IN ('resultados','cortes') THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'desde',c.desde,'hasta',c.hasta,'unidades',privado.competencia_ranking(ciclo,c.desde,c.hasta,false)->'unidades') ORDER BY c.hasta DESC) FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),'[]'::jsonb) ELSE '[]'::jsonb END,
  'periodos',CASE WHEN p_seccion='todo' OR p_seccion='cortes' THEN coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.desde DESC) FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo),'[]'::jsonb) ELSE '[]'::jsonb END,
  'estadisticas',CASE WHEN p_seccion='todo' OR p_seccion='estadisticas' THEN privado.competencia_estadisticas(ciclo,desde,hasta,true) ELSE '[]'::jsonb END,
  'estadisticas_consejeros',CASE WHEN p_seccion='todo' OR p_seccion='estadisticas' THEN privado.competencia_estadisticas(ciclo,desde,hasta,true,true) ELSE '[]'::jsonb END,
  'resultados',CASE WHEN p_seccion='todo' OR p_seccion='resultados' THEN privado.competencia_ranking(ciclo,desde,hasta,es_admin) ELSE '{}'::jsonb END,
  'anual',CASE WHEN p_seccion='todo' OR p_seccion='resultados' THEN CASE WHEN es_admin THEN privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),true) ELSE NULL END ELSE '{}'::jsonb END,
  'bitacora',CASE WHEN p_seccion='todo' OR p_seccion='bitacora' THEN CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',o.id,'fecha',o.fecha,'accion',o.accion,'autor',coalesce(u.nombres||' '||u.apellido,'Directiva')) ORDER BY o.fecha DESC,o.id)
   FROM privado.competencia_operaciones o LEFT JOIN privado.cuentas_miembros cm ON cm.auth_id=o.auth_id LEFT JOIN public.usuarios u USING(id_usuario) WHERE o.datos->>'id_ciclo'=ciclo::text),'[]'::jsonb) ELSE '[]'::jsonb END ELSE '[]'::jsonb END);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_cierre_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p JSONB; h privado.competencia_hojas%ROWTYPE; bloqueado BOOLEAN; BEGIN
 p:=privado.competencia_lectura_025(p_reunion,p_desde,p_hasta,p_seccion);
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
 RETURN p;
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_detalle(p_ciclo uuid, p_desde date, p_hasta date)
 RETURNS TABLE(fecha date, id_usuario uuid, id_unidad uuid, nombre text, unidad text, puntos bigint, rol text, criterio text, fuente text, criterio_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT * FROM privado.competencia_detalle_abierto(p_ciclo,p_desde,p_hasta) WHERE NOT EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=p_ciclo)
 UNION ALL SELECT f.* FROM privado.competencia_finales c CROSS JOIN LATERAL jsonb_to_recordset(c.detalle) AS f(fecha DATE,id_usuario UUID,id_unidad UUID,nombre TEXT,unidad TEXT,puntos BIGINT,rol TEXT,criterio TEXT,fuente TEXT,criterio_id UUID)
 WHERE c.id_ciclo=p_ciclo AND f.fecha BETWEEN p_desde AND p_hasta;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_detalle_abierto(p_ciclo uuid, p_desde date, p_hasta date)
 RETURNS TABLE(fecha date, id_usuario uuid, id_unidad uuid, nombre text, unidad text, puntos bigint, rol text, criterio text, fuente text, criterio_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 WITH abiertas AS (
 SELECT h.* FROM privado.competencia_hojas h JOIN privado.reuniones r ON r.id=h.reunion
 WHERE h.id_ciclo=p_ciclo AND h.fecha BETWEEN p_desde AND p_hasta AND r.tipo='regular' AND NOT r.eliminado AND r.estado<>'anulada'
 AND NOT EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=p_ciclo AND h.fecha BETWEEN c.desde AND c.hasta)
 )
 SELECT h.fecha,m.id_usuario,m.id_unidad,m.nombre,m.unidad,
 CASE WHEN CASE WHEN k->>'fuente'='manual' THEN (k->>'id')::uuid=ANY(m.cumplidos) AND privado.competencia_presencial(h.reunion,m.id_usuario,m.rol,k)
 ELSE privado.competencia_auto(h.reunion,m.id_usuario,k->>'fuente',h.justificados) END THEN (k->>'valor')::bigint ELSE 0 END,
 m.rol,k->>'nombre',k->>'fuente',(k->>'id')::uuid
 FROM abiertas h JOIN privado.competencia_marcas m ON m.reunion=h.reunion CROSS JOIN LATERAL jsonb_array_elements(h.criterios) k
 UNION ALL SELECT h.fecha,e.id_usuario,e.id_unidad,e.nombre,e.unidad,e.puntos::bigint,m.rol,'Extras','extra',NULL::uuid
 FROM abiertas h JOIN privado.competencia_extras e ON e.reunion=h.reunion LEFT JOIN privado.competencia_marcas m ON m.reunion=e.reunion AND m.id_usuario=e.id_usuario
 UNION ALL SELECT f.fecha,f.id_usuario,f.id_unidad,f.nombre,f.unidad,f.puntos,f.rol,f.criterio,f.fuente,f.criterio_id
 FROM privado.competencia_cortes c CROSS JOIN LATERAL jsonb_to_recordset(c.detalle) AS f(fecha DATE,id_usuario UUID,id_unidad UUID,nombre TEXT,unidad TEXT,puntos BIGINT,rol TEXT,criterio TEXT,fuente TEXT,criterio_id UUID)
 WHERE c.id_ciclo=p_ciclo AND f.fecha BETWEEN p_desde AND p_hasta
 UNION ALL SELECT f.fecha,f.id_usuario,f.id_unidad,f.nombre,f.unidad,f.puntos,f.rol,'Histórico','legado',NULL::uuid
 FROM privado.competencia_cortes c CROSS JOIN LATERAL jsonb_to_recordset(c.resultados) AS f(fecha DATE,id_usuario UUID,id_unidad UUID,nombre TEXT,unidad TEXT,puntos BIGINT,rol TEXT)
 WHERE c.detalle IS NULL AND c.id_ciclo=p_ciclo AND f.fecha BETWEEN p_desde AND p_hasta;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_estadisticas(p_ciclo uuid, p_desde date, p_hasta date, p_admin boolean, p_consejeros boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 WITH sumas AS (
 SELECT criterio_id,max(criterio) criterio,fuente,id_usuario,max(nombre) nombre,sum(puntos) puntos
 FROM privado.competencia_detalle(p_ciclo,p_desde,p_hasta)
 WHERE id_usuario IS NOT NULL AND (rol='consejero')=p_consejeros AND fuente<>'legado'
 AND (p_admin OR (NOT p_consejeros AND fuente NOT IN ('cuota','extra')))
 GROUP BY criterio_id,fuente,id_usuario
 ), puestos AS (SELECT *,dense_rank() OVER(PARTITION BY criterio_id,fuente ORDER BY puntos DESC) lugar FROM sumas WHERE puntos>0),
 grupos AS (SELECT criterio_id,max(criterio) criterio,fuente,jsonb_agg(jsonb_build_object('id_usuario',id_usuario,'nombre',nombre,'puntos',puntos) ORDER BY puntos DESC,nombre,id_usuario) integrantes
 FROM puestos WHERE p_admin OR lugar=1 GROUP BY criterio_id,fuente)
 SELECT coalesce(jsonb_agg(to_jsonb(g) ORDER BY criterio),'[]'::jsonb) FROM grupos g;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_filas(p_ciclo uuid, p_desde date, p_hasta date)
 RETURNS TABLE(fecha date, id_usuario uuid, id_unidad uuid, nombre text, unidad text, puntos bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT fecha,id_usuario,id_unidad,nombre,unidad,puntos FROM privado.competencia_detalle(p_ciclo,p_desde,p_hasta);
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_guardar_019(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; anterior privado.competencia_operaciones%ROWTYPE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE;
 criterios JSONB; dato JSONB; participante RECORD; criterio_id UUID; fuente TEXT; v_desde DATE; v_hasta DATE; resultados JSONB; detalle JSONB; previos JSONB; periodo privado.competencia_periodos%ROWTYPE; corte_id UUID;
BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 IF p_operacion IS NULL OR p_datos IS NULL OR jsonb_typeof(p_datos)<>'object' THEN RAISE EXCEPTION 'Operación inválida.' USING ERRCODE='22023'; END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
  IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023'; END IF;
  RETURN;
 END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL OR (p_datos->>'id_ciclo')::uuid IS DISTINCT FROM ciclo THEN RAISE EXCEPTION 'El ciclo cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF p_accion IN ('criterio','criterios','justificados') THEN
  IF (p_datos->>'version_config')::bigint IS DISTINCT FROM (SELECT version FROM privado.competencia_config) THEN RAISE EXCEPTION 'Los criterios cambiaron. Actualiza.' USING ERRCODE='40001'; END IF;
  IF p_accion='justificados' THEN
   UPDATE privado.competencia_config SET justificados=(p_datos->>'valor')::boolean;
  ELSE
   IF p_accion='criterios' AND jsonb_typeof(p_datos->'criterios') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Criterios inválidos.' USING ERRCODE='22023'; END IF;
   FOR dato IN SELECT * FROM jsonb_array_elements(CASE WHEN p_accion='criterios' THEN p_datos->'criterios' ELSE jsonb_build_array(p_datos) END) LOOP
   criterio_id:=(dato->>'id')::uuid;
   SELECT k.fuente INTO fuente FROM privado.competencia_criterios k WHERE k.id=criterio_id;
   INSERT INTO privado.competencia_criterios(id,nombre,fuente,valor,activo)
   VALUES(coalesce(criterio_id,gen_random_uuid()),btrim(dato->>'nombre'),coalesce(fuente,'manual'),(dato->>'valor')::integer,(dato->>'activo')::boolean)
   ON CONFLICT(id) DO UPDATE SET nombre=excluded.nombre,valor=excluded.valor,activo=excluded.activo;
   END LOOP;
  END IF;
  UPDATE privado.competencia_config SET version=version+1;
 ELSIF p_accion='captura' THEN
  SELECT * INTO r FROM privado.reuniones WHERE id=(p_datos->>'reunion')::uuid AND id_ciclo=ciclo AND tipo='regular' AND NOT eliminado AND NOT importada AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
  IF r.version IS DISTINCT FROM (p_datos->>'version_reunion')::bigint THEN RAISE EXCEPTION 'Cambió la reunión o su lista. Actualiza antes de guardar.' USING ERRCODE='40001'; END IF;
  IF EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND r.fecha BETWEEN c.desde AND c.hasta) THEN RAISE EXCEPTION 'El periodo ya tiene corte.' USING ERRCODE='22023'; END IF;
  SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
  IF coalesce(h.version,0) IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'El puntaje cambió. Actualiza.' USING ERRCODE='40001'; END IF;
  IF h.reunion IS NULL AND (p_datos->>'version_config')::bigint IS DISTINCT FROM (SELECT version FROM privado.competencia_config) THEN RAISE EXCEPTION 'Los criterios cambiaron. Actualiza.' USING ERRCODE='40001'; END IF;
  criterios:=coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb);
  IF jsonb_typeof(p_datos->'integrantes') IS DISTINCT FROM 'array' OR jsonb_typeof(p_datos->'extras') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Captura incompleta.' USING ERRCODE='22023'; END IF;
  IF (SELECT count(*) FROM jsonb_array_elements(p_datos->'integrantes'))<>(SELECT count(*) FROM privado.convocados_asistencia c WHERE c.reunion=r.id)
   OR (SELECT count(DISTINCT x->>'id_usuario') FROM jsonb_array_elements(p_datos->'integrantes') x)<>jsonb_array_length(p_datos->'integrantes')
   OR EXISTS(SELECT 1 FROM jsonb_array_elements(p_datos->'integrantes') x WHERE NOT EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND c.id_usuario=(x->>'id_usuario')::uuid)) THEN RAISE EXCEPTION 'La lista de integrantes no coincide. Actualiza.' USING ERRCODE='40001'; END IF;
  INSERT INTO privado.competencia_hojas(reunion,id_ciclo,fecha,criterios,justificados)
  VALUES(r.id,ciclo,r.fecha,criterios,(SELECT c.justificados FROM privado.competencia_config c))
  ON CONFLICT(reunion) DO UPDATE SET version=privado.competencia_hojas.version+1;
  SELECT jsonb_object_agg(id_usuario::text,rol) INTO previos FROM privado.competencia_marcas WHERE reunion=r.id;
  DELETE FROM privado.competencia_marcas WHERE reunion=r.id;
  FOR dato IN SELECT * FROM jsonb_array_elements(p_datos->'integrantes') LOOP
   IF jsonb_typeof(dato->'cumplidos') IS DISTINCT FROM 'array' OR EXISTS(SELECT 1 FROM jsonb_array_elements_text(dato->'cumplidos') x WHERE NOT EXISTS(SELECT 1 FROM jsonb_array_elements(criterios) k WHERE k->>'id'=x AND k->>'fuente'='manual')) THEN RAISE EXCEPTION 'Criterio inválido. Asistencia y cuota se calculan automáticamente.' USING ERRCODE='22023'; END IF;
   INSERT INTO privado.competencia_marcas(reunion,id_usuario,id_unidad,nombre,unidad,cumplidos,rol)
   SELECT r.id,c.id_usuario,c.id_unidad,u.nombres||' '||u.apellido,c.unidad,ARRAY(SELECT DISTINCT x::uuid FROM jsonb_array_elements_text(dato->'cumplidos') x JOIN jsonb_array_elements(criterios) k ON k->>'id'=x WHERE privado.competencia_presencial(r.id,c.id_usuario,coalesce(previos->>c.id_usuario::text,u.rol),k)),coalesce(previos->>c.id_usuario::text,u.rol)
   FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario) WHERE c.reunion=r.id AND c.id_usuario=(dato->>'id_usuario')::uuid;
  END LOOP;
  DELETE FROM privado.competencia_extras WHERE reunion=r.id;
  FOR dato IN SELECT * FROM jsonb_array_elements(p_datos->'extras') LOOP
   IF nullif(dato->>'id_usuario','') IS NOT NULL THEN
    SELECT * INTO participante FROM privado.competencia_marcas m WHERE m.reunion=r.id AND m.id_usuario=(dato->>'id_usuario')::uuid;
    IF NOT FOUND THEN RAISE EXCEPTION 'Integrante no convocado.' USING ERRCODE='22023'; END IF;
    INSERT INTO privado.competencia_extras(reunion,id_usuario,id_unidad,nombre,unidad,puntos,motivo)
    VALUES(r.id,participante.id_usuario,participante.id_unidad,participante.nombre,participante.unidad,(dato->>'puntos')::integer,btrim(dato->>'motivo'));
   ELSE
    SELECT u.id_unidad,u.nombre INTO participante FROM public.unidades u WHERE u.id_unidad=(dato->>'id_unidad')::uuid AND u.id_ciclo=ciclo AND u.es_activa;
    IF NOT FOUND THEN RAISE EXCEPTION 'Unidad no disponible.' USING ERRCODE='22023'; END IF;
    INSERT INTO privado.competencia_extras(reunion,id_unidad,unidad,puntos,motivo) VALUES(r.id,participante.id_unidad,participante.nombre,(dato->>'puntos')::integer,btrim(dato->>'motivo'));
   END IF;
  END LOOP;
 ELSIF p_accion='periodo' THEN
  v_desde:=(p_datos->>'desde')::date;v_hasta:=(p_datos->>'hasta')::date;
  IF v_desde IS NULL OR v_hasta IS NULL OR v_hasta<v_desde OR v_desde<make_date(anio,1,1) OR v_hasta>make_date(anio,12,31) OR length(btrim(coalesce(p_datos->>'nombre',''))) NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'Revisa el nombre y las fechas del periodo.' USING ERRCODE='22023'; END IF;
  IF EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND c.desde<=v_hasta AND c.hasta>=v_desde)
   OR EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo AND p.corte IS NULL AND p.desde<=v_hasta AND p.hasta>=v_desde) THEN RAISE EXCEPTION 'Las fechas ya pertenecen a otro periodo.' USING ERRCODE='22023'; END IF;
  INSERT INTO privado.competencia_periodos(id_ciclo,nombre,desde,hasta) VALUES(ciclo,btrim(p_datos->>'nombre'),v_desde,v_hasta);
 ELSIF p_accion='finalizar' THEN
  SELECT * INTO periodo FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid AND id_ciclo=ciclo;
  IF periodo.id IS NULL OR periodo.corte IS NOT NULL THEN RAISE EXCEPTION 'Periodo no disponible o ya finalizado.' USING ERRCODE='22023'; END IF;
  v_desde:=periodo.desde;v_hasta:=least(periodo.hasta,(now() AT TIME ZONE 'America/Mexico_City')::date);
  IF v_hasta<v_desde THEN RAISE EXCEPTION 'El periodo aún no comienza.' USING ERRCODE='22023'; END IF;
  IF EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND c.desde<=v_hasta AND c.hasta>=v_desde) THEN RAISE EXCEPTION 'Las fechas ya tienen un corte.' USING ERRCODE='22023'; END IF;
  -- El cierre anticipado conserva lo guardado hasta hoy. No incorpora reuniones futuras.
  SELECT coalesce(jsonb_agg(to_jsonb(f)),'[]'::jsonb) INTO detalle FROM privado.competencia_detalle(ciclo,v_desde,v_hasta) f;
  SELECT coalesce(jsonb_agg(to_jsonb(f)),'[]'::jsonb) INTO resultados FROM privado.competencia_filas(ciclo,v_desde,v_hasta) f;
  UPDATE privado.competencia_marcas m SET
   cumplidos=ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(hh.criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND privado.competencia_presencial(hh.reunion,m.id_usuario,m.rol,k)),
   automaticos_corte=ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(hh.criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(hh.reunion,m.id_usuario,k->>'fuente',hh.justificados))
  FROM privado.competencia_hojas hh WHERE hh.reunion=m.reunion AND hh.id_ciclo=ciclo AND hh.fecha BETWEEN v_desde AND v_hasta;
  INSERT INTO privado.competencia_cortes(id_ciclo,nombre,desde,hasta,resultados,detalle,auth_id,publicado_hasta)
  VALUES(ciclo,periodo.nombre,v_desde,v_hasta,resultados,detalle,auth.uid(),now()+interval '3 days') RETURNING id INTO corte_id;
  UPDATE privado.competencia_periodos SET corte=corte_id WHERE id=periodo.id;
 ELSE RAISE EXCEPTION 'Acción no disponible.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_guardar_020(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; anterior privado.competencia_operaciones%ROWTYPE; c privado.competencia_cortes%ROWTYPE; detalle JSONB; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
 IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023'; END IF;RETURN;END IF;
 SELECT ci.id_ciclo,ci.anio INTO ciclo,anio FROM public.ciclos ci WHERE es_activo;
 IF ciclo IS NULL OR ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'El ciclo cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) AND p_accion<>'reabrir_ciclo' THEN RAISE EXCEPTION 'Reabre el ciclo para modificar puntajes.' USING ERRCODE='22023'; END IF;
 IF p_accion='reabrir_corte' THEN
 SELECT * INTO c FROM privado.competencia_cortes WHERE id=(p_datos->>'corte')::uuid AND id_ciclo=ciclo;
 IF c.id IS NULL THEN RAISE EXCEPTION 'Corte no disponible.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.competencia_reaperturas(id_ciclo,datos) VALUES(ciclo,to_jsonb(c));
 UPDATE privado.competencia_periodos SET corte=NULL,hasta=c.hasta WHERE corte=c.id;
 UPDATE privado.competencia_marcas m SET automaticos_corte=NULL FROM privado.competencia_hojas h WHERE h.reunion=m.reunion AND h.id_ciclo=ciclo AND h.fecha BETWEEN c.desde AND c.hasta;
 DELETE FROM privado.competencia_cortes WHERE id=c.id;
 UPDATE privado.competencia_cortes SET publicado_hasta=least(publicado_hasta,now()) WHERE id_ciclo=ciclo;
 ELSIF p_accion='finalizar_ciclo' THEN
 SELECT coalesce(jsonb_agg(to_jsonb(d)),'[]'::jsonb) INTO detalle FROM privado.competencia_detalle(ciclo,make_date(anio,1,1),make_date(anio,12,31)) d;
 INSERT INTO privado.competencia_finales(id_ciclo,desde,hasta,detalle) VALUES(ciclo,make_date(anio,1,1),make_date(anio,12,31),detalle);
 ELSIF p_accion='reabrir_ciclo' THEN
 IF NOT EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'El ciclo no está finalizado.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.competencia_reaperturas(id_ciclo,datos) SELECT ciclo,to_jsonb(f) FROM privado.competencia_finales f WHERE id_ciclo=ciclo;
 DELETE FROM privado.competencia_finales WHERE id_ciclo=ciclo;
 -- Reabrir no reactiva una publicación de corte todavía vigente.
 UPDATE privado.competencia_cortes SET publicado_hasta=least(publicado_hasta,now()) WHERE id_ciclo=ciclo;
 ELSE PERFORM privado.competencia_guardar_019(p_operacion,p_accion,p_datos); RETURN; END IF;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_guardar_025(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anterior privado.competencia_operaciones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; r privado.reuniones%ROWTYPE; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
 IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN
 RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023'; END IF; RETURN; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL OR ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'El ciclo cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF p_accion IN ('captura','cerrar_puntajes','reabrir_puntajes') THEN
 SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=(p_datos->>'reunion')::uuid;
 IF p_accion='captura' AND coalesce(h.cerrado,false) THEN RAISE EXCEPTION 'Reabre el puntaje de esta reunión para editarlo.' USING ERRCODE='22023'; END IF;
 END IF;
 IF p_accion NOT IN ('cerrar_puntajes','reabrir_puntajes') THEN
 PERFORM privado.competencia_guardar_020(p_operacion,p_accion,p_datos);RETURN; END IF;
 SELECT * INTO r FROM privado.reuniones WHERE id=h.reunion AND id_ciclo=ciclo AND tipo='regular' AND NOT eliminado AND estado<>'anulada';
 IF r.id IS NULL THEN RAISE EXCEPTION 'Guarda primero los puntajes de esta reunión.' USING ERRCODE='22023'; END IF;
 IF h.version IS DISTINCT FROM (p_datos->>'version')::bigint OR r.version IS DISTINCT FROM (p_datos->>'version_reunion')::bigint THEN
 RAISE EXCEPTION 'La captura o el pase cambió. Actualiza antes de cerrar o reabrir.' USING ERRCODE='40001'; END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) OR EXISTS(SELECT 1 FROM privado.competencia_cortes WHERE id_ciclo=ciclo AND h.fecha BETWEEN desde AND hasta) THEN
 RAISE EXCEPTION 'Reabre primero el corte o ciclo que contiene esta reunión.' USING ERRCODE='22023'; END IF;
 IF h.cerrado=(p_accion='cerrar_puntajes') THEN RAISE EXCEPTION 'El estado del puntaje cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 UPDATE privado.competencia_hojas SET cerrado=p_accion='cerrar_puntajes',cerrado_en=CASE WHEN p_accion='cerrar_puntajes' THEN now() END,version=version+1 WHERE reunion=r.id;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_integrada_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p JSONB; BEGIN
 p:=privado.competencia_cierre_025(p_reunion,p_desde,p_hasta,p_seccion)||jsonb_build_object('api_version',22);
 IF p_reunion IS NOT NULL THEN p:=jsonb_set(p,'{captura,unidades_guardadas}',to_jsonb(coalesce((SELECT unidades_guardadas FROM privado.competencia_hojas WHERE reunion=p_reunion),'{}'::text[])));END IF;
 IF p_reunion IS NOT NULL AND privado.es_directiva() THEN
 p:=p||jsonb_build_object('periodo_cuota',(SELECT periodo_cuota FROM privado.reuniones WHERE id=p_reunion),'pase',public.reunion_panel(p_reunion),'finanzas',CASE WHEN p_seccion='todo' THEN public.cuotas_panel() ELSE privado.cuotas_reunion_025(p_reunion) END,'epoca',(SELECT token FROM privado.cuota_epoca));
 END IF;
 RETURN p;
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_lectura_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE p JSONB; pub JSONB; resultado JSONB; ciclo UUID; anio INTEGER; actor public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; desde DATE; hasta DATE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF p_seccion IN ('todo','resultados') THEN pub:=public.competencia_publicacion(); END IF;
 IF actor.rol='directiva' THEN
 p:=privado.competencia_base_025(p_reunion,p_desde,p_hasta,p_seccion);
 p:=p||jsonb_build_object('ciclo_finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo));
 IF (p->>'ciclo_finalizado')::boolean AND p->'captura'<>'null'::jsonb THEN p:=jsonb_set(p,'{captura,cerrada}','true'); END IF;
 -- Cada celda es un total por reunión, con la unidad histórica de ese pase.
 IF p_seccion IN ('todo','historial') THEN
 p:=p||jsonb_build_object('historial_puntos',coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY fecha,nombre) FROM (
 SELECT r.id reunion,r.fecha,r.nombre reunion_nombre,m.id_usuario,m.nombre,m.id_unidad,m.unidad,
 coalesce((SELECT sum((k->>'valor')::int) FROM jsonb_array_elements(h.criterios) k WHERE CASE WHEN k->>'fuente'='manual' THEN (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,m.id_usuario,m.rol,k)) ELSE CASE WHEN m.automaticos_corte IS NOT NULL THEN (k->>'id')::uuid=ANY(m.automaticos_corte) ELSE privado.competencia_auto(r.id,m.id_usuario,k->>'fuente',h.justificados) END END),0)
 +coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=m.id_usuario),0) puntos
 FROM privado.competencia_marcas m JOIN privado.competencia_hojas h ON h.reunion=m.reunion JOIN privado.reuniones r ON r.id=m.reunion WHERE h.id_ciclo=ciclo AND NOT r.eliminado AND r.estado<>'anulada') t),'[]'::jsonb));
 END IF;
 ELSE
 p:=jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'desde',make_date(anio,1,1),'hasta',make_date(anio,12,31),'cortes','[]'::jsonb,'periodos','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,'unidades','[]'::jsonb,'captura',NULL,'historial_puntos','[]'::jsonb,
 'reuniones',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'fecha',fecha,'hora',hora,'guardada',EXISTS(SELECT 1 FROM privado.competencia_hojas h WHERE h.reunion=r.id)) ORDER BY fecha DESC,hora DESC,numero DESC) FROM privado.competencia_reuniones_visibles() r),'[]'::jsonb));
 IF p_reunion IS NOT NULL THEN
 SELECT * INTO r FROM privado.competencia_reuniones_visibles() WHERE id=p_reunion;
 IF r.id IS NULL THEN RAISE EXCEPTION 'Solo puedes ver la última reunión calificada de tu unidad y las posteriores.' USING ERRCODE='42501'; END IF;
 SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
 criterios:=coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY fuente,nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb);
 p:=p||jsonb_build_object('captura',jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'cerrada',true,'solo_lectura',true,'criterios',criterios,'extras','[]'::jsonb,
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),
 'cumplidos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k))) END,
 'automaticos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE coalesce(m.automaticos_corte,ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',h.justificados))) END,
 'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos WHERE periodo=r.periodo_cuota AND id_usuario=u.id_usuario),
 'extras_puntos',coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=u.id_usuario),0))) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario) LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario
 WHERE c.reunion=r.id AND (actor.id_unidad IS NOT NULL AND c.id_unidad=actor.id_unidad OR actor.id_unidad IS NULL AND c.id_usuario=actor.id_usuario)),'[]'::jsonb)));
 END IF;
 -- Siempre hay Top 15 en curso, sin puntuación ni posición. No acepta filtros arbitrarios para inferirlos.
 IF p_seccion IN ('todo','resultados') THEN
 resultado:=privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),false);
 p:=p||jsonb_build_object('resultados',resultado||jsonb_build_object('unidades','[]'::jsonb),'estadisticas','[]'::jsonb,'mi_puntaje',public.competencia_perfil(actor.id_usuario));
 END IF;
 END IF;
 IF pub IS NOT NULL THEN
 desde:=(pub->>'desde')::date;hasta:=(pub->>'hasta')::date;
 resultado:=privado.competencia_ranking(ciclo,desde,hasta,true);
 -- Solo durante la publicación se muestran puntuaciones y orden del Top 15 y consejeros.
 p:=p||jsonb_build_object('publicados',resultado-'individual','estadisticas_publicadas',privado.competencia_estadisticas(ciclo,desde,hasta,false));
 END IF;
 RETURN p||jsonb_build_object('publicacion',pub);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_panel_019(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; es_admin BOOLEAN; hoy DATE:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 desde DATE; hasta DATE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; justificados BOOLEAN; captura JSONB; publicado privado.competencia_cortes%ROWTYPE;
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 es_admin:=privado.es_directiva();
 SELECT id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'No hay ciclo activo.' USING ERRCODE='22023'; END IF;
 desde:=coalesce(p_desde,(SELECT max(c.hasta)+1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),greatest(make_date(anio,1,1),least(date_trunc('month',hoy)::date,make_date(anio,12,1))));
 IF p_desde IS NULL AND desde>make_date(anio,12,31) THEN desde:=make_date(anio,1,1); END IF;
 hasta:=coalesce(p_hasta,greatest(desde,least(hoy,make_date(anio,12,31))));
 IF desde<make_date(anio,1,1) OR hasta>make_date(anio,12,31) OR hasta<desde THEN RAISE EXCEPTION 'Selecciona fechas del ciclo actual.' USING ERRCODE='22023'; END IF;
 IF NOT es_admin THEN
  IF p_reunion IS NOT NULL THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO publicado FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND c.publicado_hasta>now() ORDER BY c.creado_en DESC,c.id LIMIT 1;
  RETURN jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',publicado.desde,'hasta',publicado.hasta,'captura',NULL,
   'reuniones','[]'::jsonb,'unidades','[]'::jsonb,'cortes','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,
   'mi_puntaje',public.competencia_perfil(privado.mi_id()),'publicacion',CASE WHEN publicado.id IS NOT NULL THEN jsonb_build_object('nombre',publicado.nombre,'desde',publicado.desde,'hasta',publicado.hasta,'hasta_publicacion',publicado.publicado_hasta) END,
   'resultados',privado.competencia_ranking(ciclo,publicado.desde,publicado.hasta,false),
   'estadisticas',privado.competencia_estadisticas(ciclo,publicado.desde,publicado.hasta,false));
 END IF;
 IF p_reunion IS NOT NULL THEN
  IF NOT es_admin THEN RAISE EXCEPTION 'Solo directiva captura puntajes.' USING ERRCODE='42501'; END IF;
  SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion AND id_ciclo=ciclo AND tipo='regular' AND NOT eliminado AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
  SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
  SELECT coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb),
   coalesce(h.justificados,c.justificados) INTO criterios,justificados FROM privado.competencia_config c;
  captura:=jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'version',coalesce(h.version,0),'version_reunion',r.version,
   'version_config',(SELECT version FROM privado.competencia_config),'criterios',criterios,'justificados',justificados,
   'cerrada',EXISTS(SELECT 1 FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo AND r.fecha BETWEEN c.desde AND c.hasta),
   'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,
    'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),'cumplidos',CASE WHEN m.automaticos_corte IS NOT NULL THEN coalesce(m.cumplidos,'{}'::uuid[]) ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k)) END,'automaticos',coalesce(to_jsonb(m.automaticos_corte),(SELECT jsonb_agg(k->>'id') FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',justificados)),'[]'::jsonb),
    'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos cc JOIN privado.cuota_periodos pp ON pp.id=cc.periodo WHERE cc.periodo=r.periodo_cuota AND cc.id_usuario=u.id_usuario AND NOT pp.cancelado)
   ) ORDER BY c.unidad,u.apellido,u.nombres,u.id_usuario) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario)
   LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario WHERE c.reunion=r.id),'[]'::jsonb),
   'extras',coalesce((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.id) FROM privado.competencia_extras e WHERE e.reunion=r.id),'[]'::jsonb));
 END IF;
 RETURN jsonb_build_object('admin',es_admin,'id_ciclo',ciclo,'anio',anio,'hoy',hoy,'desde',desde,'hasta',hasta,'captura',captura,
  'version_config',CASE WHEN es_admin THEN (SELECT version FROM privado.competencia_config) END,
  'justificados',CASE WHEN es_admin THEN (SELECT c.justificados FROM privado.competencia_config c) END,
  'criterios',CASE WHEN es_admin THEN (SELECT jsonb_agg(to_jsonb(k) ORDER BY k.fuente,k.nombre) FROM privado.competencia_criterios k) ELSE '[]'::jsonb END,
  'reuniones',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',rr.id,'nombre',rr.nombre,'fecha',rr.fecha,'hora',rr.hora,'guardada',hh.reunion IS NOT NULL) ORDER BY rr.fecha DESC,rr.hora,rr.numero)
    FROM privado.reuniones rr LEFT JOIN privado.competencia_hojas hh ON hh.reunion=rr.id WHERE rr.id_ciclo=ciclo AND rr.tipo='regular' AND NOT rr.eliminado AND NOT rr.importada AND rr.estado<>'anulada'),'[]'::jsonb) ELSE '[]'::jsonb END,
  'unidades',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id_unidad,'nombre',nombre) ORDER BY nombre) FROM public.unidades WHERE id_ciclo=ciclo AND es_activa),'[]'::jsonb),
  'cortes',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'desde',c.desde,'hasta',c.hasta,'unidades',privado.competencia_ranking(ciclo,c.desde,c.hasta,false)->'unidades') ORDER BY c.hasta DESC) FROM privado.competencia_cortes c WHERE c.id_ciclo=ciclo),'[]'::jsonb),
  'periodos',coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.desde DESC) FROM privado.competencia_periodos p WHERE p.id_ciclo=ciclo),'[]'::jsonb),
  'estadisticas',privado.competencia_estadisticas(ciclo,desde,hasta,true),
  'estadisticas_consejeros',privado.competencia_estadisticas(ciclo,desde,hasta,true,true),
  'resultados',privado.competencia_ranking(ciclo,desde,hasta,es_admin),
  'anual',CASE WHEN es_admin THEN privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),true) ELSE NULL END,
  'bitacora',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(jsonb_build_object('id',o.id,'fecha',o.fecha,'accion',o.accion,'autor',coalesce(u.nombres||' '||u.apellido,'Directiva')) ORDER BY o.fecha DESC,o.id)
   FROM privado.competencia_operaciones o LEFT JOIN privado.cuentas_miembros cm ON cm.auth_id=o.auth_id LEFT JOIN public.usuarios u USING(id_usuario) WHERE o.datos->>'id_ciclo'=ciclo::text),'[]'::jsonb) ELSE '[]'::jsonb END);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_panel_020(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE p JSONB; pub JSONB; resultado JSONB; ciclo UUID; anio INTEGER; actor public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; h privado.competencia_hojas%ROWTYPE; criterios JSONB; desde DATE; hasta DATE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 pub:=public.competencia_publicacion();
 IF actor.rol='directiva' THEN
 p:=privado.competencia_panel_019(p_reunion,p_desde,p_hasta);
 p:=p||jsonb_build_object('ciclo_finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo));
 IF (p->>'ciclo_finalizado')::boolean AND p->'captura'<>'null'::jsonb THEN p:=jsonb_set(p,'{captura,cerrada}','true'); END IF;
 -- Cada celda es un total por reunión, con la unidad histórica de ese pase.
 p:=p||jsonb_build_object('historial_puntos',coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY fecha,nombre) FROM (
 SELECT r.id reunion,r.fecha,r.nombre reunion_nombre,m.id_usuario,m.nombre,m.id_unidad,m.unidad,
 coalesce((SELECT sum((k->>'valor')::int) FROM jsonb_array_elements(h.criterios) k WHERE CASE WHEN k->>'fuente'='manual' THEN (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,m.id_usuario,m.rol,k)) ELSE CASE WHEN m.automaticos_corte IS NOT NULL THEN (k->>'id')::uuid=ANY(m.automaticos_corte) ELSE privado.competencia_auto(r.id,m.id_usuario,k->>'fuente',h.justificados) END END),0)
 +coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=m.id_usuario),0) puntos
 FROM privado.competencia_marcas m JOIN privado.competencia_hojas h ON h.reunion=m.reunion JOIN privado.reuniones r ON r.id=m.reunion WHERE h.id_ciclo=ciclo AND NOT r.eliminado AND r.estado<>'anulada') t),'[]'::jsonb));
 ELSE
 p:=jsonb_build_object('admin',false,'id_ciclo',ciclo,'anio',anio,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'desde',make_date(anio,1,1),'hasta',make_date(anio,12,31),'cortes','[]'::jsonb,'periodos','[]'::jsonb,'criterios','[]'::jsonb,'bitacora','[]'::jsonb,'unidades','[]'::jsonb,'captura',NULL,'historial_puntos','[]'::jsonb,
 'reuniones',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'nombre',nombre,'fecha',fecha,'hora',hora,'guardada',EXISTS(SELECT 1 FROM privado.competencia_hojas h WHERE h.reunion=r.id)) ORDER BY fecha DESC,hora DESC,numero DESC) FROM privado.competencia_reuniones_visibles() r),'[]'::jsonb));
 IF p_reunion IS NOT NULL THEN
 SELECT * INTO r FROM privado.competencia_reuniones_visibles() WHERE id=p_reunion;
 IF r.id IS NULL THEN RAISE EXCEPTION 'Solo puedes ver la última reunión calificada de tu unidad y las posteriores.' USING ERRCODE='42501'; END IF;
 SELECT * INTO h FROM privado.competencia_hojas WHERE reunion=r.id;
 criterios:=coalesce(h.criterios,(SELECT jsonb_agg(to_jsonb(k) ORDER BY fuente,nombre) FROM privado.competencia_criterios k WHERE activo),'[]'::jsonb);
 p:=p||jsonb_build_object('captura',jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha,'cerrada',true,'solo_lectura',true,'criterios',criterios,'extras','[]'::jsonb,
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',c.id_unidad,'unidad',c.unidad,'rol',coalesce(m.rol,u.rol),'asistencia',privado.competencia_asistencia(r.id,u.id_usuario),
 'cumplidos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE (k->>'id')::uuid=ANY(m.cumplidos) AND (m.automaticos_corte IS NOT NULL OR privado.competencia_presencial(r.id,u.id_usuario,coalesce(m.rol,u.rol),k))) END,
 'automaticos',CASE WHEN h.reunion IS NULL THEN '{}'::uuid[] ELSE coalesce(m.automaticos_corte,ARRAY(SELECT (k->>'id')::uuid FROM jsonb_array_elements(criterios) k WHERE k->>'fuente'<>'manual' AND privado.competencia_auto(r.id,u.id_usuario,k->>'fuente',h.justificados))) END,
 'cobra',EXISTS(SELECT 1 FROM privado.cuota_cargos WHERE periodo=r.periodo_cuota AND id_usuario=u.id_usuario),
 'extras_puntos',coalesce((SELECT sum(e.puntos) FROM privado.competencia_extras e WHERE e.reunion=r.id AND e.id_usuario=u.id_usuario),0))) FROM privado.convocados_asistencia c JOIN public.usuarios u USING(id_usuario) LEFT JOIN privado.competencia_marcas m ON m.reunion=c.reunion AND m.id_usuario=c.id_usuario
 WHERE c.reunion=r.id AND (actor.id_unidad IS NOT NULL AND c.id_unidad=actor.id_unidad OR actor.id_unidad IS NULL AND c.id_usuario=actor.id_usuario)),'[]'::jsonb)));
 END IF;
 -- Siempre hay Top 15 en curso, sin puntuación ni posición. No acepta filtros arbitrarios para inferirlos.
 resultado:=privado.competencia_ranking(ciclo,make_date(anio,1,1),make_date(anio,12,31),false);
 p:=p||jsonb_build_object('resultados',resultado||jsonb_build_object('unidades','[]'::jsonb),'estadisticas','[]'::jsonb,'mi_puntaje',public.competencia_perfil(actor.id_usuario));
 END IF;
 IF pub IS NOT NULL THEN
 desde:=(pub->>'desde')::date;hasta:=(pub->>'hasta')::date;
 resultado:=privado.competencia_ranking(ciclo,desde,hasta,true);
 -- Solo durante la publicación se muestran puntuaciones y orden del Top 15 y consejeros.
 p:=p||jsonb_build_object('publicados',resultado-'individual','estadisticas_publicadas',privado.competencia_estadisticas(ciclo,desde,hasta,false));
 END IF;
 RETURN p||jsonb_build_object('publicacion',pub);
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_presencial(p_reunion uuid, p_usuario uuid, p_rol text, p_criterio jsonb)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(privado.competencia_asistencia(p_reunion,p_usuario),'asistencia')='asistencia'
 AND NOT (p_rol='consejero' AND (coalesce((p_criterio->>'solo_conquistadores')::boolean,false) OR lower(p_criterio->>'nombre')='cuadernillo'));
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_proteger_fecha()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF (NEW.fecha IS DISTINCT FROM OLD.fecha OR NEW.tipo IS DISTINCT FROM OLD.tipo OR NEW.id_ciclo IS DISTINCT FROM OLD.id_ciclo)
 AND EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=OLD.id) THEN
 RAISE EXCEPTION 'La actividad ya tiene puntajes. Conserva su fecha y tipo.' USING ERRCODE='22023'; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_ranking(p_ciclo uuid, p_desde date, p_hasta date, p_admin boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 WITH filas AS (SELECT * FROM privado.competencia_detalle(p_ciclo,p_desde,p_hasta)),
 individuos AS (SELECT id_usuario,max(nombre) nombre,sum(puntos) puntos FROM filas WHERE id_usuario IS NOT NULL AND rol<>'consejero' GROUP BY id_usuario),
 consejeros AS (SELECT id_usuario,max(nombre) nombre,sum(puntos) puntos FROM filas WHERE id_usuario IS NOT NULL AND rol='consejero' GROUP BY id_usuario),
 unidades AS (SELECT id_unidad,max(unidad) nombre,sum(puntos) puntos FROM filas WHERE id_unidad IS NOT NULL GROUP BY id_unidad),
 clasificados AS (SELECT *,rank() OVER(ORDER BY puntos DESC) puesto FROM individuos WHERE puntos>0),
 destacados AS (SELECT id_usuario,nombre FROM clasificados WHERE puesto<=15),
 top_ordenado AS (SELECT id_usuario,nombre,puntos FROM clasificados WHERE puesto<=15)
 SELECT jsonb_build_object(
 'unidades',coalesce((SELECT jsonb_agg(to_jsonb(u) ORDER BY puntos DESC,nombre,id_unidad) FROM unidades u),'[]'::jsonb),
 'individual',CASE WHEN p_admin THEN coalesce((SELECT jsonb_agg(to_jsonb(i) ORDER BY puntos DESC,nombre,id_usuario) FROM individuos i),'[]'::jsonb) ELSE '[]'::jsonb END,
 'consejeros',CASE WHEN p_admin THEN coalesce((SELECT jsonb_agg(to_jsonb(i) ORDER BY puntos DESC,nombre,id_usuario) FROM consejeros i),'[]'::jsonb) ELSE '[]'::jsonb END,
 'top_ordenado',CASE WHEN p_admin THEN coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY puntos DESC,nombre,id_usuario) FROM top_ordenado t),'[]'::jsonb) ELSE '[]'::jsonb END,
 'destacados',coalesce((SELECT jsonb_agg(to_jsonb(d) ORDER BY random()) FROM destacados d),'[]'::jsonb));
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_resumen_anual(p_ciclo uuid, p_anio integer)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 WITH filas AS (SELECT d.id_unidad,d.unidad,d.puntos,p.id periodo FROM privado.competencia_detalle(p_ciclo,make_date(p_anio,1,1),make_date(p_anio,12,31)) d
  LEFT JOIN privado.competencia_periodos p ON p.id_ciclo=p_ciclo AND d.fecha BETWEEN p.desde AND p.hasta WHERE d.id_unidad IS NOT NULL),
 celdas AS (SELECT id_unidad,periodo,sum(puntos) puntos FROM filas WHERE periodo IS NOT NULL GROUP BY id_unidad,periodo),
 totales AS (SELECT id_unidad id,max(unidad) nombre,sum(puntos) total FROM filas GROUP BY id_unidad)
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'nombre',t.nombre,'total',t.total,
  'periodos',coalesce((SELECT jsonb_object_agg(c.periodo,c.puntos) FROM celdas c WHERE c.id_unidad=t.id),'{}'::jsonb)) ORDER BY t.total DESC,t.nombre,t.id),'[]'::jsonb) FROM totales t;
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_reuniones_visibles()
 RETURNS SETOF privado.reuniones
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT * FROM privado.reuniones_unidad_visibles(true);
$function$;

CREATE OR REPLACE FUNCTION privado.competencia_vista_025(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p jsonb; f jsonb; u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; BEGIN
IF p_seccion IS NULL OR p_seccion NOT IN ('todo','puntaje','historial','resultados','criterios','cortes','estadisticas','bitacora','finanzas','inicio') THEN
 RAISE EXCEPTION 'Vista desconocida.' USING ERRCODE='22023'; END IF;
IF p_seccion NOT IN ('todo','puntaje') THEN p_reunion:=NULL; END IF;
p:=privado.competencia_integrada_025(p_reunion,p_desde,p_hasta,p_seccion);
SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
IF u.rol='capitan' AND u.id_unidad IS NOT NULL AND r.id_ciclo=u.id_ciclo AND NOT r.eliminado AND r.estado<>'anulada' AND EXISTS(SELECT 1 FROM jsonb_array_elements(p->'captura'->'integrantes') x WHERE x->>'id_unidad'=u.id_unidad::text) THEN
p:=jsonb_set(p,'{captura,version_reunion}',to_jsonb(r.version));
f:=public.cuotas_panel();
p:=p||jsonb_build_object('capitan_captura',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date AND NOT coalesce((p->'captura'->>'puntaje_cerrado')::boolean,false),'capitan_justifica',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date,'periodo_cuota',r.periodo_cuota,'epoca',(SELECT token FROM privado.cuota_epoca),'finanzas',jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(x) FROM jsonb_array_elements(f->'periodos') x WHERE x->>'id'=r.periodo_cuota::text),'[]'),'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','periodo',x->'periodo','pagado',x->'pagado')) FROM jsonb_array_elements(f->'cargos') x WHERE x->>'periodo'=r.periodo_cuota::text),'[]'),'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','version',x->'version')) FROM jsonb_array_elements(f->'integrantes') x),'[]')));
END IF;RETURN p||jsonb_build_object('vista_version',25,'seccion',p_seccion);END $function$;

CREATE OR REPLACE FUNCTION privado.competencia_vista_036(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE j jsonb; p privado.competencia_periodos%ROWTYPE; actual privado.competencia_periodos%ROWTYPE; ciclo uuid; anio int; r privado.reuniones%ROWTYPE; BEGIN
 IF p_seccion='cortes' AND NOT EXISTS(SELECT 1 FROM public.ciclos WHERE es_activo) THEN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('admin',true,'id_ciclo',NULL,'anio',extract(year FROM now() AT TIME ZONE 'America/Mexico_City')::int,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'periodos','[]'::jsonb,'cortes','[]'::jsonb,'reuniones','[]'::jsonb,'api_version',22,'vista_version',25,'periodos_version',26,'gestion_periodos_version',29);
 END IF;

 j:=privado.competencia_vista_025(p_reunion,p_desde,p_hasta,p_seccion);
 ciclo:=(j->>'id_ciclo')::uuid;anio:=(j->>'anio')::int;
 SELECT * INTO actual FROM privado.competencia_periodos WHERE id_ciclo=ciclo AND (now() AT TIME ZONE 'America/Mexico_City')::date BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodos_version',26,'periodo_actual',CASE WHEN actual.id IS NOT NULL THEN jsonb_build_object('id',actual.id,'nombre',actual.nombre,'desde',actual.desde,'hasta',actual.hasta,'cerrado',actual.corte IS NOT NULL) END);
 IF p_reunion IS NOT NULL AND j->'captura'<>'null'::jsonb THEN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id_ciclo=r.id_ciclo AND r.fecha BETWEEN desde AND hasta;
 j:=j||jsonb_build_object('periodo_captura',CASE WHEN p.id IS NOT NULL THEN jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) END);
 j:=jsonb_set(j,'{captura}',(j->'captura')||jsonb_build_object('periodo_bloqueado',p.id IS NULL OR p.corte IS NOT NULL OR coalesce((j->>'ciclo_finalizado')::boolean,false)));
 END IF;
 IF p_seccion IN ('resultados','todo') THEN
 j:=j||jsonb_build_object('destacados_periodo',jsonb_build_object('destacados',CASE WHEN actual.id IS NOT NULL THEN privado.competencia_ranking(ciclo,actual.desde,actual.hasta,false)->'destacados' ELSE '[]'::jsonb END));
 IF privado.es_directiva() THEN
 j:=j||jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(to_jsonb(pp) ORDER BY pp.desde) FROM privado.competencia_periodos pp WHERE pp.id_ciclo=ciclo),'[]'));
 IF p_desde IS NULL AND actual.id IS NOT NULL THEN
 j:=j||jsonb_build_object('desde',actual.desde,'hasta',actual.hasta,'resultados',privado.competencia_ranking(ciclo,actual.desde,actual.hasta,true));
 END IF;END IF;
 END IF;
 RETURN j||jsonb_build_object('gestion_periodos_version',29);
END $function$;

CREATE OR REPLACE FUNCTION privado.conexion_solicitud()
 RETURNS text
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE cabeceras jsonb; ip inet; BEGIN
 cabeceras:=nullif(current_setting('request.headers',true),'')::jsonb;
 ip:=btrim(coalesce(nullif(cabeceras->>'cf-connecting-ip',''),split_part(cabeceras->>'x-forwarded-for',',',1)))::inet;
 IF family(ip)=6 THEN ip:=network(set_masklen(ip,64));END IF;
 RETURN ip::text;
EXCEPTION WHEN OTHERS THEN RETURN NULL; -- Sin una dirección válida solo aplica el tope general.
END $function$;

CREATE OR REPLACE FUNCTION privado.crear_meses_ciclo(p_ciclo uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE anio int; mes int; inicio date; fin date; creados int:=0; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 nombres text[]:=ARRAY['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre']; BEGIN
 SELECT c.anio INTO anio FROM public.ciclos c WHERE c.id_ciclo=p_ciclo;
 FOR mes IN 1..12 LOOP
  inicio:=make_date(anio,mes,1);fin:=(inicio+interval '1 month'-interval '1 day')::date;
  CONTINUE WHEN fin<hoy OR EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=p_ciclo AND p.desde<=fin AND p.hasta>=inicio);
  INSERT INTO privado.competencia_periodos(id_ciclo,nombre,desde,hasta) VALUES(p_ciclo,nombres[mes],inicio,fin);
  creados:=creados+1;
 END LOOP;
 RETURN creados;
END $function$;

CREATE OR REPLACE FUNCTION privado.cuenta_estado(p_usuario uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT CASE
  WHEN EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas b WHERE b.id_usuario=p_usuario) THEN 'Bloqueada'
  WHEN i.estado='Invitación enviada' AND EXISTS(SELECT 1 FROM auth.users a WHERE a.id=i.auth_id AND a.last_sign_in_at IS NOT NULL) THEN 'Falta crear su contraseña'
  ELSE coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=p_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) END
 FROM (SELECT 1) x LEFT JOIN privado.invitaciones_cuenta i ON i.id_usuario=p_usuario
$function$;

CREATE OR REPLACE FUNCTION privado.cuota_aplicar(p_usuario uuid, p_ciclo uuid, p_periodos uuid[], p_ingreso uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ DECLARE cargo RECORD; pago RECORD; falta INTEGER; abono INTEGER; BEGIN
 FOR cargo IN SELECT c.*,p.fecha FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo
 WHERE c.id_usuario=p_usuario AND p.id_ciclo=p_ciclo AND NOT p.cancelado AND c.periodo=ANY(p_periodos) ORDER BY p.fecha,p.hora,p.id LOOP
 SELECT cargo.importe-coalesce(sum(a.importe),0) INTO falta FROM privado.cuota_aplicaciones a
 WHERE a.periodo=cargo.periodo AND a.id_usuario=p_usuario;
 FOR pago IN SELECT i.id,i.importe-coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.ingreso=i.id),0) saldo
 FROM privado.cuota_ingresos i WHERE i.id_usuario=p_usuario AND i.id_ciclo=p_ciclo AND NOT i.anulado
 AND (p_ingreso IS NULL OR i.id=p_ingreso) ORDER BY i.creado_en,i.id LOOP
 abono:=least(falta,pago.saldo); IF abono>0 THEN
 INSERT INTO privado.cuota_aplicaciones(ingreso,periodo,id_usuario,importe) VALUES(pago.id,cargo.periodo,p_usuario,abono)
 ON CONFLICT(ingreso,periodo) DO UPDATE SET importe=privado.cuota_aplicaciones.importe+excluded.importe;
 falta:=falta-abono; END IF; EXIT WHEN falta<=0;
 END LOOP;
 END LOOP;
END $function$;

CREATE OR REPLACE FUNCTION privado.cuota_pendiente(p_periodo uuid, p_usuario uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT c.importe-coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)::integer
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.periodo=p_periodo AND c.id_usuario=p_usuario AND NOT p.cancelado;
$function$;

CREATE OR REPLACE FUNCTION privado.cuota_version(p_usuario uuid, p_ciclo uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce((SELECT version FROM privado.cuota_cuentas WHERE id_usuario=p_usuario AND id_ciclo=p_ciclo),1);
$function$;

CREATE OR REPLACE FUNCTION privado.cuota_visible(p_usuario uuid, p_ciclo uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.usuarios a JOIN public.usuarios u ON u.id_usuario=p_usuario
 WHERE a.id_usuario=privado.mi_id() AND u.rol IN ('conquistador','capitan','subcapitan')
 AND (a.rol='directiva' OR a.id_usuario=u.id_usuario OR
 (a.rol IN ('capitan','subcapitan') AND a.id_unidad=u.id_unidad AND a.id_ciclo=p_ciclo AND u.id_ciclo=p_ciclo)));
$function$;

CREATE OR REPLACE FUNCTION privado.cuotas_panel_019()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ DECLARE actor public.usuarios%ROWTYPE; ciclo UUID; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión con una cuenta activa.' USING ERRCODE='42501'; END IF;
 IF (SELECT count(*) FROM public.ciclos WHERE es_activo)<>1 THEN RAISE EXCEPTION 'Debe existir un ciclo activo.'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 RETURN jsonb_build_object('id_ciclo',ciclo,'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'rol',actor.rol,'epoca',(SELECT token FROM privado.cuota_epoca),
 'periodos',coalesce((SELECT jsonb_agg(to_jsonb(p) ORDER BY p.fecha DESC,p.hora DESC,p.id) FROM privado.cuota_periodos p WHERE NOT p.cancelado AND p.id_ciclo=ciclo),'[]'::jsonb),
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'unidad',coalesce(un.nombre,'Sin unidad'),'id_unidad',u.id_unidad,'version',coalesce(c.version,1),
 'saldo',coalesce((SELECT sum(i.importe) FROM privado.cuota_ingresos i WHERE i.id_usuario=u.id_usuario AND i.id_ciclo=ciclo AND NOT i.anulado),0)
 -coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a JOIN privado.cuota_periodos p ON p.id=a.periodo WHERE a.id_usuario=u.id_usuario AND p.id_ciclo=ciclo),0)) ORDER BY u.apellido,u.nombres)
 FROM public.usuarios u LEFT JOIN public.unidades un USING(id_unidad) LEFT JOIN privado.cuota_cuentas c ON c.id_usuario=u.id_usuario AND c.id_ciclo=ciclo
 WHERE u.id_ciclo=ciclo AND privado.cuota_visible(u.id_usuario,ciclo) AND (u.es_activo OR actor.rol='directiva')),'[]'::jsonb),
 'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('periodo',c.periodo,'id_usuario',c.id_usuario,'importe',c.importe,'id_unidad',c.id_unidad,'cerrado',c.cerrado,
 'pagado',coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)))
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE NOT p.cancelado AND p.id_ciclo=ciclo AND privado.cuota_visible(c.id_usuario,ciclo)),'[]'::jsonb),
 'ingresos',coalesce((SELECT jsonb_agg(to_jsonb(i)||jsonb_build_object('registrado_por',coalesce((SELECT u.nombres||' '||u.apellido FROM privado.cuentas_miembros cm JOIN public.usuarios u USING(id_usuario) WHERE cm.auth_id=i.auth_id),'Registro anterior')) ORDER BY i.creado_en DESC)
 FROM privado.cuota_ingresos i WHERE i.id_ciclo=ciclo AND privado.cuota_visible(i.id_usuario,ciclo)),'[]'::jsonb),
 'bitacora',CASE WHEN actor.rol='directiva' THEN coalesce((SELECT jsonb_agg(jsonb_build_object('fecha',o.creado_en,'accion',o.accion,'periodo',o.datos->>'periodo','unidad',o.datos->>'unidad','id_usuario',o.datos->>'id_usuario','motivo',o.datos->>'motivo','autor',coalesce(u.nombres||' '||u.apellido,o.auth_id::text)) ORDER BY o.creado_en DESC) FROM privado.cuota_operaciones o LEFT JOIN privado.cuentas_miembros cm ON cm.auth_id=o.auth_id LEFT JOIN public.usuarios u ON u.id_usuario=cm.id_usuario WHERE o.datos->>'id_ciclo'=ciclo::text),'[]'::jsonb) ELSE '[]'::jsonb END,
 'aplicaciones',coalesce((SELECT jsonb_agg(to_jsonb(a)) FROM privado.cuota_aplicaciones a JOIN privado.cuota_periodos p ON p.id=a.periodo WHERE NOT p.cancelado AND p.id_ciclo=ciclo AND privado.cuota_visible(a.id_usuario,ciclo)),'[]'::jsonb));
END $function$;

CREATE OR REPLACE FUNCTION privado.cuotas_resumen_019(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ DECLARE ciclo UUID; total INTEGER; pagadas INTEGER; dinero BIGINT; BEGIN
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF NOT privado.es_directiva() AND p_usuario IS DISTINCT FROM privado.mi_id() THEN RAISE EXCEPTION 'No autorizado.' USING ERRCODE='42501'; END IF;
 IF NOT privado.cuota_visible(p_usuario,ciclo) THEN RAISE EXCEPTION 'No autorizado.' USING ERRCODE='42501'; END IF;
 SELECT count(*),count(*) FILTER(WHERE c.importe<=coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)) INTO total,pagadas
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=p_usuario AND p.id_ciclo=ciclo AND NOT p.cancelado AND p.fecha<=(now() AT TIME ZONE 'America/Mexico_City')::date;
 SELECT coalesce(sum(importe),0) INTO dinero FROM privado.cuota_ingresos WHERE id_usuario=p_usuario AND id_ciclo=ciclo AND NOT anulado;
 RETURN jsonb_build_object('total_pagado',dinero/100.0,'semanas_pagadas',pagadas,'semanas_registradas',total,'porcentaje',CASE WHEN total=0 THEN 0 ELSE round(100.0*pagadas/total) END);
END $function$;

CREATE OR REPLACE FUNCTION privado.cuotas_reunion_025(p_reunion uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.reuniones%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva.' USING ERRCODE='42501'; END IF;
 SELECT rr.* INTO r FROM privado.reuniones rr JOIN public.ciclos c USING(id_ciclo)
 WHERE rr.id=p_reunion AND c.es_activo AND NOT rr.eliminado AND rr.estado<>'anulada';
 IF r.id IS NULL THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
 RETURN jsonb_build_object(
 'periodos',coalesce((SELECT jsonb_agg(to_jsonb(p)) FROM privado.cuota_periodos p WHERE p.id=r.periodo_cuota AND NOT p.cancelado),'[]'::jsonb),
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'version',coalesce(q.version,1)))
 FROM privado.convocados_asistencia u LEFT JOIN privado.cuota_cuentas q ON q.id_usuario=u.id_usuario AND q.id_ciclo=r.id_ciclo WHERE u.reunion=r.id),'[]'::jsonb),
 'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',c.id_usuario,'periodo',c.periodo,'pagado',
 coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=c.id_usuario),0)))
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.periodo=r.periodo_cuota AND NOT p.cancelado),'[]'::jsonb));
END $function$;

CREATE OR REPLACE FUNCTION privado.dirige_clase(p_clase uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(privado.es_directiva(),false) OR EXISTS(SELECT 1 FROM privado.mi_clase() m WHERE m.id_clase=p_clase AND m.rol='consejero');
$function$;

CREATE OR REPLACE FUNCTION privado.editar_unidad(p_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.unidades un JOIN public.ciclos c USING(id_ciclo) JOIN public.usuarios u ON u.id_usuario=privado.mi_id()
 WHERE un.id_unidad=p_id AND c.es_activo AND (u.rol='directiva' OR (un.es_activa AND u.id_ciclo=c.id_ciclo AND u.id_unidad=un.id_unidad AND u.rol IN ('consejero','capitan','subcapitan'))));
$function$;

CREATE OR REPLACE FUNCTION privado.enlace_valido(p_enlace text)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
DECLARE v text:=nullif(btrim(coalesce(p_enlace,'')),''); BEGIN
 IF v IS NOT NULL AND (length(v)>500 OR v !~ '^https://[^[:space:]/]+\.[^[:space:]]+$') THEN RAISE EXCEPTION 'El enlace debe empezar con https://' USING ERRCODE='22023';END IF;
 RETURN v;
END $function$;

CREATE OR REPLACE FUNCTION privado.es_administrador()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.administradores a JOIN public.usuarios u USING(id_usuario) WHERE a.id_usuario=privado.mi_id() AND u.rol='directiva') $function$;

CREATE OR REPLACE FUNCTION privado.es_directiva()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM privado.cuentas_miembros cm
    JOIN public.usuarios u ON u.id_usuario = cm.id_usuario
    WHERE cm.auth_id = (SELECT auth.uid())
      AND u.es_activo = TRUE
      AND u.rol = 'directiva'
  );
$function$;

CREATE OR REPLACE FUNCTION privado.exigir_administrador()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_administrador() THEN RAISE EXCEPTION 'Esa sección es solo para el administrador de la página.' USING ERRCODE='42501';END IF;
 RETURN privado.mi_id();
END $function$;

CREATE OR REPLACE FUNCTION privado.exigir_periodo_abierto(p_reunion uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.reuniones%ROWTYPE; p privado.competencia_periodos%ROWTYPE; BEGIN
 SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id_ciclo=r.id_ciclo AND r.fecha BETWEEN desde AND hasta;
 IF p.id IS NULL THEN RAISE EXCEPTION 'No hay un periodo para esta reunión. Directiva debe crearlo en Administración → Periodos.' USING ERRCODE='22023'; END IF;
 IF p.corte IS NOT NULL OR EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=r.id_ciclo) THEN RAISE EXCEPTION 'Reabre el periodo o ciclo antes de corregir sus puntajes.' USING ERRCODE='22023'; END IF;
END $function$;

CREATE OR REPLACE FUNCTION privado.falta_administrador()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT auth.uid() IS NOT NULL AND EXISTS(SELECT 1 FROM privado.administradores) AND NOT privado.es_administrador() $function$;

CREATE OR REPLACE FUNCTION privado.ficha_completa(p_usuario uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce((SELECT s.seguro IS NOT NULL AND s.padecimientos IS NOT NULL AND s.alergias IS NOT NULL AND s.alergia_medicamentos IS NOT NULL
  AND s.medicamentos IS NOT NULL AND s.tipo_sangre IS NOT NULL AND s.historial IS NOT NULL FROM privado.usuarios_salud s WHERE s.id_usuario=p_usuario),false)
 AND coalesce((SELECT coalesce(c.celular_tutor,c.emergencia_telefono) IS NOT NULL FROM privado.usuarios_contacto c WHERE c.id_usuario=p_usuario),false)
$function$;

CREATE OR REPLACE FUNCTION privado.ficha_normalizar(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
DECLARE r jsonb:='{}'::jsonb; campo text; valor text; lista text[]; BEGIN
 IF jsonb_typeof(p) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'La ficha está incompleta. Vuelve a abrirla.' USING ERRCODE='22023';END IF;
 FOREACH campo IN ARRAY ARRAY['seguro','padecimientos','alergias','alergia_medicamentos','medicamentos','tipo_sangre','historial','historial_otro'] LOOP
  IF NOT p ? campo THEN RAISE EXCEPTION 'La ficha está incompleta. Vuelve a abrirla.' USING ERRCODE='22023';END IF;
 END LOOP;
 FOREACH campo IN ARRAY ARRAY['padecimientos','alergias','alergia_medicamentos','medicamentos'] LOOP
  IF jsonb_typeof(p->campo) NOT IN ('null','string') THEN RAISE EXCEPTION 'Revisa la ficha de salud.' USING ERRCODE='22023';END IF;
  valor:=btrim(p->>campo);
  IF length(valor)>500 THEN RAISE EXCEPTION 'Usa hasta 500 caracteres por respuesta.' USING ERRCODE='22023';END IF;
  r:=r||jsonb_build_object(campo,valor);
 END LOOP;
 valor:=nullif(btrim(p->>'seguro'),'');
 IF length(valor)>60 THEN RAISE EXCEPTION 'Revisa el seguro médico.' USING ERRCODE='22023';END IF;
 valor:=nullif(btrim(p->>'tipo_sangre'),'');
 IF valor IS NOT NULL AND valor NOT IN ('A+','A-','B+','B-','AB+','AB-','O+','O-','No sé') THEN RAISE EXCEPTION 'Tipo de sangre inválido.' USING ERRCODE='22023';END IF;
 r:=r||jsonb_build_object('seguro',nullif(btrim(p->>'seguro'),''),'tipo_sangre',valor);
 IF jsonb_typeof(p->'historial')='array' THEN
  SELECT coalesce(array_agg(DISTINCT x ORDER BY x),'{}') INTO lista FROM jsonb_array_elements_text(p->'historial') x;
  IF NOT lista <@ privado.historial_opciones() THEN RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
  r:=r||jsonb_build_object('historial',to_jsonb(lista));
 ELSIF jsonb_typeof(p->'historial')='null' THEN r:=r||jsonb_build_object('historial',NULL);
 ELSE RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
 valor:=nullif(btrim(p->>'historial_otro'),'');
 IF length(valor)>200 THEN RAISE EXCEPTION 'Revisa la historia médica.' USING ERRCODE='22023';END IF;
 RETURN r||jsonb_build_object('historial_otro',valor);
END $function$;

CREATE OR REPLACE FUNCTION privado.ficha_respondida(f jsonb)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT f->>'seguro' IS NOT NULL AND f->>'padecimientos' IS NOT NULL AND f->>'alergias' IS NOT NULL AND f->>'alergia_medicamentos' IS NOT NULL
  AND f->>'medicamentos' IS NOT NULL AND f->>'tipo_sangre' IS NOT NULL AND jsonb_typeof(f->'historial')='array'
$function$;

CREATE OR REPLACE FUNCTION privado.filtrar_convocatoria_ciclo()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; dia date; BEGIN
 IF TG_TABLE_NAME='convocados' THEN SELECT id_ciclo,fecha INTO ciclo,dia FROM privado.reuniones WHERE id=NEW.reunion;
 ELSE SELECT id_ciclo,fecha INTO ciclo,dia FROM privado.cuota_periodos WHERE id=NEW.periodo; END IF;
 IF NOT privado.participa_ciclo(NEW.id_usuario,ciclo,dia) THEN RETURN NULL; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.foto_visible(p_path text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT privado.es_directiva() OR EXISTS (
    SELECT 1
    FROM public.directorio_portal() d
    WHERE d.foto_path = p_path
  );
$function$;

CREATE OR REPLACE FUNCTION privado.ganadores_periodo(p_ranking jsonb)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT jsonb_object_agg(categoria,coalesce((SELECT jsonb_agg(f ORDER BY f->>'nombre') FROM jsonb_array_elements(coalesce(p_ranking->clave,'[]')) f
 WHERE (f->>'puntos')::numeric>0 AND (f->>'puntos')::numeric=(SELECT max((x->>'puntos')::numeric) FROM jsonb_array_elements(coalesce(p_ranking->clave,'[]')) x)),'[]'))
 FROM (VALUES ('conquistadores','individual'),('consejeros','consejeros'),('unidades','unidades')) categorias(categoria,clave);
$function$;

CREATE OR REPLACE FUNCTION privado.historial_opciones()
 RETURNS text[]
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT ARRAY['Infecciones de oído recurrentes','Dolores de cabeza','Mareos o desmayos','Parálisis, adormecimiento u hormigueo','Epilepsia o convulsiones',
 'Enfermedad ocular (glaucoma, etc.)','Usa lentes','Cirugía para corregir la visión','Falta de visión en un ojo','Dolores en el pecho','Problemas del corazón',
 'Presión alta','Presión baja','Fiebre reumática','Atención psiquiátrica u hospitalización','Enfermedad mental','Falta de aire (ahogo)',
 'Sangrado excesivo tras operación o dentista','Asma','Neumonía','Tos crónica','Enfermedad pulmonar','Indigestión frecuente','Estómago, hígado o intestinos',
 'Hepatitis o ictericia','Enfermedad de los riñones','Enfermedad de la vejiga','Hernia o ruptura','Tuberculosis o prueba positiva','Discapacidad física o motriz',
 'Resfriados frecuentes','Problemas de la piel','Diabetes','Colesterol alto','Anemia o problemas de la sangre','Ataque cerebral','Cáncer','Tumor benigno']::text[]
$function$;

CREATE OR REPLACE FUNCTION privado.impedir_cuenta_bloqueada()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE id_usuario=NEW.id_usuario OR auth_id=NEW.auth_id) THEN RAISE EXCEPTION 'La cuenta está bloqueada.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.incorporar_alta_reuniones()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.incorporar_integrante_pendientes(NEW.id_usuario,(now() AT TIME ZONE 'America/Mexico_City')::date);
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.incorporar_integrante_pendientes(p_usuario uuid, p_desde date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE; r RECORD; nombre_unidad TEXT; filas INTEGER;
BEGIN
 PERFORM pg_advisory_xact_lock(728401);
 PERFORM pg_advisory_xact_lock(728402);
 PERFORM pg_advisory_xact_lock(728403);
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=p_usuario;
 IF NOT EXISTS(SELECT 1 FROM privado.inscripciones i WHERE i.id_usuario=p_usuario AND i.id_ciclo=u.id_ciclo AND i.activo) OR u.id_usuario IS NULL OR NOT u.es_activo OR u.rol='directiva'
 OR NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=u.id_ciclo AND es_activo) THEN RETURN; END IF;
 SELECT coalesce((SELECT nombre FROM public.unidades WHERE id_unidad=u.id_unidad),'Sin unidad') INTO nombre_unidad;
 FOR r IN SELECT * FROM privado.reuniones
 WHERE id_ciclo=u.id_ciclo AND fecha>=p_desde AND tipo='regular'
 AND NOT eliminado AND NOT importada AND estado<>'anulada' ORDER BY fecha,id LOOP
  IF r.estado='borrador' THEN
   INSERT INTO privado.convocados(reunion,id_usuario,id_unidad,unidad)
   VALUES(r.id,u.id_usuario,u.id_unidad,nombre_unidad) ON CONFLICT DO NOTHING;
   GET DIAGNOSTICS filas=ROW_COUNT;
   IF filas>0 THEN
    INSERT INTO privado.unidades_revisadas(reunion,clave,nombre,revisada)
    VALUES(r.id,coalesce(u.id_unidad::text,'sin-unidad'),nombre_unidad,false)
    ON CONFLICT(reunion,clave) DO UPDATE SET revisada=false;
    UPDATE privado.reuniones SET version=version+1 WHERE id=r.id;
    INSERT INTO privado.bitacora_reuniones(reunion,auth_id,accion,datos)
    VALUES(r.id,auth.uid(),'incorporar',jsonb_build_object('id_usuario',u.id_usuario,'motivo','Alta en reunión pendiente'));
   END IF;
  END IF;
  -- El cierre de cuotas es independiente del pase de asistencia y se realiza por unidad.
  IF u.rol IN ('conquistador','capitan','subcapitan') AND EXISTS(
   SELECT 1 FROM privado.cuota_periodos p WHERE p.id=r.periodo_cuota AND p.actividad=r.id
   AND NOT p.cancelado AND NOT p.legado
  ) AND NOT EXISTS(
   SELECT 1 FROM privado.cuota_cargos c WHERE c.periodo=r.periodo_cuota
   AND c.id_unidad IS NOT DISTINCT FROM u.id_unidad AND c.cerrado
  ) THEN
   INSERT INTO privado.cuota_cargos(periodo,id_usuario,id_unidad,importe)
   VALUES(r.periodo_cuota,u.id_usuario,u.id_unidad,1000) ON CONFLICT DO NOTHING;
   GET DIAGNOSTICS filas=ROW_COUNT;
   IF filas>0 THEN
    INSERT INTO privado.cuota_cuentas(id_usuario,id_ciclo) VALUES(u.id_usuario,u.id_ciclo)
    ON CONFLICT(id_usuario,id_ciclo) DO UPDATE SET version=privado.cuota_cuentas.version+1;
   END IF;
  END IF;
 END LOOP;
END $function$;

CREATE OR REPLACE FUNCTION privado.incrementar_version_perfil()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  NEW.version_perfil := OLD.version_perfil + 1;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION privado.instruye_curso(p_curso uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN public.usuarios u ON u.id_usuario=c.id_instructor
  WHERE c.id=p_curso AND u.id_usuario=privado.mi_id() AND u.es_activo AND u.rol IN ('consejero','directiva'));
$function$;

CREATE OR REPLACE FUNCTION privado.limitar_solicitudes()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; v_sal text; conexion text; v_clave text; en_hora int; en_dia int; total int; BEGIN
 -- Solo lo que llega por la página; una carga manual desde el SQL Editor no se limita.
 IF nullif(current_setting('request.headers',true),'') IS NULL THEN RETURN NEW;END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('solicitudes_ingreso',40));
 -- La misma solicitud enviada otra vez no crea una segunda pendiente.
 IF EXISTS(SELECT 1 FROM public.solicitudes_ingreso s WHERE s.estado='Pendiente' AND lower(s.correo) IS NOT DISTINCT FROM lower(NEW.correo)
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
END $function$;

CREATE OR REPLACE FUNCTION privado.marcar_avance(p_curso uuid, p_completos uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF EXISTS(SELECT 1 FROM unnest(p_completos) x WHERE NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_curso AND a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los marcados no es alumno de este curso.' USING ERRCODE='22023';END IF;
 UPDATE privado.especialidad_alumnos SET completo=id_usuario=ANY(coalesce(p_completos,'{}')) WHERE id_curso=p_curso;
END $function$;

CREATE OR REPLACE FUNCTION privado.mi_clase()
 RETURNS TABLE(id_clase uuid, rol text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT i.id_clase,u.rol::text FROM public.usuarios u JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo
 WHERE u.id_usuario=privado.mi_id() AND u.es_activo AND i.activo AND i.rol=u.rol AND i.id_clase IS NOT NULL AND i.fecha_incorporacion<=CURRENT_DATE;
$function$;

CREATE OR REPLACE FUNCTION privado.mi_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT u.id_usuario
  FROM privado.cuentas_miembros cm
  JOIN public.usuarios u ON u.id_usuario = cm.id_usuario
  WHERE cm.auth_id = (SELECT auth.uid())
    AND u.es_activo = TRUE;
$function$;

CREATE OR REPLACE FUNCTION privado.nombre_de(p_usuario uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT btrim(u.nombres||' '||u.apellido) FROM public.usuarios u WHERE u.id_usuario=p_usuario;
$function$;

CREATE OR REPLACE FUNCTION privado.organizacion_guardar_025(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE foto text:=nullif(btrim(p_datos->>'url_foto'),''); BEGIN
 IF p_accion IN ('unidad','identidad') AND p_datos ? 'url_foto' THEN
 IF foto IS NOT NULL AND (length(foto)>500 OR foto !~ '^img/unidades/[A-Za-z0-9_-]+\.(webp|png|jpg|jpeg)$') THEN
 RAISE EXCEPTION 'La foto debe ser una ruta img/unidades/archivo.webp, png o jpg.' USING ERRCODE='22023'; END IF;
 END IF;
 -- Conserva validación de rol/unidad, ciclo, versión, bitácora y campos de identidad.
 PERFORM public.organizacion_guardar_023(p_accion,p_datos);
 IF p_accion IN ('unidad','identidad') AND p_datos ? 'url_foto' THEN
 UPDATE public.unidades SET url_foto=foto,foto_path=NULL WHERE id_unidad=(p_datos->>'id')::uuid;
 END IF;
END $function$;

CREATE OR REPLACE FUNCTION privado.organizacion_guardar_036(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; nuevo uuid; u public.usuarios%ROWTYPE; i privado.inscripciones%ROWTYPE; dia date; anio int; ids uuid[]; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() AND p_accion IN ('inscribir','baja','ciclo','asignar') THEN RAISE EXCEPTION 'Solo Directiva administra inscripciones y ciclos.' USING ERRCODE='42501'; END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'Cambió el ciclo. Actualiza.' USING ERRCODE='40001';END IF;
 IF p_accion='ciclo' THEN
 IF ciclo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'Finaliza y publica el ciclo actual antes de iniciar otro.' USING ERRCODE='22023'; END IF;
 IF jsonb_typeof(p_datos->'integrantes') IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Selecciona los integrantes del nuevo ciclo.' USING ERRCODE='22023';END IF;
 SELECT coalesce(array_agg(value::uuid),'{}') INTO ids FROM jsonb_array_elements_text(p_datos->'integrantes');
 IF EXISTS(SELECT 1 FROM unnest(ids) x WHERE NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=x AND es_activo)) THEN RAISE EXCEPTION 'Selecciona integrantes activos en el club.' USING ERRCODE='22023';END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
 SELECT id_ciclo INTO nuevo FROM public.ciclos WHERE es_activo;
 FOR u IN SELECT * FROM public.usuarios WHERE id_usuario=ANY(ids) LOOP
 UPDATE public.usuarios SET id_ciclo=nuevo WHERE id_usuario=u.id_usuario;
 INSERT INTO privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) VALUES(u.id_usuario,nuevo,u.rol,true,make_date((p_datos->>'anio')::int,1,1));
 INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde) VALUES(u.id_usuario,nuevo,make_date((p_datos->>'anio')::int,1,1));
 END LOOP;
 -- Invalida pendientes de otro ciclo sin modificar sus movimientos históricos.
 UPDATE privado.cuota_epoca SET token=gen_random_uuid(),exigir=true WHERE unica=true;
 RETURN;
 ELSIF p_accion IN ('inscribir','baja') THEN
 IF ciclo IS NULL THEN RAISE EXCEPTION 'Crea primero un ciclo en Administración.' USING ERRCODE='22023';END IF;
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=(p_datos->>'id')::uuid FOR UPDATE;
 IF u.id_usuario IS NULL OR u.version_perfil IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'El integrante cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 SELECT * INTO i FROM privado.inscripciones WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 dia:=coalesce(nullif(p_datos->>'fecha','')::date,hoy);
 IF dia<make_date(anio,1,1) OR dia>make_date(anio,12,31) THEN RAISE EXCEPTION 'La fecha debe pertenecer al ciclo.' USING ERRCODE='22023';END IF;
 IF p_accion='inscribir' THEN
 IF NOT u.es_activo OR coalesce(i.activo,false) THEN RAISE EXCEPTION 'El integrante debe estar activo en el club y sin inscripción activa.' USING ERRCODE='22023';END IF;
 IF i.fecha_baja IS NOT NULL AND dia<i.fecha_baja THEN RAISE EXCEPTION 'La reincorporación no puede preceder a la baja.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) VALUES(u.id_usuario,ciclo,CASE WHEN u.rol='capitan' THEN 'conquistador' ELSE u.rol END,true,dia)
 ON CONFLICT(id_usuario,id_ciclo) DO UPDATE SET activo=true,fecha_baja=NULL;
 INSERT INTO privado.inscripcion_tramos(id_usuario,id_ciclo,desde) VALUES(u.id_usuario,ciclo,dia);
 IF u.rol<>'directiva' AND coalesce(p_datos->>'rol','conquistador') NOT IN ('conquistador','consejero','capitan','directiva') THEN RAISE EXCEPTION 'Selecciona un cargo válido.' USING ERRCODE='22023';END IF;
 UPDATE public.usuarios SET id_ciclo=ciclo,id_unidad=CASE WHEN u.rol='directiva' OR p_datos->>'rol'='directiva' THEN NULL ELSE nullif(p_datos->>'unidad','')::uuid END,id_clase=CASE WHEN u.rol='directiva' OR p_datos->>'rol'='directiva' THEN NULL ELSE nullif(p_datos->>'clase','')::uuid END,rol=CASE WHEN u.rol='directiva' THEN 'directiva' ELSE coalesce(p_datos->>'rol','conquistador') END WHERE id_usuario=u.id_usuario;
 PERFORM privado.incorporar_integrante_pendientes(u.id_usuario,dia);
 ELSE
 IF NOT coalesce(i.activo,false) OR dia<>hoy OR dia<i.fecha_incorporacion THEN RAISE EXCEPTION 'La baja se registra con fecha de hoy, dentro de una inscripción activa.' USING ERRCODE='22023';END IF;
 -- No se borran reuniones evaluadas ni pagos. Requieren revisión antes de dar de baja.
 IF EXISTS(SELECT 1 FROM privado.competencia_marcas m JOIN privado.reuniones r ON r.id=m.reunion WHERE m.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia)
 OR EXISTS(SELECT 1 FROM privado.cuota_aplicaciones a JOIN privado.cuota_cargos c ON c.periodo=a.periodo AND c.id_usuario=a.id_usuario JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia)
 OR EXISTS(SELECT 1 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia AND c.cerrado)
 OR EXISTS(SELECT 1 FROM privado.convocados c JOIN privado.reuniones r ON r.id=c.reunion WHERE c.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia AND (r.estado='cerrada' OR c.estado<>'falta')) THEN RAISE EXCEPTION 'Hay registros desde esa fecha. Elige una baja posterior para conservarlos.' USING ERRCODE='22023'; END IF;
 DELETE FROM privado.convocados c USING privado.reuniones r WHERE c.reunion=r.id AND c.id_usuario=u.id_usuario AND r.id_ciclo=ciclo AND r.fecha>=dia AND r.estado='borrador';
 DELETE FROM privado.cuota_cargos c USING privado.cuota_periodos p WHERE c.periodo=p.id AND c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND p.fecha>=dia AND NOT c.cerrado;
 DELETE FROM privado.unidades_revisadas g USING privado.reuniones r WHERE g.reunion=r.id AND r.id_ciclo=ciclo AND r.fecha>=dia AND r.estado='borrador' AND NOT EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=r.id AND coalesce(c.id_unidad::text,'sin-unidad')=g.clave);
 UPDATE privado.reuniones SET version=version+1 WHERE id_ciclo=ciclo AND fecha>=dia AND estado='borrador';
 UPDATE privado.cuota_cuentas SET version=version+1 WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 UPDATE privado.inscripcion_tramos SET hasta=dia WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo AND hasta IS NULL;
 UPDATE privado.inscripciones SET activo=false,fecha_baja=dia WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 UPDATE public.usuarios SET id_unidad=NULL,id_clase=NULL,rol=CASE WHEN rol='capitan' THEN 'conquistador' ELSE rol END WHERE id_usuario=u.id_usuario;
 END IF;
 INSERT INTO privado.historial_organizacion(auth_id,accion,datos) VALUES(auth.uid(),p_accion,p_datos);RETURN;
 ELSIF p_accion='asignar' AND NOT EXISTS(SELECT 1 FROM privado.inscripciones WHERE id_usuario=(p_datos->>'id')::uuid AND id_ciclo=ciclo AND activo) THEN RAISE EXCEPTION 'Inscribe primero al integrante en el ciclo.' USING ERRCODE='22023';
 END IF;
 IF p_accion='asignar' AND p_datos->>'rol'='directiva' THEN
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=(p_datos->>'id')::uuid FOR UPDATE;
 PERFORM public.admin_guardar_integrante(u.id_usuario,(p_datos->>'version')::bigint,u.nombres,u.apellido,'directiva',NULL,NULL,u.url_foto);
 RETURN;
 END IF;
 PERFORM privado.organizacion_guardar_025(p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.organizacion_panel_025(p_ciclo uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; actor public.usuarios%ROWTYPE; BEGIN
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 ciclo:=coalesce(p_ciclo,(SELECT id_ciclo FROM public.ciclos WHERE es_activo));
 IF ciclo IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND (es_activo OR actor.rol='directiva')) THEN RAISE EXCEPTION 'Ciclo no disponible.' USING ERRCODE='42501'; END IF;
 RETURN jsonb_build_object('id_ciclo',ciclo,'vigente',EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND es_activo),'rol',actor.rol,
 'ciclos',coalesce((SELECT jsonb_agg(to_jsonb(c) ORDER BY anio DESC) FROM public.ciclos c WHERE es_activo OR actor.rol='directiva'),'[]'::jsonb),
 'unidades',coalesce((SELECT jsonb_agg(to_jsonb(u)||jsonb_build_object('editable',privado.editar_unidad(u.id_unidad),
 'asistencia',(SELECT jsonb_build_object('total',count(*),'asistencias',count(*) FILTER(WHERE a.estado='asistencia'),'justificados',count(*) FILTER(WHERE a.estado='justificado'),'faltas',count(*) FILTER(WHERE a.estado='falta'),'porcentaje',CASE WHEN count(*)>0 THEN round(100.0*count(*) FILTER(WHERE a.estado IN ('asistencia','justificado'))/count(*)) ELSE NULL END)
 FROM privado.convocados_asistencia a JOIN privado.reuniones r ON r.id=a.reunion
 WHERE a.id_unidad=u.id_unidad AND r.id_ciclo=ciclo AND r.tipo='regular' AND r.estado='cerrada' AND NOT r.eliminado)) ORDER BY nombre) FROM public.unidades u WHERE id_ciclo=ciclo),'[]'::jsonb),
 'clases',coalesce((SELECT jsonb_agg(to_jsonb(c)||jsonb_build_object('nombre',CASE WHEN EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND es_activo) THEN c.nombre ELSE coalesce((SELECT i.nombre_clase FROM privado.inscripciones i WHERE i.id_ciclo=ciclo AND i.id_clase=c.id_clase LIMIT 1),c.nombre) END) ORDER BY nombre) FROM public.clases c),'[]'::jsonb),
 'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',i.id_usuario,'nombre',u.nombres||' '||u.apellido,'id_unidad',i.id_unidad,'id_clase',i.id_clase,'rol',i.rol,'activo',i.activo,'version',u.version_perfil,'unidad',i.nombre_unidad,'clase',i.nombre_clase) ORDER BY u.apellido,u.nombres)
 FROM privado.inscripciones i JOIN public.usuarios u USING(id_usuario) WHERE i.id_ciclo=ciclo AND (i.activo OR actor.rol='directiva')),'[]'::jsonb));
END $function$;

CREATE OR REPLACE FUNCTION privado.otorgar_especialidad(p_especialidad uuid, p_usuarios uuid[], p_fecha date, p_instructor text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE nuevas uuid[]; BEGIN
 IF p_fecha IS NULL OR p_fecha>(now() AT TIME ZONE 'America/Mexico_City')::date OR p_fecha<DATE '1950-01-01' THEN RAISE EXCEPTION 'Revisa la fecha: no puede ser futura.' USING ERRCODE='22023';END IF;
 IF length(p_instructor)>150 THEN RAISE EXCEPTION 'Usa hasta 150 caracteres en el instructor.' USING ERRCODE='22023';END IF;
 WITH alta AS (INSERT INTO public.conquistador_especialidades(id_usuario,id_especialidad,fecha_obtencion,instructor,otorgada_por,otorgada_en)
  SELECT DISTINCT x,p_especialidad,p_fecha,nullif(btrim(p_instructor),''),privado.mi_id(),now() FROM unnest(p_usuarios) x ON CONFLICT DO NOTHING RETURNING id_usuario)
 SELECT array_agg(id_usuario) INTO nuevas FROM alta;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,id_usuario,datos)
  SELECT privado.mi_id(),'otorgar',p_especialidad,x,jsonb_build_object('integrante',privado.nombre_de(x),'fecha',p_fecha) FROM unnest(nuevas) x;
 RETURN coalesce(cardinality(nuevas),0);
END $function$;

CREATE OR REPLACE FUNCTION privado.pagina_al_cambiar()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF TG_TABLE_NAME='usuarios_salud' THEN PERFORM privado.pagina_anotar('salud',NEW.id_usuario);
 ELSIF TG_TABLE_NAME='invitaciones_cuenta' THEN PERFORM privado.pagina_anotar(CASE NEW.estado WHEN 'Aprobada' THEN 'cuenta_aprobar' ELSE 'cuenta_rechazar' END,NEW.id_usuario);
 ELSE PERFORM privado.pagina_anotar('cargo',NEW.id_usuario,jsonb_build_object('antes',CASE WHEN TG_OP='UPDATE' THEN OLD.rol END,'ahora',NEW.rol));END IF;
 RETURN NULL;
END $function$;

CREATE OR REPLACE FUNCTION privado.pagina_anotar(p_accion text, p_afectado uuid, p_datos jsonb DEFAULT '{}'::jsonb)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
 INSERT INTO privado.pagina_bitacora(autor,accion,afectado,datos) VALUES(privado.mi_id(),p_accion,p_afectado,p_datos) $function$;

CREATE OR REPLACE FUNCTION privado.pagina_integrante(p_id uuid, p_version bigint)
 RETURNS usuarios
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE; BEGIN
 PERFORM privado.exigir_administrador();PERFORM pg_advisory_xact_lock(728401);
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=p_id AND es_activo FOR UPDATE;
 IF u.id_usuario IS NULL THEN RAISE EXCEPTION 'El integrante ya no está activo.' USING ERRCODE='22023';END IF;
 IF p_version IS DISTINCT FROM u.version_perfil THEN RAISE EXCEPTION 'El perfil cambió.' USING ERRCODE='40001';END IF;
 RETURN u;
END $function$;

CREATE OR REPLACE FUNCTION privado.pagina_uso(p_auth uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 RETURN (SELECT jsonb_build_object('entro',greatest(a.last_sign_in_at,(SELECT max(s.updated_at) FROM auth.sessions s WHERE s.user_id=p_auth)),'dispositivos',(SELECT count(*) FROM auth.sessions s WHERE s.user_id=p_auth)) FROM auth.users a WHERE a.id=p_auth);
END $function$;

CREATE OR REPLACE FUNCTION privado.pagos_vigentes(p_datos jsonb)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_agg(CASE WHEN t.falta=1000 THEN t.x||jsonb_build_object('version',privado.cuota_version((t.x->>'id_usuario')::uuid,t.id_ciclo)) ELSE t.x END ORDER BY t.n),'[]'::jsonb)
 FROM (SELECT e.x,e.n,r.id_ciclo,privado.cuota_pendiente(r.periodo_cuota,(e.x->>'id_usuario')::uuid) falta
  FROM jsonb_array_elements(p_datos->'pagos') WITH ORDINALITY e(x,n) JOIN privado.reuniones r ON r.id=(p_datos->>'reunion')::uuid) t
 WHERE t.falta IS NULL OR t.falta>0;
$function$;

CREATE OR REPLACE FUNCTION privado.palabras_nombre(p_texto text)
 RETURNS text[]
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT coalesce(array_agg(DISTINCT w),'{}'::text[]) FROM unnest(regexp_split_to_array(translate(lower(coalesce(p_texto,'')),'áàäâéèëêíìïîóòöôúùüûñÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ','aaaaeeeeiiiioooouuuunaaaaeeeeiiiioooouuuun'),'[^a-z0-9]+')) w
 WHERE length(w)>=2 AND w NOT IN ('de','la','del','los','las');
$function$;

CREATE OR REPLACE FUNCTION privado.participa_ciclo(p_usuario uuid, p_ciclo uuid, p_fecha date)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.inscripcion_tramos t WHERE t.id_usuario=p_usuario AND t.id_ciclo=p_ciclo AND p_fecha>=t.desde AND (t.hasta IS NULL OR p_fecha<t.hasta));
$function$;

CREATE OR REPLACE FUNCTION privado.pase_publicado(p_reunion uuid, p_usuario uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.reuniones r WHERE r.id=p_reunion
   AND r.estado='cerrada' AND privado.ver_convocado(r.id,p_usuario));
$function$;

CREATE OR REPLACE FUNCTION privado.proteger_anio_cerrado()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.falta_administrador() THEN RAISE EXCEPTION 'Solo el administrador de la página reabre un año cerrado.' USING ERRCODE='42501';END IF;
 RETURN OLD;
END $function$;

CREATE OR REPLACE FUNCTION privado.proteger_directiva()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE antes boolean:=false; BEGIN
 IF TG_OP='UPDATE' THEN
  antes:=OLD.rol='directiva';
  IF auth.uid() IS NOT NULL AND (NEW.rol<>'directiva' OR NOT NEW.es_activo) AND EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=NEW.id_usuario) THEN
   RAISE EXCEPTION 'Es administrador de la página. Primero quítale ese permiso.' USING ERRCODE='22023';END IF;
 END IF;
 IF (antes IS DISTINCT FROM (NEW.rol='directiva') OR (antes AND OLD.es_activo<>NEW.es_activo)) AND privado.falta_administrador() THEN
  RAISE EXCEPTION 'Solo el administrador de la página nombra o quita directivos.' USING ERRCODE='42501';END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.publicar_reunion(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  r privado.reuniones%ROWTYPE;
  c RECORD;
  anterior public.asistencias%ROWTYPE;
  registro UUID;
BEGIN
  SELECT * INTO r
  FROM privado.reuniones
  WHERE id = p_id;

  FOR c IN
    SELECT *
    FROM privado.convocados_asistencia
    WHERE reunion = p_id
    ORDER BY id_usuario
  LOOP
    SELECT * INTO anterior
    FROM public.asistencias
    WHERE id_usuario = c.id_usuario AND id_reunion = r.id
    FOR UPDATE;

    IF anterior.id_asistencia IS NOT NULL
       AND anterior.id_ciclo <> r.id_ciclo THEN
      RAISE EXCEPTION 'Existe un registro de otro ciclo en esta fecha.'
        USING ERRCODE = '22023';
    END IF;

    INSERT INTO public.asistencias (
      id_usuario, id_ciclo, fecha, estado, id_reunion
    )
    VALUES (
      c.id_usuario, r.id_ciclo, r.fecha, c.estado, r.id
    )
    ON CONFLICT (id_reunion, id_usuario)
    DO UPDATE SET
      estado = excluded.estado,
      version = public.asistencias.version + 1
    WHERE public.asistencias.estado IS DISTINCT FROM excluded.estado
    RETURNING id_asistencia INTO registro;

    IF registro IS NOT NULL THEN
      INSERT INTO privado.historial_asistencias (
        id_asistencia, auth_id, estado_anterior, estado_nuevo
      )
      VALUES (
        registro, auth.uid(), anterior.estado, c.estado
      );
    END IF;
  END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION privado.puede_ver_asistencia(p_usuario uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.usuarios actor
    JOIN privado.cuentas_miembros cuenta
      ON cuenta.id_usuario = actor.id_usuario
    JOIN public.usuarios destino
      ON destino.id_usuario = p_usuario
    WHERE cuenta.auth_id = (SELECT auth.uid())
      AND actor.es_activo
      AND (
        actor.rol = 'directiva'
        OR actor.id_usuario = destino.id_usuario
        OR (
          actor.rol IN ('capitan', 'consejero')
          AND actor.id_unidad = destino.id_unidad
          AND actor.id_ciclo = destino.id_ciclo
        )
      )
  );
$function$;

CREATE OR REPLACE FUNCTION privado.puede_ver_personales(p_usuario uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT privado.acceso_expediente(p_usuario) IS NOT NULL;
$function$;

CREATE OR REPLACE FUNCTION privado.registrar_publicacion_resultados()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ranking jsonb; BEGIN
 IF TG_OP='INSERT' THEN
 ranking:=privado.competencia_ranking(NEW.id_ciclo,NEW.desde,NEW.hasta,true);
 IF TG_TABLE_NAME='competencia_cortes' THEN
 INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,corte,publicado_hasta,ganadores)
 VALUES(NEW.id_ciclo,NEW.nombre,NEW.desde,NEW.hasta,false,NEW.id,NEW.publicado_hasta,privado.ganadores_periodo(ranking));
 ELSE
 INSERT INTO privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,ganadores)
 VALUES(NEW.id_ciclo,'Ciclo '||(SELECT anio FROM public.ciclos WHERE id_ciclo=NEW.id_ciclo),NEW.desde,NEW.hasta,true,privado.ganadores_periodo(ranking));
 END IF;
 ELSIF TG_TABLE_NAME='competencia_cortes' THEN
 IF TG_OP='DELETE' THEN UPDATE privado.resultados_publicaciones SET retirado_en=now() WHERE corte=OLD.id;
 ELSE UPDATE privado.resultados_publicaciones SET publicado_hasta=NEW.publicado_hasta WHERE corte=NEW.id;END IF;
 ELSE UPDATE privado.resultados_publicaciones SET retirado_en=now() WHERE id_ciclo=OLD.id_ciclo AND anual AND retirado_en IS NULL;
 END IF;
 RETURN coalesce(NEW,OLD);
END $function$;

CREATE OR REPLACE FUNCTION privado.resolver_solicitud_base_035(p_solicitud uuid, p_accion text, p_nombres text DEFAULT NULL::text, p_apellido text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; miembro uuid;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva puede gestionar solicitudes.' USING ERRCODE='42501'; END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023'; END IF;
 IF p_accion NOT IN ('Aceptar','Rechazar') OR p_accion IS NULL THEN RAISE EXCEPTION 'Acción inválida.' USING ERRCODE='22023'; END IF;
 IF s.estado<>'Pendiente' THEN RETURN s.id_usuario; END IF;
 IF p_accion='Aceptar' THEN
 miembro:=gen_random_uuid();
 PERFORM public.admin_guardar_integrante(miembro,NULL,p_nombres,p_apellido,'conquistador',NULL,NULL,NULL);
 UPDATE privado.usuarios_contacto SET nombre_tutor=s.nombre_tutor,celular_tutor=s.telefono WHERE id_usuario=miembro;
 END IF;
 UPDATE public.solicitudes_ingreso SET estado=CASE WHEN p_accion='Aceptar' THEN 'Aceptada' ELSE 'Rechazada' END,
 resuelto_en=now(),resuelto_por=(SELECT id_usuario FROM privado.cuentas_miembros WHERE auth_id=auth.uid()),id_usuario=miembro WHERE id=s.id;
 RETURN miembro;
END $function$;

CREATE OR REPLACE FUNCTION privado.reto_filas(p_reto uuid)
 RETURNS TABLE(id_usuario uuid, nombre text, id_unidad uuid, unidad text, valor bigint)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT u.id_usuario,u.nombres||' '||u.apellido,un.id_unidad,un.nombre::text,
  CASE WHEN t.fuente='manual' THEN (SELECT coalesce(sum(a.cantidad),0) FROM privado.reto_avances a WHERE a.reto=t.id AND a.id_usuario=u.id_usuario AND a.quitado_en IS NULL)
  ELSE (SELECT count(*) FROM public.asistencias a JOIN privado.reuniones r ON r.id=a.id_reunion WHERE a.id_usuario=u.id_usuario AND a.estado='asistencia'
   AND r.id_ciclo=t.id_ciclo AND r.tipo='regular' AND r.estado='cerrada' AND NOT r.eliminado AND r.fecha BETWEEN t.desde AND t.hasta) END
 FROM privado.retos t JOIN privado.inscripciones i ON i.id_ciclo=t.id_ciclo AND i.activo AND i.rol IN ('conquistador','capitan','subcapitan')
 JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo LEFT JOIN public.unidades un ON un.id_unidad=i.id_unidad AND un.es_activa
 WHERE t.id=p_reto AND t.filas IS NULL AND (t.tipo='integrante' OR un.id_unidad IS NOT NULL)
 UNION ALL
 SELECT f.* FROM privado.retos t CROSS JOIN LATERAL jsonb_to_recordset(t.filas) AS f(id_usuario uuid,nombre text,id_unidad uuid,unidad text,valor bigint) WHERE t.id=p_reto;
$function$;

CREATE OR REPLACE FUNCTION privado.reto_ganadores(p_reto uuid)
 RETURNS uuid[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(array_agg(g.id ORDER BY g.id),'{}') FROM (
  SELECT f.id_unidad id FROM privado.retos t CROSS JOIN LATERAL privado.reto_filas(t.id) f WHERE t.id=p_reto AND t.tipo='unidad' GROUP BY f.id_unidad,t.meta HAVING sum(f.valor)>=t.meta*count(*)
  UNION ALL SELECT f.id_usuario FROM privado.retos t CROSS JOIN LATERAL privado.reto_filas(t.id) f WHERE t.id=p_reto AND t.tipo='integrante' AND f.valor>=t.meta) g;
$function$;

CREATE OR REPLACE FUNCTION privado.reto_reuniones()
 RETURNS TABLE(id uuid, nombre text, fecha date)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT r.id,r.nombre,r.fecha FROM privado.reuniones r JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN privado.competencia_hojas h ON h.reunion=r.id
 WHERE r.tipo='regular' AND NOT r.eliminado AND NOT r.importada AND r.estado<>'anulada'
 AND NOT EXISTS(SELECT 1 FROM privado.competencia_cortes k WHERE k.id_ciclo=r.id_ciclo AND r.fecha BETWEEN k.desde AND k.hasta)
 AND NOT EXISTS(SELECT 1 FROM privado.competencia_finales f WHERE f.id_ciclo=r.id_ciclo);
$function$;

CREATE OR REPLACE FUNCTION privado.reto_unidad_consejero()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT i.id_unidad FROM privado.inscripciones i JOIN public.ciclos c ON c.id_ciclo=i.id_ciclo AND c.es_activo
 JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo AND u.rol=i.rol
 WHERE i.id_usuario=privado.mi_id() AND i.activo AND i.rol='consejero';
$function$;

CREATE OR REPLACE FUNCTION privado.reunion_integrada_guardar_025(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; a privado.competencia_operaciones%ROWTYPE; x jsonb; BEGIN
IF p_accion NOT IN ('capitan_cobrar','capitan_justificar') THEN PERFORM public.reunion_integrada_guardar_022(p_operacion,p_accion,p_datos);RETURN;END IF;
PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
SELECT * INTO r FROM privado.reuniones WHERE id=(p_datos->>'reunion')::uuid;
IF u.rol IS DISTINCT FROM 'capitan' OR u.id_unidad IS NULL OR r.id IS NULL OR r.id_ciclo<>u.id_ciclo OR r.eliminado OR r.estado='anulada' THEN RAISE EXCEPTION 'Sin permiso para esta reunión.' USING ERRCODE='42501';END IF;
SELECT * INTO a FROM privado.competencia_operaciones WHERE id=p_operacion;
IF FOUND THEN IF a.auth_id IS DISTINCT FROM auth.uid() OR a.accion<>p_accion OR a.datos<>p_datos THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';END IF;RETURN;END IF;
IF p_accion='capitan_justificar' THEN
PERFORM public.reunion_accion(r.id,(p_datos->>'version_reunion')::bigint,'justificar',p_datos);
ELSE
IF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=r.id AND cerrado) THEN RAISE EXCEPTION 'Reunión cerrada.' USING ERRCODE='22023';END IF;
FOR x IN SELECT value FROM jsonb_array_elements(p_datos->'pagos') LOOP
IF (x->>'importe')::int IS DISTINCT FROM 1000 OR NOT EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND c.id_usuario=(x->>'id_usuario')::uuid AND c.id_unidad=u.id_unidad) THEN RAISE EXCEPTION 'Cobro inválido.' USING ERRCODE='42501';END IF;
PERFORM public.cuotas_operar(gen_random_uuid(),'pago',x||jsonb_build_object('id_ciclo',r.id_ciclo,'epoca',p_datos->'epoca','periodos',jsonb_build_array(r.periodo_cuota),'fecha',(now() AT TIME ZONE 'America/Mexico_City')::date));
END LOOP;END IF;
INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION privado.reuniones_unidad_visibles(p_puntajes boolean)
 RETURNS SETOF privado.reuniones
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 WITH actor AS (SELECT * FROM public.usuarios WHERE id_usuario=privado.mi_id() AND es_activo),
 elegibles AS (
 SELECT r.*, CASE WHEN p_puntajes THEN coalesce(h.cerrado,false) ELSE r.estado='cerrada' END finalizada
 FROM privado.reuniones r JOIN public.ciclos ci ON ci.id_ciclo=r.id_ciclo AND ci.es_activo
 LEFT JOIN privado.competencia_hojas h ON h.reunion=r.id
 WHERE r.tipo='regular' AND NOT r.eliminado AND NOT r.importada AND r.estado<>'anulada'
 AND EXISTS(SELECT 1 FROM privado.convocados_asistencia c,actor a WHERE c.reunion=r.id AND a.id_ciclo=r.id_ciclo
 AND (a.id_unidad IS NOT NULL AND c.id_unidad=a.id_unidad OR a.id_unidad IS NULL AND c.id_usuario=a.id_usuario))
 ), ultima AS (SELECT id FROM elegibles WHERE finalizada ORDER BY fecha DESC,hora DESC,numero DESC,id DESC LIMIT 1)
 SELECT r.* FROM privado.reuniones r JOIN elegibles e ON e.id=r.id WHERE NOT e.finalizada OR e.id=(SELECT id FROM ultima);
$function$;

CREATE OR REPLACE FUNCTION privado.revisar_solicitud_ficha()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NEW.ficha IS NOT NULL THEN
  NEW.ficha:=privado.ficha_normalizar(NEW.ficha);
  IF NOT privado.ficha_respondida(NEW.ficha) THEN RAISE EXCEPTION 'Responde todas las preguntas de la ficha de salud.' USING ERRCODE='22023';END IF;
 END IF;
 NEW.correo:=nullif(lower(btrim(NEW.correo)),'');
 NEW.parentesco:=nullif(btrim(NEW.parentesco),'');NEW.iglesia:=nullif(btrim(NEW.iglesia),'');
 NEW.domicilio_calle:=nullif(btrim(NEW.domicilio_calle),'');NEW.domicilio_ciudad:=nullif(btrim(NEW.domicilio_ciudad),'');
 NEW.domicilio_estado:=nullif(btrim(NEW.domicilio_estado),'');NEW.domicilio_cp:=nullif(btrim(NEW.domicilio_cp),'');
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.revisar_telefonos()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION privado.sin_cuotas(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ids jsonb; BEGIN
 IF jsonb_typeof(p->'captura') IS DISTINCT FROM 'object' OR EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=privado.mi_id() AND rol IN ('directiva','capitan','subcapitan')) THEN RETURN p;END IF;
 SELECT coalesce(jsonb_agg(k->'id'),'[]'::jsonb) INTO ids FROM jsonb_array_elements(p->'captura'->'criterios') k WHERE k->>'fuente'='cuota';
 RETURN jsonb_set(p,'{captura}',(p->'captura')||jsonb_build_object(
  'criterios',(SELECT coalesce(jsonb_agg(k ORDER BY n),'[]'::jsonb) FROM jsonb_array_elements(p->'captura'->'criterios') WITH ORDINALITY x(k,n) WHERE k->>'fuente'<>'cuota'),
  'integrantes',(SELECT coalesce(jsonb_agg(u||jsonb_build_object('cobra',false,'automaticos',(SELECT coalesce(jsonb_agg(a),'[]'::jsonb) FROM jsonb_array_elements(u->'automaticos') a WHERE NOT ids @> jsonb_build_array(a))) ORDER BY n),'[]'::jsonb) FROM jsonb_array_elements(p->'captura'->'integrantes') WITH ORDINALITY x(u,n))));
END $function$;

CREATE OR REPLACE FUNCTION privado.sincronizar_inscripcion()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 UPDATE privado.inscripciones SET id_unidad=NEW.id_unidad,id_clase=NEW.id_clase,rol=NEW.rol,
 nombre_unidad=(SELECT nombre FROM public.unidades WHERE id_unidad=NEW.id_unidad),
 nombre_clase=(SELECT nombre FROM public.clases WHERE id_clase=NEW.id_clase)
 WHERE id_usuario=NEW.id_usuario AND id_ciclo=NEW.id_ciclo AND activo;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.solicitud_copiar(p_solicitud uuid, p_usuario uuid, p_solo_vacios boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; f jsonb; vacia boolean; BEGIN
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud;
 IF NOT FOUND THEN RETURN;END IF;
 INSERT INTO privado.usuarios_contacto(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 UPDATE privado.usuarios_contacto SET
  telefono_casa=CASE WHEN p_solo_vacios AND telefono_casa IS NOT NULL THEN telefono_casa ELSE coalesce(s.telefono_casa,telefono_casa) END,
  emergencia_parentesco=CASE WHEN p_solo_vacios AND emergencia_parentesco IS NOT NULL THEN emergencia_parentesco ELSE coalesce(s.parentesco,emergencia_parentesco) END,
  domicilio_calle=CASE WHEN p_solo_vacios AND domicilio_calle IS NOT NULL THEN domicilio_calle ELSE coalesce(s.domicilio_calle,domicilio_calle) END,
  domicilio_ciudad=CASE WHEN p_solo_vacios AND domicilio_ciudad IS NOT NULL THEN domicilio_ciudad ELSE coalesce(s.domicilio_ciudad,domicilio_ciudad) END,
  domicilio_estado=CASE WHEN p_solo_vacios AND domicilio_estado IS NOT NULL THEN domicilio_estado ELSE coalesce(s.domicilio_estado,domicilio_estado) END,
  domicilio_cp=CASE WHEN p_solo_vacios AND domicilio_cp IS NOT NULL THEN domicilio_cp ELSE coalesce(s.domicilio_cp,domicilio_cp) END,
  bautizado=CASE WHEN p_solo_vacios AND bautizado IS NOT NULL THEN bautizado ELSE coalesce(s.bautizado,bautizado) END,
  iglesia=CASE WHEN p_solo_vacios AND iglesia IS NOT NULL THEN iglesia ELSE coalesce(s.iglesia,iglesia) END
 WHERE id_usuario=p_usuario;
 IF s.ficha IS NULL THEN RETURN;END IF;
 f:=privado.ficha_normalizar(s.ficha);
 INSERT INTO privado.usuarios_salud(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 SELECT x.seguro IS NULL AND x.padecimientos IS NULL AND x.alergias IS NULL AND x.alergia_medicamentos IS NULL AND x.medicamentos IS NULL AND x.historial IS NULL
  INTO vacia FROM privado.usuarios_salud x WHERE x.id_usuario=p_usuario FOR UPDATE;
 IF p_solo_vacios AND NOT vacia THEN RETURN;END IF;
 UPDATE privado.usuarios_salud SET seguro=f->>'seguro',padecimientos=f->>'padecimientos',alergias=f->>'alergias',alergia_medicamentos=f->>'alergia_medicamentos',
  medicamentos=f->>'medicamentos',tipo_sangre=coalesce(f->>'tipo_sangre',tipo_sangre),historial=ARRAY(SELECT jsonb_array_elements_text(f->'historial')),historial_otro=f->>'historial_otro',
  origen='solicitud',aceptada_en=s.privacidad_aceptada_en,version=version+1,actualizado_en=now(),actualizado_por=privado.mi_id()
 WHERE id_usuario=p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION privado.telefono_comparable(p_texto text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT nullif(right(regexp_replace(coalesce(p_texto,''),'[^0-9]','','g'),10),'');
$function$;

CREATE OR REPLACE FUNCTION privado.telefono_mexico(p_texto text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 SELECT CASE WHEN n ~ '^[0-9]{10}$' THEN substr(n,1,3)||' '||substr(n,4,3)||' '||substr(n,7,2)||' '||substr(n,9,2) END
 FROM (SELECT CASE WHEN d ~ '^(52|521)[0-9]{10}$' THEN right(d,10) ELSE d END n
  FROM (SELECT regexp_replace(coalesce(p_texto,''),'[^0-9]','','g') d) x) y;
$function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_escribir(p_accion text, p_datos jsonb)
 RETURNS ciclos
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva administra la tesorería.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728455);
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 IF c.id_ciclo IS NULL THEN RAISE EXCEPTION 'Abre primero un ciclo.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.tesoreria_bitacora(autor,accion,datos) VALUES(privado.mi_id(),p_accion,p_datos);
 RETURN c;
END $function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_fecha_valida(p_fecha date, p_anio integer)
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF p_fecha IS NULL OR p_fecha>(now() AT TIME ZONE 'America/Mexico_City')::date OR p_fecha<make_date(p_anio-1,1,1) THEN RAISE EXCEPTION 'Revisa la fecha: no puede ser futura ni tan antigua.' USING ERRCODE='22023';END IF;
END $function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_inscrito(p_usuario uuid, p_ciclo uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.inscripciones i JOIN public.usuarios u ON u.id_usuario=i.id_usuario AND u.es_activo WHERE i.id_usuario=p_usuario AND i.id_ciclo=p_ciclo AND i.activo AND i.rol<>'directiva');
$function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_pagado_cobro(p_cobro uuid, p_usuario uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.cobro=p_cobro AND p.id_usuario=p_usuario;
$function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_pagado_encargo(p_encargo uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.encargo=p_encargo;
$function$;

CREATE OR REPLACE FUNCTION privado.tesoreria_total_encargo(p_encargo uuid)
 RETURNS bigint
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(sum(z.cantidad*z.precio),0) FROM privado.tesoreria_piezas z WHERE z.encargo=p_encargo;
$function$;

CREATE OR REPLACE FUNCTION privado.turno_agregar(p_ciclo uuid, p_reunion uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ultimo integer; sigue uuid; BEGIN
 SELECT o.orden INTO ultimo FROM privado.turnos t LEFT JOIN privado.turnos_orden o ON o.id_unidad=t.toca WHERE t.id_ciclo=p_ciclo ORDER BY t.posicion DESC LIMIT 1;
 SELECT o.id_unidad INTO sigue FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) WHERE u.id_ciclo=p_ciclo AND u.es_activa
 ORDER BY (o.orden>coalesce(ultimo,-1)) DESC,o.orden,o.id_unidad LIMIT 1;
 IF sigue IS NOT NULL THEN
  INSERT INTO privado.turnos(id_ciclo,posicion,toca,id_unidad,id_reunion) SELECT p_ciclo,coalesce(max(posicion),0)+1,sigue,sigue,p_reunion FROM privado.turnos WHERE id_ciclo=p_ciclo;
 END IF;
 RETURN sigue;
END $function$;

CREATE OR REPLACE FUNCTION privado.turno_pasado(p_reunion uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM privado.reuniones WHERE id=p_reunion AND fecha<(now() AT TIME ZONE 'America/Mexico_City')::date);
$function$;

CREATE OR REPLACE FUNCTION privado.turnos_al_cambiar()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN PERFORM privado.turnos_repartir();RETURN NULL;END $function$;

CREATE OR REPLACE FUNCTION privado.turnos_repartir(p_rehacer boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; rehacer boolean:=p_rehacer; fila integer[]; r record; BEGIN
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL THEN RETURN;END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('turnos',52));
 DELETE FROM privado.turnos_orden o USING public.unidades u WHERE u.id_unidad=o.id_unidad AND u.id_ciclo=ciclo AND NOT u.es_activa;
 rehacer:=rehacer OR FOUND;
 INSERT INTO privado.turnos_orden(id_unidad,orden)
 SELECT u.id_unidad,(SELECT coalesce(max(orden),0) FROM privado.turnos_orden)+row_number() OVER(ORDER BY u.nombre,u.id_unidad)
 FROM public.unidades u WHERE u.id_ciclo=ciclo AND u.es_activa AND NOT EXISTS(SELECT 1 FROM privado.turnos_orden o WHERE o.id_unidad=u.id_unidad);
 rehacer:=rehacer OR FOUND;
 IF rehacer THEN DELETE FROM privado.turnos WHERE id_ciclo=ciclo AND (id_reunion IS NULL OR NOT privado.turno_pasado(id_reunion));
 ELSE UPDATE privado.turnos SET id_reunion=NULL WHERE id_ciclo=ciclo AND id_reunion IS NOT NULL AND NOT privado.turno_pasado(id_reunion);END IF;
 SELECT coalesce(array_agg(posicion ORDER BY posicion),'{}') INTO fila FROM privado.turnos WHERE id_ciclo=ciclo AND id_reunion IS NULL;
 FOR r IN SELECT m.id,row_number() OVER(ORDER BY m.fecha,m.hora,m.numero) n FROM privado.reuniones m
  WHERE m.id_ciclo=ciclo AND m.tipo='regular' AND m.estado<>'anulada' AND NOT m.eliminado AND NOT privado.turno_pasado(m.id) ORDER BY n LOOP
  IF r.n<=cardinality(fila) THEN UPDATE privado.turnos SET id_reunion=r.id WHERE id_ciclo=ciclo AND posicion=fila[r.n];
  ELSE PERFORM privado.turno_agregar(ciclo,r.id);END IF;
 END LOOP;
END $function$;

CREATE OR REPLACE FUNCTION privado.validar_cierre(p_clase uuid, p_usuarios uuid[])
 RETURNS void
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF coalesce(cardinality(p_usuarios),0) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Marca quién terminó la clase.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM unnest(p_usuarios) u WHERE NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=u)) THEN RAISE EXCEPTION 'Uno de los integrantes ya no está en esta clase.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.clases_terminadas t WHERE t.id_clase=p_clase AND t.id_usuario=ANY(p_usuarios)) THEN RAISE EXCEPTION 'Alguien de la lista ya terminó esta clase.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION privado.validar_fecha_inscripciones()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NEW.fecha<>OLD.fecha AND (EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE reunion=OLD.id)
 OR EXISTS(SELECT 1 FROM privado.convocados c WHERE c.reunion=OLD.id AND NOT privado.participa_ciclo(c.id_usuario,NEW.id_ciclo,NEW.fecha))) THEN
 RAISE EXCEPTION 'La nueva fecha cambia inscripciones o puntajes registrados. Cancela la actividad y programa otra para conservar el historial.' USING ERRCODE='22023';END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.validar_inscripcion()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM pg_advisory_xact_lock(728403);
 IF NEW.id_ciclo IS NULL THEN
  NEW.id_unidad:=NULL;NEW.id_clase:=NULL;
  RETURN NEW;
 END IF;
 IF NEW.id_unidad IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.unidades WHERE id_unidad=NEW.id_unidad AND id_ciclo=NEW.id_ciclo AND es_activa) THEN
 RAISE EXCEPTION 'Selecciona una unidad activa del ciclo actual.' USING ERRCODE='22023'; END IF;
 IF NEW.id_clase IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=NEW.id_clase AND es_activa) THEN
 RAISE EXCEPTION 'Selecciona una clase activa.' USING ERRCODE='22023'; END IF;
 IF NEW.es_activo AND NEW.rol='capitan' AND NEW.id_unidad IS NULL THEN
 RAISE EXCEPTION 'Asigna una unidad al capitán.' USING ERRCODE='22023'; END IF;
 IF NEW.es_activo AND NEW.rol='capitan' AND (SELECT count(*) FROM privado.inscripciones i WHERE i.id_ciclo=NEW.id_ciclo AND i.id_unidad=NEW.id_unidad AND i.rol='capitan' AND i.activo AND i.id_usuario<>NEW.id_usuario)>=2 THEN
 RAISE EXCEPTION 'La unidad ya tiene dos capitanes. Revoca un cargo antes de nombrar otro.' USING ERRCODE='23505'; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.validar_periodo_026()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE anio int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 SELECT c.anio INTO anio FROM public.ciclos c WHERE c.id_ciclo=NEW.id_ciclo;
 IF NEW.desde<make_date(anio,1,1) OR NEW.hasta>make_date(anio,12,31) OR NEW.hasta<NEW.desde THEN RAISE EXCEPTION 'Las fechas del periodo deben estar dentro del ciclo.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos p WHERE p.id_ciclo=NEW.id_ciclo AND p.id<>NEW.id AND p.desde<=NEW.hasta AND p.hasta>=NEW.desde) THEN RAISE EXCEPTION 'Las fechas ya pertenecen a otro periodo.' USING ERRCODE='22023'; END IF;
 RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION privado.ve_material(p_especialidad uuid, p_audiencia text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.usuarios u WHERE u.id_usuario=privado.mi_id() AND u.es_activo AND (u.rol IN ('directiva','consejero') OR p_audiencia='club'
  OR EXISTS(SELECT 1 FROM public.conquistador_especialidades x WHERE x.id_especialidad=p_especialidad AND x.id_usuario=u.id_usuario)
  OR EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN privado.especialidad_alumnos a ON a.id_curso=c.id WHERE c.id_especialidad=p_especialidad AND c.estado IN ('abierto','propuesto') AND a.id_usuario=u.id_usuario)));
$function$;

CREATE OR REPLACE FUNCTION privado.ver_convocado(p_reunion uuid, p_usuario uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.usuarios a JOIN privado.convocados_asistencia c ON c.reunion=p_reunion AND c.id_usuario=p_usuario
 WHERE a.id_usuario=privado.mi_id() AND a.es_activo AND
 (a.rol='directiva' OR (EXISTS(SELECT 1 FROM privado.reuniones_unidad_visibles(false) r WHERE r.id=p_reunion)
 AND (a.id_unidad IS NOT NULL AND a.id_unidad=c.id_unidad OR a.id_unidad IS NULL AND a.id_usuario=p_usuario))));
$function$;

CREATE OR REPLACE FUNCTION privado.vincular_cuenta(p_id_usuario uuid, p_auth_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
    v_auth_actual UUID;
    v_es_activo BOOLEAN;
BEGIN
    IF p_id_usuario IS NULL OR p_auth_id IS NULL THEN
        RAISE EXCEPTION
            'Debes indicar el UUID del miembro y el UUID de su cuenta Auth.';
    END IF;

    SELECT u.es_activo
    INTO v_es_activo
    FROM public.usuarios u
    WHERE u.id_usuario = p_id_usuario
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No existe el miembro indicado.';
    END IF;

    IF NOT v_es_activo THEN
        RAISE EXCEPTION
            'El miembro está inactivo. Revisa su expediente antes de vincularlo.';
    END IF;

    PERFORM 1
    FROM auth.users a
    WHERE a.id = p_auth_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe esa cuenta en Supabase Auth. Créala primero en Authentication > Users.';
    END IF;

    SELECT cm.auth_id
    INTO v_auth_actual
    FROM privado.cuentas_miembros cm
    WHERE cm.id_usuario = p_id_usuario;

    IF FOUND THEN
        IF v_auth_actual = p_auth_id THEN
            RAISE NOTICE 'Esta cuenta ya estaba vinculada al miembro.';
            RETURN;
        END IF;

        RAISE EXCEPTION
            'El miembro ya tiene otra cuenta vinculada. No se reemplazó el vínculo.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM privado.cuentas_miembros cm
        WHERE cm.auth_id = p_auth_id
    ) THEN
        RAISE EXCEPTION
            'Esa cuenta Auth ya pertenece a otro miembro.';
    END IF;

    INSERT INTO privado.cuentas_miembros (id_usuario, auth_id)
    VALUES (p_id_usuario, p_auth_id);

    INSERT INTO privado.historial_vinculaciones (
        id_usuario,
        auth_id,
        accion,
        ejecutado_por
    )
    VALUES (
        p_id_usuario,
        p_auth_id,
        'vincular',
        current_user
    );
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_aceptar_solicitud(p_solicitud uuid, p_nombres text, p_apellido text, p_datos jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; miembro uuid;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.';END IF;
 IF s.estado<>'Pendiente' THEN RETURN s.id_usuario;END IF;
 IF nullif(p_datos->>'fecha_nacimiento','') IS NULL THEN RAISE EXCEPTION 'Indica la fecha de nacimiento.';END IF;
 UPDATE public.solicitudes_ingreso SET nombre_tutor=p_datos->>'nombre_tutor',telefono=p_datos->>'telefono_tutor',
 correo=nullif(lower(btrim(p_datos->>'correo_personal')),''),fecha_nacimiento=nullif(p_datos->>'fecha_nacimiento','')::date,
 telefono_personal=nullif(p_datos->>'telefono_personal',''),mensaje=coalesce(p_datos->>'mensaje','') WHERE id=p_solicitud;
 miembro:=privado.resolver_solicitud_base_035(p_solicitud,'Aceptar',p_nombres,p_apellido);
 PERFORM public.admin_personales(miembro,p_datos||jsonb_build_object('tipo_sangre',NULL));
 PERFORM privado.solicitud_copiar(p_solicitud,miembro,false);
 RETURN miembro;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_contacto_directiva(p_usuario uuid, p_cargo text, p_telefono text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.id_usuario=p_usuario AND u.rol='directiva' AND u.es_activo) THEN
 RAISE EXCEPTION 'Elige un directivo con cuenta vinculada.' USING ERRCODE='22023';END IF;
 IF coalesce(length(btrim(p_cargo)),0) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Revisa el cargo.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.directiva_publica(id_usuario,cargo,telefono,visible,telefono_decidido)
 VALUES(p_usuario,btrim(p_cargo),btrim(p_telefono),true,true)
 ON CONFLICT(id_usuario) DO UPDATE SET cargo=excluded.cargo,telefono=excluded.telefono,visible=true,telefono_decidido=true;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_curso(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c privado.especialidad_cursos%ROWTYPE; ciclo public.ciclos%ROWTYPE; v_especialidad uuid:=(p_datos->>'id_especialidad')::uuid; v_instructor uuid:=(p_datos->>'id_instructor')::uuid; v_inicio date:=(p_datos->>'inicio')::date; alumnos uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva abre cursos.' USING ERRCODE='42501';END IF;
 SELECT array_agg(DISTINCT x::uuid) INTO alumnos FROM jsonb_array_elements_text(coalesce(p_datos->'alumnos','[]'::jsonb)) x;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,43));
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 -- Reintento de un alta que sí se guardó.
 IF p_version IS NULL AND c.id IS NOT NULL THEN RETURN c.version;END IF;
 IF p_version IS NOT NULL AND c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.id IS NOT NULL AND c.estado<>'abierto' THEN RAISE EXCEPTION 'Solo se edita un curso abierto.' USING ERRCODE='22023';END IF;
 v_especialidad:=coalesce(c.id_especialidad,v_especialidad);
 IF c.id IS NULL THEN
  SELECT * INTO ciclo FROM public.ciclos WHERE es_activo;
  IF ciclo.id_ciclo IS NULL THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
  IF NOT EXISTS(SELECT 1 FROM public.especialidades WHERE id_especialidad=v_especialidad AND es_activa) THEN RAISE EXCEPTION 'Elige una especialidad activa.' USING ERRCODE='22023';END IF;
 END IF;
 IF v_inicio IS NULL OR v_inicio NOT BETWEEN DATE '2000-01-01' AND DATE '2100-12-31' THEN RAISE EXCEPTION 'Revisa la fecha de inicio.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=v_instructor AND es_activo AND rol IN ('consejero','directiva')) THEN RAISE EXCEPTION 'El instructor debe ser consejero o de la Directiva.' USING ERRCODE='22023';END IF;
 IF coalesce(cardinality(alumnos),0) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un alumno.' USING ERRCODE='22023';END IF;
 IF v_instructor=ANY(alumnos) THEN RAISE EXCEPTION 'El instructor no puede ser alumno de su curso.' USING ERRCODE='22023';END IF;
 -- A quien ya estaba inscrito no se le exige seguir activo: Directiva decide si lo retira.
 IF EXISTS(SELECT 1 FROM unnest(alumnos) x WHERE NOT EXISTS(SELECT 1 FROM public.usuarios u WHERE u.id_usuario=x AND u.es_activo) AND NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_id AND a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los alumnos ya no está activo.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM public.conquistador_especialidades WHERE id_especialidad=v_especialidad AND id_usuario=ANY(alumnos) AND NOT EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=p_id AND a.id_usuario=conquistador_especialidades.id_usuario)) THEN RAISE EXCEPTION 'Uno de los alumnos ya tiene esta especialidad.' USING ERRCODE='22023';END IF;
 IF c.id IS NULL THEN
  INSERT INTO privado.especialidad_cursos(id,id_especialidad,id_ciclo,id_instructor,inicio) VALUES(p_id,v_especialidad,ciclo.id_ciclo,v_instructor,v_inicio);
  INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'curso_abrir',v_especialidad,jsonb_build_object('instructor',privado.nombre_de(v_instructor)));
 ELSE
  UPDATE privado.especialidad_cursos SET id_instructor=v_instructor,inicio=v_inicio,version=version+1 WHERE id=p_id;
 END IF;
 DELETE FROM privado.especialidad_alumnos WHERE id_curso=p_id AND NOT id_usuario=ANY(alumnos);
 INSERT INTO privado.especialidad_alumnos(id_curso,id_usuario) SELECT p_id,x FROM unnest(alumnos) x ON CONFLICT DO NOTHING;
 RETURN coalesce(c.version,0)+1;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_cursos_por_confirmar()
 RETURNS integer
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT count(*) FROM privado.especialidad_cursos WHERE estado='propuesto');
END $function$;

CREATE OR REPLACE FUNCTION public.admin_decidir_cuenta(p_usuario uuid, p_aprobar boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v_correo text;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT lower(c.correo_personal) INTO v_correo FROM privado.usuarios_contacto c JOIN public.usuarios u USING(id_usuario) WHERE u.id_usuario=p_usuario AND u.es_activo FOR UPDATE;
 IF v_correo IS NULL THEN RAISE EXCEPTION 'Guarda primero el correo personal.';END IF;
 IF EXISTS(SELECT 1 FROM privado.cuentas_miembros WHERE id_usuario=p_usuario) THEN RAISE EXCEPTION 'El perfil ya tiene cuenta vinculada.';END IF;
 IF EXISTS(SELECT 1 FROM privado.usuarios_contacto WHERE correo_personal=v_correo AND id_usuario<>p_usuario) THEN RAISE EXCEPTION 'Correo compartido con otro perfil.';END IF;
 IF EXISTS(SELECT 1 FROM auth.users WHERE lower(email)=v_correo) THEN RAISE EXCEPTION 'Ese correo ya tiene una cuenta. Revisa su vinculación antes de invitar.';END IF;
 INSERT INTO privado.invitaciones_cuenta(id_usuario,correo,estado) VALUES(p_usuario,v_correo,CASE WHEN p_aprobar THEN 'Aprobada' ELSE 'Rechazada' END)
 ON CONFLICT(id_usuario) DO UPDATE SET estado=excluded.estado,correo=excluded.correo,actualizado_en=now();
 RETURN jsonb_build_object('correo',v_correo);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_directiva_publica()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(x.d||jsonb_build_object('telefono_perfil',
   CASE WHEN x.d->>'telefono'='' AND NOT coalesce(p.telefono_decidido,false) THEN privado.telefono_mexico(c.celular) END) ORDER BY x.n),'[]')
  FROM jsonb_array_elements(public.directiva_publicada()) WITH ORDINALITY x(d,n)
  LEFT JOIN privado.directiva_publica p ON p.id_usuario=(x.d->>'id_usuario')::uuid
  LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=(x.d->>'id_usuario')::uuid);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_especialidad(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE anterior public.especialidades%ROWTYPE; v_nombre text:=regexp_replace(btrim(coalesce(p_datos->>'nombre','')),'\s+',' ','g');
 v_categoria text:=nullif(btrim(p_datos->>'categoria'),''); v_imagen text:=nullif(btrim(p_datos->>'url_imagen'),''); v_activa boolean:=coalesce((p_datos->>'es_activa')::boolean,true); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita las especialidades.' USING ERRCODE='42501';END IF;
 IF p_id IS NULL OR length(v_nombre) NOT BETWEEN 2 AND 100 THEN RAISE EXCEPTION 'Escribe el nombre de la especialidad.' USING ERRCODE='22023';END IF;
 IF length(v_categoria)>60 THEN RAISE EXCEPTION 'Usa hasta 60 caracteres en la categoría.' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(728442);
 SELECT * INTO anterior FROM public.especialidades WHERE id_especialidad=p_id FOR UPDATE;
 IF p_version IS NULL AND anterior.id_especialidad IS NOT NULL THEN
  IF anterior.nombre=v_nombre THEN RETURN anterior.version;END IF;
  RAISE EXCEPTION 'Otra persona cambió esta especialidad.' USING ERRCODE='40001';
 END IF;
 IF p_version IS NOT NULL AND anterior.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta especialidad.' USING ERRCODE='40001';END IF;
 IF v_imagen IS NOT NULL AND v_imagen IS DISTINCT FROM anterior.url_imagen AND v_imagen !~ '^img/especialidades/[A-Za-z0-9_-]+\.(webp|png|jpg|jpeg)$' THEN RAISE EXCEPTION 'Usa img/especialidades/archivo.webp, png o jpg; sin espacios ni acentos.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM public.especialidades e WHERE lower(e.nombre)=lower(v_nombre) AND e.id_especialidad<>p_id) THEN RAISE EXCEPTION 'Ya hay una especialidad con ese nombre.' USING ERRCODE='22023';END IF;
 IF p_version IS NULL THEN
  INSERT INTO public.especialidades(id_especialidad,nombre,categoria,url_imagen,es_activa) VALUES(p_id,v_nombre,v_categoria,v_imagen,v_activa);
 ELSE
  UPDATE public.especialidades SET nombre=v_nombre,categoria=v_categoria,url_imagen=v_imagen,es_activa=v_activa,version=version+1 WHERE id_especialidad=p_id;
 END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),CASE WHEN p_version IS NULL THEN 'crear' WHEN anterior.es_activa<>v_activa THEN CASE WHEN v_activa THEN 'reactivar' ELSE 'desactivar' END ELSE 'editar' END,p_id,jsonb_build_object('nombre',v_nombre));
 RETURN coalesce(p_version,0)+1;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_estado_integrante(p_id_usuario uuid, p_version bigint, p_activo boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v public.usuarios%ROWTYPE;
BEGIN
  -- Serializa cambios de estado y comprueba nuevamente quién actúa.
  PERFORM pg_catalog.pg_advisory_xact_lock(728401);

  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'Solo la directiva puede cambiar el estado.';
  END IF;

  IF p_id_usuario = privado.mi_id() THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'No puedes desactivar tu propio perfil.';
  END IF;

  SELECT *
  INTO v
  FROM public.usuarios
  WHERE id_usuario = p_id_usuario
  FOR UPDATE;

  IF NOT FOUND OR p_activo IS NULL OR p_version IS NULL THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'Integrante o estado inválido.';
  END IF;

  IF v.version_perfil <> p_version THEN
    RAISE EXCEPTION USING
      ERRCODE = '40001',
      MESSAGE = 'El perfil cambió. Vuelve a abrirlo e inténtalo otra vez.';
  END IF;

  IF v.es_activo = p_activo THEN
    RETURN;
  END IF;

  UPDATE public.usuarios
  SET es_activo = p_activo
  WHERE id_usuario = p_id_usuario;

  INSERT INTO privado.historial_perfiles (
    id_usuario,
    auth_id,
    accion
  )
  VALUES (
    p_id_usuario,
    auth.uid(),
    CASE WHEN p_activo THEN 'activar' ELSE 'desactivar' END
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_fichas_pendientes()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(u.id_usuario ORDER BY u.id_usuario),'[]'::jsonb) FROM public.usuarios u
  JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.activo JOIN public.ciclos k ON k.id_ciclo=i.id_ciclo AND k.es_activo
  WHERE u.es_activo AND i.rol IN ('conquistador','capitan','subcapitan') AND NOT privado.ficha_completa(u.id_usuario));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_guardar_integrante(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_actual public.usuarios%ROWTYPE;
  v_ciclos UUID[];
  v_nombres TEXT := btrim(p_nombres);
  v_apellido TEXT := btrim(p_apellido);
  v_foto TEXT := nullif(btrim(p_url_foto), '');
BEGIN
  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'Solo la directiva puede administrar integrantes.';
  END IF;

  IF p_id_usuario IS NULL
    OR coalesce(length(v_nombres), 0) NOT BETWEEN 1 AND 100
    OR coalesce(length(v_apellido), 0) NOT BETWEEN 1 AND 100
    OR p_rol IS NULL
    OR p_rol NOT IN (
      'directiva',
      'consejero',
      'capitan', 'subcapitan',
      'conquistador'
    )
  THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'Revisa el nombre, los apellidos y el rol del integrante.';
  END IF;

  IF v_foto IS NOT NULL AND (
    length(v_foto) > 500
    OR NOT (
      v_foto ~ '^https://[^[:space:]]+$'
      OR (
        v_foto ~ '^img/[[:alnum:]_./%-]+$'
        AND v_foto !~ '(^|/)\.\.(/|$)'
      )
    )
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La foto debe ser una URL https:// o una ruta dentro de img/, de hasta 500 caracteres.';
  END IF;

  IF p_id_unidad IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.unidades
    WHERE id_unidad = p_id_unidad
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La unidad seleccionada ya no existe.';
  END IF;

  IF p_id_clase IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.clases
    WHERE id_clase = p_id_clase
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La clase seleccionada ya no existe.';
  END IF;

  IF p_version IS NULL THEN
    IF p_id_unidad IS NOT NULL OR p_id_clase IS NOT NULL THEN RAISE EXCEPTION 'Registra el perfil sin asignaciones e inscríbelo desde Administración.' USING ERRCODE='22023'; END IF;

    -- Un reintento con el mismo identificador no duplica el registro.
    IF EXISTS (
      SELECT 1
      FROM public.usuarios
      WHERE id_usuario = p_id_usuario
    ) THEN
      RAISE EXCEPTION USING
        ERRCODE = '23505',
        MESSAGE = 'Este registro ya existe. Cierra el formulario y recarga la página para comprobarlo.';
    END IF;

    INSERT INTO public.usuarios (
      id_usuario,
      id_ciclo,
      nombres,
      apellido,
      rol,
      id_unidad,
      id_clase,
      url_foto,
      es_activo
    )
    VALUES (
      p_id_usuario,
      NULL,
      v_nombres,
      v_apellido,
      p_rol,
      p_id_unidad,
      p_id_clase,
      v_foto,
      TRUE
    );

    INSERT INTO privado.usuarios_contacto (id_usuario)
    VALUES (p_id_usuario);

    INSERT INTO privado.usuarios_salud (id_usuario)
    VALUES (p_id_usuario);
  ELSE
    SELECT *
    INTO v_actual
    FROM public.usuarios
    WHERE id_usuario = p_id_usuario
    FOR UPDATE;

    IF NOT FOUND OR NOT v_actual.es_activo THEN
      RAISE EXCEPTION USING
        ERRCODE = '22023',
        MESSAGE = 'El integrante no existe o está inactivo.';
    END IF;

    IF v_actual.version_perfil <> p_version THEN
      RAISE EXCEPTION USING
        ERRCODE = '40001',
        MESSAGE = 'El perfil cambió mientras lo editabas. Cierra y vuelve a abrir el formulario.';
    END IF;

    IF v_actual.rol = 'directiva' AND p_rol <> 'directiva' THEN
      RAISE EXCEPTION USING
        ERRCODE = '22023',
        MESSAGE = 'El rol de una cuenta de directiva no se cambia desde este formulario.';
    END IF;

    UPDATE public.usuarios
    SET
      nombres = v_nombres,
      apellido = v_apellido,
      rol = p_rol,
      id_unidad = p_id_unidad,
      id_clase = p_id_clase,
      url_foto = v_foto
    WHERE id_usuario = p_id_usuario;
  END IF;

  INSERT INTO privado.historial_perfiles (
    id_usuario,
    auth_id,
    accion
  )
  VALUES (
    p_id_usuario,
    auth.uid(),
    CASE
      WHEN p_version IS NULL THEN 'crear'
      ELSE 'editar'
    END
  );

  RETURN p_id_usuario;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_guardar_perfil(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  -- 059: un integrante nuevo se registra con su fecha de nacimiento (admin_registrar_integrante).
  IF p_version IS NULL AND coalesce(current_setting('privado.registro_con_fecha',true),'')<>'1' THEN
    RAISE EXCEPTION USING ERRCODE='22023',MESSAGE='Indica la fecha de nacimiento.';
  END IF;
  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION USING
      ERRCODE = '42501',
      MESSAGE = 'Solo la directiva puede guardar perfiles.';
  END IF;

  IF p_foto_path IS NOT NULL AND (
    split_part(p_foto_path, '/', 1) <> p_id_usuario::TEXT
    OR NOT EXISTS (
      SELECT 1
      FROM storage.objects
      WHERE bucket_id = 'integrantes-fotos'
        AND name = p_foto_path
    )
  ) THEN
    RAISE EXCEPTION USING
      ERRCODE = '22023',
      MESSAGE = 'La foto no pertenece a este perfil o no terminó de subirse.';
  END IF;

  PERFORM public.admin_guardar_integrante(
    p_id_usuario,
    p_version,
    p_nombres,
    p_apellido,
    p_rol,
    p_id_unidad,
    p_id_clase,
    p_url_foto
  );

  UPDATE public.usuarios
  SET foto_path = p_foto_path
  WHERE id_usuario = p_id_usuario
    AND foto_path IS DISTINCT FROM p_foto_path;

  RETURN p_id_usuario;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_hoja_salud(p_usuarios uuid[], p_actividad uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ids uuid[]; r privado.reuniones%ROWTYPE; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva genera la hoja de salud.' USING ERRCODE='42501';END IF;
 SELECT coalesce(array_agg(DISTINCT x),'{}') INTO ids FROM unnest(p_usuarios) x WHERE x IS NOT NULL;
 IF cardinality(ids) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige de 1 a 300 integrantes.' USING ERRCODE='22023';END IF;
 IF (SELECT count(*) FROM public.usuarios WHERE id_usuario=ANY(ids) AND es_activo)<>cardinality(ids) THEN
  RAISE EXCEPTION 'Alguien de la lista ya no está activo. Revisa quiénes van.' USING ERRCODE='22023';END IF;
 IF p_actividad IS NOT NULL THEN
  SELECT * INTO r FROM privado.reuniones WHERE id=p_actividad AND NOT eliminado AND estado<>'anulada';
  IF r.id IS NULL THEN RAISE EXCEPTION 'La actividad ya no está en el calendario. Elige otra.' USING ERRCODE='22023';END IF;
 END IF;
 INSERT INTO privado.hojas_salud(generada_por,actividad,cuantos) VALUES(privado.mi_id(),r.nombre,cardinality(ids));
 RETURN jsonb_build_object(
 'actividad',CASE WHEN r.id IS NOT NULL THEN jsonb_build_object('nombre',r.nombre,'fecha',r.fecha,'fecha_fin',r.fecha_fin) END,
 'generada_por',(SELECT nombres||' '||apellido FROM public.usuarios WHERE id_usuario=privado.mi_id()),'fecha',hoy,
 'integrantes',(SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
  'grupo',coalesce(un.nombre,CASE WHEN u.rol='directiva' THEN 'Directiva' ELSE 'Sin unidad' END),
  'edad',extract(year FROM age(hoy,c.fecha_nacimiento))::int,'tipo_sangre',s.tipo_sangre,
  'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,'padecimientos',s.padecimientos,'medicamentos',s.medicamentos,
  'seguro',s.seguro,'historial',to_jsonb(s.historial),'historial_otro',s.historial_otro,
  'contacto_emergencia',coalesce(c.contacto_emergencia,c.nombre_tutor),'emergencia_parentesco',c.emergencia_parentesco,'emergencia_telefono',coalesce(c.emergencia_telefono,c.celular_tutor))
  ORDER BY un.nombre NULLS LAST,u.rol='directiva',u.nombres,u.apellido,u.id_usuario)
  FROM public.usuarios u LEFT JOIN public.unidades un ON un.id_unidad=u.id_unidad
  LEFT JOIN privado.usuarios_salud s ON s.id_usuario=u.id_usuario LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario WHERE u.id_usuario=ANY(ids)));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_ligar_solicitud(p_solicitud uuid, p_usuario uuid, p_datos jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; activo boolean; actual jsonb; campo text; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023';END IF;
 IF s.estado<>'Pendiente' THEN
  IF s.estado='Aceptada' AND s.id_usuario=p_usuario THEN RETURN p_usuario;END IF; -- Reintento de la misma decisión.
  RAISE EXCEPTION 'Otra persona ya resolvió esta solicitud.' USING ERRCODE='40001';
 END IF;
 SELECT es_activo INTO activo FROM public.usuarios WHERE id_usuario=p_usuario FOR UPDATE;
 IF activo IS NULL THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 IF NOT activo THEN RAISE EXCEPTION 'Este perfil está inactivo. Actívalo antes de ligar la solicitud.' USING ERRCODE='22023';END IF;
 actual:=public.perfil_personales(p_usuario);
 FOREACH campo IN ARRAY ARRAY['fecha_nacimiento','correo_personal','telefono_personal','nombre_tutor','telefono_tutor'] LOOP
  IF NOT coalesce(p_datos,'{}'::jsonb) ? campo OR coalesce(actual->>campo,'') IS DISTINCT FROM coalesce(p_datos->'anterior'->>campo,'') THEN
   RAISE EXCEPTION 'Los datos del perfil cambiaron. Vuelve a revisar la solicitud.' USING ERRCODE='40001';END IF;
 END LOOP;
 PERFORM public.admin_personales(p_usuario,p_datos-'anterior');
 -- Lo nuevo de la solicitud solo llena lo que el perfil no tiene.
 PERFORM privado.solicitud_copiar(p_solicitud,p_usuario,true);
 UPDATE public.solicitudes_ingreso SET estado='Aceptada',resuelto_en=now(),resuelto_por=privado.mi_id(),id_usuario=p_usuario WHERE id=s.id;
 RETURN p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_material(p_id uuid, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE existe boolean; v_titulo text:=btrim(coalesce(p_datos->>'titulo','')); v_audiencia text:=p_datos->>'audiencia';
 v_enlace text:=btrim(coalesce(p_datos->>'enlace','')); v_especialidad uuid:=(p_datos->>'id_especialidad')::uuid; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 IF length(v_titulo) NOT BETWEEN 2 AND 120 THEN RAISE EXCEPTION 'Escribe el título del material.' USING ERRCODE='22023';END IF;
 IF v_audiencia IS NULL OR v_audiencia NOT IN ('alumnos','club') THEN RAISE EXCEPTION 'Elige quién puede verlo.' USING ERRCODE='22023';END IF;
 IF length(v_enlace)>500 OR v_enlace !~ '^https://[^[:space:]/]+\.[^[:space:]]+$' THEN RAISE EXCEPTION 'El enlace debe empezar con https://' USING ERRCODE='22023';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,44));
 SELECT true INTO existe FROM privado.especialidad_materiales WHERE id=p_id FOR UPDATE;
 IF existe THEN UPDATE privado.especialidad_materiales SET titulo=v_titulo,audiencia=v_audiencia,enlace=v_enlace WHERE id=p_id;RETURN;END IF;
 IF coalesce((p_datos->>'editar')::boolean,false) THEN RAISE EXCEPTION 'Ese material ya no existe.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.especialidades WHERE id_especialidad=v_especialidad) THEN RAISE EXCEPTION 'Elige la especialidad.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.especialidad_materiales(id,id_especialidad,titulo,audiencia,enlace,creado_por) VALUES(p_id,v_especialidad,v_titulo,v_audiencia,v_enlace,privado.mi_id());
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_agregar',v_especialidad,jsonb_build_object('material',v_titulo));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_ordenar_directiva(p_ids uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actuales uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('directiva_publica',50));
 SELECT coalesce(array_agg((x->>'id_usuario')::uuid ORDER BY x->>'id_usuario'),'{}') INTO actuales FROM jsonb_array_elements(public.directiva_publicada()) x;
 IF actuales IS DISTINCT FROM (SELECT coalesce(array_agg(i ORDER BY i::text),'{}') FROM unnest(p_ids) i) THEN
  RAISE EXCEPTION 'La Directiva cambió. Revisa la lista y vuelve a ordenarla.' USING ERRCODE='40001';END IF;
 INSERT INTO privado.directiva_publica(id_usuario,orden) SELECT i,n FROM unnest(p_ids) WITH ORDINALITY t(i,n)
 ON CONFLICT(id_usuario) DO UPDATE SET orden=excluded.orden;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_otorgar_especialidad(p_especialidad uuid, p_usuarios uuid[], p_fecha date, p_instructor text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE pedidos int; nuevas int; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva otorga especialidades.' USING ERRCODE='42501';END IF;
 SELECT count(DISTINCT x) INTO pedidos FROM unnest(p_usuarios) x;
 IF pedidos NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un integrante.' USING ERRCODE='22023';END IF;
 PERFORM 1 FROM public.especialidades WHERE id_especialidad=p_especialidad AND es_activa FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Esta especialidad está desactivada.' USING ERRCODE='22023';END IF;
 -- Todos o ninguno: un integrante inválido no deja una entrega a medias.
 IF (SELECT count(*) FROM public.usuarios WHERE id_usuario=ANY(p_usuarios) AND es_activo)<>pedidos THEN RAISE EXCEPTION 'Uno de los integrantes ya no está activo. Vuelve a elegirlos.' USING ERRCODE='22023';END IF;
 nuevas:=privado.otorgar_especialidad(p_especialidad,p_usuarios,p_fecha,p_instructor);
 RETURN jsonb_build_object('otorgadas',nuevas,'ya_tenian',pedidos-nuevas);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_perfiles_solicitud(p_solicitud uuid, p_buscar text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE s public.solicitudes_ingreso%ROWTYPE; buscadas text[]:=privado.palabras_nombre(p_buscar); pedidas text[]; resultado jsonb; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 SELECT * INTO s FROM public.solicitudes_ingreso WHERE id=p_solicitud;
 IF NOT FOUND THEN RAISE EXCEPTION 'Solicitud inexistente.' USING ERRCODE='22023';END IF;
 IF btrim(coalesce(p_buscar,''))<>'' AND cardinality(buscadas)=0 THEN RETURN '[]'::jsonb;END IF;
 pedidas:=privado.palabras_nombre(s.nombre_menor);
 WITH base AS (
  SELECT u.id_usuario,u.nombres||' '||u.apellido nombre,u.es_activo,un.nombre unidad,cl.nombre clase,c.correo_personal,c.celular,c.nombre_tutor,c.celular_tutor,c.fecha_nacimiento,
   coalesce(i.estado,CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros m WHERE m.id_usuario=u.id_usuario) THEN 'Cuenta vinculada' ELSE 'Sin cuenta' END) cuenta,
   (SELECT lower(a.email) FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE m.id_usuario=u.id_usuario) correo_cuenta,
   privado.palabras_nombre(u.nombres||' '||u.apellido) palabras
  FROM public.usuarios u LEFT JOIN public.unidades un USING(id_unidad) LEFT JOIN public.clases cl USING(id_clase)
  LEFT JOIN privado.usuarios_contacto c USING(id_usuario) LEFT JOIN privado.invitaciones_cuenta i USING(id_usuario)
 ), comparada AS (
  SELECT b.*,(SELECT count(*) FROM unnest(b.palabras) w WHERE w=ANY(pedidas)) comunes,
   coalesce(b.fecha_nacimiento=s.fecha_nacimiento,false) nacimiento,
   coalesce(privado.telefono_comparable(b.celular_tutor)=privado.telefono_comparable(s.telefono),false) telefono,
   coalesce(lower(b.correo_personal)=lower(s.correo),false) correo FROM base b
 ), puntuada AS (
  SELECT *,(comunes>=2)::int*3+correo::int*3+nacimiento::int*2+telefono::int*2 puntos FROM comparada
  WHERE CASE WHEN cardinality(buscadas)>0 THEN NOT EXISTS(SELECT 1 FROM unnest(buscadas) t WHERE NOT EXISTS(SELECT 1 FROM unnest(palabras) w WHERE w LIKE t||'%'))
   ELSE comunes>=2 OR correo OR telefono OR (nacimiento AND comunes>=1) END
  ORDER BY puntos DESC,comunes DESC,nombre,id_usuario LIMIT 8
 )
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',id_usuario,'nombre',nombre,'activo',es_activo,'unidad',unidad,'clase',clase,'cuenta',cuenta,'correo_cuenta',correo_cuenta,
  'coincide',to_jsonb(array_remove(ARRAY[CASE WHEN comunes>=2 THEN 'nombre' END,CASE WHEN nacimiento THEN 'fecha_nacimiento' END,CASE WHEN telefono THEN 'telefono_tutor' END,CASE WHEN correo THEN 'correo_personal' END],NULL)),
  'datos',jsonb_build_object('fecha_nacimiento',fecha_nacimiento,'correo_personal',correo_personal,'telefono_personal',celular,'nombre_tutor',nombre_tutor,'telefono_tutor',celular_tutor))
  ORDER BY puntos DESC,comunes DESC,nombre,id_usuario),'[]'::jsonb) INTO resultado FROM puntuada;
 RETURN resultado;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_personales(p_usuario uuid, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE d jsonb:=coalesce(p_datos,'{}'::jsonb); v_correo text; nacimiento date; bautizo text:=nullif(d->>'bautizado',''); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita datos personales.' USING ERRCODE='42501';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=p_usuario) THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.usuarios_contacto(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 -- Solo cambia lo que viene: una clave ausente conserva el dato guardado.
 v_correo:=CASE WHEN d ? 'correo_personal' THEN nullif(lower(btrim(d->>'correo_personal')),'') ELSE (SELECT correo_personal FROM privado.usuarios_contacto WHERE id_usuario=p_usuario) END;
 nacimiento:=CASE WHEN d ? 'fecha_nacimiento' THEN nullif(d->>'fecha_nacimiento','')::date ELSE (SELECT fecha_nacimiento FROM privado.usuarios_contacto WHERE id_usuario=p_usuario) END;
 IF d ? 'correo_personal' THEN
  IF EXISTS(SELECT 1 FROM privado.cuentas_miembros m JOIN auth.users a ON a.id=m.auth_id WHERE m.id_usuario=p_usuario AND lower(a.email) IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo debe coincidir con la cuenta vinculada.';END IF;
  IF v_correo IS NOT NULL THEN PERFORM pg_advisory_xact_lock(hashtextextended(v_correo,3518));END IF;
  IF EXISTS(SELECT 1 FROM privado.invitaciones_cuenta i WHERE i.id_usuario=p_usuario AND i.estado<>'Rechazada' AND i.correo IS DISTINCT FROM v_correo) THEN RAISE EXCEPTION 'El correo ya tiene una invitación o cuenta vinculada.';END IF;
  IF EXISTS(SELECT 1 FROM privado.usuarios_contacto c WHERE c.id_usuario<>p_usuario AND lower(c.correo_personal)=v_correo) THEN RAISE EXCEPTION 'El correo pertenece a otro perfil.';END IF;
 END IF;
 IF nacimiento IS NOT NULL AND (nacimiento>CURRENT_DATE OR nacimiento<DATE '1900-01-01') THEN RAISE EXCEPTION 'Revisa la fecha de nacimiento.';END IF;
 IF bautizo IS NOT NULL AND bautizo NOT IN ('si','no') THEN RAISE EXCEPTION 'Revisa si está bautizado.' USING ERRCODE='22023';END IF;
 IF nullif(btrim(d->>'domicilio_cp'),'') !~ '^[0-9]{5}$' THEN RAISE EXCEPTION 'El código postal lleva 5 dígitos.' USING ERRCODE='22023';END IF;
 IF greatest(length(d->>'domicilio_calle'),0)>200 OR greatest(length(d->>'domicilio_ciudad'),length(d->>'iglesia'),length(d->>'nombre_tutor'),0)>150
  OR greatest(length(d->>'domicilio_estado'),length(d->>'parentesco'),0)>60 THEN RAISE EXCEPTION 'Revisa la longitud de los datos.' USING ERRCODE='22023';END IF;
 UPDATE privado.usuarios_contacto c SET
  correo_personal=v_correo,fecha_nacimiento=nacimiento,
  celular=CASE WHEN d ? 'telefono_personal' THEN nullif(btrim(d->>'telefono_personal'),'') ELSE c.celular END,
  telefono_casa=CASE WHEN d ? 'telefono_casa' THEN nullif(btrim(d->>'telefono_casa'),'') ELSE c.telefono_casa END,
  nombre_tutor=CASE WHEN d ? 'nombre_tutor' THEN nullif(btrim(d->>'nombre_tutor'),'') ELSE c.nombre_tutor END,
  contacto_emergencia=CASE WHEN d ? 'nombre_tutor' THEN nullif(btrim(d->>'nombre_tutor'),'') ELSE c.contacto_emergencia END,
  celular_tutor=CASE WHEN d ? 'telefono_tutor' THEN nullif(btrim(d->>'telefono_tutor'),'') ELSE c.celular_tutor END,
  emergencia_telefono=CASE WHEN d ? 'telefono_tutor' THEN nullif(btrim(d->>'telefono_tutor'),'') ELSE c.emergencia_telefono END,
  emergencia_parentesco=CASE WHEN d ? 'parentesco' THEN nullif(btrim(d->>'parentesco'),'') ELSE c.emergencia_parentesco END,
  domicilio_calle=CASE WHEN d ? 'domicilio_calle' THEN nullif(btrim(d->>'domicilio_calle'),'') ELSE c.domicilio_calle END,
  domicilio_ciudad=CASE WHEN d ? 'domicilio_ciudad' THEN nullif(btrim(d->>'domicilio_ciudad'),'') ELSE c.domicilio_ciudad END,
  domicilio_estado=CASE WHEN d ? 'domicilio_estado' THEN nullif(btrim(d->>'domicilio_estado'),'') ELSE c.domicilio_estado END,
  domicilio_cp=CASE WHEN d ? 'domicilio_cp' THEN nullif(btrim(d->>'domicilio_cp'),'') ELSE c.domicilio_cp END,
  bautizado=CASE WHEN d ? 'bautizado' THEN bautizo='si' ELSE c.bautizado END,
  iglesia=CASE WHEN d ? 'iglesia' THEN nullif(btrim(d->>'iglesia'),'') ELSE c.iglesia END
 WHERE c.id_usuario=p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_publicar_directivo(p_usuario uuid, p_cargo text, p_telefono text, p_foto text, p_visible boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.usuarios WHERE id_usuario=p_usuario AND rol='directiva' AND es_activo) THEN
 RAISE EXCEPTION 'Elige un directivo activo.' USING ERRCODE='22023'; END IF;
 IF length(btrim(p_cargo)) NOT BETWEEN 2 AND 80 THEN RAISE EXCEPTION 'Revisa el cargo.' USING ERRCODE='22023'; END IF;
 IF p_foto IS NOT NULL AND (split_part(p_foto,'/',1)<>p_usuario::text OR NOT EXISTS(
 SELECT 1 FROM storage.objects WHERE bucket_id='directiva-publica' AND name=p_foto)) THEN
 RAISE EXCEPTION 'La foto no pertenece al directivo.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.directiva_publica(id_usuario,cargo,telefono,foto_path,visible)
 VALUES(p_usuario,btrim(p_cargo),btrim(p_telefono),p_foto,p_visible)
 ON CONFLICT(id_usuario) DO UPDATE SET cargo=excluded.cargo,telefono=excluded.telefono,foto_path=excluded.foto_path,visible=excluded.visible;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_quitar_especialidad(p_especialidad uuid, p_usuario uuid, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE previa public.conquistador_especialidades%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva quita especialidades.' USING ERRCODE='42501';END IF;
 IF length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 3 AND 300 THEN RAISE EXCEPTION 'Escribe el motivo.' USING ERRCODE='22023';END IF;
 DELETE FROM public.conquistador_especialidades WHERE id_especialidad=p_especialidad AND id_usuario=p_usuario RETURNING * INTO previa;
 -- Repetir la petición no es un error: la insignia ya no está.
 IF previa.id_usuario IS NULL THEN RETURN;END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,id_usuario,datos)
  VALUES(privado.mi_id(),'quitar',p_especialidad,p_usuario,jsonb_build_object('integrante',privado.nombre_de(p_usuario),'motivo',btrim(p_motivo),'fecha',previa.fecha_obtencion,'instructor',previa.instructor));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_quitar_material(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE previo privado.especialidad_materiales%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la biblioteca.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.especialidad_materiales WHERE id=p_id RETURNING * INTO previo;
 IF previo.id IS NULL THEN RETURN;END IF;
 INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'material_quitar',previo.id_especialidad,jsonb_build_object('material',previo.titulo,'enlace',previo.enlace));
END $function$;

CREATE OR REPLACE FUNCTION public.admin_registrar_integrante(p_id_usuario uuid, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text, p_fecha_nacimiento date)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo la directiva puede guardar perfiles.' USING ERRCODE='42501';END IF;
 IF p_fecha_nacimiento IS NULL THEN RAISE EXCEPTION 'Indica la fecha de nacimiento.' USING ERRCODE='22023';END IF;
 IF p_fecha_nacimiento>CURRENT_DATE OR p_fecha_nacimiento<DATE '1900-01-01' THEN RAISE EXCEPTION 'Revisa la fecha de nacimiento.' USING ERRCODE='22023';END IF;
 PERFORM set_config('privado.registro_con_fecha','1',true);
 PERFORM public.admin_guardar_perfil(p_id_usuario,NULL,p_nombres,p_apellido,p_rol,p_id_unidad,p_id_clase,p_url_foto,p_foto_path);
 PERFORM set_config('privado.registro_con_fecha','',true);
 INSERT INTO privado.usuarios_contacto(id_usuario,fecha_nacimiento) VALUES(p_id_usuario,p_fecha_nacimiento)
 ON CONFLICT(id_usuario) DO UPDATE SET fecha_nacimiento=excluded.fecha_nacimiento;
 RETURN p_id_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_resolver_curso(p_id uuid, p_version bigint, p_accion text, p_completos uuid[], p_fecha date, p_nota text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c privado.especialidad_cursos%ROWTYPE; nuevas int:=0; v_nota text:=nullif(btrim(p_nota),''); BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva confirma un curso.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.estado NOT IN ('abierto','propuesto') THEN RAISE EXCEPTION 'Este curso ya está cerrado.' USING ERRCODE='22023';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF p_accion='confirmar' THEN
  IF coalesce(cardinality(p_completos),0)=0 THEN RAISE EXCEPTION 'Marca quién la completó.' USING ERRCODE='22023';END IF;
  IF p_fecha<c.inicio THEN RAISE EXCEPTION 'La fecha no puede ser anterior al inicio del curso.' USING ERRCODE='22023';END IF;
  PERFORM privado.marcar_avance(p_id,p_completos);
  nuevas:=privado.otorgar_especialidad(c.id_especialidad,p_completos,p_fecha,privado.nombre_de(c.id_instructor));
 ELSIF p_accion='devolver' THEN
  IF c.estado<>'propuesto' THEN RAISE EXCEPTION 'Este curso no está por confirmar.' USING ERRCODE='22023';END IF;
  IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe qué falta.' USING ERRCODE='22023';END IF;
 ELSIF p_accion='cancelar' THEN
  IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe el motivo.' USING ERRCODE='22023';END IF;
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023';
 END IF;
 UPDATE privado.especialidad_cursos SET estado=CASE p_accion WHEN 'confirmar' THEN 'terminado' WHEN 'devolver' THEN 'abierto' ELSE 'cancelado' END,nota=v_nota,version=version+1,
  resuelto_en=CASE WHEN p_accion<>'devolver' THEN now() END,resuelto_por=CASE WHEN p_accion<>'devolver' THEN privado.mi_id() END WHERE id=p_id;
 IF p_accion<>'devolver' THEN INSERT INTO privado.especialidades_historial(autor,accion,id_especialidad,datos) VALUES(privado.mi_id(),'curso_'||p_accion,c.id_especialidad,jsonb_strip_nulls(jsonb_build_object('instructor',privado.nombre_de(c.id_instructor),'motivo',v_nota)));END IF;
 RETURN jsonb_build_object('otorgadas',nuevas);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_resolver_solicitud(p_solicitud uuid, p_accion text, p_nombres text DEFAULT NULL::text, p_apellido text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 IF p_accion IS DISTINCT FROM 'Rechazar' THEN RAISE EXCEPTION 'Revisa todos los datos antes de aceptar la solicitud.';END IF;
 RETURN privado.resolver_solicitud_base_035(p_solicitud,p_accion,p_nombres,p_apellido);
END $function$;

CREATE OR REPLACE FUNCTION public.admin_salud(p_usuario uuid, p_version bigint, p_datos jsonb)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actual bigint; f jsonb; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva edita la ficha de salud.' USING ERRCODE='42501';END IF;
 f:=privado.ficha_normalizar(p_datos);
 PERFORM 1 FROM public.usuarios WHERE id_usuario=p_usuario FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'El perfil ya no existe.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.usuarios_salud(id_usuario) VALUES(p_usuario) ON CONFLICT DO NOTHING;
 SELECT version INTO actual FROM privado.usuarios_salud WHERE id_usuario=p_usuario FOR UPDATE;
 IF actual IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta ficha. Revisa los datos nuevos.' USING ERRCODE='40001';END IF;
 UPDATE privado.usuarios_salud SET seguro=f->>'seguro',padecimientos=f->>'padecimientos',alergias=f->>'alergias',alergia_medicamentos=f->>'alergia_medicamentos',
  medicamentos=f->>'medicamentos',tipo_sangre=f->>'tipo_sangre',
  historial=CASE WHEN jsonb_typeof(f->'historial')='array' THEN ARRAY(SELECT jsonb_array_elements_text(f->'historial')) END,historial_otro=f->>'historial_otro',
  origen=NULL,version=version+1,actualizado_en=now(),actualizado_por=privado.mi_id() WHERE id_usuario=p_usuario;
 RETURN actual+1;
END $function$;

CREATE OR REPLACE FUNCTION public.admin_sin_nacimiento()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(u.id_usuario ORDER BY u.id_usuario),'[]'::jsonb) FROM public.usuarios u
  LEFT JOIN privado.usuarios_contacto c ON c.id_usuario=u.id_usuario WHERE u.es_activo AND c.fecha_nacimiento IS NULL);
END $function$;

CREATE OR REPLACE FUNCTION public.asistencia_operar(p_operacion uuid, p_epoca uuid, p_id uuid, p_version bigint, p_accion text, p_datos jsonb DEFAULT '{}'::jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE anterior privado.asistencia_operaciones%ROWTYPE; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 IF p_operacion IS NULL OR p_epoca IS DISTINCT FROM (SELECT token FROM privado.cuota_epoca) THEN RAISE EXCEPTION 'Los datos se reiniciaron. Revisa este pendiente anterior.' USING ERRCODE='40001'; END IF;
 SELECT * INTO anterior FROM privado.asistencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
 IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.reunion IS DISTINCT FROM p_id OR anterior.version IS DISTINCT FROM p_version OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023'; END IF;
 RETURN;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.reuniones r JOIN public.ciclos c USING(id_ciclo) WHERE r.id=p_id AND c.es_activo) THEN RAISE EXCEPTION 'El ciclo cambió. Revisa el pendiente.' USING ERRCODE='40001'; END IF;
 -- La RPC existente conserva reglas de rol/unidad, versiones, cierre y fecha de justificación.
 PERFORM public.reunion_accion(p_id,p_version,p_accion,p_datos);
 INSERT INTO privado.asistencia_operaciones(id,auth_id,reunion,version,accion,datos,epoca) VALUES(p_operacion,auth.uid(),p_id,p_version,p_accion,p_datos,p_epoca);
END $function$;

CREATE OR REPLACE FUNCTION public.asistencia_resumen(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE total BIGINT; presentes BIGINT; justificados BIGINT; BEGIN
 IF privado.mi_id() IS NULL OR (NOT privado.es_directiva() AND p_usuario IS DISTINCT FROM privado.mi_id()) THEN
 RAISE EXCEPTION 'Solo puedes consultar tu propio progreso.' USING ERRCODE='42501'; END IF;
 SELECT count(*),count(*) FILTER(WHERE a.estado='asistencia'),count(*) FILTER(WHERE a.estado='justificado')
 INTO total,presentes,justificados FROM public.asistencias a JOIN privado.reuniones r ON r.id=a.id_reunion
 JOIN public.ciclos ci ON ci.id_ciclo=r.id_ciclo AND ci.es_activo JOIN public.usuarios u ON u.id_usuario=a.id_usuario
 WHERE a.id_usuario=p_usuario AND u.rol<>'directiva' AND r.estado='cerrada' AND NOT r.eliminado AND r.tipo='regular';
 RETURN jsonb_build_object('asistencias',presentes,'justificados',justificados,'faltas',total-presentes-justificados,'total_registros',total,
 'porcentaje',CASE WHEN total=0 THEN 0 ELSE round(100.0*(presentes+justificados)/total) END);
END $function$;

CREATE OR REPLACE FUNCTION public.asistencias_bitacora()
 RETURNS TABLE(id uuid, fecha timestamp with time zone, autor text, reunion text, accion text, datos jsonb)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva consulta la bitácora.' USING ERRCODE='42501'; END IF;
 RETURN QUERY SELECT b.id,b.fecha,coalesce(u.nombres||' '||u.apellido,'Registro anterior'),r.fecha::text||' · '||r.nombre,b.accion,b.datos
 FROM privado.bitacora_reuniones b JOIN privado.reuniones r ON r.id=b.reunion JOIN public.ciclos c USING(id_ciclo)
 LEFT JOIN privado.cuentas_miembros cm ON cm.auth_id=b.auth_id LEFT JOIN public.usuarios u ON u.id_usuario=cm.id_usuario
 WHERE c.es_activo ORDER BY b.fecha DESC,b.id;
END $function$;

CREATE OR REPLACE FUNCTION public.asistencias_contexto()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 RETURN jsonb_build_object('epoca',(SELECT token FROM privado.cuota_epoca),'ciclo',(SELECT id_ciclo FROM public.ciclos WHERE es_activo));
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_activar(p_direccion text, p_p256dh text, p_auth text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_direccion IS NULL OR length(p_direccion)>1000 OR p_direccion !~ '^https://(fcm\.googleapis\.com|([a-z0-9-]+\.)+push\.apple\.com|([a-z0-9-]+\.)+notify\.windows\.com|([a-z0-9-]+\.)*push\.services\.mozilla\.com)/[^\s]+$'
  OR p_p256dh IS NULL OR p_p256dh !~ '^[A-Za-z0-9_-]{87}$' OR p_auth IS NULL OR p_auth !~ '^[A-Za-z0-9_-]{22}$' THEN RAISE EXCEPTION 'Este navegador no permite activar las notificaciones.' USING ERRCODE='22023';END IF;
 -- El mismo celular con otra cuenta deja de recibir lo de la anterior.
 DELETE FROM privado.avisos_dispositivos WHERE direccion=p_direccion AND (id_usuario<>yo OR p256dh<>p_p256dh OR auth<>p_auth);
 INSERT INTO privado.avisos_dispositivos(id_usuario,direccion,p256dh,auth) VALUES(yo,p_direccion,p_p256dh,p_auth) ON CONFLICT(direccion) DO NOTHING;
 DELETE FROM privado.avisos_dispositivos WHERE id IN(SELECT id FROM privado.avisos_dispositivos WHERE id_usuario=yo ORDER BY creado_en DESC,id OFFSET 5);
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_desactivar(p_direccion text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.avisos_dispositivos WHERE direccion=p_direccion AND id_usuario=privado.mi_id();
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_elegir(p_apagados text[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_apagados IS NULL OR NOT p_apagados<@ARRAY['reuniones','turnos','tareas','resultados','solicitudes'] OR cardinality(p_apagados)>5 THEN RAISE EXCEPTION 'Revisa los avisos elegidos.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.avisos_preferencias(id_usuario,apagados) VALUES(yo,p_apagados) ON CONFLICT(id_usuario) DO UPDATE SET apagados=excluded.apagados;
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_leer(p_ids uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_destinos SET leido_en=now() WHERE id_usuario=privado.mi_id() AND aviso=ANY(p_ids) AND leido_en IS NULL;
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_llaves(p_llave uuid, p_publica text, p_privada jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.avisos_servidor WHERE llave=p_llave) THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_servidor SET publica=p_publica,privada=p_privada WHERE llave=p_llave AND privada IS NULL AND p_publica ~ '^[A-Za-z0-9_-]{87}$';
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_panel()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('llave',(SELECT publica FROM privado.avisos_servidor),'apagados',coalesce((SELECT to_jsonb(apagados) FROM privado.avisos_preferencias WHERE id_usuario=yo),'[]'::jsonb),
  'tipos',to_jsonb(ARRAY['reuniones','turnos','tareas','resultados']||CASE WHEN privado.es_directiva() THEN ARRAY['solicitudes'] ELSE '{}'::text[] END),
  'avisos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',x.id,'titulo',x.titulo,'texto',x.texto,'ruta',x.ruta,'creado_en',x.creado_en,'leido',x.leido_en IS NOT NULL) ORDER BY x.creado_en DESC,x.id),'[]'::jsonb) FROM (
   SELECT a.*,d.leido_en FROM privado.avisos_destinos d JOIN privado.avisos a ON a.id=d.aviso WHERE d.id_usuario=yo AND a.en_campana AND a.caduca>now() AND (a.tipo<>'solicitudes' OR privado.es_directiva()) ORDER BY a.creado_en DESC LIMIT 30) x));
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_resultado(p_llave uuid, p_resultados jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM privado.avisos_servidor WHERE llave=p_llave) THEN RAISE EXCEPTION 'Llave incorrecta.' USING ERRCODE='42501';END IF;
 UPDATE privado.avisos_envios e SET enviado_en=now() FROM jsonb_array_elements(p_resultados) r WHERE r->>'estado'='enviado' AND e.aviso=(r->>'aviso')::uuid AND e.dispositivo=(r->>'dispositivo')::uuid;
 -- El celular quitó el permiso o borró la app: su dirección ya no sirve.
 DELETE FROM privado.avisos_dispositivos WHERE id IN(SELECT (r->>'dispositivo')::uuid FROM jsonb_array_elements(p_resultados) r WHERE r->>'estado'='baja');
END $function$;

CREATE OR REPLACE FUNCTION public.avisos_tomar(p_llave uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN UPDATE privado.avisos_servidor SET visto_en=now() WHERE llave=p_llave;RETURN privado.avisos_tomar_056(p_llave);END $function$;

CREATE OR REPLACE FUNCTION public.calendario_cancelar(p_id uuid, p_version bigint, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva cancela actividades.' USING ERRCODE='42501'; END IF;
 PERFORM public.reunion_accion(p_id,p_version,'anular',jsonb_build_object('motivo',p_motivo));
END $function$;

CREATE OR REPLACE FUNCTION public.calendario_eliminar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.reuniones%ROWTYPE; BEGIN
 PERFORM pg_advisory_xact_lock(728401); PERFORM pg_advisory_xact_lock(728402);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva elimina actividades.' USING ERRCODE='42501'; END IF;
 SELECT * INTO r FROM privado.reuniones WHERE id=p_id FOR UPDATE;
 IF r.id IS NULL THEN RAISE EXCEPTION 'Actividad no disponible.' USING ERRCODE='22023'; END IF;
 IF r.eliminado THEN RETURN; END IF; -- Reintento idempotente; nunca revive el registro.
 IF p_version IS DISTINCT FROM r.version THEN RAISE EXCEPTION 'La actividad cambió. Recarga antes de eliminar.' USING ERRCODE='40001'; END IF;
 UPDATE privado.reuniones SET eliminado=true,estado='anulada',version=version+1 WHERE id=p_id;
 PERFORM privado.calendario_liberar_cobro(r.periodo_cuota);
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'eliminar',jsonb_build_object('actividad',p_id,'anterior',to_jsonb(r)));
END $function$;

CREATE OR REPLACE FUNCTION public.calendario_guardar(p_id uuid, p_version bigint, p_fecha date, p_hora time without time zone, p_nombre text, p_cobra boolean, p_tipo text, p_fecha_fin date, p_unidad uuid, p_clase uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.reuniones%ROWTYPE; ciclo UUID; nombre_limpio TEXT; cobro UUID; anterior JSONB; BEGIN
 PERFORM pg_advisory_xact_lock(728401); PERFORM pg_advisory_xact_lock(728402);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva organiza actividades.' USING ERRCODE='42501'; END IF;
 IF (SELECT count(*) FROM public.ciclos WHERE es_activo)<>1 THEN RAISE EXCEPTION 'Debe existir un ciclo activo.'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 nombre_limpio:=btrim(regexp_replace(p_nombre,'\s+',' ','g'));
 IF p_id IS NULL OR nombre_limpio IS NULL OR length(nombre_limpio) NOT BETWEEN 1 AND 60 OR p_hora IS NULL OR p_fecha IS NULL OR p_cobra IS NULL
 OR extract(year FROM p_fecha)<>(SELECT anio FROM public.ciclos WHERE id_ciclo=ciclo)
 OR p_tipo IS NULL OR p_tipo NOT IN ('regular','practica','parcial','evento')
 OR p_fecha_fin IS NULL OR p_fecha_fin<p_fecha OR (p_tipo<>'evento' AND p_fecha_fin<>p_fecha)
 OR p_fecha_fin-p_fecha>366 OR (p_tipo<>'regular' AND p_cobra)
 OR (CASE WHEN p_tipo='parcial' THEN num_nonnulls(p_unidad,p_clase)<>1 ELSE num_nonnulls(p_unidad,p_clase)<>0 END) THEN
 RAISE EXCEPTION 'Revisa tipo, nombre, fechas, destinatarios y cobro.' USING ERRCODE='22023'; END IF;
 IF (p_unidad IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.unidades WHERE id_unidad=p_unidad))
 OR (p_clase IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=p_clase)) THEN
 RAISE EXCEPTION 'La unidad o clase no existe.' USING ERRCODE='22023'; END IF;
 SELECT * INTO r FROM privado.reuniones WHERE id=p_id FOR UPDATE;
 IF p_version IS NULL THEN
 IF r.id IS NOT NULL THEN
 IF NOT r.eliminado AND r.estado<>'anulada' AND r.id_ciclo=ciclo AND r.nombre=nombre_limpio AND r.fecha=p_fecha AND r.hora=p_hora
 AND (r.periodo_cuota IS NOT NULL)=p_cobra AND r.tipo=p_tipo AND r.fecha_fin=p_fecha_fin
 AND r.destinatario_unidad IS NOT DISTINCT FROM p_unidad AND r.destinatario_clase IS NOT DISTINCT FROM p_clase THEN RETURN r.id; END IF;
 RAISE EXCEPTION 'Este intento ya creó una actividad. Recarga el calendario.' USING ERRCODE='40001'; END IF;
 ELSE
 IF r.id IS NULL OR r.id_ciclo<>ciclo OR r.version<>p_version OR r.estado='anulada' OR r.eliminado THEN
 RAISE EXCEPTION 'La actividad cambió o ya no está disponible. Recarga antes de editar.' USING ERRCODE='40001'; END IF;
 IF (r.fecha<>p_fecha OR r.tipo<>p_tipo) AND (r.estado<>'borrador'
 OR EXISTS(SELECT 1 FROM privado.unidades_revisadas WHERE reunion=p_id AND revisada)
 OR EXISTS(SELECT 1 FROM privado.convocados WHERE reunion=p_id AND estado<>'falta')) THEN
 RAISE EXCEPTION 'Ya hay asistencia registrada. Conserva el tipo y fecha o elimina la actividad incorrecta.' USING ERRCODE='22023'; END IF;
 anterior:=to_jsonb(r);
 END IF;
 IF EXISTS(SELECT 1 FROM privado.reuniones WHERE id<>p_id AND NOT eliminado AND id_ciclo=ciclo AND fecha=p_fecha AND lower(nombre)=lower(nombre_limpio)) THEN
 RAISE EXCEPTION 'Ya existe una actividad con ese nombre en la fecha. Usa otro nombre.' USING ERRCODE='23505'; END IF;
 IF p_version IS NULL THEN
 INSERT INTO privado.reuniones(id,id_ciclo,fecha,hora,nombre,numero,tipo,fecha_fin,destinatario_unidad,destinatario_clase)
 SELECT p_id,ciclo,p_fecha,p_hora,nombre_limpio,coalesce(max(numero),0)+1,p_tipo,p_fecha_fin,p_unidad,p_clase
 FROM privado.reuniones WHERE id_ciclo=ciclo AND fecha=p_fecha;
 ELSE
 UPDATE privado.reuniones SET fecha=p_fecha,hora=p_hora,nombre=nombre_limpio,tipo=p_tipo,fecha_fin=p_fecha_fin,
 destinatario_unidad=p_unidad,destinatario_clase=p_clase,periodo_cuota=CASE WHEN p_cobra THEN periodo_cuota ELSE NULL END,version=version+1,
 numero=CASE WHEN fecha<>p_fecha THEN (SELECT coalesce(max(n.numero),0)+1 FROM privado.reuniones n WHERE n.id_ciclo=ciclo AND n.fecha=p_fecha) ELSE numero END WHERE id=p_id;
 END IF;
 IF p_tipo='regular' AND (p_version IS NULL OR r.tipo<>'regular') THEN
 INSERT INTO privado.convocados(reunion,id_usuario,id_unidad,unidad)
 SELECT p_id,u.id_usuario,u.id_unidad,coalesce(un.nombre,'Sin unidad') FROM public.usuarios u LEFT JOIN public.unidades un USING(id_unidad)
 WHERE u.es_activo AND u.id_ciclo=ciclo AND u.rol<>'directiva';
 INSERT INTO privado.unidades_revisadas(reunion,clave,nombre)
 SELECT DISTINCT p_id,coalesce(id_unidad::text,'sin-unidad'),unidad FROM privado.convocados WHERE reunion=p_id;
 ELSIF p_tipo<>'regular' THEN
 DELETE FROM privado.unidades_revisadas WHERE reunion=p_id;
 DELETE FROM privado.convocados WHERE reunion=p_id;
 END IF;
 IF p_cobra THEN
 cobro:=privado.actividad_cobro(p_id);
 UPDATE privado.reuniones SET periodo_cuota=cobro WHERE id=p_id;
 END IF;
 IF r.periodo_cuota IS DISTINCT FROM cobro THEN PERFORM privado.calendario_liberar_cobro(r.periodo_cuota); END IF;
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),CASE WHEN p_version IS NULL THEN 'crear' ELSE 'editar' END,
 jsonb_build_object('actividad',p_id,'anterior',anterior,'nuevo',(SELECT to_jsonb(n) FROM privado.reuniones n WHERE id=p_id)));
 RETURN p_id;
END $function$;

CREATE OR REPLACE FUNCTION public.calendario_listar(p_desde date, p_hasta date)
 RETURNS TABLE(id uuid, fecha date, hora text, nombre text, estado text, version bigint, cobra_cuota boolean, cobro_compartido boolean, tipo text, fecha_fin date, destinatario_unidad uuid, destinatario_clase uuid, destinatario text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT r.id,r.fecha,to_char(r.hora,'HH24:MI'),r.nombre,r.estado,r.version,r.periodo_cuota IS NOT NULL,
 EXISTS(SELECT 1 FROM privado.reuniones otra WHERE otra.id<>r.id AND otra.periodo_cuota=r.periodo_cuota AND otra.estado<>'anulada' AND NOT otra.eliminado),
 r.tipo,r.fecha_fin,r.destinatario_unidad,r.destinatario_clase,coalesce(un.nombre,cl.nombre,'Todo el club')::text
 FROM privado.reuniones r JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo
 JOIN public.usuarios actor ON actor.id_usuario=privado.mi_id()
 LEFT JOIN public.unidades un ON un.id_unidad=r.destinatario_unidad
 LEFT JOIN public.clases cl ON cl.id_clase=r.destinatario_clase
 WHERE c.es_activo AND NOT r.eliminado AND r.fecha<=p_hasta AND r.fecha_fin>=p_desde
 AND p_hasta-p_desde BETWEEN 0 AND 366
 AND (r.tipo<>'parcial' OR actor.rol='directiva' OR actor.id_unidad=r.destinatario_unidad OR actor.id_clase=r.destinatario_clase)
 ORDER BY r.fecha,r.hora,r.numero;
$function$;

CREATE OR REPLACE FUNCTION public.cierres_pendientes()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_clase',c.id_clase,'nombre',l.nombre,'estado',c.estado,'nota',c.nota,'cuantos',cardinality(c.usuarios)) ORDER BY l.nombre),'[]'::jsonb)
 FROM privado.clase_cierres c JOIN public.ciclos k ON k.id_ciclo=c.id_ciclo AND k.es_activo JOIN public.clases l ON l.id_clase=c.id_clase
 WHERE (c.estado='propuesto' AND privado.es_directiva()) OR (c.estado='devuelto' AND c.nota IS NOT NULL AND NOT privado.es_directiva() AND c.id_clase IN (SELECT m.id_clase FROM privado.mi_clase() m WHERE m.rol='consejero'));
$function$;

CREATE OR REPLACE FUNCTION public.clase_cierre(p_clase uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE dirige boolean:=privado.dirige_clase(p_clase); yo uuid:=privado.mi_id(); c privado.clase_cierres%ROWTYPE; BEGIN
 IF NOT dirige AND NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=yo) THEN RAISE EXCEPTION 'No tienes acceso a esta clase.' USING ERRCODE='42501';END IF;
 IF NOT dirige THEN RETURN jsonb_build_object('mia',(SELECT t.fecha FROM privado.clases_terminadas t WHERE t.id_usuario=yo AND t.id_clase=p_clase));END IF;
 SELECT x.* INTO c FROM privado.clase_cierres x JOIN public.ciclos k ON k.id_ciclo=x.id_ciclo AND k.es_activo WHERE x.id_clase=p_clase;
 RETURN jsonb_build_object('estado',c.estado,'version',c.version,'nota',c.nota,'usuarios',to_jsonb(coalesce(c.usuarios,'{}')),'propuesto_por',privado.nombre_de(c.propuesto_por),'propuesto_en',c.propuesto_en,
  'terminados',(SELECT coalesce(jsonb_object_agg(t.id_usuario,t.fecha),'{}'::jsonb) FROM privado.clases_terminadas t JOIN privado.alumnos_clase(p_clase) a ON a.id_usuario=t.id_usuario WHERE t.id_clase=p_clase));
END $function$;

CREATE OR REPLACE FUNCTION public.clase_cierre_proponer(p_clase uuid, p_version bigint, p_usuarios uuid[], p_nota text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.clase_cierre_resolver(p_clase uuid, p_version bigint, p_accion text, p_usuarios uuid[], p_fecha date, p_nota text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.clase_tarea_enviar(p_id uuid, p_enlace text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.clase_tareas%ROWTYPE; yo uuid:=privado.mi_id(); v_enlace text; BEGIN
 SELECT x.* INTO t FROM privado.clase_tareas x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR SHARE OF x;
 IF yo IS NOT NULL AND t.id IS NULL THEN RAISE EXCEPTION 'Esta tarea ya no existe.' USING ERRCODE='40001';END IF;
 IF yo IS NULL OR NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(t.id_clase) a WHERE a.id_usuario=yo) THEN RAISE EXCEPTION 'Esta tarea no es de tu clase.' USING ERRCODE='42501';END IF;
 v_enlace:=privado.enlace_valido(p_enlace);
 INSERT INTO privado.clase_entregas AS e(id_tarea,id_usuario,estado,enlace,enviada_en) VALUES(p_id,yo,'enviada',v_enlace,now())
 ON CONFLICT(id_tarea,id_usuario) DO UPDATE SET estado='enviada',enlace=excluded.enlace,nota=NULL,enviada_en=now() WHERE e.estado<>'entregada';
 IF NOT FOUND THEN RAISE EXCEPTION 'Esta tarea ya está entregada.' USING ERRCODE='22023';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.clase_tarea_guardar(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.clase_tareas%ROWTYPE; v_clase uuid:=(p_datos->>'id_clase')::uuid; v_titulo text:=btrim(coalesce(p_datos->>'titulo','')); v_indicaciones text:=nullif(btrim(coalesce(p_datos->>'indicaciones','')),'');
 v_enlace text; v_entrega date:=(p_datos->>'entrega')::date; v_requisito uuid:=nullif(p_datos->>'id_requisito','')::uuid; ciclo uuid; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(hashtextextended(p_id::text,47));
 SELECT * INTO t FROM privado.clase_tareas WHERE id=p_id FOR UPDATE;
 v_clase:=coalesce(t.id_clase,v_clase);
 IF NOT coalesce(privado.dirige_clase(v_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva dejan tareas.' USING ERRCODE='42501';END IF;
 IF p_version IS NULL AND t.id IS NOT NULL THEN RETURN t.version;END IF;
 IF p_version IS NOT NULL AND t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió esta tarea.' USING ERRCODE='40001';END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL OR (t.id IS NOT NULL AND t.id_ciclo<>ciclo) THEN RAISE EXCEPTION 'Primero abre el ciclo del año.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM public.clases WHERE id_clase=v_clase AND es_activa) THEN RAISE EXCEPTION 'Elige una clase activa.' USING ERRCODE='22023';END IF;
 IF length(v_titulo) NOT BETWEEN 2 AND 120 THEN RAISE EXCEPTION 'Escribe el título de la tarea.' USING ERRCODE='22023';END IF;
 IF length(v_indicaciones)>1000 THEN RAISE EXCEPTION 'Usa hasta 1000 caracteres en las indicaciones.' USING ERRCODE='22023';END IF;
 v_enlace:=privado.enlace_valido(p_datos->>'enlace');
 -- Una fecha que ya pasó se puede conservar, no elegir.
 IF v_entrega IS NULL OR (v_entrega IS DISTINCT FROM t.entrega AND (v_entrega<hoy OR v_entrega>hoy+366)) THEN RAISE EXCEPTION 'La fecha de entrega debe ser de hoy en adelante.' USING ERRCODE='22023';END IF;
 IF v_requisito IS NOT NULL AND NOT EXISTS(SELECT 1 FROM privado.clase_requisitos WHERE id=v_requisito AND id_clase=v_clase AND es_activo) THEN RAISE EXCEPTION 'Ese requisito ya no está en el cuadernillo.' USING ERRCODE='22023';END IF;
 IF t.id IS NULL THEN
  INSERT INTO privado.clase_tareas(id,id_clase,id_ciclo,titulo,indicaciones,enlace,entrega,id_requisito,creado_por) VALUES(p_id,v_clase,ciclo,v_titulo,v_indicaciones,v_enlace,v_entrega,v_requisito,privado.mi_id());
  INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'tarea_crear',v_clase,jsonb_build_object('tarea',v_titulo));
 ELSE UPDATE privado.clase_tareas SET titulo=v_titulo,indicaciones=v_indicaciones,enlace=v_enlace,entrega=v_entrega,id_requisito=v_requisito,version=version+1 WHERE id=p_id;END IF;
 RETURN coalesce(t.version,0)+1;
END $function$;

CREATE OR REPLACE FUNCTION public.clase_tarea_quitar(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.clase_tareas%ROWTYPE; BEGIN
 SELECT * INTO t FROM privado.clase_tareas WHERE id=p_id FOR UPDATE;
 IF t.id IS NULL AND privado.mi_id() IS NOT NULL THEN RETURN;END IF;
 IF NOT coalesce(privado.dirige_clase(t.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva quitan tareas.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.clase_tareas WHERE id=p_id;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'tarea_quitar',t.id_clase,jsonb_build_object('tarea',t.titulo));
END $function$;

CREATE OR REPLACE FUNCTION public.clase_tarea_revisar(p_id uuid, p_usuarios uuid[], p_estado text, p_nota text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.clase_tareas%ROWTYPE; v_nota text:=nullif(btrim(coalesce(p_nota,'')),''); cambios int; BEGIN
 SELECT x.* INTO t FROM privado.clase_tareas x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL AND privado.mi_id() IS NOT NULL THEN RAISE EXCEPTION 'Esta tarea ya no existe.' USING ERRCODE='40001';END IF;
 IF NOT coalesce(privado.dirige_clase(t.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva revisan tareas.' USING ERRCODE='42501';END IF;
 IF coalesce(cardinality(p_usuarios),0) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Elige al menos un alumno.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM unnest(p_usuarios) x WHERE NOT EXISTS(SELECT 1 FROM privado.alumnos_clase(t.id_clase) a WHERE a.id_usuario=x)) THEN RAISE EXCEPTION 'Uno de los integrantes ya no está en esta clase.' USING ERRCODE='22023';END IF;
 IF length(v_nota)>300 THEN RAISE EXCEPTION 'Usa hasta 300 caracteres.' USING ERRCODE='22023';END IF;
 IF p_estado='pendiente' THEN
  WITH fuera AS (DELETE FROM privado.clase_entregas WHERE id_tarea=p_id AND id_usuario=ANY(p_usuarios) RETURNING id_usuario)
  INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) SELECT privado.mi_id(),'tarea_deshacer',t.id_clase,jsonb_build_object('integrante',privado.nombre_de(id_usuario),'tarea',t.titulo) FROM fuera;
  GET DIAGNOSTICS cambios=ROW_COUNT;RETURN cambios;
 ELSIF p_estado='devuelta' THEN IF v_nota IS NULL THEN RAISE EXCEPTION 'Escribe qué falta.' USING ERRCODE='22023';END IF;
 ELSIF p_estado='entregada' THEN v_nota:=NULL;
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.clase_entregas AS e(id_tarea,id_usuario,estado,nota,revisada_en,revisada_por) SELECT DISTINCT p_id,x,p_estado,v_nota,now(),privado.mi_id() FROM unnest(p_usuarios) x
 ON CONFLICT(id_tarea,id_usuario) DO UPDATE SET estado=excluded.estado,nota=excluded.nota,revisada_en=now(),revisada_por=excluded.revisada_por WHERE (e.estado,e.nota) IS DISTINCT FROM (excluded.estado,excluded.nota);
 GET DIAGNOSTICS cambios=ROW_COUNT;
 IF p_estado='entregada' THEN
  INSERT INTO privado.clase_avances(id_ciclo,id_usuario,id_requisito,fecha,marcado_por) SELECT DISTINCT t.id_ciclo,x,r.id,(now() AT TIME ZONE 'America/Mexico_City')::date,privado.mi_id()
  FROM unnest(p_usuarios) x JOIN privado.clase_requisitos r ON r.id=t.id_requisito AND r.es_activo ON CONFLICT DO NOTHING;
 END IF;
 RETURN cambios;
END $function$;

CREATE OR REPLACE FUNCTION public.clase_tareas(p_clase uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE dirige boolean:=privado.dirige_clase(p_clase); yo uuid:=privado.mi_id(); alumno boolean; BEGIN
 alumno:=EXISTS(SELECT 1 FROM privado.alumnos_clase(p_clase) a WHERE a.id_usuario=yo);
 IF NOT dirige AND NOT alumno THEN RAISE EXCEPTION 'No tienes acceso a estas tareas.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'titulo',t.titulo,'indicaciones',t.indicaciones,'enlace',t.enlace,'entrega',t.entrega,'version',t.version,'id_requisito',r.id,'requisito',r.texto,
   'mia',CASE WHEN alumno THEN (SELECT coalesce((SELECT jsonb_build_object('estado',e.estado,'enlace',e.enlace,'nota',e.nota) FROM privado.clase_entregas e WHERE e.id_tarea=t.id AND e.id_usuario=yo),jsonb_build_object('estado','pendiente'))) END,
   'alumnos',CASE WHEN dirige THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',a.id_usuario,'nombre',privado.nombre_de(a.id_usuario),'estado',coalesce(e.estado,'pendiente'),'enlace',e.enlace,'nota',e.nota) ORDER BY privado.nombre_de(a.id_usuario)),'[]'::jsonb)
     FROM privado.alumnos_clase(p_clase) a LEFT JOIN privado.clase_entregas e ON e.id_tarea=t.id AND e.id_usuario=a.id_usuario) END) ORDER BY t.entrega DESC,t.creado_en DESC),'[]'::jsonb)
  FROM privado.clase_tareas t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo LEFT JOIN privado.clase_requisitos r ON r.id=t.id_requisito AND r.es_activo WHERE t.id_clase=p_clase);
END $function$;

CREATE OR REPLACE FUNCTION public.clase_terminada_quitar(p_usuario uuid, p_clase uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva corrige las clases terminadas.' USING ERRCODE='42501';END IF;
 DELETE FROM privado.clases_terminadas WHERE id_usuario=p_usuario AND id_clase=p_clase;
 IF FOUND THEN INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'terminada_quitar',p_clase,jsonb_build_object('integrante',privado.nombre_de(p_usuario)));END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.clases_cuadernillo()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',c.id_clase,'nombre',c.nombre,'color',c.color_distintivo,
  'requisitos',(SELECT count(*) FROM privado.clase_requisitos r WHERE r.id_clase=c.id_clase AND r.es_activo),
  'alumnos',CASE WHEN privado.dirige_clase(c.id_clase) THEN (SELECT count(*) FROM privado.alumnos_clase(c.id_clase)) END) ORDER BY c.nombre),'[]'::jsonb)
  FROM public.clases c WHERE (c.es_activa AND privado.es_directiva()) OR c.id_clase IN (SELECT m.id_clase FROM privado.mi_clase() m));
END $function$;

CREATE OR REPLACE FUNCTION public.clases_terminadas(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_clase',l.id_clase,'nombre',l.nombre,'color',l.color_distintivo,'anio',k.anio,'fecha',t.fecha) ORDER BY t.fecha,l.nombre),'[]'::jsonb)
 FROM privado.clases_terminadas t JOIN public.clases l ON l.id_clase=t.id_clase JOIN public.ciclos k ON k.id_ciclo=t.id_ciclo
 WHERE t.id_usuario=p_usuario AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.cobro_resolver(p_id uuid, p_accion text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE v privado.cobros_revision%ROWTYPE; r privado.reuniones%ROWTYPE; falta int; decision text:=CASE p_accion WHEN 'aplicar' THEN 'aplicado' WHEN 'descartar' THEN 'descartado' END; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva revisa cobros.' USING ERRCODE='42501';END IF;
 IF decision IS NULL THEN RAISE EXCEPTION 'Acción no disponible.' USING ERRCODE='22023';END IF;
 SELECT * INTO v FROM privado.cobros_revision WHERE id=p_id FOR UPDATE;
 IF v.id IS NULL THEN RAISE EXCEPTION 'Este cobro ya no está por revisar.' USING ERRCODE='22023';END IF;
 IF v.estado<>'pendiente' THEN
  IF v.estado=decision THEN RETURN;END IF; -- Reintento de la misma decisión.
  RAISE EXCEPTION 'Otra persona ya resolvió este cobro.' USING ERRCODE='40001';
 END IF;
 IF p_accion='aplicar' THEN
  SELECT * INTO r FROM privado.reuniones WHERE id=v.reunion;
  falta:=privado.cuota_pendiente(r.periodo_cuota,v.id_usuario);
  PERFORM public.cuotas_operar(v.id,'pago',jsonb_build_object('id_usuario',v.id_usuario,'importe',v.importe,'version',privado.cuota_version(v.id_usuario,r.id_ciclo),'id_ciclo',r.id_ciclo,
   'epoca',(SELECT token FROM privado.cuota_epoca),'periodos',CASE WHEN falta>0 THEN jsonb_build_array(r.periodo_cuota) ELSE '[]'::jsonb END,'fecha',least(r.fecha,hoy),'nota','Cobro del capitán revisado por Directiva'));
 END IF;
 UPDATE privado.cobros_revision SET estado=decision,resuelto_por=auth.uid(),resuelto_en=now() WHERE id=v.id;
END $function$;

CREATE OR REPLACE FUNCTION public.cobros_por_revisar()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva revisa cobros.' USING ERRCODE='42501';END IF;
 RETURN coalesce((SELECT jsonb_agg(jsonb_build_object('id',v.id,'id_usuario',v.id_usuario,'nombre',u.nombres||' '||u.apellido,'importe',v.importe,'motivo',v.motivo,
  'reunion',r.nombre,'fecha',r.fecha,'enviado_en',v.enviado_en,'ya_pagada',coalesce(privado.cuota_pendiente(r.periodo_cuota,v.id_usuario)<=0,false),
  'cobro',coalesce((SELECT m.nombres||' '||m.apellido FROM privado.cuentas_miembros cm JOIN public.usuarios m USING(id_usuario) WHERE cm.auth_id=v.auth_id),'Cuenta anterior')) ORDER BY v.enviado_en,v.id)
  FROM privado.cobros_revision v JOIN privado.reuniones r ON r.id=v.reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN public.usuarios u ON u.id_usuario=v.id_usuario WHERE v.estado='pendiente'),'[]'::jsonb);
END $function$;

CREATE OR REPLACE FUNCTION public.colores_integrantes()
 RETURNS TABLE(id_usuario uuid, color_clase text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT u.id_usuario,c.color_distintivo::text FROM public.usuarios u LEFT JOIN public.clases c USING(id_clase)
 WHERE privado.mi_id() IS NOT NULL AND (u.es_activo OR privado.es_directiva());
$function$;

CREATE OR REPLACE FUNCTION public.competencia_guardar(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p privado.competencia_periodos%ROWTYPE; vista jsonb; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra puntajes.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion) THEN
 IF p_accion IN ('captura','cerrar_puntajes','reabrir_puntajes') THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid);END IF;
 IF p_accion IN ('finalizar','finalizar_ciclo') THEN
 vista:=public.periodo_previsualizar(CASE WHEN p_accion='finalizar' THEN (p_datos->>'periodo')::uuid ELSE NULL END);
 IF NOT (vista->>'puede_cerrar')::boolean THEN RAISE EXCEPTION '%',vista->>'bloqueo' USING ERRCODE='22023';END IF;
 IF p_datos->>'revision' IS DISTINCT FROM vista->>'revision' THEN RAISE EXCEPTION 'Los resultados cambiaron. Revisa la vista previa nuevamente.' USING ERRCODE='40001';END IF;
 END IF;
 IF p_accion='finalizar' THEN
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid;
 IF p.id IS NOT NULL AND p.corte IS NULL THEN
 UPDATE privado.competencia_periodos SET hasta=least(hasta,(now() AT TIME ZONE 'America/Mexico_City')::date) WHERE id=p.id;
 END IF;
 END IF;
 IF p_accion='finalizar_ciclo' AND EXISTS(SELECT 1 FROM privado.competencia_periodos WHERE id_ciclo=(p_datos->>'id_ciclo')::uuid AND corte IS NULL) THEN RAISE EXCEPTION 'Cierra todos los periodos antes de publicar el resultado anual.' USING ERRCODE='22023';END IF;
 END IF;
 PERFORM privado.competencia_guardar_025(p_operacion,p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION public.competencia_panel(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.competencia_perfil(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE pub JSONB; ciclo UUID; c privado.competencia_cortes%ROWTYPE; BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 pub:=public.competencia_publicacion();
 IF pub IS NOT NULL THEN RETURN pub||jsonb_build_object('puntos',coalesce((SELECT sum(puntos) FROM privado.competencia_filas(ciclo,(pub->>'desde')::date,(pub->>'hasta')::date) WHERE id_usuario=p_usuario),0)); END IF;
 IF NOT privado.es_directiva() AND p_usuario IS DISTINCT FROM privado.mi_id() THEN RETURN NULL; END IF;
 SELECT * INTO c FROM privado.competencia_cortes WHERE id_ciclo=ciclo ORDER BY creado_en DESC,id LIMIT 1;
 IF c.id IS NULL THEN RETURN NULL; END IF;
 RETURN jsonb_build_object('nombre',c.nombre,'desde',c.desde,'hasta',c.hasta,'puntos',coalesce((SELECT sum(puntos) FROM privado.competencia_filas(ciclo,c.desde,c.hasta) WHERE id_usuario=p_usuario),0));
END $function$;

CREATE OR REPLACE FUNCTION public.competencia_publicacion()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo UUID; anio INTEGER; f privado.competencia_finales%ROWTYPE; BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 SELECT * INTO f FROM privado.competencia_finales WHERE id_ciclo=ciclo;
 IF FOUND THEN RETURN jsonb_build_object('nombre','Ciclo '||anio,'desde',f.desde,'hasta',f.hasta,'anual',true,'publicado_hasta',NULL); END IF;
 RETURN (SELECT jsonb_build_object('nombre',nombre,'desde',desde,'hasta',hasta,'anual',false,'publicado_hasta',publicado_hasta) FROM privado.competencia_cortes WHERE id_ciclo=ciclo AND publicado_hasta>now() ORDER BY creado_en DESC,id LIMIT 1);
END $function$;

CREATE OR REPLACE FUNCTION public.competencia_unidad(p_unidad uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE pub JSONB; ciclo UUID; BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.unidades WHERE id_unidad=p_unidad;
 IF NOT EXISTS(SELECT 1 FROM public.ciclos WHERE id_ciclo=ciclo AND es_activo) THEN RETURN NULL; END IF;
 pub:=public.competencia_publicacion();
 IF pub IS NULL THEN SELECT jsonb_build_object('nombre',nombre,'desde',desde,'hasta',hasta) INTO pub FROM privado.competencia_cortes WHERE id_ciclo=ciclo ORDER BY creado_en DESC,id LIMIT 1; END IF;
 IF pub IS NULL THEN RETURN NULL; END IF;
 RETURN pub||jsonb_build_object('puntos',coalesce((SELECT sum(puntos) FROM privado.competencia_filas(ciclo,(pub->>'desde')::date,(pub->>'hasta')::date) WHERE id_unidad=p_unidad),0));
END $function$;

CREATE OR REPLACE FUNCTION public.competencia_vista(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date, p_seccion text DEFAULT 'todo'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_agregar(p_clase uuid, p_seccion text, p_requisitos jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_avance(p_clase uuid, p_fecha date, p_marcar jsonb, p_quitar jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_clase(p_clase uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_editar(p_id uuid, p_version bigint, p_seccion text, p_texto text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_ordenar(p_clase uuid, p_ids uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT privado.dirige_clase(p_clase) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended(p_clase::text,46));
 IF (SELECT array_agg(id ORDER BY id) FROM privado.clase_requisitos WHERE id_clase=p_clase AND es_activo) IS DISTINCT FROM (SELECT array_agg(x ORDER BY x) FROM unnest(p_ids) x) THEN
  RAISE EXCEPTION 'Otra persona cambió el cuadernillo.' USING ERRCODE='40001';END IF;
 UPDATE privado.clase_requisitos r SET orden=t.n FROM unnest(p_ids) WITH ORDINALITY t(id,n) WHERE r.id=t.id AND r.id_clase=p_clase;
END $function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_perfil(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT jsonb_build_object('id_clase',c.id_clase,'nombre',c.nombre,'color',c.color_distintivo,
  'total',(SELECT count(*) FROM privado.clase_requisitos r WHERE r.id_clase=c.id_clase AND r.es_activo),
  'cumplidos',(SELECT count(*) FROM privado.clase_avances a JOIN privado.clase_requisitos r ON r.id=a.id_requisito WHERE a.id_usuario=p_usuario AND a.id_ciclo=k.id_ciclo AND r.id_clase=c.id_clase AND r.es_activo))
 FROM privado.inscripciones i JOIN public.ciclos k ON k.id_ciclo=i.id_ciclo AND k.es_activo JOIN public.clases c ON c.id_clase=i.id_clase JOIN public.usuarios yo ON yo.id_usuario=privado.mi_id() AND yo.es_activo
 WHERE i.id_usuario=p_usuario AND i.activo AND i.rol IN ('conquistador','capitan','subcapitan') AND (yo.id_usuario=p_usuario OR privado.dirige_clase(c.id_clase));
$function$;

CREATE OR REPLACE FUNCTION public.cuadernillo_quitar(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE r privado.clase_requisitos%ROWTYPE; BEGIN
 SELECT * INTO r FROM privado.clase_requisitos WHERE id=p_id FOR UPDATE;
 IF r.id IS NULL AND privado.mi_id() IS NOT NULL THEN RETURN;END IF;
 IF NOT coalesce(privado.dirige_clase(r.id_clase),false) THEN RAISE EXCEPTION 'Solo el consejero de la clase o la Directiva cambian el cuadernillo.' USING ERRCODE='42501';END IF;
 IF NOT r.es_activo THEN RETURN;END IF;
 IF EXISTS(SELECT 1 FROM privado.clase_avances WHERE id_requisito=p_id) THEN UPDATE privado.clase_requisitos SET es_activo=false,version=version+1 WHERE id=p_id;
 ELSE DELETE FROM privado.clase_requisitos WHERE id=p_id;END IF;
 INSERT INTO privado.clases_historial(autor,accion,id_clase,datos) VALUES(privado.mi_id(),'quitar',r.id_clase,jsonb_build_object('requisito',r.texto));
END $function$;

CREATE OR REPLACE FUNCTION public.cuenta_activada()
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
 UPDATE privado.invitaciones_cuenta SET estado='Cuenta vinculada',actualizado_en=now() WHERE auth_id=auth.uid();
$function$;

CREATE OR REPLACE FUNCTION public.cuenta_invitacion_preparar(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 RETURN (SELECT jsonb_build_object('correo',i.correo,'auth_id',i.auth_id) FROM privado.invitaciones_cuenta i JOIN public.usuarios u USING(id_usuario)
 WHERE i.id_usuario=p_usuario AND u.es_activo AND i.estado IN ('Aprobada','Invitación enviada'));
END $function$;

CREATE OR REPLACE FUNCTION public.cuenta_invitacion_vincular(p_usuario uuid, p_auth uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE i privado.invitaciones_cuenta%ROWTYPE;
BEGIN
 SELECT * INTO i FROM privado.invitaciones_cuenta WHERE id_usuario=p_usuario FOR UPDATE;
 IF i.estado NOT IN ('Aprobada','Invitación enviada') OR i.id_usuario IS NULL THEN RAISE EXCEPTION 'Invitación no aprobada.';END IF;
 IF NOT EXISTS(SELECT 1 FROM auth.users WHERE id=p_auth AND lower(email)=i.correo) THEN RAISE EXCEPTION 'La cuenta no coincide con el correo aprobado.';END IF;
 PERFORM privado.vincular_cuenta(p_usuario,p_auth);
 UPDATE privado.invitaciones_cuenta SET estado='Invitación enviada',auth_id=p_auth,actualizado_en=now() WHERE id_usuario=p_usuario;
END $function$;

CREATE OR REPLACE FUNCTION public.cuenta_situacion()
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=auth.uid(); con_clave boolean; BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE auth_id=yo) THEN RETURN 'bloqueada';END IF;
 IF privado.mi_id() IS NULL THEN
  RETURN CASE WHEN EXISTS(SELECT 1 FROM privado.cuentas_miembros WHERE auth_id=yo) THEN 'inactiva' ELSE 'sin_perfil' END;
 END IF;
 con_clave:=coalesce(nullif(current_setting('request.jwt.claims',true),'')::jsonb->'amr' @> '[{"method":"password"}]'::jsonb,false);
 IF con_clave THEN
  UPDATE privado.invitaciones_cuenta SET estado='Cuenta vinculada',actualizado_en=now() WHERE auth_id=yo AND estado='Invitación enviada';
 ELSIF EXISTS(SELECT 1 FROM privado.invitaciones_cuenta WHERE auth_id=yo AND estado='Invitación enviada') THEN RETURN 'sin_clave';
 END IF;
 RETURN 'activa';
END $function$;

CREATE OR REPLACE FUNCTION public.cuotas_operar(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ DECLARE actor public.usuarios%ROWTYPE; ciclo UUID; previa privado.cuota_operaciones%ROWTYPE;
 u public.usuarios%ROWTYPE; cuenta privado.cuota_cuentas%ROWTYPE; v_ingreso privado.cuota_ingresos%ROWTYPE;
 periodos UUID[]; v_periodo UUID; v_fecha DATE; monto INTEGER; pendiente INTEGER; resultado JSONB; antiguo JSONB; cargo RECORD; clave TEXT;
 BEGIN
 PERFORM pg_advisory_xact_lock(728402);
 SELECT * INTO actor FROM public.usuarios WHERE id_usuario=privado.mi_id();
 IF actor.id_usuario IS NULL OR actor.rol NOT IN ('directiva','capitan','subcapitan') THEN
 RAISE EXCEPTION 'No tienes permiso para registrar cuotas.' USING ERRCODE='42501'; END IF;
 IF p_operacion IS NULL OR p_accion IS NULL OR jsonb_typeof(p_datos) IS DISTINCT FROM 'object' THEN RAISE EXCEPTION 'Operación inválida.' USING ERRCODE='22023'; END IF;
 -- Una limpieza invalida las colas offline anteriores, incluso si coinciden sus versiones.
 IF EXISTS(SELECT 1 FROM privado.cuota_epoca e WHERE
   ((p_datos ? 'epoca') AND (p_datos->>'epoca') IS DISTINCT FROM e.token::text)
   OR (e.exigir AND NOT (p_datos ? 'epoca'))) THEN
 RAISE EXCEPTION 'Los datos se reiniciaron. Descarta este pendiente anterior y actualiza la lista.' USING ERRCODE='40001'; END IF;
 SELECT * INTO previa FROM privado.cuota_operaciones WHERE id=p_operacion;
 IF FOUND THEN
 IF previa.auth_id<>auth.uid() OR previa.accion<>p_accion OR previa.datos<>p_datos THEN RAISE EXCEPTION 'Identificador de operación reutilizado.' USING ERRCODE='22023'; END IF;
 RETURN previa.resultado; END IF;
 IF (SELECT count(*) FROM public.ciclos WHERE es_activo)<>1 THEN RAISE EXCEPTION 'Debe existir un ciclo activo.'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF (p_datos->>'id_ciclo')::uuid IS DISTINCT FROM ciclo THEN RAISE EXCEPTION 'El ciclo cambió. Revisa el registro pendiente.' USING ERRCODE='40001'; END IF;
 IF p_accion='cerrar' THEN
 v_periodo:=(p_datos->>'periodo')::uuid; clave:=p_datos->>'unidad';
 IF clave IS NULL OR NOT EXISTS(SELECT 1 FROM privado.cuota_periodos p WHERE p.id=v_periodo AND p.id_ciclo=ciclo AND NOT p.cancelado AND NOT p.legado) THEN
 RAISE EXCEPTION 'Cobro no disponible.' USING ERRCODE='22023'; END IF;
 IF actor.rol<>'directiva' AND (actor.id_ciclo<>ciclo OR actor.id_unidad IS NULL OR clave<>actor.id_unidad::text) THEN
 RAISE EXCEPTION 'Solo puedes cerrar tu unidad.' USING ERRCODE='42501'; END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.cuota_cargos c WHERE c.periodo=v_periodo AND coalesce(c.id_unidad::text,'sin-unidad')=clave) THEN
 RAISE EXCEPTION 'Unidad sin cobros.' USING ERRCODE='22023'; END IF;
 FOR cargo IN SELECT c.*,q.version FROM privado.cuota_cargos c JOIN privado.cuota_cuentas q ON q.id_usuario=c.id_usuario AND q.id_ciclo=ciclo
 WHERE c.periodo=v_periodo AND coalesce(c.id_unidad::text,'sin-unidad')=clave LOOP
 IF (p_datos->'versiones'->>cargo.id_usuario::text)::bigint IS DISTINCT FROM cargo.version OR cargo.cerrado THEN
 RAISE EXCEPTION 'El cobro cambió. Actualiza y revisa antes de cerrar.' USING ERRCODE='40001'; END IF;
 PERFORM privado.cuota_aplicar(cargo.id_usuario,ciclo,ARRAY[v_periodo]);
 UPDATE privado.cuota_cargos SET cerrado=true WHERE periodo=v_periodo AND id_usuario=cargo.id_usuario;
 UPDATE privado.cuota_cuentas SET version=version+1 WHERE id_usuario=cargo.id_usuario AND id_ciclo=ciclo;
 END LOOP;
 resultado:=jsonb_build_object('periodo',v_periodo,'unidad',clave,'cerrado',true);
 ELSIF p_accion='periodo' THEN
 RAISE EXCEPTION 'Crea el cobro en una reunión regular del Calendario.' USING ERRCODE='22023';
 ELSE
 SELECT * INTO u FROM public.usuarios WHERE id_usuario=(p_datos->>'id_usuario')::uuid;
 IF u.id_usuario IS NULL OR u.rol NOT IN ('conquistador','capitan','subcapitan') OR u.id_ciclo<>ciclo OR NOT privado.cuota_visible(u.id_usuario,ciclo) THEN
 RAISE EXCEPTION 'Integrante no autorizado.' USING ERRCODE='42501'; END IF;
 IF actor.rol<>'directiva' AND (actor.id_unidad IS NULL OR actor.id_unidad IS DISTINCT FROM u.id_unidad OR actor.id_ciclo<>ciclo OR NOT u.es_activo) THEN
 RAISE EXCEPTION 'Solo puedes registrar tu unidad.' USING ERRCODE='42501'; END IF;
 INSERT INTO privado.cuota_cuentas(id_usuario,id_ciclo) VALUES(u.id_usuario,ciclo) ON CONFLICT DO NOTHING;
 SELECT * INTO cuenta FROM privado.cuota_cuentas WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo FOR UPDATE;
 IF (p_datos->>'version')::bigint IS DISTINCT FROM cuenta.version THEN RAISE EXCEPTION 'El registro cambió en otro dispositivo. Revisa antes de volver a guardar.' USING ERRCODE='40001'; END IF;
 IF p_accion IN ('pago','saldo') THEN
 SELECT coalesce(array_agg(value::uuid),'{}'::uuid[]) INTO periodos FROM jsonb_array_elements_text(coalesce(p_datos->'periodos','[]'::jsonb));
 IF EXISTS(SELECT 1 FROM unnest(periodos) x WHERE NOT EXISTS(SELECT 1 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.id_usuario=u.id_usuario AND p.id_ciclo=ciclo AND NOT p.cancelado AND c.periodo=x)) THEN
 RAISE EXCEPTION 'Cobro no asignado al integrante.' USING ERRCODE='22023'; END IF;
 IF actor.rol<>'directiva' AND EXISTS(SELECT 1 FROM privado.cuota_cargos c WHERE c.periodo=ANY(periodos) AND c.id_usuario=u.id_usuario AND (c.cerrado OR c.id_unidad IS DISTINCT FROM actor.id_unidad)) THEN
 RAISE EXCEPTION 'Cobro cerrado o fuera de tu unidad. Solicita revisión a directiva.' USING ERRCODE='40001'; END IF;
 IF p_accion='saldo' AND EXISTS(SELECT 1 FROM privado.cuota_cargos c WHERE c.periodo=ANY(periodos) AND c.id_usuario=u.id_usuario AND NOT c.cerrado) THEN
 RAISE EXCEPTION 'El saldo se aplica al cerrar el cobro de la unidad.' USING ERRCODE='22023'; END IF;
 IF p_accion='pago' THEN
 monto:=(p_datos->>'importe')::integer; v_fecha:=(p_datos->>'fecha')::date;
 IF monto IS NULL OR monto NOT BETWEEN 1 AND 10000000 OR v_fecha IS NULL OR v_fecha>(now() AT TIME ZONE 'America/Mexico_City')::date OR length(coalesce(p_datos->>'nota',''))>500 THEN
 RAISE EXCEPTION 'Revisa importe, fecha y nota.' USING ERRCODE='22023'; END IF;
 IF actor.rol<>'directiva' THEN
 IF cardinality(periodos)<>1 OR monto<>1000 THEN RAISE EXCEPTION 'Capitán y subcapitán registran una cuota completa de $10.' USING ERRCODE='42501'; END IF;
 SELECT c.importe-coalesce((SELECT sum(a.importe) FROM privado.cuota_aplicaciones a WHERE a.periodo=c.periodo AND a.id_usuario=u.id_usuario),0) INTO pendiente
 FROM privado.cuota_cargos c JOIN privado.cuota_periodos p ON p.id=c.periodo WHERE c.periodo=periodos[1] AND c.id_usuario=u.id_usuario AND p.fecha=v_fecha AND NOT p.legado;
 IF pendiente IS DISTINCT FROM 1000 THEN RAISE EXCEPTION 'Esta cuota ya tiene un pago o no corresponde a la actividad indicada. Solicita revisión a directiva.' USING ERRCODE='40001'; END IF;
 END IF;
 INSERT INTO privado.cuota_ingresos(id,id_usuario,id_ciclo,importe,fecha,auth_id,nota)
 VALUES(p_operacion,u.id_usuario,ciclo,monto,v_fecha,auth.uid(),coalesce(p_datos->>'nota',''));
 PERFORM privado.cuota_aplicar(u.id_usuario,ciclo,ARRAY(SELECT p.id FROM privado.cuota_periodos p WHERE p.id=ANY(periodos) AND p.fecha<=v_fecha),p_operacion);
 ELSE
 IF actor.rol<>'directiva' THEN RAISE EXCEPTION 'Solo directiva aplica saldo.' USING ERRCODE='42501'; END IF;
 PERFORM privado.cuota_aplicar(u.id_usuario,ciclo,periodos);
 END IF;
 ELSIF p_accion IN ('anular','corregir') THEN
 IF actor.rol<>'directiva' THEN RAISE EXCEPTION 'Solo directiva corrige pagos.' USING ERRCODE='42501'; END IF;
 IF length(btrim(coalesce(p_datos->>'motivo',''))) NOT BETWEEN 3 AND 500 THEN RAISE EXCEPTION 'Escribe el motivo de la corrección.' USING ERRCODE='22023'; END IF;
 SELECT * INTO v_ingreso FROM privado.cuota_ingresos WHERE id=(p_datos->>'ingreso')::uuid AND id_usuario=u.id_usuario AND id_ciclo=ciclo;
 IF v_ingreso.id IS NULL OR v_ingreso.anulado THEN RAISE EXCEPTION 'Ingreso no disponible.' USING ERRCODE='40001'; END IF;
 antiguo:=to_jsonb(v_ingreso)||jsonb_build_object('aplicaciones',(SELECT jsonb_agg(to_jsonb(a)) FROM privado.cuota_aplicaciones a WHERE a.ingreso=v_ingreso.id));
 SELECT array_agg(a.periodo) INTO periodos FROM privado.cuota_aplicaciones a WHERE a.ingreso=v_ingreso.id;
 DELETE FROM privado.cuota_aplicaciones WHERE cuota_aplicaciones.ingreso=v_ingreso.id;
 IF p_accion='anular' THEN UPDATE privado.cuota_ingresos SET anulado=true WHERE id=v_ingreso.id;
 ELSE
 monto:=(p_datos->>'importe')::integer;
 IF monto IS NULL OR monto NOT BETWEEN 1 AND 10000000 THEN RAISE EXCEPTION 'Importe inválido.' USING ERRCODE='22023'; END IF;
 UPDATE privado.cuota_ingresos SET importe=monto WHERE id=v_ingreso.id;
 PERFORM privado.cuota_aplicar(u.id_usuario,ciclo,periodos,v_ingreso.id);
 END IF;
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023'; END IF;
 UPDATE privado.cuota_cuentas SET version=version+1 WHERE id_usuario=u.id_usuario AND id_ciclo=ciclo;
 resultado:=jsonb_build_object('id_usuario',u.id_usuario,'version',cuenta.version+1,'anterior',antiguo);
 END IF;
 INSERT INTO privado.cuota_operaciones(id,auth_id,accion,datos,resultado) VALUES(p_operacion,auth.uid(),p_accion,p_datos,resultado);
 RETURN resultado;
END $function$;

CREATE OR REPLACE FUNCTION public.cuotas_panel()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.cuotas_resumen(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva consulta las cuotas.' USING ERRCODE='42501';END IF;
 RETURN privado.cuotas_resumen_019(p_usuario);
END $function$;

CREATE OR REPLACE FUNCTION public.curso_avance(p_id uuid, p_version bigint, p_completos uuid[], p_enviar boolean)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c privado.especialidad_cursos%ROWTYPE; BEGIN
 SELECT * INTO c FROM privado.especialidad_cursos WHERE id=p_id FOR UPDATE;
 IF NOT privado.es_directiva() AND NOT privado.instruye_curso(p_id) THEN RAISE EXCEPTION 'Solo el instructor marca el avance.' USING ERRCODE='42501';END IF;
 IF c.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'Otra persona cambió este curso.' USING ERRCODE='40001';END IF;
 IF c.estado<>'abierto' THEN RAISE EXCEPTION 'Este curso ya no está abierto.' USING ERRCODE='22023';END IF;
 IF p_enviar AND coalesce(cardinality(p_completos),0)=0 THEN RAISE EXCEPTION 'Marca quién la completó antes de enviarla.' USING ERRCODE='22023';END IF;
 PERFORM privado.marcar_avance(p_id,p_completos);
 UPDATE privado.especialidad_cursos SET estado=CASE WHEN p_enviar THEN 'propuesto' ELSE estado END,nota=CASE WHEN p_enviar THEN NULL ELSE nota END,version=version+1 WHERE id=p_id;
 RETURN c.version+1;
END $function$;

CREATE OR REPLACE FUNCTION public.cursos_especialidades()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=privado.es_directiva(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',x.id,'id_especialidad',x.id_especialidad,'nombre',x.nombre,'url_imagen',x.url_imagen,'id_instructor',x.id_instructor,
  'instructor',privado.nombre_de(x.id_instructor),'inicio',x.inicio,'estado',x.estado,'nota',CASE WHEN es_admin OR x.instruye THEN x.nota END,'version',x.version,'instruyo',x.instruye,'soy_alumno',x.alumno,
  'alumnos',CASE WHEN es_admin OR x.instruye THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',a.id_usuario,'nombre',privado.nombre_de(a.id_usuario),'completo',a.completo) ORDER BY privado.nombre_de(a.id_usuario)),'[]'::jsonb) FROM privado.especialidad_alumnos a WHERE a.id_curso=x.id) END)
  ORDER BY x.inicio DESC,x.creado_en DESC),'[]'::jsonb)
  FROM (SELECT c.*,e.nombre,e.url_imagen,k.es_activo AS vigente,privado.instruye_curso(c.id) AS instruye,EXISTS(SELECT 1 FROM privado.especialidad_alumnos a WHERE a.id_curso=c.id AND a.id_usuario=yo) AS alumno
   FROM privado.especialidad_cursos c JOIN public.especialidades e USING(id_especialidad) JOIN public.ciclos k USING(id_ciclo)) x
  WHERE (es_admin OR x.instruye OR x.alumno) AND (x.estado IN ('abierto','propuesto') OR x.vigente));
END $function$;

CREATE OR REPLACE FUNCTION public.directiva_publicada()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,
 'cargo',coalesce(d.cargo,'Directiva'),'telefono',coalesce(d.telefono,''),'foto_path',u.foto_path,'url_foto',u.url_foto)
 ORDER BY d.orden NULLS LAST,coalesce(d.cargo,'Directiva'),u.nombres,u.id_usuario),'[]')
 FROM public.usuarios u LEFT JOIN privado.directiva_publica d USING(id_usuario)
 WHERE u.es_activo AND u.rol='directiva'
 AND EXISTS(SELECT 1 FROM privado.cuentas_miembros c WHERE c.id_usuario=u.id_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.directorio_completo()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, rol text, unidad text, clase text, url_foto text, foto_path text, es_activo boolean, es_directiva boolean, cobra_cuotas boolean, color_clase text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT d.*,u.rol='directiva',u.rol IN ('conquistador','capitan','subcapitan'),c.color_distintivo::text
 FROM public.directorio_portal() d JOIN public.usuarios u USING(id_usuario)
 LEFT JOIN public.clases c ON c.id_clase=u.id_clase;
$function$;

CREATE OR REPLACE FUNCTION public.directorio_integrantes()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, url_foto text, unidad text, clase text, rol text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    u.id_usuario,
    u.nombres::TEXT,
    u.apellido::TEXT,
    u.url_foto::TEXT,
    un.nombre::TEXT,
    cl.nombre::TEXT,
    CASE
      WHEN (SELECT privado.es_directiva())
        OR u.id_usuario = (SELECT privado.mi_id())
      THEN u.rol::TEXT
      ELSE NULL::TEXT
    END
  FROM public.usuarios u
  LEFT JOIN public.unidades un
    ON un.id_unidad = u.id_unidad
  LEFT JOIN public.clases cl
    ON cl.id_clase = u.id_clase
  WHERE (SELECT privado.mi_id()) IS NOT NULL
    AND u.es_activo = TRUE
    AND (
      u.id_usuario = (SELECT privado.mi_id())
      OR EXISTS (
        SELECT 1
        FROM public.ciclos c
        WHERE c.id_ciclo = u.id_ciclo
          AND c.es_activo = TRUE
      )
    );
$function$;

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
      OR u.rol = 'directiva'
      OR EXISTS (
        SELECT 1
        FROM public.ciclos c
        WHERE c.id_ciclo = u.id_ciclo
          AND c.es_activo
      )
    );
$function$;

CREATE OR REPLACE FUNCTION public.es_foto_directiva_publica(p_path text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros c USING(id_usuario)
 WHERE u.rol='directiva' AND u.es_activo AND u.foto_path=p_path AND p_path IS NOT NULL);
$function$;

CREATE OR REPLACE FUNCTION public.especialidad_detalle(p_especialidad uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE es_admin boolean:=privado.es_directiva(); BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('integrantes',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',btrim(u.nombres||' '||u.apellido),'fecha',c.fecha_obtencion,'instructor',c.instructor) ORDER BY u.nombres,u.apellido),'[]'::jsonb)
   FROM public.conquistador_especialidades c JOIN public.usuarios u USING(id_usuario) WHERE c.id_especialidad=p_especialidad AND (u.es_activo OR es_admin)),
  'historial',CASE WHEN es_admin THEN (SELECT coalesce(jsonb_agg(jsonb_build_object('fecha',h.fecha,'accion',h.accion,'autor',privado.nombre_de(h.autor),'datos',h.datos) ORDER BY h.fecha DESC),'[]'::jsonb)
   FROM (SELECT * FROM privado.especialidades_historial WHERE id_especialidad=p_especialidad ORDER BY fecha DESC LIMIT 40) h) ELSE '[]'::jsonb END);
END $function$;

CREATE OR REPLACE FUNCTION public.especialidades_catalogo()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=privado.es_directiva(); BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',e.id_especialidad,'nombre',e.nombre,'categoria',e.categoria,'url_imagen',e.url_imagen,
  'es_activa',e.es_activa,'version',e.version,'mia',m.fecha_obtencion,
  'total',(SELECT count(*) FROM public.conquistador_especialidades t JOIN public.usuarios u USING(id_usuario) WHERE t.id_especialidad=e.id_especialidad AND u.es_activo)) ORDER BY e.nombre),'[]'::jsonb)
  FROM public.especialidades e LEFT JOIN public.conquistador_especialidades m ON m.id_especialidad=e.id_especialidad AND m.id_usuario=yo
  WHERE e.es_activa OR es_admin OR m.id_usuario IS NOT NULL);
END $function$;

CREATE OR REPLACE FUNCTION public.especialidades_en_curso(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id_especialidad',e.id_especialidad,'nombre',e.nombre,'url_imagen',e.url_imagen) ORDER BY e.nombre),'[]'::jsonb)
 FROM public.especialidades e WHERE EXISTS(SELECT 1 FROM privado.especialidad_cursos c JOIN privado.especialidad_alumnos a ON a.id_curso=c.id WHERE c.id_especialidad=e.id_especialidad AND a.id_usuario=p_usuario AND c.estado IN ('abierto','propuesto'))
 AND NOT EXISTS(SELECT 1 FROM public.conquistador_especialidades x WHERE x.id_especialidad=e.id_especialidad AND x.id_usuario=p_usuario)
 AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.especialidades_visibles(p_id_usuario uuid)
 RETURNS TABLE(id_especialidad uuid, nombre text, url_imagen text, fecha date, instructor text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT e.id_especialidad,e.nombre::text,e.url_imagen::text,ce.fecha_obtencion,ce.instructor::text
 FROM public.conquistador_especialidades ce JOIN public.especialidades e ON e.id_especialidad=ce.id_especialidad
 WHERE ce.id_usuario=p_id_usuario AND EXISTS(SELECT 1 FROM public.directorio_portal() d WHERE d.id_usuario=p_id_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.estado_ciclo()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.ciclos%ROWTYPE; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; actual int:=extract(year FROM hoy)::int; BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 RETURN jsonb_build_object('hoy',hoy,'anio_actual',actual,'id_ciclo',c.id_ciclo,'anio',c.anio,
 'situacion',CASE WHEN c.id_ciclo IS NULL THEN 'sin_ciclo' WHEN c.anio<actual THEN 'vencido' ELSE 'vigente' END,
 'finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales f WHERE f.id_ciclo=c.id_ciclo),
 'periodos',coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'cerrado',p.corte IS NOT NULL) ORDER BY p.desde) FROM privado.competencia_periodos p WHERE p.id_ciclo=c.id_ciclo),'[]'));
END $function$;

CREATE OR REPLACE FUNCTION public.guardar_asistencias(p_fecha date, p_cambios jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  RAISE EXCEPTION
    'Actualiza la página. El pase se guarda por reunión y unidad.'
    USING ERRCODE = '22023';
END;
$function$;

CREATE OR REPLACE FUNCTION public.historial_matriz()
 RETURNS TABLE(reunion uuid, fecha date, version bigint, id_usuario uuid, nombre text, unidad_clave text, unidad text, estado text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT r.id,r.fecha,r.version,c.id_usuario,
    (u.nombres||' '||u.apellido)::TEXT,
    coalesce(c.id_unidad::TEXT,'sin-unidad'),c.unidad,c.estado
  FROM privado.reuniones r
  JOIN privado.convocados c ON c.reunion=r.id
  JOIN public.usuarios u ON u.id_usuario=c.id_usuario
  WHERE r.estado='cerrada' AND privado.ver_convocado(r.id,c.id_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.historial_matriz_turnos()
 RETURNS TABLE(reunion uuid, fecha date, version bigint, id_usuario uuid, nombre text, unidad_clave text, unidad text, estado text, nombre_pase text, numero integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT r.id,r.fecha,r.version,c.id_usuario,(u.nombres||' '||u.apellido)::TEXT,
 coalesce(c.id_unidad::TEXT,'sin-unidad'),c.unidad,c.estado,r.nombre,r.numero
 FROM privado.reuniones r JOIN privado.convocados_asistencia c ON c.reunion=r.id
 JOIN public.usuarios u ON u.id_usuario=c.id_usuario
 WHERE r.estado='cerrada' AND privado.ver_convocado(r.id,c.id_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.integrantes_asistencias()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, id_unidad uuid, unidad text, es_activo boolean, id_ciclo uuid, anio integer, ciclo_activo boolean, puede_marcar boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT
    u.id_usuario,
    u.nombres::TEXT,
    u.apellido::TEXT,
    u.id_unidad,
    un.nombre::TEXT,
    u.es_activo,
    u.id_ciclo,
    c.anio,
    c.es_activo,
    u.es_activo AND c.es_activo AND (
      actor.rol = 'directiva'
      OR (
        actor.rol = 'capitan'
        AND actor.id_unidad = u.id_unidad
        AND actor.id_ciclo = u.id_ciclo
      )
    ) IS TRUE
  FROM public.usuarios u
  JOIN public.ciclos c ON c.id_ciclo = u.id_ciclo
  LEFT JOIN public.unidades un ON un.id_unidad = u.id_unidad
  JOIN public.usuarios actor ON actor.id_usuario = privado.mi_id()
  WHERE privado.puede_ver_asistencia(u.id_usuario);
$function$;

CREATE OR REPLACE FUNCTION public.materiales_especialidades(p_especialidad uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',m.id,'id_especialidad',m.id_especialidad,'especialidad',e.nombre,'titulo',m.titulo,'audiencia',m.audiencia,'enlace',m.enlace) ORDER BY e.nombre,m.titulo),'[]'::jsonb)
  FROM privado.especialidad_materiales m JOIN public.especialidades e USING(id_especialidad)
  WHERE (p_especialidad IS NULL OR m.id_especialidad=p_especialidad) AND privado.ve_material(m.id_especialidad,m.audiencia));
END $function$;

CREATE OR REPLACE FUNCTION public.mi_perfil()
 RETURNS TABLE(id_usuario uuid, nombres text, apellido text, rol text, unidad text, clase text)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT
    u.id_usuario,
    u.nombres::TEXT,
    u.apellido::TEXT,
    u.rol::TEXT,
    un.nombre::TEXT,
    cl.nombre::TEXT
  FROM public.usuarios u
  LEFT JOIN public.unidades un
    ON un.id_unidad = u.id_unidad
  LEFT JOIN public.clases cl
    ON cl.id_clase = u.id_clase
  WHERE u.id_usuario = (SELECT privado.mi_id());
$function$;

CREATE OR REPLACE FUNCTION public.mi_turno()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT jsonb_build_object('id',r.id,'fecha',r.fecha,'hora',to_char(r.hora,'HH24:MI'),'nombre',r.nombre,'unidad',u.nombre)
 FROM public.usuarios yo JOIN public.unidades u ON u.id_unidad=yo.id_unidad JOIN privado.turnos t ON t.id_unidad=u.id_unidad JOIN privado.reuniones r ON r.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo
 WHERE yo.id_usuario=privado.mi_id() AND r.estado<>'anulada' AND NOT r.eliminado AND r.tipo='regular'
 AND r.fecha-(now() AT TIME ZONE 'America/Mexico_City')::date BETWEEN 0 AND 7 ORDER BY r.fecha,r.hora LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.mis_tareas()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT jsonb_build_object('id_clase',m.id_clase,
  'por_revisar',CASE WHEN m.rol='consejero' THEN (SELECT count(*) FROM privado.clase_entregas e JOIN privado.clase_tareas t ON t.id=e.id_tarea JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo JOIN privado.alumnos_clase(m.id_clase) a ON a.id_usuario=e.id_usuario WHERE t.id_clase=m.id_clase AND e.estado='enviada') ELSE 0 END,
  'por_hacer',CASE WHEN m.rol='consejero' THEN '[]'::jsonb ELSE (SELECT coalesce(jsonb_agg(jsonb_build_object('titulo',t.titulo,'entrega',t.entrega,'devuelta',e.estado IS NOT NULL) ORDER BY t.entrega,t.creado_en),'[]'::jsonb)
   FROM privado.clase_tareas t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo LEFT JOIN privado.clase_entregas e ON e.id_tarea=t.id AND e.id_usuario=privado.mi_id() WHERE t.id_clase=m.id_clase AND coalesce(e.estado,'devuelta')='devuelta') END)
 FROM privado.mi_clase() m WHERE m.rol IN ('consejero','conquistador','capitan','subcapitan');
$function$;

CREATE OR REPLACE FUNCTION public.organizacion_guardar(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actual int:=extract(year FROM now() AT TIME ZONE 'America/Mexico_City')::int; BEGIN
 IF p_accion='ciclo' AND privado.es_directiva() AND coalesce((p_datos->>'anio')::int,0) NOT IN (actual,actual+1) THEN
  RAISE EXCEPTION 'El ciclo debe ser del año % o %.',actual,actual+1 USING ERRCODE='22023';END IF;
 PERFORM privado.organizacion_guardar_036(p_accion,p_datos);
 IF p_accion='ciclo' AND coalesce((p_datos->>'meses')::boolean,false) THEN
  PERFORM privado.crear_meses_ciclo(id_ciclo) FROM public.ciclos WHERE es_activo;
 END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.organizacion_guardar_023(p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_variable
<<org>>
DECLARE ciclo UUID; unidad public.unidades%ROWTYPE; clase public.clases%ROWTYPE; miembro public.usuarios%ROWTYPE; id UUID; nombre TEXT; nuevo UUID; anio INTEGER; BEGIN
 -- Mismo orden que calendario y cuotas; iniciar ciclo es atómico respecto a ambos.
 PERFORM pg_advisory_xact_lock(728401); PERFORM pg_advisory_xact_lock(728402); PERFORM pg_advisory_xact_lock(728403);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF (p_datos->>'id_ciclo')::uuid IS DISTINCT FROM ciclo THEN RAISE EXCEPTION 'Cambió el ciclo. Actualiza la pantalla.' USING ERRCODE='40001'; END IF;
 IF p_accion<>'identidad' AND NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva administra la organización.' USING ERRCODE='42501'; END IF;
 id:=(p_datos->>'id')::uuid; nombre:=nullif(btrim(p_datos->>'nombre'),'');
 IF p_accion IN ('unidad','identidad') THEN
 SELECT * INTO unidad FROM public.unidades WHERE id_unidad=id;
 IF p_accion='identidad' AND NOT privado.editar_unidad(id) THEN RAISE EXCEPTION 'Solo puedes editar la identidad de tu unidad.' USING ERRCODE='42501'; END IF;
 IF unidad.id_unidad IS NOT NULL AND (unidad.id_ciclo<>ciclo OR unidad.version IS DISTINCT FROM (p_datos->>'version')::bigint) THEN RAISE EXCEPTION 'La unidad cambió. Actualiza antes de guardar.' USING ERRCODE='40001'; END IF;
 IF p_accion='identidad' THEN nombre:=unidad.nombre; END IF;
 IF nombre IS NULL OR length(nombre)>100 OR length(coalesce(p_datos->>'lema',''))>255 OR length(coalesce(p_datos->>'porra',''))>5000 THEN RAISE EXCEPTION 'Revisa nombre, lema y porra.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.unidades WHERE id_ciclo=ciclo AND lower(btrim(unidades.nombre))=lower(nombre) AND id_unidad<>id) THEN RAISE EXCEPTION 'Ya existe una unidad con ese nombre.' USING ERRCODE='23505'; END IF;
 IF nullif(p_datos->>'foto_path','') IS NOT NULL AND (split_part(p_datos->>'foto_path','/',1)<>id::text OR NOT EXISTS(SELECT 1 FROM storage.objects WHERE bucket_id='unidades-fotos' AND name=p_datos->>'foto_path')) THEN RAISE EXCEPTION 'La foto no pertenece a esta unidad.' USING ERRCODE='22023'; END IF;
 IF unidad.id_unidad IS NULL THEN
 IF p_datos->'version' IS NOT NULL AND p_datos->'version'<>'null'::jsonb THEN RAISE EXCEPTION 'Unidad no disponible.' USING ERRCODE='40001'; END IF;
 INSERT INTO public.unidades(id_unidad,id_ciclo,nombre,lema,porra) VALUES(id,ciclo,nombre,p_datos->>'lema',p_datos->>'porra');
 ELSE
 UPDATE public.unidades SET nombre=org.nombre,lema=p_datos->>'lema',porra=p_datos->>'porra',foto_path=nullif(p_datos->>'foto_path',''),version=version+1 WHERE id_unidad=id;
 END IF;
 ELSIF p_accion='clase' THEN
 SELECT * INTO clase FROM public.clases WHERE id_clase=id;
 IF clase.id_clase IS NOT NULL AND clase.version IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'La clase cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF nombre IS NULL OR length(nombre)>100 OR length(coalesce(p_datos->>'color',''))>50 THEN RAISE EXCEPTION 'Revisa nombre y color.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.clases WHERE lower(btrim(clases.nombre))=lower(nombre) AND id_clase<>id) THEN RAISE EXCEPTION 'Ya existe esa clase.' USING ERRCODE='23505'; END IF;
 INSERT INTO public.clases(id_clase,nombre,color_distintivo) VALUES(id,nombre,p_datos->>'color')
 ON CONFLICT(id_clase) DO UPDATE SET nombre=excluded.nombre,color_distintivo=excluded.color_distintivo,version=public.clases.version+1;
 ELSIF p_accion IN ('estado_unidad','estado_clase') THEN
 IF p_accion='estado_unidad' THEN
 IF EXISTS(SELECT 1 FROM public.usuarios WHERE id_ciclo=ciclo AND id_unidad=id) THEN RAISE EXCEPTION 'Retira las asignaciones antes de desactivar la unidad.' USING ERRCODE='22023'; END IF;
 UPDATE public.unidades SET es_activa=(p_datos->>'activo')::boolean,version=version+1 WHERE id_unidad=id AND id_ciclo=ciclo AND version=(p_datos->>'version')::bigint;
 ELSE
 IF EXISTS(SELECT 1 FROM public.usuarios WHERE id_ciclo=ciclo AND id_clase=id) THEN RAISE EXCEPTION 'Retira las asignaciones antes de desactivar la clase.' USING ERRCODE='22023'; END IF;
 UPDATE public.clases SET es_activa=(p_datos->>'activo')::boolean,version=version+1 WHERE id_clase=id AND version=(p_datos->>'version')::bigint;
 END IF;
 IF NOT FOUND THEN RAISE EXCEPTION 'El registro cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 ELSIF p_accion='asignar' THEN
 SELECT * INTO miembro FROM public.usuarios WHERE id_usuario=id AND id_ciclo=ciclo FOR UPDATE;
 IF miembro.id_usuario IS NULL OR miembro.version_perfil IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'El integrante cambió. Actualiza.' USING ERRCODE='40001'; END IF;
 IF miembro.rol='directiva' OR p_datos->>'rol' NOT IN ('conquistador','consejero','capitan','subcapitan') OR p_datos->>'rol' IS NULL THEN RAISE EXCEPTION 'Asigna un cargo de integrante válido.' USING ERRCODE='22023'; END IF;
 UPDATE public.usuarios SET rol=p_datos->>'rol',id_unidad=nullif(p_datos->>'unidad','')::uuid,id_clase=nullif(p_datos->>'clase','')::uuid WHERE id_usuario=id;
 ELSIF p_accion='ciclo' THEN
 anio:=(p_datos->>'anio')::integer;
 IF anio IS NULL OR anio NOT BETWEEN 2000 AND 2200 OR anio<=(SELECT ciclos.anio FROM public.ciclos WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'El nuevo año debe ser posterior al actual.' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM public.ciclos WHERE ciclos.anio=org.anio) THEN RAISE EXCEPTION 'Ese ciclo ya existe.' USING ERRCODE='23505'; END IF;
 -- Fotos, expedientes, Auth, asistencias, ingresos e insignias no se eliminan.
 UPDATE privado.inscripciones i SET nombre_unidad=u.nombre,nombre_clase=c.nombre FROM public.usuarios m LEFT JOIN public.unidades u USING(id_unidad) LEFT JOIN public.clases c USING(id_clase) WHERE i.id_usuario=m.id_usuario AND i.id_ciclo=ciclo;
 UPDATE public.ciclos SET es_activo=false WHERE id_ciclo=ciclo;
 INSERT INTO public.ciclos(anio,es_activo) VALUES(anio,true) RETURNING id_ciclo INTO nuevo;
 UPDATE public.usuarios SET id_ciclo=NULL,id_unidad=NULL,id_clase=NULL,rol=CASE WHEN rol IN ('capitan','subcapitan') THEN 'conquistador' ELSE rol END
 WHERE id_ciclo IS NOT NULL OR id_unidad IS NOT NULL OR id_clase IS NOT NULL OR rol IN ('capitan','subcapitan');
 ELSE RAISE EXCEPTION 'Acción desconocida.' USING ERRCODE='22023'; END IF;
 INSERT INTO privado.historial_organizacion(auth_id,accion,datos) VALUES(auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION public.organizacion_panel(p_ciclo uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p jsonb; ciclo uuid; BEGIN
 p:=privado.organizacion_panel_025(p_ciclo);ciclo:=(p->>'id_ciclo')::uuid;
 p:=jsonb_set(p,'{integrantes}',coalesce((SELECT jsonb_agg(x||jsonb_build_object('fecha_incorporacion',i.fecha_incorporacion,'fecha_baja',i.fecha_baja,'inscrito',i.activo,'activo_club',u.es_activo)) FROM jsonb_array_elements(p->'integrantes') x JOIN privado.inscripciones i ON i.id_usuario=(x->>'id_usuario')::uuid AND i.id_ciclo=ciclo JOIN public.usuarios u USING(id_usuario)),'[]'));
 IF privado.es_directiva() THEN
 p:=p||jsonb_build_object('catalogo_integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'rol',coalesce(i.rol,u.rol),'activo_club',u.es_activo,'version',u.version_perfil,'inscrito',coalesce(i.activo,false),'fecha_incorporacion',i.fecha_incorporacion,'fecha_baja',i.fecha_baja,'id_unidad',i.id_unidad,'id_clase',i.id_clase) ORDER BY u.apellido,u.nombres) FROM public.usuarios u LEFT JOIN privado.inscripciones i ON i.id_usuario=u.id_usuario AND i.id_ciclo=ciclo),'[]'));
 END IF;
 RETURN p||jsonb_build_object('ciclos_version',26);
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_bloquear(p_id uuid, p_bloquear boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c privado.cuentas_miembros%ROWTYPE;b privado.cuentas_bloqueadas%ROWTYPE; BEGIN
 PERFORM privado.exigir_administrador();PERFORM pg_advisory_xact_lock(728401);
 IF p_bloquear IS NULL THEN RAISE EXCEPTION 'Revisa la cuenta.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=p_id) THEN RAISE EXCEPTION 'No se bloquea a un administrador de la página.' USING ERRCODE='22023';END IF;
 IF p_bloquear THEN
  DELETE FROM privado.cuentas_miembros WHERE id_usuario=p_id RETURNING * INTO c;
  IF c.id_usuario IS NULL THEN
   IF EXISTS(SELECT 1 FROM privado.cuentas_bloqueadas WHERE id_usuario=p_id) THEN RETURN;END IF;
   RAISE EXCEPTION 'Esa persona no tiene cuenta.' USING ERRCODE='22023';END IF;
  INSERT INTO privado.cuentas_bloqueadas(id_usuario,auth_id,vinculado_en) VALUES(c.id_usuario,c.auth_id,c.vinculado_en);
  DELETE FROM auth.sessions WHERE user_id=c.auth_id;
  DELETE FROM privado.avisos_dispositivos WHERE id_usuario=p_id;
 ELSE
  DELETE FROM privado.cuentas_bloqueadas WHERE id_usuario=p_id RETURNING * INTO b;
  IF b.id_usuario IS NULL THEN RETURN;END IF;
  INSERT INTO privado.cuentas_miembros(id_usuario,auth_id,vinculado_en) VALUES(b.id_usuario,b.auth_id,b.vinculado_en);
 END IF;
 PERFORM privado.pagina_anotar(CASE WHEN p_bloquear THEN 'bloquear' ELSE 'desbloquear' END,p_id);
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_cerrar_sesiones(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.exigir_administrador();cuenta uuid; BEGIN
 IF EXISTS(SELECT 1 FROM privado.administradores WHERE id_usuario=p_id AND principal) AND p_id<>yo THEN RAISE EXCEPTION 'Solo el administrador principal cierra sus propias sesiones.' USING ERRCODE='42501';END IF;
 SELECT auth_id INTO cuenta FROM privado.cuentas_miembros WHERE id_usuario=p_id;
 IF cuenta IS NULL THEN RAISE EXCEPTION 'Esa cuenta ya no está disponible.' USING ERRCODE='22023';END IF;
 DELETE FROM auth.sessions WHERE user_id=cuenta;
 DELETE FROM privado.avisos_dispositivos WHERE id_usuario=p_id;
 PERFORM privado.pagina_anotar('sesiones',p_id);
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_cuentas()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.exigir_administrador();
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'rol',u.rol,'bloqueada',x.bloqueada,'protegida',a.id_usuario IS NOT NULL,'principal',coalesce(a.principal,false))||privado.pagina_uso(x.auth_id) ORDER BY u.nombres,u.apellido),'[]'::jsonb)
  FROM (SELECT id_usuario,auth_id,false bloqueada FROM privado.cuentas_miembros UNION ALL SELECT id_usuario,auth_id,true FROM privado.cuentas_bloqueadas) x
  JOIN public.usuarios u USING(id_usuario) LEFT JOIN privado.administradores a USING(id_usuario) WHERE u.es_activo);
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_directiva()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.exigir_administrador(); BEGIN
 RETURN jsonb_build_object('yo',yo,'principal',(SELECT principal FROM privado.administradores WHERE id_usuario=yo),
 'directiva',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'version',u.version_perfil,'cuenta',c.auth_id IS NOT NULL,'bloqueada',b.auth_id IS NOT NULL,'entro',privado.pagina_uso(coalesce(c.auth_id,b.auth_id))->'entro') ORDER BY u.id_usuario<>yo,u.nombres,u.apellido),'[]'::jsonb)
  FROM public.usuarios u LEFT JOIN privado.cuentas_miembros c USING(id_usuario) LEFT JOIN privado.cuentas_bloqueadas b USING(id_usuario) WHERE u.es_activo AND u.rol='directiva'),
 'administradores',(SELECT jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'principal',a.principal) ORDER BY a.principal DESC) FROM privado.administradores a JOIN public.usuarios u USING(id_usuario)),
 'candidatos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido,'version',u.version_perfil,'rol',u.rol,'unidad',n.nombre,'clase',k.nombre) ORDER BY u.rol<>'consejero',u.nombres,u.apellido),'[]'::jsonb)
  FROM public.usuarios u LEFT JOIN public.unidades n ON n.id_unidad=u.id_unidad LEFT JOIN public.clases k ON k.id_clase=u.id_clase WHERE u.es_activo AND u.rol<>'directiva'));
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_estado()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE hoy timestamptz:=date_trunc('day',now() AT TIME ZONE 'America/Mexico_City') AT TIME ZONE 'America/Mexico_City';mes timestamptz:=date_trunc('month',now() AT TIME ZONE 'America/Mexico_City') AT TIME ZONE 'America/Mexico_City'; BEGIN
 PERFORM privado.exigir_administrador();
 RETURN jsonb_build_object(
 'avisos',jsonb_build_object('visto',(SELECT visto_en FROM privado.avisos_servidor),'al_dia',coalesce((SELECT visto_en>now()-interval '20 minutes' FROM privado.avisos_servidor),false),
  'enviados',(SELECT count(*) FROM privado.avisos_envios WHERE enviado_en>=hoy),'fallas',(SELECT count(*) FROM privado.avisos_envios WHERE enviado_en IS NULL AND intentos>=3 AND tomado_en>=hoy),'dispositivos',(SELECT count(*) FROM privado.avisos_dispositivos)),
 'correos',jsonb_build_object('ultimo',(SELECT max(h.creado_en) FROM privado.historial_vinculaciones h JOIN privado.invitaciones_cuenta i USING(id_usuario)),
  'mes',(SELECT count(*) FROM privado.historial_vinculaciones h JOIN privado.invitaciones_cuenta i USING(id_usuario) WHERE h.creado_en>=mes),
  'pendientes',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_usuario',u.id_usuario,'nombre',u.nombres||' '||u.apellido) ORDER BY i.actualizado_en),'[]'::jsonb) FROM privado.invitaciones_cuenta i JOIN public.usuarios u USING(id_usuario) WHERE i.estado='Aprobada' AND u.es_activo)),
 'espacio',jsonb_build_object('datos',pg_database_size(current_database()),'fotos',(SELECT coalesce(sum((to_jsonb(o)->'metadata'->>'size')::bigint),0) FROM storage.objects o)),
 'version',(SELECT max(version) FROM privado.migraciones));
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_historial(p_grupo text DEFAULT NULL::text, p_antes timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.exigir_administrador();
 RETURN (WITH cuentas AS (SELECT id_usuario,auth_id FROM privado.cuentas_miembros UNION ALL SELECT id_usuario,auth_id FROM privado.cuentas_bloqueadas),
 hechos AS (
  SELECT CASE WHEN b.accion IN ('cargo','respaldo','respaldo_quitar') THEN 'cargos' WHEN b.accion='salud' THEN 'salud' ELSE 'cuentas' END grupo,b.creado_en fecha,b.autor,b.afectado,
   CASE b.accion WHEN 'cargo' THEN CASE WHEN b.datos->>'ahora'='directiva' THEN 'Nombró directivo a %' WHEN b.datos->>'antes'='directiva' THEN 'Quitó el cargo de Directiva a %' WHEN b.datos->>'ahora'='consejero' THEN 'Nombró consejero a %' ELSE 'Quitó el cargo de consejero a %' END
    WHEN 'respaldo' THEN 'Eligió de respaldo a %' WHEN 'respaldo_quitar' THEN 'Quitó de respaldo a %' WHEN 'salud' THEN 'Cambió la ficha de salud de %' WHEN 'bloquear' THEN 'Bloqueó la cuenta de %' WHEN 'desbloquear' THEN 'Desbloqueó la cuenta de %'
    WHEN 'sesiones' THEN 'Cerró las sesiones de %' WHEN 'cuenta_aprobar' THEN 'Invitó a %' ELSE 'Rechazó la cuenta de %' END texto
  FROM privado.pagina_bitacora b
  UNION ALL SELECT 'cuentas',h.creado_en,c.id_usuario,h.id_usuario,CASE h.accion WHEN 'activar' THEN 'Reactivó a %' ELSE 'Desactivó a %' END FROM privado.historial_perfiles h LEFT JOIN cuentas c USING(auth_id) WHERE h.accion IN ('activar','desactivar')
  UNION ALL SELECT 'salud',h.generada_en,h.generada_por,NULL,'Generó la hoja de salud de '||h.cuantos||CASE h.cuantos WHEN 1 THEN ' integrante' ELSE ' integrantes' END FROM privado.hojas_salud h
  UNION ALL SELECT 'dinero',p.anulado_en,p.anulado_por,p.id_usuario,CASE WHEN EXISTS(SELECT 1 FROM privado.tesoreria_pagos n WHERE n.corrige=p.id) THEN 'Corrigió' ELSE 'Anuló' END||' un pago de '||to_char((SELECT coalesce(sum(a.importe),0) FROM privado.tesoreria_aplicaciones a WHERE a.pago=p.id)/100.0,'FM"$"999,990.00')||' de %' FROM privado.tesoreria_pagos p WHERE p.anulado_en IS NOT NULL
  UNION ALL SELECT 'dinero',t.creado_en,t.autor,(t.datos->>'id_usuario')::uuid,'Cambió la beca de %' FROM privado.tesoreria_bitacora t WHERE t.accion='beca'
  UNION ALL SELECT 'dinero',t.creado_en,t.autor,NULL,CASE t.accion WHEN 'cobro_eliminar' THEN 'Eliminó el cobro '||coalesce((SELECT nombre FROM privado.tesoreria_cobros WHERE id=(t.datos->>'id')::uuid),'') ELSE 'Eliminó el gasto '||coalesce((SELECT concepto FROM privado.tesoreria_gastos WHERE id=(t.datos->>'id')::uuid),'') END FROM privado.tesoreria_bitacora t WHERE t.accion IN ('cobro_eliminar','gasto_eliminar')
  UNION ALL SELECT 'anios',o.fecha,c.id_usuario,NULL,CASE o.accion WHEN 'finalizar_ciclo' THEN 'Cerró el año ' WHEN 'reabrir_ciclo' THEN 'Reabrió el año ' ELSE 'Reabrió un periodo de ' END||coalesce((SELECT anio::text FROM public.ciclos WHERE id_ciclo::text=o.datos->>'id_ciclo'),'') FROM privado.competencia_operaciones o LEFT JOIN cuentas c USING(auth_id) WHERE o.accion IN ('finalizar_ciclo','reabrir_ciclo','reabrir_corte')
  UNION ALL SELECT 'anios',h.fecha,c.id_usuario,NULL,'Abrió el año '||coalesce(h.datos->>'anio','') FROM privado.historial_organizacion h LEFT JOIN cuentas c USING(auth_id) WHERE h.accion='ciclo'),
 elegidos AS (SELECT * FROM hechos WHERE (p_grupo IS NULL OR grupo=p_grupo) AND (p_antes IS NULL OR fecha<p_antes) ORDER BY fecha DESC LIMIT 51)
 SELECT jsonb_build_object('mas',(SELECT count(*)>50 FROM elegidos),'hechos',coalesce(jsonb_agg(jsonb_build_object('fecha',e.fecha,'texto',replace(e.texto,'%',coalesce(x.nombres||' '||x.apellido,'alguien')),'autor',u.nombres||' '||u.apellido) ORDER BY e.fecha DESC),'[]'::jsonb))
 FROM (SELECT * FROM elegidos ORDER BY fecha DESC LIMIT 50) e LEFT JOIN public.usuarios x ON x.id_usuario=e.afectado LEFT JOIN public.usuarios u ON u.id_usuario=e.autor);
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_nombrar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE:=privado.pagina_integrante(p_id,p_version); BEGIN
 IF u.rol='directiva' THEN RETURN;END IF;
 UPDATE public.usuarios SET rol='directiva',id_unidad=NULL,id_clase=NULL WHERE id_usuario=p_id;
 INSERT INTO privado.historial_perfiles(id_usuario,auth_id,accion) VALUES(p_id,auth.uid(),'editar');
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_permiso()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('administrador',privado.es_administrador(),'cargos',privado.es_directiva() AND NOT privado.falta_administrador());
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_quitar_cargo(p_id uuid, p_version bigint, p_rol text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE u public.usuarios%ROWTYPE:=privado.pagina_integrante(p_id,p_version); BEGIN
 IF p_rol IS NULL OR p_rol NOT IN ('consejero','conquistador') THEN RAISE EXCEPTION 'Elige el nuevo cargo.' USING ERRCODE='22023';END IF;
 IF u.rol<>'directiva' THEN RAISE EXCEPTION 'Ya no es parte de la Directiva.' USING ERRCODE='40001';END IF;
 UPDATE public.usuarios SET rol=p_rol,id_unidad=NULL,id_clase=NULL WHERE id_usuario=p_id;
 INSERT INTO privado.historial_perfiles(id_usuario,auth_id,accion) VALUES(p_id,auth.uid(),'editar');
END $function$;

CREATE OR REPLACE FUNCTION public.pagina_respaldo(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.exigir_administrador();anterior uuid; BEGIN
 PERFORM pg_advisory_xact_lock(728401);
 IF NOT (SELECT principal FROM privado.administradores WHERE id_usuario=yo) THEN RAISE EXCEPTION 'Solo el administrador principal elige el respaldo.' USING ERRCODE='42501';END IF;
 IF p_id=yo THEN RAISE EXCEPTION 'El respaldo debe ser otra persona.' USING ERRCODE='22023';END IF;
 IF p_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.usuarios u JOIN privado.cuentas_miembros USING(id_usuario) WHERE u.id_usuario=p_id AND u.es_activo AND u.rol='directiva') THEN RAISE EXCEPTION 'Elige a un directivo con cuenta.' USING ERRCODE='22023';END IF;
 SELECT id_usuario INTO anterior FROM privado.administradores WHERE NOT principal;
 IF anterior IS NOT DISTINCT FROM p_id THEN RETURN;END IF;
 DELETE FROM privado.administradores WHERE NOT principal;
 IF p_id IS NULL THEN PERFORM privado.pagina_anotar('respaldo_quitar',anterior);
 ELSE INSERT INTO privado.administradores(id_usuario) VALUES(p_id);PERFORM privado.pagina_anotar('respaldo',p_id);END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.perfil_personales(p_usuario uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE acceso text:=privado.acceso_expediente(p_usuario); c privado.usuarios_contacto%ROWTYPE; s privado.usuarios_salud%ROWTYPE; BEGIN
 IF acceso IS NULL THEN RAISE EXCEPTION 'No tienes acceso a estos datos.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM privado.usuarios_contacto WHERE id_usuario=p_usuario;
 SELECT * INTO s FROM privado.usuarios_salud WHERE id_usuario=p_usuario;
 -- Consejero y capitán: solo lo urgente. Al resto ni siquiera se le envía.
 IF acceso<>'directiva' THEN
  RETURN jsonb_build_object('acceso',acceso,'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,'tipo_sangre',s.tipo_sangre,
   'emergencia_telefono',coalesce(c.celular_tutor,c.emergencia_telefono),'parentesco',c.emergencia_parentesco);
 END IF;
 RETURN jsonb_build_object('acceso',acceso,'correo_personal',c.correo_personal,'telefono_personal',c.celular,'telefono_casa',c.telefono_casa,
  'fecha_nacimiento',c.fecha_nacimiento,'nombre_tutor',c.nombre_tutor,'telefono_tutor',c.celular_tutor,'parentesco',c.emergencia_parentesco,
  'domicilio_calle',c.domicilio_calle,'domicilio_ciudad',c.domicilio_ciudad,'domicilio_estado',c.domicilio_estado,'domicilio_cp',c.domicilio_cp,
  'bautizado',CASE c.bautizado WHEN true THEN 'si' WHEN false THEN 'no' END,'iglesia',c.iglesia,
  'emergencia_telefono',coalesce(c.celular_tutor,c.emergencia_telefono),
  'version_salud',coalesce(s.version,0),'seguro',s.seguro,'padecimientos',s.padecimientos,'alergias',s.alergias,'alergia_medicamentos',s.alergia_medicamentos,
  'medicamentos',s.medicamentos,'tipo_sangre',s.tipo_sangre,'historial',to_jsonb(s.historial),'historial_otro',s.historial_otro,
  'salud_actualizada_en',s.actualizado_en,'salud_origen',s.origen,'salud_aceptada_en',s.aceptada_en,
  'salud_actualizada_por',(SELECT x.nombres||' '||x.apellido FROM public.usuarios x WHERE x.id_usuario=s.actualizado_por),
  'ficha_completa',privado.ficha_completa(p_usuario),
  'cuenta_estado',privado.cuenta_estado(p_usuario));
END $function$;

CREATE OR REPLACE FUNCTION public.periodo_administrar(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; anterior privado.competencia_operaciones%ROWTYPE; p privado.competencia_periodos%ROWTYPE; v_desde date; v_hasta date; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos.' USING ERRCODE='42501';END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
  IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Identificador reutilizado.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 SELECT id_ciclo INTO ciclo FROM public.ciclos WHERE es_activo;
 IF ciclo IS NULL OR ciclo IS DISTINCT FROM (p_datos->>'id_ciclo')::uuid THEN RAISE EXCEPTION 'El ciclo cambió. Actualiza.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN RAISE EXCEPTION 'Reabre el ciclo antes de cambiar sus periodos.' USING ERRCODE='22023';END IF;
 IF p_accion='periodo_meses' THEN
  IF privado.crear_meses_ciclo(ciclo)=0 THEN RAISE EXCEPTION 'No hay meses disponibles por crear.' USING ERRCODE='22023';END IF;
 ELSIF p_accion IN ('periodo_editar','periodo_eliminar') THEN
  SELECT * INTO p FROM privado.competencia_periodos WHERE id=(p_datos->>'periodo')::uuid AND id_ciclo=ciclo FOR UPDATE;
  IF p.id IS NULL OR p.corte IS NOT NULL THEN RAISE EXCEPTION 'Solo se pueden cambiar periodos abiertos.' USING ERRCODE='22023';END IF;
  -- Evita sobrescribir un cambio hecho desde otro dispositivo.
  IF p.nombre IS DISTINCT FROM p_datos->'anterior'->>'nombre' OR p.desde IS DISTINCT FROM (p_datos->'anterior'->>'desde')::date OR p.hasta IS DISTINCT FROM (p_datos->'anterior'->>'hasta')::date THEN
   RAISE EXCEPTION 'El periodo cambió. Actualiza antes de guardar.' USING ERRCODE='40001';END IF;
  IF p_accion='periodo_eliminar' THEN
   IF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id) THEN RAISE EXCEPTION 'Este periodo tiene puntajes guardados y no se puede eliminar.' USING ERRCODE='22023';END IF;
   DELETE FROM privado.competencia_periodos WHERE id=p.id;
  ELSE
   v_desde:=(p_datos->>'desde')::date;v_hasta:=(p_datos->>'hasta')::date;
   IF v_desde IS NULL OR v_hasta IS NULL OR v_hasta<v_desde OR length(btrim(coalesce(p_datos->>'nombre',''))) NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'Revisa el nombre y las fechas del periodo.' USING ERRCODE='22023';END IF;
   IF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id AND fecha NOT BETWEEN v_desde AND v_hasta) THEN RAISE EXCEPTION 'Hay puntajes guardados fuera de esas fechas. El periodo debe incluirlos.' USING ERRCODE='22023';END IF;
   -- validar_periodo_026 comprueba el año y que no se superponga con otro.
   UPDATE privado.competencia_periodos SET nombre=btrim(p_datos->>'nombre'),desde=v_desde,hasta=v_hasta WHERE id=p.id;
  END IF;
 ELSE RAISE EXCEPTION 'Acción no disponible.' USING ERRCODE='22023';END IF;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION public.periodo_previsualizar(p_periodo uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ciclo uuid; anio int; p privado.competencia_periodos%ROWTYPE; inicio date; fin date; hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date;
 resultado jsonb; pendientes jsonb; bloqueo text; contenido jsonb;
BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva puede consultar la vista previa.' USING ERRCODE='42501';END IF;
 SELECT c.id_ciclo,c.anio INTO ciclo,anio FROM public.ciclos c WHERE es_activo;
 IF ciclo IS NULL THEN RAISE EXCEPTION 'Crea primero un ciclo en Administración → Ciclos.' USING ERRCODE='22023';END IF;
 IF p_periodo IS NULL THEN
 inicio:=make_date(anio,1,1);fin:=make_date(anio,12,31);
 IF EXISTS(SELECT 1 FROM privado.competencia_periodos WHERE id_ciclo=ciclo AND corte IS NULL) THEN bloqueo:='Cierra todos los periodos antes de publicar el resultado anual.';END IF;
 ELSE
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=p_periodo AND id_ciclo=ciclo;
 IF p.id IS NULL THEN RAISE EXCEPTION 'Periodo no disponible.' USING ERRCODE='22023';END IF;
 inicio:=p.desde;fin:=CASE WHEN p.corte IS NOT NULL THEN p.hasta ELSE least(p.hasta,hoy) END;
 IF p.corte IS NOT NULL THEN bloqueo:='El periodo ya está cerrado.';
 ELSIF inicio>hoy THEN bloqueo:='El periodo aún no comienza.';
 ELSIF EXISTS(SELECT 1 FROM privado.competencia_hojas WHERE periodo_id=p.id AND fecha>fin) THEN bloqueo:='Hay puntajes guardados en fechas futuras. Corrige esas capturas antes del cierre anticipado para conservar su periodo.';END IF;
 END IF;
 IF EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo) THEN bloqueo:='El ciclo ya está cerrado.';END IF;
 resultado:=privado.competencia_ranking(ciclo,inicio,greatest(inicio,fin),true)-'destacados';
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'nombre',r.nombre,'fecha',r.fecha) ORDER BY r.fecha,r.id),'[]') INTO pendientes
 FROM privado.reuniones r LEFT JOIN privado.competencia_hojas h ON h.reunion=r.id
 WHERE r.id_ciclo=ciclo AND r.tipo='regular' AND NOT r.eliminado AND r.estado<>'anulada' AND r.fecha BETWEEN inicio AND fin AND NOT coalesce(h.cerrado,false);
 contenido:=jsonb_build_object('id_ciclo',ciclo,'periodo',p_periodo,'nombre',coalesce(p.nombre,'Ciclo '||anio),'desde',inicio,'hasta',fin,'hasta_prevista',p.hasta,'anual',p_periodo IS NULL,
 'anticipado',p_periodo IS NOT NULL AND fin<p.hasta,'resultados',resultado,'ganadores',privado.ganadores_periodo(resultado),'pendientes',pendientes,'bloqueo',bloqueo,'puede_cerrar',bloqueo IS NULL);
 RETURN contenido||jsonb_build_object('revision',md5(contenido::text));
END $function$;

CREATE OR REPLACE FUNCTION public.periodos_ciclo(p_ciclo uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p jsonb; ciclo uuid; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva administra periodos y ciclos.' USING ERRCODE='42501';END IF;
 p:=public.organizacion_panel(p_ciclo);ciclo:=(p->>'id_ciclo')::uuid;
 RETURN p||jsonb_build_object('admin',true,'anio',(SELECT anio FROM public.ciclos WHERE id_ciclo=ciclo),
 'hoy',(now() AT TIME ZONE 'America/Mexico_City')::date,'ciclo_finalizado',EXISTS(SELECT 1 FROM privado.competencia_finales WHERE id_ciclo=ciclo),
 'periodos',coalesce((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.desde) FROM privado.competencia_periodos x WHERE x.id_ciclo=ciclo),'[]'),
 'reuniones','[]'::jsonb,'cortes','[]'::jsonb);
END $function$;

CREATE OR REPLACE FUNCTION public.periodos_resultado(p_periodo uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p privado.competencia_periodos%ROWTYPE;BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva consulta el archivo.' USING ERRCODE='42501';END IF;
 SELECT * INTO p FROM privado.competencia_periodos WHERE id=p_periodo;
 IF p.id IS NULL THEN RAISE EXCEPTION 'Periodo no disponible.' USING ERRCODE='22023';END IF;
 RETURN jsonb_build_object('nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',false,'pendientes','[]'::jsonb,'puede_cerrar',false,'resultados',privado.competencia_ranking(p.id_ciclo,p.desde,p.hasta,true));
END $function$;

CREATE OR REPLACE FUNCTION public.presentacion_integrantes()
 RETURNS TABLE(id_usuario uuid, es_directiva boolean, cobra_cuotas boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT u.id_usuario,u.rol='directiva',u.rol IN ('conquistador','capitan','subcapitan')
  FROM public.directorio_portal() d
  JOIN public.usuarios u ON u.id_usuario=d.id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.resultados_detalle(p_publicacion uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p privado.resultados_publicaciones%ROWTYPE;BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 SELECT r.* INTO p FROM privado.resultados_publicaciones r JOIN public.ciclos c USING(id_ciclo)
 WHERE r.id=p_publicacion AND c.es_activo AND r.retirado_en IS NULL AND (r.anual OR r.publicado_hasta>now());
 IF p.id IS NULL THEN RAISE EXCEPTION 'Esta publicación terminó o fue retirada.' USING ERRCODE='22023';END IF;
 RETURN jsonb_build_object('id',p.id,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',p.anual,'publicado_hasta',p.publicado_hasta,
 'resultados',privado.competencia_ranking(p.id_ciclo,p.desde,p.hasta,true)-'destacados','ganadores',p.ganadores);
END $function$;

CREATE OR REPLACE FUNCTION public.resultados_marcar(p_publicacion uuid, p_tipo text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE usuario uuid:=privado.mi_id();filas int; BEGIN
 IF usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 IF p_tipo NOT IN ('aviso','notificacion') OR p_tipo IS NULL THEN RAISE EXCEPTION 'Acción no válida.' USING ERRCODE='22023';END IF;
 IF NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones WHERE id=p_publicacion) THEN RETURN false;END IF;
 IF p_tipo='aviso' THEN
 IF NOT EXISTS(SELECT 1 FROM privado.resultados_publicaciones p JOIN public.ciclos c USING(id_ciclo) WHERE p.id=p_publicacion AND c.es_activo AND p.retirado_en IS NULL AND (p.anual OR p.publicado_hasta>now())) THEN RETURN false;END IF;
 INSERT INTO privado.resultados_lecturas(publicacion,id_usuario,aviso_visto) VALUES(p_publicacion,usuario,now())
 ON CONFLICT(publicacion,id_usuario) DO UPDATE SET aviso_visto=now() WHERE privado.resultados_lecturas.aviso_visto IS NULL;
 ELSE
 INSERT INTO privado.resultados_lecturas(publicacion,id_usuario,notificacion_leida) VALUES(p_publicacion,usuario,now())
 ON CONFLICT(publicacion,id_usuario) DO UPDATE SET notificacion_leida=now();
 END IF;
 GET DIAGNOSTICS filas=ROW_COUNT;RETURN filas>0;
END $function$;

CREATE OR REPLACE FUNCTION public.resultados_notificaciones()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE usuario uuid:=privado.mi_id();BEGIN
 IF usuario IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN coalesce((SELECT jsonb_agg(jsonb_build_object('id',p.id,'corte',p.corte,'nombre',p.nombre,'desde',p.desde,'hasta',p.hasta,'anual',p.anual,'creado_en',p.creado_en,'publicado_hasta',p.publicado_hasta,
 'vigente',p.retirado_en IS NULL AND coalesce(c.es_activo,false) AND (p.anual OR p.publicado_hasta>now()),'retirada',p.retirado_en IS NOT NULL,
 'vista',l.aviso_visto IS NOT NULL,'leida',l.notificacion_leida IS NOT NULL,
 'ganadores',CASE WHEN p.retirado_en IS NULL AND c.es_activo AND (p.anual OR p.publicado_hasta>now()) THEN p.ganadores ELSE NULL END) ORDER BY p.creado_en DESC,p.id)
 FROM privado.resultados_publicaciones p LEFT JOIN public.ciclos c USING(id_ciclo) LEFT JOIN privado.resultados_lecturas l ON l.publicacion=p.id AND l.id_usuario=usuario),'[]');
END $function$;

CREATE OR REPLACE FUNCTION public.reto_anotar(p_operacion uuid, p_reto uuid, p_fecha date, p_avances jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.retos%ROWTYPE; es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); BEGIN
 IF NOT es_admin AND mia IS NULL THEN RAISE EXCEPTION 'Solo Directiva y el consejero de la unidad anotan avances.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_reto AND NOT x.eliminado FOR UPDATE OF x;
 IF t.id IS NULL OR t.terminado_en IS NOT NULL THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.reto_avances WHERE operacion=p_operacion) THEN
  IF EXISTS(SELECT 1 FROM privado.reto_avances WHERE operacion=p_operacion AND (reto<>p_reto OR anotado_por IS DISTINCT FROM privado.mi_id())) THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023';END IF;
  RETURN;
 END IF;
 IF t.fuente<>'manual' THEN RAISE EXCEPTION 'Este reto se cuenta solo con las asistencias.' USING ERRCODE='22023';END IF;
 IF p_operacion IS NULL OR p_fecha IS NULL OR p_fecha NOT BETWEEN t.desde AND least(t.hasta,(now() AT TIME ZONE 'America/Mexico_City')::date) THEN RAISE EXCEPTION 'La fecha debe estar dentro del reto y no ser futura.' USING ERRCODE='22023';END IF;
 IF jsonb_typeof(p_avances) IS DISTINCT FROM 'object' OR p_avances='{}'::jsonb OR EXISTS(SELECT 1 FROM jsonb_each_text(p_avances) e WHERE e.value IS NULL OR e.value !~ '^[0-9]{1,5}$' OR e.value::int NOT BETWEEN 1 AND 10000) THEN RAISE EXCEPTION 'Escribe cuánto avanzó al menos una persona.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_object_keys(p_avances) k WHERE NOT EXISTS(SELECT 1 FROM privado.reto_filas(p_reto) f WHERE f.id_usuario::text=k AND (es_admin OR f.id_unidad=mia))) THEN RAISE EXCEPTION 'Alguien de la lista no participa o no es de tu unidad.' USING ERRCODE='42501';END IF;
 INSERT INTO privado.reto_avances(operacion,reto,id_usuario,fecha,cantidad,anotado_por) SELECT p_operacion,p_reto,e.key::uuid,p_fecha,e.value::int,privado.mi_id() FROM jsonb_each_text(p_avances) e;
END $function$;

CREATE OR REPLACE FUNCTION public.reto_eliminar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva elimina retos.' USING ERRCODE='42501';END IF;
 UPDATE privado.retos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND terminado_en IS NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.reto_guardar(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.retos%ROWTYPE; c public.ciclos%ROWTYPE; n privado.retos%ROWTYPE; BEGIN
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva crea retos.' USING ERRCODE='42501';END IF;
 SELECT * INTO c FROM public.ciclos WHERE es_activo;
 IF c.id_ciclo IS NULL THEN RAISE EXCEPTION 'Abre primero un ciclo.' USING ERRCODE='22023';END IF;
 n.nombre:=btrim(p_datos->>'nombre');n.desde:=(p_datos->>'desde')::date;n.hasta:=(p_datos->>'hasta')::date;n.tipo:=p_datos->>'tipo';n.fuente:=p_datos->>'fuente';
 n.medida:=CASE WHEN n.fuente='asistencia' THEN 'asistencias' ELSE btrim(p_datos->>'medida') END;n.meta:=(p_datos->>'meta')::int;n.premio_puntos:=(p_datos->>'premio_puntos')::int;n.premio_texto:=nullif(btrim(p_datos->>'premio_texto'),'');
 IF coalesce(length(n.nombre),0) NOT BETWEEN 1 AND 80 THEN RAISE EXCEPTION 'Escribe el nombre del reto.' USING ERRCODE='22023';END IF;
 IF n.desde IS NULL OR n.hasta IS NULL OR n.hasta<n.desde OR extract(year FROM n.desde)<>c.anio OR extract(year FROM n.hasta)<>c.anio THEN RAISE EXCEPTION 'Revisa las fechas: deben ser de % y terminar después de empezar.',c.anio USING ERRCODE='22023';END IF;
 IF coalesce(n.tipo NOT IN ('unidad','integrante'),true) OR coalesce(n.fuente NOT IN ('manual','asistencia'),true) OR coalesce(length(n.medida),0) NOT BETWEEN 1 AND 40 THEN RAISE EXCEPTION 'Revisa quién compite y qué se cuenta.' USING ERRCODE='22023';END IF;
 IF coalesce(n.meta,0) NOT BETWEEN 1 AND 10000 THEN RAISE EXCEPTION 'La meta va de 1 a 10000.' USING ERRCODE='22023';END IF;
 IF n.premio_puntos NOT BETWEEN 1 AND 10000 OR length(n.premio_texto)>100 OR (n.premio_puntos IS NOT NULL AND n.premio_texto IS NOT NULL) THEN RAISE EXCEPTION 'Revisa el premio.' USING ERRCODE='22023';END IF;
 SELECT * INTO t FROM privado.retos WHERE id=p_id FOR UPDATE;
 -- Repetir el mismo envío no crea otro.
 IF t.id IS NOT NULL AND p_version IS NULL AND t.creado_por=privado.mi_id() AND t.version=1 AND NOT t.eliminado THEN RETURN;END IF;
 IF t.id IS NULL AND p_version IS NOT NULL OR t.id IS NOT NULL AND (t.eliminado OR t.version IS DISTINCT FROM p_version) THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF EXISTS(SELECT 1 FROM privado.retos x WHERE x.id_ciclo=c.id_ciclo AND x.id<>p_id AND NOT x.eliminado AND lower(btrim(x.nombre))=lower(n.nombre)) THEN RAISE EXCEPTION 'Ya hay un reto con ese nombre este año.' USING ERRCODE='22023';END IF;
 IF t.id IS NULL THEN
  INSERT INTO privado.retos(id,id_ciclo,nombre,desde,hasta,tipo,fuente,medida,meta,premio_puntos,premio_texto,creado_por) VALUES(p_id,c.id_ciclo,n.nombre,n.desde,n.hasta,n.tipo,n.fuente,n.medida,n.meta,n.premio_puntos,n.premio_texto,privado.mi_id());
  RETURN;
 END IF;
 IF t.terminado_en IS NOT NULL OR t.id_ciclo<>c.id_ciclo THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM privado.reto_avances a WHERE a.reto=p_id AND a.quitado_en IS NULL AND (n.fuente<>'manual' OR a.fecha NOT BETWEEN n.desde AND n.hasta)) THEN RAISE EXCEPTION 'Ya hay avance anotado fuera de ese cambio. Quítalo antes o conserva las fechas y lo que se cuenta.' USING ERRCODE='22023';END IF;
 UPDATE privado.retos SET nombre=n.nombre,desde=n.desde,hasta=n.hasta,tipo=n.tipo,fuente=n.fuente,medida=n.medida,meta=n.meta,premio_puntos=n.premio_puntos,premio_texto=n.premio_texto,version=version+1 WHERE id=p_id;
END $function$;

CREATE OR REPLACE FUNCTION public.reto_movimientos(p_reto uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); BEGIN
 IF NOT es_admin AND mia IS NULL THEN RAISE EXCEPTION 'No tienes acceso a estos avances.' USING ERRCODE='42501';END IF;
 RETURN (SELECT coalesce(jsonb_agg(jsonb_build_object('id',a.id,'nombre',u.nombres||' '||u.apellido,'fecha',a.fecha,'cantidad',a.cantidad,'autor',q.nombres||' '||q.apellido) ORDER BY a.fecha DESC,a.anotado_en DESC,u.nombres,a.id),'[]'::jsonb)
  FROM privado.reto_avances a JOIN privado.retos t ON t.id=a.reto AND NOT t.eliminado JOIN public.usuarios u ON u.id_usuario=a.id_usuario LEFT JOIN public.usuarios q ON q.id_usuario=a.anotado_por
  WHERE a.reto=p_reto AND a.quitado_en IS NULL AND (es_admin OR EXISTS(SELECT 1 FROM privado.reto_filas(p_reto) f WHERE f.id_usuario=a.id_usuario AND f.id_unidad=mia)));
END $function$;

CREATE OR REPLACE FUNCTION public.reto_quitar_avance(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE a privado.reto_avances%ROWTYPE; t privado.retos%ROWTYPE; BEGIN
 SELECT * INTO a FROM privado.reto_avances WHERE id=p_id;
 SELECT * INTO t FROM privado.retos WHERE id=a.reto FOR UPDATE;
 IF NOT coalesce(privado.es_directiva(),false) AND NOT EXISTS(SELECT 1 FROM privado.reto_filas(a.reto) f WHERE f.id_usuario=a.id_usuario AND f.id_unidad=privado.reto_unidad_consejero()) THEN RAISE EXCEPTION 'No puedes corregir este avance.' USING ERRCODE='42501';END IF;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NOT NULL THEN RAISE EXCEPTION 'El reto ya terminó.' USING ERRCODE='22023';END IF;
 UPDATE privado.reto_avances SET quitado_por=privado.mi_id(),quitado_en=now() WHERE id=p_id AND quitado_en IS NULL;
END $function$;

CREATE OR REPLACE FUNCTION public.reto_reabrir(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.retos%ROWTYPE; n int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva reabre retos.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NULL OR t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF t.premio_reunion IS NOT NULL THEN
  IF NOT EXISTS(SELECT 1 FROM privado.reto_reuniones() r WHERE r.id=t.premio_reunion) THEN RAISE EXCEPTION 'Los puntos ya están en un periodo cerrado. Reabre primero el periodo.' USING ERRCODE='22023';END IF;
  DELETE FROM privado.competencia_extras WHERE reunion=t.premio_reunion AND motivo='Reto: '||t.nombre AND puntos=t.premio_puntos
   AND (t.tipo='unidad' AND id_usuario IS NULL AND id_unidad=ANY(t.ganadores) OR t.tipo='integrante' AND id_usuario=ANY(t.ganadores));
  GET DIAGNOSTICS n=ROW_COUNT;
  IF n<>cardinality(t.ganadores) THEN RAISE EXCEPTION 'Los puntos de este reto se cambiaron en la reunión. Corrígelos ahí.' USING ERRCODE='22023';END IF;
  UPDATE privado.competencia_hojas SET version=version+1 WHERE reunion=t.premio_reunion;
 END IF;
 UPDATE privado.retos SET filas=NULL,ganadores=NULL,premio_reunion=NULL,terminado_en=NULL,terminado_por=NULL,version=version+1 WHERE id=p_id;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(gen_random_uuid(),auth.uid(),'reto_reabrir',jsonb_build_object('id_ciclo',t.id_ciclo,'reto',p_id));
END $function$;

CREATE OR REPLACE FUNCTION public.reto_terminar(p_id uuid, p_version bigint, p_ganadores uuid[], p_reunion uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE t privado.retos%ROWTYPE; g uuid[]; n int; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT coalesce(privado.es_directiva(),false) THEN RAISE EXCEPTION 'Solo Directiva termina retos.' USING ERRCODE='42501';END IF;
 SELECT x.* INTO t FROM privado.retos x JOIN public.ciclos c ON c.id_ciclo=x.id_ciclo AND c.es_activo WHERE x.id=p_id FOR UPDATE OF x;
 IF t.id IS NULL OR t.eliminado OR t.terminado_en IS NOT NULL OR t.version IS DISTINCT FROM p_version THEN RAISE EXCEPTION 'El reto cambió.' USING ERRCODE='40001';END IF;
 IF t.desde>(now() AT TIME ZONE 'America/Mexico_City')::date THEN RAISE EXCEPTION 'El reto todavía no empieza.' USING ERRCODE='22023';END IF;
 g:=privado.reto_ganadores(p_id);
 IF g IS DISTINCT FROM (SELECT coalesce(array_agg(x ORDER BY x),'{}') FROM unnest(p_ganadores) x) THEN RAISE EXCEPTION 'El avance cambió.' USING ERRCODE='40001';END IF;
 IF t.premio_puntos IS NOT NULL AND cardinality(g)>0 THEN
  IF p_reunion IS NULL OR NOT EXISTS(SELECT 1 FROM privado.reto_reuniones() r WHERE r.id=p_reunion) THEN RAISE EXCEPTION 'Elige una reunión con puntos guardados y el periodo abierto.' USING ERRCODE='22023';END IF;
  IF t.tipo='unidad' THEN
   INSERT INTO privado.competencia_extras(reunion,id_unidad,unidad,puntos,motivo) SELECT p_reunion,u.id_unidad,u.nombre,t.premio_puntos,'Reto: '||t.nombre FROM public.unidades u WHERE u.id_unidad=ANY(g);
  ELSE
   INSERT INTO privado.competencia_extras(reunion,id_usuario,id_unidad,nombre,unidad,puntos,motivo) SELECT p_reunion,m.id_usuario,m.id_unidad,m.nombre,m.unidad,t.premio_puntos,'Reto: '||t.nombre FROM privado.competencia_marcas m WHERE m.reunion=p_reunion AND m.id_usuario=ANY(g);
  END IF;
  GET DIAGNOSTICS n=ROW_COUNT;
  IF n<>cardinality(g) THEN RAISE EXCEPTION 'Alguien que lo logró no está en la lista de esa reunión. Elige otra.' USING ERRCODE='22023';END IF;
  UPDATE privado.competencia_hojas SET version=version+1 WHERE reunion=p_reunion;
 ELSE p_reunion:=NULL;END IF;
 UPDATE privado.retos SET filas=(SELECT coalesce(jsonb_agg(to_jsonb(f)),'[]'::jsonb) FROM privado.reto_filas(p_id) f),ganadores=g,premio_reunion=p_reunion,terminado_en=now(),terminado_por=privado.mi_id(),version=version+1 WHERE id=p_id;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(gen_random_uuid(),auth.uid(),'reto_terminar',jsonb_build_object('id_ciclo',t.id_ciclo,'reto',p_id,'reunion',p_reunion));
END $function$;

CREATE OR REPLACE FUNCTION public.retos_listar()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE yo uuid:=privado.mi_id(); es_admin boolean:=coalesce(privado.es_directiva(),false); mia uuid:=privado.reto_unidad_consejero(); hoy date:=(now() AT TIME ZONE 'America/Mexico_City')::date; BEGIN
 IF yo IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object('hoy',hoy,'admin',es_admin,'anio',(SELECT anio FROM public.ciclos WHERE es_activo),
 'reuniones',CASE WHEN es_admin THEN coalesce((SELECT jsonb_agg(to_jsonb(x) ORDER BY x.fecha DESC,x.nombre) FROM privado.reto_reuniones() x),'[]'::jsonb) ELSE '[]'::jsonb END,
 'retos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',t.id,'version',t.version,'nombre',t.nombre,'desde',t.desde,'hasta',t.hasta,'tipo',t.tipo,'fuente',t.fuente,'medida',t.medida,'meta',t.meta,
  'premio_puntos',t.premio_puntos,'premio_texto',t.premio_texto,'terminado',t.terminado_en IS NOT NULL,
  'puede_anotar',t.fuente='manual' AND t.terminado_en IS NULL AND t.desde<=hoy AND (es_admin OR mia IS NOT NULL),
  'barras',CASE WHEN t.tipo='unidad' THEN (SELECT coalesce(jsonb_agg(to_jsonb(b) ORDER BY b.nombre),'[]'::jsonb) FROM (
   SELECT f.id_unidad,f.unidad nombre,sum(f.valor) valor,t.meta*count(*) meta,coalesce(f.id_unidad=(SELECT u.id_unidad FROM public.usuarios u WHERE u.id_usuario=yo),false) mia FROM privado.reto_filas(t.id) f GROUP BY f.id_unidad,f.unidad) b) END,
  'mio',(SELECT f.valor FROM privado.reto_filas(t.id) f WHERE f.id_usuario=yo),
  'integrantes',CASE WHEN es_admin OR mia IS NOT NULL THEN (SELECT coalesce(jsonb_agg(to_jsonb(f) ORDER BY f.unidad NULLS LAST,f.nombre,f.id_usuario),'[]'::jsonb) FROM privado.reto_filas(t.id) f WHERE es_admin OR f.id_unidad=mia) END,
  'ganadores',CASE WHEN es_admin THEN to_jsonb(coalesce(t.ganadores,privado.reto_ganadores(t.id))) END
  ) ORDER BY t.hasta,t.nombre),'[]'::jsonb) FROM privado.retos t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo WHERE NOT t.eliminado));
END $function$;

CREATE OR REPLACE FUNCTION public.reunion_accion(p_id uuid, p_version bigint, p_accion text, p_datos jsonb DEFAULT '{}'::jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  r privado.reuniones%ROWTYPE;
  actor public.usuarios%ROWTYPE;
  c privado.convocados%ROWTYPE;
  v_clave TEXT;
  cambios JSONB;
  v_motivo TEXT;
BEGIN
  PERFORM pg_advisory_xact_lock(728401);
  PERFORM pg_advisory_xact_lock(728402);

  SELECT * INTO actor
  FROM public.usuarios
  WHERE id_usuario = privado.mi_id()
  FOR SHARE;

  SELECT * INTO r
  FROM privado.reuniones
  WHERE id = p_id
  FOR UPDATE;

  IF actor.id_usuario IS NULL
     OR r.id IS NULL OR r.eliminado
     OR actor.rol NOT IN ('directiva', 'capitan','subcapitan') THEN
    RAISE EXCEPTION 'No tienes permiso.'
      USING ERRCODE = '42501';
  END IF;

  IF actor.rol IN ('capitan','subcapitan')
     AND p_accion IS DISTINCT FROM 'justificar' THEN
    RAISE EXCEPTION 'Solo puedes marcar justificado.'
      USING ERRCODE = '42501';
  END IF;

  IF p_version IS DISTINCT FROM r.version THEN
    RAISE EXCEPTION 'La reunión cambió. Recarga y revisa antes de guardar.'
      USING ERRCODE = '40001';
  END IF;

  IF r.estado = 'anulada'
     AND p_accion IS DISTINCT FROM 'restaurar' THEN
    RAISE EXCEPTION 'La reunión está anulada.'
      USING ERRCODE = '22023';
  END IF;

  IF r.tipo<>'regular' AND p_accion NOT IN ('anular','restaurar') THEN
    RAISE EXCEPTION 'Esta actividad es solo un aviso, sin pase de asistencia.' USING ERRCODE='22023';
  END IF;

  IF p_accion = 'unidad' THEN
    v_clave := p_datos->>'clave';
    cambios := p_datos->'integrantes';

    IF NOT EXISTS (
      SELECT 1
      FROM privado.unidades_revisadas
      WHERE reunion = p_id
        AND unidades_revisadas.clave = v_clave
    ) OR jsonb_typeof(cambios) IS DISTINCT FROM 'array' THEN
      RAISE EXCEPTION 'Unidad o lista inválida.'
        USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
      SELECT 1
      FROM jsonb_to_recordset(cambios)
        AS x(id_usuario UUID, estado TEXT)
      WHERE estado IS NULL
        OR estado NOT IN ('asistencia', 'falta', 'justificado')
    )
    OR EXISTS (
      SELECT 1
      FROM jsonb_to_recordset(cambios) AS x(id_usuario UUID)
      GROUP BY id_usuario
      HAVING count(*) > 1
    )
    OR EXISTS (
      SELECT 1
      FROM jsonb_to_recordset(cambios) AS x(id_usuario UUID)
      WHERE NOT EXISTS (
        SELECT 1
        FROM privado.convocados_asistencia cc
        WHERE cc.reunion = p_id
          AND cc.id_usuario = x.id_usuario
          AND coalesce(cc.id_unidad::TEXT, 'sin-unidad') = v_clave
      )
    )
    OR jsonb_array_length(cambios) <> (
      SELECT count(*)
      FROM privado.convocados_asistencia cc
      WHERE cc.reunion = p_id
        AND coalesce(cc.id_unidad::TEXT, 'sin-unidad') = v_clave
    )
    THEN
      RAISE EXCEPTION 'Revisa la lista completa de esta unidad.'
        USING ERRCODE = '22023';
    END IF;

    UPDATE privado.convocados cc
    SET
      estado = x.estado,
      motivo = CASE
        WHEN x.estado = 'justificado' THEN cc.motivo
        ELSE NULL
      END
    FROM jsonb_to_recordset(cambios)
      AS x(id_usuario UUID, estado TEXT)
    WHERE cc.reunion = p_id AND cc.id_usuario = x.id_usuario;

    UPDATE privado.unidades_revisadas g
    SET revisada = true
    WHERE g.reunion = p_id AND g.clave = v_clave;

  ELSIF p_accion = 'celda' THEN
    IF r.estado <> 'cerrada' THEN
      RAISE EXCEPTION 'Completa el borrador antes de editar su historial.' USING ERRCODE='22023';
    END IF;
    SELECT * INTO c FROM privado.convocados_asistencia
      WHERE reunion=p_id AND id_usuario=(p_datos->>'id_usuario')::UUID;
    IF c.id_usuario IS NULL OR p_datos->>'estado' IS NULL
      OR p_datos->>'estado' NOT IN ('asistencia','falta','justificado') THEN
      RAISE EXCEPTION 'Registro o estado inválido.' USING ERRCODE='22023';
    END IF;
    UPDATE privado.convocados SET estado=p_datos->>'estado', motivo=NULL
      WHERE reunion=p_id AND id_usuario=c.id_usuario;
  ELSIF p_accion = 'cerrar' THEN
    IF r.estado <> 'borrador'
      OR EXISTS (
        SELECT 1
        FROM privado.unidades_revisadas
        WHERE reunion = p_id AND NOT revisada
          AND EXISTS(SELECT 1 FROM privado.convocados_asistencia elegible
            WHERE elegible.reunion=p_id AND coalesce(elegible.id_unidad::TEXT,'sin-unidad')=unidades_revisadas.clave)
      )
    THEN
      RAISE EXCEPTION
        'Revisa y guarda todas las unidades antes de cerrar el pase.'
        USING ERRCODE = '22023';
    END IF;

    UPDATE privado.reuniones
    SET estado = 'cerrada'
    WHERE id = p_id;

  ELSIF p_accion = 'justificar' THEN
    SELECT * INTO c
    FROM privado.convocados_asistencia
    WHERE reunion = p_id
      AND id_usuario = (p_datos->>'id_usuario')::UUID;

    v_motivo := trim(p_datos->>'motivo');

    IF actor.rol NOT IN ('capitan','subcapitan')
      OR actor.id_unidad IS NULL
      OR c.id_usuario IS NULL
      OR actor.id_unidad IS DISTINCT FROM c.id_unidad
      OR actor.id_ciclo <> r.id_ciclo
      OR r.fecha <> (now() AT TIME ZONE 'America/Mexico_City')::DATE
    THEN
      RAISE EXCEPTION
        'Solo puedes justificar a tu unidad durante el día de la reunión.'
        USING ERRCODE = '42501';
    END IF;

    IF v_motivo IS NULL
      OR length(v_motivo) NOT BETWEEN 3 AND 500
      OR c.estado <> 'falta'
    THEN
      RAISE EXCEPTION
        'Escribe un motivo de 3 a 500 caracteres. Solo se puede justificar una falta; una asistencia registrada no se modifica.'
        USING ERRCODE = '22023';
    END IF;

    UPDATE privado.convocados
    SET estado = 'justificado', motivo = v_motivo
    WHERE reunion = p_id AND id_usuario = c.id_usuario;

  ELSIF p_accion = 'anular' THEN
    v_motivo := trim(p_datos->>'motivo');

    IF v_motivo IS NULL OR length(v_motivo) NOT BETWEEN 3 AND 500 THEN
      RAISE EXCEPTION 'Indica el motivo de anulación.'
        USING ERRCODE = '22023';
    END IF;

    UPDATE privado.reuniones
    SET estado = 'anulada'
    WHERE id = p_id;
    PERFORM privado.calendario_liberar_cobro(r.periodo_cuota);

  ELSIF p_accion = 'restaurar' AND r.estado = 'anulada' THEN
    UPDATE privado.reuniones
    SET estado = 'borrador'
    WHERE id = p_id;

    IF r.periodo_cuota IS NOT NULL THEN PERFORM privado.actividad_cobro(r.id); END IF;
    UPDATE privado.unidades_revisadas
    SET revisada = false
    WHERE reunion = p_id;

  ELSE
    RAISE EXCEPTION 'Acción inválida.'
      USING ERRCODE = '22023';
  END IF;

  IF (
    SELECT estado FROM privado.reuniones WHERE id = p_id
  ) = 'cerrada'
  AND p_accion IN ('unidad', 'cerrar', 'justificar', 'celda') THEN
    PERFORM privado.publicar_reunion(p_id);
  END IF;

  UPDATE privado.reuniones
  SET version = version + 1
  WHERE id = p_id;

  INSERT INTO privado.bitacora_reuniones (
    reunion, auth_id, accion, datos
  )
  VALUES (
    p_id, auth.uid(), p_accion, p_datos
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.reunion_crear(p_fecha date)
 RETURNS uuid
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$ SELECT public.reunion_crear_turno(p_fecha,'General'); $function$;

CREATE OR REPLACE FUNCTION public.reunion_crear_turno(p_fecha date, p_nombre text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  ciclo public.ciclos%ROWTYPE;
  resultado UUID;
  v_nombre TEXT;
  v_numero INTEGER;
BEGIN
  PERFORM pg_advisory_xact_lock(728401);

  IF NOT privado.es_directiva() THEN
    RAISE EXCEPTION 'Solo la directiva puede crear reuniones.'
      USING ERRCODE = '42501';
  END IF;

  IF (SELECT count(*) FROM public.ciclos WHERE es_activo) <> 1 THEN
    RAISE EXCEPTION 'Debe existir un ciclo activo.'
      USING ERRCODE = '22023';
  END IF;

  SELECT * INTO ciclo
  FROM public.ciclos
  WHERE es_activo
  FOR SHARE;

  IF p_fecha IS DISTINCT FROM (now() AT TIME ZONE 'America/Mexico_City')::DATE
     OR extract(year FROM p_fecha) <> ciclo.anio THEN
    RAISE EXCEPTION 'Solo puedes crear la reunión de hoy dentro del ciclo activo.'
      USING ERRCODE = '22023';
  END IF;

  v_nombre := btrim(regexp_replace(p_nombre, '\s+', ' ', 'g'));
  IF v_nombre IS NULL OR length(v_nombre) NOT BETWEEN 1 AND 60 THEN
    RAISE EXCEPTION 'Indica un nombre de 1 a 60 caracteres para el pase.' USING ERRCODE='22023';
  END IF;
  SELECT id INTO resultado
  FROM privado.reuniones
  WHERE id_ciclo = ciclo.id_ciclo AND fecha = p_fecha AND lower(nombre)=lower(v_nombre);

  IF resultado IS NOT NULL THEN
    RETURN resultado;
  END IF;

  SELECT coalesce(max(numero),0)+1 INTO v_numero FROM privado.reuniones
    WHERE id_ciclo=ciclo.id_ciclo AND fecha=p_fecha;
  INSERT INTO privado.reuniones (id_ciclo, fecha, nombre, numero)
  VALUES (ciclo.id_ciclo, p_fecha, v_nombre, v_numero)
  RETURNING id INTO resultado;

  INSERT INTO privado.convocados (
    reunion, id_usuario, id_unidad, unidad
  )
  SELECT
    resultado,
    u.id_usuario,
    u.id_unidad,
    coalesce(un.nombre, 'Sin unidad')
  FROM public.usuarios u
  LEFT JOIN public.unidades un ON un.id_unidad = u.id_unidad
  WHERE u.es_activo AND u.id_ciclo = ciclo.id_ciclo AND u.rol<>'directiva';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No hay integrantes activos sujetos a asistencia.'
      USING ERRCODE = '22023';
  END IF;

  INSERT INTO privado.unidades_revisadas (reunion, clave, nombre)
  SELECT DISTINCT
    reunion,
    coalesce(id_unidad::TEXT, 'sin-unidad'),
    unidad
  FROM privado.convocados
  WHERE reunion = resultado;

  INSERT INTO privado.bitacora_reuniones (
    reunion, auth_id, accion, datos
  )
  VALUES (
    resultado,
    auth.uid(),
    'crear',
    jsonb_build_object('fecha', p_fecha, 'nombre', v_nombre)
  );

  RETURN resultado;
END;
$function$;

CREATE OR REPLACE FUNCTION public.reunion_integrada_guardar(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE nueva boolean; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'Inicia sesión.' USING ERRCODE='42501'; END IF;
 IF p_accion='capitan_cobrar' THEN PERFORM privado.capitan_cobrar(p_operacion,p_datos);RETURN;END IF;
 nueva:=NOT EXISTS(SELECT 1 FROM privado.competencia_operaciones WHERE id=p_operacion);
 IF nueva AND p_accion IN ('unidad_integrada','cerrar_integrada','captura') THEN PERFORM privado.exigir_periodo_abierto((p_datos->>'reunion')::uuid); END IF;
 IF nueva AND p_accion='unidad_integrada' AND privado.es_directiva() AND jsonb_typeof(p_datos->'pagos')='array' THEN
  PERFORM privado.reunion_integrada_guardar_025(p_operacion,p_accion,p_datos||jsonb_build_object('pagos',privado.pagos_vigentes(p_datos)));
  -- Un reintento trae los datos originales: se conservan para reconocerlo.
  UPDATE privado.competencia_operaciones SET datos=p_datos WHERE id=p_operacion;
  RETURN;
 END IF;
 PERFORM privado.reunion_integrada_guardar_025(p_operacion,p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION public.reunion_integrada_guardar_022(p_operacion uuid, p_accion text, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
#variable_conflict use_column
DECLARE anterior privado.competencia_operaciones%ROWTYPE; r privado.reuniones%ROWTYPE; p JSONB; x JSONB; cargo RECORD; datos JSONB; integrantes JSONB; extras JSONB; clave TEXT; BEGIN
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(728403);PERFORM pg_advisory_xact_lock(728404);
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo directiva captura reuniones.' USING ERRCODE='42501'; END IF;
 IF p_accion NOT IN ('unidad_integrada','cerrar_integrada') THEN PERFORM public.competencia_guardar(p_operacion,p_accion,p_datos);RETURN; END IF;
 IF p_operacion IS NULL OR (p_datos->>'epoca')::uuid IS DISTINCT FROM (SELECT token FROM privado.cuota_epoca) THEN RAISE EXCEPTION 'Datos reiniciados. Actualiza.' USING ERRCODE='40001'; END IF;
 SELECT * INTO anterior FROM privado.competencia_operaciones WHERE id=p_operacion;
 IF FOUND THEN
 IF anterior.auth_id IS DISTINCT FROM auth.uid() OR anterior.accion IS DISTINCT FROM p_accion OR anterior.datos IS DISTINCT FROM p_datos THEN RAISE EXCEPTION 'Operación reutilizada.' USING ERRCODE='22023'; END IF;RETURN; END IF;
 SELECT * INTO r FROM privado.reuniones WHERE id=(p_datos->>'reunion')::uuid AND id_ciclo=(p_datos->>'id_ciclo')::uuid AND id_ciclo=(SELECT id_ciclo FROM public.ciclos WHERE es_activo);
 IF r.id IS NULL OR r.eliminado OR r.estado='anulada' THEN RAISE EXCEPTION 'Reunión no disponible.' USING ERRCODE='22023'; END IF;
 p:=public.competencia_panel(r.id,NULL,NULL);
 IF (p->'captura'->>'cerrada')::boolean THEN RAISE EXCEPTION 'Reabre el puntaje antes de modificar la reunión.' USING ERRCODE='22023'; END IF;
 IF r.version IS DISTINCT FROM (p_datos->>'version_reunion')::bigint OR (p->'captura'->>'version')::bigint IS DISTINCT FROM (p_datos->>'version')::bigint THEN RAISE EXCEPTION 'La reunión cambió. Revisa el intento.' USING ERRCODE='40001'; END IF;
 IF p_accion='unidad_integrada' THEN
 clave:=p_datos->>'unidad';
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_datos->'integrantes') x WHERE jsonb_typeof(x->'cumplidos') IS DISTINCT FROM 'array' OR NOT EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND c.id_usuario=(x->>'id_usuario')::uuid AND coalesce(c.id_unidad::text,'sin-unidad')=clave)) THEN RAISE EXCEPTION 'Puntajes fuera de la unidad.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(coalesce(p_datos->'extras','[]')) e WHERE NOT (
 (e->>'id_usuario' IS NOT NULL AND EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND c.id_usuario=(e->>'id_usuario')::uuid AND coalesce(c.id_unidad::text,'sin-unidad')=clave)) OR
 (e->>'id_usuario' IS NULL AND e->>'id_unidad'=clave))) THEN RAISE EXCEPTION 'Extra fuera de la unidad.' USING ERRCODE='42501'; END IF;
 IF jsonb_array_length(p_datos->'integrantes')<>(SELECT count(*) FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND coalesce(c.id_unidad::text,'sin-unidad')=clave) OR EXISTS(SELECT 1 FROM jsonb_array_elements(p_datos->'integrantes') a GROUP BY a->>'id_usuario' HAVING count(*)>1) THEN RAISE EXCEPTION 'Revisa los puntos de la unidad.' USING ERRCODE='22023'; END IF;
 PERFORM public.reunion_accion(r.id,r.version,'unidad',jsonb_build_object('clave',clave,'integrantes',p_datos->'asistencias'));
 FOR x IN SELECT value FROM jsonb_array_elements(coalesce(p_datos->'pagos','[]')) LOOP
 IF NOT EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND c.id_usuario=(x->>'id_usuario')::uuid AND coalesce(c.id_unidad::text,'sin-unidad')=clave) THEN RAISE EXCEPTION 'Pago fuera de la unidad.' USING ERRCODE='42501'; END IF;
 PERFORM public.cuotas_operar(gen_random_uuid(),'pago',x||jsonb_build_object('id_ciclo',r.id_ciclo,'epoca',p_datos->'epoca','periodos',jsonb_build_array(r.periodo_cuota),'fecha',(now() AT TIME ZONE 'America/Mexico_City')::date));
 END LOOP;
 SELECT jsonb_agg(jsonb_build_object('id_usuario',u->'id_usuario','cumplidos',CASE WHEN coalesce(u->>'id_unidad','sin-unidad')=clave THEN (SELECT a->'cumplidos' FROM jsonb_array_elements(p_datos->'integrantes') a WHERE a->>'id_usuario'=u->>'id_usuario') ELSE u->'cumplidos' END)) INTO integrantes FROM jsonb_array_elements(p->'captura'->'integrantes') u;
 SELECT coalesce(jsonb_agg(e),'[]') INTO extras FROM jsonb_array_elements(p->'captura'->'extras') e WHERE coalesce(e->>'id_unidad','sin-unidad')<>clave;
 datos:=p_datos||jsonb_build_object('integrantes',integrantes,'extras',extras||coalesce(p_datos->'extras','[]'),'version_reunion',(SELECT version FROM privado.reuniones WHERE id=r.id));
 PERFORM public.competencia_guardar(gen_random_uuid(),'captura',datos);
 UPDATE privado.competencia_hojas SET unidades_guardadas=array_append(array_remove(unidades_guardadas,clave),clave) WHERE reunion=r.id;
 ELSE
 IF EXISTS(SELECT 1 FROM privado.unidades_revisadas g WHERE g.reunion=r.id AND NOT g.clave=ANY(coalesce((SELECT unidades_guardadas FROM privado.competencia_hojas WHERE reunion=r.id),'{}'::text[]))) THEN RAISE EXCEPTION 'Guarda todas las unidades antes de cerrar la reunión.' USING ERRCODE='22023'; END IF;
 IF r.estado<>'cerrada' THEN PERFORM public.reunion_accion(r.id,r.version,'cerrar','{}'); END IF;
 FOR cargo IN SELECT coalesce(c.id_unidad::text,'sin-unidad') clave,jsonb_object_agg(c.id_usuario,q.version) versiones FROM privado.cuota_cargos c JOIN privado.cuota_cuentas q ON q.id_usuario=c.id_usuario AND q.id_ciclo=r.id_ciclo WHERE c.periodo=r.periodo_cuota AND NOT c.cerrado GROUP BY c.id_unidad LOOP
 PERFORM public.cuotas_operar(gen_random_uuid(),'cerrar',jsonb_build_object('id_ciclo',r.id_ciclo,'epoca',p_datos->'epoca','periodo',r.periodo_cuota,'unidad',cargo.clave,'versiones',cargo.versiones));
 END LOOP;
 PERFORM public.competencia_guardar(gen_random_uuid(),'cerrar_puntajes',p_datos||jsonb_build_object('version_reunion',(SELECT version FROM privado.reuniones WHERE id=r.id)));
 END IF;
 INSERT INTO privado.competencia_operaciones(id,auth_id,accion,datos) VALUES(p_operacion,auth.uid(),p_accion,p_datos);
END $function$;

CREATE OR REPLACE FUNCTION public.reunion_integrada_panel(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p jsonb; f jsonb; u public.usuarios%ROWTYPE; r privado.reuniones%ROWTYPE; BEGIN
p:=public.reunion_integrada_panel_022(p_reunion,p_desde,p_hasta);
SELECT * INTO u FROM public.usuarios WHERE id_usuario=privado.mi_id();
SELECT * INTO r FROM privado.reuniones WHERE id=p_reunion;
IF u.rol='capitan' AND u.id_unidad IS NOT NULL AND r.id_ciclo=u.id_ciclo AND NOT r.eliminado AND r.estado<>'anulada' AND EXISTS(SELECT 1 FROM jsonb_array_elements(p->'captura'->'integrantes') x WHERE x->>'id_unidad'=u.id_unidad::text) THEN
p:=jsonb_set(p,'{captura,version_reunion}',to_jsonb(r.version));
f:=public.cuotas_panel();
p:=p||jsonb_build_object('capitan_captura',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date AND NOT coalesce((p->'captura'->>'puntaje_cerrado')::boolean,false),'capitan_justifica',r.fecha=(now() AT TIME ZONE 'America/Mexico_City')::date,'periodo_cuota',r.periodo_cuota,'epoca',(SELECT token FROM privado.cuota_epoca),'finanzas',jsonb_build_object('periodos',coalesce((SELECT jsonb_agg(x) FROM jsonb_array_elements(f->'periodos') x WHERE x->>'id'=r.periodo_cuota::text),'[]'),'cargos',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','periodo',x->'periodo','pagado',x->'pagado')) FROM jsonb_array_elements(f->'cargos') x WHERE x->>'periodo'=r.periodo_cuota::text),'[]'),'integrantes',coalesce((SELECT jsonb_agg(jsonb_build_object('id_usuario',x->'id_usuario','version',x->'version')) FROM jsonb_array_elements(f->'integrantes') x),'[]')));
END IF;RETURN p;END $function$;

CREATE OR REPLACE FUNCTION public.reunion_integrada_panel_022(p_reunion uuid DEFAULT NULL::uuid, p_desde date DEFAULT NULL::date, p_hasta date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE p JSONB; BEGIN
 p:=public.competencia_panel(p_reunion,p_desde,p_hasta)||jsonb_build_object('api_version',22);
 IF p_reunion IS NOT NULL THEN p:=jsonb_set(p,'{captura,unidades_guardadas}',to_jsonb(coalesce((SELECT unidades_guardadas FROM privado.competencia_hojas WHERE reunion=p_reunion),'{}'::text[])));END IF;
 IF p_reunion IS NOT NULL AND privado.es_directiva() THEN
 p:=p||jsonb_build_object('periodo_cuota',(SELECT periodo_cuota FROM privado.reuniones WHERE id=p_reunion),'pase',public.reunion_panel(p_reunion),'finanzas',public.cuotas_panel(),'epoca',(SELECT token FROM privado.cuota_epoca));
 END IF;
 RETURN p;
END $function$;

CREATE OR REPLACE FUNCTION public.reunion_panel(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  r privado.reuniones%ROWTYPE;
  actor public.usuarios%ROWTYPE;
BEGIN
  SELECT * INTO actor
  FROM public.usuarios
  WHERE id_usuario = privado.mi_id();

  SELECT * INTO r
  FROM privado.reuniones
  WHERE id = p_id;

  IF actor.id_usuario IS NULL
    OR r.id IS NULL OR r.eliminado OR r.tipo<>'regular'
    OR (
      actor.rol <> 'directiva'
      AND (
        r.estado = 'anulada'
        OR NOT EXISTS (
          SELECT 1
          FROM privado.convocados_asistencia c
          WHERE c.reunion = r.id
            AND privado.ver_convocado(r.id, c.id_usuario)
        )
      )
    )
  THEN
    RAISE EXCEPTION 'Reunión no disponible.'
      USING ERRCODE = '42501';
  END IF;

  RETURN jsonb_build_object(
    'id', r.id,
    'fecha', r.fecha,
    'nombre', r.nombre,
    'numero', r.numero,
    'estado', r.estado,
    'version', r.version,
    'importada', r.importada,
    'rol', actor.rol,
    'clave_actor', coalesce(actor.id_unidad::TEXT, 'sin-unidad'),
    'hoy', (now() AT TIME ZONE 'America/Mexico_City')::DATE,
    'puede_justificar',
      actor.rol IN ('capitan','subcapitan')
      AND actor.id_unidad IS NOT NULL
      AND actor.id_ciclo = r.id_ciclo
      AND r.fecha = (now() AT TIME ZONE 'America/Mexico_City')::DATE,
    'grupos', coalesce((
      SELECT jsonb_agg(
        jsonb_build_object(
          'clave', g.clave,
          'nombre', g.nombre,
          'revisada', g.revisada
        )
        ORDER BY g.nombre
      )
      FROM privado.unidades_revisadas g
      WHERE g.reunion = r.id
        AND EXISTS (SELECT 1 FROM privado.convocados_asistencia convocado
          WHERE convocado.reunion=r.id AND coalesce(convocado.id_unidad::TEXT,'sin-unidad')=g.clave)
        AND (
          actor.rol = 'directiva'
          OR EXISTS (
            SELECT 1
            FROM privado.convocados_asistencia c
            WHERE c.reunion = r.id
              AND coalesce(c.id_unidad::TEXT, 'sin-unidad') = g.clave
              AND privado.ver_convocado(r.id, c.id_usuario)
          )
        )
    ), '[]'::JSONB),
    'integrantes', coalesce((
      SELECT jsonb_agg(
        jsonb_build_object(
          'id_usuario', c.id_usuario,
          'nombre', u.nombres || ' ' || u.apellido,
          'clave', coalesce(c.id_unidad::TEXT, 'sin-unidad'),
          'estado', c.estado,
          'motivo',
            CASE
              WHEN actor.rol IN ('directiva', 'capitan','subcapitan')
              THEN c.motivo
            END,
          'puede_justificar',
            actor.rol IN ('capitan','subcapitan') AND actor.id_unidad = c.id_unidad
        )
        ORDER BY u.apellido, u.nombres, u.id_usuario
      )
      FROM privado.convocados_asistencia c
      JOIN public.usuarios u ON u.id_usuario = c.id_usuario
      WHERE c.reunion = r.id
        AND privado.ver_convocado(r.id, c.id_usuario)
    ), '[]'::JSONB)
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.reuniones_listar()
 RETURNS TABLE(id uuid, fecha date, estado text, importada boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT r.id,r.fecha,r.estado,r.importada FROM privado.reuniones r
 WHERE NOT r.eliminado AND r.tipo='regular' AND (privado.es_directiva()
 OR (r.estado<>'anulada' AND EXISTS(SELECT 1 FROM privado.convocados_asistencia c WHERE c.reunion=r.id AND privado.ver_convocado(r.id,c.id_usuario))));
$function$;

CREATE OR REPLACE FUNCTION public.reuniones_listar_turnos()
 RETURNS TABLE(id uuid, fecha date, estado text, importada boolean, nombre text, numero integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT r.id,r.fecha,r.estado,r.importada,r.nombre,r.numero
 FROM privado.reuniones r JOIN public.reuniones_listar() visible ON visible.id=r.id;
$function$;

CREATE OR REPLACE FUNCTION public.tesoreria_beca(p_cobro uuid, p_version bigint, p_usuario uuid, p_importe integer, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_cobro_eliminar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.tesoreria_escribir('cobro_eliminar',jsonb_build_object('id',p_id));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_aplicaciones a JOIN privado.tesoreria_pagos p ON p.id=a.pago AND p.anulado_en IS NULL WHERE a.cobro=p_id) OR EXISTS(SELECT 1 FROM privado.tesoreria_gastos WHERE cobro=p_id AND NOT eliminado) THEN RAISE EXCEPTION 'Este cobro ya tiene pagos o gastos.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_cobros SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado;
 IF NOT FOUND THEN RAISE EXCEPTION 'El cobro cambió.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_cobro_guardar(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_compra_deshacer(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 c:=privado.tesoreria_escribir('compra_deshacer',jsonb_build_object('id',p_id));
 IF EXISTS(SELECT 1 FROM privado.tesoreria_encargos WHERE compra=p_id AND estado='entregado') THEN RAISE EXCEPTION 'Ya se entregó parte de esa compra.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_compras SET deshecho_por=privado.mi_id(),deshecho_en=now() WHERE id=p_id AND id_ciclo=c.id_ciclo AND deshecho_en IS NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'La compra cambió.' USING ERRCODE='40001';END IF;
 UPDATE privado.tesoreria_encargos SET estado='encargado',compra=NULL,version=version+1 WHERE compra=p_id;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_comprar(p_id uuid, p_fecha date, p_importe integer, p_encargos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_encargo_eliminar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.tesoreria_escribir('encargo_eliminar',jsonb_build_object('id',p_id));
 IF privado.tesoreria_pagado_encargo(p_id)>0 THEN RAISE EXCEPTION 'Este encargo ya tiene un pago. Anúlalo primero.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_encargos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND estado='encargado';
 IF NOT FOUND THEN RAISE EXCEPTION 'El encargo cambió.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_encargo_guardar(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_entregar(p_id uuid, p_version bigint, p_entregado boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.tesoreria_escribir('entregar',jsonb_build_object('id',p_id,'entregado',p_entregado));
 UPDATE privado.tesoreria_encargos SET estado=CASE WHEN p_entregado THEN 'entregado' ELSE 'comprado' END,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado AND estado=CASE WHEN p_entregado THEN 'comprado' ELSE 'entregado' END;
 IF NOT FOUND THEN RAISE EXCEPTION 'El encargo cambió.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_gasto_eliminar(p_id uuid, p_version bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.tesoreria_escribir('gasto_eliminar',jsonb_build_object('id',p_id));
 UPDATE privado.tesoreria_gastos SET eliminado=true,version=version+1 WHERE id=p_id AND version=p_version AND NOT eliminado;
 IF NOT FOUND THEN RAISE EXCEPTION 'El gasto cambió.' USING ERRCODE='40001';END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_gasto_guardar(p_id uuid, p_version bigint, p_datos jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_pago(p_id uuid, p_datos jsonb, p_corrige uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_pago_anular(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE c public.ciclos%ROWTYPE; BEGIN
 c:=privado.tesoreria_escribir('pago_anular',jsonb_build_object('id',p_id));
 IF NOT EXISTS(SELECT 1 FROM privado.tesoreria_pagos WHERE id=p_id AND id_ciclo=c.id_ciclo) THEN RAISE EXCEPTION 'El pago no está disponible.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_pagos SET anulado_por=privado.mi_id(),anulado_en=now() WHERE id=p_id AND anulado_en IS NULL;
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_panel()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
END $function$;

CREATE OR REPLACE FUNCTION public.tesoreria_parches_guardar(p_parches jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 PERFORM privado.tesoreria_escribir('parches',p_parches);
 IF jsonb_typeof(p_parches) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'Revisa los parches.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_parches) x(id uuid,nombre text,precio integer) WHERE x.id IS NULL OR coalesce(length(btrim(x.nombre)),0) NOT BETWEEN 1 AND 60 OR coalesce(x.precio,0) NOT BETWEEN 1 AND 1000000) THEN RAISE EXCEPTION 'Cada parche necesita nombre y precio.' USING ERRCODE='22023';END IF;
 IF EXISTS(SELECT 1 FROM jsonb_to_recordset(p_parches) x(nombre text) GROUP BY lower(btrim(x.nombre)) HAVING count(*)>1) THEN RAISE EXCEPTION 'Hay un parche repetido.' USING ERRCODE='22023';END IF;
 UPDATE privado.tesoreria_parches SET activo=false WHERE activo;
 INSERT INTO privado.tesoreria_parches(id,nombre,precio) SELECT x.id,btrim(x.nombre),x.precio FROM jsonb_to_recordset(p_parches) x(id uuid,nombre text,precio integer)
 ON CONFLICT(id) DO UPDATE SET nombre=excluded.nombre,precio=excluded.precio,activo=true;
END $function$;

CREATE OR REPLACE FUNCTION public.turnos_agenda(p_desde date, p_hasta date)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 SELECT coalesce(jsonb_object_agg(r.id,u.nombre),'{}') FROM privado.turnos t JOIN privado.reuniones r ON r.id=t.id_reunion JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo JOIN public.unidades u ON u.id_unidad=t.id_unidad
 WHERE privado.mi_id() IS NOT NULL AND r.fecha BETWEEN p_desde AND p_hasta AND r.tipo='regular' AND r.estado<>'anulada' AND NOT r.eliminado;
$function$;

CREATE OR REPLACE FUNCTION public.turnos_intercambiar(p_reunion uuid, p_de uuid, p_unidad uuid, p_otra uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE a privado.turnos%ROWTYPE; b privado.turnos%ROWTYPE; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva organiza los turnos.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);PERFORM pg_advisory_xact_lock(hashtextextended('turnos',52));
 SELECT t.* INTO a FROM privado.turnos t JOIN public.ciclos c ON c.id_ciclo=t.id_ciclo AND c.es_activo WHERE t.id_reunion=p_reunion AND NOT privado.turno_pasado(p_reunion);
 IF a.posicion IS NULL OR a.id_unidad IS DISTINCT FROM p_de THEN RAISE EXCEPTION 'Los turnos cambiaron. Revisa la lista.' USING ERRCODE='40001';END IF;
 IF p_unidad IS NULL OR p_unidad=p_de OR NOT EXISTS(SELECT 1 FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) WHERE o.id_unidad=p_unidad AND u.id_ciclo=a.id_ciclo AND u.es_activa) THEN
  RAISE EXCEPTION 'Elige otra unidad activa.' USING ERRCODE='22023';END IF;
 WHILE NOT EXISTS(SELECT 1 FROM privado.turnos t WHERE t.id_ciclo=a.id_ciclo AND t.id_unidad=p_unidad AND (t.id_reunion IS NULL OR NOT privado.turno_pasado(t.id_reunion))) LOOP PERFORM privado.turno_agregar(a.id_ciclo,NULL);END LOOP;
 SELECT t.* INTO b FROM privado.turnos t WHERE t.id_ciclo=a.id_ciclo AND t.id_unidad=p_unidad AND (t.id_reunion IS NULL OR NOT privado.turno_pasado(t.id_reunion))
 ORDER BY t.id_reunion IS NULL,t.posicion<a.posicion,abs(t.posicion-a.posicion) LIMIT 1;
 IF b.id_reunion IS DISTINCT FROM p_otra THEN RAISE EXCEPTION 'Los turnos cambiaron. Revisa la lista.' USING ERRCODE='40001';END IF;
 UPDATE privado.turnos SET id_unidad=CASE WHEN posicion=a.posicion THEN p_unidad ELSE p_de END WHERE id_ciclo=a.id_ciclo AND posicion IN(a.posicion,b.posicion);
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'turnos_intercambiar',jsonb_build_object('reunion',p_reunion,'de',p_de,'a',p_unidad,'otra',p_otra));
END $function$;

CREATE OR REPLACE FUNCTION public.turnos_listar()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF privado.mi_id() IS NULL THEN RAISE EXCEPTION 'No tienes permiso.' USING ERRCODE='42501';END IF;
 RETURN jsonb_build_object(
 'orden',(SELECT coalesce(jsonb_agg(jsonb_build_object('id_unidad',u.id_unidad,'nombre',u.nombre) ORDER BY o.orden,o.id_unidad),'[]') FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) JOIN public.ciclos c ON c.id_ciclo=u.id_ciclo AND c.es_activo WHERE u.es_activa),
 'turnos',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',r.id,'fecha',r.fecha,'hora',to_char(r.hora,'HH24:MI'),'nombre',r.nombre,'cancelada',r.estado='anulada','id_unidad',u.id_unidad,'unidad',u.nombre,
  'mia',u.id_unidad IS NOT NULL AND u.id_unidad IS NOT DISTINCT FROM (SELECT yo.id_unidad FROM public.usuarios yo WHERE yo.id_usuario=privado.mi_id()),
  'motivo',CASE WHEN r.estado='anulada' AND privado.es_directiva() THEN (SELECT b.datos->>'motivo' FROM privado.bitacora_reuniones b WHERE b.reunion=r.id AND b.accion='anular' ORDER BY b.fecha DESC LIMIT 1) END) ORDER BY r.fecha,r.hora,r.numero),'[]')
  FROM privado.reuniones r JOIN public.ciclos c ON c.id_ciclo=r.id_ciclo AND c.es_activo LEFT JOIN privado.turnos t ON t.id_reunion=r.id LEFT JOIN public.unidades u ON u.id_unidad=t.id_unidad
  WHERE r.tipo='regular' AND NOT r.eliminado AND NOT privado.turno_pasado(r.id)));
END $function$;

CREATE OR REPLACE FUNCTION public.turnos_ordenar(p_ids uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE actuales uuid[]; BEGIN
 IF NOT privado.es_directiva() THEN RAISE EXCEPTION 'Solo Directiva organiza los turnos.' USING ERRCODE='42501';END IF;
 PERFORM pg_advisory_xact_lock(728401);PERFORM pg_advisory_xact_lock(728402);
 SELECT coalesce(array_agg(o.id_unidad ORDER BY o.id_unidad),'{}') INTO actuales FROM privado.turnos_orden o JOIN public.unidades u USING(id_unidad) JOIN public.ciclos c ON c.id_ciclo=u.id_ciclo AND c.es_activo WHERE u.es_activa;
 IF actuales IS DISTINCT FROM (SELECT coalesce(array_agg(i ORDER BY i),'{}') FROM unnest(p_ids) i) THEN
  RAISE EXCEPTION 'Las unidades cambiaron. Revisa la lista y vuelve a ordenarla.' USING ERRCODE='40001';END IF;
 UPDATE privado.turnos_orden o SET orden=n.orden FROM unnest(p_ids) WITH ORDINALITY n(id,orden) WHERE o.id_unidad=n.id;
 PERFORM privado.turnos_repartir(true);
 INSERT INTO privado.historial_calendario(auth_id,accion,datos) VALUES(auth.uid(),'turnos_ordenar',jsonb_build_object('orden',p_ids));
END $function$;

-- Defaults y restricciones. Las FK se agregan después de crear todas las tablas.

ALTER TABLE "privado"."administradores" ALTER COLUMN "principal" SET DEFAULT false;

ALTER TABLE "privado"."administradores" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."asistencia_operaciones" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."avisos" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."avisos" ALTER COLUMN "en_campana" SET DEFAULT true;

ALTER TABLE "privado"."avisos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."avisos" ALTER COLUMN "enviar_desde" SET DEFAULT now();

ALTER TABLE "privado"."avisos_dispositivos" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."avisos_dispositivos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."avisos_envios" ALTER COLUMN "intentos" SET DEFAULT 1;

ALTER TABLE "privado"."avisos_envios" ALTER COLUMN "tomado_en" SET DEFAULT now();

ALTER TABLE "privado"."avisos_preferencias" ALTER COLUMN "apagados" SET DEFAULT '{}'::text[];

ALTER TABLE "privado"."avisos_servidor" ALTER COLUMN "unico" SET DEFAULT true;

ALTER TABLE "privado"."avisos_servidor" ALTER COLUMN "llave" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."bitacora_reuniones" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."bitacora_reuniones" ALTER COLUMN "fecha" SET DEFAULT now();

ALTER TABLE "privado"."clase_avances" ALTER COLUMN "marcado_en" SET DEFAULT now();

ALTER TABLE "privado"."clase_cierres" ALTER COLUMN "usuarios" SET DEFAULT '{}'::uuid[];

ALTER TABLE "privado"."clase_cierres" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."clase_requisitos" ALTER COLUMN "es_activo" SET DEFAULT true;

ALTER TABLE "privado"."clase_requisitos" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."clase_requisitos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."clase_tareas" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."clase_tareas" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."clases_historial" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."clases_historial" ALTER COLUMN "fecha" SET DEFAULT now();

ALTER TABLE "privado"."clases_historial" ALTER COLUMN "datos" SET DEFAULT '{}'::jsonb;

ALTER TABLE "privado"."clases_terminadas" ALTER COLUMN "confirmado_en" SET DEFAULT now();

ALTER TABLE "privado"."cobros_revision" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."cobros_revision" ALTER COLUMN "enviado_en" SET DEFAULT now();

ALTER TABLE "privado"."cobros_revision" ALTER COLUMN "estado" SET DEFAULT 'pendiente'::text;

ALTER TABLE "privado"."competencia_config" ALTER COLUMN "id" SET DEFAULT true;

ALTER TABLE "privado"."competencia_config" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."competencia_config" ALTER COLUMN "justificados" SET DEFAULT true;

ALTER TABLE "privado"."competencia_cortes" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."competencia_cortes" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."competencia_criterios" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."competencia_criterios" ALTER COLUMN "fuente" SET DEFAULT 'manual'::text;

ALTER TABLE "privado"."competencia_criterios" ALTER COLUMN "valor" SET DEFAULT 5;

ALTER TABLE "privado"."competencia_criterios" ALTER COLUMN "activo" SET DEFAULT true;

ALTER TABLE "privado"."competencia_criterios" ALTER COLUMN "solo_conquistadores" SET DEFAULT false;

ALTER TABLE "privado"."competencia_extras" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."competencia_finales" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."competencia_hojas" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."competencia_hojas" ALTER COLUMN "cerrado" SET DEFAULT false;

ALTER TABLE "privado"."competencia_hojas" ALTER COLUMN "unidades_guardadas" SET DEFAULT '{}'::text[];

ALTER TABLE "privado"."competencia_marcas" ALTER COLUMN "cumplidos" SET DEFAULT '{}'::uuid[];

ALTER TABLE "privado"."competencia_operaciones" ALTER COLUMN "fecha" SET DEFAULT now();

ALTER TABLE "privado"."competencia_periodos" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."competencia_periodos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."competencia_reaperturas" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."competencia_reaperturas" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."convocados" ALTER COLUMN "estado" SET DEFAULT 'falta'::text;

ALTER TABLE "privado"."convocados" ALTER COLUMN "exento_asistencia" SET DEFAULT false;

ALTER TABLE "privado"."cuentas_bloqueadas" ALTER COLUMN "bloqueado_en" SET DEFAULT now();

ALTER TABLE "privado"."cuentas_miembros" ALTER COLUMN "vinculado_en" SET DEFAULT now();

ALTER TABLE "privado"."cuota_cargos" ALTER COLUMN "cerrado" SET DEFAULT false;

ALTER TABLE "privado"."cuota_cuentas" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."cuota_epoca" ALTER COLUMN "unica" SET DEFAULT true;

ALTER TABLE "privado"."cuota_epoca" ALTER COLUMN "token" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."cuota_epoca" ALTER COLUMN "exigir" SET DEFAULT false;

ALTER TABLE "privado"."cuota_ingresos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."cuota_ingresos" ALTER COLUMN "anulado" SET DEFAULT false;

ALTER TABLE "privado"."cuota_ingresos" ALTER COLUMN "nota" SET DEFAULT ''::text;

ALTER TABLE "privado"."cuota_ingresos" ALTER COLUMN "legado" SET DEFAULT false;

ALTER TABLE "privado"."cuota_operaciones" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "importe" SET DEFAULT 1000;

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "legado" SET DEFAULT false;

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "cancelado" SET DEFAULT false;

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "gestionado_calendario" SET DEFAULT false;

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "nombre" SET DEFAULT 'Cobro anterior'::text;

ALTER TABLE "privado"."cuota_periodos" ALTER COLUMN "hora" SET DEFAULT '09:00:00'::time without time zone;

ALTER TABLE "privado"."directiva_publica" ALTER COLUMN "cargo" SET DEFAULT 'Directiva'::character varying;

ALTER TABLE "privado"."directiva_publica" ALTER COLUMN "telefono" SET DEFAULT ''::character varying;

ALTER TABLE "privado"."directiva_publica" ALTER COLUMN "visible" SET DEFAULT false;

ALTER TABLE "privado"."directiva_publica" ALTER COLUMN "telefono_decidido" SET DEFAULT false;

ALTER TABLE "privado"."especialidad_alumnos" ALTER COLUMN "completo" SET DEFAULT false;

ALTER TABLE "privado"."especialidad_cursos" ALTER COLUMN "estado" SET DEFAULT 'abierto'::text;

ALTER TABLE "privado"."especialidad_cursos" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."especialidad_cursos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."especialidad_materiales" ALTER COLUMN "audiencia" SET DEFAULT 'alumnos'::text;

ALTER TABLE "privado"."especialidad_materiales" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."especialidades_historial" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."especialidades_historial" ALTER COLUMN "fecha" SET DEFAULT now();

ALTER TABLE "privado"."especialidades_historial" ALTER COLUMN "datos" SET DEFAULT '{}'::jsonb;

ALTER TABLE "privado"."historial_asistencias" ALTER COLUMN "id_evento" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."historial_asistencias" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."historial_calendario" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."historial_calendario" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."historial_organizacion" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."historial_organizacion" ALTER COLUMN "fecha" SET DEFAULT now();

ALTER TABLE "privado"."historial_perfiles" ALTER COLUMN "id_evento" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."historial_perfiles" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."historial_vinculaciones" ALTER COLUMN "id_evento" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."historial_vinculaciones" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."hojas_salud" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."hojas_salud" ALTER COLUMN "generada_en" SET DEFAULT now();

ALTER TABLE "privado"."inscripcion_tramos" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."invitaciones_cuenta" ALTER COLUMN "actualizado_en" SET DEFAULT now();

ALTER TABLE "privado"."migraciones" ALTER COLUMN "aplicada_en" SET DEFAULT now();

ALTER TABLE "privado"."pagina_bitacora" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."pagina_bitacora" ALTER COLUMN "datos" SET DEFAULT '{}'::jsonb;

ALTER TABLE "privado"."pagina_bitacora" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."resultados_publicaciones" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."resultados_publicaciones" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."reto_avances" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."reto_avances" ALTER COLUMN "anotado_en" SET DEFAULT now();

ALTER TABLE "privado"."retos" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."retos" ALTER COLUMN "eliminado" SET DEFAULT false;

ALTER TABLE "privado"."retos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."reuniones" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."reuniones" ALTER COLUMN "estado" SET DEFAULT 'borrador'::text;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "importada" SET DEFAULT false;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "nombre" SET DEFAULT 'General'::text;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "numero" SET DEFAULT 1;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "hora" SET DEFAULT '09:00:00'::time without time zone;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "tipo" SET DEFAULT 'regular'::text;

ALTER TABLE "privado"."reuniones" ALTER COLUMN "eliminado" SET DEFAULT false;

ALTER TABLE "privado"."solicitudes_envios" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."solicitudes_envios" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_bitacora" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "privado"."tesoreria_bitacora" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_cobros" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."tesoreria_cobros" ALTER COLUMN "eliminado" SET DEFAULT false;

ALTER TABLE "privado"."tesoreria_cobros" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_compras" ALTER COLUMN "anotado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_encargos" ALTER COLUMN "estado" SET DEFAULT 'encargado'::text;

ALTER TABLE "privado"."tesoreria_encargos" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."tesoreria_encargos" ALTER COLUMN "eliminado" SET DEFAULT false;

ALTER TABLE "privado"."tesoreria_encargos" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_gastos" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "privado"."tesoreria_gastos" ALTER COLUMN "eliminado" SET DEFAULT false;

ALTER TABLE "privado"."tesoreria_gastos" ALTER COLUMN "anotado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_pagos" ALTER COLUMN "anotado_en" SET DEFAULT now();

ALTER TABLE "privado"."tesoreria_parches" ALTER COLUMN "activo" SET DEFAULT true;

ALTER TABLE "privado"."unidades_revisadas" ALTER COLUMN "revisada" SET DEFAULT false;

ALTER TABLE "privado"."usuarios_salud" ALTER COLUMN "version" SET DEFAULT 0;

ALTER TABLE "public"."asistencias" ALTER COLUMN "id_asistencia" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."asistencias" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "public"."ciclos" ALTER COLUMN "id_ciclo" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."ciclos" ALTER COLUMN "es_activo" SET DEFAULT false;

ALTER TABLE "public"."clases" ALTER COLUMN "id_clase" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."clases" ALTER COLUMN "es_activa" SET DEFAULT true;

ALTER TABLE "public"."clases" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "public"."conquistador_especialidades" ALTER COLUMN "fecha_obtencion" SET DEFAULT CURRENT_DATE;

ALTER TABLE "public"."cuotas" ALTER COLUMN "id_cuota" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."cuotas" ALTER COLUMN "monto_pagado" SET DEFAULT 0;

ALTER TABLE "public"."especialidades" ALTER COLUMN "id_especialidad" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."especialidades" ALTER COLUMN "es_activa" SET DEFAULT true;

ALTER TABLE "public"."especialidades" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "id" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "mensaje" SET DEFAULT ''::character varying;

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "sitio_web" SET DEFAULT ''::text;

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "estado" SET DEFAULT 'Pendiente'::text;

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "creado_en" SET DEFAULT now();

ALTER TABLE "public"."solicitudes_ingreso" ALTER COLUMN "privacidad_aceptada_en" SET DEFAULT now();

ALTER TABLE "public"."unidades" ALTER COLUMN "id_unidad" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."unidades" ALTER COLUMN "es_activa" SET DEFAULT true;

ALTER TABLE "public"."unidades" ALTER COLUMN "version" SET DEFAULT 1;

ALTER TABLE "public"."usuarios" ALTER COLUMN "id_usuario" SET DEFAULT gen_random_uuid();

ALTER TABLE "public"."usuarios" ALTER COLUMN "es_activo" SET DEFAULT true;

ALTER TABLE "public"."usuarios" ALTER COLUMN "version_perfil" SET DEFAULT 1;

ALTER TABLE "privado"."administradores" ADD CONSTRAINT "administradores_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."asistencia_operaciones" ADD CONSTRAINT "asistencia_operaciones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."avisos" ADD CONSTRAINT "avisos_clave_key" UNIQUE (clave);

ALTER TABLE "privado"."avisos" ADD CONSTRAINT "avisos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."avisos" ADD CONSTRAINT "avisos_texto_check" CHECK (length(texto) >= 1 AND length(texto) <= 200);

ALTER TABLE "privado"."avisos" ADD CONSTRAINT "avisos_tipo_check" CHECK (tipo = ANY (ARRAY['reuniones'::text, 'turnos'::text, 'tareas'::text, 'resultados'::text, 'solicitudes'::text]));

ALTER TABLE "privado"."avisos" ADD CONSTRAINT "avisos_titulo_check" CHECK (length(titulo) >= 1 AND length(titulo) <= 160);

ALTER TABLE "privado"."avisos_destinos" ADD CONSTRAINT "avisos_destinos_pkey" PRIMARY KEY (aviso, id_usuario);

ALTER TABLE "privado"."avisos_dispositivos" ADD CONSTRAINT "avisos_dispositivos_direccion_key" UNIQUE (direccion);

ALTER TABLE "privado"."avisos_dispositivos" ADD CONSTRAINT "avisos_dispositivos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."avisos_envios" ADD CONSTRAINT "avisos_envios_pkey" PRIMARY KEY (aviso, dispositivo);

ALTER TABLE "privado"."avisos_preferencias" ADD CONSTRAINT "avisos_preferencias_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."avisos_servidor" ADD CONSTRAINT "avisos_servidor_pkey" PRIMARY KEY (unico);

ALTER TABLE "privado"."avisos_servidor" ADD CONSTRAINT "avisos_servidor_unico_check" CHECK (unico);

ALTER TABLE "privado"."bitacora_reuniones" ADD CONSTRAINT "bitacora_reuniones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."clase_avances" ADD CONSTRAINT "clase_avances_pkey" PRIMARY KEY (id_ciclo, id_usuario, id_requisito);

ALTER TABLE "privado"."clase_cierres" ADD CONSTRAINT "clase_cierres_estado_check" CHECK (estado = ANY (ARRAY['propuesto'::text, 'devuelto'::text, 'confirmado'::text]));

ALTER TABLE "privado"."clase_cierres" ADD CONSTRAINT "clase_cierres_pkey" PRIMARY KEY (id_clase, id_ciclo);

ALTER TABLE "privado"."clase_entregas" ADD CONSTRAINT "clase_entregas_estado_check" CHECK (estado = ANY (ARRAY['enviada'::text, 'devuelta'::text, 'entregada'::text]));

ALTER TABLE "privado"."clase_entregas" ADD CONSTRAINT "clase_entregas_pkey" PRIMARY KEY (id_tarea, id_usuario);

ALTER TABLE "privado"."clase_requisitos" ADD CONSTRAINT "clase_requisitos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."clase_tareas" ADD CONSTRAINT "clase_tareas_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."clases_historial" ADD CONSTRAINT "clases_historial_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."clases_terminadas" ADD CONSTRAINT "clases_terminadas_pkey" PRIMARY KEY (id_usuario, id_clase);

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_estado_check" CHECK (estado = ANY (ARRAY['pendiente'::text, 'aplicado'::text, 'descartado'::text]));

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_importe_check" CHECK (importe > 0);

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_motivo_check" CHECK (motivo = ANY (ARRAY['fuera_plazo'::text, 'reunion_cancelada'::text, 'reunion_cerrada'::text, 'periodo_cerrado'::text, 'abono_previo'::text, 'integrante'::text]));

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_config" ADD CONSTRAINT "competencia_config_id_check" CHECK (id);

ALTER TABLE "privado"."competencia_config" ADD CONSTRAINT "competencia_config_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_cortes" ADD CONSTRAINT "competencia_cortes_check" CHECK (hasta >= desde);

ALTER TABLE "privado"."competencia_cortes" ADD CONSTRAINT "competencia_cortes_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_criterios" ADD CONSTRAINT "competencia_criterios_fuente_check" CHECK (fuente = ANY (ARRAY['manual'::text, 'asistencia'::text, 'cuota'::text]));

ALTER TABLE "privado"."competencia_criterios" ADD CONSTRAINT "competencia_criterios_nombre_check" CHECK (length(btrim(nombre)) >= 1 AND length(btrim(nombre)) <= 60);

ALTER TABLE "privado"."competencia_criterios" ADD CONSTRAINT "competencia_criterios_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_criterios" ADD CONSTRAINT "competencia_criterios_valor_check" CHECK (valor >= 0 AND valor <= 10000);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_check" CHECK (id_usuario IS NOT NULL OR id_unidad IS NOT NULL);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_motivo_check" CHECK (length(btrim(motivo)) >= 1 AND length(btrim(motivo)) <= 300);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_puntos_check" CHECK (puntos >= 1 AND puntos <= 10000);

ALTER TABLE "privado"."competencia_finales" ADD CONSTRAINT "competencia_finales_pkey" PRIMARY KEY (id_ciclo);

ALTER TABLE "privado"."competencia_hojas" ADD CONSTRAINT "competencia_hojas_pkey" PRIMARY KEY (reunion);

ALTER TABLE "privado"."competencia_marcas" ADD CONSTRAINT "competencia_marcas_pkey" PRIMARY KEY (reunion, id_usuario);

ALTER TABLE "privado"."competencia_operaciones" ADD CONSTRAINT "competencia_operaciones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_check" CHECK (hasta >= desde);

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_corte_key" UNIQUE (corte);

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_nombre_check" CHECK (length(btrim(nombre)) >= 1 AND length(btrim(nombre)) <= 100);

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."competencia_reaperturas" ADD CONSTRAINT "competencia_reaperturas_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."convocados" ADD CONSTRAINT "convocados_estado_check" CHECK (estado = ANY (ARRAY['asistencia'::text, 'falta'::text, 'justificado'::text]));

ALTER TABLE "privado"."convocados" ADD CONSTRAINT "convocados_pkey" PRIMARY KEY (reunion, id_usuario);

ALTER TABLE "privado"."cuentas_bloqueadas" ADD CONSTRAINT "cuentas_bloqueadas_auth_id_key" UNIQUE (auth_id);

ALTER TABLE "privado"."cuentas_bloqueadas" ADD CONSTRAINT "cuentas_bloqueadas_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."cuentas_miembros" ADD CONSTRAINT "cuentas_miembros_auth_id_key" UNIQUE (auth_id);

ALTER TABLE "privado"."cuentas_miembros" ADD CONSTRAINT "cuentas_miembros_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."cuota_aplicaciones" ADD CONSTRAINT "cuota_aplicaciones_importe_check" CHECK (importe > 0);

ALTER TABLE "privado"."cuota_aplicaciones" ADD CONSTRAINT "cuota_aplicaciones_pkey" PRIMARY KEY (ingreso, periodo);

ALTER TABLE "privado"."cuota_cargos" ADD CONSTRAINT "cuota_cargos_importe_check" CHECK (importe > 0);

ALTER TABLE "privado"."cuota_cargos" ADD CONSTRAINT "cuota_cargos_pkey" PRIMARY KEY (periodo, id_usuario);

ALTER TABLE "privado"."cuota_cuentas" ADD CONSTRAINT "cuota_cuentas_pkey" PRIMARY KEY (id_usuario, id_ciclo);

ALTER TABLE "privado"."cuota_epoca" ADD CONSTRAINT "cuota_epoca_pkey" PRIMARY KEY (unica);

ALTER TABLE "privado"."cuota_epoca" ADD CONSTRAINT "cuota_epoca_unica_check" CHECK (unica);

ALTER TABLE "privado"."cuota_ingresos" ADD CONSTRAINT "cuota_ingresos_importe_check" CHECK (importe > 0);

ALTER TABLE "privado"."cuota_ingresos" ADD CONSTRAINT "cuota_ingresos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."cuota_operaciones" ADD CONSTRAINT "cuota_operaciones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."cuota_periodos" ADD CONSTRAINT "cuota_periodos_actividad_key" UNIQUE (actividad);

ALTER TABLE "privado"."cuota_periodos" ADD CONSTRAINT "cuota_periodos_importe_check" CHECK (importe = 1000);

ALTER TABLE "privado"."cuota_periodos" ADD CONSTRAINT "cuota_periodos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."directiva_publica" ADD CONSTRAINT "directiva_publica_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."directiva_publica" ADD CONSTRAINT "directiva_publica_telefono_check" CHECK (telefono::text = ''::text OR telefono::text ~ '^\+?[0-9 ()-]{7,20}$'::text AND length(regexp_replace(telefono::text, '[^0-9]'::text, ''::text, 'g'::text)) >= 7 AND length(regexp_replace(telefono::text, '[^0-9]'::text, ''::text, 'g'::text)) <= 15);

ALTER TABLE "privado"."especialidad_alumnos" ADD CONSTRAINT "especialidad_alumnos_pkey" PRIMARY KEY (id_curso, id_usuario);

ALTER TABLE "privado"."especialidad_cursos" ADD CONSTRAINT "especialidad_cursos_estado_check" CHECK (estado = ANY (ARRAY['abierto'::text, 'propuesto'::text, 'terminado'::text, 'cancelado'::text]));

ALTER TABLE "privado"."especialidad_cursos" ADD CONSTRAINT "especialidad_cursos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."especialidad_materiales" ADD CONSTRAINT "especialidad_materiales_audiencia_check" CHECK (audiencia = ANY (ARRAY['alumnos'::text, 'club'::text]));

ALTER TABLE "privado"."especialidad_materiales" ADD CONSTRAINT "especialidad_materiales_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."especialidades_historial" ADD CONSTRAINT "especialidades_historial_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."historial_asistencias" ADD CONSTRAINT "historial_asistencias_pkey" PRIMARY KEY (id_evento);

ALTER TABLE "privado"."historial_calendario" ADD CONSTRAINT "historial_calendario_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."historial_organizacion" ADD CONSTRAINT "historial_organizacion_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."historial_perfiles" ADD CONSTRAINT "historial_perfiles_accion_check" CHECK (accion = ANY (ARRAY['crear'::text, 'editar'::text, 'activar'::text, 'desactivar'::text]));

ALTER TABLE "privado"."historial_perfiles" ADD CONSTRAINT "historial_perfiles_pkey" PRIMARY KEY (id_evento);

ALTER TABLE "privado"."historial_vinculaciones" ADD CONSTRAINT "historial_vinculaciones_accion_check" CHECK (accion = 'vincular'::text);

ALTER TABLE "privado"."historial_vinculaciones" ADD CONSTRAINT "historial_vinculaciones_pkey" PRIMARY KEY (id_evento);

ALTER TABLE "privado"."hojas_salud" ADD CONSTRAINT "hojas_salud_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."inscripcion_tramos" ADD CONSTRAINT "inscripcion_tramos_check" CHECK (hasta IS NULL OR hasta >= desde);

ALTER TABLE "privado"."inscripcion_tramos" ADD CONSTRAINT "inscripcion_tramos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."inscripciones" ADD CONSTRAINT "inscripciones_pkey" PRIMARY KEY (id_usuario, id_ciclo);

ALTER TABLE "privado"."invitaciones_cuenta" ADD CONSTRAINT "invitaciones_cuenta_auth_id_key" UNIQUE (auth_id);

ALTER TABLE "privado"."invitaciones_cuenta" ADD CONSTRAINT "invitaciones_cuenta_correo_key" UNIQUE (correo);

ALTER TABLE "privado"."invitaciones_cuenta" ADD CONSTRAINT "invitaciones_cuenta_estado_check" CHECK (estado = ANY (ARRAY['Aprobada'::text, 'Rechazada'::text, 'Invitación enviada'::text, 'Cuenta vinculada'::text]));

ALTER TABLE "privado"."invitaciones_cuenta" ADD CONSTRAINT "invitaciones_cuenta_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."migraciones" ADD CONSTRAINT "migraciones_pkey" PRIMARY KEY (version);

ALTER TABLE "privado"."pagina_bitacora" ADD CONSTRAINT "pagina_bitacora_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."resultados_lecturas" ADD CONSTRAINT "resultados_lecturas_pkey" PRIMARY KEY (publicacion, id_usuario);

ALTER TABLE "privado"."resultados_publicaciones" ADD CONSTRAINT "resultados_publicaciones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."reto_avances" ADD CONSTRAINT "reto_avances_cantidad_check" CHECK (cantidad >= 1 AND cantidad <= 10000);

ALTER TABLE "privado"."reto_avances" ADD CONSTRAINT "reto_avances_operacion_id_usuario_key" UNIQUE (operacion, id_usuario);

ALTER TABLE "privado"."reto_avances" ADD CONSTRAINT "reto_avances_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_check" CHECK (hasta >= desde);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_check1" CHECK (premio_puntos IS NULL OR premio_texto IS NULL);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_check2" CHECK ((terminado_en IS NULL) = (filas IS NULL));

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_fuente_check" CHECK (fuente = ANY (ARRAY['manual'::text, 'asistencia'::text]));

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_medida_check" CHECK (length(btrim(medida)) >= 1 AND length(btrim(medida)) <= 40);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_meta_check" CHECK (meta >= 1 AND meta <= 10000);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_nombre_check" CHECK (length(btrim(nombre)) >= 1 AND length(btrim(nombre)) <= 80);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_premio_puntos_check" CHECK (premio_puntos >= 1 AND premio_puntos <= 10000);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_premio_texto_check" CHECK (length(btrim(premio_texto)) >= 1 AND length(btrim(premio_texto)) <= 100);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_tipo_check" CHECK (tipo = ANY (ARRAY['unidad'::text, 'integrante'::text]));

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "actividad_formato" CHECK (fecha_fin >= fecha AND (tipo = 'evento'::text OR fecha_fin = fecha) AND (tipo = 'regular'::text OR periodo_cuota IS NULL) AND
CASE
    WHEN tipo = 'parcial'::text THEN num_nonnulls(destinatario_unidad, destinatario_clase) = 1
    ELSE num_nonnulls(destinatario_unidad, destinatario_clase) = 0
END);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_estado_check" CHECK (estado = ANY (ARRAY['borrador'::text, 'cerrada'::text, 'anulada'::text]));

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_tipo_check" CHECK (tipo = ANY (ARRAY['regular'::text, 'practica'::text, 'parcial'::text, 'evento'::text]));

ALTER TABLE "privado"."solicitudes_envios" ADD CONSTRAINT "solicitudes_envios_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."solicitudes_sal" ADD CONSTRAINT "solicitudes_sal_pkey" PRIMARY KEY (dia);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_check" CHECK ((cobro IS NULL) <> (encargo IS NULL));

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_importe_check" CHECK (importe > 0);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_pago_cobro_key" UNIQUE (pago, cobro);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_pago_encargo_key" UNIQUE (pago, encargo);

ALTER TABLE "privado"."tesoreria_bitacora" ADD CONSTRAINT "tesoreria_bitacora_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_cargos" ADD CONSTRAINT "tesoreria_cargos_importe_check" CHECK (importe >= 0 AND importe <= 10000000);

ALTER TABLE "privado"."tesoreria_cargos" ADD CONSTRAINT "tesoreria_cargos_motivo_check" CHECK (length(btrim(motivo)) >= 1 AND length(btrim(motivo)) <= 200);

ALTER TABLE "privado"."tesoreria_cargos" ADD CONSTRAINT "tesoreria_cargos_pkey" PRIMARY KEY (cobro, id_usuario);

ALTER TABLE "privado"."tesoreria_cobros" ADD CONSTRAINT "tesoreria_cobros_importe_check" CHECK (importe >= 1 AND importe <= 10000000);

ALTER TABLE "privado"."tesoreria_cobros" ADD CONSTRAINT "tesoreria_cobros_nombre_check" CHECK (length(btrim(nombre)) >= 1 AND length(btrim(nombre)) <= 80);

ALTER TABLE "privado"."tesoreria_cobros" ADD CONSTRAINT "tesoreria_cobros_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_compras" ADD CONSTRAINT "tesoreria_compras_importe_check" CHECK (importe >= 1 AND importe <= 10000000);

ALTER TABLE "privado"."tesoreria_compras" ADD CONSTRAINT "tesoreria_compras_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_check" CHECK ((estado = 'encargado'::text) = (compra IS NULL));

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_estado_check" CHECK (estado = ANY (ARRAY['encargado'::text, 'comprado'::text, 'entregado'::text]));

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_area_check" CHECK (area = ANY (ARRAY['reuniones'::text, 'general'::text]));

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_check" CHECK ((cobro IS NULL) <> (area IS NULL));

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_concepto_check" CHECK (length(btrim(concepto)) >= 1 AND length(btrim(concepto)) <= 100);

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_importe_check" CHECK (importe >= 1 AND importe <= 10000000);

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_forma_check" CHECK (forma = ANY (ARRAY['transferencia'::text, 'efectivo'::text]));

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_referencia_check" CHECK (length(referencia) >= 1 AND length(referencia) <= 40);

ALTER TABLE "privado"."tesoreria_parches" ADD CONSTRAINT "tesoreria_parches_nombre_check" CHECK (length(btrim(nombre)) >= 1 AND length(btrim(nombre)) <= 60);

ALTER TABLE "privado"."tesoreria_parches" ADD CONSTRAINT "tesoreria_parches_pkey" PRIMARY KEY (id);

ALTER TABLE "privado"."tesoreria_parches" ADD CONSTRAINT "tesoreria_parches_precio_check" CHECK (precio >= 1 AND precio <= 1000000);

ALTER TABLE "privado"."tesoreria_piezas" ADD CONSTRAINT "tesoreria_piezas_cantidad_check" CHECK (cantidad >= 1 AND cantidad <= 100);

ALTER TABLE "privado"."tesoreria_piezas" ADD CONSTRAINT "tesoreria_piezas_pkey" PRIMARY KEY (encargo, parche);

ALTER TABLE "privado"."tesoreria_piezas" ADD CONSTRAINT "tesoreria_piezas_precio_check" CHECK (precio >= 1 AND precio <= 1000000);

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_id_reunion_key" UNIQUE (id_reunion);

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_pkey" PRIMARY KEY (id_ciclo, posicion);

ALTER TABLE "privado"."turnos_orden" ADD CONSTRAINT "turnos_orden_pkey" PRIMARY KEY (id_unidad);

ALTER TABLE "privado"."unidades_revisadas" ADD CONSTRAINT "unidades_revisadas_pkey" PRIMARY KEY (reunion, clave);

ALTER TABLE "privado"."usuarios_contacto" ADD CONSTRAINT "contacto_cp" CHECK (domicilio_cp::text ~ '^[0-9]{5}$'::text);

ALTER TABLE "privado"."usuarios_contacto" ADD CONSTRAINT "correo_personal_formato" CHECK (correo_personal IS NULL OR correo_personal ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text);

ALTER TABLE "privado"."usuarios_contacto" ADD CONSTRAINT "usuarios_contacto_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "privado"."usuarios_salud" ADD CONSTRAINT "salud_origen" CHECK (origen = 'solicitud'::text);

ALTER TABLE "privado"."usuarios_salud" ADD CONSTRAINT "usuarios_salud_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "public"."asistencias" ADD CONSTRAINT "asistencias_estado_check" CHECK (estado::text = ANY (ARRAY['asistencia'::character varying, 'falta'::character varying, 'justificado'::character varying]::text[]));

ALTER TABLE "public"."asistencias" ADD CONSTRAINT "asistencias_pkey" PRIMARY KEY (id_asistencia);

ALTER TABLE "public"."ciclos" ADD CONSTRAINT "ciclos_anio_key" UNIQUE (anio);

ALTER TABLE "public"."ciclos" ADD CONSTRAINT "ciclos_pkey" PRIMARY KEY (id_ciclo);

ALTER TABLE "public"."clases" ADD CONSTRAINT "clase_color_hex" CHECK (color_distintivo::text ~ '^#[0-9A-Fa-f]{6}$'::text AND color_distintivo IS NOT NULL);

ALTER TABLE "public"."clases" ADD CONSTRAINT "clases_pkey" PRIMARY KEY (id_clase);

ALTER TABLE "public"."conquistador_especialidades" ADD CONSTRAINT "conquistador_especialidades_pkey" PRIMARY KEY (id_usuario, id_especialidad);

ALTER TABLE "public"."cuotas" ADD CONSTRAINT "cuotas_id_usuario_fecha_semana_key" UNIQUE (id_usuario, fecha_semana);

ALTER TABLE "public"."cuotas" ADD CONSTRAINT "cuotas_monto_pagado_check" CHECK (monto_pagado >= 0);

ALTER TABLE "public"."cuotas" ADD CONSTRAINT "cuotas_pkey" PRIMARY KEY (id_cuota);

ALTER TABLE "public"."especialidades" ADD CONSTRAINT "especialidades_nombre_key" UNIQUE (nombre);

ALTER TABLE "public"."especialidades" ADD CONSTRAINT "especialidades_pkey" PRIMARY KEY (id_especialidad);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_clase" CHECK (clase::text = ANY (ARRAY['Amigo'::character varying, 'Compañero'::character varying, 'Explorador'::character varying, 'Orientador'::character varying, 'Viajero'::character varying, 'Guía'::character varying, 'No sé'::character varying]::text[]));

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_cp" CHECK (domicilio_cp::text ~ '^[0-9]{5}$'::text);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ficha_tamano" CHECK (octet_length(ficha::text) <= 8000);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_correo_check" CHECK (correo::text ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_edad_check" CHECK (edad >= 1 AND edad <= 99);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_estado_check" CHECK (estado = ANY (ARRAY['Pendiente'::text, 'Aceptada'::text, 'Rechazada'::text]));

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_nombre_menor_check" CHECK (length(btrim(nombre_menor::text)) >= 2 AND length(btrim(nombre_menor::text)) <= 200);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_nombre_tutor_check" CHECK (length(btrim(nombre_tutor::text)) >= 2 AND length(btrim(nombre_tutor::text)) <= 150);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_pkey" PRIMARY KEY (id);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_sitio_web_check" CHECK (sitio_web = ''::text);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_telefono_check" CHECK (telefono::text ~ '^\+?[0-9 ()-]{7,20}$'::text AND length(regexp_replace(telefono::text, '[^0-9]'::text, ''::text, 'g'::text)) >= 7 AND length(regexp_replace(telefono::text, '[^0-9]'::text, ''::text, 'g'::text)) <= 15);

ALTER TABLE "public"."unidades" ADD CONSTRAINT "unidades_pkey" PRIMARY KEY (id_unidad);

ALTER TABLE "public"."usuarios" ADD CONSTRAINT "usuarios_pkey" PRIMARY KEY (id_usuario);

ALTER TABLE "public"."usuarios" ADD CONSTRAINT "usuarios_rol_check" CHECK (rol::text = ANY (ARRAY['directiva'::character varying, 'consejero'::character varying, 'capitan'::character varying, 'conquistador'::character varying]::text[]));

ALTER TABLE "privado"."administradores" ADD CONSTRAINT "administradores_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE RESTRICT;

ALTER TABLE "privado"."avisos_destinos" ADD CONSTRAINT "avisos_destinos_aviso_fkey" FOREIGN KEY (aviso) REFERENCES privado.avisos(id) ON DELETE CASCADE;

ALTER TABLE "privado"."avisos_destinos" ADD CONSTRAINT "avisos_destinos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE;

ALTER TABLE "privado"."avisos_dispositivos" ADD CONSTRAINT "avisos_dispositivos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE;

ALTER TABLE "privado"."avisos_envios" ADD CONSTRAINT "avisos_envios_aviso_fkey" FOREIGN KEY (aviso) REFERENCES privado.avisos(id) ON DELETE CASCADE;

ALTER TABLE "privado"."avisos_envios" ADD CONSTRAINT "avisos_envios_dispositivo_fkey" FOREIGN KEY (dispositivo) REFERENCES privado.avisos_dispositivos(id) ON DELETE CASCADE;

ALTER TABLE "privado"."avisos_preferencias" ADD CONSTRAINT "avisos_preferencias_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE;

ALTER TABLE "privado"."bitacora_reuniones" ADD CONSTRAINT "bitacora_reuniones_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.reuniones(id);

ALTER TABLE "privado"."clase_avances" ADD CONSTRAINT "clase_avances_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."clase_avances" ADD CONSTRAINT "clase_avances_id_requisito_fkey" FOREIGN KEY (id_requisito) REFERENCES privado.clase_requisitos(id);

ALTER TABLE "privado"."clase_avances" ADD CONSTRAINT "clase_avances_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."clase_cierres" ADD CONSTRAINT "clase_cierres_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."clase_cierres" ADD CONSTRAINT "clase_cierres_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."clase_entregas" ADD CONSTRAINT "clase_entregas_id_tarea_fkey" FOREIGN KEY (id_tarea) REFERENCES privado.clase_tareas(id) ON DELETE CASCADE;

ALTER TABLE "privado"."clase_entregas" ADD CONSTRAINT "clase_entregas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."clase_requisitos" ADD CONSTRAINT "clase_requisitos_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."clase_tareas" ADD CONSTRAINT "clase_tareas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."clase_tareas" ADD CONSTRAINT "clase_tareas_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."clase_tareas" ADD CONSTRAINT "clase_tareas_id_requisito_fkey" FOREIGN KEY (id_requisito) REFERENCES privado.clase_requisitos(id) ON DELETE SET NULL;

ALTER TABLE "privado"."clases_historial" ADD CONSTRAINT "clases_historial_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."clases_terminadas" ADD CONSTRAINT "clases_terminadas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."clases_terminadas" ADD CONSTRAINT "clases_terminadas_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."clases_terminadas" ADD CONSTRAINT "clases_terminadas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE;

ALTER TABLE "privado"."cobros_revision" ADD CONSTRAINT "cobros_revision_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.reuniones(id) ON DELETE CASCADE;

ALTER TABLE "privado"."competencia_cortes" ADD CONSTRAINT "competencia_cortes_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."competencia_extras" ADD CONSTRAINT "competencia_extras_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.competencia_hojas(reunion);

ALTER TABLE "privado"."competencia_finales" ADD CONSTRAINT "competencia_finales_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."competencia_hojas" ADD CONSTRAINT "competencia_hojas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."competencia_hojas" ADD CONSTRAINT "competencia_hojas_periodo_id_fkey" FOREIGN KEY (periodo_id) REFERENCES privado.competencia_periodos(id);

ALTER TABLE "privado"."competencia_hojas" ADD CONSTRAINT "competencia_hojas_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.reuniones(id);

ALTER TABLE "privado"."competencia_marcas" ADD CONSTRAINT "competencia_marcas_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad);

ALTER TABLE "privado"."competencia_marcas" ADD CONSTRAINT "competencia_marcas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."competencia_marcas" ADD CONSTRAINT "competencia_marcas_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.competencia_hojas(reunion);

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_corte_fkey" FOREIGN KEY (corte) REFERENCES privado.competencia_cortes(id) ON DELETE CASCADE;

ALTER TABLE "privado"."competencia_periodos" ADD CONSTRAINT "competencia_periodos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."competencia_reaperturas" ADD CONSTRAINT "competencia_reaperturas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."convocados" ADD CONSTRAINT "convocados_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."convocados" ADD CONSTRAINT "convocados_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.reuniones(id);

ALTER TABLE "privado"."cuentas_bloqueadas" ADD CONSTRAINT "cuentas_bloqueadas_auth_id_fkey" FOREIGN KEY (auth_id) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "privado"."cuentas_bloqueadas" ADD CONSTRAINT "cuentas_bloqueadas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE RESTRICT;

ALTER TABLE "privado"."cuentas_miembros" ADD CONSTRAINT "cuentas_miembros_auth_id_fkey" FOREIGN KEY (auth_id) REFERENCES auth.users(id) ON DELETE RESTRICT;

ALTER TABLE "privado"."cuentas_miembros" ADD CONSTRAINT "cuentas_miembros_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE RESTRICT;

ALTER TABLE "privado"."cuota_aplicaciones" ADD CONSTRAINT "cuota_aplicaciones_ingreso_fkey" FOREIGN KEY (ingreso) REFERENCES privado.cuota_ingresos(id);

ALTER TABLE "privado"."cuota_aplicaciones" ADD CONSTRAINT "cuota_aplicaciones_periodo_id_usuario_fkey" FOREIGN KEY (periodo, id_usuario) REFERENCES privado.cuota_cargos(periodo, id_usuario);

ALTER TABLE "privado"."cuota_cargos" ADD CONSTRAINT "cuota_cargos_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad);

ALTER TABLE "privado"."cuota_cargos" ADD CONSTRAINT "cuota_cargos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."cuota_cargos" ADD CONSTRAINT "cuota_cargos_periodo_fkey" FOREIGN KEY (periodo) REFERENCES privado.cuota_periodos(id);

ALTER TABLE "privado"."cuota_cuentas" ADD CONSTRAINT "cuota_cuentas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."cuota_cuentas" ADD CONSTRAINT "cuota_cuentas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."cuota_ingresos" ADD CONSTRAINT "cuota_ingresos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."cuota_ingresos" ADD CONSTRAINT "cuota_ingresos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."cuota_periodos" ADD CONSTRAINT "cuota_periodos_actividad_fkey" FOREIGN KEY (actividad) REFERENCES privado.reuniones(id);

ALTER TABLE "privado"."cuota_periodos" ADD CONSTRAINT "cuota_periodos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."directiva_publica" ADD CONSTRAINT "directiva_publica_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE;

ALTER TABLE "privado"."especialidad_alumnos" ADD CONSTRAINT "especialidad_alumnos_id_curso_fkey" FOREIGN KEY (id_curso) REFERENCES privado.especialidad_cursos(id) ON DELETE CASCADE;

ALTER TABLE "privado"."especialidad_alumnos" ADD CONSTRAINT "especialidad_alumnos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."especialidad_cursos" ADD CONSTRAINT "especialidad_cursos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."especialidad_cursos" ADD CONSTRAINT "especialidad_cursos_id_especialidad_fkey" FOREIGN KEY (id_especialidad) REFERENCES especialidades(id_especialidad);

ALTER TABLE "privado"."especialidad_cursos" ADD CONSTRAINT "especialidad_cursos_id_instructor_fkey" FOREIGN KEY (id_instructor) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."especialidad_materiales" ADD CONSTRAINT "especialidad_materiales_id_especialidad_fkey" FOREIGN KEY (id_especialidad) REFERENCES especialidades(id_especialidad);

ALTER TABLE "privado"."historial_asistencias" ADD CONSTRAINT "historial_asistencias_id_asistencia_fkey" FOREIGN KEY (id_asistencia) REFERENCES asistencias(id_asistencia);

ALTER TABLE "privado"."inscripcion_tramos" ADD CONSTRAINT "inscripcion_tramos_id_usuario_id_ciclo_fkey" FOREIGN KEY (id_usuario, id_ciclo) REFERENCES privado.inscripciones(id_usuario, id_ciclo);

ALTER TABLE "privado"."inscripciones" ADD CONSTRAINT "inscripciones_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."inscripciones" ADD CONSTRAINT "inscripciones_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."inscripciones" ADD CONSTRAINT "inscripciones_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad);

ALTER TABLE "privado"."inscripciones" ADD CONSTRAINT "inscripciones_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."invitaciones_cuenta" ADD CONSTRAINT "invitaciones_cuenta_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."resultados_lecturas" ADD CONSTRAINT "resultados_lecturas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."resultados_lecturas" ADD CONSTRAINT "resultados_lecturas_publicacion_fkey" FOREIGN KEY (publicacion) REFERENCES privado.resultados_publicaciones(id) ON DELETE CASCADE;

ALTER TABLE "privado"."reto_avances" ADD CONSTRAINT "reto_avances_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."reto_avances" ADD CONSTRAINT "reto_avances_reto_fkey" FOREIGN KEY (reto) REFERENCES privado.retos(id);

ALTER TABLE "privado"."retos" ADD CONSTRAINT "retos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_destinatario_clase_fkey" FOREIGN KEY (destinatario_clase) REFERENCES clases(id_clase);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_destinatario_unidad_fkey" FOREIGN KEY (destinatario_unidad) REFERENCES unidades(id_unidad);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."reuniones" ADD CONSTRAINT "reuniones_periodo_cuota_fkey" FOREIGN KEY (periodo_cuota) REFERENCES privado.cuota_periodos(id);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_cobro_fkey" FOREIGN KEY (cobro) REFERENCES privado.tesoreria_cobros(id);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_encargo_fkey" FOREIGN KEY (encargo) REFERENCES privado.tesoreria_encargos(id);

ALTER TABLE "privado"."tesoreria_aplicaciones" ADD CONSTRAINT "tesoreria_aplicaciones_pago_fkey" FOREIGN KEY (pago) REFERENCES privado.tesoreria_pagos(id);

ALTER TABLE "privado"."tesoreria_cargos" ADD CONSTRAINT "tesoreria_cargos_cobro_fkey" FOREIGN KEY (cobro) REFERENCES privado.tesoreria_cobros(id);

ALTER TABLE "privado"."tesoreria_cargos" ADD CONSTRAINT "tesoreria_cargos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."tesoreria_cobros" ADD CONSTRAINT "tesoreria_cobros_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."tesoreria_compras" ADD CONSTRAINT "tesoreria_compras_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_compra_fkey" FOREIGN KEY (compra) REFERENCES privado.tesoreria_compras(id);

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."tesoreria_encargos" ADD CONSTRAINT "tesoreria_encargos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_cobro_fkey" FOREIGN KEY (cobro) REFERENCES privado.tesoreria_cobros(id);

ALTER TABLE "privado"."tesoreria_gastos" ADD CONSTRAINT "tesoreria_gastos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_corrige_fkey" FOREIGN KEY (corrige) REFERENCES privado.tesoreria_pagos(id);

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "privado"."tesoreria_pagos" ADD CONSTRAINT "tesoreria_pagos_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "privado"."tesoreria_piezas" ADD CONSTRAINT "tesoreria_piezas_encargo_fkey" FOREIGN KEY (encargo) REFERENCES privado.tesoreria_encargos(id);

ALTER TABLE "privado"."tesoreria_piezas" ADD CONSTRAINT "tesoreria_piezas_parche_fkey" FOREIGN KEY (parche) REFERENCES privado.tesoreria_parches(id);

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo) ON DELETE CASCADE;

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_id_reunion_fkey" FOREIGN KEY (id_reunion) REFERENCES privado.reuniones(id) ON DELETE CASCADE;

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad) ON DELETE CASCADE;

ALTER TABLE "privado"."turnos" ADD CONSTRAINT "turnos_toca_fkey" FOREIGN KEY (toca) REFERENCES unidades(id_unidad) ON DELETE CASCADE;

ALTER TABLE "privado"."turnos_orden" ADD CONSTRAINT "turnos_orden_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad) ON DELETE CASCADE;

ALTER TABLE "privado"."unidades_revisadas" ADD CONSTRAINT "unidades_revisadas_reunion_fkey" FOREIGN KEY (reunion) REFERENCES privado.reuniones(id);

ALTER TABLE "privado"."usuarios_contacto" ADD CONSTRAINT "usuarios_contacto_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE RESTRICT;

ALTER TABLE "privado"."usuarios_salud" ADD CONSTRAINT "usuarios_salud_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE RESTRICT;

ALTER TABLE "public"."asistencias" ADD CONSTRAINT "asistencias_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "public"."asistencias" ADD CONSTRAINT "asistencias_id_reunion_fkey" FOREIGN KEY (id_reunion) REFERENCES privado.reuniones(id);

ALTER TABLE "public"."asistencias" ADD CONSTRAINT "asistencias_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "public"."conquistador_especialidades" ADD CONSTRAINT "conquistador_especialidades_id_especialidad_fkey" FOREIGN KEY (id_especialidad) REFERENCES especialidades(id_especialidad);

ALTER TABLE "public"."conquistador_especialidades" ADD CONSTRAINT "conquistador_especialidades_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "public"."cuotas" ADD CONSTRAINT "cuotas_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "public"."cuotas" ADD CONSTRAINT "cuotas_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_id_usuario_fkey" FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario);

ALTER TABLE "public"."solicitudes_ingreso" ADD CONSTRAINT "solicitudes_ingreso_resuelto_por_fkey" FOREIGN KEY (resuelto_por) REFERENCES usuarios(id_usuario);

ALTER TABLE "public"."unidades" ADD CONSTRAINT "unidades_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo);

ALTER TABLE "public"."usuarios" ADD CONSTRAINT "usuarios_id_ciclo_fkey" FOREIGN KEY (id_ciclo) REFERENCES ciclos(id_ciclo) ON DELETE SET NULL;

ALTER TABLE "public"."usuarios" ADD CONSTRAINT "usuarios_id_clase_fkey" FOREIGN KEY (id_clase) REFERENCES clases(id_clase);

ALTER TABLE "public"."usuarios" ADD CONSTRAINT "usuarios_id_unidad_fkey" FOREIGN KEY (id_unidad) REFERENCES unidades(id_unidad);

-- Índices no asociados a restricciones.

CREATE UNIQUE INDEX administradores_uno ON privado.administradores USING btree (principal);

CREATE INDEX avisos_referencia ON privado.avisos USING btree (referencia);

CREATE INDEX avisos_destinos_usuario ON privado.avisos_destinos USING btree (id_usuario);

CREATE INDEX avisos_dispositivos_usuario ON privado.avisos_dispositivos USING btree (id_usuario);

CREATE INDEX avisos_envios_dispositivo ON privado.avisos_envios USING btree (dispositivo);

CREATE INDEX clase_avances_requisito ON privado.clase_avances USING btree (id_requisito);

CREATE INDEX clase_entregas_usuario ON privado.clase_entregas USING btree (id_usuario);

CREATE INDEX clase_requisitos_clase ON privado.clase_requisitos USING btree (id_clase, orden);

CREATE INDEX clase_tareas_clase ON privado.clase_tareas USING btree (id_ciclo, id_clase, entrega);

CREATE INDEX clase_tareas_requisito ON privado.clase_tareas USING btree (id_requisito);

CREATE INDEX clases_historial_clase ON privado.clases_historial USING btree (id_clase, fecha DESC);

CREATE INDEX clases_terminadas_clase ON privado.clases_terminadas USING btree (id_clase);

CREATE UNIQUE INDEX cobros_revision_pendiente ON privado.cobros_revision USING btree (reunion, id_usuario) WHERE (estado = 'pendiente'::text);

CREATE UNIQUE INDEX competencia_criterio_nombre ON privado.competencia_criterios USING btree (lower(btrim(nombre)));

CREATE UNIQUE INDEX competencia_fuente_auto ON privado.competencia_criterios USING btree (fuente) WHERE (fuente <> 'manual'::text);

CREATE INDEX especialidad_alumnos_usuario ON privado.especialidad_alumnos USING btree (id_usuario);

CREATE INDEX especialidad_materiales_especialidad ON privado.especialidad_materiales USING btree (id_especialidad);

CREATE INDEX especialidades_historial_consulta ON privado.especialidades_historial USING btree (id_especialidad, fecha DESC);

CREATE INDEX inscripcion_tramos_fecha ON privado.inscripcion_tramos USING btree (id_ciclo, id_usuario, desde, hasta);

CREATE INDEX capitanes_por_unidad ON privado.inscripciones USING btree (id_ciclo, id_unidad) WHERE (activo AND (rol = 'capitan'::text));

CREATE INDEX pagina_bitacora_fecha ON privado.pagina_bitacora USING btree (creado_en DESC);

CREATE UNIQUE INDEX resultados_publicacion_corte ON privado.resultados_publicaciones USING btree (corte) WHERE (corte IS NOT NULL);

CREATE INDEX resultados_publicacion_fecha ON privado.resultados_publicaciones USING btree (creado_en DESC);

CREATE INDEX reto_avances_reto ON privado.reto_avances USING btree (reto, id_usuario) WHERE (quitado_en IS NULL);

CREATE UNIQUE INDEX retos_nombre ON privado.retos USING btree (id_ciclo, lower(btrim(nombre))) WHERE (NOT eliminado);

CREATE UNIQUE INDEX reunion_nombre_dia ON privado.reuniones USING btree (id_ciclo, fecha, lower(nombre)) WHERE (NOT eliminado);

CREATE UNIQUE INDEX reunion_numero_dia ON privado.reuniones USING btree (id_ciclo, fecha, numero);

CREATE INDEX solicitudes_envios_clave ON privado.solicitudes_envios USING btree (clave, creado_en);

CREATE INDEX tesoreria_aplicaciones_cobro ON privado.tesoreria_aplicaciones USING btree (cobro);

CREATE INDEX tesoreria_aplicaciones_encargo ON privado.tesoreria_aplicaciones USING btree (encargo);

CREATE UNIQUE INDEX tesoreria_cobros_nombre ON privado.tesoreria_cobros USING btree (id_ciclo, lower(btrim(nombre))) WHERE (NOT eliminado);

CREATE INDEX tesoreria_pagos_ciclo ON privado.tesoreria_pagos USING btree (id_ciclo, id_usuario);

CREATE UNIQUE INDEX tesoreria_parches_nombre ON privado.tesoreria_parches USING btree (lower(btrim(nombre))) WHERE activo;

CREATE UNIQUE INDEX asistencia_por_reunion ON public.asistencias USING btree (id_reunion, id_usuario);

CREATE UNIQUE INDEX un_ciclo_activo ON public.ciclos USING btree (es_activo) WHERE es_activo;

CREATE INDEX solicitudes_estado_fecha ON public.solicitudes_ingreso USING btree (estado, creado_en DESC);

CREATE INDEX solicitudes_ingreso_perfil ON public.solicitudes_ingreso USING btree (id_usuario) WHERE (id_usuario IS NOT NULL);

CREATE VIEW "privado"."convocados_asistencia" AS  SELECT c.reunion,
    c.id_usuario,
    c.id_unidad,
    c.unidad,
    c.estado,
    c.motivo,
    c.exento_asistencia
   FROM privado.convocados c
     JOIN usuarios u ON u.id_usuario = c.id_usuario
  WHERE NOT c.exento_asistencia AND u.rol::text <> 'directiva'::text;

-- Catálogos/configuración inicial: sin usuarios, contactos, pagos ni evaluaciones.

INSERT INTO public.ciclos ("id_ciclo","anio","es_activo") VALUES ('c0000000-0000-4000-8000-000000000001',extract(year FROM now() AT TIME ZONE 'America/Mexico_City')::integer,'true');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000001','Amigo','#1E6FD9',NULL,'true','2');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000002','Compañero','#D7261E',NULL,'true','2');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000003','Explorador','#2E7D1E',NULL,'true','1');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000004','Orientador','#6B6B6B',NULL,'true','1');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000005','Viajero','#7B1FA2',NULL,'true','1');

INSERT INTO public.clases ("id_clase","nombre","color_distintivo","url_foto","es_activa","version") VALUES ('b0000000-0000-4000-8000-000000000006','Guía','#9C7F00',NULL,'true','1');

INSERT INTO public.especialidades ("id_especialidad","nombre","url_imagen","categoria","es_activa","version") VALUES ('f0000000-0000-4000-8000-000000000001','Primeros Auxilios','img/especialidades/primeros_auxilios.png',NULL,'true','1');

INSERT INTO public.especialidades ("id_especialidad","nombre","url_imagen","categoria","es_activa","version") VALUES ('f0000000-0000-4000-8000-000000000002','Ejercicios y Marchas','img/especialidades/ejercicios_y_marchas.png',NULL,'true','1');

INSERT INTO public.especialidades ("id_especialidad","nombre","url_imagen","categoria","es_activa","version") VALUES ('f0000000-0000-4000-8000-000000000003','Nudos','img/especialidades/nudos.png',NULL,'true','1');

INSERT INTO public.especialidades ("id_especialidad","nombre","url_imagen","categoria","es_activa","version") VALUES ('f0000000-0000-4000-8000-000000000004','Astronomía','img/especialidades/astronomia.png',NULL,'true','1');

INSERT INTO privado.competencia_config ("id","version","justificados") VALUES ('true','1','true');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('b1ac5eb3-58db-472a-b240-ff248266845a','Biblia','manual','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('bca0b8b6-d78a-4617-bfec-161f20b76815','Puntualidad','manual','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('bd1c52d1-05bb-4bfa-bd85-dd311a53e6d3','Versículo','manual','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('be77a589-f2ad-45dd-a198-c012e2ff7285','Limpieza','manual','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('876b4d8f-32a8-4eaa-bc2e-bc03adf4e437','Asistencia','asistencia','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('859779e6-df8b-4a4b-9e7f-837038cc71fd','Cuota','cuota','5','true','false');

INSERT INTO privado.competencia_criterios ("id","nombre","fuente","valor","activo","solo_conquistadores") VALUES ('7f6b1fc7-4491-40f4-be3c-25df59022f39','Cuadernillo','manual','5','true','true');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('001_cuentas_y_datos_privados','2026-12-18T14:47:49.588-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('002_login_rls','2026-12-18T14:47:49.63-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('003_directorio_compartido','2026-12-18T14:47:49.682-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('004_administrar_integrantes','2026-12-18T14:47:49.687-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('005_portal_y_fotos','2026-12-18T14:47:49.696-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('006_asistencias','2026-12-18T14:47:49.704-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('007_reuniones','2026-12-18T14:47:49.718-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('008_matriz_asistencias','2026-12-18T14:47:49.747-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('009_pases_por_reunion','2026-12-18T14:47:49.754-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('010_cuotas','2026-12-18T14:47:49.777-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('011_calendario','2026-12-18T14:47:49.818-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('012_tipos_actividades','2026-12-18T14:47:49.836-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('013_cierre_cuotas','2026-12-18T14:47:49.863-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('014_organizacion','2026-12-18T14:47:49.872-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('015_perfiles_unidades','2026-12-18T14:47:49.894-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('016_asistencias_offline_colores','2026-12-18T14:47:49.897-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('017_altas_reuniones_pendientes','2026-12-18T14:47:49.91-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('018_competencia','2026-12-18T14:47:49.92-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('019_competencia_resultados','2026-12-18T14:47:49.958-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('020_competencia_integrada','2026-12-18T14:47:49.984-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('021_cierre_puntajes','2026-12-18T14:47:50.014-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('022_reunion_unificada','2026-12-18T14:47:50.023-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('023_captura_capitan','2026-12-18T14:47:50.03-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('024_capitanes_fotos','2026-12-18T14:47:50.036-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('025_lecturas_por_vista','2026-12-18T14:47:50.044-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('026_periodos_inscripciones','2026-12-18T14:47:50.056-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('027_resultado_anual_al_cierre','2026-12-18T14:47:50.094-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('028_perfiles_independientes','2026-12-18T14:47:50.097-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('029_periodos_publicaciones','2026-12-18T14:47:50.109-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('030_periodos_ciclos','2026-12-18T14:47:50.129-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('031_portada_solicitudes','2026-12-18T14:47:50.132-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('032_directiva_privacidad','2026-12-18T14:47:50.151-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('033_perfiles_sin_ciclo','2026-12-18T14:47:50.158-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('034_asignar_directiva','2026-12-18T14:47:50.161-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('035_datos_cuentas','2026-12-18T14:47:50.164-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('036_ciclos_actualizaciones_acotadas','2026-12-18T14:47:50.184-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('037_ciclo_y_competencia_por_periodo','2026-12-18T14:47:50.19-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('038_cobros_capitan_sin_conexion','2026-12-18T14:47:50.197-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('039_ligar_solicitud_a_perfil','2026-12-18T14:47:50.212-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('040_limite_solicitudes','2026-12-18T14:47:50.22-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('041_ficha_salud','2026-12-18T14:47:50.23-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('042_especialidades','2026-12-18T14:47:50.24-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('043_cursos_especialidades','2026-12-18T14:47:50.254-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('044_biblioteca','2026-12-18T14:47:50.273-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('045_biblioteca_enlaces','2026-12-18T14:47:50.285-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('046_cuadernillos','2026-12-18T14:47:50.296-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('047_tareas_clase','2026-12-18T14:47:50.321-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('048_cierre_clase','2026-12-18T14:47:50.344-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('049_telefonos_mexico','2026-12-18T14:47:50.365-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('050_orden_directiva','2026-12-18T14:47:50.37-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('051_telefono_directiva_perfil','2026-12-18T14:47:50.374-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('052_turnos_programa','2026-12-18T14:47:50.378-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('053_hoja_salud','2026-12-18T14:47:50.4-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('054_retos','2026-12-18T14:47:50.407-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('055_tesoreria','2026-12-18T14:47:50.428-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('056_notificaciones','2026-12-18T14:47:50.48-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('057_pagina','2026-12-18T14:47:50.528-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('058_clases_del_club','2026-12-18T14:47:50.555-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('059_ficha_y_datos','2026-12-18T14:47:50.561-06:00');

INSERT INTO privado.migraciones ("version","aplicada_en") VALUES ('060_directiva_y_cuentas','2026-12-18T14:47:50.581-06:00');

INSERT INTO privado.cuota_epoca DEFAULT VALUES;

-- Buckets privados; Auth/Storage son administrados por Supabase.

INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES('directiva-publica','directiva-publica',true,2097152,ARRAY['image/webp','image/jpeg','image/png']) ON CONFLICT(id) DO UPDATE SET public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES('integrantes-fotos','integrantes-fotos',false,2097152,ARRAY['image/webp']) ON CONFLICT(id) DO UPDATE SET public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES('unidades-fotos','unidades-fotos',false,2097152,ARRAY['image/webp']) ON CONFLICT(id) DO UPDATE SET public=excluded.public,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

-- Triggers finales (después de semillas para no producir registros ficticios).

CREATE TRIGGER avisos_tareas AFTER INSERT OR DELETE ON privado.clase_tareas FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_dejar_tarea();

CREATE TRIGGER resultados_anuncio_periodo AFTER INSERT OR DELETE OR UPDATE OF publicado_hasta ON privado.competencia_cortes FOR EACH ROW EXECUTE FUNCTION privado.registrar_publicacion_resultados();

CREATE TRIGGER proteger_anio_cerrado BEFORE DELETE ON privado.competencia_finales FOR EACH ROW EXECUTE FUNCTION privado.proteger_anio_cerrado();

CREATE TRIGGER resultados_anuncio_anual AFTER INSERT OR DELETE ON privado.competencia_finales FOR EACH ROW EXECUTE FUNCTION privado.registrar_publicacion_resultados();

CREATE TRIGGER asignar_periodo_hoja BEFORE INSERT OR UPDATE OF fecha, id_ciclo ON privado.competencia_hojas FOR EACH ROW EXECUTE FUNCTION privado.asignar_periodo_hoja();

CREATE TRIGGER validar_periodo_026 BEFORE INSERT OR UPDATE ON privado.competencia_periodos FOR EACH ROW EXECUTE FUNCTION privado.validar_periodo_026();

CREATE TRIGGER inscripcion_convocatoria BEFORE INSERT ON privado.convocados FOR EACH ROW EXECUTE FUNCTION privado.filtrar_convocatoria_ciclo();

CREATE TRIGGER impedir_cuenta_bloqueada BEFORE INSERT ON privado.cuentas_miembros FOR EACH ROW EXECUTE FUNCTION privado.impedir_cuenta_bloqueada();

CREATE TRIGGER inscripcion_cargo BEFORE INSERT ON privado.cuota_cargos FOR EACH ROW EXECUTE FUNCTION privado.filtrar_convocatoria_ciclo();

CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF telefono ON privado.directiva_publica FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('telefono');

CREATE TRIGGER pagina_cuentas AFTER INSERT OR UPDATE OF estado ON privado.invitaciones_cuenta FOR EACH ROW WHEN (new.estado = ANY (ARRAY['Aprobada'::text, 'Rechazada'::text])) EXECUTE FUNCTION privado.pagina_al_cambiar();

CREATE TRIGGER avisos_resultados AFTER INSERT ON privado.resultados_publicaciones FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_publicar();

CREATE TRIGGER avisos_resultados_quitar AFTER UPDATE OF retirado_en ON privado.resultados_publicaciones FOR EACH ROW WHEN (new.retirado_en IS NOT NULL) EXECUTE FUNCTION privado.avisos_al_publicar();

CREATE TRIGGER avisos_retos AFTER INSERT ON privado.retos FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_crear_reto();

CREATE TRIGGER avisos_retos_quitar AFTER UPDATE OF eliminado ON privado.retos FOR EACH ROW WHEN (new.eliminado AND NOT old.eliminado) EXECUTE FUNCTION privado.avisos_al_crear_reto();

CREATE TRIGGER actividad_fecha_fin BEFORE INSERT ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.actividad_fecha_fin();

CREATE TRIGGER avisos_reuniones AFTER UPDATE OF fecha, hora, estado, eliminado ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_cambiar_reunion();

CREATE TRIGGER competencia_proteger_fecha BEFORE UPDATE ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.competencia_proteger_fecha();

CREATE TRIGGER turnos_reuniones AFTER INSERT OR UPDATE OF fecha, hora, tipo, estado, eliminado ON privado.reuniones FOR EACH STATEMENT EXECUTE FUNCTION privado.turnos_al_cambiar();

CREATE TRIGGER validar_fecha_inscripciones BEFORE UPDATE OF fecha ON privado.reuniones FOR EACH ROW EXECUTE FUNCTION privado.validar_fecha_inscripciones();

CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF celular, celular_tutor, emergencia_telefono, telefono_casa ON privado.usuarios_contacto FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('celular', 'celular_tutor', 'emergencia_telefono', 'telefono_casa');

CREATE TRIGGER pagina_salud AFTER UPDATE ON privado.usuarios_salud FOR EACH ROW WHEN (new.version IS DISTINCT FROM old.version) EXECUTE FUNCTION privado.pagina_al_cambiar();

CREATE TRIGGER a_revisar_ficha BEFORE INSERT ON solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.revisar_solicitud_ficha();

CREATE TRIGGER a_revisar_telefonos BEFORE INSERT OR UPDATE OF telefono, telefono_personal, telefono_casa ON solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.revisar_telefonos('telefono', 'telefono_personal', 'telefono_casa');

CREATE TRIGGER avisos_solicitudes AFTER INSERT ON solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.avisos_al_solicitar();

CREATE TRIGGER avisos_solicitudes_quitar AFTER UPDATE OF estado ON solicitudes_ingreso FOR EACH ROW WHEN (new.estado IS DISTINCT FROM old.estado) EXECUTE FUNCTION privado.avisos_al_solicitar();

CREATE TRIGGER limitar_solicitudes BEFORE INSERT ON solicitudes_ingreso FOR EACH ROW EXECUTE FUNCTION privado.limitar_solicitudes();

CREATE TRIGGER turnos_unidades AFTER INSERT OR UPDATE OF es_activa, id_ciclo ON unidades FOR EACH STATEMENT EXECUTE FUNCTION privado.turnos_al_cambiar();

CREATE TRIGGER alta_bloquear_reuniones BEFORE INSERT ON usuarios FOR EACH ROW EXECUTE FUNCTION privado.bloquear_alta_reuniones();

CREATE TRIGGER incrementar_version_perfil BEFORE UPDATE ON usuarios FOR EACH ROW EXECUTE FUNCTION privado.incrementar_version_perfil();

CREATE TRIGGER pagina_cargo AFTER UPDATE OF rol ON usuarios FOR EACH ROW WHEN (old.rol::text IS DISTINCT FROM new.rol::text AND ((old.rol::text = ANY (ARRAY['directiva'::character varying, 'consejero'::character varying]::text[])) OR (new.rol::text = ANY (ARRAY['directiva'::character varying, 'consejero'::character varying]::text[])))) EXECUTE FUNCTION privado.pagina_al_cambiar();

CREATE TRIGGER pagina_cargo_nuevo AFTER INSERT ON usuarios FOR EACH ROW WHEN (new.rol::text = ANY (ARRAY['directiva'::character varying, 'consejero'::character varying]::text[])) EXECUTE FUNCTION privado.pagina_al_cambiar();

CREATE TRIGGER proteger_directiva BEFORE INSERT OR UPDATE OF rol, es_activo ON usuarios FOR EACH ROW EXECUTE FUNCTION privado.proteger_directiva();

CREATE TRIGGER sincronizar_inscripcion AFTER INSERT OR UPDATE ON usuarios FOR EACH ROW EXECUTE FUNCTION privado.sincronizar_inscripcion();

CREATE TRIGGER validar_inscripcion BEFORE INSERT OR UPDATE OF id_ciclo, id_unidad, id_clase, rol, es_activo ON usuarios FOR EACH ROW EXECUTE FUNCTION privado.validar_inscripcion();

-- RLS y políticas, incluidas las políticas de archivos privados.

ALTER TABLE "privado"."administradores" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."asistencia_operaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos_destinos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos_dispositivos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos_envios" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos_preferencias" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."avisos_servidor" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."bitacora_reuniones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clase_avances" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clase_cierres" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clase_entregas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clase_requisitos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clase_tareas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clases_historial" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."clases_terminadas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cobros_revision" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_config" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_cortes" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_criterios" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_extras" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_finales" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_hojas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_marcas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_operaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_periodos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."competencia_reaperturas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."convocados" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuentas_bloqueadas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuentas_miembros" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_aplicaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_cargos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_cuentas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_epoca" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_ingresos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_operaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."cuota_periodos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."directiva_publica" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."especialidad_alumnos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."especialidad_cursos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."especialidad_materiales" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."especialidades_historial" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."historial_asistencias" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."historial_calendario" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."historial_organizacion" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."historial_perfiles" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."historial_vinculaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."hojas_salud" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."inscripcion_tramos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."inscripciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."invitaciones_cuenta" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."migraciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."pagina_bitacora" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."resultados_lecturas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."resultados_publicaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."reto_avances" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."retos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."reuniones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."solicitudes_envios" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."solicitudes_sal" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_aplicaciones" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_bitacora" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_cargos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_cobros" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_compras" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_encargos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_gastos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_pagos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_parches" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."tesoreria_piezas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."turnos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."turnos_orden" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."unidades_revisadas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."usuarios_contacto" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "privado"."usuarios_salud" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."asistencias" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."ciclos" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."clases" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."conquistador_especialidades" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."cuotas" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."especialidades" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."solicitudes_ingreso" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."unidades" ENABLE ROW LEVEL SECURITY;

ALTER TABLE "public"."usuarios" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "lectura_asistencias" ON "public"."asistencias" AS PERMISSIVE FOR SELECT TO "authenticated" USING (privado.pase_publicado(id_reunion, id_usuario));

CREATE POLICY "lectura_catalogo" ON "public"."ciclos" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.mi_id() AS mi_id) IS NOT NULL));

CREATE POLICY "lectura_catalogo" ON "public"."clases" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.mi_id() AS mi_id) IS NOT NULL));

CREATE POLICY "lectura_autorizada" ON "public"."conquistador_especialidades" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.es_directiva() AS es_directiva) OR (id_usuario = ( SELECT privado.mi_id() AS mi_id))));

CREATE POLICY "lectura_autorizada" ON "public"."cuotas" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.es_directiva() AS es_directiva) OR (id_usuario = ( SELECT privado.mi_id() AS mi_id))));

CREATE POLICY "lectura_catalogo" ON "public"."especialidades" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.mi_id() AS mi_id) IS NOT NULL));

CREATE POLICY "solicitudes_directiva" ON "public"."solicitudes_ingreso" AS PERMISSIVE FOR SELECT TO "authenticated" USING (privado.es_directiva());

CREATE POLICY "solicitudes_insertar" ON "public"."solicitudes_ingreso" AS PERMISSIVE FOR INSERT TO "anon","authenticated" WITH CHECK (((estado = 'Pendiente'::text) AND (id_usuario IS NULL) AND (resuelto_por IS NULL) AND (resuelto_en IS NULL) AND (sitio_web = ''::text) AND (privacidad_aceptada IS TRUE) AND (privacidad_version = ANY (ARRAY['2026-11-18'::text, '2026-12-14'::text, '2026-12-17'::text])) AND (((ficha IS NULL) AND (parentesco IS NULL) AND (domicilio_calle IS NULL) AND (iglesia IS NULL) AND (clase IS NULL) AND (telefono_casa IS NULL)) OR (privacidad_version = '2026-12-17'::text)) AND ((privacidad_version <> '2026-12-17'::text) OR (ficha IS NOT NULL)) AND (privacidad_aceptada_en IS NOT NULL) AND ((fecha_nacimiento >= '1900-01-01'::date) AND (fecha_nacimiento <= CURRENT_DATE)) AND ((telefono_personal IS NULL) OR ((telefono_personal)::text = ''::text) OR (((telefono_personal)::text ~ '^\+?[0-9 ()-]{7,20}$'::text) AND ((length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) >= 7) AND (length(regexp_replace((telefono_personal)::text, '[^0-9]'::text, ''::text, 'g'::text)) <= 15))))));

CREATE POLICY "lectura_catalogo" ON "public"."unidades" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.mi_id() AS mi_id) IS NOT NULL));

CREATE POLICY "lectura_autorizada" ON "public"."usuarios" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT privado.es_directiva() AS es_directiva) OR (id_usuario = ( SELECT privado.mi_id() AS mi_id))));

CREATE POLICY "directiva_foto_borrar" ON "storage"."objects" AS PERMISSIVE FOR DELETE TO "authenticated" USING (((bucket_id = 'directiva-publica'::text) AND privado.es_directiva()));

CREATE POLICY "directiva_foto_insertar" ON "storage"."objects" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((bucket_id = 'directiva-publica'::text) AND privado.es_directiva()));

CREATE POLICY "directiva_foto_leer" ON "storage"."objects" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((bucket_id = 'directiva-publica'::text) AND privado.es_directiva()));

CREATE POLICY "fotos_alta" ON "storage"."objects" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((bucket_id = 'integrantes-fotos'::text) AND privado.es_directiva() AND (name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.webp$'::text)));

CREATE POLICY "fotos_directiva_visita" ON "storage"."objects" AS PERMISSIVE FOR SELECT TO "anon","authenticated" USING (((bucket_id = 'integrantes-fotos'::text) AND es_foto_directiva_publica(name)));

CREATE POLICY "fotos_lectura" ON "storage"."objects" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((bucket_id = 'integrantes-fotos'::text) AND privado.foto_visible(name)));

CREATE POLICY "fotos_limpieza" ON "storage"."objects" AS PERMISSIVE FOR DELETE TO "authenticated" USING (((bucket_id = 'integrantes-fotos'::text) AND privado.es_directiva() AND (NOT (EXISTS ( SELECT 1
   FROM usuarios u
  WHERE (u.foto_path = objects.name))))));

CREATE POLICY "unidad_foto_leer" ON "storage"."objects" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((bucket_id = 'unidades-fotos'::text) AND (privado.mi_id() IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM unidades
  WHERE (unidades.foto_path = objects.name)))));

CREATE POLICY "unidad_foto_limpiar" ON "storage"."objects" AS PERMISSIVE FOR DELETE TO "authenticated" USING (((bucket_id = 'unidades-fotos'::text) AND privado.editar_unidad((split_part(name, '/'::text, 1))::uuid) AND (NOT (EXISTS ( SELECT 1
   FROM unidades
  WHERE (unidades.foto_path = objects.name))))));

CREATE POLICY "unidad_foto_subir" ON "storage"."objects" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((bucket_id = 'unidades-fotos'::text) AND (name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.webp$'::text) AND privado.editar_unidad((split_part(name, '/'::text, 1))::uuid)));

-- ACL efectivas: elimina grants implícitos de instalación antes de reproducir permisos.

REVOKE ALL ON SCHEMA "public" FROM PUBLIC,anon,authenticated;

GRANT USAGE ON SCHEMA "public" TO PUBLIC;

GRANT USAGE ON SCHEMA "public" TO "service_role";

GRANT USAGE ON SCHEMA "public" TO "authenticated";

REVOKE ALL ON SCHEMA "privado" FROM PUBLIC,anon,authenticated;

GRANT USAGE ON SCHEMA "privado" TO "authenticated";

REVOKE ALL ON TABLE "privado"."administradores" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."asistencia_operaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos_destinos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos_dispositivos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos_envios" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos_preferencias" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."avisos_servidor" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."bitacora_reuniones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clase_avances" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clase_cierres" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clase_entregas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clase_requisitos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clase_tareas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clases_historial" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."clases_terminadas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cobros_revision" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_config" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_cortes" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_criterios" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_extras" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_finales" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_hojas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_marcas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_operaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_periodos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."competencia_reaperturas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."convocados" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuentas_bloqueadas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuentas_miembros" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_aplicaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_cargos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_cuentas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_epoca" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_ingresos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_operaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."cuota_periodos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."directiva_publica" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."especialidad_alumnos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."especialidad_cursos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."especialidad_materiales" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."especialidades_historial" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."historial_asistencias" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."historial_calendario" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."historial_organizacion" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."historial_perfiles" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."historial_vinculaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."hojas_salud" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."inscripcion_tramos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."inscripciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."invitaciones_cuenta" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."migraciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."pagina_bitacora" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."resultados_lecturas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."resultados_publicaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."reto_avances" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."retos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."reuniones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."solicitudes_envios" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."solicitudes_sal" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_aplicaciones" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_bitacora" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_cargos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_cobros" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_compras" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_encargos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_gastos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_pagos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_parches" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."tesoreria_piezas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."turnos" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."turnos_orden" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."unidades_revisadas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."usuarios_contacto" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "privado"."usuarios_salud" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "public"."asistencias" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."asistencias" TO "authenticated";

REVOKE ALL ON TABLE "public"."ciclos" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."ciclos" TO "authenticated";

REVOKE ALL ON TABLE "public"."clases" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."clases" TO "authenticated";

REVOKE ALL ON TABLE "public"."conquistador_especialidades" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."conquistador_especialidades" TO "authenticated";

REVOKE ALL ON TABLE "public"."cuotas" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON TABLE "public"."especialidades" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."especialidades" TO "authenticated";

REVOKE ALL ON TABLE "public"."solicitudes_ingreso" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."solicitudes_ingreso" TO "authenticated";

REVOKE ALL ON TABLE "public"."unidades" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."unidades" TO "authenticated";

REVOKE ALL ON TABLE "public"."usuarios" FROM PUBLIC,anon,authenticated;

GRANT SELECT ON TABLE "public"."usuarios" TO "authenticated";

REVOKE ALL ON TABLE "privado"."convocados_asistencia" FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."acceso_expediente"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."actividad_cobro"(p_actividad uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."actividad_fecha_fin"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."alumnos_clase"(p_clase uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."asignar_periodo_hoja"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."asistencia_publicada"(p_usuario uuid, p_ciclo uuid, p_fecha date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."asistencia_publicada"(p_usuario uuid, p_ciclo uuid, p_fecha date) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."avisar"(p_clave text, p_tipo text, p_titulo text, p_texto text, p_ruta text, p_referencia uuid, p_caduca timestamp with time zone, p_usuarios uuid[], p_espera interval, p_campana boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_al_cambiar_reunion"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_al_crear_reto"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_al_dejar_tarea"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_al_publicar"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_al_solicitar"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_convocados"(p_tipo text, p_unidad uuid, p_clase uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_fecha"(p date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_momento"(p_fecha date, p_hora time without time zone) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_preparar"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."avisos_tomar_056"(p_llave uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."bloquear_alta_reuniones"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."calendario_liberar_cobro"(p_periodo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."capitan_cobrar"(p_operacion uuid, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_asistencia"(p_reunion uuid, p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_auto"(p_reunion uuid, p_usuario uuid, p_fuente text, p_justificados boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_base_025"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_cierre_025"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_detalle"(p_ciclo uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_detalle_abierto"(p_ciclo uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_estadisticas"(p_ciclo uuid, p_desde date, p_hasta date, p_admin boolean, p_consejeros boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_filas"(p_ciclo uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_guardar_019"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_guardar_020"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_guardar_025"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_integrada_025"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_lectura_025"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_panel_019"(p_reunion uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_panel_020"(p_reunion uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_presencial"(p_reunion uuid, p_usuario uuid, p_rol text, p_criterio jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_proteger_fecha"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_ranking"(p_ciclo uuid, p_desde date, p_hasta date, p_admin boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_resumen_anual"(p_ciclo uuid, p_anio integer) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_reuniones_visibles"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_vista_025"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."competencia_vista_036"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."conexion_solicitud"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."crear_meses_ciclo"(p_ciclo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuenta_estado"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuota_aplicar"(p_usuario uuid, p_ciclo uuid, p_periodos uuid[], p_ingreso uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuota_pendiente"(p_periodo uuid, p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuota_version"(p_usuario uuid, p_ciclo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuota_visible"(p_usuario uuid, p_ciclo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuotas_panel_019"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuotas_resumen_019"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."cuotas_reunion_025"(p_reunion uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."dirige_clase"(p_clase uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."editar_unidad"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."editar_unidad"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."enlace_valido"(p_enlace text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."es_administrador"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."es_directiva"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."es_directiva"() TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."exigir_administrador"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."exigir_periodo_abierto"(p_reunion uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."falta_administrador"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."ficha_completa"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."ficha_normalizar"(p jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."ficha_respondida"(f jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."filtrar_convocatoria_ciclo"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."foto_visible"(p_path text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."foto_visible"(p_path text) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."ganadores_periodo"(p_ranking jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."historial_opciones"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."impedir_cuenta_bloqueada"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."incorporar_alta_reuniones"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."incorporar_integrante_pendientes"(p_usuario uuid, p_desde date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."incrementar_version_perfil"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."instruye_curso"(p_curso uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."limitar_solicitudes"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."marcar_avance"(p_curso uuid, p_completos uuid[]) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."mi_clase"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."mi_id"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."mi_id"() TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."nombre_de"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."organizacion_guardar_025"(p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."organizacion_guardar_036"(p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."organizacion_panel_025"(p_ciclo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."otorgar_especialidad"(p_especialidad uuid, p_usuarios uuid[], p_fecha date, p_instructor text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pagina_al_cambiar"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pagina_anotar"(p_accion text, p_afectado uuid, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pagina_integrante"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pagina_uso"(p_auth uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pagos_vigentes"(p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."palabras_nombre"(p_texto text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."participa_ciclo"(p_usuario uuid, p_ciclo uuid, p_fecha date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."pase_publicado"(p_reunion uuid, p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."pase_publicado"(p_reunion uuid, p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."proteger_anio_cerrado"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."proteger_directiva"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."publicar_reunion"(p_id uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."puede_ver_asistencia"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."puede_ver_asistencia"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."puede_ver_personales"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."registrar_publicacion_resultados"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."resolver_solicitud_base_035"(p_solicitud uuid, p_accion text, p_nombres text, p_apellido text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reto_filas"(p_reto uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reto_ganadores"(p_reto uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reto_reuniones"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reto_unidad_consejero"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reunion_integrada_guardar_025"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."reuniones_unidad_visibles"(p_puntajes boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."revisar_solicitud_ficha"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."revisar_telefonos"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."sin_cuotas"(p jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."sincronizar_inscripcion"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."solicitud_copiar"(p_solicitud uuid, p_usuario uuid, p_solo_vacios boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."telefono_comparable"(p_texto text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."telefono_mexico"(p_texto text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_escribir"(p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_fecha_valida"(p_fecha date, p_anio integer) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_inscrito"(p_usuario uuid, p_ciclo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_pagado_cobro"(p_cobro uuid, p_usuario uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_pagado_encargo"(p_encargo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."tesoreria_total_encargo"(p_encargo uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."turno_agregar"(p_ciclo uuid, p_reunion uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."turno_pasado"(p_reunion uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."turnos_al_cambiar"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."turnos_repartir"(p_rehacer boolean) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."validar_cierre"(p_clase uuid, p_usuarios uuid[]) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."validar_fecha_inscripciones"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."validar_inscripcion"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."validar_periodo_026"() FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."ve_material"(p_especialidad uuid, p_audiencia text) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "privado"."ver_convocado"(p_reunion uuid, p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "privado"."ver_convocado"(p_reunion uuid, p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "privado"."vincular_cuenta"(p_id_usuario uuid, p_auth_id uuid) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "public"."admin_aceptar_solicitud"(p_solicitud uuid, p_nombres text, p_apellido text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_aceptar_solicitud"(p_solicitud uuid, p_nombres text, p_apellido text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_contacto_directiva"(p_usuario uuid, p_cargo text, p_telefono text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_contacto_directiva"(p_usuario uuid, p_cargo text, p_telefono text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_curso"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_curso"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_cursos_por_confirmar"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_cursos_por_confirmar"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_decidir_cuenta"(p_usuario uuid, p_aprobar boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_decidir_cuenta"(p_usuario uuid, p_aprobar boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_directiva_publica"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_directiva_publica"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_especialidad"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_especialidad"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_estado_integrante"(p_id_usuario uuid, p_version bigint, p_activo boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_estado_integrante"(p_id_usuario uuid, p_version bigint, p_activo boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_fichas_pendientes"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_fichas_pendientes"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_guardar_integrante"(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_guardar_integrante"(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_guardar_perfil"(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_guardar_perfil"(p_id_usuario uuid, p_version bigint, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_hoja_salud"(p_usuarios uuid[], p_actividad uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_hoja_salud"(p_usuarios uuid[], p_actividad uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_ligar_solicitud"(p_solicitud uuid, p_usuario uuid, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_ligar_solicitud"(p_solicitud uuid, p_usuario uuid, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_material"(p_id uuid, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_material"(p_id uuid, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_ordenar_directiva"(p_ids uuid[]) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_ordenar_directiva"(p_ids uuid[]) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_otorgar_especialidad"(p_especialidad uuid, p_usuarios uuid[], p_fecha date, p_instructor text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_otorgar_especialidad"(p_especialidad uuid, p_usuarios uuid[], p_fecha date, p_instructor text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_perfiles_solicitud"(p_solicitud uuid, p_buscar text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_perfiles_solicitud"(p_solicitud uuid, p_buscar text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_personales"(p_usuario uuid, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_personales"(p_usuario uuid, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_publicar_directivo"(p_usuario uuid, p_cargo text, p_telefono text, p_foto text, p_visible boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_publicar_directivo"(p_usuario uuid, p_cargo text, p_telefono text, p_foto text, p_visible boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_quitar_especialidad"(p_especialidad uuid, p_usuario uuid, p_motivo text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_quitar_especialidad"(p_especialidad uuid, p_usuario uuid, p_motivo text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_quitar_material"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_quitar_material"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_registrar_integrante"(p_id_usuario uuid, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text, p_fecha_nacimiento date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_registrar_integrante"(p_id_usuario uuid, p_nombres text, p_apellido text, p_rol text, p_id_unidad uuid, p_id_clase uuid, p_url_foto text, p_foto_path text, p_fecha_nacimiento date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_resolver_curso"(p_id uuid, p_version bigint, p_accion text, p_completos uuid[], p_fecha date, p_nota text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_resolver_curso"(p_id uuid, p_version bigint, p_accion text, p_completos uuid[], p_fecha date, p_nota text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_resolver_solicitud"(p_solicitud uuid, p_accion text, p_nombres text, p_apellido text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_resolver_solicitud"(p_solicitud uuid, p_accion text, p_nombres text, p_apellido text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_salud"(p_usuario uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_salud"(p_usuario uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."admin_sin_nacimiento"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."admin_sin_nacimiento"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."asistencia_operar"(p_operacion uuid, p_epoca uuid, p_id uuid, p_version bigint, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."asistencia_operar"(p_operacion uuid, p_epoca uuid, p_id uuid, p_version bigint, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."asistencia_resumen"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."asistencia_resumen"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."asistencias_bitacora"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."asistencias_bitacora"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."asistencias_contexto"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."asistencias_contexto"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_activar"(p_direccion text, p_p256dh text, p_auth text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_activar"(p_direccion text, p_p256dh text, p_auth text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_desactivar"(p_direccion text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_desactivar"(p_direccion text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_elegir"(p_apagados text[]) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_elegir"(p_apagados text[]) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_leer"(p_ids uuid[]) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_leer"(p_ids uuid[]) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_llaves"(p_llave uuid, p_publica text, p_privada jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_llaves"(p_llave uuid, p_publica text, p_privada jsonb) TO "service_role";

REVOKE ALL ON FUNCTION "public"."avisos_panel"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_panel"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."avisos_resultado"(p_llave uuid, p_resultados jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_resultado"(p_llave uuid, p_resultados jsonb) TO "service_role";

REVOKE ALL ON FUNCTION "public"."avisos_tomar"(p_llave uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."avisos_tomar"(p_llave uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."calendario_cancelar"(p_id uuid, p_version bigint, p_motivo text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."calendario_cancelar"(p_id uuid, p_version bigint, p_motivo text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."calendario_eliminar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."calendario_eliminar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."calendario_guardar"(p_id uuid, p_version bigint, p_fecha date, p_hora time without time zone, p_nombre text, p_cobra boolean, p_tipo text, p_fecha_fin date, p_unidad uuid, p_clase uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."calendario_guardar"(p_id uuid, p_version bigint, p_fecha date, p_hora time without time zone, p_nombre text, p_cobra boolean, p_tipo text, p_fecha_fin date, p_unidad uuid, p_clase uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."calendario_listar"(p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."calendario_listar"(p_desde date, p_hasta date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cierres_pendientes"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cierres_pendientes"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_cierre"(p_clase uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_cierre"(p_clase uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_cierre_proponer"(p_clase uuid, p_version bigint, p_usuarios uuid[], p_nota text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_cierre_proponer"(p_clase uuid, p_version bigint, p_usuarios uuid[], p_nota text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_cierre_resolver"(p_clase uuid, p_version bigint, p_accion text, p_usuarios uuid[], p_fecha date, p_nota text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_cierre_resolver"(p_clase uuid, p_version bigint, p_accion text, p_usuarios uuid[], p_fecha date, p_nota text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_tarea_enviar"(p_id uuid, p_enlace text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_tarea_enviar"(p_id uuid, p_enlace text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_tarea_guardar"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_tarea_guardar"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_tarea_quitar"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_tarea_quitar"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_tarea_revisar"(p_id uuid, p_usuarios uuid[], p_estado text, p_nota text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_tarea_revisar"(p_id uuid, p_usuarios uuid[], p_estado text, p_nota text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_tareas"(p_clase uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_tareas"(p_clase uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clase_terminada_quitar"(p_usuario uuid, p_clase uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clase_terminada_quitar"(p_usuario uuid, p_clase uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clases_cuadernillo"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clases_cuadernillo"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."clases_terminadas"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."clases_terminadas"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cobro_resolver"(p_id uuid, p_accion text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cobro_resolver"(p_id uuid, p_accion text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cobros_por_revisar"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cobros_por_revisar"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."colores_integrantes"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."colores_integrantes"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_guardar"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_guardar"(p_operacion uuid, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_panel"(p_reunion uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_panel"(p_reunion uuid, p_desde date, p_hasta date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_perfil"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_perfil"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_publicacion"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_publicacion"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_unidad"(p_unidad uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_unidad"(p_unidad uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."competencia_vista"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."competencia_vista"(p_reunion uuid, p_desde date, p_hasta date, p_seccion text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_agregar"(p_clase uuid, p_seccion text, p_requisitos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_agregar"(p_clase uuid, p_seccion text, p_requisitos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_avance"(p_clase uuid, p_fecha date, p_marcar jsonb, p_quitar jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_avance"(p_clase uuid, p_fecha date, p_marcar jsonb, p_quitar jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_clase"(p_clase uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_clase"(p_clase uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_editar"(p_id uuid, p_version bigint, p_seccion text, p_texto text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_editar"(p_id uuid, p_version bigint, p_seccion text, p_texto text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_ordenar"(p_clase uuid, p_ids uuid[]) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_ordenar"(p_clase uuid, p_ids uuid[]) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_perfil"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_perfil"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuadernillo_quitar"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuadernillo_quitar"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuenta_activada"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuenta_activada"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuenta_invitacion_preparar"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuenta_invitacion_preparar"(p_usuario uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."cuenta_invitacion_vincular"(p_usuario uuid, p_auth uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuenta_invitacion_vincular"(p_usuario uuid, p_auth uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."cuenta_situacion"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuenta_situacion"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuotas_operar"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuotas_operar"(p_operacion uuid, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuotas_panel"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuotas_panel"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cuotas_resumen"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cuotas_resumen"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."curso_avance"(p_id uuid, p_version bigint, p_completos uuid[], p_enviar boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."curso_avance"(p_id uuid, p_version bigint, p_completos uuid[], p_enviar boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."cursos_especialidades"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."cursos_especialidades"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."directiva_publicada"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."directiva_publicada"() TO "anon";

GRANT EXECUTE ON FUNCTION "public"."directiva_publicada"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."directorio_completo"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."directorio_completo"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."directorio_integrantes"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."directorio_integrantes"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."directorio_portal"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."directorio_portal"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."es_foto_directiva_publica"(p_path text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."es_foto_directiva_publica"(p_path text) TO "anon";

GRANT EXECUTE ON FUNCTION "public"."es_foto_directiva_publica"(p_path text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."especialidad_detalle"(p_especialidad uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."especialidad_detalle"(p_especialidad uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."especialidades_catalogo"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."especialidades_catalogo"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."especialidades_en_curso"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."especialidades_en_curso"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."especialidades_visibles"(p_id_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."especialidades_visibles"(p_id_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."estado_ciclo"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."estado_ciclo"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."guardar_asistencias"(p_fecha date, p_cambios jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "public"."historial_matriz"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."historial_matriz"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."historial_matriz_turnos"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."historial_matriz_turnos"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."integrantes_asistencias"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."integrantes_asistencias"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."materiales_especialidades"(p_especialidad uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."materiales_especialidades"(p_especialidad uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."mi_perfil"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."mi_perfil"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."mi_turno"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."mi_turno"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."mis_tareas"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."mis_tareas"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."organizacion_guardar"(p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."organizacion_guardar"(p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."organizacion_guardar_023"(p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "public"."organizacion_panel"(p_ciclo uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."organizacion_panel"(p_ciclo uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_bloquear"(p_id uuid, p_bloquear boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_bloquear"(p_id uuid, p_bloquear boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_cerrar_sesiones"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_cerrar_sesiones"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_cuentas"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_cuentas"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_directiva"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_directiva"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_estado"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_estado"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_historial"(p_grupo text, p_antes timestamp with time zone) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_historial"(p_grupo text, p_antes timestamp with time zone) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_nombrar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_nombrar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_permiso"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_permiso"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_quitar_cargo"(p_id uuid, p_version bigint, p_rol text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_quitar_cargo"(p_id uuid, p_version bigint, p_rol text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."pagina_respaldo"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."pagina_respaldo"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."perfil_personales"(p_usuario uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."perfil_personales"(p_usuario uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."periodo_administrar"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."periodo_administrar"(p_operacion uuid, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."periodo_previsualizar"(p_periodo uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."periodo_previsualizar"(p_periodo uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."periodos_ciclo"(p_ciclo uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."periodos_ciclo"(p_ciclo uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."periodos_resultado"(p_periodo uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."periodos_resultado"(p_periodo uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."presentacion_integrantes"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."presentacion_integrantes"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."resultados_detalle"(p_publicacion uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."resultados_detalle"(p_publicacion uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."resultados_marcar"(p_publicacion uuid, p_tipo text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."resultados_marcar"(p_publicacion uuid, p_tipo text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."resultados_notificaciones"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."resultados_notificaciones"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_anotar"(p_operacion uuid, p_reto uuid, p_fecha date, p_avances jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_anotar"(p_operacion uuid, p_reto uuid, p_fecha date, p_avances jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_eliminar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_eliminar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_guardar"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_guardar"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_movimientos"(p_reto uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_movimientos"(p_reto uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_quitar_avance"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_quitar_avance"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_reabrir"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_reabrir"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reto_terminar"(p_id uuid, p_version bigint, p_ganadores uuid[], p_reunion uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reto_terminar"(p_id uuid, p_version bigint, p_ganadores uuid[], p_reunion uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."retos_listar"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."retos_listar"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_accion"(p_id uuid, p_version bigint, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_accion"(p_id uuid, p_version bigint, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_crear"(p_fecha date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_crear"(p_fecha date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_crear_turno"(p_fecha date, p_nombre text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_crear_turno"(p_fecha date, p_nombre text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_integrada_guardar"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_integrada_guardar"(p_operacion uuid, p_accion text, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_integrada_guardar_022"(p_operacion uuid, p_accion text, p_datos jsonb) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "public"."reunion_integrada_panel"(p_reunion uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_integrada_panel"(p_reunion uuid, p_desde date, p_hasta date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reunion_integrada_panel_022"(p_reunion uuid, p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

REVOKE ALL ON FUNCTION "public"."reunion_panel"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reunion_panel"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reuniones_listar"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reuniones_listar"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."reuniones_listar_turnos"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."reuniones_listar_turnos"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_beca"(p_cobro uuid, p_version bigint, p_usuario uuid, p_importe integer, p_motivo text) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_beca"(p_cobro uuid, p_version bigint, p_usuario uuid, p_importe integer, p_motivo text) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_cobro_eliminar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_cobro_eliminar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_cobro_guardar"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_cobro_guardar"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_compra_deshacer"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_compra_deshacer"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_comprar"(p_id uuid, p_fecha date, p_importe integer, p_encargos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_comprar"(p_id uuid, p_fecha date, p_importe integer, p_encargos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_encargo_eliminar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_encargo_eliminar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_encargo_guardar"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_encargo_guardar"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_entregar"(p_id uuid, p_version bigint, p_entregado boolean) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_entregar"(p_id uuid, p_version bigint, p_entregado boolean) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_gasto_eliminar"(p_id uuid, p_version bigint) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_gasto_eliminar"(p_id uuid, p_version bigint) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_gasto_guardar"(p_id uuid, p_version bigint, p_datos jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_gasto_guardar"(p_id uuid, p_version bigint, p_datos jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_pago"(p_id uuid, p_datos jsonb, p_corrige uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_pago"(p_id uuid, p_datos jsonb, p_corrige uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_pago_anular"(p_id uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_pago_anular"(p_id uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_panel"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_panel"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."tesoreria_parches_guardar"(p_parches jsonb) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."tesoreria_parches_guardar"(p_parches jsonb) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."turnos_agenda"(p_desde date, p_hasta date) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."turnos_agenda"(p_desde date, p_hasta date) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."turnos_intercambiar"(p_reunion uuid, p_de uuid, p_unidad uuid, p_otra uuid) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."turnos_intercambiar"(p_reunion uuid, p_de uuid, p_unidad uuid, p_otra uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "public"."turnos_listar"() FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."turnos_listar"() TO "authenticated";

REVOKE ALL ON FUNCTION "public"."turnos_ordenar"(p_ids uuid[]) FROM PUBLIC,anon,authenticated;

GRANT EXECUTE ON FUNCTION "public"."turnos_ordenar"(p_ids uuid[]) TO "authenticated";

GRANT INSERT ("bautizado") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("bautizado") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("clase") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("clase") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("correo") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("correo") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("domicilio_calle") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("domicilio_calle") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("domicilio_ciudad") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("domicilio_ciudad") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("domicilio_cp") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("domicilio_cp") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("domicilio_estado") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("domicilio_estado") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("edad") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("edad") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("fecha_nacimiento") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("fecha_nacimiento") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("ficha") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("ficha") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("iglesia") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("iglesia") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("mensaje") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("mensaje") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("nombre_menor") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("nombre_menor") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("nombre_tutor") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("nombre_tutor") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("parentesco") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("parentesco") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("privacidad_aceptada") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("privacidad_aceptada") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("privacidad_version") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("privacidad_version") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("sitio_web") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("sitio_web") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("telefono") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("telefono") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("telefono_casa") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("telefono_casa") ON "public"."solicitudes_ingreso" TO "authenticated";

GRANT INSERT ("telefono_personal") ON "public"."solicitudes_ingreso" TO "anon";

GRANT INSERT ("telefono_personal") ON "public"."solicitudes_ingreso" TO "authenticated";

NOTIFY pgrst, 'reload schema';
COMMIT;
