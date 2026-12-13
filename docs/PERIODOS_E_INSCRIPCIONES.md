# Periodos, inscripciones y publicaciones (026–030)

La actualización conserva la estética del portal y separa el registro del integrante de su participación anual.

## Actualizar una base existente

1. Sincroniza las capturas pendientes en los dispositivos y conserva un respaldo.
2. Comprueba que esté aplicada `025_lecturas_por_vista`.
3. Ejecuta **todo** `database/migrations/026_periodos_inscripciones.sql` en el SQL Editor de Supabase como `postgres`.
4. Aplica las migraciones faltantes 027, 028, 029 y 030, en ese orden.
5. Publica el frontend actualizado y vuelve a abrir la aplicación con conexión.

No ejecutes `supabase/schema.sql` sobre la base existente: ese archivo es exclusivamente para instalaciones nuevas. Esta tarea prepara y prueba los archivos locales; no ejecuta la migración en Supabase ni publica en Vercel.

La migración conserva integrantes, cuentas, inscripciones y movimientos existentes. Las inscripciones anteriores reciben el 1 de enero de su ciclo como fecha de incorporación de compatibilidad: no se inventa una fecha real de ingreso. Las capturas históricas sin periodo reciben un periodo «Histórico …» que cubre únicamente el tramo con capturas, sin superponer periodos existentes. Revisa esos periodos en Periodos. Si ya existen periodos superpuestos, la transacción se cancela y pide revisar sus fechas antes de continuar; no borra ni modifica parcialmente el historial.

## Operación

- **Periodos:** define nombre y fechas, dentro del año. Las fechas inclusivas no pueden superponerse. Una reunión se asigna automáticamente por su fecha; sin periodo no se permite guardar ni en la cola offline.
- **Cerrar periodo:** disponible desde su fecha de inicio, incluso antes de la fecha de fin prevista. El cierre anticipado ajusta el fin al día del cierre. Publica lugares y puntos durante 3 días. Para corregir, reabre primero el periodo y después la reunión si sus puntajes también estaban cerrados.
- **Finalizar ciclo:** requiere cerrar sus periodos y publica el resultado anual sin vencimiento. Para iniciar el siguiente año, finaliza primero el actual.
- **Clasificación:** muestra destacados del periodo de la fecha actual únicamente. Los miembros ven nombres agrupados por clase, sin lugares ni puntos en curso. El resultado anual se muestra únicamente al cerrar el ciclo. Las publicaciones finales conservan lugares y puntos.
- **Periodos y ciclos:** selecciona los integrantes del nuevo año, con la opción de tomar los inscritos del ciclo anterior. No se trasladan puntos, unidades ni clases. Las cuentas e historiales anteriores permanecen.
- **Registrar integrante:** crea su perfil; no lo inscribe automáticamente.
- **Administración → Asignaciones:** distingue activo en el club de inscrito en el ciclo. Permite inscribir con fecha, cargo, unidad y clase, o dar de baja del ciclo sin desactivar la cuenta.
- **Baja:** se aplica desde hoy. Conserva los registros anteriores y retira solamente convocatorias pendientes y cargos sin pago desde esa fecha. Si ya hay puntajes, asistencias confirmadas o pagos desde hoy, rechaza la baja para no destruir información; debe registrarse después de la última actividad documentada.
- **Reincorporación:** conserva la fecha inicial y el historial de intervalos de participación; no genera cargos ni faltas en el intervalo fuera del ciclo.

Las validaciones principales se ejecutan también en PostgreSQL. Los pendientes offline de un ciclo anterior se rechazan tras el cambio de año; no se trasladan al nuevo ciclo. Una reprogramación que movería una convocatoria antes de la incorporación o una captura con puntajes se rechaza: cancela esa actividad y crea otra, conservando los movimientos históricos.

## Verificación local

`npm test`, `npm run test:ui`, `npm run check` y `npm run build`.

Las pruebas nuevas cubren inscripción explícita, fechas, ausencia de cargos anteriores, periodos sin superposición, bloqueo sin periodo, idempotencia, acumulados, cierre/publicación/reapertura, permisos, bajas, cambio de ciclo, conservación de capturas históricas y migración repetible. Las pruebas de interfaz cubren el aviso de periodo obligatorio, el formulario de inscripción, los destacados del periodo y la selección de integrantes del nuevo ciclo.

Corrección 027: después de 026, ejecuta `database/migrations/027_resultado_anual_al_cierre.sql` antes de publicar el frontend. Retira los destacados anuales de la respuesta; conserva la publicación anual al finalizar el ciclo.

## Ciclo obligatorio y competencia por periodo (037)

Cada año sigue el mismo orden: **abrir ciclo → crear sus periodos → competir → cerrar el año**.

