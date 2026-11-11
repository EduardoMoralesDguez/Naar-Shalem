# Evaluación previa a Vercel

Fecha: 11 de noviembre de 2026. Alcance: requisitos proporcionados, código del checkout, pruebas locales y documentación oficial de Vercel/Supabase. No se accedió a la base alojada, a un despliegue ni a cuentas de usuarios. Los tamaños son bytes de archivos, no transferencia comprimida. Los riesgos de rendimiento identificados no equivalen a mediciones de latencia en producción.

## Dictamen

La arquitectura estática HTML/CSS/JavaScript + Supabase es compatible con Vercel. No hace falta migrar a un framework para publicarla. Hay una base funcional con controles de permisos, ciclos, operaciones transaccionales y pruebas; el principal problema observado es la cantidad y amplitud del trabajo solicitado al servidor al entrar en Competencia y sincronizar.

Se recomienda un despliegue de pruebas antes de abrir el uso operativo. El producto todavía no cubre todos los requisitos originales, especialmente el módulo académico y la comunicación.

## Hallazgos priorizados

### 1. Alta: Competencia bloquea la apertura mientras prepara todo el historial

Evidencia: `frontend/js/modules/competencia.js:34` espera `actualizarCompetenciaCompleta()` antes de cargar la vista. `frontend/js/services/competencia-local.js:28` prepara asistencias y cuotas, descarga el panel y recorre `panel.reuniones` solicitando cada detalle secuencialmente. También se invoca después de guardar capturas con conexión.

Consecuencia: el número de solicitudes y el tiempo de espera crecen con las reuniones. La preparación de asistencias también descarga detalles, aunque los agrupa de cuatro en cuatro. Una vez terminada la preparación, la carga online puede consultar nuevamente el panel.

Recomendación: separar sincronización de escrituras pendientes de precarga offline; mostrar primero la reunión seleccionada; actualizar por versión solamente las reuniones cambiadas y ofrecer preparación offline acotada. Conservar UUID de operaciones, validaciones de versión, orden de pagos y protección de capturas pendientes. No resolverlo simplemente lanzando todo en paralelo.

### 2. Alta: cada detalle de reunión lleva cálculos y conjuntos globales

Evidencia: `supabase/schema.sql:697` construye estadísticas, resultados, anual, cortes y bitácora en `competencia_panel_019`; `competencia_panel_020` agrega historial de puntos del ciclo. `reunion_integrada_panel_022`, línea 2732, agrega además `reunion_panel` y `cuotas_panel` para directiva cuando se pide una reunión.

Consecuencia: el bucle anterior repite cálculos y descarga información global dentro de cada captura; las copias completas quedan también en IndexedDB. Es un candidato prioritario a medir con datos representativos.

Recomendación: RPC pequeñas separadas para captura, resultados, estadísticas, historial y finanzas; paginación de historial/bitácora y filtros de ciclo/fecha. Medir planes de ejecución antes de añadir índices. Aplicar cambios a la base existente mediante una nueva migración, conservando contratos durante la transición.

### 3. Media: el acceso depende del directorio completo

Evidencia: `frontend/js/app.js:334` obtiene perfil y después todos los usuarios antes de mostrar la aplicación. `frontend/js/services/catalogo.js:7` ejecuta directorio, presentación y colores consecutivamente; después firma las fotos antiguas. `frontend/js/lib/consultas.js:8` pagina hasta recibir una página vacía.

Para un catálogo no vacío que quepa en una página por RPC, son seis solicitudes de catálogo (tres de datos y tres vacías), además del perfil y la eventual firma de fotos. La lectura hasta página vacía protege contra límites del servidor menores al tamaño solicitado; no debe eliminarse sin sustituir ese contrato.

Recomendación: permitir acceso tras verificar el perfil, cargar el directorio cuando sea necesario, unir datos de presentación en una RPC y cachear por cuenta con invalidación tras cambios. Las tres lecturas independientes podrían paralelizarse como mejora inicial, aunque eso no reduce el volumen total.

### 4. Media: recursos iniciales e imágenes evitables

Evidencia: `LogoNS.png` ocupa 673 699 bytes y se muestra incluso a 76/130 px; la portada ocupa 253 604 bytes. Las insignias de primeros auxilios y astronomía ocupan 528 414 y 463 361 bytes. `app.js` importa estáticamente los módulos principales; varios crean DOM y CSS al evaluarse. El script Supabase en el head de `index.html` no lleva `defer`.

Recomendación: generar variantes de imágenes ajustadas a su tamaño de presentación, usar carga diferida en fotos del directorio y medir la carga de módulos por ruta. Al diferir módulos hay que separar sus efectos de inicialización y conservar la disponibilidad offline.

