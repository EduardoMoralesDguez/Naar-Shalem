# Flujos por probar

Lista para probar la página real, en orden. Marca `[x]` si salió bien o anota qué pasó en «Detalles por corregir».

## Antes de empezar

- [ ] Migraciones 040 a 057 ejecutadas en Supabase y, después, la página publicada.
- [ ] Cuatro cuentas de prueba: Directiva, consejero, capitán y conquistador. Cada una con correo distinto.
- [ ] El capitán y el conquistador en la **misma unidad**, y un integrante más en **otra unidad**.
- [ ] Datos inventados, sobre todo en salud. No usar los de un menor real.
- [ ] Para usar dos cuentas a la vez: una en la ventana normal y otra en incógnito.

## 1. Entrar

- [ ] **1.1** Entrar con cada cuenta. Arriba aparece su nombre y su cargo.
- [ ] **1.2** El ojito muestra y oculta la contraseña.
- [ ] **1.3** Fallar la contraseña 5 veces: el formulario se pausa y dice cuánto esperar.
- [ ] **1.4** Con la cuenta de conquistador no aparecen Periodos ni Administración.
- [ ] **1.5** Cerrar sesión y entrar con otra cuenta: no queda nada de la anterior.

## 2. Abrir el año

Con Directiva.

- [ ] **2.1** Sin ciclo abierto, Inicio avisa y Calendario lleva a crearlo.
- [ ] **2.2** Crear el ciclo, elegir participantes y crear los meses.
- [ ] **2.3** Crear un periodo que se encime con otro: lo rechaza.
- [ ] **2.4** En Administración → Asignaciones, poner unidad, clase y cargo a cada cuenta de prueba.
- [ ] **2.5** Nombrar un tercer capitán en una unidad que ya tiene dos: lo rechaza.

## 3. Solicitud de ingreso

- [ ] **3.1** Enviar una solicitud desde la página pública, sin sesión.
- [ ] **3.2** Directiva la ve en Administración → Solicitudes.
- [ ] **3.3** «Crear perfil nuevo» con una persona que no está en el club: se abre su perfil con los datos.
- [ ] **3.4** Enviar otra con el nombre de alguien que ya tiene perfil. Debe salir como parecido; usar «Es esta persona».
- [ ] **3.5** Al ligarla no se duplica la persona y los datos que difieren los eliges tú.
- [ ] **3.6** Rechazar una solicitud.

## 4. Ficha de salud

- [ ] **4.1** Directiva: Inicio avisa cuántas fichas faltan y el enlace abre esa lista.
- [ ] **4.2** Llenar una ficha con una alergia, padecimientos en «No hay» y un contacto de emergencia.
- [ ] **4.3** La alergia sale en rojo y, en el teléfono, el botón «Llamar» marca el número.
- [ ] **4.4** Consejero: ve la ficha completa de su unidad y de su clase, sin poder editar.
- [ ] **4.5** Consejero: abre el perfil de alguien de otra unidad y otra clase. No hay ficha ni datos personales.
- [ ] **4.6** Capitán: ve alergias, sangre y contacto. **No** ve padecimientos ni medicamentos.
- [ ] **4.7** Conquistador: no ve la ficha de nadie, ni la suya.

## 5. Reunión y puntos

Con Directiva, en una reunión de hoy con cobro.

- [ ] **5.1** Crear la actividad en Calendario. Los demás la ven.
- [ ] **5.2** En Competencia, pasar asistencia, marcar criterios y guardar la unidad.
- [ ] **5.3** Agregar un punto extra.
- [ ] **5.4** El capitán justifica una falta de su unidad el mismo día.
- [ ] **5.5** Cerrar la reunión, reabrirla y comprobar que los datos siguen ahí.
- [ ] **5.6** El conquistador ve destacados, pero no puntos ni lugares, mientras el periodo siga abierto.

## 6. Cuotas

- [ ] **6.1** El capitán cobra $10 a alguien de su unidad, aunque todavía no haya lista.
- [ ] **6.2** Recargar la página: el cobro aparece una sola vez.
- [ ] **6.3** El capitán no puede cobrar a otra unidad.
- [ ] **6.4** Directiva registra un abono de $50 y lo aplica a dos cuotas: quedan $30 de saldo.
- [ ] **6.5** Anular un cobro de prueba con su motivo.

## 7. Sin internet

En el teléfono. Abrir primero la página con conexión y después poner modo avión.

