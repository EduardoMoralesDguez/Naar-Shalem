# Plan de pruebas por módulo

Revisión completa de la página real, módulo por módulo: cada botón, el camino feliz y los caminos que deben fallar bien.
Al terminar cada módulo se llenan sus **Notas** y se decide qué corregir antes de pasar al siguiente.

**Cómo marcar:** `[x]` funciona, `[!]` falla o se ve mal (anotarlo en Notas), `[-]` no aplica o se salta.
**Cada caso dice:** qué hacer → qué debe pasar.

---

## 0. Preparación (una sola vez)

- [ ] En Supabase, `SELECT version FROM privado.migraciones ORDER BY version;` termina en `060_directiva_y_cuentas`.
- [ ] La página publicada es la del último push (el aviso de «nueva versión» muestra las novedades de la ficha de salud).
- [ ] Cuatro cuentas de prueba, una por rol, con correos distintos: **Directiva**, **Consejero**, **Capitán** y **Conquistador**. El consejero y el capitán deben estar en la misma unidad que el conquistador.
- [ ] Datos ficticios: nombres que empiecen con «PRUEBA» para reconocerlos y borrarlos al final. Nunca datos de salud reales de un niño.
- [ ] Dos dispositivos: computadora y celular. Lo que diga 📱 se revisa en el celular.
- [ ] Una hoja (o este archivo) a la mano para las notas.

---

## Orden de los módulos

Va en el orden en que se usa el club durante el año: cada módulo deja datos que el siguiente necesita.

| # | Módulo | Partes | Roles |
| --- | --- | --- | --- |
| 1 | **Portada pública y solicitud** | Navegación · Directiva y teléfonos · Solicitud paso 1, 2 y 3 · Aviso de privacidad · Límites · Celular | Sin sesión |
| 2 | Acceso | Iniciar sesión · Ojito y pausa por intentos · Olvidé mi contraseña · Invitación y enlace vencido · Activar cuenta · Flecha y cerrar sesión | Los 4 |
| 3 | Página (administrador) | Cargos de Directiva · Respaldo · Cuentas y bloqueo · Estado · Historial | Administrador y un directivo |
| 4 | Inicio | Saludo y tarjetas · Avisos · Accesos rápidos · Campana | Los 4 |
| 5 | Integrantes | Directorio y filtros · Registrar y editar · Foto · Perfil y datos personales · Ficha de salud · Hoja de salud · Cuenta desde el perfil · Lo que ve cada rol | Los 4 |
| 6 | Administración | Solicitudes (crear perfil y ligar) · Contactos públicos · Asignaciones · Ciclos | Directiva |
| 7 | Organización | Unidades · Clases · Capitanes | Directiva y consejero |
| 8 | Periodos | Abrir ciclo · Crear, editar y cerrar periodos | Directiva |
| 9 | Calendario y turnos | Actividades · Reuniones · Turnos de programa e intercambio | Los 4 |
| 10 | Competencia | Puntaje y asistencia · Criterios y extras · Justificar · Cortes · Bitácora · Resultados | Directiva y capitán |
| 11 | Cuotas | Cobro del capitán · Sin señal · Cobros en revisión | Capitán y Directiva |
| 12 | Retos | Crear · Anotar avance · Premio · Reabrir | Directiva, consejero y conquistador |
| 13 | Clases | Cuadernillo · Tareas · Cierre de clase | Directiva, consejero y conquistador |
| 14 | Especialidades | Catálogo · Insignias · Cursos · Biblioteca | Directiva, instructor y conquistador |
| 15 | Tesorería | Cobros · Pagos y becas · Parches · Gastos · Reporte | Directiva |
| 16 | Publicaciones y avisos | Publicar · Campana · Notificaciones al celular · Instalar la app | Los 4 |
| 17 | Sin internet y actualización | Captura offline · Reintentos · Aviso de nueva versión | Directiva y capitán |
| 18 | Cierre del año | Cerrar el año · Resultados anuales · Reabrir | Administrador |

Cada módulo se detalla aquí cuando toque revisarlo, con base en el código de ese momento.

---

## Módulo 1. Portada pública y solicitud

