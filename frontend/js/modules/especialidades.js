// frontend/js/modules/especialidades.js

import { obtenerEspecialidades } from '../services/catalogo.js';
import { obtenerEnCurso } from '../services/especialidades.js';
import { vacio } from '../lib/vacio.js';
import { crearInsignia, fechaInsignia } from '../lib/insignia.js';

const seccion = document.getElementById('especialidades');
const estado = document.getElementById('especialidadesEstado');
const lista = document.getElementById('especialidadesLista');

export function reiniciarEspecialidades() {
  lista.replaceChildren();
  estado.textContent = '';
  estado.hidden = true;
  seccion.hidden = true;
}

function crearItem(especialidad) {
  const item = document.createElement('li');
  item.className = 'banda-item';
  if (especialidad.enCurso) item.dataset.enCurso = 'true';

  const nombre = document.createElement('a');
  nombre.className = 'banda-nombre';
  nombre.href = `#especialidades/${especialidad.id_especialidad}`;
  nombre.textContent = especialidad.nombre;
  item.append(crearInsignia(especialidad.url_imagen), nombre);

  if (especialidad.fecha || especialidad.enCurso) {
    const fecha = document.createElement('small');
    fecha.textContent = especialidad.enCurso ? 'En curso' : fechaInsignia(especialidad.fecha);
    item.append(fecha);
  }

  return item;
}

function pintarEspecialidades(especialidades) {
  const fragmento = document.createDocumentFragment();

  especialidades.forEach((especialidad) => {
    fragmento.appendChild(crearItem(especialidad));
  });

  lista.replaceChildren(fragmento);
}

export async function cargarEspecialidades(idUsuario, sigueVigente) {
  seccion.hidden = false;
  estado.textContent = 'Cargando…';
  estado.hidden = false;

  try {
    // Si no se puede saber qué lleva en curso, al menos se muestran las ganadas.
    const [ganadas, enCurso] = await Promise.all([obtenerEspecialidades(idUsuario), obtenerEnCurso(idUsuario).catch(() => [])]);
    const especialidades = [...ganadas, ...enCurso.map(e => ({ ...e, enCurso: true }))];

    if (!sigueVigente()) return;

    pintarEspecialidades(especialidades);

    estado.replaceChildren(...(especialidades.length ? [] : [vacio('estrella', 'Aún no hay especialidades', 'Aparecerán conforme las vaya completando.')]));

    estado.hidden = especialidades.length > 0;
  } catch (error) {
    if (!sigueVigente()) return;

    console.error('Error al cargar especialidades desde Supabase:', error);

    lista.replaceChildren();
    estado.textContent =
      'No se pudieron cargar las especialidades.';
    estado.hidden = false;
  }
}
