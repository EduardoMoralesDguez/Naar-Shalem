# Naar-Shalem

Portal y página pública del Club de Conquistadores Naar-Shalem. Maneja datos personales de menores: la privacidad y los permisos pesan más que la comodidad. Código, interfaz, SQL y documentos se escriben en español.

## Arquitectura

- **Frontend:** HTML, CSS y JavaScript (módulos ES) estáticos en `frontend/`. Sin framework, TypeScript ni bundler. El "build" solo genera el service worker.
- **Backend:** Supabase (Auth, PostgreSQL con RLS, Storage). La lógica de negocio y los permisos viven en funciones SQL, llamadas por RPC.
- **Edge Functions:** `supabase/functions/invitar-integrante` envía invitaciones y `enviar-avisos` las notificaciones al celular; son los únicos lugares que usan la clave `service_role`.
- **Publicación:** Vercel sirve `frontend/` según `vercel.json`. Ni Git ni Vercel ejecutan SQL o despliegan las Edge Functions.

| Ruta | Contenido |
| --- | --- |
| `frontend/js/app.js` | Sesión, rutas hash (`#competencia/puntaje`…) y control de acceso a vistas |
| `frontend/js/modules/` | Vistas; los módulos grandes se importan al abrirse (`lib/carga-modulos.js`) |
| `frontend/js/services/` | RPC, consultas, fotos y colas offline |
| `frontend/js/lib/` | Cliente Supabase único, `crearRpc`, DOM, IndexedDB (`cuotas-local.js`) |
| `frontend/css/` | `base.css` (colores, botones, campos, tablas), `portal.css` (pantallas), `publica.css`, `actualizacion.css`, `campos.css` (bandera, iconos y errores de los campos), `identidad.css` (colores del uniforme, encabezados con foto, botones, formularios y barra inferior del celular) |
| `database/migrations/` | Migraciones 001–060, la fuente de verdad del SQL |
| `supabase/schema.sql` | Instalador **generado** para bases nuevas |
| `database/admin/`, `database/maintenance/` | Scripts manuales; varios borran datos |

## Comandos

```bash
npm ci
npm run build          # regenera frontend/sw.js; ejecutar tras cambiar el frontend
npm run check          # sintaxis, imports y assets
npm test               # SQL en PGlite, RPC y Edge Function simulada; se detiene en la primera falla
npm run test:ui        # Chrome/Edge/Chromium por CDP; CHROMIUM_PATH para elegir ejecutable
npm run test:schema    # equivalencia entre schema.sql y las migraciones
npm run db:consolidar  # regenera supabase/schema.sql
python -m http.server 8080 --directory frontend
```

Una sola suite: `node tests/<nombre>.mjs`. Las pruebas usan bases efímeras y servicios simulados; nunca tocan el Supabase real, así que tampoco certifican correo, Storage, Vercel ni teléfonos.

`scripts/lib/database.mjs` ajusta el ciclo de prueba al año vigente. Las pruebas de pantalla nuevas usan `abrirPortal()` de `tests/lib/portal.mjs`, que simula el servidor por RPC. `tests/tesoreria-ui.mjs` conecta las pantallas con las funciones SQL reales en PGlite. Las pruebas que necesitan semanas pasadas y futuras del mismo año importan `tests/lib/reloj.mjs`, que fija la fecha.

## Reglas al cambiar código