Sin iniciar sesión (ventana de incógnito). Primero en la computadora; la parte 1.8 es en el celular.

> La portada admite **3 solicitudes por hora por conexión**. Este módulo envía 2 válidas en 1.5 y la prueba del límite va al final (1.7). Si te topas con el límite antes, cambia de Wi-Fi a datos móviles.

### 1.1 Entrada y navegación

- [ ] Abrir la página → carga la portada, no el login.
- [ ] Logo del encabezado → sube a «Inicio».
- [ ] Menú: **Inicio, Identidad, Horarios, Galería, Directiva** → cada uno baja a su sección y el encabezado no la tapa.
- [ ] **Solicitar información** (encabezado) → baja al formulario.
- [ ] **Solicitar información** (botón grande de la portada) → baja al formulario.
- [ ] **Iniciar sesión** → abre el login. **Volver al sitio del club** → regresa a la portada.
- [ ] Identidad: voto, ley (8), blanco, lema y Legión de Honor (6) sin errores de texto.
- [ ] Horarios correctos.
- [ ] Galería: las fotos cargan al bajar, sin huecos ni fotos deformes.
- [ ] Pie: **Privacidad** abre el aviso; **Acceso al portal** abre el login.
- [ ] Tecla Tab desde arriba: aparece «Saltar al contenido» y funciona.

### 1.2 Directiva y teléfonos

- [ ] «Nuestra Directiva» muestra a los directivos activos, en el orden elegido, con foto o iniciales y su cargo.
- [ ] Solo aparece el teléfono de quien lo publicó; tocarlo abre la llamada con el número correcto.
- [ ] Un directivo dado de baja no aparece.
- [ ] Los teléfonos de contacto junto al formulario coinciden con los publicados.

### 1.3 Solicitud · Paso 1 «El conquistador»

Feliz:
- [ ] La barra de pasos marca el 1 en dorado; solo se ve **Siguiente**.
- [ ] Nombre, fecha, clase «Amigo», sin correo ni teléfono → **Siguiente** pasa al paso 2 y el 1 queda con ✓.

No feliz:
- [ ] **Siguiente** con todo vacío → no avanza, marca «Falta este dato» en el nombre y pone el cursor ahí.
- [ ] Nombre con números o espacios dobles (`  ana  3 `) → se limpia solo.
- [ ] Fecha futura → «No puede ser una fecha futura». Con una fecha válida aparece la edad («12 años»).
- [ ] Sin clase elegida → no avanza.
- [ ] Correo `ana` → «Falta la @»; `ana@gmail` → «El correo está incompleto»; `Ana Ruiz@GMAIL.com` → queda `anaruiz@gmail.com`.
- [ ] Teléfono personal con 8 dígitos → «Faltan 2 dígitos» y no avanza; `+52 921 123 4567` → queda `921 123 45 67`.

### 1.4 Solicitud · Paso 2 «Tutor y domicilio»

Feliz:
- [ ] El estado ya viene en **Veracruz**.
- [ ] Tutor, parentesco, teléfono, calle, ciudad, CP de 5 dígitos, «¿Está bautizado?» → **Siguiente** pasa al paso 3.
- [ ] **Anterior** regresa al paso 1 con lo escrito intacto; **Siguiente** vuelve al 2 sin perder nada.

No feliz:
- [ ] Sin parentesco, sin calle o sin responder el bautismo → no avanza y señala el campo.
- [ ] CP `964` o con letras → no avanza.
- [ ] Teléfono del tutor incompleto → «El teléfono debe tener 10 dígitos.» y no avanza.
- [ ] Teléfono de casa vacío → sí avanza (es opcional).

### 1.5 Solicitud · Paso 3 «Ficha de salud» y envío