- [ ] **7.1** El capitán cobra sin señal, cierra la página y la vuelve a abrir: el cobro sigue pendiente.
- [ ] **7.2** Al volver la señal se envía solo, una vez.
- [ ] **7.3** Directiva captura una unidad sin señal y se envía al reconectar.
- [ ] **7.4** Un cobro que llegó con la reunión ya cerrada aparece en Administración → Cuotas para resolverlo.

## 8. Cerrar periodo

Cerrar antes de tiempo recorta la fecha final a hoy. Se hace con un periodo de prueba.

- [ ] **8.1** Cerrar el periodo: primero sale la vista previa con lugares y puntos.
- [ ] **8.2** El conquistador recibe el aviso en la campana y ya ve los resultados.
- [ ] **8.3** Reabrir el periodo, corregir un punto y volver a cerrarlo.

## 9. Teléfono

- [ ] **9.1** Instalar la aplicación en Android y en iPhone.
- [ ] **9.2** Recorrer todo el menú: nada se sale de la pantalla.
- [ ] **9.3** Después de publicar una versión aparece el aviso y «Actualizar ahora» funciona.

## 10. Correo del club

- [ ] **10.1** Invitar a alguien: llega el correo y puede crear su contraseña.
- [ ] **10.2** «Olvidé mi contraseña»: llega el correo y la nueva contraseña funciona.

## 11. Especialidades

- [ ] **11.1** Directiva agrega una especialidad, con y sin imagen.
- [ ] **11.2** Otorgarla a varios filtrando por unidad. Quien ya la tiene sale bloqueado.
- [ ] **11.3** La insignia aparece en el perfil con su fecha.
- [ ] **11.4** Quitar una insignia con motivo y verlo en «Historial de cambios».
- [ ] **11.5** Conquistador: ve el catálogo, sin botones para editar u otorgar.

## 12. Cursos

- [ ] **12.1** Directiva abre un curso con la cuenta de consejero como instructor y el conquistador como alumno.
- [ ] **12.2** Conquistador: ve su curso, y su perfil muestra la insignia en gris.
- [ ] **12.3** Consejero: marca avance y lo envía. Todavía no hay insignia.
- [ ] **12.4** Directiva: Inicio avisa, lo devuelve con una nota y el consejero la lee.
- [ ] **12.5** El consejero lo envía otra vez y Directiva confirma: ahora sí aparece la insignia.

## 13. Biblioteca

- [ ] **13.1** Directiva agrega el enlace de un PDF de Drive para alumnos. Abre en el teléfono y la computadora, sin pedir permiso.
- [ ] **13.2** Agregar un enlace para todo el club.
- [ ] **13.3** El conquistador que no lleva la especialidad ve el del club, pero no el de alumnos.
- [ ] **13.4** Quitar un material: desaparece de la página y sigue en Drive.

## 14. Clases: cuadernillo

Antes: en Administración → Asignaciones, poner la misma clase al consejero y al conquistador, y otra clase a un integrante más.

- [ ] **14.1** Consejero: «Clases» abre directo su clase. Pegar una lista numerada de requisitos: se separan bien y sin los números.
- [ ] **14.2** Agregar otra sección. Cambiar el texto de un requisito, su orden y quitar uno.
- [ ] **14.3** Marcar un requisito a varios alumnos a la vez.
- [ ] **14.4** En «Alumnos», marcar varios requisitos a uno solo. La barra avanza.
- [ ] **14.5** Desmarcar uno: pide confirmación y queda en «Historial de cambios».
- [ ] **14.6** Conquistador: ve sus cumplidos con fecha y lo pendiente, sin botones. Su perfil muestra «x de y».
- [ ] **14.7** Conquistador: en el perfil de un compañero no aparece su avance.
- [ ] **14.8** Consejero: no ve el cuadernillo de otra clase. Directiva ve y edita todos.
- [ ] **14.9** Cambiar de clase al consejero: deja de ver la anterior.

## 15. Clases: tareas

Con las mismas cuentas del flujo 14.

- [ ] **15.1** Consejero: en «Tareas», dejar una con fecha de entrega y ligada a un requisito.
- [ ] **15.2** Conquistador: Inicio le avisa. Abre la tarea, pulsa «Ya la hice» y pone un enlace.
- [ ] **15.3** Consejero: Inicio avisa que hay una por revisar. Abre el trabajo y la devuelve con una nota.
- [ ] **15.4** Conquistador: ve qué falta y la envía otra vez, ahora sin enlace.
- [ ] **15.5** Consejero: la marca «Entregada». El requisito ligado aparece cumplido en el cuadernillo.
- [ ] **15.6** «Marcar varios» da por entregada la tarea a dos alumnos que no avisaron.
- [ ] **15.7** «Deshacer» pide confirmación y la regresa a pendiente.
- [ ] **15.8** Conquistador de otra clase: no ve la tarea.
- [ ] **15.9** Editar la fecha, y quitar una tarea de prueba.

