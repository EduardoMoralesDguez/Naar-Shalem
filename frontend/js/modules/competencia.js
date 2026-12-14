import {obtenerPeriodosCiclo} from '../services/periodos.js';
import {mostrarPublicaciones} from './publicaciones.js';
import {contenidoPeriodos,crearGestionPeriodos} from './periodos.js';
import {crearNodo as node} from '../lib/dom.js';
import {abrirHistorialFinanciero,puedeSalirCuotas} from './cuotas.js';
import {controlesReunion} from '../lib/captura-reunion.js';
import {navegacionCompetencia,permisosNavegacion,navegacionAdministracion} from '../lib/competencia-nav.js';
import {obtenerCompetenciaLocal as obtenerCompetencia,guardarCompetenciaLocal as guardarCompetencia,iniciarCompetenciaLocal,actualizarCompetenciaCompleta,estadoCompetenciaLocal,descartarPuntaje,prepararReuniones} from '../services/competencia-local.js';
import {periodoDe} from '../lib/ciclo.js';
import {invalidarCiclo} from '../services/ciclo.js';
import {colorearNombre,ordenarIntegrantes} from '../lib/colores.js';
import {vacio} from '../lib/vacio.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
const $=id=>document.getElementById(id);
const vista=document.createElement('section');vista.id='vistaCompetencia';vista.className='vista';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Competencia</h1><span id="cpCiclo" class="cp-separador"></span></header>
<p id="cpMensaje" class="aviso" role="status"></p>
${navegacionCompetencia('inicio',true)}
<nav id="cpAdminNav" class="pestanas admin-nav" aria-label="Administración" hidden>${navegacionAdministracion('criterios',true)}</nav>
<p id="cpConexion" class="cp-conexion" role="status" hidden></p>
<section id="cpPendientes" class="tarjeta-panel" hidden></section><fieldset id="cpCampos" aria-label="Competencia">
<section id="cpPuntaje" hidden><div class="barra-seccion filtros"><label class="cp-filtro-periodo">Periodo<select id="cpPeriodoPuntaje"></select></label><label class="crece">Reunión<select id="cpReunion"></select></label><div id="cpPuntosNav" class="segmentos" role="group" aria-label="Forma de ver los puntos"><button id="cpPorCriterio" type="button" aria-pressed="true">Por criterios</button><button id="cpPorReunion" type="button" aria-pressed="false">Por reunión</button></div></div><div id="cpHistorialPuntos" class="tarjeta-panel" hidden></div><div class="tarjeta-panel"><div id="cpPeriodoResumen" class="cp-periodo-resumen" hidden></div><div id="cpCaptura"></div></div></section>
<section id="cpResultados" hidden><form id="cpFiltro" class="barra-seccion filtros"><label>Ver<select id="cpPeriodo"></select></label></form><div id="cpRanking" class="tarjeta-panel"></div></section>
<section id="cpCriterios" class="tarjeta-panel" hidden><h2>Criterios</h2><p class="cp-separador">Los cambios aplican a las reuniones que aún no tienen puntos.</p><div id="cpConfig"></div><form id="cpNuevoCriterio" class="cp-form"><label>Nuevo criterio<input name="nombre" maxlength="60" required></label><label>Puntos<input name="valor" type="number" min="0" max="10000" value="5" required></label><button class="boton-principal">Añadir</button></form></section>
${contenidoPeriodos}
<section id="cpBitacora" class="tarjeta-panel" hidden><h2>Bitácora</h2><div id="cpBitacoraLista"></div></section>
<section id="cpFinanzas" hidden></section></fieldset>`;
$('aplicacion').append(vista);
const gestionPeriodos=crearGestionPeriodos({obtenerPanel:()=>panel,cambiarCiclo:async id=>{cicloConsulta=id;await cargar();},mutar,boton:(...args)=>boton(...args),tabla});
let cicloConsulta=null;
let publicacionElegida=null;
let huella='';
let perfilActual=null,cuentaActual=null,vistaPuntos='criterios';
// null: el periodo de la reunión abierta, o el actual.
let periodoPuntaje=null;
let panel=null,captura=null,tab='inicio',periodoSeleccionado='actual',revision=0,ocupado=false,sucio=false,marcas=new Map(),extras=[],intento=null,unidadSeleccionada=null,registro=null;
const hoyClub=(dias=0)=>new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Mexico_City'}).format(Date.now()+dias*864e5);
const boton=(texto,fn)=>{const b=node('button',texto);b.type='button';b.className='boton-volver';b.onclick=fn;return b;};
function mensaje(t){$('cpMensaje').textContent=(t||'').replaceAll('Administración → Periodos','Periodos').replaceAll('en Administración','en Periodos');}
// «ocupado» solo evita tocar los controles; lo que impide salir es una escritura en curso, no una consulta.
const escrituras=new Set();
async function escribir(fn){const turno={};escrituras.add(turno);try{return await fn();}finally{escrituras.delete(turno);}}
// Sin nada por enviar es una consulta. Los errores quedan a la vista al cargar la copia local.
async function enviarPendientes(){try{const d=await estadoCompetenciaLocal(),cola=[...(d?.competencia?.cola||[]),...(d?.cola||[]),...(d?.asistencias?.cola||[])];await(cola.some(o=>!o.revisar)?escribir(actualizarCompetenciaCompleta):actualizarCompetenciaCompleta());}catch{/* Se reintenta después. */}}
function bloquear(v){ocupado=v;$('cpCampos').disabled=v;vista.querySelectorAll('[data-cp-tab]').forEach(b=>b.disabled=v);}
function tabla(headers){const wrap=node('div');wrap.className='tabla-caja cp-scroll';const t=node('table');t.className='cp-tabla';const head=node('thead'),tr=node('tr');for(const text of headers){const th=node('th',text);th.scope='col';tr.append(th);}head.append(tr);const body=node('tbody');t.append(head,body);wrap.append(t);return {wrap,t,head,body};}
function opciones(select,items){select.replaceChildren(...items.map(([id,text])=>{const o=node('option',text);o.value=id;return o;}));}
export function puedeSalirCompetencia(){return !escrituras.size&&gestionPeriodos.puedeSalir()&&puedeSalirCuotas()&&(!sucio||confirm('¿Salir sin guardar los puntos?'));}
export function reiniciarCompetencia(){gestionPeriodos.reiniciar();seleccionarVistaPuntos('criterios');iniciarCompetenciaLocal(null,null);clearTimeout(publicacionTimer);revision++;panel=null;captura=null;periodoSeleccionado='actual';periodoPuntaje=null;sucio=false;intento=null;marcas.clear();extras=[];unidadSeleccionada=null;escrituras.clear();bloquear(false);for(const id of ['cpCaptura','cpRanking','cpConfig','cpCortesLista','cpBitacoraLista'])$(id).replaceChildren();mensaje('');}
// destino: la reunión, la publicación o, en Periodos, el formulario que hay que abrir ('ciclo' o la fecha sin periodo).
export async function abrirCompetencia(perfil,seccion,authId,destino=null){let reunion=seccion==='cortes'?null:destino;publicacionElegida=seccion==='resultados'?reunion:null;if(seccion==='resultados'){reunion=null;if(publicacionElegida)periodoSeleccionado='actual';}cicloConsulta=null;perfilActual=perfil;cuentaActual=authId;iniciarCompetenciaLocal(authId,perfil);permisosNavegacion(vista,perfil);tab=seccion||'puntaje';if(!['inicio','puntaje','resultados','admin','criterios','cortes','bitacora','finanzas'].includes(tab))tab='inicio';if(perfil.rol!=='directiva'&&['admin','criterios','cortes','bitacora','finanzas'].includes(tab))tab='inicio';if(tab==='admin')tab='criterios';const administracion=['criterios','cortes','bitacora','finanzas'].includes(tab);vista.querySelector('h1').textContent=tab==='cortes'?'Periodos':administracion?'Administración':'Competencia';$('cpCampos').setAttribute('aria-label',tab==='cortes'?'Periodos':administracion?'Administración':'Competencia');vista.querySelector(':scope > .cp-menu').hidden=administracion;bloquear(true);const rev=revision;if(navigator.onLine)await enviarPendientes();if(rev!==revision||!await cargar(reunion))return;if(perfil.rol==='capitan'&&tab==='puntaje'&&panel)void prepararReuniones(panel.reuniones.filter(r=>r.id!==captura?.id&&r.fecha>=hoyClub(-3)&&r.fecha<=hoyClub(7)).slice(0,4).map(r=>r.id));if(tab==='cortes'&&destino&&panel)gestionPeriodos.abrir(destino);if(tab==='finanzas')await abrirHistorialFinanciero(perfilActual,cuentaActual,$('cpFinanzas'));}
// Devuelve false si la pantalla se abandonó o se volvió a consultar mientras respondía la red.
async function cargar(reunion=null,desde=null,hasta=null){const rev=++revision;bloquear(true);mensaje(panel?'':'Cargando…');const seccion=tab==='puntaje'&&vistaPuntos==='reunion'?'historial':tab;try{const p=seccion==='cortes'?await obtenerPeriodosCiclo(cicloConsulta):await obtenerCompetencia(seccion==='puntaje'?reunion:null,desde,hasta,seccion);if(rev!==revision)return false;let nuevo=p;
 if(seccion==='puntaje'&&!p.captura&&p.reuniones.length){const actuales=p.reuniones.filter(r=>p.periodo_actual&&r.fecha>=p.periodo_actual.desde&&r.fecha<=p.periodo_actual.hasta),r=elegirReunion(actuales.length?actuales:p.reuniones,p);nuevo=await obtenerCompetencia(r.id,desde,hasta,seccion);if(rev!==revision)return false;}
 panel=nuevo;huella=JSON.stringify(panel);captura=panel.captura;sucio=false;intento=null;pintar();await pintarConexion();if(rev===revision)mensaje('');
 }catch(e){if(rev===revision)mensaje(mensajeError(e,'No se pudo cargar esta pantalla.'));}finally{if(rev===revision)bloquear(false);}return rev===revision;}
const corta=valor=>new Intl.DateTimeFormat('es-MX',{day:'numeric',month:'short',timeZone:'UTC'}).format(new Date(`${valor}T12:00:00Z`));
function elegirReunion(lista,p=panel){return (perfilActual?.rol==='capitan'&&lista.find(r=>r.fecha===hoyClub()&&!r.puntaje_cerrado))||(!p.admin&&lista.find(r=>r.puntaje_cerrado))||lista.find(r=>r.guardada)||lista.find(r=>r.fecha<=p.hoy)||lista.at(-1);}
function enPeriodo(fecha){
 if(!panel.periodos_ciclo||periodoPuntaje==='todos')return true;
 const p=periodoDe(panel.periodos_ciclo,fecha);return periodoPuntaje==='sin-periodo'?!p:p?.id===periodoPuntaje;
}
// Las reuniones se agrupan por el periodo que contiene su fecha.
function pintarPeriodos(){
 const periodos=panel.periodos_ciclo,select=$('cpPeriodoPuntaje');select.closest('.cp-filtro-periodo').hidden=!periodos?.length;if(!periodos)return;
 const huerfanas=panel.reuniones.some(r=>!periodoDe(periodos,r.fecha));
 const opcionesPeriodo=[...periodos.map(p=>[p.id,p.nombre+(p.cerrado?' (cerrado)':p.desde<=panel.hoy&&p.hasta>=panel.hoy?' (actual)':'')]),...(huerfanas?[['sin-periodo','Sin periodo']]:[]),['todos','Todo el año']];
 if(captura)periodoPuntaje=periodoPuntaje==='todos'?'todos':periodoDe(periodos,captura.fecha)?.id||'sin-periodo';
 if(!opcionesPeriodo.some(([id])=>id===periodoPuntaje))periodoPuntaje=periodoDe(periodos,panel.hoy)?.id||'todos';
 opciones(select,opcionesPeriodo);select.value=periodoPuntaje;
}
function pestañas(){const adminTabs=['criterios','cortes','bitacora','finanzas'];$('cpAdminNav').hidden=tab==='cortes'||!panel.admin||!adminTabs.includes(tab);for(const t of ['puntaje','resultados',...adminTabs])$('cp'+t[0].toUpperCase()+t.slice(1)).hidden=tab!==t;vista.querySelectorAll('[data-cp-tab]').forEach(b=>{const t=b.dataset.cpTab;b.hidden=(t==='admin'||adminTabs.includes(t))&&!panel.admin;b.setAttribute('aria-pressed',String(tab===t||(t==='admin'&&adminTabs.includes(tab))));});}
function pintar(){pestañas();$('cpCiclo').textContent=panel.anio?`Ciclo ${panel.anio}`:'';
 if(tab==='puntaje')pintarPeriodos();
 opciones($('cpReunion'),panel.reuniones.filter(r=>tab!=='puntaje'||enPeriodo(r.fecha)).map(r=>[r.id,`${corta(r.fecha)} · ${r.nombre}${r.puntaje_cerrado?' (cerrada)':r.guardada?' (guardada)':''}`]));if(captura)$('cpReunion').value=captura.id;
 if(tab==='puntaje'){
  $('cpPuntosNav').hidden=!panel.admin;
  if(vistaPuntos==='reunion'&&panel.admin)pintarHistorialPuntos();else pintarCaptura();
 }
 if(tab==='resultados')pintarResultados();
 if(panel.admin){if(tab==='criterios')pintarConfig();if(tab==='cortes')gestionPeriodos.pintar();if(tab==='bitacora')pintarBitacora();}}
function resumenPeriodo(periodo){
 const resumen=node('div');resumen.className='cp-periodo-resumen';
 const fechaPeriodo=valor=>new Intl.DateTimeFormat('es-MX',{day:'numeric',month:'short',year:'numeric',timeZone:'UTC'}).format(new Date(`${valor}T12:00:00Z`));
 const detalle=node('div');detalle.className='cp-periodo-detalle';detalle.append(node('strong',periodo.nombre));
 const fechas=node('div');fechas.className='cp-periodo-fechas';
 for(const [i,valor] of [periodo.desde,periodo.hasta].entries()){if(i)fechas.append(node('span','—'));const fecha=node('time',fechaPeriodo(valor));fecha.dateTime=valor;fechas.append(fecha);}
 resumen.append(detalle,fechas);return resumen;
}
function cabeceraClasificacion(titulo,periodo){
 const cabecera=node('header');cabecera.className='cp-clasificacion-cabecera';cabecera.append(node('h2',titulo));
 if(periodo)cabecera.append(resumenPeriodo(periodo));
 return cabecera;
}
function pintarCaptura(){const destino=$('cpCaptura');destino.replaceChildren();marcas.clear();extras=[];
 // El plazo se calcula en el teléfono: una copia guardada ayer debe permitir cobrar hoy sin señal.
 if('cobro_capitan' in panel)panel.capitan_captura=Boolean(panel.cobro_capitan)&&hoyClub()>=panel.cobro_capitan.desde&&hoyClub()<=panel.cobro_capitan.hasta;
 const resumen=$('cpPeriodoResumen');resumen.replaceChildren();resumen.hidden=true;
 $('cpReunion').parentElement.hidden=!captura;if(!captura){destino.append(vacio('calendario',panel.reuniones.length?'Aún no hay reuniones en este periodo':'Aún no hay reuniones',panel.admin?'Prográmalas en el calendario para registrar puntos.':'Aparecerán cuando la Directiva las programe.',panel.admin?{texto:'Programar reunión',href:'#calendario/nueva'}:null));return;}
 const periodo=panel.periodo_captura;
 if(!periodo){const aviso=node('div');aviso.className='cp-aviso';aviso.id='cpFaltaPeriodo';aviso.append(node('p',`El ${corta(captura.fecha)} no pertenece a ningún periodo.${panel.admin?' Créalo para registrar los puntos.':' La Directiva debe crearlo.'}`));if(panel.admin){const enlace=node('a','Crear periodo');enlace.href='#periodos/'+captura.fecha;enlace.className='boton-principal';aviso.append(enlace);}destino.append(aviso);return;}
 resumen.append(...resumenPeriodo(periodo).childNodes);resumen.hidden=false;
 if(captura.periodo_bloqueado){captura.cerrada=true;captura.puede_reabrir=false;panel.capitan_captura=false;panel.capitan_justifica=false;const aviso=node('p','Este periodo está cerrado. Solo puedes consultar los puntos.');aviso.className='cp-aviso';destino.append(aviso);}

 const estado=node('p');estado.id='cpEstadoPuntaje';estado.className='cp-separador';estado.setAttribute('role','status');destino.append(estado);
 if(panel.admin)for(const u of captura.integrantes)u.asistencia ||= 'falta';
 marcas=new Map(captura.integrantes.map(u=>[u.id_usuario,new Set(u.cumplidos)]));extras=structuredClone(captura.extras);
 registro=controlesReunion(panel,captura,u=>{sucio=panel.admin||[...registro.pagos.values()].some(Boolean);if(u){registro.actualizarCuota(u);for(const k of captura.criterios.filter(k=>k.fuente==='asistencia')){u.automaticos=u.automaticos.filter(id=>id!==k.id);if(u.asistencia==='asistencia'||u.asistencia==='justificado'&&captura.justificados)u.automaticos.push(k.id);}const fila=vista.querySelector(`[data-cp-total="${u.id_usuario}"]`)?.parentElement;fila?.querySelectorAll('input[data-criterio]').forEach((c,i)=>{const k=captura.criterios.filter(k=>k.fuente==='manual')[i];c.disabled=!criterioPermitido(u,k);if(c.disabled){c.checked=false;marcas.get(u.id_usuario).delete(k.id);}});}actualizarTotales();});
 const visibles=criteriosVisibles();const {wrap,t,body}=tabla(['Integrante','Asistencia'+(captura.criterios.find(k=>k.fuente==='asistencia')?' · '+captura.criterios.find(k=>k.fuente==='asistencia').valor:''),...visibles.map(k=>`${k.nombre} · ${k.valor}`),'Total']);t.classList.add('cp-matriz');
 for(const u of [...captura.integrantes].sort(ordenarIntegrantes)){const tr=node('tr');const th=node('th');th.scope='row';th.append(colorearNombre(node('strong',u.nombre),u.id_usuario),node('small',u.unidad));tr.dataset.unidad=u.id_unidad||'sin-unidad';tr.append(th);const a=node('td');a.append(registro.asistencia(u));if(panel.capitan_justifica&&(u.asistencia||'falta')==='falta')a.append(boton('Justificar',async()=>{const motivo=prompt('Motivo de la justificación');if(motivo?.trim())await mutar('capitan_justificar',{reunion:captura.id,version_reunion:captura.version_reunion,id_usuario:u.id_usuario,motivo:motivo.trim()});}));tr.append(a);
 for(const k of visibles){const td=node('td');if(k.fuente==='manual'){const c=document.createElement('input');c.type='checkbox';c.dataset.criterio=k.id;c.checked=marcas.get(u.id_usuario).has(k.id);c.disabled=captura.cerrada||!criterioPermitido(u,k);if(!criterioPermitido(u,k)&&!captura.cerrada){c.checked=false;marcas.get(u.id_usuario).delete(k.id);}if(!criterioPermitido(u,k))c.title=u.rol==='consejero'&&(k.solo_conquistadores||k.nombre.toLowerCase()==='cuadernillo')?'No aplica a consejeros':'No asistió';c.setAttribute('aria-label',`${u.nombre}: ${k.nombre}`);c.onchange=()=>{c.checked?marcas.get(u.id_usuario).add(k.id):marcas.get(u.id_usuario).delete(k.id);sucio=true;actualizarTotales();};td.append(c);}else{if(k.fuente==='cuota'&&(panel.admin||panel.capitan_captura||panel.cobros_en_revision?.includes(u.id_usuario)||panel.finanzas?.cargos.some(c=>c.id_usuario===u.id_usuario&&c.por_enviar)))td.append(registro.cuota(u));const cumple=u.automaticos.includes(k.id),aplica=k.fuente!=='cuota'||u.cobra;const v=node('span',aplica?(cumple?'✓':'—'):'N/A');v.className='cp-auto';v.dataset.cumple=cumple;v.title=!aplica?'Sin cargo de cuota':k.fuente==='asistencia'?'Se calcula al guardar el pase de asistencia':'Se calcula cuando la cuota está cubierta';v.setAttribute('aria-label',`${k.nombre}: ${!aplica?'no aplica':cumple?'cumplido':'pendiente'}`);td.append(v);}tr.append(td);}
 const total=node('td');total.className='cp-total';total.dataset.cpTotal=u.id_usuario;tr.append(total);body.append(tr);}
 // En el teléfono, el capitán ve la cuota junto al nombre sin desplazar la tabla.
 const cuota=visibles.findIndex(k=>k.fuente==='cuota');if(panel.capitan_captura&&cuota>=0)for(const tr of t.querySelectorAll('tr'))tr.insertBefore(tr.children[cuota+2],tr.children[1]);
 const aviso=node('p','Aún no se ha pasado lista en esta unidad.');aviso.id='cpAvisoPase';aviso.className='cp-aviso';destino.append(aviso);
 const grupos=[...new Map(captura.integrantes.map(u=>[u.id_unidad||'sin-unidad',u.unidad||'Sin unidad'])).entries()];if(!grupos.some(([id])=>id===unidadSeleccionada))unidadSeleccionada=grupos[0]?.[0]||null;
 const nav=node('nav');nav.className='segmentos';nav.setAttribute('aria-label','Unidades');for(const [id,nombre] of grupos){const b=boton(nombre+(captura.unidades_guardadas?.includes(id)?' ✓':''),()=>{if(sucio){mensaje('Guarda la unidad antes de cambiar.');return;}unidadSeleccionada=id;pintarCaptura();});b.dataset.cpUnidad=id;nav.append(b);}destino.append(nav);
 wrap.id='cpMatriz';destino.append(wrap);if(!captura.integrantes.length){wrap.hidden=true;destino.append(vacio('personas','Nadie convocado a esta reunión','Revisa que las unidades tengan integrantes.',panel.admin?{texto:'Asignar integrantes',href:'#administracion/asignaciones'}:null));}
 if(panel.admin)destino.append(node('h3','Puntos extra'));const extraTabla=node('div');extraTabla.id='cpExtras';destino.append(extraTabla);pintarExtras();
 if(!captura.cerrada){const form=node('form');form.className='cp-form';form.id='cpExtraForm';form.innerHTML='<label>Para<select name="tipo"><option value="integrante">Integrante</option><option value="unidad">Unidad</option></select></label><label>Destinatario<select name="destino" required></select></label><label>Puntos<input name="puntos" type="number" min="1" max="10000" value="5" required></label><label class="cp-motivo">Motivo<input name="motivo" maxlength="300" required></label><button class="boton-volver">Añadir extra</button>';
 const tipo=form.elements.tipo,destinatario=form.elements.destino;const llenar=()=>opciones(destinatario,tipo.value==='unidad'?panel.unidades.filter(u=>u.id===unidadSeleccionada).map(u=>[u.id,u.nombre]):captura.integrantes.filter(u=>(u.id_unidad||'sin-unidad')===unidadSeleccionada).map(u=>[u.id_usuario,u.nombre]));llenar();tipo.onchange=llenar;
 form.oninput=()=>{sucio=true;actualizarEstadoPuntaje();};form.onsubmit=e=>{e.preventDefault();const motivo=form.elements.motivo.value.trim();if(!motivo)return;extras.push({id_usuario:tipo.value==='integrante'?destinatario.value:null,id_unidad:tipo.value==='unidad'?destinatario.value:null,puntos:Number(form.elements.puntos.value),motivo});sucio=true;pintarExtras();actualizarTotales();form.elements.motivo.value='';};destino.append(form);
 const acciones=node('div');acciones.className='acciones cp-acciones';const guardar=boton('Guardar unidad',()=>guardarCaptura());guardar.id='cpGuardar';guardar.className='boton-principal cp-guardar';const cerrar=boton('Cerrar reunión',()=>cambiarCierrePuntaje(false));cerrar.id='cpCerrar';cerrar.className='boton-principal';acciones.append(guardar,cerrar);destino.append(acciones);}
 if(panel.admin&&captura.puede_reabrir){const reabrir=boton('Reabrir reunión',()=>cambiarCierrePuntaje(true));reabrir.id='cpReabrir';destino.append(reabrir);}
 if(panel.capitan_captura&&captura.integrantes.some(u=>u.cobra)){const acciones=node('div');acciones.className='acciones cp-acciones';const cobrar=boton('Guardar cobros',()=>{const pagos=captura.integrantes.filter(u=>registro.pagos.get(u.id_usuario)>0).map(u=>({id_usuario:u.id_usuario,importe:1000}));if(!pagos.length){mensaje('Marca a quién le cobraste.');return;}return mutar('capitan_cobrar',{reunion:captura.id,epoca:panel.epoca,pagos});});cobrar.id='cpCobrar';cobrar.className='boton-principal';acciones.append(cobrar);if(panel.cobro_capitan){const plazo=node('span',`Puedes cobrar hasta el ${corta(panel.cobro_capitan.hasta)}.`);plazo.className='cp-separador';acciones.append(plazo);}destino.append(acciones);}filtrarUnidad();actualizarTotales();}
function actualizarTotales(){for(const u of captura?.integrantes||[]){const puntos=captura.criterios.reduce((sum,k)=>sum+((k.fuente==='manual'?marcas.get(u.id_usuario).has(k.id):u.automaticos.includes(k.id))?k.valor:0),0)+Number(u.extras_puntos||0)+extras.filter(e=>e.id_usuario===u.id_usuario).reduce((a,e)=>a+e.puntos,0);const t=vista.querySelector(`[data-cp-total="${u.id_usuario}"]`);if(t)t.textContent=puntos;}totalMatriz();actualizarEstadoPuntaje();}
function pintarExtras(){const destino=$('cpExtras');destino.replaceChildren();if(!extras.length)return;const {wrap,body}=tabla(['Integrante / unidad','Puntos','Motivo','']);extras.forEach((e,i)=>{const tr=node('tr'),td=node('td'),u=captura.integrantes.find(u=>u.id_usuario===e.id_usuario);td.append(e.id_usuario?colorearNombre(node('strong',u?.nombre||e.nombre),e.id_usuario):node('strong',panel.unidades.find(u=>u.id===e.id_unidad)?.nombre||e.unidad));const motivo=node('td',e.motivo);motivo.className='cp-extra-motivo';tr.append(td,node('td',e.puntos),motivo);const acc=node('td');if(!captura.cerrada)acc.append(boton('Quitar',()=>{extras.splice(i,1);sucio=true;pintarExtras();actualizarTotales();}));tr.append(acc);body.append(tr);});destino.append(wrap);}
async function mutar(accion,datos,recargar=true){if(ocupado)return false;const rev=revision;const payload={id_ciclo:panel.id_ciclo,...datos};const clave=JSON.stringify([accion,payload]);if(intento?.clave!==clave)intento={clave,id:crypto.randomUUID()};bloquear(true);mensaje('Guardando…');try{await escribir(()=>guardarCompetencia(intento.id,accion,payload));if(rev!==revision)return false;sucio=false;intento=null;if(recargar){let vigente;if(['periodo','periodo_meses','periodo_editar','periodo_eliminar','finalizar','reabrir_corte','finalizar_ciclo','reabrir_ciclo'].includes(accion)){invalidarCiclo();periodoSeleccionado='actual';vigente=await cargar();}else vigente=await cargar(captura?.id||null,panel.desde,panel.hasta);if(!vigente)return true;}const actual=revision,pendientes=await pintarConexion();if(actual===revision)mensaje(pendientes?'Guardado. Se enviará al recuperar la conexión.':'Guardado.');return true;}catch(e){if(rev===revision)mensaje(mensajeError(e,'No se pudo guardar. Inténtalo de nuevo.'));return false;}finally{if(rev===revision)bloquear(false);}}
async function guardarCaptura(){
 if([...vista.querySelectorAll('#cpMatriz input[type=number]')].some(i=>!i.checkValidity())){mensaje('Revisa los importes recibidos.');return;}
 if($('cpExtraForm')?.elements.motivo.value.trim()){mensaje('Añade el punto extra antes de guardar.');return;}
 const miembros=captura.integrantes.filter(u=>(u.id_unidad||'sin-unidad')===unidadSeleccionada);
 if(miembros.some(u=>!registro.estados.get(u.id_usuario))){mensaje('Marca la asistencia de toda la unidad.');return;}
 const pagos=miembros.filter(u=>registro.pagos.get(u.id_usuario)>0).map(u=>({id_usuario:u.id_usuario,importe:registro.pagos.get(u.id_usuario),version:panel.finanzas.integrantes.find(x=>x.id_usuario===u.id_usuario)?.version}));
 await mutar('unidad_integrada',{reunion:captura.id,unidad:unidadSeleccionada,epoca:panel.epoca,version:captura.version,version_reunion:captura.version_reunion,version_config:captura.version_config,asistencias:miembros.map(u=>({id_usuario:u.id_usuario,estado:registro.estados.get(u.id_usuario)})),pagos,integrantes:miembros.map(u=>({id_usuario:u.id_usuario,cumplidos:[...marcas.get(u.id_usuario)]})),extras:extras.filter(e=>e.id_usuario?miembros.some(u=>u.id_usuario===e.id_usuario):(e.id_unidad||'sin-unidad')===unidadSeleccionada).map(e=>({id_usuario:e.id_usuario||null,id_unidad:e.id_unidad||null,puntos:e.puntos,motivo:e.motivo}))});
}
function rankingTabla(destino,titulo,filas,individual=false){destino.append(node('h2',titulo));const {wrap,body}=tabla(['Lugar',individual?'Integrante':'Unidad','Puntos']);let anterior=null,lugar=0;filas.forEach((f,i)=>{if(f.puntos!==anterior)lugar=i+1;anterior=f.puntos;const tr=node('tr'),nombre=node('td');nombre.append(individual?colorearNombre(node('strong',f.nombre),f.id_usuario):node('strong',f.nombre));tr.append(node('td',lugar),nombre,node('td',f.puntos));body.append(tr);});destino.append(wrap);}
async function pintarResultados(){

 $('cpFiltro').hidden=!panel.admin;opciones($('cpPeriodo'),[['actual','Periodo actual'],['anual','Todo el año'],...(panel.periodos||panel.cortes).map(c=>[c.id,c.nombre])]);$('cpPeriodo').value=periodoSeleccionado;
 const raiz=$('cpRanking'),destino=node('div');raiz.replaceChildren(destino);
 clearTimeout(publicacionTimer);
 if(periodoSeleccionado==='actual'){
  const refrescar=()=>{if(destino.isConnected&&!vista.hidden&&tab==='resultados'&&!ocupado){publicacionElegida=null;void cargar();}};
  publicacionTimer=setTimeout(refrescar,15000);
  const publicada=await mostrarPublicaciones(destino,publicacionElegida,refrescar);
  if(!destino.isConnected||publicada)return;
 }

 const resultado=periodoSeleccionado==='anual'&&panel.admin?panel.anual:panel.resultados;
 if(periodoSeleccionado==='anual'&&!panel.admin)return;
 if(panel.admin){
 const anual=periodoSeleccionado==='anual',periodo=periodoSeleccionado==='actual'?panel.periodo_actual:(panel.periodos||panel.cortes).find(p=>p.id===periodoSeleccionado);
 if(anual)pintarAnual(destino);
 else {destino.append(cabeceraClasificacion('Clasificación',periodo));if(!periodo){destino.append(vacio('trofeo','Aún no hay un periodo para hoy','Créalo para que las unidades empiecen a sumar puntos.',{texto:'Crear periodo',href:'#periodos/'+panel.hoy}));return;}}
 const tablas=[['Unidades',resultado?.unidades,false],['Conquistadores',resultado?.individual,true],['Consejeros',resultado?.consejeros,true]].filter(([titulo,filas])=>filas?.length&&!(anual&&titulo==='Unidades'&&panel.resumen_anual));
 for(const [titulo,filas,individual] of tablas)rankingTabla(destino,titulo,filas,individual);
 if(!tablas.length&&!anual)destino.append(sinPuntos());
 }
 else {
 if(panel.periodo_actual&&!panel.periodo_actual.cerrado&&!panel.ciclo_finalizado&&panel.unidades_compiten?.length){
 const bloque=node('section');bloque.className='cp-unidades-periodo';bloque.append(cabeceraClasificacion('Unidades en competencia',panel.periodo_actual),node('p','Los lugares se conocerán al cerrar el periodo.'));
 const lista=node('ul');for(const nombre of panel.unidades_compiten)lista.append(node('li',nombre));bloque.append(lista);destino.append(bloque);
 }
 for(const [titulo,resultadoTop] of [['Integrantes destacados',panel.destacados_periodo]]){
 const bloque=node('section');bloque.className='cp-destacados-periodo';bloque.append(destino.childElementCount?node('h2',titulo):cabeceraClasificacion(titulo,panel.periodo_actual));
 const destacados=panel.periodo_actual&&!panel.periodo_actual.cerrado&&!panel.ciclo_finalizado?[...(resultadoTop?.destacados||[])].slice(0,15):[];
 if(!destacados.length)continue;
 for(let i=destacados.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[destacados[i],destacados[j]]=[destacados[j],destacados[i]];}
 const grid=node('div');grid.className='cp-grid cp-top-lista';
 for(const u of destacados){const a=node('a');a.href='#perfil/'+u.id_usuario;a.className='cp-destacado';a.append(node('strong',u.nombre));grid.append(a);}bloque.append(grid);
 destino.append(bloque);
 }
 if(!destino.childElementCount)destino.append(vacio('trofeo','Aún no hay resultados','Aquí verás los lugares cuando la Directiva cierre el periodo.'));
 }

}
const sinPuntos=()=>vacio('trofeo','Aún no hay puntos',panel.admin?'Aparecerán al guardar la primera reunión.':'',panel.admin?{texto:'Asignar puntos',href:'#competencia/puntaje'}:null);
// El año suma los periodos. Los que aún no comienzan se omiten para no llenar la tabla de ceros.
function pintarAnual(destino){
 destino.append(node('h2',`Unidades en ${panel.anio||'el año'}`));const filas=panel.resumen_anual;
 if(!filas?.length){destino.append(sinPuntos());return;}
 const periodos=(panel.periodos_ciclo||[]).filter(p=>p.desde<=panel.hoy||filas.some(f=>f.periodos[p.id]));
 const resto=f=>f.total-Object.values(f.periodos).reduce((s,n)=>s+n,0),otros=filas.some(resto);
 const mejores=new Map(periodos.map(p=>[p.id,Math.max(0,...filas.map(f=>f.periodos[p.id]||0))]));
 const {wrap,t,body}=tabla(['Lugar','Unidad',...periodos.map(p=>p.nombre+(p.cerrado?'':' (abierto)')),...(otros?['Sin periodo']:[]),'Año']);t.id='cpAnual';let anterior=null,lugar=0;
 filas.forEach((f,i)=>{if(f.total!==anterior)lugar=i+1;anterior=f.total;const tr=node('tr');tr.append(node('td',lugar),node('td',f.nombre));
  for(const p of periodos){const puntos=f.periodos[p.id]||0,td=node('td');td.append(puntos&&puntos===mejores.get(p.id)?node('strong',puntos):document.createTextNode(puntos));tr.append(td);}
  if(otros)tr.append(node('td',resto(f)));const total=node('td');total.append(node('strong',f.total));tr.append(total);body.append(tr);});
 destino.append(wrap,node('p','El año es la suma de los periodos. En negritas, la mejor unidad de cada uno.'));
}
function pintarConfig(){const destino=$('cpConfig');destino.replaceChildren();const {wrap,body}=tabla(['Criterio','Puntos','Activo','']);for(const k of panel.criterios){const tr=node('tr');tr.dataset.criterio=k.id;const nombre=document.createElement('input');nombre.value=k.nombre;nombre.maxLength=60;nombre.setAttribute('aria-label','Nombre del criterio');const valor=document.createElement('input');valor.type='number';valor.min=0;valor.max=10000;valor.value=k.valor;valor.setAttribute('aria-label',`Puntos de ${k.nombre}`);const activo=document.createElement('input');activo.type='checkbox';activo.checked=k.activo;activo.setAttribute('aria-label',`Activar ${k.nombre}`);for(const e of [nombre,valor,activo]){const td=node('td');td.append(e);tr.append(td);e.oninput=()=>sucio=true;}body.append(tr);}destino.append(wrap);const guardar=boton('Guardar criterios',()=>guardarCriterios());guardar.className='boton-principal cp-guardar';destino.append(guardar);
 const label=node('label',' Las faltas justificadas dan puntos de asistencia');label.className='casilla';const check=document.createElement('input');check.type='checkbox';check.checked=panel.justificados;check.onchange=()=>{if(sucio){check.checked=panel.justificados;mensaje('Guarda primero los cambios de criterios.');return;}void mutar('justificados',{valor:check.checked,version_config:panel.version_config});};label.prepend(check);destino.append(label);}
function pintarBitacora(){const destino=$('cpBitacoraLista');destino.replaceChildren();if(!panel.bitacora?.length){destino.append(vacio('lista','Aún no hay movimientos','Aquí queda registrado quién cambió puntos, criterios y periodos.'));return;}const {wrap,body}=tabla(['Fecha','Registró','Acción']);for(const f of panel.bitacora){const tr=node('tr');tr.append(node('td',new Date(f.fecha).toLocaleString('es-MX',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Mexico_City'})),node('td',f.autor),node('td',({captura:'Captura de puntajes',criterio:'Criterio',criterios:'Criterios',justificados:'Regla de asistencia',corte:'Corte de periodo',periodo:'Nuevo periodo',periodo_meses:'Meses creados',periodo_editar:'Periodo modificado',periodo_eliminar:'Periodo eliminado',finalizar:'Periodo finalizado',reabrir_corte:'Corte reabierto',finalizar_ciclo:'Ciclo finalizado',reabrir_ciclo:'Ciclo reabierto',cerrar_puntajes:'Puntaje cerrado',reabrir_puntajes:'Puntaje reabierto'})[f.accion]||f.accion));body.append(tr);}destino.append(wrap);}
for(const b of vista.querySelectorAll('[data-cp-tab]'))b.onclick=async()=>{if(['criterios','cortes','bitacora','finanzas'].includes(b.dataset.cpTab)){location.hash='administracion/'+b.dataset.cpTab;return;}if(!puedeSalirCompetencia())return;tab=b.dataset.cpTab==='admin'?'criterios':b.dataset.cpTab;sucio=false;pestañas();if(await cargar(captura?.id||null,panel.desde,panel.hasta)&&tab==='finanzas')await abrirHistorialFinanciero(perfilActual,cuentaActual,$('cpFinanzas'));};
// Envía lo guardado sin conexión y vuelve a consultar. Nunca interrumpe una captura a medias.
const libre=()=>panel&&!vista.hidden&&tab!=='finanzas'&&!sucio&&!ocupado&&gestionPeriodos.enReposo()&&!hayDialogo();
async function sincronizar(){if(!libre())return;const rev=revision;bloquear(true);await enviarPendientes();if(rev===revision)await cargar(captura?.id||null,panel?.desde,panel?.hasta);}
alVolver(sincronizar);
// Tras un corte momentáneo no siempre llega el evento «online»: se reintenta mientras quede algo por enviar.
setInterval(async()=>{if(!navigator.onLine||!libre())return;const d=await estadoCompetenciaLocal(),cola=[...(d?.competencia?.cola||[]),...(d?.cola||[]),...(d?.asistencias?.cola||[])];if(!libre())return;if(cola.some(o=>!o.revisar))await sincronizar();else if(!cola.length&&document.visibilityState==='visible')await refrescarCobros();},30000);
// Mientras el capitán puede cobrar, ve lo que registran la Directiva u otro capitán. Solo se repinta si algo cambió.
async function refrescarCobros(){
 if(perfilActual?.rol!=='capitan'||tab!=='puntaje'||!panel.capitan_captura)return;
 const rev=revision,id=captura.id;let p;try{p=await obtenerCompetencia(id,panel.desde,panel.hasta,'puntaje');}catch{return;}
 const nueva=JSON.stringify(p);if(rev!==revision||captura?.id!==id||!libre()||nueva===huella)return;
 huella=nueva;panel=p;captura=p.captura;pintar();
}
$('cpReunion').onchange=()=>{if(puedeSalirCompetencia())void cargar($('cpReunion').value,panel.desde,panel.hasta);else $('cpReunion').value=captura.id;};
$('cpPeriodoPuntaje').onchange=async()=>{
 const elegido=$('cpPeriodoPuntaje').value;if(!puedeSalirCompetencia()){$('cpPeriodoPuntaje').value=periodoPuntaje;return;}
 periodoPuntaje=elegido;sucio=false;
 const r=vistaPuntos==='reunion'?null:elegirReunion(panel.reuniones.filter(r=>enPeriodo(r.fecha)));
 if(r){await cargar(r.id);return;}
 captura=null;panel.captura=null;panel.periodo_captura=null;pintar();
};
$('cpFiltro').onsubmit=e=>{e.preventDefault();void $('cpPeriodo').onchange();};
$('cpPeriodo').onchange=async()=>{const id=$('cpPeriodo').value;periodoSeleccionado=id;if(id==='anual'){pintarResultados();return;}const c=(panel.periodos||panel.cortes).find(c=>c.id===id);await cargar(captura?.id||null,c?.desde||null,c?.hasta||null);$('cpPeriodo').value=id;};
$('cpNuevoCriterio').oninput=()=>sucio=true;
$('cpNuevoCriterio').onsubmit=e=>{e.preventDefault();const fd=new FormData(e.target);void guardarCriterios({nombre:fd.get('nombre'),valor:Number(fd.get('valor')),activo:true});};
window.addEventListener('beforeunload',e=>{if(sucio){e.preventDefault();e.returnValue='';}});

async function guardarCriterios(nuevo=null){const criterios=[];for(const tr of $('cpConfig').querySelectorAll('[data-criterio]')){const [nombre,valor,activo]=tr.querySelectorAll('input');if(!nombre.value.trim()||!valor.checkValidity()||valor.value===''){mensaje('Revisa los nombres y puntos de los criterios.');return;}criterios.push({id:tr.dataset.criterio,nombre:nombre.value,valor:Number(valor.value),activo:activo.checked});}if(nuevo)criterios.push(nuevo);if(await mutar('criterios',{criterios,version_config:panel.version_config}))$('cpNuevoCriterio').reset();}

let publicacionTimer;
function criterioPermitido(u,k){return u.asistencia==='asistencia'&&!(u.rol==='consejero'&&(k.solo_conquistadores||k.nombre.toLowerCase()==='cuadernillo'));}
function filtrarUnidad(){vista.querySelectorAll('[data-cp-unidad]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.cpUnidad===unidadSeleccionada)));vista.querySelectorAll('#cpMatriz tr[data-unidad]').forEach(tr=>tr.hidden=tr.dataset.unidad!==unidadSeleccionada);const aviso=$('cpAvisoPase');if(aviso)aviso.hidden=captura.cerrada||!captura.integrantes.some(u=>(u.id_unidad||'sin-unidad')===unidadSeleccionada&&!u.asistencia);}
function caducarPublicacion(){if(panel?.publicacion&&!panel.publicacion.anual&&new Date(panel.publicacion.publicado_hasta)<=new Date()){panel.publicacion=null;panel.publicados=null;panel.estadisticas_publicadas=[];pintarResultados();}}
window.addEventListener('focus',caducarPublicacion);

function totalMatriz(){const t=$('cpMatriz')?.querySelector('table');if(!t)return;t.querySelector('tfoot')?.remove();const foot=node('tfoot'),tr=node('tr'),th=node('th','Total');th.colSpan=criteriosVisibles().length+2;const total=[...t.querySelectorAll('tbody tr')].filter(r=>!r.hidden).reduce((s,r)=>s+Number(r.querySelector('[data-cp-total]')?.textContent||0),0);tr.append(th,node('td',total));foot.append(tr);t.append(foot);}
function pintarHistorialPuntos(){const destino=$('cpHistorialPuntos');destino.replaceChildren();$('cpPuntosNav').hidden=!panel.admin;if(!panel.admin){$('cpHistorialPuntos').hidden=true;$('cpCaptura').parentElement.hidden=false;}const filas=(panel.historial_puntos||[]).filter(f=>enPeriodo(f.fecha));if(!filas.length){destino.append(vacio('trofeo','Aún no hay puntos en este periodo'));return;}const grupos=[...new Map(filas.map(f=>[f.id_unidad||'sin-unidad',f.unidad])).entries()];const label=node('label','Unidad'),sel=node('select');opciones(sel,grupos);label.append(sel);destino.append(label);const tablaDestino=node('div');destino.append(tablaDestino);const pintar=()=>{tablaDestino.replaceChildren();const lista=filas.filter(f=>(f.id_unidad||'sin-unidad')===sel.value),reuniones=[...new Map(lista.map(f=>[f.reunion,`${corta(f.fecha)} · ${f.reunion_nombre}`])).entries()],miembros=[...new Map(lista.map(f=>[f.id_usuario,{id_usuario:f.id_usuario,nombre:f.nombre}])).values()].sort(ordenarIntegrantes);const {wrap,t,body}=tabla(['Integrante',...reuniones.map(r=>r[1]),'Total']);let general=0;for(const u of miembros){const tr=node('tr');tr.append(colorearNombre(node('th',u.nombre),u.id_usuario));let suma=0;for(const [id] of reuniones){const f=lista.find(f=>f.reunion===id&&f.id_usuario===u.id_usuario);suma+=Number(f?.puntos||0);tr.append(node('td',f?f.puntos:'—'));}tr.append(node('td',suma));general+=suma;body.append(tr);}const foot=node('tfoot'),tr=node('tr');tr.append(node('th','Total'));for(const [id] of reuniones)tr.append(node('td',lista.filter(f=>f.reunion===id).reduce((a,f)=>a+Number(f.puntos),0)));tr.append(node('td',general));foot.append(tr);t.append(foot);tablaDestino.append(wrap);};sel.onchange=pintar;pintar();}
function seleccionarVistaPuntos(tipo){vistaPuntos=tipo;$('cpHistorialPuntos').hidden=tipo!=='reunion';$('cpReunion').parentElement.hidden=tipo==='reunion';$('cpCaptura').parentElement.hidden=tipo==='reunion';$('cpPorCriterio').setAttribute('aria-pressed',String(tipo==='criterios'));$('cpPorReunion').setAttribute('aria-pressed',String(tipo==='reunion'));}
for(const [id,tipo] of [['cpPorCriterio','criterios'],['cpPorReunion','reunion']])$(id).onclick=async()=>{if(!puedeSalirCompetencia())return;seleccionarVistaPuntos(tipo);await cargar();};
// Solo aparece si hay algo que saber: falta conexión o quedan registros por enviar.
async function pintarConexion(){const rev=revision,d=await estadoCompetenciaLocal();if(!d||rev!==revision)return 0;const cola=d.competencia?.cola||[],n=cola.length+(d.cola?.length||0)+(d.asistencias?.cola?.length||0);
 const aviso=$('cpConexion');aviso.dataset.pendientes=n;aviso.hidden=!n&&navigator.onLine;
 const registros=`${n} ${n===1?'registro':'registros'} por enviar`;
 aviso.textContent=!navigator.onLine?`Sin conexión.${n?` ${registros}; ${n===1?'se enviará solo':'se enviarán solos'}.`:''}`:n?`${registros}.`:'';
 if($('cpCerrar'))$('cpCerrar').disabled ||= n>0;
 const destino=$('cpPendientes'),conError=cola.filter(o=>o.revisar);destino.hidden=!conError.length;destino.replaceChildren(...(conError.length?[node('h2','Revisa estos registros')]:[]));
 for(const o of conError){const cobro=o.accion==='capitan_cobrar',nombres=cobro?o.datos.pagos.map(p=>d.competencia.capturas[o.datos.reunion]?.captura?.integrantes.find(u=>u.id_usuario===p.id_usuario)?.nombre||'Integrante').join(', '):'';const row=node('p',(cobro?`Cobro de $10: ${nombres}. `:'')+mensajeError({message:o.error},'No se pudo guardar.'));row.append(boton('Descartar',async()=>{if(confirm(cobro?'¿Descartar este cobro? Si recibiste el dinero, avisa antes a la Directiva.':'¿Descartar esta captura? Quedarán los puntos que ya están guardados.')){const rev=revision;await escribir(()=>descartarPuntaje(o.id));await enviarPendientes();if(rev===revision)await cargar();}}));destino.append(row);}
 return n-conError.length;}

function actualizarEstadoPuntaje(){
 const estado=$('cpEstadoPuntaje');if(!estado||!captura)return;
 estado.textContent=captura.puntaje_cerrado?'Puntaje cerrado ✓':captura.cerrada&&!captura.solo_lectura?'Periodo cerrado':sucio?'Cambios sin guardar':captura.guardada?'Guardado ✓':'Sin calificar';
 const guardar=$('cpGuardar');if(guardar){const guardada=captura.unidades_guardadas?.includes(unidadSeleccionada)&&!sucio;guardar.classList.toggle('cp-guardado',Boolean(guardada));guardar.textContent=guardada?'Unidad guardada ✓':'Guardar unidad';}
 if($('cpCerrar'))$('cpCerrar').disabled=sucio||!captura.guardada||!navigator.onLine;
}
async function cambiarCierrePuntaje(reabrir){
 if(sucio){mensaje('Guarda los cambios antes de cerrar la reunión.');return;}
 if(!confirm(reabrir?'¿Reabrir esta reunión para corregir los puntos?':'¿Cerrar la asistencia, las cuotas y los puntos de esta reunión?'))return;
 await mutar(reabrir?'reabrir_puntajes':'cerrar_integrada',{epoca:panel.epoca,reunion:captura.id,version:captura.version,version_reunion:captura.version_reunion});
}

function criteriosVisibles(){return captura.criterios.filter(k=>k.fuente!=='asistencia'&&(k.fuente!=='cuota'||captura.integrantes.some(u=>u.cobra)));}

window.addEventListener('integrantes-actualizados',()=>{if(panel&&!vista.hidden&&tab==='resultados'&&!ocupado)pintarResultados();});

window.addEventListener('resultados-publicados',()=>{if(!vista.hidden&&tab==='resultados'&&periodoSeleccionado==='actual'&&!ocupado){publicacionElegida=null;void cargar();}});