No feliz, en este orden (cada uno muestra su mensaje abajo y pone el cursor en lo que falta):
- [ ] **Enviar** sin nada → «Elige el seguro médico.»
- [ ] Seguro **Otro** → aparece «¿Cuál?». Elegir otro seguro lo oculta.
- [ ] Sin responder una pregunta → «Responde «Sí» o «No» en todas las preguntas.»
- [ ] «Sí» en alergias sin escribir a qué → «Escribe los detalles de la respuesta «Sí».» Cambiar a «No» oculta el campo.
- [ ] Sin tipo de sangre → «Elige el tipo de sangre. Si no lo sabes, elige «No sé».»
- [ ] Historia médica: marcar **Otro** sin escribir → «Escribe cuál otra enfermedad.»
- [ ] Todo bien pero sin aceptar el aviso → «Acepta el aviso de privacidad para enviar tu solicitud.»

Feliz (enviar 2):
- [ ] **Solicitud A:** sin correo, sin alergias, sangre «No sé», nada en historia → ventana «¡Solicitud enviada!» con el nombre, la clase y el teléfono. **Entendido** la cierra; el formulario se vacía y vuelve al paso 1.
- [ ] **Solicitud B:** con correo, alergia «Polvo», medicamento «Salbutamol», sangre O+, Asma y «Otro: Migraña».
- [ ] Botón **Enviar** se desactiva mientras envía (no se puede mandar dos veces con doble clic).
- [ ] Anota los nombres de A y B: se revisan en el Módulo 6 (Solicitudes).

### 1.6 Aviso de privacidad

- [ ] **Leer aviso de privacidad** (paso 3) y **Privacidad** (pie) abren el mismo aviso.
- [ ] El texto dice que la ficha completa, el bautismo y la iglesia solo los ve la Directiva, y que consejeros y capitán solo ven alergias, alergia a medicamentos, tipo de sangre y teléfono de emergencia.
- [ ] Al final dice «Versión: 2026-12-17».
- [ ] Se cierra con **✕**, con **Entendido** y con la tecla Esc; lo escrito en el formulario sigue ahí.

### 1.7 Límites y sin conexión

- [ ] Modo avión → llenar y **Enviar** → «No se pudo enviar. Revisa tu conexión e inténtalo de nuevo.»; lo escrito no se borra y al reconectar se puede enviar.
- [ ] Desde la misma conexión, enviar hasta pasar de 3 en una hora → «Ya recibimos varias solicitudes. Inténtalo más tarde o llama a la Directiva.»

### 1.8 Celular 📱

- [ ] Portada: nada se sale de la pantalla de lado; el menú ☰ abre y cierra; cada enlace cierra el menú.
- [ ] Pasos: la barra de 1-2-3 se lee completa.
- [ ] Al tocar fecha, CP y teléfonos sale el teclado correcto (calendario o números).
- [ ] Los botones Sí/No, seguro y tipo de sangre se tocan fácil con el dedo; la historia médica va en una columna.
- [ ] **Anterior** y **Siguiente** caben en una fila y se distinguen (uno blanco, uno dorado).
- [ ] El aviso de privacidad se puede leer completo y cerrar.

### Notas del módulo 1

| Parte | Qué pasó o qué mejorar | Prioridad (alta, media, baja) |
| --- | --- | --- |
| Confirmación | Mejorar el mensaje al enviar la solicitud | Corregido en 060, falta volver a probar |
| | | |

---

## Módulo 2. Acceso

Usa las cuatro cuentas de prueba. Las partes 2.4 y 2.5 necesitan un correo nuevo al que tengas acceso, y que el SMTP de Supabase ya envíe correos.

> Supabase limita los correos de recuperación e invitación (varios por hora). Si un envío falla con «Espera un momento…», espera y sigue con otra parte.

### 2.1 Iniciar sesión

Feliz:
- [ ] Portada → **Iniciar sesión** → correo y contraseña de **Directiva** → «Entrando…» y abre Inicio con tu nombre y «Directiva» arriba.
- [ ] Repetir con **Consejero**, **Capitán** y **Conquistador** → cada uno entra y su menú lateral solo muestra lo de su rol.
- [ ] El correo en mayúsculas o con espacios al final también entra.
- [ ] Recargar la página con la sesión abierta → sigue dentro, sin volver a pedir contraseña.

No feliz:
- [ ] Contraseña mal → «Correo o contraseña incorrectos.»
- [ ] Correo que no existe → el mismo mensaje (no revela si la cuenta existe).
- [ ] Campos vacíos → no envía y marca el campo.
- [ ] Modo avión → «No se pudo iniciar sesión. Revisa tu conexión.»
- [ ] **Solicitar cuenta** → lleva al formulario de la portada. **Volver al sitio del club** → portada.