## 16. Clases: cierre

Con las mismas cuentas del flujo 14. Para probarlo, marca todo el cuadernillo a un alumno.

- [ ] **16.1** Consejero: en «Alumnos», «Proponer cierre». Ese alumno ya viene marcado; agrega una nota y envía.
- [ ] **16.2** Directiva: Inicio avisa del cierre por confirmar. Lo devuelve con una nota.
- [ ] **16.3** Consejero: Inicio muestra la nota. Propone de nuevo, ahora con dos alumnos.
- [ ] **16.4** Directiva: confirma con la fecha de investidura. Los dos aparecen como «Terminó el…».
- [ ] **16.5** Conquistador: ve «Terminaste esta clase» en su cuadernillo y «Clases terminadas» en su perfil.
- [ ] **16.6** Un capitán de otra unidad no ve esa clase terminada si no puede ver el perfil.
- [ ] **16.7** Directiva: «Quitar cierre» a uno de prueba; desaparece de su perfil.

## 17. Diseño nuevo

- [ ] **17.1** En el teléfono, la barra de abajo lleva a Inicio, Calendario, Competencia y Clases; «Más» abre el menú completo.
- [ ] **17.2** La barra no tapa el último botón de ninguna pantalla, ni al abrir el teclado.
- [ ] **17.3** Las fotos de los encabezados se ven bien en el teléfono y el título se lee.
- [ ] **17.4** Al capturar puntos, la asistencia cambia de color: verde, amarillo o rojo.
- [ ] **17.5** Abrir una ventana de registro en el teléfono: se ven el título, los campos y los botones.

## 18. Formularios

- [ ] **18.1** Abrir un perfil con teléfono guardado con +52: se ve con la bandera y sin el +52, como 921 123 45 67.
- [ ] **18.2** Escribir letras en un teléfono: no entran. Escribir 8 números y salir del campo: dice «Faltan 2 dígitos» y no deja guardar.
- [ ] **18.3** En el celular, el teléfono abre el teclado de números y se separa solo al escribir, pegar y autocompletar.
- [ ] **18.4** Escribir un número en un nombre: no entra. Escribir un correo sin terminación: avisa.
- [ ] **18.5** Elegir la fecha de nacimiento: aparece la edad. Con una fecha futura, avisa.
- [ ] **18.6** Enviar vacía la solicitud de la página pública: marca en rojo lo que falta y lleva al primero.
- [ ] **18.7** Registrar un abono: solo acepta números y dos decimales.

## 19. Orden de la Directiva

Con Directiva, en Administración → Solicitudes → «Directiva en la página del club».

- [ ] **19.1** En computadora, arrastrar a una persona: cambia de lugar y dice «Orden guardado.».
- [ ] **19.2** En el teléfono, arrastrar desde los puntitos. Deslizar sobre un nombre solo mueve la página.
- [ ] **19.3** Abrir la página pública sin sesión: la Directiva y sus teléfonos salen en ese orden.
- [ ] **19.4** Con el lápiz, cambiar el cargo de alguien: se ve en la lista y conserva su lugar.
- [ ] **19.5** Sin internet, mover a alguien: avisa y la lista regresa al orden guardado.
- [ ] **19.6** Un directivo con teléfono en su perfil y sin teléfono público: la lista dice «Teléfono sin publicar»; con el lápiz, el campo ya lo trae y el botón dice «Publicar». En la página pública todavía no aparece.
- [ ] **19.7** Cambiarlo por el número del club y publicarlo: la página muestra ese y su perfil conserva el personal.
- [ ] **19.8** Dejarlo vacío y guardar: no aparece en la página y el campo sigue vacío al volver.

## 20. Turnos de programa (052)

