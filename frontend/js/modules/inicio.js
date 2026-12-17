import { listarActividades } from '../services/calendario.js';
import { obtenerOrganizacion } from '../services/organizacion.js';
import { obtenerCobrosPorRevisar } from '../services/cuotas.js';
import { fichasPendientes, sinNacimiento } from '../services/personales.js';
import { cursosPorConfirmar } from '../services/especialidades.js';
import { misTareas, cierresPendientes } from '../services/clases.js';
import { obtenerMiTurno } from '../services/turnos.js';
import { obtenerEstadoCiclo } from '../services/ciclo.js';
import { avisoCiclo } from '../lib/ciclo.js';
import { crearNodo } from '../lib/dom.js';
import { icono } from '../lib/iconos.js';
import { vacio } from '../lib/vacio.js';
const $ = id => document.getElementById(id);
const fecha = valor => new Date(`${valor}T12:00:00`);
const nodo = (tag, texto, clase) => { const el = crearNodo(tag, texto); if (clase) el.className = clase; return el; };
const tipos = {regular:'Reunión', practica:'Práctica', parcial:'Reunión parcial', evento:'Evento'};
const avisos = new Map();
// Cada aviso lleva a la pantalla donde se resuelve. Sin nada pendiente no se muestra ninguno.
function avisar(clave, aviso) {
  if (aviso) avisos.set(clave, aviso); else avisos.delete(clave);
  $('inicioAvisos').replaceChildren(...[...avisos.values()].map(({ texto, enlace, ruta, dibujo = 'campana' }) => {
    const fila = nodo('a', '', 'inicio-aviso'); fila.href = ruta;
    fila.append(icono(dibujo), nodo('span', texto), nodo('strong', enlace)); return fila;
  }));
}
export function mostrarPendientes(total) {
  avisar('pendientes', total ? { texto: `${total} ${total === 1 ? 'registro guardado' : 'registros guardados'} en este dispositivo por enviar.`, enlace: 'Enviar', ruta: '#competencia/puntaje' } : null);
}
function pintarCiclo(estado, admin) {
  const aviso = avisoCiclo(estado, admin);
  $('inicioCiclo').hidden = !aviso;
  if (!aviso) return;
  $('inicioCicloTitulo').textContent = aviso.titulo;
  $('inicioCicloEnlace').textContent = aviso.enlace || '';
  $('inicioCicloEnlace').href = `#${aviso.ruta || 'periodos'}`;
  $('inicioCicloEnlace').hidden = !aviso.enlace;
}
function pintarAgenda(lista, hoy, admin) {
  const actividades = lista.filter(a => a.estado !== 'anulada' && (a.fecha_fin || a.fecha) >= hoy)
    .sort((a,b) => `${a.fecha} ${a.hora}`.localeCompare(`${b.fecha} ${b.hora}`));
  const siguiente = actividades[0];
  $('inicioProxima').textContent = !siguiente ? 'Sin programar' : `${siguiente.fecha <= hoy ? 'Hoy' : fecha(siguiente.fecha).toLocaleDateString('es-MX',{day:'numeric',month:'short'})}, ${(siguiente.hora || '').slice(0,5)}`;
  $('inicioProximaEnlace').href = siguiente ? `#calendario/${siguiente.fecha}` : '#calendario';
  if (!siguiente) {
    $('inicioAgenda').replaceChildren(vacio('calendario', 'Aún no hay actividades', '',
      admin && !$('inicioNueva').hidden ? { texto: 'Programar actividad', href: '#calendario/nueva' } : null));
    return;
  }
  $('inicioAgenda').replaceChildren(...actividades.slice(0,5).map(a => {
    const enlace = nodo('a','','inicio-actividad'); enlace.href = `#calendario/${a.fecha}`;
    const dia = nodo('span','','inicio-dia'); dia.append(nodo('strong',fecha(a.fecha).getDate()),nodo('span',fecha(a.fecha).toLocaleDateString('es-MX',{month:'short'})));
    const detalle = nodo('span','','inicio-detalle');
    detalle.append(nodo('strong',a.nombre),nodo('span',`${fecha(a.fecha).toLocaleDateString('es-MX',{weekday:'long'})}, ${(a.hora || '').slice(0,5)}${a.fecha_fin && a.fecha_fin !== a.fecha ? ` · hasta el ${fecha(a.fecha_fin).toLocaleDateString('es-MX',{day:'numeric',month:'short'})}` : ''}`));
    enlace.append(dia,detalle,nodo('span',tipos[a.tipo] || 'Actividad','insignia')); return enlace;
  }));
}
// silencioso: conserva lo que ya está en pantalla mientras llega la consulta nueva.
export async function cargarInicio(perfil, vigente, silencioso = false) {
  const partes = new Intl.DateTimeFormat('en', {timeZone:'America/Mexico_City',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(new Date());
  const hoy = ['year','month','day'].map(t => partes.find(p => p.type === t).value).join('-');
  const admin = perfil.rol === 'directiva';
  $('inicioFecha').textContent = fecha(hoy).toLocaleDateString('es-MX', {weekday:'long',day:'numeric',month:'long'});
  if (!silencioso) {
    avisos.clear(); avisar('', null);
    $('inicioNueva').hidden = !admin;
    $('inicioRegistrar').hidden = !admin;
    $('inicioConsultar').hidden = admin;
    $('inicioPuntosTexto').textContent = admin ? 'Asignar puntos' : 'Consultar puntos';
    $('inicioPuntos').hidden = !['directiva','consejero','capitan'].includes(perfil.rol);
    for (const id of ['inicioIntegrantes','inicioAsistencia','inicioUnidades','inicioProxima']) $(id).textContent = '…';
    $('inicioCiclo').hidden = true;
    $('inicioAgenda').replaceChildren(nodo('p', 'Cargando…', 'cargando'));
  }
  if (!navigator.onLine) {
    for (const id of ['inicioIntegrantes','inicioAsistencia','inicioUnidades','inicioProxima']) if ($(id).textContent === '…') $(id).textContent = '—';
    if (!silencioso) $('inicioAgenda').replaceChildren(vacio('sinconexion', 'Sin conexión'));
    return;
  }
  const hasta = `${Number(hoy.slice(0,4)) + 1}${hoy.slice(4)}`;
  const consultaCiclo = obtenerEstadoCiclo().catch(() => null);
  await Promise.allSettled([
    admin && obtenerCobrosPorRevisar().then(({ length: n }) => {
      if (vigente()) avisar('cobros', n ? { texto: `${n} ${n === 1 ? 'cobro' : 'cobros'} de capitanes por revisar.`, enlace: 'Revisar', ruta: '#administracion/finanzas' } : null);
    }),
    admin && fichasPendientes().then(({ length: n }) => {
      if (vigente()) avisar('fichas', n ? { texto: `${n} ${n === 1 ? 'integrante' : 'integrantes'} sin ficha de salud completa.`, enlace: 'Completar', ruta: '#consultar/sin-ficha', dibujo: 'salud' } : null);
    }),
    admin && sinNacimiento().then(({ length: n }) => {
      if (vigente()) avisar('nacimiento', n ? { texto: `${n} ${n === 1 ? 'integrante' : 'integrantes'} sin fecha de nacimiento.`, enlace: 'Completar', ruta: '#consultar/sin-fecha', dibujo: 'calendario' } : null);
    }),
    admin && cursosPorConfirmar().then(n => {
      if (vigente()) avisar('cursos', n ? { texto: `${n} ${n === 1 ? 'curso' : 'cursos'} de especialidades por confirmar.`, enlace: 'Revisar', ruta: '#especialidades/cursos' } : null);
    }),
    !admin && misTareas().then(m => {
      if (!vigente()) return;
      const ruta = m && `#clases/${m.id_clase}/tareas`, n = m?.por_hacer.length || 0, proxima = m?.por_hacer[0];
      const dia = proxima && fecha(proxima.entrega).toLocaleDateString('es-MX', { day: 'numeric', month: 'short' });
      avisar('tareas', m?.por_revisar ? { texto: `${m.por_revisar} ${m.por_revisar === 1 ? 'tarea' : 'tareas'} de tu clase por revisar.`, enlace: 'Revisar', ruta }
        : n ? { texto: n === 1 ? `Tarea ${proxima.devuelta ? 'por corregir' : 'pendiente'}: ${proxima.titulo}, para el ${dia}.` : `${n} tareas pendientes. La primera, ${proxima.titulo}, es para el ${dia}.`, enlace: 'Ver', ruta } : null);
    }),
    !admin && obtenerMiTurno().then(t => {
      if (vigente()) avisar('turno', t ? { texto: t.fecha === hoy ? 'Tu unidad dirige el programa hoy.' : `Tu unidad dirige el programa el ${fecha(t.fecha).toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' }).replace(',', '')}.`, enlace: 'Ver', ruta: '#calendario/turnos', dibujo: 'unidad' } : null);
    }),
    cierresPendientes().then(lista => {
      if (!vigente()) return;
      const k = lista[0], alumnos = n => n === 1 ? '1 alumno' : `${n} alumnos`;
      avisar('cierres', !k ? null : !admin ? { texto: `La Directiva devolvió el cierre de ${k.nombre}: ${k.nota}`, enlace: 'Ver', ruta: `#clases/${k.id_clase}/alumnos` }
        : lista.length === 1 ? { texto: `Cierre de ${k.nombre} por confirmar: ${alumnos(k.cuantos)}.`, enlace: 'Revisar', ruta: `#clases/${k.id_clase}/alumnos` }
        : { texto: `${lista.length} cierres de clase por confirmar.`, enlace: 'Revisar', ruta: '#clases' });
    }),
    consultaCiclo.then(estado => {
      if (!vigente() || !estado) return;
      pintarCiclo(estado, admin);
      $('inicioNueva').hidden = !admin || estado.situacion !== 'vigente';
      if (estado.situacion === 'sin_ciclo') $('inicioPuntos').hidden = true;
    }),
    obtenerOrganizacion().then(panel => {
      if (!vigente()) return;
      const activos = panel.integrantes.filter(u => u.activo);
      const suma = clave => panel.unidades.reduce((total,u) => total + Number(u.asistencia?.[clave] || 0),0);
      const registros = suma('total');
      $('inicioIntegrantes').textContent = activos.length;
      $('inicioUnidades').textContent = panel.unidades.filter(u => u.es_activa).length;
      $('inicioAsistencia').textContent = registros ? `${Math.round((suma('asistencias') + suma('justificados')) * 100 / registros)}%` : 'Sin registros';
      const pendientes = panel.id_ciclo ? activos.filter(u => !u.id_unidad && u.rol !== 'directiva').length : 0;
      avisar('unidades', admin && pendientes ? { texto: `${pendientes} ${pendientes === 1 ? 'integrante' : 'integrantes'} sin unidad.`, enlace: 'Asignar', ruta: '#administracion/asignaciones/sin-unidad' } : null);
    }).catch(() => { if (vigente()) for (const id of ['inicioIntegrantes','inicioAsistencia','inicioUnidades']) if ($(id).textContent === '…') $(id).textContent = '—'; }),
    Promise.all([listarActividades(hoy,hasta), consultaCiclo]).then(([lista]) => { if (vigente()) pintarAgenda(lista, hoy, admin); })
      .catch(() => { if (vigente() && !silencioso) { $('inicioProxima').textContent = '—'; $('inicioAgenda').replaceChildren(vacio('sinconexion', 'No se cargaron las actividades', '', { texto: 'Reintentar', alPulsar: () => void cargarInicio(perfil, vigente) })); } })
  ]);
}