- [ ] **Iniciar sesión** con todo vacío → «Falta este dato» debajo de cada campo, no debajo del botón.

### 2.2 Ojito y pausa por intentos

- [ ] Ojito → muestra la contraseña sin borrarla y el ícono cambia (ojo abierto / tachado). Otra vez → la oculta.
- [ ] Al enviar con la contraseña visible → vuelve a ocultarse.
- [ ] Fallar 4 veces seguidas → sigue dejando intentar.
- [ ] Al 5.º fallo → el botón cambia a «Espera 0:30», cuenta hacia atrás y se reactiva solo. El mensaje agrega «Si no la recuerdas, usa «Olvidé mi contraseña».»
- [ ] Recargar durante la espera → la espera sigue.
- [ ] Fallar otra vez después → la espera crece (1:00, 2:00… hasta 5:00).
- [ ] Entrar bien → la cuenta de intentos se reinicia.
- [ ] Si Supabase bloquea por demasiados intentos → «Demasiados intentos. Espera unos minutos.»

### 2.3 Olvidé mi contraseña

- [ ] Escribir el correo en el login → **Olvidé mi contraseña** → el correo ya aparece escrito.
- [ ] **Enviar enlace** con un correo con cuenta → «Si ese correo tiene cuenta, recibirá un enlace. Revisa también el correo no deseado.» y desaparece el formulario.
- [ ] Con un correo sin cuenta → el mismo mensaje (no revela nada) y no llega correo.
- [ ] Pedirlo varias veces seguidas → «Espera un momento antes de pedir otro enlace.»; el botón vuelve a funcionar.
- [ ] **Volver a iniciar sesión** → regresa al login.
- [ ] Llega el correo con el nombre y diseño del club (revisar remitente, asunto, botón y que no caiga en spam).
- [ ] Abrir el enlace → pantalla «Crea tu contraseña» (ver 2.5).

### 2.4 Invitación y enlace vencido

Desde la cuenta Directiva, en el perfil de un integrante de prueba sin cuenta y con correo:
- [ ] **Invitar a crear cuenta** → pide confirmar → «Correo enviado a …». El estado pasa a «Invitación enviada» y aparece **Reenviar invitación**.
- [ ] Integrante sin correo → dice «Sin cuenta · Sin correo para invitarlo» y no hay botón.
- [ ] Llega el correo de invitación con el diseño del club.
- [ ] Abrir un enlace ya usado o viejo → «Este enlace ya no sirve» con el campo de correo y **Enviarme otro enlace**.
- [ ] **Enviarme otro enlace** → «Revisa tu correo» y llega uno nuevo. Pedirlo muy seguido → «Espera un momento antes de pedir otro enlace.» sin borrar el correo escrito.
- [ ] Abrir un enlace vencido teniendo otra sesión abierta en ese dispositivo → no cambia la contraseña de esa sesión.

### 2.5 Crear contraseña (activar cuenta)

- [ ] Desde el enlace del correo → «Crea tu contraseña» con dos campos y ojito.
- [ ] Menos de 8 caracteres → no deja enviar.
- [ ] Las dos no coinciden → «Las contraseñas no coinciden.»
- [ ] Contraseña muy común o igual a la anterior → «Usa una contraseña más segura y distinta a la anterior.»
- [ ] Modo avión → mensaje de conexión y el botón vuelve a funcionar al reconectar.
- [ ] Contraseña válida → entra al portal. En Directiva, el perfil de esa persona dice «Cuenta vinculada».
- [ ] Abrir el enlace de una invitación y cerrar sin crear la contraseña → su perfil dice «Falta crear su contraseña» y sigue **Reenviar invitación**. Al volver a abrir el portal en ese dispositivo se le pide crearla.
- [ ] Cerrar sesión y entrar con la contraseña nueva → funciona; la anterior ya no.

### 2.6 Flecha, menú y cerrar sesión

