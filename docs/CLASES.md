# Clases y cuadernillos

Tres partes: **1, cuadernillo** (046); **2, tareas** (047); **3, cierre de clase** (048).

## Las seis clases (058)

La migración 058 deja activas las seis clases con su color. Si ya existía una con el mismo nombre (aunque cambien acentos o mayúsculas), la reutiliza y solo le pone el color; no toca integrantes, cuadernillos ni tareas, ni otras clases. Se puede ejecutar de nuevo.

| Clase | Color |
| --- | --- |
| Amigo | `#1E6FD9` azul |
| Compañero | `#D7261E` rojo |
| Explorador | `#2E7D1E` verde |
| Orientador | `#6B6B6B` gris |
| Viajero | `#7B1FA2` morado |
| Guía | `#9C7F00` amarillo oscuro |

Orientador y Guía van más oscuros que el parche: el color también pinta nombres sobre fondo blanco y el amarillo claro no se leería. Cada color se puede cambiar en Administración → Clases.

En Integrantes, Competencia y Cuotas la lista va por cargo (conquistadores y capitanes, después consejeros, al final Directiva), luego por clase de Amigo a Guía y luego por nombre. Los filtros de cargo y clase siguen ese mismo orden.

## Parte 1: cuadernillo (046)

Menú **Clases** (`#clases`). El consejero y los alumnos entran directo a su clase; Directiva elige cuál abrir.

| Quién | Puede |
| --- | --- |
| Directiva | Capturar requisitos y marcar avance en todas las clases |
| Consejero | Lo mismo, **solo en la clase que tiene asignada** en el ciclo abierto |
| Capitán y conquistador | Consultar su cuadernillo y su propio avance |

La clase del consejero se asigna en Administración → Asignaciones. Si cambia de clase, pierde el permiso sobre la anterior en ese momento.

### Capturar requisitos

1. «Agregar requisitos»: escribir la sección y pegar la lista, uno por línea (hasta 100 a la vez). La numeración del inicio se quita sola.
2. «Editar cuadernillo» muestra los botones para cambiar el texto, subir, bajar o quitar.

Los requisitos se conservan de un año a otro; no hay que capturarlos de nuevo.

### Marcar avance

- **Por requisito:** «Marcar» y elegir quiénes lo cumplieron.
- **Por alumno:** pestaña «Alumnos», «Marcar» y elegir qué cumplió.
- La fecha vale para lo que se marque en ese guardado. Lo ya marcado conserva su fecha.
- Desmarcar pide confirmación y queda en «Historial de cambios» con autor y fecha.

### Reglas

- El avance es por ciclo: cada año empieza en cero y el anterior se conserva.
- Cambiar de unidad no lo afecta. Al cambiar de clase se muestra la nueva; si regresa, reaparece lo que llevaba.
- Quitar un requisito que alguien ya cumplió lo retira del cuadernillo y deja de contar, sin borrar el registro.
- No da puntos. El criterio «Cuadernillo» de las reuniones es independiente y sigue igual.
- El avance en el perfil lo ven la propia persona, el consejero de su clase y Directiva.
- Necesita conexión: no hay captura sin internet.

### Para desarrollo

- Tablas `privado.clase_requisitos`, `privado.clase_avances` (por ciclo) y `privado.clases_historial`.
- El permiso se decide en `privado.dirige_clase`; los alumnos salen de `privado.alumnos_clase`.
- RPC: `clases_cuadernillo`, `cuadernillo_clase`, `cuadernillo_agregar`, `cuadernillo_editar`, `cuadernillo_quitar`, `cuadernillo_ordenar`, `cuadernillo_avance` y `cuadernillo_perfil`.
- `cuadernillo_avance` recibe solo lo que cambió: dos personas pueden capturar a la vez y repetir un envío da el mismo resultado.

## Parte 2: tareas (047)

Pestaña **Tareas** de cada clase (`#clases/<id>/tareas`).