- **SQL:** crear una migración nueva numerada; no editar las ya aplicadas. Después: `db:consolidar`, `test:schema` y agregar la suite a `npm test`.
- **No editar a mano** `supabase/schema.sql` ni `frontend/sw.js`.
- **No ejecutar** `supabase/schema.sql` sobre una base existente, ni los scripts de limpieza o reinicio sin petición expresa y respaldo.
- Orden de publicación: primero la migración en Supabase, después el frontend. Comprobar con `SELECT version FROM privado.migraciones ORDER BY version;`.
- Las RPC validan sesión, rol, unidad y versión en el servidor. Ocultar un botón no es un permiso. Seguir el patrón `SECURITY DEFINER SET search_path=''`, con `REVOKE` y `GRANT` explícitos.
- Supabase rechaza `UPDATE` sin `WHERE` (motivo de la migración 036).
- Las escrituras offline usan UUID estable, versión y época. Conservarlos: evitan duplicar cobros.
- Las reglas de captura están en `lib/campos.js` y se aplican solas a todo campo nuevo por su `type` y `name`. Agregar ahí una regla, no en cada módulo. Mostrar teléfonos con `telefonoLegible()`.
- Pintar datos de usuarios con `textContent` / `crearNodo`, no con `innerHTML`.
- Formularios en ventana: `crearVentana()` de `lib/ventana.js`; para marcar varios integrantes, `lib/elegir-integrantes.js`.
- Los módulos exponen `reiniciar…` y `puedeSalir…`; registrar ambos en `carga-modulos.js` y `app.js` (tres lugares de `puedeSalir`). Una vista nueva también requiere su ruta en la expresión regular de `renderRuta`.
- La pausa del login (`lib/intentos.js`) es solo una ayuda en el dispositivo; el límite real lo aplica Supabase Auth. Las contraseñas usan `ponerOjito()` de `lib/ojito.js`.
- Sin textos de ayuda: ni párrafos, ni notas bajo los campos que expliquen cómo funciona algo. Si hace falta explicar, cambiar la etiqueta, el botón o mostrar el dato. Sí se conservan errores, estados, confirmaciones antes de borrar o publicar y el aviso de privacidad.
- Listas que se ordenan arrastrando: `crearListaOrden()` de `lib/lista-orden.js`.
- Pantallas sin datos: `vacio()` de `lib/vacio.js`, con la acción que lo resuelve. Errores: `mensajeError()` de `lib/errores.js`; nunca mostrar `error.message` directo.
- No hay botones «Actualizar»: `alVolver()` de `lib/recarga.js` recarga al recuperar la conexión o regresar a la app, sin interrumpir capturas ni diálogos. Cuotas y Competencia reintentan lo pendiente cada 30 s.
- Los avisos enlazan a donde se resuelven: `#periodos/ciclo`, `#periodos/AAAA-MM-DD`, `#calendario/AAAA-MM-DD`, `#calendario/turnos`, `#consultar/sin-ficha`, `#consultar/sin-fecha`, `#especialidades/cursos`, `#clases/<id>/tareas`, `#clases/<id>/alumnos`, `#administracion/asignaciones/(sin-unidad|sin-inscripcion|<id>)`.
- `frontend/js/config.js` solo contiene valores públicos. Vercel no inyecta variables ahí.
- `frontend/novedades.json` tiene el texto del aviso de actualización (1–4 frases breves).
- Al cambiar el aviso de privacidad, actualizar a la vez `PRIVACIDAD_VERSION` en `portada.js` y la política de inserción SQL; si difieren, se rechazan las solicitudes.
- Conservar identidad: azul marino `#173B70` y `#0D274B`, dorado `#E5AD16`, rojo `#FF1A10`, blanco, más el vino `#8A1650` y el turquesa `#0B7285` del uniforme, "Siervo de Dios". Dorado para la acción principal de la pantalla, azul para guardar, tono suave para lo demás. Los colores se cambian en las variables de `base.css`.

## Reglas de negocio esenciales