- [ ] En Inicio no se ve la flecha ←. En cualquier otra pantalla sí; regresa a la pantalla anterior, y si abriste la página directo en esa pantalla, lleva a Inicio.
- [ ] Logo «Inicio» del menú → Inicio.
- [ ] 📱 ☰ abre el menú lateral; tocar fuera lo cierra; elegir una sección lo cierra.
- [ ] Tu nombre arriba → abre tu perfil, con **Cerrar sesión**. En el perfil de otra persona ese botón no aparece.
- [ ] **Cerrar sesión** → «Cerrando sesión…» → portada. La flecha «atrás» del navegador no vuelve a mostrar datos.
- [ ] Cerrar sesión sin internet → «No se pudo cerrar la sesión. Inténtalo de nuevo.»
- [ ] Abrir con sesión pero sin conexión (Directiva o capitán que ya entró antes) → entra con lo guardado. Un dispositivo que nunca entró con conexión → «Abre la app con conexión antes de usar este dispositivo sin internet.»
- [ ] Con sesión, si falla la carga de la cuenta → «No pudimos abrir tu cuenta. Revisa tu conexión.» con **Reintentar**, que funciona al volver la señal.

### 2.7 Permisos por rol (con cada cuenta)

- [ ] Escribir a mano en la barra una ruta que no es de su rol (por ejemplo `#tesoreria` o `#pagina` siendo capitán) → regresa a Inicio sin mostrar datos.
- [ ] Conquistador: no ve Integrantes de otros, ni Tesorería, ni Administración.
- [ ] Una cuenta desactivada o bloqueada en el Módulo 3 ya no puede entrar (se vuelve a revisar allá).

### Notas del módulo 2

| Parte | Qué pasó o qué mejorar | Prioridad (alta, media, baja) |
| --- | --- | --- |
| 2.1 | El error del correo salía debajo del botón | Corregido en 060, falta volver a probar |
| 2.4 | Un perfil que ya había entrado seguía en «Invitación enviada» | Corregido en 060, falta volver a probar |
| | | |

---

## Módulo 3. Página (administrador)

Quién es Directiva, las cuentas, el estado de la página y el historial. Aquí los botones **sí** cambian accesos de verdad.

**Antes de empezar:**

- [ ] Ya eres el administrador principal. Si no ves **Página** en el menú, ejecuta `database/admin/nombrar_administrador.sql` en el SQL Editor con tu correo y vuelve a entrar. No guardes el archivo con tu correo.
- [ ] Nombra y quita cargos, bloquea y cierra sesiones **solo con cuentas de prueba**.
- [ ] Anota la unidad y la clase del **Consejero de prueba**: al nombrarlo directivo las pierde y al final hay que devolvérselas.
- [ ] Ten a la mano un segundo dispositivo o una ventana de incógnito para entrar con la otra cuenta al mismo tiempo.

Hazlo en orden: cada parte usa lo que dejó la anterior.

### 3.1 Quién ve «Página»

- [ ] Con tu cuenta: **Página** está en el menú y arriba sigue diciendo «Directiva».
- [ ] Pestañas **Directiva, Cuentas, Estado, Historial** → cada una abre lo suyo y queda marcada.
- [ ] Recargar estando en una pestaña → sigue en la misma.
- [ ] Con Consejero, Capitán y Conquistador: no aparece en el menú; escribir `#pagina` en la dirección regresa a Inicio.
- [ ] Modo avión y tocar **Página** → regresa a Inicio con «Necesitas conexión para abrir esa sección.»

### 3.2 Directiva: nombrar

Feliz:
- [ ] La lista muestra a los directivos con su última entrada («Entró hoy, 9:12», «Entró ayer»…) o «Sin cuenta». Tú sales con la marca «Tú».
- [ ] Tú no tienes botón **Quitar cargo**.
- [ ] **Nombrar directivo** → elegir al Consejero de prueba → la ventana dice qué podrá ver y qué unidad y clase dejará.
- [ ] Cambiar de persona en la lista → ese texto cambia.
- [ ] **Nombrar** → «… ya es parte de la Directiva.» y aparece en la lista.
- [ ] En el otro dispositivo, recargar con esa cuenta → ya ve Administración y Tesorería, pero **no** ve «Página».

