import {crearNodo as nodo} from '../lib/dom.js';
import {colorearNombre,colorearAvatar,ordenarIntegrantes} from '../lib/colores.js';
import { obtenerCuotas, enviarCuota, verificarCuenta, obtenerCobrosPorRevisar, resolverCobro } from '../services/cuotas.js';
import { localCuotas, guardarOperacion, recordarCuenta } from '../lib/cuotas-local.js';
import { vacio } from '../lib/vacio.js';
import { mensajeError } from '../lib/errores.js';
import { alVolver, hayDialogo } from '../lib/recarga.js';
const $ = id => document.getElementById(id);
const dinero = c => new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' }).format(c / 100);
const etiquetaPeriodo = p => p ? `${p.fecha} · ${p.hora?.slice(0, 5) || '09:00'} · ${p.nombre || 'Cobro anterior'}` : 'Actividad anterior';
const hoy = () => { const parts = new Intl.DateTimeFormat('en', { timeZone: 'America/Mexico_City', year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date()); return ['year', 'month', 'day'].map(t => parts.find(p => p.type === t).value).join('-'); };
const vista = document.createElement('section'); vista.id = 'vistaCuotas'; vista.className = 'vista'; vista.hidden = true;
vista.innerHTML = `
 <p id="cuCumplimiento" hidden></p><p id="cuEstado" class="aviso" role="status"></p>
 <nav class="cu-secciones" aria-label="Secciones de cuotas"><button id="cuTabCobro" class="boton-volver" aria-pressed="true">Cobro</button><button id="cuTabHistorial" class="boton-volver" aria-pressed="false">Historial</button><button id="cuTabBitacora" class="boton-volver" aria-pressed="false" hidden>Bitácora</button></nav>
 <section id="cuPendientes" class="tarjeta-panel cu-panel" hidden><h2>Por enviar</h2><div id="cuCola"></div></section>
 <section id="cuRevision" class="tarjeta-panel cu-panel" hidden><h2>Cobros por revisar</h2><div id="cuRevisionLista"></div></section>
 <div id="cuVistaCobro"><section id="cuCalendario" class="tarjeta-panel cu-panel" hidden><h2>Actividades</h2><a href="#calendario" class="boton-volver">Abrir calendario</a></section>
 <section class="tarjeta-panel cu-panel"><div class="cu-form"><label>Actividad<select id="cuPeriodo"></select></label><label id="cuUnidadCampo">Unidad<select id="cuUnidad"></select></label></div>
 <div class="tabla-caja cu-scroll"><table class="cu-tabla"><caption>Registro de cuotas</caption><thead><tr><th>Integrante</th><th>Aplicado</th><th id="cuSaldoCabecera">Saldo a favor</th><th>Registro</th></tr></thead><tbody id="cuLista"></tbody><tfoot id="cuTotales"></tfoot></table></div>
 <p id="cuVacio"></p><button id="cuGuardar" class="boton-principal" hidden>Guardar pagos marcados</button><button id="cuCerrar" class="boton-volver" hidden>Cerrar cobro de unidad</button><p id="cuCierreEstado" role="status"></p></section>
 </div>
 <section id="cuVistaHistorial" class="tarjeta-panel cu-panel" hidden>
  <div class="barra-seccion filtros"><label id="cuHistUnidadCampo">Unidad<select id="cuHistUnidad"></select></label><div class="segmentos" role="group" aria-label="Vistas del historial"><button id="cuPorUnidad" class="boton-volver" aria-pressed="true">Por unidad</button><button id="cuPorIntegrante" class="boton-volver" aria-pressed="false">Por integrante</button></div></div>
  <h2 id="cuMiUnidad"></h2>
  <div id="cuHistMatriz" class="tabla-caja cu-scroll" tabindex="0" role="region" aria-label="Cuotas por unidad"><table id="cuMatriz" class="cu-tabla cu-matriz"></table></div>
  <div id="cuHistVacio"></div><div id="cuHistDirectorio" hidden><label>Buscar integrante<input id="cuBuscar" type="search" placeholder="Nombre del integrante"></label><div id="cuIntegrantes" class="cu-integrantes"></div></div>
  <div id="cuHistDetalle" hidden><button id="cuHistVolver" class="boton-volver">← Integrantes</button><div class="barra-seccion"><h2 id="cuHistNombre"></h2><button id="cuAbono" class="boton-principal" type="button">Registrar abono</button></div><div id="cuIngresosVacio"></div><div id="cuIngresosTabla" class="tabla-caja cu-scroll"><table class="cu-tabla"><thead><tr><th>Fecha</th><th>Importe</th><th>Aplicado a</th><th>Registró</th><th><span class="sr-only">Acciones</span></th></tr></thead><tbody id="cuHistorial"></tbody></table></div></div>
 </section>
 <section id="cuAuditoria" class="tarjeta-panel cu-panel" hidden><h2>Bitácora de cambios</h2><div class="tabla-caja cu-scroll"><table class="cu-tabla"><thead><tr><th>Fecha</th><th>Registró</th><th>Movimiento</th><th>Integrante / actividad</th><th>Motivo</th></tr></thead><tbody id="cuBitacora"></tbody></table></div></section>
 <dialog id="cuDialogo" class="cu-dialogo"><form id="cuFormulario"><h2 id="cuTitulo"></h2>
 <label id="cuMontoCampo">Importe recibido ($)<input id="cuMonto" type="number" min="0.01" max="100000" step="0.01" required></label>
 <label id="cuFechaCampo">Fecha de recepción<input id="cuFechaPago" type="date" required></label>
 <fieldset id="cuAplicar"><legend>Aplicar a</legend><div id="cuOpciones"></div></fieldset><p id="cuSobra" role="status" hidden></p>
 <label>Nota / motivo<input id="cuNota" maxlength="500"></label>
 <p id="cuError" role="alert"></p><div class="acciones"><button id="cuCancelar" type="button" class="boton-volver">Cancelar</button><button class="boton-principal">Guardar</button></div></form></dialog>`;
$('aplicacion').append(vista);
let cuenta, perfil, local, revision = 0, ocupado = false, guardando = false, enviando = false, editando = null;
const marcados = new Set();
let seleccionPeriodo = '', seleccionUnidad = '';
let pestaña = 'cobro', historialVista = 'unidad', historialUsuario = null;
function cambiaFiltro() {
  if (marcados.size && !confirm('¿Descartar los pagos marcados sin guardar?')) {
    $('cuPeriodo').value = seleccionPeriodo; $('cuUnidad').value = seleccionUnidad; return;
  }
  marcados.clear(); pintar();
}
const admin = () => perfil?.rol === 'directiva';
const cobra = () => ['directiva', 'capitan', 'subcapitan'].includes(perfil?.rol);
function mensaje(t) { $('cuEstado').textContent = t; }
function boton(t, fn) { const b = nodo('button', t); b.type = 'button'; b.className = 'boton-volver'; b.addEventListener('click', fn); return b; }
function opciones(select, rows, value, label) {
  const anterior = select.value; select.replaceChildren(...rows.map(r => { const o = nodo('option', label(r)); o.value = value(r); return o; }));
  if (rows.some(r => value(r) === anterior)) select.value = anterior;
}
// «ocupado» incluye consultas, que se descartan al salir; solo un envío o un guardado lo impide.
export function puedeSalirCuotas() { return !enviando && !guardando && ((!marcados.size && !editando) || confirm('¿Salir sin guardar los cambios?')); }
export function reiniciarCuotas() {
  revision++; cuenta = null; perfil = null; local = null; marcados.clear(); editando = null; ocupado = false; guardando = false; enviando = false;
  pestaña = 'cobro'; historialVista = 'unidad'; historialUsuario = null;
  $('cuBuscar').value = ''; $('cuDialogo').close(); $('cuFormulario').reset();
  for (const id of ['cuLista', 'cuHistorial', 'cuCola', 'cuBitacora', 'cuPeriodo', 'cuUnidad', 'cuHistUnidad', 'cuMatriz', 'cuIntegrantes', 'cuHistNombre', 'cuMiUnidad', 'cuEstado', 'cuOpciones', 'cuTitulo', 'cuError', 'cuVacio']) $(id).replaceChildren();
  for (const id of ['cuCalendario', 'cuGuardar', 'cuAuditoria', 'cuPendientes', 'cuRevision']) $(id).hidden = true;
}
export async function pendientesCuotas(id) { return id ? (await localCuotas(id)).cola.length : 0; }
function pintar() {
  const p = local?.panel; if (!p) return;
  $('cuSaldoCabecera').hidden=!admin();$('cuTabHistorial').hidden=!admin();$('cuCumplimiento').hidden=cobra();$('cuCumplimiento').textContent=p.cumplimiento==null?'Sin cuotas asignadas':`Cumplimiento de cuotas: ${p.cumplimiento}%`;
  $('cuCalendario').hidden = !admin(); $('cuUnidadCampo').hidden = !admin();
  $('cuGuardar').hidden = !cobra(); $('cuGuardar').disabled = ocupado || !marcados.size;
  const actuales = p.periodos.filter(x => !x.legado && x.fecha <= hoy());
  const visibles = admin() || !cobra() ? p.periodos : actuales.filter(p => p.fecha === actuales[0]?.fecha);
  opciones($('cuPeriodo'), visibles, r => r.id, etiquetaPeriodo);
  opciones($('cuUnidad'), [{ id: '', nombre: 'Todas las unidades' }, ...[...new Map(p.integrantes.map(u => [u.id_unidad || 'sin-unidad', { id: u.id_unidad || 'sin-unidad', nombre: u.unidad }])).values()]], r => r.id, r => r.nombre);
  seleccionPeriodo = $('cuPeriodo').value; seleccionUnidad = $('cuUnidad').value;
  const unidades = [...new Map(p.integrantes.map(u => [u.id_unidad || 'sin-unidad', { id: u.id_unidad || 'sin-unidad', nombre: u.unidad }])).values()];
  opciones($('cuHistUnidad'), unidades, u => u.id, u => u.nombre);
  $('cuLista').replaceChildren();
  const usuarios = p.integrantes.filter(u => !$('cuUnidad').value || (u.id_unidad || 'sin-unidad') === $('cuUnidad').value);
  const periodo = p.periodos.find(x => x.id === $('cuPeriodo').value);
  for (const u of [...usuarios].sort(ordenarIntegrantes)) {
    const cargo = p.cargos.find(c => c.id_usuario === u.id_usuario && c.periodo === periodo?.id);
    const pendientes = local.cola.filter(o => o.datos.id_usuario === u.id_usuario);
    const pendiente = pendientes.some(o => o.revisar || o.error || o.accion !== 'pago' || o.datos.importe !== 1000 || o.datos.periodos?.length !== 1 || o.datos.periodos.includes(periodo?.id));
    const fila = document.createElement('tr'); fila.append(colorearNombre(nodo('th', u.nombre),u.id_usuario), nodo('td', cargo ? dinero(cargo.pagado) : '—'));if(admin())fila.append(nodo('td',dinero(u.saldo)));
    const acciones = document.createElement('td'); acciones.className = 'cu-acciones';
    if (pendiente) acciones.append(nodo('span', 'Por enviar'));
    else if (cobra()) {
      if (cargo && !cargo.cerrado && cargo.pagado === 0 && periodo.fecha <= hoy() && !periodo.legado) {
        const label = document.createElement('label'); const check = document.createElement('input'); check.type = 'checkbox'; check.checked = marcados.has(u.id_usuario); check.disabled = ocupado;
        check.addEventListener('change', () => { check.checked ? marcados.add(u.id_usuario) : marcados.delete(u.id_usuario); pintar(); });
        label.append(check, document.createTextNode(' Recibí $10')); acciones.append(label);
      } else acciones.append(nodo('span', cargo?.pagado >= cargo?.importe ? 'Pagado' : 'Pendiente'));
      if (admin() && !pendientes.length) { const b = boton('Abono', () => abrir('pago', u)); b.disabled = ocupado; acciones.append(b); }
    } else acciones.append(nodo('span', cargo?.pagado >= cargo?.importe ? 'Pagado' : 'Pendiente'));
    fila.append(acciones); $('cuLista').append(fila);
  }
  $('cuTotales').replaceChildren();const pie=nodo('tr','');pie.append(nodo('th','Total'),nodo('td',dinero(p.cargos.filter(c=>c.periodo===periodo?.id&&usuarios.some(u=>u.id_usuario===c.id_usuario)).reduce((a,c)=>a+c.pagado,0))));if(admin())pie.append(nodo('td',dinero(usuarios.reduce((a,u)=>a+(u.saldo||0),0))));pie.append(nodo('td',''));$('cuTotales').append(pie);
  const grupo = admin() ? $('cuUnidad').value : (perfil.id_unidad || 'sin-unidad');
  const cargosUnidad = p.cargos.filter(c => c.periodo === periodo?.id && (c.id_unidad || 'sin-unidad') === grupo);
  const cerrado = cargosUnidad.length && cargosUnidad.every(c => c.cerrado);
  $('cuCerrar').hidden = !cobra() || !grupo || !cargosUnidad.length || Boolean(cerrado);
  $('cuCerrar').disabled = ocupado || guardando || !navigator.onLine || Boolean(local.cola.length) || Boolean(marcados.size) || cargosUnidad.some(c => typeof c.cerrado !== 'boolean');
  $('cuCierreEstado').textContent = cerrado ? 'Cobro de unidad cerrado' : cobra() && grupo && cargosUnidad.length && !navigator.onLine ? 'Necesitas conexión para cerrar el cobro.' : '';
  $('cuVacio').textContent = !p.integrantes.length ? 'Aún no hay cuotas asignadas.' : !periodo ? 'Aún no hay actividades con cobro.' : '';
  $('cuPendientes').hidden = !local.cola.length; $('cuCola').replaceChildren();
  for (const o of local.cola) {
    const u = p.integrantes.find(x => x.id_usuario === o.datos.id_usuario);
    const div = nodo('div', `${u?.nombre || 'Actividad'} · ${({ pago: 'Abono', saldo: 'Saldo', corregir: 'Corrección', anular: 'Anulación', cerrar: 'Cierre' })[o.accion] || o.accion} ${o.datos.importe ? dinero(o.datos.importe) : ''} · ${o.error ? mensajeError({ message: o.error }, 'No se pudo enviar.') : 'Se enviará al recuperar la conexión.'}`);
    if (o.error && o.revisar) {
      div.append(boton('Descartar', async () => {
        if (ocupado || !navigator.onLine) return mensaje('Necesitas conexión para descartar este registro.');
        if (!confirm('¿Descartar este movimiento? Si el dinero no aparece en el historial, tendrás que registrarlo otra vez.')) return;
        await localCuotas(cuenta, d => {
          const posicion = d.cola.findIndex(x => x.id === o.id);
          for (const posterior of d.cola.slice(posicion + 1)) if (posterior.datos.id_usuario === o.datos.id_usuario) {
            posterior.revisar = true; posterior.error = 'Se descartó un movimiento anterior. Revísalo y regístralo de nuevo si falta.';
          }
          d.cola = d.cola.filter(x => x.id !== o.id);
        }); await cargar();
      }));
    }
    $('cuCola').append(div);
  }
  $('cuTabBitacora').hidden = !admin();
  $('cuBitacora').replaceChildren();
  if (admin()) for (const e of p.bitacora || []) {
    const tr = document.createElement('tr');
    const accion = { pago: 'Pago', saldo: 'Saldo aplicado', corregir: 'Corrección', anular: 'Anulación', cerrar: 'Cierre de cobro', reabrir: 'Reapertura' }[e.accion] || e.accion;
    tr.append(nodo('td', new Date(e.fecha).toLocaleString('es-MX')), nodo('td', e.autor), nodo('td', accion), nodo('td', p.integrantes.find(u => u.id_usuario === e.id_usuario)?.nombre || (e.periodo ? `${etiquetaPeriodo(p.periodos.find(x => x.id === e.periodo))} · ${p.integrantes.find(u => (u.id_unidad || 'sin-unidad') === e.unidad)?.unidad || e.unidad}` : 'Actividad')), nodo('td', e.motivo || '—'));
    $('cuBitacora').append(tr);
  }
  pintarSecciones(); pintarVistaHistorial();
}
function pintarSecciones() {
  if (pestaña !== 'cobro' && !admin()) pestaña = 'cobro';
  $('cuVistaCobro').hidden = pestaña !== 'cobro'||!cobra();
  $('cuVistaHistorial').hidden = pestaña !== 'historial';
  $('cuAuditoria').hidden = pestaña !== 'bitacora' || !admin();
  for (const [id, valor] of [['cuTabCobro', 'cobro'], ['cuTabHistorial', 'historial'], ['cuTabBitacora', 'bitacora']]) $(id).setAttribute('aria-pressed', String(pestaña === valor));
}
function cambiarSeccion(valor) {
  if (!puedeSalirCuotas()) return;
  marcados.clear(); pestaña = valor; pintar();
}
function pintarVistaHistorial() {
  const p = local?.panel; if (!p||!admin()){ $('cuMatriz').replaceChildren();$('cuHistorial').replaceChildren();$('cuIntegrantes').replaceChildren();return;}
  const individual = !cobra();
  if (individual) { historialVista = 'integrante'; historialUsuario = p.integrantes[0]?.id_usuario || null; }
  $('cuPorUnidad').hidden = individual; $('cuPorIntegrante').hidden = individual;
  $('cuHistUnidadCampo').hidden = !admin() || Boolean(historialUsuario);
  $('cuMiUnidad').textContent = !admin() && !individual ? (p.integrantes[0]?.unidad || '') : '';
  $('cuMiUnidad').hidden = !$('cuMiUnidad').textContent;
  $('cuPorUnidad').setAttribute('aria-pressed', String(historialVista === 'unidad'));
  $('cuPorIntegrante').setAttribute('aria-pressed', String(historialVista === 'integrante'));
  $('cuHistMatriz').hidden = historialVista !== 'unidad';
  $('cuHistDirectorio').hidden = historialVista !== 'integrante' || Boolean(historialUsuario);
  $('cuHistDetalle').hidden = !historialUsuario;
  $('cuHistVolver').hidden = individual;
  const hayDatos = p.integrantes.length > 0;
  $('cuHistVacio').replaceChildren(...(hayDatos ? [] : [vacio('dinero', 'Aún no hay cuotas', '', { texto: 'Ir al calendario', href: '#calendario' })]));
  if (!hayDatos) { $('cuHistMatriz').hidden = $('cuHistDirectorio').hidden = $('cuHistUnidadCampo').hidden = true; }
  const usuarios = p.integrantes.filter(u => !admin() || (u.id_unidad || 'sin-unidad') === $('cuHistUnidad').value);
  const periodos = p.periodos.slice().reverse().filter(periodo => p.cargos.some(c => c.periodo === periodo.id && usuarios.some(u => u.id_usuario === c.id_usuario)));
  $('cuMatriz').replaceChildren();
  const head = document.createElement('thead'), cabecera = document.createElement('tr');
  for (const titulo of ['Integrante', ...periodos.map(etiquetaPeriodo), 'Total aplicado']) { const th = nodo('th', titulo); th.scope = 'col'; cabecera.append(th); }
  head.append(cabecera); $('cuMatriz').append(head);
  const body = document.createElement('tbody');
  for (const u of [...usuarios].sort(ordenarIntegrantes)) {
    const fila = document.createElement('tr'), nombre = nodo('th', u.nombre); nombre.scope = 'row';colorearNombre(nombre,u.id_usuario); fila.append(nombre); let total = 0;
    for (const periodo of periodos) {
      const cargo = p.cargos.find(c => c.periodo === periodo.id && c.id_usuario === u.id_usuario);
      const td = nodo('td', cargo ? dinero(cargo.pagado) : '—');
      if (cargo) { total += cargo.pagado; td.title = `${dinero(cargo.pagado)} de ${dinero(cargo.importe)}`; td.dataset.estado = cargo.pagado >= cargo.importe ? 'pagado' : 'pendiente'; }
      fila.append(td);
    }
    fila.append(nodo('td', dinero(total))); body.append(fila);
  }
  if (!usuarios.length) { const row = document.createElement('tr'), td = nodo('td', 'Aún no hay integrantes en esta unidad.'); td.colSpan = periodos.length + 2; row.append(td); body.append(row); }
  $('cuMatriz').append(body);const foot=document.createElement('tfoot'),tr=nodo('tr','');tr.append(nodo('th','Total'));let general=0;for(const periodo of periodos){const total=p.cargos.filter(c=>c.periodo===periodo.id&&usuarios.some(u=>u.id_usuario===c.id_usuario)).reduce((a,c)=>a+c.pagado,0);general+=total;tr.append(nodo('td',dinero(total)));}tr.append(nodo('td',dinero(general)));foot.append(tr);$('cuMatriz').append(foot);
  const buscar = $('cuBuscar').value.toLocaleLowerCase('es').normalize('NFD').replace(/[\u0300-\u036f]/g, '');
  const encontrados = usuarios.filter(u => u.nombre.toLocaleLowerCase('es').normalize('NFD').replace(/[\u0300-\u036f]/g, '').includes(buscar));
  $('cuIntegrantes').replaceChildren();
  for (const u of [...encontrados].sort(ordenarIntegrantes)) {
    const b = boton('', () => { historialUsuario = u.id_usuario; pintarVistaHistorial(); $('cuHistNombre').focus(); }); b.className = 'cu-integrante';
    const avatar = nodo('span', u.nombre.split(/\s+/).slice(0, 2).map(n => n[0]).join('')); avatar.className = 'cu-avatar';colorearAvatar(avatar,u.id_usuario,u); avatar.setAttribute('aria-hidden', 'true');
    const texto = nodo('span', ''); texto.append(colorearNombre(nodo('strong', u.nombre),u.id_usuario), nodo('small', u.unidad)); b.append(avatar, texto); $('cuIntegrantes').append(b);
  }
  if (!encontrados.length) $('cuIntegrantes').append(vacio('buscar', 'Sin resultados', 'Prueba con otro nombre.'));
  $('cuHistNombre').textContent = p.integrantes.find(u => u.id_usuario === historialUsuario)?.nombre || '';
  $('cuHistNombre').tabIndex = -1;colorearNombre($('cuHistNombre'),historialUsuario);
  pintarHistorial();
}
function pintarHistorial() {
  const p = local?.panel; if (!p) return;
  const id = historialUsuario; $('cuHistorial').replaceChildren();$('cuAbono').hidden=!admin();$('cuAbono').disabled=ocupado||local.cola.some(o=>o.datos.id_usuario===id);
  const ingresos = p.ingresos.filter(i => i.id_usuario === id);
  $('cuIngresosTabla').hidden = !ingresos.length; $('cuIngresosVacio').replaceChildren(...(ingresos.length ? [] : [vacio('dinero', 'Aún no hay pagos registrados')]));
  for (const i of ingresos) {
    const tr = document.createElement('tr');
    const aplicadas = p.aplicaciones.filter(a => a.ingreso === i.id).map(a => etiquetaPeriodo(p.periodos.find(x => x.id === a.periodo)));
    tr.append(nodo('td', i.fecha), nodo('td', dinero(i.importe)), nodo('td', aplicadas.join(' · ') || (i.anulado ? 'Anulado' : 'Saldo a favor')), nodo('td', `${i.registrado_por}${i.anulado ? ' · Anulado' : ''}`));
    const td = document.createElement('td');
    if (admin() && !i.anulado && !local.cola.some(o => o.datos.id_usuario === id)) {
      const u = p.integrantes.find(x => x.id_usuario === id);
      td.append(boton('Corregir', () => abrir('corregir', u, i)), boton('Anular', () => abrir('anular', u, i)));
    }
    tr.append(td); $('cuHistorial').append(tr);
  }
}
function abrir(accion, u, ingreso) {
  if (ocupado) return;
  editando = { accion, u, ingreso }; $('cuFormulario').reset(); $('cuError').textContent = '';
  $('cuTitulo').textContent = `${{ pago: 'Registrar abono', saldo: 'Aplicar saldo', corregir: 'Corregir ingreso', anular: 'Anular ingreso' }[accion]} · ${u.nombre}`;
  $('cuMontoCampo').hidden = !['pago', 'corregir'].includes(accion); $('cuMonto').disabled = $('cuMontoCampo').hidden;
  $('cuMonto').value = ingreso ? ingreso.importe / 100 : 10;
  $('cuFechaCampo').hidden = accion !== 'pago'; $('cuFechaPago').disabled = accion !== 'pago'; $('cuFechaPago').value = hoy(); $('cuFechaPago').max = hoy();
  $('cuAplicar').hidden = !['pago', 'saldo'].includes(accion); $('cuNota').required = ['anular', 'corregir'].includes(accion); $('cuNota').minLength = $('cuNota').required ? 3 : 0;
  $('cuOpciones').replaceChildren();
  for (const p of local.panel.periodos.slice().reverse()) {
    const c = local.panel.cargos.find(c => c.periodo === p.id && c.id_usuario === u.id_usuario);
    if (!c || c.pagado >= c.importe) continue;
    const label = document.createElement('label'), check = document.createElement('input'); check.type = 'checkbox'; check.value = p.id; check.dataset.pendiente = c.importe - c.pagado; check.checked = p.id === $('cuPeriodo').value;
    label.append(check, document.createTextNode(` ${etiquetaPeriodo(p)} · pendiente ${dinero(c.importe - c.pagado)}`)); $('cuOpciones').append(label);
  }
  pintarSobrante(); $('cuDialogo').showModal();
}
function pintarSobrante() {
  const aplicado = [...$('cuOpciones').querySelectorAll('input:checked')].reduce((s, c) => s + Number(c.dataset.pendiente), 0);
  const sobra = editando?.accion === 'pago' ? Math.round(Number($('cuMonto').value) * 100) - aplicado : 0;
  $('cuSobra').hidden = !(sobra > 0); $('cuSobra').textContent = sobra > 0 ? `Saldo a favor: ${dinero(sobra)}` : '';
}
$('cuFormulario').addEventListener('input', pintarSobrante);
const motivos = { fuera_plazo: 'Se envió fuera del plazo de tres días.', reunion_cancelada: 'La reunión se canceló.', reunion_cerrada: 'La reunión ya estaba cerrada.', periodo_cerrado: 'El periodo ya estaba cerrado.', abono_previo: 'Ya había abonado una parte.', integrante: 'Ya no tenía esta cuota en esa unidad.' };
function pintarRevision(cobros) {
  $('cuRevision').hidden = !cobros.length;
  $('cuRevisionLista').replaceChildren(...cobros.map(c => {
    const fila = nodo('div', ''), datos = nodo('div', ''), acciones = nodo('div', ''); fila.className = 'cu-revision'; acciones.className = 'acciones'; fila.dataset.cobro = c.id;
    const fecha = new Date(`${c.fecha}T12:00:00Z`).toLocaleDateString('es-MX', { day: 'numeric', month: 'short', timeZone: 'UTC' });
    datos.append(colorearNombre(nodo('strong', c.nombre), c.id_usuario), nodo('span', `${dinero(c.importe)} · ${c.reunion}, ${fecha}`),
      nodo('small', `Cobró ${c.cobro}. ${motivos[c.motivo] || ''}${c.ya_pagada ? ' Esa cuota ya aparece pagada.' : ''}`));
    const registrar = boton(c.ya_pagada ? 'Dejar a favor' : 'Registrar pago', () => resolver(c, 'aplicar')); registrar.className = 'boton-principal';
    acciones.append(registrar, boton('Descartar', () => resolver(c, 'descartar'))); fila.append(datos, acciones); return fila;
  }));
}
async function resolver(cobro, accion) {
  if (ocupado) return;
  if (!navigator.onLine) return mensaje('Necesitas conexión para revisar este cobro.');
  if (accion === 'descartar' && !confirm(`¿Descartar el cobro de ${cobro.nombre}? No se registrará el dinero.`)) return;
  const rev = revision; ocupado = enviando = true; $('cuRevisionLista').querySelectorAll('button').forEach(b => { b.disabled = true; });
  let texto = accion === 'aplicar' ? 'Pago registrado.' : 'Cobro descartado.';
  try { await resolverCobro(cobro.id, accion); }
  catch (error) { texto = mensajeError(error, 'No se pudo resolver el cobro.'); }
  finally { if (rev === revision) ocupado = enviando = false; }
  if (rev !== revision) return;
  try { await cargar(); } catch { $('cuRevisionLista').querySelectorAll('button').forEach(b => { b.disabled = false; }); }
  if (rev === revision) mensaje(texto);
}
async function cargar() {
  const rev = revision, id = cuenta, propietario = perfil;
  const [panel, cobros] = await Promise.all([obtenerCuotas(), admin() ? obtenerCobrosPorRevisar().catch(error => { console.error(error); return []; }) : []]);
  if (rev !== revision) return;
  pintarRevision(cobros);
  const actual = await localCuotas(id, d => { d.panel = panel; d.perfil = propietario; d.actualizado = Date.now(); });
  if (rev !== revision) return;
  local = actual;
  recordarCuenta(id); pintar();
}
export async function abrirCuotas(p, id) {
  perfil = p; cuenta = id; const rev = ++revision;
  try { const actual = await localCuotas(id); if (rev !== revision) return; local = actual;
    if (navigator.onLine) { await cargar(); if (rev !== revision) return; await sincronizar(); }
    else { pintar(); mensaje(local.panel ? 'Sin conexión. Los abonos se enviarán después.' : 'Abre las cuotas con conexión al menos una vez.'); }
  } catch (error) { if (rev === revision) mensaje(mensajeError(error, 'No se pudieron cargar las cuotas.')); }
}
async function sincronizar() {
  if (!cuenta || ocupado || !navigator.onLine) return;
  ocupado = true; const rev = revision, id = cuenta; pintar();
  try {
    await verificarCuenta(id);
    const d = await localCuotas(id);
    if (rev !== revision) return;
    enviando = d.cola.some(o => !o.revisar);
    const bloqueados = new Set();
    for (const o of d.cola) {
      if (rev !== revision) return;
      if (o.revisar) { if (o.accion === 'cerrar') break; bloqueados.add(o.datos.id_usuario); continue; }
      if (bloqueados.has(o.datos.id_usuario)) {
        await localCuotas(id, d => { const item = d.cola.find(x => x.id === o.id); if (item) { item.revisar = true; item.error = 'Un movimiento anterior de este integrante necesita revisión.'; } });
        continue;
      }
      try {
        await enviarCuota(o);
        await localCuotas(id, d => { d.cola = d.cola.filter(x => x.id !== o.id); });
      } catch (e) {
        const revisar = ['40001', '42501', '22023', '23505', '22P02'].includes(e.code);
        await localCuotas(id, d => { const item = d.cola.find(x => x.id === o.id); if (item) { item.error = e.message || 'Se volverá a enviar.'; item.revisar = revisar; } });
        bloqueados.add(o.datos.id_usuario);
        if (!revisar || o.accion === 'cerrar') break;
      }
    }
    if (rev !== revision) return;
    enviando = false;
    await cargar();
    if (rev === revision) mensaje(local.cola.length ? 'Hay movimientos por enviar.' : '');
    return rev === revision;
  } catch (e) { if (rev === revision) { const actual = await localCuotas(id); if (rev !== revision) return; local = actual; mensaje(mensajeError(e, 'Los movimientos siguen guardados en este dispositivo.')); } }
  finally { if (rev === revision) { ocupado = enviando = false; pintar(); } }
}
async function guardar(accion, datos) {
  if (local?.cola.some(o => o.accion === 'cerrar')) throw new Error('Hay un cierre por enviar. Espera a que termine.');
  if (!cuenta || !local?.panel) throw new Error('Abre las cuotas con conexión al menos una vez.');
  local = await guardarOperacion(cuenta, { id: crypto.randomUUID(), accion, datos: { id_ciclo: local.panel.id_ciclo, epoca: local.panel.epoca, ...datos }, guardado: new Date().toISOString() });
  mensaje(navigator.onLine ? 'Guardando…' : 'Guardado. Se enviará al recuperar la conexión.');
}
$('cuFormulario').addEventListener('submit', async e => {
  e.preventDefault(); if (ocupado || guardando || !editando) return;
  guardando = true;
  try {
    const { accion, u, ingreso } = editando;
    await guardar(accion, { id_usuario: u.id_usuario, version: u.version, importe: Math.round(Number($('cuMonto').value) * 100), fecha: $('cuFechaPago').value, periodos: [...$('cuOpciones').querySelectorAll('input:checked')].map(c => c.value), nota: $('cuNota').value.trim(), motivo: $('cuNota').value.trim(), ingreso: ingreso?.id || null });
    editando = null; $('cuDialogo').close(); pintar(); await sincronizar();
  } catch (e) { $('cuError').textContent = mensajeError(e); }
  finally { guardando = false; pintar(); }
});
$('cuCancelar').onclick = () => { editando = null; $('cuDialogo').close(); };
$('cuDialogo').addEventListener('cancel', () => { editando = null; });
$('cuGuardar').onclick = async () => {
  if (ocupado || guardando || !marcados.size) return;
  guardando = true;
  $('cuGuardar').disabled = true;
  try {
    const periodo = local.panel.periodos.find(p => p.id === $('cuPeriodo').value);
    for (const id of [...marcados]) { const u = local.panel.integrantes.find(u => u.id_usuario === id); await guardar('pago', { id_usuario: id, version: u.version, importe: 1000, fecha: periodo.fecha, periodos: [periodo.id] }); marcados.delete(id); }
    pintar(); await sincronizar();
  } catch (e) { mensaje(mensajeError(e)); pintar(); }
  finally { guardando = false; pintar(); }
};
$('cuCerrar').onclick = async () => {
  if (ocupado || guardando || !navigator.onLine || local.cola.length || marcados.size) return;
  const periodo = $('cuPeriodo').value, unidad = admin() ? $('cuUnidad').value : (perfil.id_unidad || 'sin-unidad');
  const cargos = local.panel.cargos.filter(c => c.periodo === periodo && (c.id_unidad || 'sin-unidad') === unidad);
  if (!cargos.length || cargos.some(c => c.cerrado || typeof c.cerrado !== 'boolean')) return;
  if (!confirm('¿Cerrar el cobro de esta unidad? Se aplicará el saldo a favor a las cuotas pendientes.')) return;
  guardando = true;
  try {
    await guardar('cerrar', { periodo, unidad, versiones: Object.fromEntries(cargos.map(c => [c.id_usuario, local.panel.integrantes.find(u => u.id_usuario === c.id_usuario)?.version])) });
    await sincronizar();
  } catch (e) { mensaje(mensajeError(e)); }
  finally { guardando = false; pintar(); }
};
$('cuPeriodo').onchange = cambiaFiltro;
$('cuUnidad').onchange = cambiaFiltro;
$('cuTabCobro').onclick = () => cambiarSeccion('cobro');
$('cuTabHistorial').onclick = () => {if(admin())cambiarSeccion('historial');};
$('cuTabBitacora').onclick = () => { if (admin()) cambiarSeccion('bitacora'); };
$('cuPorUnidad').onclick = () => { historialVista = 'unidad'; historialUsuario = null; pintarVistaHistorial(); };
$('cuPorIntegrante').onclick = () => { historialVista = 'integrante'; historialUsuario = null; pintarVistaHistorial(); };
$('cuHistUnidad').onchange = () => { historialUsuario = null; pintarVistaHistorial(); };
$('cuBuscar').oninput = pintarVistaHistorial;
$('cuHistVolver').onclick = () => { historialUsuario = null; pintarVistaHistorial(); };

// Envía lo pendiente y vuelve a consultar sin que nadie tenga que pulsar un botón.
const libre = () => cuenta && vista.offsetParent && !ocupado && !guardando && !marcados.size && !editando && !hayDialogo();
alVolver(() => { if (libre()) return sincronizar(); });
setInterval(() => { if (libre() && navigator.onLine && local?.cola.some(o => !o.revisar)) void sincronizar(); }, 30000);
window.addEventListener('offline', () => { if (cuenta && vista.offsetParent) { mensaje('Sin conexión. Los abonos se enviarán después.'); pintar(); } });
window.addEventListener('beforeunload', e => { if (marcados.size || editando) { e.preventDefault(); e.returnValue = ''; } });

export async function abrirHistorialFinanciero(p,id,contenedor){
 if(p.rol!=='directiva')return;
 contenedor.append(vista);vista.classList.add('cu-embebido');vista.hidden=false;pestaña='historial';
 await abrirCuotas(p,id);
}

$('cuAbono').onclick=()=>{const u=local?.panel?.integrantes.find(u=>u.id_usuario===historialUsuario);if(admin()&&u)abrir('pago',u);};
