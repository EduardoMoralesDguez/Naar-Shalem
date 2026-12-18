# Datos personales y cuentas — actualización 035

Cambios preparados en el repositorio. No se ejecutó el reinicio ni se enviaron invitaciones reales.

## Actualizar una base existente

1. Revisar `SELECT version FROM privado.migraciones ORDER BY version;`.
2. Aplicar las migraciones faltantes en orden, hasta `database/migrations/035_datos_cuentas.sql`. Las 033 y 034 permiten ver perfiles sin ciclo y asignar Directiva.
3. Publicar el frontend actualizado. `supabase/schema.sql` incluye hasta 035 y se usa **solo para una base nueva**.

## Activar las invitaciones

Desplegar la función `supabase/functions/invitar-integrante` en el mismo proyecto Supabase:

```sh
npx supabase login
npx supabase functions deploy invitar-integrante --no-verify-jwt --use-api --project-ref TU_PROJECT_REF
npx supabase secrets set APP_URL=https://naar-shalem.vercel.app/ --project-ref TU_PROJECT_REF
```

`--no-verify-jwt` es intencional: el proyecto firma las sesiones con ES256 y la función valida la sesión con Auth por su cuenta. Sin `APP_URL`, o sin desplegar, la página avisa que «el servicio de correos no responde».

Supabase proporciona SUPABASE_URL, SUPABASE_ANON_KEY y SUPABASE_SERVICE_ROLE_KEY a las funciones alojadas. No copiar claves administrativas al frontend. La función valida la sesión con Auth y comprueba el rol Directiva en la base de datos; no confía en el rol enviado por el navegador.

En Authentication → URL Configuration, configurar el sitio y añadir exactamente:
`https://naar-shalem.vercel.app/?activar=1` a las URL permitidas. Si cambia el dominio, ajustar también APP_URL. Configurar el envío SMTP para los correos reales y revisar las plantillas de invitación y recuperación: deben mantener el enlace de confirmación de Supabase.

La invitación inicial usa `inviteUserByEmail`. El reenvío para la cuenta ya vinculada utiliza un enlace de recuperación para establecer contraseña. Un correo con una cuenta previa no se vincula automáticamente a otro perfil: Directiva debe revisar ese caso en Supabase. Si el correo se envió pero el vínculo falló, se muestra un error explícito y no se anuncia éxito; revisar la cuenta y el perfil antes de reintentar.