- Roles: `directiva`, `consejero`, `capitan`, `conquistador`. `subcapitan` es legado (024). Máximo dos capitanes activos por unidad.
- Perfil, cuenta Auth e inscripción al ciclo son tres cosas independientes.
- Clase y unidad son asignaciones independientes. Un año equivale a un ciclo; los periodos no se superponen y toda captura necesita un periodo abierto.
- Solo Directiva captura asistencia, criterios y extras. El capitán justifica a su unidad el mismo día y con conexión.
- El capitán cobra a su unidad aunque no haya lista y sin señal, hasta 3 días después de la reunión (038). El ingreso lleva la fecha de la reunión; `creado_en` es el envío. Cobrar no marca asistencia y pagar sin asistir conserva el pago. Lo que llega tarde o choca con un cierre queda en `privado.cobros_revision` y Directiva lo resuelve en Administración → Cuotas.
- Cuota de $10 por actividad con cobro, guardada en centavos. Ingreso y aplicación a un cargo son registros distintos.
- Orden anual: abrir ciclo → crear periodos → competir → cerrar el año (037). Sin ciclo, `lib/ciclo.js` desvía la navegación; un ciclo nuevo solo puede ser del año actual o el siguiente.
- La competencia es entre unidades y por periodo; el año es la suma. Con el periodo abierto, solo Directiva ve puntos y lugares.
- Semana domingo–sábado; fechas en `America/Mexico_City`.
- Una solicitud de alguien que ya está en el club se liga a su perfil (039): la revisión muestra los parecidos y Directiva decide; nunca se vincula sola ni se reemplaza un dato sin elegirlo. Cada cuenta necesita un correo distinto.
- Teléfonos (049): 10 dígitos, guardados como `921 123 45 67`. Los revisa el disparador `a_revisar_telefonos`, que debe correr antes que `limitar_solicitudes`. Un número anterior distinto se conserva si no cambia.
- El teléfono del perfil de un directivo es privado (051): se propone en su contacto público y solo se publica al guardarlo.
- El formulario público admite 3 solicitudes por hora y 10 al día por conexión, 30 por hora en total (040). No guardar direcciones IP.
- Datos personales y ficha de salud (041, 059): Directiva edita todo y es la única que ve la ficha completa, el domicilio, el bautismo y la iglesia. Consejeros de unidad y de clase y el capitán de la unidad solo ven alergias, alergia a medicamentos, tipo de sangre y teléfono de emergencia. El propio titular no tiene acceso. El permiso se decide en `privado.acceso_expediente` y la ficha completa está en `#ficha/<id>`. El tutor es el contacto de emergencia.
- Solicitud en tres pasos (059): con el aviso `2026-12-17` trae domicilio, iglesia y la ficha completa; el correo es opcional. Registrar un integrante exige fecha de nacimiento (`admin_registrar_integrante`). La lista de historia médica de `privado.historial_opciones()` y `HISTORIAL` de `lib/ficha.js` deben coincidir.
- Cuentas (060): el estado se calcula en `privado.cuenta_estado`; abrir la invitación inicia sesión sin contraseña, así que «entró» no es «Cuenta vinculada». `cuenta_situacion()` dice por qué alguien no puede entrar y lo muestra `modules/sin-acceso.js`. Los directivos activos salen en el directorio aunque no estén en el ciclo.
- Hoja de salud (053): solo Directiva la genera, en `#consultar/salud`; cada vez queda en `privado.hojas_salud` quién, cuándo y cuántos, nunca de quiénes ni sus datos. No se guarda en el dispositivo.
- En alergias, padecimientos y medicamentos, `NULL` es «sin registrar» y `''` es «no hay». No confundirlos.
- Solo Directiva entrega insignias, directo o al confirmar un curso; el instructor propone. No dan puntos (042–043).
- Biblioteca (044–045): solo enlaces; no subir archivos a Supabase, por espacio. El permiso se decide en `privado.ve_material`.
- Cuadernillo (046): lo capturan y marcan Directiva y el consejero de esa clase; el alumno solo consulta lo suyo. El permiso se decide en `privado.dirige_clase`. El avance es por ciclo y no da puntos.
- Tareas de clase (047): mismo permiso. El alumno avisa, quien dirige la clase confirma; si la tarea tiene requisito, confirmarla lo marca.
- Clases del club (058): Amigo, Compañero, Explorador, Orientador, Viajero y Guía, en ese orden (`clases` de `lib/colores.js`). Integrantes se ordena por cargo (conquistadores con capitanes, consejeros, Directiva), luego clase y luego nombre.
- Cierre de clase (048): quien dirige la clase propone quiénes terminaron; solo Directiva confirma, con fecha de investidura. Cada persona termina cada clase una vez y queda en su perfil.
- Turnos de programa (052): solo reuniones regulares y solo Directiva los cambia. Los reparte `privado.turnos_repartir` con disparadores al cambiar reuniones o unidades; lo pasado no se mueve y dirigir no da puntos.
- Retos (054): la meta es por integrante; una unidad necesita meta × sus conquistadores y capitanes. Anotan Directiva y el consejero de la unidad. El premio en puntos se agrega como extra (`Reto: <nombre>`) solo al terminar el reto, en una reunión con puntos guardados y periodo abierto. Barras de unidad visibles a todos; el avance personal, a su titular, su consejero y Directiva.
- Tesorería (055): solo Directiva y con conexión; anota, no mueve dinero. Cobros con fecha límite, pagos repartidos que no pasan de lo que se debe, becas con motivo, gastos y parches. Corregir un pago anula el anterior. El dinero de parches va aparte y no suma a «Queda». Las cuotas de $10 entran solas al reporte.
- El dinero solo lo ve Directiva, porque las cuentas son de menores (055): ni integrantes ni consejeros reciben datos de cuotas (`privado.sin_cuotas`, `cuotas_resumen`). El capitán solo cobra los $10 de su unidad.
- Avisos (056): se crean con disparadores que nunca impiden guardar y los envía `enviar-avisos` cada 5 minutos, no de 21:00 a 8:00. Los textos se leen con el celular bloqueado: sin dinero, salud, nombres de personas, títulos de tareas ni motivos. Un aviso nuevo se agrega con `privado.avisar`, con su tipo en `TIPOS` de `modules/avisos.js`. El service worker se edita en `scripts/lib/service-worker.mjs`.
- Administrador de la página (057): permiso aparte en `privado.administradores`, no un rol; el principal se nombra solo por SQL y puede tener un respaldo. Solo ellos nombran, quitan o desactivan directivos y reabren un año; lo imponen disparadores, no las pantallas. Mientras no haya administrador, lo hace cualquier directivo. Bloquear una cuenta mueve su vínculo a `privado.cuentas_bloqueadas`. En el historial nunca va contenido de salud. En el frontend, `lib/permiso.js` solo decide qué se ve.
- Los resultados de periodo se publican 72 horas; el anual permanece mientras el ciclo no se reabra.

