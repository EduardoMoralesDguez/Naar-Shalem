# Portada pública y solicitudes (031–032)

Implementación local. No se han aplicado cambios a la base alojada ni se ha publicado el frontend.

## Activación
1. Aplicar 031_portada_solicitudes.sql y después 032_directiva_privacidad.sql en el editor SQL de Supabase. Si 031 ya está aplicada, ejecutar solo 032.
2. Para una instalación nueva, usar supabase/schema.sql consolidado (001–032), nunca sobre una base existente.
3. Ejecutar npm run build y publicar la carpeta frontend completa, incluyendo img/publica.
4. Los perfiles activos de rol directiva con cuenta vinculada aparecen automáticamente. En Administración → Solicitudes → Contactos de Directiva se ajustan cargo y teléfono; “Editar perfil y foto” abre el editor de perfil existente.
5. Los textos de identidad proporcionados por el club están en IDENTIDAD, al inicio de frontend/js/modules/portada.js.

## Comportamiento
La entrada sin sesión muestra la portada. #login abre el formulario existente. Una sesión válida continúa en el portal; #administracion/solicitudes solo está disponible para Directiva. Registrar una solicitud no crea cuenta ni perfil. Aceptarla, tras revisar nombres y apellidos, crea exclusivamente un perfil de conquistador activo, sin inscripción de ciclo y sin cuenta Auth. La aceptación y el cambio de estado son una transacción con bloqueo de la solicitud; repetir la operación no crea otro perfil.

## Mapeo real de los datos
No existía una tabla de solicitudes. Se añadió public.solicitudes_ingreso, sin modificar los campos del perfil.

| Formulario | Solicitud | Al aceptar |
|---|---|---|
| Nombre del tutor | nombre_tutor | privado.usuarios_contacto.nombre_tutor |
| Nombre completo del menor | nombre_menor | Directiva revisa y separa public.usuarios.nombres y apellido |
| Edad | edad | Se conserva en la solicitud; no se inventa fecha de nacimiento |
| Teléfono/WhatsApp | telefono | privado.usuarios_contacto.celular_tutor |
| Correo | correo | Se conserva en la solicitud; no se crea cuenta Auth |
| Mensaje | mensaje | Se conserva en la solicitud |
| Honeypot | sitio_web | Debe estar vacío |

Estado inicial Pendiente; estados posteriores Aceptada o Rechazada. Se registra resolución, responsable e ID del perfil creado. La clave pública de Supabase existente es la única usada en el navegador.

## Directorio y fotos
Desde 032, directiva_publicada devuelve los perfiles activos de rol directiva con cuenta vinculada en privado.cuentas_miembros, sin exigir la antigua casilla de publicación. Nombre, foto_path y url_foto proceden del perfil real. El icono de persona aparece cuando no hay foto o no se puede cargar.

Las fotos existentes en integrantes-fotos se firman por 15 minutos. La nueva política Storage permite leer únicamente las fotos de directivos activos con cuenta vinculada; el resto de fotos de integrantes sigue privado. El bucket no se convierte en público. La función es_foto_directiva_publica verifica el vínculo, rol y estado.

privado.directiva_publica conserva el cargo y teléfono públicos. Los teléfonos privados de tutores no se publican. El bucket directiva-publica y la configuración anterior permanecen para conservar los archivos existentes, pero la portada ya usa exclusivamente la foto del perfil. Las fotos se actualizan desde el editor de integrante.

## Aviso de privacidad
Casilla requerida y enlace al aviso, disponible también en el footer, junto al copyright. Se guardan privacidad_aceptada=true, privacidad_version=2026-11-15 y privacidad_aceptada_en (hora del servidor). La política de inserción rechaza solicitudes sin aceptación o con otra versión. Las solicitudes anteriores conservan NULL en esos campos: no se presume una aceptación anterior.

El aviso describe el tratamiento implementado: solicitud y contacto, consulta exclusiva por Directiva, perfil al aceptar y proveedor Supabase. Las solicitudes no son públicas. Se puede contactar a la Directiva desde los teléfonos del directorio.

