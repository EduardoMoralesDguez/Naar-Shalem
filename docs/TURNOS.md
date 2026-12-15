# Turnos de programa (052)

Qué unidad dirige el programa de cada reunión regular por venir. Está en **Calendario → Turnos**.

## Reglas

- Solo las reuniones regulares llevan turno. Dirigir no da puntos.
- Todos consultan; solo Directiva ordena e intercambia. El motivo de una cancelación solo lo ve Directiva.
- El orden de las unidades se repite. Cambiarlo rehace todo lo que viene y descarta los intercambios pendientes.
- Cancelar, eliminar, mover o agregar una reunión recorre los turnos. El que se queda sin fecha toma la siguiente reunión que se programe.
- Intercambiar afecta solo dos turnos: el elegido y el siguiente de la otra unidad. Si no tiene uno posterior, se usa el anterior; si tampoco, el que aún espera fecha.
- Lo que ya pasó no cambia, aunque después se ordene o se cancele. La reunión de hoy todavía puede cambiar.
- Una unidad nueva entra al final del orden y una inactiva sale. En ambos casos se rehace lo que viene.
- El aviso aparece desde 7 días antes, en Inicio y en la campana, para todos los de la unidad. «Leído» se recuerda en cada dispositivo.

## Cómo está hecho

- `privado.turnos_orden`: lugar de cada unidad.
- `privado.turnos`: la fila de turnos del ciclo. `toca` es a quién le corresponde por el orden; `id_unidad`, quién dirige; sin `id_reunion`, espera fecha.
- `privado.turnos_repartir(rehacer)` asigna la fila a las fechas vigentes. La llaman los disparadores `turnos_reuniones` y `turnos_unidades`.
- RPC: `turnos_listar`, `turnos_agenda`, `mi_turno`, `turnos_ordenar` y `turnos_intercambiar`.
- Pantalla: `frontend/js/modules/turnos.js`, dentro de `calendario.js`.

Pruebas: `tests/turnos-sql.mjs` y `tests/turnos-ui.mjs`.