## Estado (17 de diciembre de 2026)

**Funciona en pruebas locales:** portada y solicitud de ingreso en tres pasos con ficha de salud (perfil nuevo o ya existente), directorio de Directiva, integrantes, ficha de salud con hoja imprimible para campamentos, invitaciones de cuenta, unidades, clases, ciclo anual obligatorio y periodos, calendario, asistencia, cuotas y abonos, competencia por periodo, publicaciones con campana, especialidades con cursos y biblioteca, cuadernillo, tareas y cierre de cada clase, turnos de programa con recorrido y aviso, retos con premio, tesorería con reporte para Excel, instalación en el celular y notificaciones, sección «Página» del administrador, captura offline de Directiva, cobros offline del capitán y aviso de nueva versión.

**Parcial:**
- Archivo histórico: hay periodos e inscripciones por año; faltan asistencia y cuotas de años anteriores.
- Cuentas: el reenvío de la invitación desaparece cuando la cuenta queda vinculada; desde ahí se usa «Olvidé mi contraseña» (`#recuperar`), que depende del SMTP de Supabase.
- Offline: sin envío con la aplicación cerrada.

**Sin implementar:** mapa de domicilios.

**Pendiente de configurar:** administrador con `database/admin/nombrar_administrador.sql`; función `enviar-avisos` y `database/admin/programar_avisos.sql`; SMTP y plantillas de `supabase/plantillas-correo/`; Turnstile en login, recuperación y solicitudes.

**Sin verificar:** migraciones aplicadas en el Supabase real, Edge Function y SMTP, RLS alojado, velocidad en 3G/4G, instalación y notificaciones en iOS/Android.

## Documentos

- `docs/AUDITORIA.md`: matriz de requisitos (RF/RNF/CU/LEV). Es del 3–5 de noviembre; no refleja 025–057.
- `docs/OPERACION.md`: reglas de negocio detalladas (escrito para 001–024).
- `docs/PERIODOS_E_INSCRIPCIONES.md` (026–030 y 037), `docs/PORTADA_PUBLICA.md` (031–032, 040 y 050–051), `docs/DATOS_Y_CUENTAS.md` (033–035, 039, 041, 049, 053, 059 y 060): prevalecen sobre los anteriores en sus temas.
- `docs/ESPECIALIDADES.md` (042–045): catálogo, insignias, cursos y biblioteca.
- `docs/CLASES.md` (046–048): cuadernillo, tareas y cierre de cada clase.
- `docs/TURNOS.md` (052): reparto, recorrido e intercambio de los turnos de programa.
- `docs/RETOS.md` (054): metas, avances, premio y reapertura.
- `docs/TESORERIA.md` (055): cobros, pagos, becas, parches, gastos y quién ve dinero.
- `docs/NOTIFICACIONES.md` (056): quién recibe qué, celulares, envío y publicación.
- `docs/ADMINISTRADOR.md` (057): permisos, cuentas, estado, historial y cómo nombrar al principal.
- `docs/ACTUALIZAR_Y_PUBLICAR.md`: publicación; lo vigente está arriba y lo histórico abajo.
- `docs/FLUJOS_POR_PROBAR.md`: lista vigente de pruebas en la página real y detalles por corregir.
- `docs/PRUEBAS_MANUALES.md`: casos por rol, escritos para 024. Los reemplaza la lista anterior.
- `README.md`: instalación. Sus menciones a "025" y a la preinscripción pendiente están desactualizadas.

Los documentos se contradicen en algunos números de migración. Ante la duda, mandan las migraciones y el código.