- [ ] **20.1** Directiva, Calendario → Turnos: cada reunión regular por venir tiene su unidad. Las prácticas, reuniones parciales y eventos no salen.
- [ ] **20.2** Arrastrar una unidad en «Orden de las unidades»: los próximos programas se reparten de nuevo.
- [ ] **20.3** Con el lápiz, cambiar un turno: la ventana muestra las dos fechas antes de intercambiar y solo cambian esas dos.
- [ ] **20.4** En la agenda, cancelar una reunión regular: se ve a qué fecha pasa cada unidad. Al confirmar, la cancelada queda marcada y las demás se recorren.
- [ ] **20.5** Agregar una reunión entre dos fechas: toma el turno que tocaba y las siguientes se recorren.
- [ ] **20.6** Eliminar una reunión o cambiarla de fecha: los turnos se acomodan al nuevo calendario.
- [ ] **20.7** Alguien de la unidad que dirige en los próximos 7 días: lo ve en Inicio y en la campana. Otra unidad no recibe nada.
- [ ] **20.8** Consejero, capitán y conquistador: ven los turnos, con «Tu unidad» marcada, sin lápiz, sin arrastrar y sin el motivo de las canceladas.
- [ ] **20.9** Desactivar una unidad: sale de los turnos por venir. Crear una: entra al final del orden.

## 21. Hoja de salud para campamentos (053)

- [ ] **21.1** Directiva, Integrantes → Hoja de salud: la ventana ofrece las actividades por venir que no son reuniones regulares, y «Sin actividad».
- [ ] **21.2** Elegir a varios de dos unidades, con filtro y «Marcar los que se ven»: la hoja los agrupa por unidad.
- [ ] **21.3** Alguien con alergia sale con franja a la izquierda y el dato en negritas. «Ninguna» y «Sin registrar» se distinguen.
- [ ] **21.4** Con una ficha incompleta: tocar el nombre, completarla y volver. La lista es la misma y el dato ya aparece.
- [ ] **21.5** Imprimir desde la computadora: carta horizontal, solo la hoja, sin menú. Con muchas personas, cada página repite los títulos y dice «Confidencial».
- [ ] **21.6** Guardar como PDF desde un celular Android y un iPhone: se lee completo. El iPhone puede sacarlo vertical.
- [ ] **21.7** Consejero, capitán y conquistador: no ven el botón y, al escribir `#consultar/salud`, llegan a Integrantes.
- [ ] **21.8** Cerrar sesión con la hoja abierta: no queda nada en pantalla.

## 22. Retos (054)

- [ ] **22.1** Directiva, Competencia → Retos: crear uno por unidad, con puntos. La meta de cada unidad es la meta por integrante × sus conquistadores y capitanes.
- [ ] **22.2** Consejero: «Anotar avance» solo muestra a su unidad. La barra sube al guardar.
- [ ] **22.3** Abrir «Avances anotados» y quitar uno: la barra baja.
- [ ] **22.4** Conquistador y capitán: ven las barras de todas las unidades, con la suya marcada, y solo su propio avance. Sin botones.
- [ ] **22.5** Reto por integrante con asistencias: cuenta al cerrar la reunión, no antes.
- [ ] **22.6** Terminar un reto con puntos: elegir la reunión. Los puntos aparecen ahí como extra «Reto: …» y en la clasificación de Directiva.
- [ ] **22.7** Volver a guardar esa reunión: el premio sigue ahí.
- [ ] **22.8** «Reabrir» el reto: los puntos se quitan. Con el periodo ya cerrado, no deja y lo explica.
- [ ] **22.9** Reto con otro premio, como un parche: se termina sin pedir reunión y sin mover puntos.
- [ ] **22.10** Dos personas a la vez: si el avance cambió antes de confirmar, no se entrega nada y se ve lo nuevo.

## 23. Tesorería (055)

- [ ] **23.1** Directiva, menú → Tesorería → «Nuevo cobro» para conquistadores y capitanes: el total coincide con integrantes × importe.
- [ ] **23.2** Otro cobro con «Elegir integrantes»: solo les aparece a ellos.
- [ ] **23.3** «Registrar pago» de alguien con dos deudas: se reparte primero en la que vence antes. Cambiar el reparto y guardar.
- [ ] **23.4** Escribir más de lo que debe: avisa y no guarda.
- [ ] **23.5** Quitar el internet y guardar un pago: avisa y lo escrito sigue ahí. Al volver la señal, se guarda una sola vez.
- [ ] **23.6** Repetir una referencia: pregunta antes de guardar.
- [ ] **23.7** «Corregir» un pago desde la cuenta del integrante: el anterior queda como «Anulado», con quién lo hizo.
- [ ] **23.8** «Dar beca» a alguien: baja lo que le toca y sale la marca «Beca». «Quitar beca» lo regresa.
- [ ] **23.9** Parches: poner precios, registrar dos encargos (uno sin pagar) y ver la lista de compras sumada. «Ya los compré» y después «Entregar».
- [ ] **23.10** Anotar un gasto de un cobro y otro de reuniones.
- [ ] **23.11** Reporte por año, mes y cobro: «Queda» es lo que entró menos lo gastado, los $10 de las reuniones ya están y los parches van aparte.
- [ ] **23.12** «Descargar para Excel» en la computadora y en el celular: abre con cinco hojas y los importes se pueden sumar.
- [ ] **23.13** Conquistador y consejero: sin Tesorería en el menú y sin cuotas en su perfil, el calendario ni los puntos de la reunión.
- [ ] **23.14** Capitán: sin Tesorería, pero sigue marcando «Recibí $10» a su unidad, también sin internet.