Referencias: [invitaciones de Supabase](https://supabase.com/docs/guides/auth/users), [redirecciones](https://supabase.com/docs/guides/auth/redirect-urls), [recuperación de contraseña](https://supabase.com/docs/reference/javascript/auth-resetpasswordforemail).

## Textos de los correos

Las plantillas están en `supabase/plantillas-correo/`. Se pegan a mano en Supabase → Authentication → Emails → Templates; publicar en Vercel no las cambia.

| Plantilla de Supabase | Asunto | Archivo |
| --- | --- | --- |
| Invite user | Crea tu cuenta de Naar-Shalem | `invitacion.html` |
| Reset password | Crea tu contraseña de Naar-Shalem | `contrasena.html` |

«Reset password» también se usa al reenviar una invitación. Conservar `{{ .ConfirmationURL }}`: sin ese enlace nadie puede crear su contraseña. No incluir nombres ni datos de menores.

## Recuperar la contraseña

«Olvidé mi contraseña» (`#recuperar`) pide el correo a Supabase Auth y el enlace abre `?activar=1`, la misma pantalla de las invitaciones. No requiere migración ni Edge Function.

- Necesita la URL permitida `https://naar-shalem.vercel.app/?activar=1` y el SMTP configurado. El correo incluido en Supabase es solo para pruebas y limita mucho los envíos.
- La respuesta es la misma exista o no la cuenta, para no revelar quién está registrado.
- En Authentication → Sign In / Providers → Email, «Email OTP Expiration» decide cuánto dura el enlace de las invitaciones y de la contraseña. De fábrica es 1 hora (3600); para el club conviene 24 horas (86400), que es el máximo.
- Si no llega el correo: revisar no deseados y la carpeta «Enviados» del correo del club; después, los registros de Auth en Supabase. Mientras la cuenta no esté activada, «Reenviar invitación» en el perfil confirma el envío o muestra el error.
- Un enlace vencido o usado pide el correo ahí mismo para enviar otro y nunca cambia la contraseña de una sesión ya abierta en el dispositivo.
- Si el menor usa el correo de su tutor, el enlace llega al tutor.

Prueba real pendiente: pedir el enlace con una cuenta propia, abrirlo en el teléfono, guardar la contraseña y volver a entrar.

## Solicitud de alguien que ya tiene perfil (039)

Aplicar `database/migrations/039_ligar_solicitud_a_perfil.sql` antes de publicar el frontend.

1. La persona usa el mismo formulario público. La página nunca indica si ya está registrada.
2. Al pulsar «Revisar», Directiva ve los perfiles parecidos por nombre (sin acentos), fecha de nacimiento, teléfono del tutor o correo. También puede buscar por nombre.
3. «Es esta persona» compara los datos. Lo vacío se completa; si ambos tienen un valor distinto, Directiva elige y de inicio se conserva el del perfil. El teléfono se compara por sus últimos diez dígitos.
4. «Ligar a este perfil» acepta la solicitud sin crear otro perfil. Nombre, tipo de sangre, unidad, asistencias, cuotas y puntos no cambian.
5. Se ofrece enviar la invitación. Antes hay que confirmar con la familia: quien reciba el correo entra a ese perfil.

- Con una cuenta vinculada o una invitación en curso se conserva ese correo y no se crea otra cuenta. Para entrar se usa «Olvidé mi contraseña» o se reenvía la invitación.
- Un perfil inactivo debe activarse antes de ligarlo. Dos perfiles no pueden compartir correo.
- Si otra persona cambió el perfil durante la revisión, se vuelve a comparar.
- Los perfiles duplicados antes de 039 no se unen automáticamente.

## Ficha completa, domicilio e iglesia (059)

Prevalece sobre la tabla de 041 de abajo.

| Dato | Directiva | Consejero de su unidad o clase | Capitán de su unidad | Titular |
| --- | --- | --- | --- | --- |
| Alergias, alergia a medicamentos, tipo de sangre y teléfono de emergencia | Edita | Consulta | Consulta | Sin acceso |
| Resto de la ficha (seguro, lesión o enfermedad, medicamento, historia médica) | Edita | Sin acceso | Sin acceso | Sin acceso |
| Datos personales, domicilio, bautismo e iglesia | Edita | Sin acceso | Sin acceso | Sin acceso |

- **Solicitud en tres pasos** (aviso `2026-12-17`): el conquistador (fecha obligatoria, clase a cursar, correo y teléfono opcionales), tutor y domicilio (parentesco, teléfono del tutor o de emergencia, teléfono de casa opcional, calle, ciudad, estado, CP, ¿bautizado?, iglesia) y la ficha de salud. Con este aviso la ficha es obligatoria y debe venir respondida completa; con los anteriores no se acepta ficha.
- La clase a cursar solo se muestra en la revisión; Directiva asigna la clase en Asignaciones. Sin correo no hay cuenta: solo perfil.
- **Crear perfil** copia domicilio, iglesia y ficha; la ficha queda como «Llenada en la solicitud» con la fecha del aviso aceptado. **Ligar a un perfil** solo llena lo vacío: la ficha guardada no se reemplaza.
- El tutor es el contacto de emergencia: `nombre_tutor`, `celular_tutor` y el parentesco se copian a los campos de emergencia que usa la hoja de salud. Para un adulto la sección se llama «Contacto de emergencia».
- `admin_personales` solo cambia las claves que recibe e ignora `tipo_sangre`, que pertenece a la ficha. `admin_salud` exige las ocho claves de la ficha (`seguro`, `padecimientos`, `alergias`, `alergia_medicamentos`, `medicamentos`, `tipo_sangre`, `historial`, `historial_otro`).
- Una ficha está **completa** cuando cada respuesta está registrada (`''` cuenta como «No») y hay teléfono de emergencia. Las fichas anteriores aparecen como «Incompleta» hasta terminarlas.
- La historia médica usa la lista fija `privado.historial_opciones()`, que debe coincidir con `HISTORIAL` de `frontend/js/lib/ficha.js`.
- El perfil muestra un resumen (Completa / Incompleta / Sin registrar y alertas); la ficha completa está en `#ficha/<id>`, solo para Directiva.
- **Fecha de nacimiento obligatoria** al registrar (`admin_registrar_integrante`); `admin_guardar_perfil` ya no crea perfiles sin ella. Inicio avisa «N integrantes sin fecha de nacimiento» y abre `#consultar/sin-fecha`.

## Ficha de salud (041)

| Dato | Directiva | Consejero de su unidad o clase | Capitán de su unidad |
| --- | --- | --- | --- |
| Datos personales y tutor | Edita | Consulta | Consulta |
| Alergias, tipo de sangre, contacto de emergencia | Edita | Consulta | Consulta |
| Padecimientos y medicamentos | Edita | Consulta | Sin acceso |

- El alcance sale de la inscripción en el ciclo activo. Un consejero con unidad y clase ve ambos grupos; sin asignación no ve a nadie. No consulta a otros consejeros. Al quitarle el cargo, la unidad o la clase pierde el acceso enseguida.
- «Sin registrar» significa que nadie ha preguntado. «No hay» se elige solo si la familia lo confirmó.
- Inicio avisa a Directiva cuántos conquistadores y capitanes tienen la ficha incompleta. El tipo de sangre y el parentesco son opcionales.
- Se guarda quién hizo el último cambio y cuándo. Si dos personas editan a la vez, la segunda revisa los datos nuevos.
- Antes de capturar, obtener por escrito la autorización del padre, madre o tutor. El formulario público no pide datos de salud.
- La ficha no se guarda en el teléfono: sin conexión no se puede consultar.

## Hoja de salud para campamentos (053)

- Integrantes → Hoja de salud (`#consultar/salud`). Solo Directiva; el servidor lo comprueba en `admin_hoja_salud`.
- Se elige la actividad (eventos, prácticas y reuniones parciales por venir, o ninguna) y quiénes van: cualquier perfil activo, también consejeros y directivos. Hasta 300.
- Se agrupa por unidad. «Cuidados especiales» cuenta a quienes tienen alergias, padecimientos o medicamentos.
- «Sin registrar» no es «Ninguna». Las fichas incompletas se listan arriba, con enlace a cada perfil; al volver, la hoja se genera de nuevo con la misma lista. Se puede imprimir aunque falten datos.
- Imprime el navegador, en carta horizontal; ahí mismo se guarda como PDF. El club no conserva copia: el papel y el PDF quedan a cargo de quien los generó.
- Cada vez que se genera, `privado.hojas_salud` guarda quién, cuándo, para qué actividad y de cuántas personas. No guarda nombres ni datos de salud. Por ahora se consulta en Supabase, no en el portal.

## Flujo y permisos

- Solicitud pública: fecha de nacimiento, correo personal y tutor/contacto obligatorios; teléfono personal opcional.
- Directiva revisa y corrige todos los campos; aceptar crea el perfil, copia sus datos privados y abre el perfil. Sangre inicia como «No registrado».
- Datos personales y de salud: ver «Ficha de salud (041)». La base comprueba el permiso en cada lectura.
- Desde el perfil, Directiva aprueba y envía la invitación, o rechaza la cuenta conservando el perfil. Estados: Sin cuenta, Aprobada (envío pendiente/reintento), Invitación enviada, Falta crear su contraseña, Cuenta vinculada, Bloqueada o Rechazada.
- El estado sale de `privado.cuenta_estado` (060). Abrir el enlace de la invitación ya inicia sesión, por eso «entró» no significa que haya terminado: mientras no cree su contraseña dice «Falta crear su contraseña» y se puede reenviar. Si alguien entra con contraseña, `cuenta_situacion()` lo pasa a «Cuenta vinculada»; si entra con el enlace y sin crearla, el portal se la pide.
- Los directivos activos aparecen en el directorio de todos aunque no estén inscritos al ciclo (060).
- El correo de una cuenta vinculada no se cambia desde datos personales: hay que coordinarlo con Auth para no desvincular identidades.
- No se inscribe automáticamente a un ciclo. Las cuentas no conceden acceso a los datos de otros integrantes.
- Las solicitudes antiguas no se convierten de edad a fecha de nacimiento: Directiva debe completar la fecha real. No se inventaron datos en perfiles reales.
- Datos sensibles no se incluyen en el directorio, caché offline ni respuestas públicas. El aviso de privacidad describe contactos, salud y permisos.

## Reiniciar conservando a Ezequiel

Archivo: `database/maintenance/reiniciar_conservando_ezequiel.sql`.
Ejecutarlo manualmente **solo si se quiere borrar el club**, después de respaldar y aplicar 035. No forma parte de las migraciones automáticas.

Conserva el único perfil activo de Directiva cuyo nombre comienza con Ezequiel y que tiene una cuenta vinculada. Si no existe exactamente uno, cancela sin borrar. Conserva su UUID, foto, contactos, salud y vínculo Auth, y lo deja sin ciclo.

Borra los demás perfiles, solicitudes, ciclos, inscripciones, unidades, clases, especialidades, reuniones, asistencias, pagos, puntos, resultados y bitácoras. Restablece los criterios iniciales y renueva el identificador que invalida cobros offline anteriores. No elimina tablas, funciones ni políticas.

**No borra ninguna cuenta de Supabase Auth ni archivos Storage.** Ezequiel conserva su contraseña y acceso Directiva. Otras cuentas Auth quedan sin vínculo al club y no podrán entrar; eliminar esas cuentas/archivos es una operación distinta. Tras el reinicio, crea el ciclo y la organización nuevamente.

## Verificaciones

`npm test`, `npm run check` y `node tests/portada-ui.mjs` cubren las migraciones, aceptación, permisos por unidad/cargo, servidor de invitaciones con Auth simulado, conservación del acceso al reiniciar y pantallas de escritorio/móvil. Las pruebas usan únicamente perfiles ficticios en bases aisladas.

El envío y la entrega de correo requieren probar una invitación real después de configurar y desplegar Supabase; las pruebas locales no verifican SMTP.

## Formularios y teléfonos (049)

- `frontend/js/lib/campos.js` aplica las reglas a todos los formularios según el tipo y el nombre del campo; `frontend/css/campos.css` tiene su aspecto.
- Teléfono: 10 dígitos, se escribe y se guarda como `921 123 45 67`. Al pegar un número con `+52` o `+52 1` se quita la clave. Lo comprueba también el servidor (`privado.revisar_telefonos`), en solicitudes, datos personales, contacto de emergencia y Directiva pública.
- Un número anterior que no tenga 10 dígitos se muestra como está y se puede volver a guardar sin cambios. Al corregirlo ya se piden 10.
- Una solicitud recibida antes de 049 se puede aceptar o ligar con su teléfono original.
- Nombres: solo letras, acentos, espacio, guion, punto y apóstrofo. Correo: sin espacios y en minúsculas. Nacimiento: sin fechas futuras. Estas reglas están en la pantalla.