- **Sin ciclo:** Inicio avisa que no se ha abierto. La Directiva es enviada a crearlo al entrar a Calendario, Competencia, Organización o Administración; las solicitudes, Integrantes y los perfiles siguen disponibles. Los demás roles ven que la Directiva aún no lo abre.
- **Ciclo vencido:** al cambiar el año, la Directiva debe cerrar los periodos, finalizar el ciclo anterior y crear el nuevo antes de usar Calendario y Organización. Competencia continúa disponible para terminar capturas.
- **Año del ciclo:** solo se acepta el actual o el siguiente.
- **Meses:** al crear el ciclo se pueden crear sus periodos mensuales. Se omiten los meses terminados y los que chocan con otro periodo. «Crear meses» agrega los que falten.
- **Cambiar periodos:** los abiertos permiten editar nombre y fechas, sin dejar fuera puntajes guardados. Solo se eliminan si no tienen puntajes. Para unir dos meses, elimina uno y amplía el otro.
- **Reuniones:** Competencia abre en el periodo actual y permite elegir otro o todo el año.
- **Clasificación:** las unidades van primero. Con el periodo abierto, los integrantes ven solo sus nombres en orden alfabético; lugares y puntos aparecen al cerrarlo. La Directiva consulta en «Anual» los puntos de cada unidad por periodo y su suma.
- **Calendario:** avisa si una reunión regular cae en una fecha sin periodo o con el periodo cerrado; no impide programarla.

El bloqueo por ciclo es una guía de navegación; el servidor valida cada operación. Si no se puede consultar el estado del ciclo, la navegación no se bloquea.

## Perfiles independientes (028)

Después de 027, aplica `database/migrations/028_perfiles_independientes.sql` y publica el frontend actualizado. No borra perfiles, accesos, inscripciones ni actividad histórica.

- Se pueden registrar y editar perfiles aunque no exista ningún ciclo. Unidad y clase se asignan después de inscribirlos.
- Periodos y ciclos permite crear el primer ciclo y elegir participantes. Las personas no seleccionadas permanecen sin ciclo.
- `usuarios.id_ciclo` pasa a ser una proyección opcional de la inscripción, no un requisito de identidad. Las inscripciones conservan su ciclo obligatorio. El acceso y los expedientes permanecen vinculados al perfil.
- Al eliminar deliberadamente un ciclo vacío (sin actividad ni inscripciones), los perfiles se desvinculan sin borrarse. Las relaciones con actividad histórica siguen impidiendo borrar ciclos por accidente.
- Esta migración no ejecuta el reinicio de datos solicitado: es una operación separada.

## Periodos personalizados y publicaciones (029)

Aplica `database/migrations/029_periodos_publicaciones.sql` después de 028 y publica el frontend actualizado. No borra integrantes, puntajes ni pagos. Crea registros privados para las publicaciones y para recordar por integrante los anuncios vistos y las notificaciones leídas.

- Periodos tiene tarjetas con fechas, estado, vigencia de publicación y acciones. La creación es siempre personalizada y valida el año y la superposición antes de enviar y en la base.
- Antes de cerrar aparece una vista previa con lugares, puntos, empates y reuniones pendientes. Se permite confirmar con reuniones pendientes: solo se publica lo guardado. Si cambian los resultados después de consultar la vista previa, hay que revisarla nuevamente.
- Se puede cerrar antes del fin previsto; la fecha final se reduce a hoy. Un periodo que aún no comenzó no se cierra. Si existen capturas con fechas futuras fuera del nuevo rango, se pide corregirlas antes de cerrar: no se borran ni se dejan vinculadas a fechas fuera de su periodo.
- Inicio muestra Conquistador del mes, Consejero del mes y Unidad del mes, aunque el periodo no sea mensual. Se reconocen todos los empates con puntaje positivo; sin puntos no se inventa un ganador. El resultado anual usa «del año».
- La ventana automática se muestra una sola vez por publicación e integrante, también entre dispositivos. La campana conserva el aviso después de vencer, sin exponer puntos ni ganadores de publicaciones vencidas o retiradas.
- Inicio tiene una tarjeta de resultados independiente de Aviso importante. La tarjeta, la campana y la ventana de anuncio llevan a Competencia → Clasificación, donde cada publicación muestra sus reconocimientos y resultados completos. La publicación del periodo dura 72 horas desde el cierre. El resultado anual permanece publicado mientras el ciclo siga activo y no se reabra.
- Reabrir retira los resultados y mantiene el aviso como retirado. Volver a cerrar crea una nueva publicación y un nuevo aviso.
- La campana se actualiza al navegar, recuperar conexión, volver a la ventana y cada minuto. El vencimiento visual se programa para el momento indicado por el servidor; la base siempre verifica la vigencia al consultar resultados completos.
- Los datos de notificaciones y lecturas no admiten acceso directo desde el navegador; las funciones verifican la cuenta y solo Directiva accede a vistas previas/cierres.

Prueba específica: `node tests/periodos-publicaciones-sql.mjs`. La prueba de interfaz de Competencia cubre creación personalizada, conflicto de fechas, vista previa, cierre anual, menú de Directiva, móvil, empates, ventana y campana.

## Consulta de periodos y ciclos (030)

Aplica `database/migrations/030_periodos_ciclos.sql` después de 029. Añade dos consultas exclusivas de Directiva, sin modificar perfiles ni inscripciones existentes.

El módulo se llama **Periodos y ciclos**. Su selector carga los periodos y las inscripciones del año elegido, sin activar otro ciclo. La pestaña Integrantes del ciclo muestra cargo, unidad, clase, fecha de incorporación y estado; distingue inscripciones activas y bajas. Los años anteriores son de consulta. Nuevo ciclo abre una ventana independiente con selección de participantes; toma como base el ciclo seleccionado si se usa la opción de copiar. Crear el nuevo año sigue exigiendo cerrar el vigente. Los enlaces antiguos de Administración → Ciclos redirigen al módulo unificado.