## 24. Instalar la app y notificaciones (056)

Antes: los pasos de «Publicar» de [NOTIFICACIONES.md](NOTIFICACIONES.md). Probar entre 8:00 y 21:00; cada aviso puede tardar unos 10 minutos.

- [ ] **24.1** Android con Chrome: en Inicio, «Instalar». El icono muestra el logo completo y la app abre sin la barra del navegador.
- [ ] **24.2** iPhone con Safari: «Instalar» muestra los tres pasos y coinciden con lo que sale en ese iPhone. La app abre sola y pide iniciar sesión.
- [ ] **24.3** Ya instalada, desaparecen la tarjeta y «Instalar en el celular» del menú. Al cerrar la tarjeta con ✕ antes de instalar, la opción sigue en el menú.
- [ ] **24.4** «Activar notificaciones» en Android, iPhone y computadora: pide permiso y en la campana queda encendido.
- [ ] **24.5** Con otra cuenta de Directiva, cambiar la fecha de una reunión: llega con la app cerrada y el celular bloqueado. Tocarla abre el calendario en ese día.
- [ ] **24.6** Cancelar una reunión con motivo: llega la cancelación sin el motivo. Quien canceló no la recibe.
- [ ] **24.7** Reunión parcial de una unidad: solo avisa a esa unidad.
- [ ] **24.8** Nueva tarea: llega a los alumnos de la clase, sin el título. Quitarla antes de 5 minutos: no llega nada.
- [ ] **24.9** Crear un reto, publicar resultados y enviar una solicitud de ingreso de prueba: esta última solo le llega a Directiva y sin nombres.
- [ ] **24.10** El día anterior a una reunión, después de las 8:00: llega «Mañana hay reunión». A la unidad en turno también le llega que dirige el programa.
- [ ] **24.11** Cambiar algo después de las 21:00: llega a la mañana siguiente, no en la noche.
- [ ] **24.12** Campana → «Elegir avisos», apagar «Tareas de clase»: la tarea nueva aparece en la campana, pero no llega al celular.
- [ ] **24.13** Cerrar sesión: ese celular ya no recibe nada. Al entrar otra vez, vuelve a recibir.

## 25. Página: administrador (057)

Antes: ejecutar `database/admin/nombrar_administrador.sql` con tu correo. Usar cuentas de prueba para bloquear y quitar cargos.

- [ ] **25.1** Al entrar aparece «Página» al final del menú y el encabezado sigue diciendo «Directiva». Con otro directivo no aparece; si escribe `#pagina` en la dirección, regresa a Inicio.
- [ ] **25.2** «Nombrar directivo»: la ventana dice qué unidad y clase deja. Al volver a entrar, esa persona ve Administración y Tesorería.
- [ ] **25.3** Con otro directivo: en Asignaciones, Registrar y Editar ya no sale «Directiva» como cargo, y en el perfil de un directivo no sale «Desactivar».
- [ ] **25.4** «Quitar cargo» a la cuenta de prueba: queda como consejero, sin unidad ni clase.
- [ ] **25.5** «Elegir respaldo»: esa persona ve «Página», sin botones sobre ti ni para cambiar el respaldo. Después, «Cambiar» → «Sin respaldo».
- [ ] **25.6** Cuentas: los dispositivos y la última entrada coinciden con la realidad. «Cerrar sesiones» saca a la cuenta de prueba (hasta una hora después) y puede volver a entrar.
- [ ] **25.7** «Bloquear» con la cuenta de prueba abierta en un celular: deja de ver datos en la siguiente acción y no puede volver a entrar. «Desbloquear»: entra con la misma contraseña y todo sigue igual.
- [ ] **25.8** Estado: Notificaciones dice «Funcionando», el espacio se parece al que muestra Supabase y la versión dice «Al día».
- [ ] **25.9** Historial: aparece lo hecho en los pasos anteriores. Cambiar una ficha de salud: sale quién y de quién, sin los datos.
- [ ] **25.10** Con el año cerrado, otro directivo no ve «Reabrir ciclo»; tú sí.