## Permisos
- Anon: solo INSERT de las columnas del formulario en solicitudes_ingreso; sin SELECT, UPDATE ni DELETE.
- Usuario autenticado: puede enviar solicitudes; solo Directiva puede leerlas.
- No se concede UPDATE directo: admin_resolver_solicitud valida rol y acción, bloquea la fila y crea el perfil.
- directiva_publicada: lectura pública de perfiles activos de Directiva con cuenta vinculada.
- admin_directiva_publica, admin_contacto_directiva y admin_ordenar_directiva (050): exclusivas para Directiva.
- Es una sola lista: el lápiz abre el cargo y el teléfono de cada persona, y los puntitos la mueven.
- Orden (050): en Administración → Solicitudes → «Directiva en la página del club» se arrastra a cada persona y se guarda solo, en privado.directiva_publica.orden. Un directivo nuevo queda al final.
- Teléfono (051): si aún no se ha decidido, el campo trae el del perfil y el botón dice «Publicar». Es privado hasta guardar. Después son independientes: cambiar uno no cambia el otro, y dejarlo vacío se respeta.
- El honeypot se valida tanto en navegador como con CHECK/RLS. Es una protección básica, no un captcha ni un límite de peticiones.

## Imágenes
Originales conservados en frontend/img/inicio/1.webp–8.webp y frontend/img/iconos/.
Copias de uso web en frontend/img/publica/: hero-club.webp, galeria-02.webp–galeria-08.webp, conquistadores.webp e iglesia.webp.
Fotografías WebP calidad 78; hero hasta 1920 px y galería hasta 1200 px de lado. Logos WebP sin pérdida, con reducción a 360 px. Hero no lazy; galería lazy con dimensiones. Todas las copias, más el logo ya existente, suman menos de 1,5 MB.
Los logos pesan 32 y 43 KB. Las imágenes 03 y 07 superan la meta individual de 150 KB por su detalle, manteniendo calidad 78 y la meta total inferior a 2 MB.

## Archivos
Nuevos:
- frontend/css/publica.css
- frontend/js/modules/portada.js
- frontend/js/modules/solicitudes.js
- frontend/js/services/publica.js
- frontend/img/publica/*
- database/migrations/031_portada_solicitudes.sql y 032_directiva_privacidad.sql
- tests/portada-solicitudes-sql.mjs y tests/portada-ui.mjs
- docs/PORTADA_PUBLICA.md

Modificados:
- frontend/index.html y frontend/js/app.js: portada, login y ruta de solicitudes.
- frontend/js/lib/carga-modulos.js y competencia-nav.js: carga y acceso a Solicitudes.
- scripts/build-sw.mjs y frontend/sw.js: caché de archivos estáticos, nunca respuestas de Supabase.
- scripts/consolidar-schema.mjs y supabase/schema.sql: estado consolidado 031.
- package.json y pruebas UI existentes: nueva prueba y entrada explícita a #login.
- docs/ACTUALIZAR_Y_PUBLICAR.md: referencia a 031.

## Comprobaciones
npm run check; npm run test:ui; node tests/portada-solicitudes-sql.mjs; node tests/schema-consolidado.mjs; node tests/directiva-privacidad-sql.mjs.

Prueba manual: abrir raíz en incógnito, navegar con teclado y en móvil, enviar solicitud, entrar como Directiva y aceptar/rechazar. Confirmar que el perfil no tiene ciclo ni cuenta, publicar un contacto y comprobarlo en incógnito. Las pruebas locales usan una base temporal y servicios simulados; el bucket alojado y la recepción real se verifican después de aplicar la migración.

## Pendientes de contenido
Cargar las fotos de perfil que falten y completar los cargos y teléfonos de contacto. Voto, Ley, Blanco, Lema y Legión de Honor ya contienen los textos entregados por el usuario. No se han creado cuentas ni enviado mensajes externos.

## Protección contra envíos masivos (040)

- Por conexión: 3 solicitudes por hora y 10 al día. En total: 30 por hora. Se aplica en la base, también a quien no use la página.
- Repetir una solicitud idéntica que sigue pendiente no crea otra. Si cambia un dato, sí llega.
- No se guarda la dirección IP, sino una clave derivada con una sal que cambia cada día. Se borra con la primera solicitud del día siguiente.
- Las personas que comparten internet, por ejemplo en una jornada de inscripción, comparten también el límite. Para cambiarlo hace falta una migración que actualice `privado.limitar_solicitudes`.
- Las altas manuales desde el SQL Editor no se limitan.

## Inicio de sesión

- Tras 5 contraseñas incorrectas el dispositivo espera 30 segundos, y el doble en cada fallo siguiente, hasta 5 minutos. Se olvida al entrar o tras 15 minutos.
- Esa pausa no sustituye los límites de Supabase → Authentication → Rate Limits, que son los que frenan un ataque directo.
- En Authentication conviene apagar «Allow new users to sign up» (las cuentas se crean por invitación) y pedir un mínimo de 8 caracteres.