1. El consejero de la clase, o Directiva, deja la tarea: título, fecha de entrega y, si quiere, indicaciones, un enlace y el requisito que cumple.
2. El alumno la ve en Inicio y pulsa «Ya la hice». Puede agregar un enlace a su trabajo o entregarlo en persona.
3. El consejero recibe el aviso en Inicio y la marca «Entregada» o la devuelve con una nota. También puede marcarla sin que el alumno avise, a uno o a varios.

| Estado | Significa |
| --- | --- |
| Pendiente | El alumno no ha avisado |
| Enviada (alumno) / Por revisar (consejero) | Avisó y falta revisarla |
| Por corregir | Se devolvió con una nota |
| Entregada | Confirmada por el consejero |

### Reglas

- La tarea es para toda la clase. Quien entra después también la ve.
- Si está ligada a un requisito, al marcarla «Entregada» ese requisito se cumple con la fecha del día. «Deshacer» regresa la tarea, pero **no** desmarca el requisito: se quita a mano en el cuadernillo.
- Cada alumno ve solo su entrega, nunca la de sus compañeros.
- Se puede avisar después de la fecha; la tarea aparece como vencida.
- Quitar una tarea borra sus entregas, no el avance del cuadernillo.
- No se suben archivos. Como en la biblioteca, quien reciba un enlace puede abrirlo.
- Las tareas son del ciclo abierto y no dan puntos. Al cerrar el año dejan de mostrarse.
- Directiva puede revisar, pero no recibe avisos: le toca al consejero.

### Para desarrollo

- Tablas `privado.clase_tareas` y `privado.clase_entregas`; sin fila, la entrega está pendiente.
- RPC: `clase_tareas`, `clase_tarea_guardar`, `clase_tarea_quitar`, `clase_tarea_enviar`, `clase_tarea_revisar` y `mis_tareas` (avisos de Inicio).
- El permiso es el mismo del cuadernillo: `privado.dirige_clase`.

## Parte 3: cierre de clase (048)

Panel **Cierre de la clase**, arriba de la pestaña Alumnos (`#clases/<id>/alumnos`).

1. El consejero pulsa «Proponer cierre». Ya vienen marcados quienes cumplieron todo el cuadernillo; puede quitar o agregar y dejar una nota.
2. La Directiva recibe el aviso en Inicio. Revisa, ajusta la lista si hace falta y confirma con la **fecha de investidura**, o la devuelve con una nota.
3. Si la devuelve, el consejero ve el motivo en Inicio y propone de nuevo.

| Quién | Puede |
| --- | --- |
| Consejero de la clase | Proponer, cambiar la propuesta o retirarla |
| Directiva | Confirmar, devolver, cerrar sin propuesta y quitar un cierre hecho por error |
| Alumno | Ver «Terminaste esta clase» en su cuadernillo y la clase en su perfil |

### Reglas

- Cada persona termina cada clase una sola vez. Quien ya terminó no entra en otra propuesta.
- Completar el cuadernillo no es obligatorio: la lista lo sugiere, la Directiva decide.
- Se puede cerrar en varias rondas: quien termine después entra en una propuesta nueva.
- La fecha de investidura es del año del ciclo y no puede ser futura.
- El perfil muestra **Clases terminadas** con su fecha. Las ve quien puede ver ese perfil, como las insignias.
- El historial se conserva al cerrar el año; una propuesta sin confirmar se queda en su ciclo.
- No da puntos.

### Para desarrollo

- Tablas `privado.clase_cierres` (propuesta del ciclo) y `privado.clases_terminadas` (historial por persona).
- RPC: `clase_cierre`, `clase_cierre_proponer` (sin integrantes, retira), `clase_cierre_resolver` (`confirmar` o `devolver`), `clase_terminada_quitar`, `cierres_pendientes` (avisos de Inicio) y `clases_terminadas` (perfil).

## Verificación

`tests/cuadernillos-sql.mjs`, `tests/tareas-clase-sql.mjs`, `tests/cierre-clase-sql.mjs` y `tests/clases-ui.mjs`. En la página real, flujos 14 a 16 de `FLUJOS_POR_PROBAR.md`.
