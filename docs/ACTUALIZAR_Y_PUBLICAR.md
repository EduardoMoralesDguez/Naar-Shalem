## Aviso único de nueva versión

La portada y el portal comparten el mismo aviso. Solo aparece cuando una versión distinta terminó de descargarse. “Más tarde” lo oculta durante esa visita, también al cambiar de sección o iniciar sesión. Al volver a abrir la página se ofrece de nuevo si sigue pendiente.

El resumen se edita en `frontend/novedades.json`. Para cambios habituales conservar “Corrección de bugs.” y “Mejoras de interfaz.”. Añadir detalles solo para funciones importantes, por ejemplo “Nuevo módulo de especialidades.”. Usar de uno a cuatro textos breves, sin datos de integrantes ni explicaciones internas.

Vercel ya ejecuta `npm run build`: genera el identificador de la versión y añade el resumen al service worker. No requiere SQL ni cambios en Supabase. No editar `frontend/sw.js` a mano. El resumen, los archivos publicados y la lógica del worker intervienen en la versión; repetir el build sin cambios no genera otra actualización.

Actualizar recarga únicamente después de la aceptación. Se comprueban formularios y operaciones en curso; si hay otras pestañas abiertas, se pide cerrarlas. Se conservan sesión, preferencias y movimientos offline: solo se renueva la caché de archivos estáticos. Sin internet se mantiene la versión instalada.

**Primera instalación de este mecanismo:** una versión antigua no contiene el aviso. Después de publicar, abrir la página para descargar la actualización, cerrar todas las pestañas del club (también la app instalada, si se usa) y volver a abrir. No es necesario borrar historial ni almacenamiento. Las versiones posteriores ya mostrarán el aviso.

Prueba real de actualización entre versiones: `node tests/actualizacion-ui.mjs` (Chrome/Edge). Incluye versión actual, posponer, nueva funcionalidad, móvil, varias pestañas, formularios, falta de conexión y conservación de almacenamiento local.

---

> **Actualización 057:** ejecuta `database/migrations/057_pagina.sql` después de 056 y **antes** de publicar el frontend. Agrega la sección «Página». Nada cambia hasta ejecutar `database/admin/nombrar_administrador.sql` con el correo del administrador; desde ahí, solo esa persona y su respaldo nombran directivos y reabren un año. Ver [ADMINISTRADOR.md](ADMINISTRADOR.md).

> **Actualización 056:** ejecuta `database/migrations/056_notificaciones.sql` después de 055, despliega la función `enviar-avisos`, ejecuta `database/admin/programar_avisos.sql` y **después** publica el frontend. Permite instalar la app y recibir avisos en el celular. No cambia datos existentes. Ver [NOTIFICACIONES.md](NOTIFICACIONES.md).

> **Actualización 055:** ejecuta `database/migrations/055_tesoreria.sql` después de 054 y **antes** de publicar el frontend. Agrega Tesorería y deja de mostrar las cuotas a integrantes y consejeros. No cambia pagos ni cuotas existentes. Ver [TESORERIA.md](TESORERIA.md).

> **Actualización 054:** ejecuta `database/migrations/054_retos.sql` después de 053 y **antes** de publicar el frontend. Agrega los retos; no cambia puntos existentes. Ver [RETOS.md](RETOS.md).

> **Actualización 053:** ejecuta `database/migrations/053_hoja_salud.sql` después de 052 y **antes** de publicar el frontend. Permite a Directiva generar la hoja de salud para campamentos. No cambia ninguna ficha. Ver [DATOS_Y_CUENTAS.md](DATOS_Y_CUENTAS.md).

> **Actualización 052:** ejecuta `database/migrations/052_turnos_programa.sql` después de 051 y **antes** de publicar el frontend. Al aplicarla, las reuniones regulares de hoy en adelante reciben su unidad, en orden alfabético; el orden se cambia en Calendario → Turnos. Ver [TURNOS.md](TURNOS.md).

> **Actualización 051:** ejecuta `database/migrations/051_telefono_directiva_perfil.sql` después de 050 y **antes** de publicar el frontend. El contacto público de cada directivo propone el teléfono de su perfil. No publica ningún número por sí sola. Ver [PORTADA_PUBLICA.md](PORTADA_PUBLICA.md).

