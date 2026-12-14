# Clases y cuadernillos

Se construye en tres partes. Lista: **1, cuadernillo** (046). Siguen: 2, tareas; 3, cierre de clase e historial.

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

## Verificación

`tests/cuadernillos-sql.mjs` y `tests/clases-ui.mjs`. En la página real, flujo 14 de `FLUJOS_POR_PROBAR.md`.