No feliz:
- [ ] **Cancelar** sin cambiar nada → cierra sin preguntar.
- [ ] Cambiar de persona y **Cancelar** (o tecla Esc) → «¿Descartar los cambios?». Cancelar esa pregunta deja la ventana abierta.
- [ ] Modo avión con la ventana abierta y **Nombrar** → «No hay conexión. Inténtalo de nuevo en un momento.», la ventana sigue abierta y nadie cambió.
- [ ] Doble clic rápido en **Nombrar** → solo se nombra una vez.
- [ ] Dos personas a la vez: abre la ventana con alguien elegido; en otra pestaña del navegador edita el nombre de esa persona; luego **Nombrar** → «Alguien más cambió estos datos…».

### 3.3 Lo que otro directivo no puede hacer

Con la cuenta que acabas de nombrar:
- [ ] Escribir `#pagina` en la dirección → regresa a Inicio con «Esa sección es solo para el administrador de la página.»
- [ ] Registrar integrante, Editar y Asignaciones → «Directiva» no sale como cargo para elegir.
- [ ] En el perfil de otro directivo no sale **Desactivar**. En el de un conquistador sí.
- [ ] El botón para reabrir un año se revisa en el Módulo 18.

### 3.4 Administradores: respaldo

Feliz:
- [ ] Sin respaldo, dice «Sin respaldo» con **Elegir respaldo** → elegir la cuenta de prueba → **Elegir** → «Respaldo guardado.» y sale como «Respaldo».
- [ ] Esa persona recarga → ya ve «Página». No tiene botón para cambiar el respaldo.
- [ ] El respaldo entra a **Cuentas** → en tu fila no hay **Cerrar sesiones** ni **Bloquear**.
- [ ] En tu pantalla, al respaldo no le sale **Quitar cargo** ni **Bloquear** (sí **Cerrar sesiones**, si tiene una abierta).
- [ ] **Cambiar** → «Sin respaldo» → **Guardar** → vuelve a «Sin respaldo». Esa persona recarga y ya no ve «Página».

No feliz:
- [ ] Desde tu cuenta, abrir el perfil del respaldo mientras lo es y tocar **Desactivar** → «Es administrador de la página. Primero quítale ese permiso.» y sigue activo.
- [ ] Un directivo sin cuenta no aparece para elegir como respaldo. Si no hay nadie más con cuenta: «Nombra primero a otro directivo con cuenta.»

### 3.5 Directiva: quitar cargo

- [ ] **Quitar cargo** a la cuenta de prueba → la ventana propone «Consejero»; también deja «Conquistador».
- [ ] **Cancelar** → no cambia nada.
- [ ] **Quitar cargo** como Consejero → «… ya no es parte de la Directiva.» y sale de la lista.
- [ ] En el otro dispositivo, recargar → ya no ve Administración ni Tesorería.
- [ ] Su perfil dice «Sin unidad» y «Sin clase» → **devuélvele su unidad y su clase** en Administración → Asignaciones.

### 3.6 Cuentas: buscar y filtrar

- [ ] Hay una fila por cada integrante activo con cuenta: cargo, dispositivos con sesión y última entrada. Quien nunca entró dice «Todavía no ha entrado».
- [ ] Buscar con y sin acento, en mayúsculas o minúsculas → encuentra a la misma persona.
- [ ] Buscar algo que no existe → «Nadie en esta lista.»
- [ ] **Todas**, **Con sesión**, **Bloqueadas** → la lista coincide con el número de cada botón.
- [ ] Combinar búsqueda y filtro → respeta los dos.
- [ ] En tu propia fila no hay botones.

### 3.7 Cuentas: cerrar sesiones y bloquear

Deja al **Conquistador de prueba** con la sesión abierta en el otro dispositivo.

Cerrar sesiones:
- [ ] **Cerrar sesiones** → pregunta antes. Cancelar → no pasa nada.
- [ ] Aceptar → «Se cerraron las sesiones de …» y desaparecen sus dispositivos y el botón.
- [ ] Su dispositivo sale al portal de inicio de sesión. **Puede tardar hasta una hora**; no es falla.
- [ ] Vuelve a entrar con la misma contraseña → funciona.