> **Actualización 050:** ejecuta `database/migrations/050_orden_directiva.sql` después de 049 y **antes** de publicar el frontend. Permite elegir el orden de la Directiva en la página pública; mientras nadie lo cambie, sigue el orden anterior. Ver [PORTADA_PUBLICA.md](PORTADA_PUBLICA.md).

> **Actualización 049:** ejecuta `database/migrations/049_telefonos_mexico.sql` después de 048 y **antes** de publicar el frontend. Los teléfonos se guardan con 10 dígitos, como `921 123 45 67`. No modifica los números existentes: uno anterior de otra longitud se conserva mientras nadie lo cambie. Ver [DATOS_Y_CUENTAS.md](DATOS_Y_CUENTAS.md).

> **Actualización 046–048:** ejecuta, en orden, `046_cuadernillos.sql`, `047_tareas_clase.sql` y `048_cierre_clase.sql` **antes** de publicar el frontend. Ver [CLASES.md](CLASES.md).

> **Actualización 042–045:** ejecuta, en orden y **antes** de publicar el frontend, `042_especialidades.sql`, `043_cursos_especialidades.sql`, `044_biblioteca.sql` y `045_biblioteca_enlaces.sql`. Ver [ESPECIALIDADES.md](ESPECIALIDADES.md).

> **Actualización 041:** ejecuta `database/migrations/041_ficha_salud.sql` después de 040 y **antes** de publicar el frontend. Agrega la ficha de salud, el acceso de consejeros y la versión 2026-12-14 del aviso de privacidad. Si se publica antes, se rechazan las solicitudes de ingreso. Ver [DATOS_Y_CUENTAS.md](DATOS_Y_CUENTAS.md).

> **Actualización 040:** ejecuta `database/migrations/040_limite_solicitudes.sql` después de 039. Limita los envíos del formulario público. Es compatible con la página anterior y no modifica solicitudes existentes. Ver [PORTADA_PUBLICA.md](PORTADA_PUBLICA.md).

> **Actualización 039:** ejecuta `database/migrations/039_ligar_solicitud_a_perfil.sql` después de 038 y **antes** de publicar el frontend. Permite ligar una solicitud al perfil que ya existe. No modifica perfiles ni solicitudes anteriores. Ver [DATOS_Y_CUENTAS.md](DATOS_Y_CUENTAS.md).

> **Actualización 038:** ejecuta `database/migrations/038_cobros_capitan_sin_conexion.sql` después de 037 y **antes** de publicar el frontend. Permite al capitán cobrar sin lista de asistencia y sin señal, hasta tres días después de la reunión, y agrega la revisión de cobros en Administración → Cuotas. No modifica pagos existentes.

> **Actualización 037:** ejecuta `database/migrations/037_ciclo_y_competencia_por_periodo.sql` después de 036 y **antes** de publicar el frontend. Agrega el aviso de ciclo, los periodos mensuales y la competencia por periodo. No modifica puntajes ni periodos existentes.

> **Corrección 036:** si crear un ciclo muestra `UPDATE requires a WHERE clause`, ejecuta `database/migrations/036_ciclos_actualizaciones_acotadas.sql` después de 035 y vuelve a intentar. No repitas el reinicio ni desactives protecciones.

> Actualización vigente: **035 — datos personales y cuentas**. Sigue [DATOS_Y_CUENTAS.md](DATOS_Y_CUENTAS.md). El reinicio es opcional y separado. Las instrucciones anteriores se conservan abajo como referencia.

> Actualización 032: directorio automático de cuentas Directiva, fotos de perfil y aceptación de privacidad. Aplicar después de 031.

> Nueva portada: aplicar 031 después de 030. Ver [PORTADA_PUBLICA.md](PORTADA_PUBLICA.md) para permisos, contenido y pruebas.

# Actualizar Supabase y publicar en Vercel

> **Actualización vigente: 030 — periodos y ciclos.** Sigue primero [la guía de periodos e inscripciones](PERIODOS_E_INSCRIPCIONES.md). El frontend actual requiere 026. Las instrucciones de 025 que siguen se conservan como referencia histórica; aplica las migraciones faltantes en orden, incluidas 026, 027, 028, 029 y 030, antes de publicar. El instalador `supabase/schema.sql` ahora consolida 001–030 y se usa únicamente en bases nuevas.

Actualización del 11 de noviembre de 2026. Los cambios están preparados en el repositorio; esta tarea no ejecutó SQL contra tu Supabase ni publicó en Vercel.

