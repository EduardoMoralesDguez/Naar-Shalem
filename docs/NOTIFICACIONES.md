# Instalar la app y notificaciones (056)

## Quién recibe qué

| Aviso | Se crea | Le llega a |
| --- | --- | --- |
| Mañana hay reunión, práctica o evento | El día anterior, desde las 8:00 | A quienes les toca; en una reunión parcial, solo esa unidad o clase |
| Cambió de fecha o de hora | Al guardar el cambio | A los mismos |
| Reunión, práctica o evento cancelado | Al cancelar; al eliminar, solo si ya se había avisado algo | A los mismos |
| Tu unidad dirige el programa | Hasta 7 días antes | Esa unidad |
| Nueva tarea | Al dejarla | Alumnos de esa clase |
| Resultados publicados y reto nuevo | Al publicar o crear | Todo el club |
| Nueva solicitud de ingreso | Al recibirla | Directiva |

- Quien hace el cambio no recibe el aviso. Solo cuentan integrantes activos con cuenta.
- Los textos se leen con el celular bloqueado y las cuentas son de menores: **nunca** llevan dinero, salud, nombres de personas, títulos de tareas ni el motivo de una cancelación. El nombre de una actividad o de un reto sí aparece: no escribir ahí datos personales.
- Los cambios esperan 5 minutos. Si se corrige o se quita antes, se envía solo lo último, o nada.
- De 21:00 a 8:00 no se envía nada; sale en la mañana si todavía sirve.
- La campana muestra los avisos aunque no se active el permiso. «Elegir avisos» solo decide cuáles llegan al celular. Turnos y resultados conservan su lugar anterior en la campana.
- Lo ya leído en la campana no se envía. Al activar un celular no se mandan avisos viejos.

## Celulares

- **Android:** «Instalar» abre la ventana del sistema. **iPhone:** muestra los tres pasos, porque Apple no permite hacerlo con un botón. Los avisos en iPhone necesitan iOS 16.4 o posterior y la app en la pantalla de inicio.
- En iPhone, la app instalada pide iniciar sesión una vez: no comparte la sesión con Safari.
- Cerrar la tarjeta de Inicio no quita la opción: instalar sigue en el menú y activar, en la campana.
- Cada persona puede tener hasta 5 dispositivos. Al cerrar sesión, el dispositivo deja de recibir los avisos de esa cuenta; al volver a entrar se renueva solo. Si entra otra cuenta, debe activarlos.
- Si el permiso quedó bloqueado, se cambia en los ajustes del celular o del navegador. La página no puede volver a pedirlo.

## Cómo funciona

1. Disparadores de la migración 056 crean el aviso en `privado.avisos` con sus destinatarios. Si fallan, la reunión, la tarea o la solicitud se guarda igual.
2. `pg_cron` llama cada 5 minutos a la Edge Function `enviar-avisos` con una llave que vive en la base (`privado.avisos_servidor`).
3. La función toma lo pendiente (`avisos_tomar`), lo cifra para cada celular y lo entrega a Google, Apple, Microsoft o Mozilla. Ellos no pueden leer el contenido. Reintenta hasta tres veces y borra los dispositivos dados de baja.
4. `frontend/sw.js` muestra la notificación. Al tocarla, abre la pantalla del aviso.

Las claves se crean solas en el primer envío. No borrar `privado.avisos_servidor`: con claves nuevas, cada celular deja de recibir hasta que su dueño vuelva a abrir la app.

## Publicar

En este orden:

1. Ejecutar `database/migrations/056_notificaciones.sql` en el SQL Editor.
2. Desplegar la función. Usa las variables que Supabase ya incluye y `APP_URL`, la misma de las invitaciones:

```bash
npx supabase functions deploy enviar-avisos --no-verify-jwt --use-api --project-ref TU_PROJECT_REF
```

3. Ejecutar `database/admin/programar_avisos.sql` en el SQL Editor. Debe mostrar dos tareas activas.
4. Publicar el frontend.
5. Diez minutos después, entre 8:00 y 21:00, revisar con las consultas del final de `programar_avisos.sql`: `200` y `lista`.

Hasta completar el paso 3 se puede instalar la app, pero no aparece «Activar notificaciones».

**Detener los avisos:** `SELECT cron.unschedule('naar-avisos');`

## Pruebas

`node tests/notificaciones-sql.mjs` (destinatarios, horario, cifrado con el ejemplo oficial RFC 8291 y permisos) y `node tests/notificaciones-ui.mjs` (instalar, campana y el service worker real). No certifican la entrega de Google y Apple ni el programador de Supabase: se comprueban en la sección 24 de [FLUJOS_POR_PROBAR.md](FLUJOS_POR_PROBAR.md).