Bloquear:
- [ ] **Bloquear** → la ventana avisa que se cierran sus sesiones y que sus datos se conservan. **Cancelar** → no cambia nada.
- [ ] **Bloquear** → «La cuenta de … quedó bloqueada.», marca roja «Bloqueada» y el único botón es **Desbloquear**.
- [ ] En su dispositivo, que seguía abierto: al recargar o abrir otra pantalla ya no ve datos y sale «Tu cuenta está bloqueada».
- [ ] Intentar entrar con su contraseña correcta → «Tu cuenta está bloqueada», con los teléfonos publicados de la Directiva, **Volver a intentar** y **Cerrar sesión**.
- [ ] Su perfil en Integrantes dice «Bloqueada» y no ofrece enviar invitación. Con el perfil desactivado, la pantalla dice «Tu perfil está desactivado».
- [ ] Su perfil sigue en Integrantes, con sus datos completos.
- [ ] **Desbloquear** → «… ya puede entrar.» Entra con la misma contraseña y todo sigue igual.
- [ ] Modo avión y **Desbloquear** o **Cerrar sesiones** → mensaje de conexión; el botón vuelve a servir al reconectar.

### 3.8 Estado

- [ ] **Notificaciones:** con `enviar-avisos` programado, «✓ Funcionando» y la última revisión hace menos de 20 minutos. Si no está configurado, es correcto que diga «Sin configurar».
- [ ] **Correos:** «✓ Enviados», la última invitación coincide con la del Módulo 2 y «Enviadas este mes» tiene sentido.
- [ ] Si una invitación no salió: «N sin enviar» en rojo y **Ver cuenta** abre el perfil de esa persona.
- [ ] **Espacio:** Datos y Fotos se parecen a lo que muestra Supabase, y la barra corresponde.
- [ ] **Versión:** «✓ Al día» y Base de datos «060» o mayor. «Falta la 0XX» quiere decir que falta ejecutar esa migración.
- [ ] Entrar en modo avión con la sección ya abierta no borra lo que se ve.

### 3.9 Historial

- [ ] Aparece lo que hiciste hoy, de lo más nuevo a lo más viejo, con la hora y quién lo hizo: «Nombró directivo a …», «Eligió de respaldo a …», «Quitó de respaldo a …», «Quitó el cargo de Directiva a …», «Cerró las sesiones de …», «Bloqueó la cuenta de …» y «Desbloqueó la cuenta de …».
- [ ] Lo que se canceló o falló **no** aparece.
- [ ] Filtros **Todo, Cargos, Cuentas, Salud, Dinero, Años** → cada uno solo muestra lo suyo. Sin nada: «Aún no hay movimientos.»
- [ ] Cambia la ficha de salud de un integrante de prueba → en **Salud** sale «Cambió la ficha de salud de …», **sin ningún dato médico**.
- [ ] Con más de 50 movimientos sale **Ver más** y agrega los anteriores sin repetir.

### 3.10 Celular 📱

- [ ] Las 4 pestañas se alcanzan y nada se sale de la pantalla de lado.
- [ ] Los nombres largos no tapan los botones de cada fila.
- [ ] Las ventanas (nombrar, quitar, bloquear, respaldo) caben completas y sus botones se tocan fácil.
- [ ] Sales de la app y regresas → la información se actualiza sola.

### Al terminar

- [ ] El Consejero de prueba volvió a ser consejero, con su unidad y su clase.
- [ ] No queda nadie bloqueado: **Bloqueadas 0**.
- [ ] El respaldo está como lo quieres de verdad.

### Notas del módulo 3

| Parte | Qué pasó o qué mejorar | Prioridad (alta, media, baja) |
| --- | --- | --- |
| Bloqueo | El mensaje a la cuenta bloqueada era genérico | Corregido en 060, falta volver a probar |
| Directorio | Consejero, capitán y conquistador no veían a toda la Directiva | Corregido en 060, falta volver a probar |
| | | |

---

## Módulos 4–18

Se detallan al llegar a cada uno.