`scripts/build-sw.mjs` precarga todos los JS/CSS y el logo: 46 recursos. El build actual genera el service worker; no hace bundling ni minificación. La precarga es útil para offline, pero conviene distinguir recursos esenciales de recursos preparados bajo demanda.

### 5. Media: PWA y validación no equivalen a operación completa sin conexión

Hay colas, control de versiones e idempotencia. Sin embargo, el service worker no implementa eventos de sincronización en segundo plano ni push. Los capitanes no tienen el mismo flujo offline que la directiva y los requisitos académicos todavía no existen. La instalación y recuperación de pendientes deben probarse en teléfonos reales.

Las pruebas UI tienen rutas Linux (`/tmp`, `/usr/bin/chromium`) y necesitan adaptación para ejecutarse directamente en este Windows. No se certifica aquí el comportamiento visual ni tiempos móviles.

## Contraste con los requisitos proporcionados

| Área | Situación observada |
| --- | --- |
| Clases/unidades, miembros, dos capitanes y ciclos | Base implementada; falta el seguimiento académico de clase. |
| Asistencias, cuotas, competencia y cortes | Flujos implementados y suites locales; optimizar carga y verificar en Supabase alojado. |
| Cuadernillos, tareas y evaluación por consejero | Pendientes. |
| Especialidades | Consulta visual existente; faltan otorgamiento masivo y biblioteca. |
| Retos temporales con barra de progreso | Pendientes. |
| Calendario | Agenda existente; faltan turnos de programa y su recorrido automático. |
| Preinscripción y bandeja de prospectos | Pendientes. |
| Histórico | Conservación y ciclos existentes; visor integral incompleto. |
| PWA y comunicación | Offline parcial; push pendiente. |
| Mapa exclusivo de directiva | Pendiente. |

La auditoría previa documenta decisiones de sesiones anteriores que no se han ratificado en esta conversación. Hay diferencias frente al documento entregado: por ejemplo, el Top mostrado sin publicación se calcula sobre el año en `competencia_panel_020`, mientras el requisito pide mes/periodo. También difiere el alcance offline por rol. Deben tratarse como diferencias funcionales, sin asumir que están aceptadas.

## Publicación de pruebas

Configuración compatible con este repositorio:

- Root Directory: raíz del repositorio.
- Framework Preset: Other.
- Install Command: `npm ci`.
- Build Command: `npm run build`.
- Output Directory: `frontend`.

Las rutas usan hash, por lo que no requieren rewrite SPA. No existe `vercel.json`; se puede configurar en el panel o versionar estos valores posteriormente. `frontend/js/config.js` contiene la configuración pública: las variables creadas en Vercel no se incorporan automáticamente porque el build no las lee.

Antes del uso operativo, comprobar migraciones aplicadas en la base existente, URLs de Auth, acceso con cada rol, denegación de lecturas/escrituras fuera de alcance, cierre de reunión y sincronización sin duplicados después de un corte de conexión. Las nuevas fotos estáticas son accesibles públicamente por URL; si deben ser privadas, conservar Storage privado y acceso autorizado.

No ejecutar `supabase/schema.sql` sobre la base actual: es un instalador para bases nuevas. La revisión local no confirma qué migraciones están aplicadas en Supabase.

## Validación ejecutada en esta revisión

- `npm run check`: aprobado; 31 módulos y referencias a 46 assets PWA.
- `npm test`: aprobadas las 16 suites, incluyendo esquema consolidado, permisos, idempotencia, reunión unificada y capitanes/fotos.
- `npm run build`: aprobado. Solo cambió el hash generado del service worker; se revirtió ese cambio incidental para mantener esta entrega como evaluación.
- Pruebas UI: no ejecutadas; requieren adaptación de rutas y navegador para este entorno Windows.
- Sin benchmark de red, Lighthouse, acceso a Supabase alojado ni despliegue Vercel. No se asigna un porcentaje de cumplimiento ni una promesa de mejora sin esas mediciones.

La única incorporación intencional al repositorio es este informe; no se modificaron funcionalidades, configuración de conexión ni datos.

## Orden de trabajo recomendado

1. Medir apertura de sesión, Competencia y guardado: número de solicitudes, bytes y latencia mediana/p95 con datos representativos.
2. Eliminar la precarga completa del camino crítico y reducir las RPC de detalle.
3. Optimizar directorio, imágenes e inicialización por ruta.
4. Verificar en preview de Vercel con Supabase de pruebas y dispositivos reales.
5. Continuar módulos académicos y otros requisitos pendientes por prioridad del club.

Fuentes oficiales: [configuración de build en Vercel](https://vercel.com/docs/builds/configure-a-build), [optimización de consultas en Supabase](https://supabase.com/docs/guides/database/query-optimization) y [planes de ejecución](https://supabase.com/docs/guides/api/query-plans).
