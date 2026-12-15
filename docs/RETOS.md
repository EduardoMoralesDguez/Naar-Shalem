# Retos (054)

Competencia → Retos (`#competencia/retos`). Necesita conexión.

| Quién | Puede |
| --- | --- |
| Directiva | Crear, editar, eliminar, anotar, terminar y reabrir |
| Consejero | Anotar y corregir el avance **de su unidad** en el ciclo abierto |
| Capitán y conquistador | Ver las barras de las unidades y su propio avance |

## Reglas

- Un reto tiene nombre único en el año, fechas dentro del ciclo, meta y premio opcional: puntos o algo escrito.
- **La meta es por integrante.** En un reto por unidad, cada una necesita meta × sus conquistadores y capitanes activos. Los consejeros no cuentan. Si alguien entra, sale o cambia de unidad, la meta y el avance se recalculan; al terminar quedan fijos.
- En un reto por unidad se suma lo de todos: una persona puede aportar más que otra.
- **A mano:** cada avance guarda persona, fecha, cantidad y autor. Corregir es quitarlo y anotarlo de nuevo; lo quitado se conserva en la base con su autor.
- **Asistencias:** cuenta las de reuniones regulares ya cerradas dentro de las fechas. Las justificaciones no cuentan.
- Con avances anotados no se puede cambiar a asistencias ni dejar avances fuera de las fechas.

## Terminar y premiar

1. Directiva puede terminarlo desde que empieza. Ganan todos los que llegaron a la meta.
2. Si el premio son puntos, elige una reunión con puntos guardados y periodo sin cerrar. Puede tener el puntaje ya cerrado, porque a fin de mes normalmente todas lo están.
3. Los puntos entran como extra con el motivo «Reto: nombre», a la unidad o al integrante, y siguen las reglas de los extras.
4. Si el avance cambió entre la vista y la confirmación, no se entrega nada.

Reabrir retira esos extras. No se puede si el periodo ya cerró o si alguien cambió los extras en la reunión.

Los puntos totales siguen ocultos con el periodo abierto, pero el premio y quién lo logró sí se ven.

## Para desarrollo

- Tablas `privado.retos` y `privado.reto_avances`. Participantes y conteo: `privado.reto_filas`; ganadores: `privado.reto_ganadores`; reuniones válidas: `privado.reto_reuniones`.
- RPC: `retos_listar`, `reto_guardar`, `reto_eliminar`, `reto_anotar`, `reto_movimientos`, `reto_quitar_avance`, `reto_terminar` y `reto_reabrir`.
- `reto_anotar` recibe un UUID de operación: repetir el envío no suma dos veces.
- Terminar y reabrir suben la versión de la hoja de puntos: una captura abierta o sin enviar de esa reunión tendrá que revisarse.
