# Administrador de la página (057)

El administrador conserva su cargo de Directiva y, con la misma cuenta, tiene además la sección **Página** en el menú. No es un rol: es un permiso aparte, guardado en `privado.administradores`. El encabezado y el perfil siguen diciendo «Directiva».

## Quién puede qué

| Acción | Administrador | Respaldo | Otros directivos |
| --- | --- | --- | --- |
| Ver la sección «Página» | Sí | Sí | No |
| Nombrar o quitar directivos, o desactivarlos | Sí | Sí | No |
| Reabrir un año cerrado (en Periodos) | Sí | Sí | No |
| Bloquear cuentas y cerrar sesiones | Sí | Sí, salvo al principal | No |
| Elegir o quitar el respaldo | Sí | No | No |
| Invitar integrantes, asignar consejeros y capitanes, cerrar el año | Sí | Sí | Sí |

- A un administrador no se le quita el cargo, no se le desactiva ni se le bloquea; tampoco puede hacerlo consigo mismo. Al respaldo, primero se le quita ese permiso.
- Ser administrador no da acceso a salud ni a dinero: eso viene del cargo de Directiva.
- Mientras nadie haya sido nombrado, todo funciona como antes de 057 y nadie ve «Página».
- Nadie puede darse el permiso desde la página.

Las reglas están en disparadores de `public.usuarios` y `privado.competencia_finales`, así que valen para Asignaciones, Registrar, Editar, Desactivar y cualquier pantalla futura. El SQL Editor queda fuera de la regla.

## Nombrar al principal

1. Aplicar `database/migrations/057_pagina.sql`.
2. Abrir `database/admin/nombrar_administrador.sql`, escribir el correo con el que esa persona entra y ejecutarlo. Si el correo no es de un directivo activo con cuenta, no cambia nada.
3. Volver a entrar al portal: aparece «Página».

El mismo archivo sirve para recuperar la administración si se pierde la cuenta principal. No guardar el correo en el repositorio.

## Secciones

- **Directiva** (`#pagina/directiva`): quién es Directiva y cuándo entró. Al nombrar, la persona deja su unidad y su clase. Al quitar el cargo queda como consejero o conquistador, sin unidad ni clase.
- **Cuentas** (`#pagina/cuentas`): una fila por cuenta, con los dispositivos que tienen sesión abierta.
  - *Cerrar sesiones* saca a la persona de sus dispositivos; puede volver a entrar con su contraseña. Un dispositivo abierto puede tardar hasta una hora en salir, porque Supabase no retira la llave que ya entregó.
  - *Bloquear* corta el acceso al instante, aunque la sesión siga abierta: el vínculo con la cuenta pasa a `privado.cuentas_bloqueadas` y todos los permisos dependen de él. Los datos se conservan y al desbloquear todo queda igual. La persona ve «Tu cuenta está bloqueada» con los teléfonos que la Directiva ya publica en la portada (060).
- **Estado** (`#pagina/estado`):
  - Notificaciones: «Funcionando» si `enviar-avisos` se ejecutó en los últimos 20 minutos; «Sin configurar» si nunca lo ha hecho.
  - Correos: invitaciones aprobadas cuyo envío no terminó. La página sabe si se envió, no si se recibió o se abrió.
  - Espacio: comparado con los límites del plan gratuito (500 MB de datos y 1 GB de archivos). Si cambia el plan, ajustar `LIMITES` en `modules/pagina.js`.
  - Versión: fecha de la página instalada en ese dispositivo y última migración. «Falta la 0XX» indica que la página publicada necesita una migración que no se ha ejecutado.
- **Historial** (`#pagina/historial`): reúne las bitácoras que ya existían y `privado.pagina_bitacora`. Los cambios de cargo, de fichas de salud y las invitaciones se anotan desde que se aplica 057; lo anterior no se puede reconstruir. De una ficha de salud se anota quién la cambió y de quién, nunca su contenido.

## Reinicio

`database/maintenance/reiniciar_conservando_ezequiel.sql` también vacía estas tablas. Después hay que nombrar otra vez al administrador.