## 1. Revisar qué tiene tu base actual

Entra en tu proyecto de Supabase → SQL Editor → nueva consulta. Ejecuta:

```sql
SELECT version
FROM privado.migraciones
ORDER BY version;
```

- Si ya aparece `024_capitanes_fotos`, aplica únicamente `database/migrations/025_lecturas_por_vista.sql`.
- Si la última es `023_captura_capitan`, aplica primero `024_capitanes_fotos.sql` y después `025_lecturas_por_vista.sql`.
- Si faltan versiones anteriores, aplica únicamente las faltantes en orden numérico. Comprueba toda la lista, no solo el número mayor.
- Si la tabla no existe, no ejecutes el instalador encima de tus datos: primero hay que identificar qué esquema tiene esa base. Conserva el resultado/error para revisar el estado.
- Si aparece `025_lecturas_por_vista`, esta actualización ya está registrada.

No necesitas compartir contraseñas, claves secretas ni credenciales PostgreSQL para hacer esta comprobación.

## 2. Aplicar la actualización

1. Antes de actualizar, conserva un respaldo de la base que contiene tus datos y pide a quienes estén capturando que sincronicen sus pendientes.
2. Abre `database/migrations/025_lecturas_por_vista.sql` en este repositorio.
3. Copia el archivo completo en una consulta nueva del SQL Editor del proyecto correcto y ejecútalo. Si estás en 023, ejecuta primero 024 según el paso anterior.
4. Verifica que termine sin errores y repite la consulta del paso 1: debe aparecer `025_lecturas_por_vista`.
5. Después publica el frontend nuevo. La base conserva las RPC anteriores, por lo que el frontend viejo puede seguir funcionando mientras se completa el despliegue.

025 añade lecturas optimizadas y conserva las funciones anteriores. No borra miembros, pagos, asistencias ni puntajes. El frontend nuevo requiere 025; desplegarlo antes produciría errores de RPC inexistente. No hace falta ejecutar `supabase/schema.sql` para actualizar tu base actual.

## 3. Revisar la conexión

Comprueba `frontend/js/config.js`: `SUPABASE_URL` debe ser la URL de tu proyecto y `SUPABASE_PUBLIC_KEY` su clave publicable/anon. Si ya funciona con tu base, conserva esos valores. No pongas `service_role` ni claves secretas en ese archivo.

Este frontend usa un archivo de configuración estático. Crear variables en el panel de Vercel no cambia ese archivo: el build no las sustituye automáticamente.

## 4. Publicar

1. Sube estos cambios a la rama del repositorio que quieras probar.
2. En Vercel, importa ese repositorio (o abre el proyecto existente).
3. Mantén **Root Directory en la raíz del repositorio**, no en `frontend`.
4. Usa **Framework Preset: Other**. El `vercel.json` incluido define instalación `npm ci`, build `npm run build` y salida `frontend`. Retira overrides del panel que contradigan esos valores.
5. Despliega y abre la URL HTTPS resultante.
6. En Supabase → Authentication → URL Configuration, configura **Site URL** con el dominio final y añade las URLs de redirección que uses para autenticación. Para pruebas, autoriza las URLs de preview necesarias. Esto importa especialmente para los enlaces enviados por correo; no añade por sí mismo una pantalla de recuperación de contraseña.
7. En una PWA ya instalada, cierra todas sus ventanas y vuelve a abrir con conexión para permitir la actualización del service worker. Si todavía muestra una versión anterior, espera a que descargue la actualización y vuelve a cerrar/abrir. No borres los datos del sitio si hay capturas pendientes.

