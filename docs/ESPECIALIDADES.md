# Especialidades

Sección **Especialidades** del menú (`#especialidades`). Las insignias no dan puntos en la competencia.

## Parte 1: catálogo e insignias (042)

### Qué hace

- **Catálogo:** nombre, categoría e imagen. Se busca por nombre y se filtra por categoría o por «Las que tengo». Sin imagen, o si el archivo no carga, se muestra una estrella.
- **Otorgar:** desde una especialidad, Directiva elige fecha, quién la impartió y a varios integrantes, con filtros por unidad y clase. Quien ya la tiene aparece bloqueado. Se guardan todos o ninguno.
- **Quitar:** pide un motivo. Queda en «Historial de cambios», que solo ve Directiva.
- **Desactivar:** ya no se puede otorgar y desaparece del catálogo de quienes no la tienen. Quien la ganó la conserva.
- **Perfil:** la banda muestra cada insignia con su fecha y enlaza a la especialidad.

### Permisos

| Acción | Directiva | Los demás con cuenta |
| --- | --- | --- |
| Ver catálogo y quién tiene cada insignia | Sí | Sí |
| Crear, editar o desactivar | Sí | No |
| Otorgar o quitar | Sí | No |
| Ver el historial de cambios | Sí | No |

### Agregar una imagen

1. Guardar el archivo en `frontend/img/especialidades/`, sin espacios ni acentos, en `.webp`, `.png` o `.jpg`. Conviene cuadrado y menor de 100 KB.
2. Publicar la página.
3. En Especialidades → Editar, escribir el nombre del archivo, por ejemplo `nudos.png`.

Estas imágenes son públicas. Para cambiar una ya publicada, usar otro nombre de archivo.

### Para desarrollo

- «Quién la impartió» es texto: puede ser alguien ajeno al club.
- `privado.otorgar_especialidad` es el único lugar que inserta insignias. No insertar directo en `conquistador_especialidades`.
- `privado.especialidades_historial` guarda los nombres del momento y no tiene llaves foráneas, para que el registro sobreviva a cambios del perfil o del catálogo.
- RPC: `especialidades_catalogo`, `especialidad_detalle`, `especialidades_visibles`, `admin_especialidad`, `admin_otorgar_especialidad`, `admin_quitar_especialidad`.
- Piezas reutilizables: `lib/ventana.js` (ventana con formulario), `lib/elegir-integrantes.js` (marcar varios integrantes) y `lib/insignia.js`.

## Parte 2: cursos (043)

Pestaña **Cursos** (`#especialidades/cursos`).

1. **Directiva abre** el curso con especialidad, instructor, fecha de inicio y alumnos. Necesita un ciclo abierto.
2. **El instructor marca el avance.** Cuando termina, activa «El curso terminó» y lo envía a Directiva. Esto no entrega insignias.
3. **Directiva revisa.** Inicio le avisa que hay un curso por confirmar. Puede:
   - **Confirmar:** marca quiénes completaron y la fecha. Reciben la insignia con el nombre del instructor y el curso se cierra.
   - **Devolver:** escribe qué falta y el curso vuelve a quedar abierto.
   - **Cancelar:** con motivo, sin entregar nada.

Directiva también puede terminar un curso abierto sin esperar al instructor.

| Acción | Directiva | Instructor del curso | Alumno | Los demás |
| --- | --- | --- | --- | --- |
| Abrir, editar, devolver, confirmar, cancelar | Sí | No | No | No |
| Marcar avance y enviar | Solo si es instructor | Sí | No | No |
| Ver el curso | Sí | Sí | Sí, sin lista ni avance | No |

- Puede ser instructor un consejero o alguien de Directiva. Si pierde el cargo o se desactiva, pierde el acceso al curso; Directiva puede editarlo y poner a otro, o terminarlo.
- El instructor no puede ser alumno de su curso. Quien ya tiene la especialidad no se puede inscribir.
- El perfil muestra en gris lo que está «En curso», visible para el club igual que las insignias.
- Los cursos cerrados se listan durante el ciclo activo. Los abiertos siguen visibles aunque cambie el año.

### Para desarrollo

- Estados: `abierto` → `propuesto` → `terminado`, o `cancelado`. Todas las escrituras validan `version`.
- Tablas: `privado.especialidad_cursos` y `privado.especialidad_alumnos`. El permiso del instructor se decide en `privado.instruye_curso`.
- RPC: `cursos_especialidades`, `especialidades_en_curso`, `admin_curso`, `curso_avance`, `admin_resolver_curso`, `admin_cursos_por_confirmar`.

## Parte 3: biblioteca (044 y 045)

Pestaña **Biblioteca** (`#especialidades/biblioteca`) y sección «Materiales» dentro de cada especialidad.

La biblioteca guarda **solo enlaces**. Los PDF viven fuera, por ejemplo en el Google Drive del club, y no ocupan espacio en Supabase.

- **Agregar (Directiva):** título, enlace `https://` y quién puede verlo.
- **Editar:** cambia cualquiera de los tres.
- **Quitar:** sale de la biblioteca. El archivo original no se borra.

### Subir un PDF con Google Drive

1. Subirlo al Drive de la cuenta del club, no a una personal.
2. Compartir → Acceso general → **Cualquier persona con el enlace** → **Lector**.
3. Copiar el enlace y pegarlo en «Agregar material».

| Quién | Qué ve |
| --- | --- |
| Directiva y consejeros | Todo |
| Capitanes y conquistadores | Lo marcado «Todo el club» y lo de las especialidades que llevan o ya tienen |

La página oculta el enlace a quien no le toca, pero no controla el archivo: quien reciba el enlace puede abrirlo. No poner ahí datos personales, listas ni documentos de salud. Antes de compartir un manual, confirmar que el club puede hacerlo.

### Para desarrollo

- La 044 guardaba PDF en Storage; la 045 lo retira. Si el bucket vacío `especialidades-materiales` sigue en Supabase → Storage, se puede borrar desde ahí.
- Tabla `privado.especialidad_materiales`. El permiso se decide en `privado.ve_material`.
- RPC: `materiales_especialidades`, `admin_material`, `admin_quitar_material`.

## Verificación

`tests/especialidades-sql.mjs`, `tests/cursos-especialidades-sql.mjs`, `tests/biblioteca-sql.mjs` y `tests/especialidades-ui.mjs`. En la página real, flujos 11 a 13 de `FLUJOS_POR_PROBAR.md`.
