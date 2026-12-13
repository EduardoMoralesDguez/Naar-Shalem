import {guardarOrganizacion} from '../services/organizacion.js';
import {estadoCompetenciaLocal} from '../services/competencia-local.js';
import {crearNodo as node} from '../lib/dom.js';
import {previsualizarPeriodo,obtenerNotificacionesResultados,consultarPeriodoArchivado} from '../services/periodos.js';
const fecha=valor=>new Intl.DateTimeFormat('es-MX',{day:'numeric',month:'short',year:'numeric',timeZone:'UTC'}).format(new Date(valor+'T12:00:00Z'));
const instante=valor=>new Intl.DateTimeFormat('es-MX',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Mexico_City'}).format(new Date(valor));
export const contenidoPeriodos=`<section id="cpCortes" hidden>
 <div class="pe-cabecera"><label>Ciclo<select id="peCiclo"></select></label><button id="peNuevoCiclo" class="boton-principal" type="button">＋ Nuevo ciclo</button></div>
 <div class="pe-resumen" id="peResumen"></div>
 <nav class="admin-nav" aria-label="Periodos y ciclos"><button id="peTabPeriodos" type="button" aria-pressed="true">Periodos</button><button id="peTabIntegrantes" type="button" aria-pressed="false">Integrantes del ciclo</button></nav>
 <section id="peIntegrantes" class="cp-panel" hidden><div class="pe-cabecera"><h2>Integrantes del ciclo</h2><label>Mostrar<select id="peEstadoMiembros"><option value="activos">Inscripciones activas</option><option value="bajas">Bajas</option><option value="todos">Todos</option></select></label></div><div id="peMiembrosTabla"></div></section>
 <div id="peVistaPeriodos">
 <div class="pe-cabecera"><div><span class="sobre-titulo">ORGANIZA EL CICLO</span><h2>Periodos del ciclo</h2></div><div class="pe-botones"><button id="peMesesCrear" class="boton-volver" type="button" hidden>Crear meses</button><button id="peNuevo" class="boton-principal" type="button">＋ Nuevo periodo</button></div></div>
 <div id="cpCortesLista" class="pe-lista"></div>
 <section class="cp-panel pe-cierre"><div><span class="sobre-titulo">RESULTADO ANUAL</span><h2>Cierre del ciclo</h2><p id="peEstadoAnual"></p></div><button id="cpFinalizarCiclo" class="boton-volver" type="button">Finalizar ciclo</button></section>
 </div>
 <dialog id="peCrear" aria-labelledby="peCrearTitulo"><form id="cpCortar"><div class="pe-dialogo-cabecera"><h2 id="peCrearTitulo">Nuevo periodo</h2><button type="button" class="boton-volver" data-pe-cerrar aria-label="Cerrar">✕</button></div><p class="cp-separador">Elige el nombre y las fechas de este periodo.</p><div class="pe-formulario"><label>Nombre<input id="cpCorteNombre" maxlength="100" required autocomplete="off"></label><label>Fecha de inicio<input id="cpCorteDesde" type="date" required></label><label>Fecha de fin<input id="cpCorteHasta" type="date" required></label></div><p id="peCrearError" role="alert"></p><div class="pe-acciones"><button type="button" class="boton-volver" data-pe-cerrar>Cancelar</button><button id="peCrearGuardar" class="boton-principal">Crear periodo</button></div></form></dialog>
 <dialog id="pePrevia" aria-labelledby="pePreviaTitulo"><div class="pe-dialogo-cabecera"><h2 id="pePreviaTitulo">Vista previa</h2><button type="button" class="boton-volver" data-pe-cerrar aria-label="Cerrar">✕</button></div><div id="pePreviaContenido"></div><p id="pePreviaError" role="alert"></p><div class="pe-acciones"><button class="boton-volver" type="button" data-pe-cerrar>Volver</button><button id="peConfirmar" class="boton-principal" type="button" hidden>Confirmar y publicar</button></div></dialog>
 <dialog id="peCicloDialogo" aria-labelledby="peCicloTitulo"><form id="peCicloForm"><div class="pe-dialogo-cabecera"><h2 id="peCicloTitulo">Nuevo ciclo</h2><button type="button" class="boton-volver" data-pe-cerrar aria-label="Cerrar">✕</button></div><p>El ciclo anterior conservará sus integrantes, periodos y resultados.</p><div class="pe-formulario"><label>Año<input id="peAnio" type="number" required></label></div><label class="pe-meses"><input id="peMeses" type="checkbox" checked> <span>Crear un periodo por cada mes<small>La competencia de unidades se cuenta por periodo. Después puedes cambiar sus nombres y fechas o eliminar los que no uses.</small></span></label><h3>Participantes del nuevo ciclo</h3><div class="pe-acciones"><button id="peCopiar" type="button" class="boton-volver">Tomar integrantes del ciclo seleccionado</button><button id="peLimpiar" type="button" class="boton-volver">Limpiar selección</button></div><div id="peSeleccion"></div><p id="peCicloError" role="alert"></p><div class="pe-acciones"><button type="button" class="boton-volver" data-pe-cerrar>Cancelar</button><button class="boton-principal">Crear ciclo</button></div></form></dialog>
 </section>`;
export function crearGestionPeriodos({obtenerPanel,cambiarCiclo,mutar,boton,tabla}){
 const $=id=>document.getElementById(id);
 let editado=false,previa=null,revision=0,ocupado=false,editando=null,ofrecido=false;
 const cerrar=()=>{$('peCrear').close();$('pePrevia').close();$('peCicloDialogo').close();editado=false;editando=null;previa=null;revision++;};
 for(const b of document.querySelectorAll('[data-pe-cerrar]'))b.onclick=()=>{if(!ocupado)cerrar();};
 for(const id of ['peCrear','pePrevia','peCicloDialogo'])$(id).addEventListener('cancel',e=>{if(ocupado)e.preventDefault();else cerrar();});
 // Solo el año actual o el siguiente, posterior al ciclo abierto.
 function aniosDisponibles(panel){
  const actual=Number((panel.hoy||new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date())).slice(0,4)),ciclos=panel.ciclos||[],abierto=ciclos.find(c=>c.es_activo)?.anio||0;
  return [actual,actual+1].filter(a=>a>abierto&&!ciclos.some(c=>c.anio===a));
 }
 function hayMesesLibres(panel){
  return Array.from({length:12},(_,i)=>{const mes=String(i+1).padStart(2,'0'),fin=new Date(Date.UTC(panel.anio,i+1,0)).toISOString().slice(0,10);return [`${panel.anio}-${mes}-01`,fin];})
   .some(([desde,hasta])=>hasta>=panel.hoy&&!(panel.periodos||[]).some(p=>p.desde<=hasta&&p.hasta>=desde));
 }
 function abrirPeriodo(p=null){
  const panel=obtenerPanel();$('cpCortar').reset();$('peCrearError').textContent='';editado=false;editando=p;
  $('peCrearTitulo').textContent=p?'Editar periodo':'Nuevo periodo';$('peCrearGuardar').textContent=p?'Guardar cambios':'Crear periodo';
  for(const id of ['cpCorteDesde','cpCorteHasta']){$(id).min=`${panel.anio}-01-01`;$(id).max=`${panel.anio}-12-31`;}
  if(p){$('cpCorteNombre').value=p.nombre;$('cpCorteDesde').value=p.desde;$('cpCorteHasta').value=p.hasta;}
  $('peCrear').showModal();$('cpCorteNombre').focus();
 }
 const original=p=>({nombre:p.nombre,desde:p.desde,hasta:p.hasta});
 function pintar(){
  const panel=obtenerPanel();revision++;
  $('peCiclo').replaceChildren(...(panel.ciclos||[]).map(c=>new Option(`${c.anio}${c.es_activo?' · Actual':''}`,c.id_ciclo)));$('peCiclo').value=panel.id_ciclo||'';
  if(!panel.id_ciclo)$('peCiclo').add(new Option('Sin ciclo activo',''));
  pintarMiembros();
  const periodos=[...(panel.periodos||[])].sort((a,b)=>a.desde.localeCompare(b.desde));
  const vigente=periodos.find(p=>!p.corte&&p.desde<=panel.hoy&&p.hasta>=panel.hoy);
  const resumen=$('peResumen');resumen.replaceChildren();
  for(const [titulo,valor] of [['Ciclo',panel.anio||'Sin ciclo'],['Estado',!panel.id_ciclo?'Sin iniciar':panel.vigente?(panel.ciclo_finalizado?'Cerrado':'En curso'):'Archivo'],['Integrantes activos',(panel.integrantes||[]).filter(u=>u.inscrito??u.activo).length],['Periodos',periodos.length]]){const bloque=node('div');bloque.append(node('span',titulo),node('strong',valor));resumen.append(bloque);}
  $('peNuevo').hidden=!!panel.ciclo_finalizado||!panel.id_ciclo||!panel.vigente;
  $('peMesesCrear').hidden=$('peNuevo').hidden||!hayMesesLibres(panel);
  $('peNuevoCiclo').hidden=!aniosDisponibles(panel).length;
  $('cpFinalizarCiclo').hidden=!panel.id_ciclo||!panel.vigente;
  $('peEstadoAnual').closest('section').hidden=!panel.id_ciclo;
  const destino=$('cpCortesLista');destino.replaceChildren();
  if(!panel.id_ciclo){const vacio=node('div');vacio.className='cp-panel pe-vacio';const enlace=node('a','Crear ciclo');enlace.href='#periodos';enlace.onclick=e=>{e.preventDefault();$('peNuevoCiclo').click();};enlace.className='boton-principal';vacio.append(node('h3','Primero crea un ciclo'),node('p','Se abre uno cada año. Sus periodos mensuales se pueden crear al mismo tiempo.'),enlace);destino.append(vacio);if(!ofrecido){ofrecido=true;abrirCiclo();}return;}
  if(!periodos.length){const vacio=node('div');vacio.className='cp-panel pe-vacio';vacio.append(node('h3','Aún no hay periodos'),node('p','Crea los meses del ciclo o un periodo con tus propias fechas para comenzar a registrar puntajes.'));destino.append(vacio);}
  for(const p of periodos){
   const card=node('article');card.className='pe-periodo';card.dataset.periodo=p.id;
   const estado=p.corte?'Cerrado':p.desde>panel.hoy?'Próximo':'Abierto';
   const cabecera=node('div');cabecera.className='pe-periodo-cabecera';const nombre=node('h3',p.nombre);const badge=node('span',estado);badge.className='pe-estado';badge.dataset.estado=estado;cabecera.append(nombre,badge);
   const fechas=node('p',fecha(p.desde)+' — '+fecha(p.hasta));fechas.className='pe-fechas';card.append(cabecera,fechas);
   const pub=node('p',p.corte?'Periodo finalizado.':'');pub.className='pe-publicacion';pub.dataset.publicacion=p.corte||'';card.append(pub);
   const acciones=node('div');acciones.className='pe-acciones';acciones.append(boton('Consultar',()=>abrirPrevia(p.id,false)));
   if(p.corte&&panel.vigente&&!panel.ciclo_finalizado)acciones.append(boton('Reabrir',async()=>{if(confirm('¿Reabrir este periodo? Se retirarán sus resultados publicados mientras haces las correcciones.'))await mutar('reabrir_corte',{corte:p.corte});}));
   else if(panel.vigente&&!panel.ciclo_finalizado&&p.desde<=panel.hoy){const cerrarPeriodo=boton('Finalizar',()=>abrirPrevia(p.id,true));cerrarPeriodo.className='boton-principal';acciones.append(cerrarPeriodo);}
   if(!p.corte&&panel.vigente&&!panel.ciclo_finalizado){
    acciones.append(boton('Editar',()=>abrirPeriodo(p)),boton('Eliminar',async()=>{if(confirm(`¿Eliminar el periodo «${p.nombre}»? Solo es posible si no tiene puntajes guardados.`))await mutar('periodo_eliminar',{periodo:p.id,anterior:original(p)});}));
   }
   card.append(acciones);destino.append(card);
  }
  const abiertos=periodos.filter(p=>!p.corte).length;
  $('peEstadoAnual').textContent=!panel.vigente?'Archivo de consulta. Los participantes y periodos de este ciclo se conservan.':panel.ciclo_finalizado?'El resultado anual está publicado.':abiertos?`Quedan ${abiertos} periodos por cerrar. Los resultados anuales siguen sin publicarse.`:'Revisa el resultado anual antes de publicarlo. Los perfiles y el historial se conservarán.';
  $('cpFinalizarCiclo').textContent=panel.ciclo_finalizado?'Reabrir ciclo':'Finalizar ciclo';
  $('cpFinalizarCiclo').onclick=async()=>{if(panel.ciclo_finalizado){if(confirm('¿Reabrir el ciclo? Se retirará el resultado anual publicado.'))await mutar('reabrir_ciclo',{});}else await abrirPrevia(null,true);};
  const rev=revision;
  void obtenerNotificacionesResultados().then(notis=>{if(rev!==revision)return;for(const p of periodos.filter(p=>p.corte)){const n=notis.find(n=>n.corte===p.corte);const destino=document.querySelector(`[data-periodo="${p.id}"] .pe-publicacion`);if(destino&&n)destino.textContent=n.vigente?`Publicado hasta ${instante(n.publicado_hasta)}`:n.retirada?'Publicación retirada.':'La publicación de resultados terminó.';}}).catch(()=>{});
 }

 function pintarMiembros(){const destino=$('peMiembrosTabla');destino.replaceChildren();const estado=$('peEstadoMiembros').value;const miembros=(obtenerPanel().integrantes||[]).filter(u=>estado==='todos'||Boolean(u.inscrito??u.activo)===(estado==='activos'));
  if(!miembros.length){destino.append(node('p','No hay integrantes en esta selección.'));return;}
  const {wrap,body}=tabla(['Integrante','Cargo','Unidad','Clase','Incorporación','Estado']);
  for(const u of miembros){const tr=node('tr');tr.append(node('td',u.nombre),node('td',({directiva:'Directiva',conquistador:'Conquistador',consejero:'Consejero',capitan:'Capitán'})[u.rol]||u.rol),node('td',u.unidad||'Sin asignar'),node('td',u.clase||'Sin asignar'),node('td',u.fecha_incorporacion?fecha(u.fecha_incorporacion):'—'),node('td',(u.inscrito??u.activo)?'Activa':u.fecha_baja?'Baja · '+fecha(u.fecha_baja):'Baja'));body.append(tr);}destino.append(wrap);
 }
 $('peEstadoMiembros').onchange=pintarMiembros;
 for(const [id,integrantes] of [['peTabPeriodos',false],['peTabIntegrantes',true]])$(id).onclick=()=>{$('peVistaPeriodos').hidden=integrantes;$('peIntegrantes').hidden=!integrantes;$('peTabPeriodos').setAttribute('aria-pressed',String(!integrantes));$('peTabIntegrantes').setAttribute('aria-pressed',String(integrantes));};
 $('peCiclo').onchange=async()=>{if(ocupado)return;ocupado=true;try{await cambiarCiclo($('peCiclo').value||null);}finally{ocupado=false;}};
 function abrirCiclo(){const p=obtenerPanel(),anios=aniosDisponibles(p);if(!anios.length)return;$('peAnio').min=anios[0];$('peAnio').max=anios.at(-1);$('peAnio').value=anios[0];$('peMeses').checked=true;$('peCicloError').textContent='';$('peSeleccion').replaceChildren();for(const u of p.catalogo_integrantes||[]){if(!u.activo_club)continue;const label=node('label');const input=document.createElement('input');input.type='checkbox';input.value=u.id_usuario;label.append(input,node('span',u.nombre));$('peSeleccion').append(label);}editado=false;$('peCicloDialogo').showModal();}
 $('peNuevoCiclo').onclick=abrirCiclo;
 $('peCopiar').onclick=()=>{const ids=new Set((obtenerPanel().integrantes||[]).filter(u=>u.inscrito??u.activo).map(u=>u.id_usuario));$('peSeleccion').querySelectorAll('input').forEach(c=>c.checked=ids.has(c.value));editado=true;};
 $('peLimpiar').onclick=()=>{$('peSeleccion').querySelectorAll('input').forEach(c=>c.checked=false);editado=true;};
 $('peCicloForm').oninput=()=>editado=true;
 $('peCicloForm').onsubmit=async e=>{e.preventDefault();if(ocupado)return;ocupado=true;const btn=e.submitter;if(btn)btn.disabled=true;try{const local=await estadoCompetenciaLocal();if(local?.cola?.length||local?.asistencias?.cola?.length||local?.competencia?.cola?.length)throw new Error('Sincroniza los registros pendientes antes de crear otro ciclo.');await guardarOrganizacion('ciclo',{id_ciclo:obtenerPanel().ciclos.find(c=>c.es_activo)?.id_ciclo||null,anio:Number($('peAnio').value),meses:$('peMeses').checked,integrantes:[...$('peSeleccion').querySelectorAll('input:checked')].map(c=>c.value)});cerrar();await cambiarCiclo(null);window.dispatchEvent(new Event('ciclo-creado'));}catch(e){$('peCicloError').textContent=e.message;}finally{ocupado=false;if(btn)btn.disabled=false;}};
 $('peNuevo').onclick=()=>abrirPeriodo();
 $('peMesesCrear').onclick=()=>{if(!ocupado)void mutar('periodo_meses',{});};
 $('cpCortar').oninput=()=>{editado=true;$('peCrearError').textContent='';};
 $('cpCortar').onsubmit=async e=>{
  e.preventDefault();if(ocupado)return;
  const p=obtenerPanel(),nombre=$('cpCorteNombre').value.trim(),desde=$('cpCorteDesde').value,hasta=$('cpCorteHasta').value;
  let error=!nombre?'Escribe un nombre para el periodo.':hasta<desde?'La fecha de fin debe ser igual o posterior al inicio.':desde<`${p.anio}-01-01`||hasta>`${p.anio}-12-31`?'Las fechas deben pertenecer al ciclo.':'';
  if(!error&&(p.periodos||[]).some(c=>c.id!==editando?.id&&c.desde<=hasta&&c.hasta>=desde))error='Estas fechas se superponen con otro periodo. Ajusta el inicio o el fin.';
  if(error){$('peCrearError').textContent=error;return;}
  ocupado=true;try{if(await (editando?mutar('periodo_editar',{periodo:editando.id,anterior:original(editando),nombre,desde,hasta}):mutar('periodo',{nombre,desde,hasta})))cerrar();else $('peCrearError').textContent=$('cpMensaje').textContent;}finally{ocupado=false;}
 };
 async function abrirPrevia(id,confirmar){
  if(ocupado)return;const rev=++revision;previa=null;$('pePreviaContenido').replaceChildren(node('p','Preparando resultados…'));$('pePreviaError').textContent='';$('peConfirmar').hidden=true;$('pePrevia').showModal();
  try{
   const p=obtenerPanel().vigente?await previsualizarPeriodo(id):await consultarPeriodoArchivado(id);if(rev!==revision)return;previa=p;
   $('pePreviaTitulo').textContent=confirmar?'Revisar antes de publicar':p.nombre;
   const destino=$('pePreviaContenido');destino.replaceChildren(node('h3',p.nombre),node('p',fecha(p.desde)+' — '+fecha(p.hasta)));
   if(p.anticipado){const nota=node('p',`Cierre anticipado: la fecha final cambiará del ${fecha(p.hasta_prevista)} al ${fecha(p.hasta)}. Podrás comenzar otro periodo al día siguiente.`);nota.className='cp-aviso';destino.append(nota);}
   if(p.pendientes.length){const aviso=node('div');aviso.className='cp-aviso';aviso.append(node('strong',`${p.pendientes.length} reuniones pendientes de calificar o cerrar`));const lista=node('ul');for(const r of p.pendientes)lista.append(node('li',`${fecha(r.fecha)} · ${r.nombre}`));aviso.append(lista,node('p','Si confirmas, se publicarán únicamente los puntos guardados.'));destino.append(aviso);}
   for(const [clave,titulo] of [['unidades','Unidades'],['individual','Conquistadores'],['consejeros','Consejeros']]){
    destino.append(node('h3',titulo));const filas=p.resultados[clave]||[];
    if(!filas.length){destino.append(node('p','Sin puntos registrados.'));continue;}
    const {wrap,body}=tabla(['Lugar','Nombre','Puntos']);let anterior=null,lugar=0;
    filas.forEach((f,i)=>{if(f.puntos!==anterior)lugar=i+1;anterior=f.puntos;const tr=node('tr');tr.append(node('td',lugar),node('td',f.nombre),node('td',f.puntos));body.append(tr);});destino.append(wrap);
   }
   if(confirmar){destino.append(node('p',p.anual?'El resultado anual quedará publicado al cerrar el ciclo.':'Los resultados y reconocimientos del mes se mostrarán durante 3 días. Si hay empate, se reconocerá a todos los ganadores.'));if(p.bloqueo)$('pePreviaError').textContent=p.bloqueo;$('peConfirmar').hidden=!p.puede_cerrar;}
  }catch(e){if(rev===revision){$('pePreviaContenido').replaceChildren();$('pePreviaError').textContent=e.message;}}
 }
 $('peConfirmar').onclick=async()=>{if(!previa||ocupado)return;ocupado=true;try{if(await mutar(previa.anual?'finalizar_ciclo':'finalizar',{...(previa.anual?{}:{periodo:previa.periodo}),revision:previa.revision})){cerrar();window.dispatchEvent(new Event('resultados-publicados'));}else $('pePreviaError').textContent=$('cpMensaje').textContent;}finally{ocupado=false;}};
 return {pintar,reiniciar(){ofrecido=false;cerrar();},puedeSalir(){if(ocupado)return false;if(editado&&!confirm('Hay un periodo sin guardar. ¿Salir?'))return false;cerrar();return true;}};
}