Documentación oficial: [configuración de Vercel](https://vercel.com/docs/project-configuration/vercel-json) y [URLs de Supabase Auth](https://supabase.com/docs/guides/auth/redirect-urls).

## 5. Comprobar antes de usar con el club

1. Inicia sesión como directiva y abre una reunión de prueba.
2. Revisa asistentes, cuotas y puntajes; guarda una unidad y comprueba el resultado.
3. Abre otra cuenta de capitán/conquistador y confirma que solo tiene las acciones y datos autorizados.
4. Con conexión, abre cada reunión que necesitarás sin internet y espera a que termine de cargar. Ahora se prepara la reunión consultada, no todas las del año.
5. Desconecta el teléfono, guarda una captura de prueba, recupera conexión con la app abierta y comprueba que se sincroniza una sola vez. Usa datos de prueba para esta comprobación.
6. Prueba Clasificación, Criterios, Cortes, Estadísticas e Historial financiero. Estas vistas se consultan cuando las abres.
7. Verifica el funcionamiento en los teléfonos reales que usará el club. Las pruebas locales no certifican Safari/iOS ni la latencia de tu Supabase alojado.

## Qué hacer con las migraciones y otros scripts

| Archivo/carpeta | Uso | ¿Se ejecuta para esta actualización? |
| --- | --- | --- |
| `database/migrations/001…024` | Historial de cambios, actualización de bases antiguas y pruebas de regresión. | Solo las que falten en tu base. No volver a ejecutar todas. |
| `database/migrations/025_lecturas_por_vista.sql` | Esta optimización. | Sí, si ya tienes 001–024 y no aparece 025. |
| `supabase/schema.sql` | Instalador consolidado de 001–025 para una base nueva y vacía. | No, tu base ya existe. |
| `database/schema.sql` | Esquema inicial histórico usado para reconstrucción y pruebas. | No en tu base existente. |
| `database/admin/` | Operaciones manuales: vincular cuentas o limpiar datos. | No como parte del despliegue. Los scripts de limpieza borran información. |
| `scripts/build-sw.mjs` | Genera el cache de recursos de la PWA. | Vercel lo ejecuta con `npm run build`. |
| `scripts/consolidar-schema.mjs` | Regenera el instalador nuevo en una base local temporal. | Solo desarrollo, después de cambiar migraciones. |
| `tests/` y `scripts/verificar-proyecto.mjs` | Validan lógica, permisos, interfaz y archivos. | Desarrollo/CI, no durante el uso del sitio. |

Conserva las migraciones en Git: las pruebas y el generador del esquema consolidado dependen de ellas. No consumen consultas ni ralentizan tu app por estar en el repositorio. Vercel publica únicamente `frontend`, por lo que SQL, pruebas y scripts administrativos no se sirven como archivos de la web.

## Optimizaciones entregadas y evidencia

- Competencia sincroniza operaciones pendientes sin volver a descargar todas las reuniones. Una prueba con **81 reuniones** confirma **dos lecturas de Competencia al abrir captura**: listado y detalle seleccionado. Esta cifra no cuenta las consultas de otros servicios.
- La RPC nueva calcula las estadísticas, clasificación, historial y bitácora solo cuando corresponde a la vista solicitada. La captura de directiva incluye únicamente los cargos y versiones de la reunión en lugar de todo el historial financiero. Las RPC antiguas siguen disponibles para clientes previos.
- El JSON de captura pasó de aproximadamente **10,6 KB a 5,0 KB** en el fixture SQL local. No es una medición de latencia ni de transferencia comprimida de producción.
- Directorio, presentación y colores se obtienen en una RPC paginada; antes eran tres. Se conserva la lectura hasta página vacía para respetar límites del servidor. Hay caché de 30 segundos en memoria, invalidada al cambiar sesión o guardar miembros/organización.
- La sesión muestra la aplicación sin esperar a descargar/fotofirmar el directorio. Los módulos grandes y su DOM/CSS se inicializan al abrirlos.
- Logo visible: **673 699 → 20 560 bytes**. Portada: **253 604 → 176 776 bytes**. Insignias reducidas conservando sus rutas; imágenes de perfiles e insignias usan carga diferida. El original del logo y la portada se conservan, pero no son los usados por el login nuevo.
- Iconos PWA con tamaños 192 y 512; el cache ya no precarga el logo original de 674 KB. El hash del service worker es reproducible entre Windows/Linux.
- Configuración de Vercel versionada; JS/CSS sin nombres versionados revalidan su caché HTTP para evitar mezclar versiones.

Validación: `npm test` (17 suites), `npm run test:ui` (Calendario, Organización y Competencia), `npm run build` y `npm run check`. Las suites de interfaz funcionan con Chrome/Edge/Chromium en Windows o Linux; se puede indicar otro ejecutable mediante `CHROMIUM_PATH`.

No se ha medido el proyecto alojado. El historial financiero completo y las consultas de reportes amplios todavía pueden crecer con los datos: medir planes de ejecución y tiempos reales será el criterio para paginarlos o añadir índices, sin recortar registros visibles arbitrariamente. Push, cuadernillos y otros requisitos pendientes siguen siendo desarrollo funcional separado de esta optimización.
