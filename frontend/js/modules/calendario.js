import { listarActividades, guardarActividad, cancelarActividad, eliminarActividad } from '../services/calendario.js';
import { obtenerOpcionesIntegrante } from '../services/integrantes-admin.js';
import { obtenerEstadoCiclo } from '../services/ciclo.js';
import { periodoDe } from '../lib/ciclo.js';
import { vacio } from '../lib/vacio.js';
import { mensajeError, esConflicto } from '../lib/errores.js';
import { alVolver, hayDialogo } from '../lib/recarga.js';
import { icono } from '../lib/iconos.js';
import { crearVentana, campo } from '../lib/ventana.js';
import { obtenerTurnos, obtenerTurnosAgenda } from '../services/turnos.js';
import { crearTurnos, recorrido, listaCambios } from './turnos.js';
const $ = id => document.getElementById(id);
const fechaHoy = () => {
  const partes = new Intl.DateTimeFormat('en', { timeZone: 'America/Mexico_City', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date());
  return ['year', 'month', 'day'].map(t => partes.find(x => x.type === t).value).join('-');
};
const iso = d => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
const fechaLocal = s => new Date(`${s}T12:00:00`);
const tipos = { regular: 'Reunión regular', practica: 'Práctica', parcial: 'Reunión parcial', evento: 'Evento' };
const corta = s => fechaLocal(s).toLocaleDateString('es-MX', { day: 'numeric', month: 'short' });
const abarca = (a, fecha) => a.fecha <= fecha && (a.fecha_fin || a.fecha) >= fecha;
const vista = document.createElement('section'); vista.id = 'vistaCalendario'; vista.className = 'vista'; vista.hidden = true;
vista.innerHTML = `
 <header class="vista-cabecera"><h1>Calendario</h1><button id="calNueva" class="boton-principal" hidden>Nueva actividad</button></header>
 <nav class="pestanas" aria-label="Calendario"><a href="#calendario">Agenda</a><a href="#calendario/turnos">Turnos</a></nav>
 <p id="calMensaje" class="aviso" role="status" hidden></p>
 <div class="cal-columnas">
 <div class="tarjeta-panel cal-panel"><div class="cal-barra"><button id="calAnterior" class="boton-icono" aria-label="Mes anterior">‹</button><h2 id="calMes"></h2><button id="calSiguiente" class="boton-icono" aria-label="Mes siguiente">›</button><button id="calHoy" class="boton-volver">Hoy</button></div><div class="cal-semana" aria-hidden="true"><span>Dom</span><span>Lun</span><span>Mar</span><span>Mié</span><span>Jue</span><span>Vie</span><span>Sáb</span></div><div id="calDias" class="cal-dias" aria-label="Días del mes"></div></div>
 <section class="tarjeta-panel cal-lado"><header><h2 id="calFecha"></h2><button id="calTodo" class="enlace">Todo el mes</button></header><div id="calAgenda" class="cal-agenda"></div></section></div>
 <dialog id="calDialogo" class="cal-dialogo"><form id="calForm"><h2 id="calTitulo"></h2>
 <fieldset id="calCampos" aria-label="Datos de la actividad">
 <label>Tipo<select id="calTipo"><option value="regular">Reunión regular</option><option value="practica">Práctica</option><option value="parcial">Reunión parcial</option><option value="evento">Evento</option></select></label>
 <label>Nombre<input id="calNombre" required maxlength="60"></label>
 <div class="cal-form-grid"><label>Fecha<input id="calDia" type="date" required></label><label>Hora<input id="calHora" type="time" required value="09:00"></label></div>
 <label id="calFinCampo" hidden>Último día<input id="calFin" type="date"></label>
 <div id="calDestinoCampos" class="cal-form-grid" hidden><label>Convocar por<select id="calDestinoTipo"><option value="unidad">Unidad</option><option value="clase">Clase</option></select></label><label>¿Cuál?<select id="calDestino"></select></label></div>
 <label id="calCobroCampo" class="cal-check"><input id="calCobro" type="checkbox"> Cobrar cuota de $10</label>
 </fieldset><p id="calPeriodo" class="aviso" role="status" hidden></p><p id="calError" role="alert"></p><div class="acciones"><button id="calCerrar" class="boton-volver" type="button">Cancelar</button><button id="calGuardar" class="boton-principal">Guardar</button></div></form></dialog>`;
$('aplicacion').append(vista);
const ventana = crearVentana(vista, 'calVentana'), turnos = crearTurnos(ventana); vista.append(turnos.caja);
let perfil = null, mes = fechaHoy().slice(0, 7), dia = fechaHoy(), lista = [], revision = 0, ocupado = false, escritura = null, editor = null;
let opciones = { unidades: [], clases: [] }, dirige = {}, enTurnos = false;
const admin = () => perfil?.rol === 'directiva';
function n(tag, texto) { const e = document.createElement(tag); e.textContent = texto; return e; }
function boton(texto, fn) { const b = n('button', texto); b.type = 'button'; b.className = 'boton-volver'; b.onclick = fn; return b; }
function mensaje(texto) { $('calMensaje').textContent = texto; $('calMensaje').hidden = !texto; }
// «ocupado» solo evita tocar los controles; lo que impide salir es una escritura en curso, no una consulta.
async function escribir(fn) { const turno = escritura = {}; try { return await fn(); } finally { if (escritura === turno) escritura = null; } }
export function puedeSalirCalendario() { return !escritura && ventana.puedeSalir() && (!editor || confirm('¿Salir sin guardar la actividad?')); }
export function reiniciarCalendario() {
  revision++; perfil = null; lista = []; dirige = {}; ventana.cerrar(); turnos.reiniciar(); editor = null; ocupado = false; escritura = null; opciones = { unidades: [], clases: [] };
  $('calDialogo').close(); $('calAgenda').replaceChildren(); $('calDias').replaceChildren();
}
function bloquear(valor) {
  ocupado = valor;
  for (const id of ['calAnterior', 'calHoy', 'calSiguiente', 'calNueva', 'calGuardar', 'calCerrar', 'calCampos', 'calTodo']) $(id).disabled = valor;
  vista.querySelectorAll('#calAgenda button, #calDias button').forEach(b => { b.disabled = valor; });
}
function pintar() {
  const base = fechaLocal(`${mes}-01`), ultimo = new Date(base.getFullYear(), base.getMonth() + 1, 0);
  $('calMes').textContent = base.toLocaleDateString('es-MX', { month: 'long', year: 'numeric' });
  $('calDias').replaceChildren();
  for (let i = 0; i < base.getDay(); i++) $('calDias').append(n('span', ''));
  for (let numero = 1; numero <= ultimo.getDate(); numero++) {
    const fecha = `${mes}-${String(numero).padStart(2, '0')}`, actividades = lista.filter(a => abarca(a, fecha) && a.estado !== 'anulada');
    const b = boton(String(numero), () => { dia = fecha; pintar(); }); b.className = 'cal-dia'; b.dataset.fecha = fecha;
    b.setAttribute('aria-pressed', String(dia === fecha)); b.setAttribute('aria-label', `${fechaLocal(fecha).toLocaleDateString("es-MX", { weekday: "long", day: "numeric", month: "long" })}${actividades.length ? `: ${actividades.map(a => a.nombre).join(", ")}` : ""}`);
    if (fecha === fechaHoy()) b.setAttribute('aria-current', 'date');
    if (actividades.length) { const marca = n('small', actividades[0].nombre); if (actividades.length > 1) marca.append(n('b', ` +${actividades.length - 1}`)); b.append(marca); }
    $('calDias').append(b);
  }
  $('calFecha').textContent = dia ? fechaLocal(dia).toLocaleDateString('es-MX', { weekday: 'long', day: 'numeric', month: 'long' }) : 'Agenda del mes';
  $('calAgenda').replaceChildren(); const actividades = lista.filter(a => !dia || abarca(a, dia));
  $('calTodo').hidden = !dia;
  if (!actividades.length) $('calAgenda').append(vacio('calendario', dia ? 'Nada programado este día' : 'Aún no hay actividades este mes', '', admin() ? { texto: 'Programar actividad', alPulsar: () => abrirEditor() } : null));
  for (const a of actividades) {
    const tipo = a.tipo || 'regular';
    const card = document.createElement('article'); card.className = 'cal-actividad'; card.dataset.estado = a.estado;
    const datos = document.createElement('div');
    const cabecera = n('div', ''); cabecera.className = 'cal-actividad-titulo';
    const hora = n('time', a.hora); hora.dateTime = `${a.fecha}T${a.hora}`;
    cabecera.append(n('h3', a.nombre), hora); datos.append(cabecera);
    // La agenda mensual necesita fecha; en la selección diaria ya está en el encabezado.
    if (!dia || (a.fecha_fin && a.fecha_fin !== a.fecha)) {
      datos.append(n('small', a.fecha_fin && a.fecha_fin !== a.fecha ? `Del ${corta(a.fecha)} al ${corta(a.fecha_fin)}` : corta(a.fecha)));
    }
    if (a.estado !== 'anulada') datos.append(n('small', tipos[tipo] + (a.cobra_cuota && ['directiva','capitan','subcapitan'].includes(perfil?.rol) ? ' · Cobra cuota' : '')));
    else datos.append(n('small', 'Cancelada'));
    if (a.estado !== 'anulada' && dirige[a.id]) { const quien = n('span', ''); quien.className = 'cal-dirige'; quien.append(icono('unidad'), `Dirige ${dirige[a.id]}`); datos.append(quien); }
    const acciones = document.createElement('div'); acciones.className = 'acciones';
    if (a.estado !== 'anulada') {
      if (tipo === 'regular') {
        const link = n('a', 'Abrir reunión'); link.href = `#competencia/puntaje/${a.id}`; link.className = 'boton-volver'; acciones.append(link);
        // El historial de cuotas es de Directiva.
        if (a.cobra_cuota && admin()) { const q = n('a', 'Ver cuotas'); q.href = '#administracion/finanzas'; q.className = 'boton-volver'; acciones.append(q); }
      }
      if (admin()) acciones.append(boton('Editar', () => abrirEditor(a)), boton('Cancelar actividad', () => void cancelar(a)));
    }
    if (admin()) { const b = boton('Eliminar', () => void eliminar(a)); b.classList.add('cal-eliminar'); acciones.append(b); }
    card.append(datos, acciones); $('calAgenda').append(card);
  }
}
// Devuelve false si la pantalla se abandonó o se volvió a consultar mientras respondía la red.
async function cargar() {
  const actual = ++revision; bloquear(true); mensaje('');
  const base = fechaLocal(`${mes}-01`), fin = iso(new Date(base.getFullYear(), base.getMonth() + 1, 0));
  try {
    const [datos, catalogos, unidades] = await Promise.all([listarActividades(`${mes}-01`, fin), admin() ? obtenerOpcionesIntegrante() : Promise.resolve(opciones), obtenerTurnosAgenda(`${mes}-01`, fin).catch(() => ({}))]);
    if (actual !== revision) return false; lista = datos; dirige = unidades || {}; opciones = catalogos; pintar(); mensaje('');
  } catch (e) { if (actual === revision) mensaje(mensajeError(e, 'No se pudo cargar el calendario.')); }
  finally { if (actual === revision) bloquear(false); }
  return actual === revision;
}
// destino: 'turnos' abre esa pestaña, 'nueva' el formulario y una fecha muestra ese día.
export async function abrirCalendario(cuenta, destino = null) {
  perfil = cuenta; enTurnos = destino === 'turnos'; turnos.caja.hidden = !enTurnos; vista.querySelector('.cal-columnas').hidden = enTurnos;
  vista.querySelectorAll('.pestanas a').forEach((a, i) => { if ((i === 1) === enTurnos) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current'); });
  if (enTurnos) { $('calNueva').hidden = true; mensaje(''); return turnos.abrir(admin()); }
  dia = /^\d{4}-\d{2}-\d{2}$/.test(destino || '') && iso(fechaLocal(destino)) === destino ? destino : fechaHoy();
  mes = dia.slice(0, 7); $('calNueva').hidden = !admin();
  if (await cargar() && destino === 'nueva' && admin()) abrirEditor();
}
function destinos(valor = '') {
  const unidad = $('calDestinoTipo').value === 'unidad';
  const filas = unidad ? opciones.unidades : opciones.clases;
  $('calDestino').replaceChildren(...filas.map(f => { const o = n('option', f.nombre); o.value = unidad ? f.id_unidad : f.id_clase; return o; }));
  if (valor) $('calDestino').value = valor;
}
function ajustarTipo() {
  const tipo = $('calTipo').value, regular = tipo === 'regular', parcial = tipo === 'parcial', evento = tipo === 'evento';
  $('calFinCampo').hidden = !evento; $('calFin').disabled = !evento; $('calFin').required = evento; $('calFin').min = $('calDia').value;
  $('calDestinoCampos').hidden = !parcial; $('calDestino').disabled = !parcial; $('calDestino').required = parcial; $('calDestinoTipo').disabled = !parcial;
  $('calCobroCampo').hidden = !regular; $('calCobro').disabled = !regular;
  if (!regular) $('calCobro').checked = false;
}
function abrirEditor(a = null) {
  if (!admin() || ocupado) return;
  editor = a ? { ...a } : { id: crypto.randomUUID(), version: null };
  $('calForm').reset(); $('calTitulo').textContent = a ? 'Editar actividad' : 'Nueva actividad';
  $('calNombre').value = a?.nombre || ''; $('calDia').value = a?.fecha || dia || fechaHoy(); $('calHora').value = a?.hora || '09:00';
  $('calTipo').value = a?.tipo || 'regular'; $('calFin').value = a?.fecha_fin || $('calDia').value;
  $('calDestinoTipo').value = a?.destinatario_clase ? 'clase' : 'unidad'; destinos(a?.destinatario_unidad || a?.destinatario_clase);
  $('calCobro').checked = a?.cobra_cuota || false; $('calError').textContent = ''; ajustarTipo(); $('calDialogo').showModal(); void comprobarPeriodo();
}
// Solo avisa: la actividad puede programarse antes de crear su periodo.
async function comprobarPeriodo() {
  const fecha = $('calDia').value, regular = $('calTipo').value === 'regular'; $('calPeriodo').hidden = true;
  if (!fecha || !regular) return;
  const estado = await obtenerEstadoCiclo().catch(() => null);
  if (!estado || !editor || fecha !== $('calDia').value || $('calTipo').value !== 'regular') return;
  const periodo = periodoDe(estado.periodos, fecha);
  const texto = Number(fecha.slice(0, 4)) !== estado.anio ? `Esta fecha no pertenece al ciclo ${estado.anio}.`
    : !periodo ? 'Esta fecha no tiene un periodo.'
    : periodo.cerrado ? `El periodo «${periodo.nombre}» está cerrado.` : '';
  $('calPeriodo').textContent = texto; $('calPeriodo').hidden = !texto;
  if (!periodo && Number(fecha.slice(0, 4)) === estado.anio) { const enlace = n('a', 'Crear periodo'); enlace.href = `#periodos/${fecha}`; $('calPeriodo').append(' ', enlace); }
}
async function mutar(operacion, error) {
  const actual = revision; bloquear(true);
  try { await escribir(operacion); if (actual !== revision) return; await cargar(); }
  catch (e) { if (actual !== revision) return; if (esConflicto(e) && !await cargar()) return; mensaje(mensajeError(e, error)); }
  finally { if (actual === revision) bloquear(false); }
}
async function cancelar(a) {
  if (!admin() || ocupado) return;
  const actual = revision; bloquear(true);
  const cambios = dirige[a.id] ? recorrido((await obtenerTurnos().catch(() => null))?.turnos || [], a.id) : [];
  if (actual !== revision) return; bloquear(false);
  ventana.abrir({ titulo: `Cancelar ${a.nombre}`, accion: 'Cancelar actividad', salir: 'Volver', peligro: true,
    campos: [campo('motivo', 'Motivo', { required: true, minlength: 3, maxlength: 500 }), ...(cambios.length ? [listaCambios(cambios)] : []), ...(a.cobra_cuota ? [n('p', 'Los pagos recibidos quedarán como saldo a favor.')] : [])],
    guardar: async form => { await escribir(() => cancelarActividad(a, form.elements.motivo.value.trim())); void cargar(); }, alConflicto: () => void cargar() });
}
async function eliminar(a) {
  if (!admin() || ocupado) return;
  if (!confirm(`¿Eliminar «${a.nombre}»? También se quita su asistencia${dirige[a.id] ? ' y los turnos de programa se recorren' : ''}. Los pagos recibidos quedarán como saldo a favor.`)) return;
  await mutar(() => eliminarActividad(a), 'No se pudo eliminar.');
}
$('calForm').onsubmit = async e => {
  e.preventDefault(); if (!editor || ocupado) return;
  const actual = revision, fecha = $('calDia').value, tipo = $('calTipo').value;
  const actividad = { ...editor, fecha, hora: $('calHora').value, nombre: $('calNombre').value.trim(), tipo,
    fecha_fin: tipo === 'evento' ? $('calFin').value : fecha, cobra_cuota: tipo === 'regular' && $('calCobro').checked,
    destinatario_unidad: tipo === 'parcial' && $('calDestinoTipo').value === 'unidad' ? $('calDestino').value : null,
    destinatario_clase: tipo === 'parcial' && $('calDestinoTipo').value === 'clase' ? $('calDestino').value : null };
  bloquear(true); $('calError').textContent = '';
  try {
    await escribir(() => guardarActividad(actividad));
    if (actual !== revision) return; editor = null; $('calDialogo').close(); mes = fecha.slice(0, 7); dia = fecha; await cargar();
  } catch (e) { if (actual === revision) $('calError').textContent = mensajeError(e, 'No se pudo guardar. Inténtalo de nuevo.'); }
  finally { if (actual === revision) bloquear(false); }
};
function moverMes(delta) { if (ocupado) return; const base = fechaLocal(`${mes}-01`); base.setMonth(base.getMonth() + delta); mes = iso(base).slice(0, 7); dia = ''; void cargar(); }
$('calAnterior').onclick = () => moverMes(-1); $('calSiguiente').onclick = () => moverMes(1);
$('calHoy').onclick = () => { if (ocupado) return; mes = fechaHoy().slice(0, 7); dia = fechaHoy(); void cargar(); };
$('calTodo').onclick = () => { dia = ''; pintar(); };
$('calNueva').onclick = () => abrirEditor(); $('calDia').onchange = $('calTipo').onchange = () => { ajustarTipo(); void comprobarPeriodo(); }; $('calDestinoTipo').onchange = () => destinos();
$('calCerrar').onclick = () => { editor = null; $('calDialogo').close(); };
$('calDialogo').addEventListener('cancel', e => { if (ocupado) e.preventDefault(); else editor = null; });
alVolver(() => { if (perfil && !vista.hidden && !ocupado && !editor && !hayDialogo()) return enTurnos ? turnos.cargar() : cargar(); });
window.addEventListener('beforeunload', e => { if (editor || escritura) { e.preventDefault(); e.returnValue = ''; } });