## 26. Clases del club y orden de integrantes (058)

Antes: ejecutar `database/migrations/058_clases_del_club.sql`.

- [ ] **26.1** Administración → Clases muestra Amigo, Compañero, Explorador, Orientador, Viajero y Guía con su color, sin clases repetidas.
- [ ] **26.2** Integrantes: primero conquistadores y capitanes, luego consejeros y al final Directiva; dentro de cada grupo, de Amigo a Guía y por nombre.
- [ ] **26.3** Los filtros «Cargo» y «Clase» siguen ese orden.
- [ ] **26.4** En el celular, la flecha de la cabecera regresa a la pantalla anterior y «Cerrar sesión» está en tu perfil.

## 27. Solicitud en tres pasos, ficha completa y fecha de nacimiento (059)

Antes: ejecutar `database/migrations/059_ficha_y_datos.sql` y después publicar el frontend (la portada usa el aviso `2026-12-17`).

- [ ] **27.1** Portada → Solicitar información: el paso 1 no avanza sin nombre, fecha y clase; el correo es opcional.
- [ ] **27.2** Paso 2: un CP de menos de 5 dígitos o un teléfono incompleto no avanzan; el estado viene en Veracruz.
- [ ] **27.3** Paso 3: no se envía sin seguro, sin responder cada «Sí / No», sin tipo de sangre (vale «No sé») o sin aceptar el aviso. Un «Sí» pide el detalle.
- [ ] **27.4** Administración → Solicitudes muestra clase a cursar, parentesco, domicilio, bautismo, iglesia y «Ficha de salud llena». Una solicitud sin correo se acepta y queda sin cuenta.
- [ ] **27.5** Crear perfil: el perfil muestra la ficha «Completa · Llenada en la solicitud» y los datos de domicilio e iglesia.
- [ ] **27.6** Ligar a un perfil con ficha: la ficha anterior se conserva.
- [ ] **27.7** Perfil → «Ver ficha de salud»: Lo urgente, Salud con historia médica e Iglesia; «Editar ficha» guarda y vuelve a la vista.
- [ ] **27.8** Como consejero de la unidad o de la clase y como capitán de la unidad: solo la tarjeta «Salud» con alergias, alergia a medicamentos, tipo de sangre y teléfono de emergencia; ni domicilio, ni iglesia, ni datos personales.
- [ ] **27.9** Registrar integrante pide la fecha de nacimiento; editarlo después no.
- [ ] **27.10** Inicio: los avisos están debajo de «Accesos rápidos»; «N integrantes sin fecha de nacimiento» abre Integrantes filtrado por «Pendientes: Sin fecha de nacimiento».
- [ ] **27.11** Hoja de salud: columnas de alergia a medicamentos e historia médica; el contacto de emergencia es el tutor.

## 28. Directiva visible, estado de la cuenta y cuenta bloqueada (060)

Antes: ejecutar `database/migrations/060_directiva_y_cuentas.sql` y después publicar el frontend.

- [ ] **28.1** Como consejero, capitán y conquistador: Integrantes muestra a todos los directivos activos, estén o no en el ciclo.
- [ ] **28.2** Quien abrió la invitación sin crear contraseña sale como «Falta crear su contraseña»; al entrar con contraseña pasa a «Cuenta vinculada».
- [ ] **28.3** Cuenta bloqueada: pantalla propia con los teléfonos publicados; al desbloquear, «Volver a intentar» abre el portal.
- [ ] **28.4** Iniciar sesión con campos vacíos: cada error sale debajo de su campo.
- [ ] **28.5** Enviar una solicitud: ventana «¡Solicitud enviada!» con nombre, clase y teléfono.

## Detalles por corregir

| Flujo | Cuenta y aparato | Qué pasó | Qué esperabas | Estado |
| --- | --- | --- | --- | --- |
| 10.1 | Directiva, computadora | La invitación no se envía y el aviso sale en inglés | Que llegue el correo | Aviso corregido y función instalada. Falta confirmar que el correo llega |
