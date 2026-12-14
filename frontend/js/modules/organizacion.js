import {navegacionAdministracion} from '../lib/competencia-nav.js';
import {rutaFoto} from '../lib/foto-estatica.js';
import {vacio} from '../lib/vacio.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import {obtenerPuntajeUnidad} from '../services/competencia.js';
import {colorearNombre,colorHex,colorearAvatar,ordenarIntegrantes} from '../lib/colores.js';
import { obtenerOrganizacion,guardarOrganizacion } from '../services/organizacion.js';
const $=id=>document.getElementById(id);
const vista=document.createElement('section');vista.id='vistaOrganizacion';vista.className='vista';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Organización</h1><label id="orgCicloCampo" class="campo-linea">Ciclo<select id="orgCiclo"></select></label></header><nav id="orgAdminNav" class="pestanas admin-nav" aria-label="Administración" hidden></nav>
<p id="orgMensaje" class="aviso" role="status"></p><nav class="pestanas org-tabs" aria-label="Organización"><button data-tab="unidades">Unidades</button><button data-tab="clases">Clases</button></nav>
<section id="orgUnidades"><div id="orgUnidadCabecera" class="barra-seccion"><h2>Unidades</h2><button id="orgNuevaUnidad" class="boton-principal">Nueva unidad</button></div><div id="orgUnidadLista" class="org-grid"></div><section id="orgUnidadPerfil" hidden></section></section>
<section id="orgClases" hidden><div id="orgClaseCabecera" class="barra-seccion"><h2>Clases</h2><button id="orgNuevaClase" class="boton-principal">Nueva clase</button></div><div id="orgClaseLista" class="org-grid"></div><section id="orgClasePerfil" hidden></section></section>
<section id="orgAsignaciones" hidden><div class="barra-seccion filtros"><label class="crece">Buscar<input id="orgBuscar" type="search" placeholder="Nombre del integrante"></label><label>Mostrar<select id="orgFiltro"><option value="">Todos</option><option value="sin-unidad">Sin unidad</option><option value="sin-inscripcion">Sin inscripción</option></select></label></div><div id="orgMiembrosTabla" class="tabla-caja"><table><thead><tr><th>Integrante</th><th>Cargo</th><th>Unidad</th><th>Clase</th><th>Inscripción</th><th><span class="sr-only">Acciones</span></th></tr></thead><tbody id="orgMiembros"></tbody></table></div><div id="orgMiembrosVacio"></div></section>
<dialog id="orgDialogo"><form id="orgForm"><h2 id="orgTitulo"></h2><fieldset id="orgCampos"></fieldset><p id="orgError" role="alert"></p><div class="acciones"><button type="button" id="orgCancelar" class="boton-volver">Cancelar</button><button class="boton-principal">Guardar</button></div></form></dialog>`;
$('aplicacion').append(vista);
let panel,perfil,revision=0,ocupado=false,escritura=null,editando=null,sucio=false,tab='unidades',unidadSeleccionada=null,claseSeleccionada=null,alCambiar,recordada=null;
const admin=()=>panel?.rol==='directiva';
const puedeAdministrar=()=>admin()&&panel?.vigente;
const cuantos=n=>n===0?'Sin integrantes':`${n} ${n===1?'integrante':'integrantes'}`;
const crear=(tag,texto)=>{const e=document.createElement(tag);e.textContent=texto??'';return e;};
const btn=(texto,fn)=>{const e=crear('button',texto);e.type='button';e.className='boton-volver';e.onclick=fn;return e;};
function mensaje(t){$('orgMensaje').textContent=t;}
function bloquear(v){ocupado=v;vista.querySelectorAll('button,select,input,textarea').forEach(e=>e.disabled=v);}
// «ocupado» solo evita tocar los controles; lo que impide salir es una escritura en curso, no una consulta.
async function escribir(fn){const turno=escritura={};try{return await fn();}finally{if(escritura===turno)escritura=null;}}
export function puedeSalirOrganizacion(){return !escritura&&(!sucio||confirm('¿Salir sin guardar los cambios?'));}
export function reiniciarOrganizacion(){if(unidadSeleccionada||claseSeleccionada)recordada={tab,unidadSeleccionada,claseSeleccionada};revision++;panel=null;perfil=null;editando=null;sucio=false;ocupado=false;escritura=null;tab='unidades';unidadSeleccionada=null;claseSeleccionada=null;$('orgClasePerfil').replaceChildren();$('orgUnidadPerfil').replaceChildren();$('orgDialogo').close();for(const id of ['orgUnidadLista','orgClaseLista','orgMiembros','orgCampos','orgMensaje','orgCiclo'])$(id).replaceChildren();}
// Devuelve false si la pantalla se abandonó o se volvió a consultar mientras respondía la red.
async function cargar(ciclo=null){const rev=++revision;bloquear(true);try{const p=await obtenerOrganizacion(ciclo);if(rev!==revision)return false;panel=p;pintar();mensaje(!panel.id_ciclo?'Aún no hay un ciclo abierto.':panel.vigente?'':'Ciclo anterior: solo consulta.');}catch(e){if(rev===revision)mensaje(mensajeError(e,'No se pudo cargar esta pantalla.'));}finally{if(rev===revision)bloquear(false);}return rev===revision;}
// Al volver a la aplicación se consulta en segundo plano, sin bloquear ni perder lo elegido.
const libre=()=>panel&&!vista.hidden&&!ocupado&&!editando&&!hayDialogo();
alVolver(async()=>{if(!libre())return;const rev=revision;try{const p=await obtenerOrganizacion(panel.id_ciclo);if(rev!==revision||!libre())return;panel=p;pintar();}catch{/* Se conserva lo que ya está en pantalla. */}});
// filtro: 'sin-unidad' o el integrante que se va a asignar. regresando: vuelve a la unidad o clase desde la que se abrió un perfil.
export async function abrirOrganizacion(p,callback,seccion='unidades',filtro=null,regresando=false){perfil=p;const administrativa=p.rol==='directiva'&&seccion==='asignaciones';tab=administrativa?seccion:'unidades';if(regresando&&recordada&&!administrativa)({tab,unidadSeleccionada,claseSeleccionada}=recordada);recordada=null;vista.querySelector('h1').textContent=administrativa?'Administración':'Organización';$('orgAdminNav').hidden=!administrativa;$('orgAdminNav').innerHTML=administrativa?navegacionAdministracion(tab):'';vista.querySelector('.org-tabs').hidden=administrativa;alCambiar=callback;$('orgBuscar').value='';const filtroLista=['sin-unidad','sin-inscripcion'].includes(filtro);$('orgFiltro').value=filtroLista?filtro:'';if(!await cargar())return;
 if(filtro&&!filtroLista&&panel){$('orgBuscar').value=(panel.catalogo_integrantes||panel.integrantes).find(u=>u.id_usuario===filtro)?.nombre||'';pintarMiembros();}}
function pestañas(){for(const t of ['unidades','clases','asignaciones']){const b=vista.querySelector(`[data-tab="${t}"]`);if(b)b.setAttribute('aria-pressed',String(tab===t));$(`org${t[0].toUpperCase()+t.slice(1)}`).hidden=tab!==t;}}
function pintar(){
 $('orgCiclo').replaceChildren(...panel.ciclos.map(c=>{const o=crear('option',`${c.anio}${c.es_activo?' · Actual':''}`);o.value=c.id_ciclo;return o;}));$('orgCiclo').value=panel.id_ciclo;
 $('orgNuevaUnidad').hidden=$('orgNuevaClase').hidden=!puedeAdministrar();
 $('orgCicloCampo').hidden=panel.ciclos.length<2;
 if(!panel.id_ciclo){$('orgCiclo').prepend(new Option('Sin ciclo activo',''));$('orgCiclo').value='';}
 for(const tipo of ['unidad','clase']){
 const lista=tipo==='unidad'?panel.unidades:panel.clases,contenedor=$(tipo==='unidad'?'orgUnidadLista':'orgClaseLista');contenedor.replaceChildren();
 for(const grupo of lista){
 const id=grupo[tipo==='unidad'?'id_unidad':'id_clase'];const miembros=panel.integrantes.filter(u=>u[tipo==='unidad'?'id_unidad':'id_clase']===id&&u.activo&&u.rol!=='directiva');
 if(tipo==='unidad'){
 const card=crear('article');card.className='org-unidad-card';
 const abrir=btn('',()=>{unidadSeleccionada=id;pintarPerfilUnidad();$('orgPerfilNombre').focus();});abrir.className='org-unidad-enlace';
 abrir.append(avatarUnidad(grupo));const texto=crear('span');texto.className='org-unidad-texto';texto.append(crear('strong',grupo.nombre),crear('small',grupo.es_activa?cuantos(miembros.length):'Inactiva'));abrir.append(texto);abrir.setAttribute('aria-label',`Ver perfil de ${grupo.nombre}`);card.append(abrir);contenedor.append(card);continue;
 }
 const card=crear('article');card.className='org-unidad-card';const abrir=btn('',()=>{claseSeleccionada=id;pintarPerfilClase();$('orgClaseNombre').focus();});abrir.className='org-unidad-enlace';
 const avatar=avatarUnidad(grupo);avatar.style.background=colorHex(grupo.color_distintivo)||'';const texto=crear('span');texto.className='org-unidad-texto';texto.append(crear('strong',grupo.nombre),crear('small',grupo.es_activa?cuantos(miembros.length):'Inactiva'));abrir.append(avatar,texto);abrir.setAttribute('aria-label',`Ver clase ${grupo.nombre}`);card.append(abrir);contenedor.append(card);

 }
 if(!lista.length)contenedor.append(vacio(tipo,tipo==='unidad'?'Aún no hay unidades':'Aún no hay clases',puedeAdministrar()?'':tipo==='unidad'?'La Directiva las creará en este ciclo.':'La Directiva las agregará.',puedeAdministrar()?{texto:tipo==='unidad'?'Crear unidad':'Crear clase',alPulsar:()=>editar(tipo)}:null));
 }
 pintarMiembros();pintarPerfilUnidad();pintarPerfilClase();pestañas();
}
function avatarUnidad(grupo){
 const avatar=crear('span');avatar.className='org-unidad-avatar';
 if(grupo.foto){const img=document.createElement('img');img.src=grupo.foto;img.alt='';img.onerror=()=>{avatar.replaceChildren(crear('span',grupo.nombre.slice(0,2).toUpperCase()));};avatar.append(img);}
 else avatar.textContent=grupo.nombre.slice(0,2).toUpperCase();
 avatar.setAttribute('aria-hidden','true');return avatar;
}
function pintarPerfilUnidad(){
 const grupo=panel?.unidades.find(u=>u.id_unidad===unidadSeleccionada);
 if(!grupo)unidadSeleccionada=null;
 $('orgUnidadLista').hidden=$('orgUnidadCabecera').hidden=Boolean(grupo);$('orgUnidadPerfil').hidden=!grupo;$('orgUnidadPerfil').replaceChildren();
 if(!grupo)return;
 const perfilUnidad=$('orgUnidadPerfil');
 perfilUnidad.append(btn('← Unidades',()=>{unidadSeleccionada=null;pintarPerfilUnidad();document.querySelector('#orgUnidadLista button')?.focus();}));
 const encabezado=crear('div');encabezado.className='org-perfil-cabecera org-panel';encabezado.append(avatarUnidad(grupo));
 const identidad=crear('div');identidad.className='org-perfil-identidad';const nombre=crear('h2',grupo.nombre);nombre.id='orgPerfilNombre';nombre.tabIndex=-1;identidad.append(nombre);
 if(!grupo.es_activa)identidad.append(crear('small','Inactiva'));
 if(grupo.lema)identidad.append(crear('p',grupo.lema));encabezado.append(identidad);
 const acciones=crear('div');acciones.className='org-perfil-acciones';
 if(puedeAdministrar()||(panel.vigente&&grupo.editable)){const editarUnidad=btn('Editar unidad',()=>editar('unidad',grupo));editarUnidad.id='orgEditarUnidad';acciones.append(editarUnidad);}
 if(puedeAdministrar())acciones.append(btn(grupo.es_activa?'Desactivar':'Reactivar',()=>cambiarEstado('unidad',grupo)));
 encabezado.append(acciones);perfilUnidad.append(encabezado);
 const columnas=crear('div');columnas.className='org-perfil-columnas';
 const asistencia=crear('section');asistencia.className='org-panel org-unidad-asistencia';asistencia.append(crear('h3','Asistencia'));
 const datos=grupo.asistencia;
 if(datos?.total){const porcentaje=crear('strong',`${datos.porcentaje}%`);porcentaje.id='orgPorcentajeUnidad';asistencia.append(porcentaje);const barra=document.createElement('progress');barra.max=100;barra.value=datos.porcentaje;barra.setAttribute('aria-label','Porcentaje de asistencia de la unidad');asistencia.append(barra);
 const cifras=crear('div');cifras.className='org-asistencia-cifras';for(const [clave,nombre] of [['asistencias','Asistencias'],['justificados','Justificados'],['faltas','Faltas']]){const item=crear('div');item.append(crear('strong',datos[clave]),crear('span',nombre));cifras.append(item);}asistencia.append(cifras);
 }else asistencia.append(crear('p',datos?'Aún no hay reuniones cerradas.':'Por ahora no está disponible.'));
 columnas.append(asistencia);const puntos=crear('section');puntos.className='org-panel';const rev=revision;void obtenerPuntajeUnidad(grupo.id_unidad).then(p=>{if(!p||rev!==revision||unidadSeleccionada!==grupo.id_unidad)return;puntos.append(crear('h3',p.nombre),crear('strong',`${p.puntos} puntos`));columnas.append(puntos);}).catch(()=>{});
 const porra=crear('section');porra.className='org-panel org-porra';porra.append(crear('h3','Porra'),crear('p',grupo.porra||'Aún no tienen porra.'));columnas.append(porra);perfilUnidad.append(columnas);
 const integrantes=crear('section');integrantes.className='org-panel';integrantes.append(crear('h3','Integrantes'));
 const lista=crear('div');lista.className='org-miembros-perfil';
 for(const u of panel.integrantes.filter(u=>u.id_unidad===grupo.id_unidad&&u.activo&&u.rol!=='directiva').sort(ordenarIntegrantes)){
 const a=crear('a');a.href=`#perfil/${u.id_usuario}`;a.className='org-miembro';const avatar=crear('span',u.nombre.split(/\s+/).slice(0,2).map(n=>n[0]).join(''));avatar.className='org-miembro-avatar';colorearAvatar(avatar,u.id_usuario,u);avatar.setAttribute('aria-hidden','true');const texto=crear('span');texto.append(colorearNombre(crear('strong',u.nombre),u.id_usuario),crear('small',etiquetaRol(u.rol)));a.append(avatar,texto);lista.append(a);
 }
 if(!lista.children.length)lista.append(vacio('personas','Aún no hay integrantes','',puedeAdministrar()?{texto:'Asignar integrantes',href:'#administracion/asignaciones'}:null));integrantes.append(lista);perfilUnidad.append(integrantes);
}
function etiquetaRol(r){return {directiva:'Directiva',consejero:'Consejero',capitan:'Capitán',subcapitan:'Capitán',conquistador:'Conquistador'}[r]||r;}
const fechaCorta=v=>new Date(`${v}T12:00:00`).toLocaleDateString('es-MX',{day:'numeric',month:'short',year:'numeric'});
const hoyInscripcion=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
function pintarMiembros(){if(!panel)return;$('orgMiembros').replaceChildren();const q=$('orgBuscar').value.toLocaleLowerCase('es');
 const lista=(panel.vigente||!panel.id_ciclo)&&admin()?(panel.catalogo_integrantes||panel.integrantes):panel.integrantes;
 const filtro=$('orgFiltro').value,inscrita=u=>u.inscrito??u.activo;
 const visibles=lista.filter(u=>u.nombre.toLocaleLowerCase('es').includes(q)&&(!filtro||(filtro==='sin-unidad'?inscrita(u)&&!u.id_unidad&&u.rol!=='directiva':!inscrita(u)&&u.activo_club!==false))).sort(ordenarIntegrantes);
 $('orgMiembrosTabla').hidden=!visibles.length;$('orgMiembrosVacio').replaceChildren(...(visibles.length?[]:[!lista.length?vacio('personas','Aún no hay integrantes','Registra al primero para poder asignarlo.',puedeAdministrar()?{texto:'Registrar integrante',href:'#registrar'}:null):filtro==='sin-unidad'&&!q?vacio('unidad','Todos tienen unidad'):filtro==='sin-inscripcion'&&!q?vacio('personas','Todos están inscritos'):vacio('buscar','Sin resultados','Prueba con otro nombre o filtro.')]));
 for(const u of visibles){
 const inscrito=u.inscrito??u.activo;const tr=crear('tr');tr.append(colorearNombre(crear('th',u.nombre+(u.activo_club===false?' (inactivo)':'')),u.id_usuario),crear('td',etiquetaRol(u.rol)),crear('td',panel.vigente?panel.unidades.find(x=>x.id_unidad===u.id_unidad)?.nombre||'Sin unidad':u.unidad||'Sin unidad'),crear('td',panel.vigente?panel.clases.find(x=>x.id_clase===u.id_clase)?.nombre||'Sin clase':u.clase||'Sin clase'),crear('td',inscrito?(u.fecha_incorporacion?'Desde el '+fechaCorta(u.fecha_incorporacion):'Inscrito'):u.fecha_baja?'Baja el '+fechaCorta(u.fecha_baja):'Sin inscripción'));
 const td=crear('td');if(puedeAdministrar()){
 if(inscrito){if(u.rol!=='directiva')td.append(btn('Asignar',()=>editar('asignar',u)));td.append(btn('Dar de baja',()=>editar('baja',u)));}
 else if(u.activo_club!==false)td.append(btn('Inscribir en el ciclo',()=>editar('inscribir',u)));
 }tr.append(td);$('orgMiembros').append(tr);
 }}
function campo(nombre,titulo,valor='',tipo='text',opciones=null){const label=crear('label',titulo),e=document.createElement(opciones?'select':tipo==='textarea'?'textarea':'input');e.name=nombre;
 if(opciones){for(const [id,t] of opciones){const o=crear('option',t);o.value=id;e.append(o);}}else if(tipo!=='textarea')e.type=tipo;
 e.value=valor??'';label.append(e);$('orgCampos').append(label);return e;}
function editar(tipo,g={}){
 if(ocupado)return;editando={tipo,g};sucio=false;$('orgCampos').replaceChildren();$('orgError').textContent='';$('orgTitulo').textContent={asignar:'Asignar a ',inscribir:'Inscribir a ',baja:'Dar de baja a '}[tipo]?({asignar:'Asignar a ',inscribir:'Inscribir a ',baja:'Dar de baja a '}[tipo]+g.nombre):(Object.keys(g).length?'Editar ':'Nueva ')+tipo;
 if(['inscribir','baja'].includes(tipo)){
 const fecha=campo('fecha',tipo==='inscribir'?'Fecha de incorporación':'Fecha de baja',hoyInscripcion(),'date');fecha.required=true;const anio=panel.ciclos.find(c=>c.id_ciclo===panel.id_ciclo).anio;fecha.min=tipo==='baja'?hoyInscripcion():`${anio}-01-01`;fecha.max=tipo==='baja'?hoyInscripcion():`${anio}-12-31`;if(tipo==='inscribir'){fecha.value=hoyInscripcion()<fecha.min?fecha.min:hoyInscripcion()>fecha.max?fecha.max:hoyInscripcion();
 if(g.rol!=='directiva'){
 campo('rol','Cargo',g.rol==='capitan'?'conquistador':g.rol,'text',['conquistador','consejero','capitan','directiva'].map(r=>[r,etiquetaRol(r)]));
 campo('unidad','Unidad','','text',[['','Sin unidad'],...panel.unidades.filter(u=>u.es_activa).map(u=>[u.id_unidad,u.nombre])]);
 campo('clase','Clase','','text',[['','Sin clase'],...panel.clases.filter(c=>c.es_activa).map(c=>[c.id_clase,c.nombre])]);
 }}
 }else if(tipo==='asignar'){
 campo('rol','Cargo',g.rol,'text',['conquistador','consejero','capitan','directiva'].map(r=>[r,etiquetaRol(r)]));
 campo('unidad','Unidad',g.id_unidad,'text',[['','Sin unidad'],...panel.unidades.filter(u=>u.es_activa).map(u=>[u.id_unidad,u.nombre])]);
 campo('clase','Clase',g.id_clase,'text',[['','Sin clase'],...panel.clases.filter(c=>c.es_activa).map(c=>[c.id_clase,c.nombre])]);
 }else{
 if(admin()){const n=campo('nombre','Nombre',g.nombre);n.required=true;n.maxLength=100;}
 if(tipo==='unidad'){
 campo('lema','Lema',g.lema).maxLength=255;campo('porra','Porra',g.porra,'textarea').maxLength=5000;
 const f=campo('foto','Foto de la unidad',g.url_foto||'');f.placeholder='img/unidades/archivo.webp';f.maxLength=500;if(g.foto_path||g.url_foto){const quitar=campo('quitar','Quitar foto','','checkbox');quitar.value='si';}
 }else {
 const valor=colorHex(g.color_distintivo)||'#302ca0';const hex=campo('color','Código del color',valor);hex.pattern='#[0-9A-Fa-f]{6}';hex.maxLength=7;hex.required=true;
 const selector=campo('selector','Color',valor,'color');selector.oninput=()=>{hex.value=selector.value;};hex.oninput=()=>{if(colorHex(hex.value))selector.value=hex.value;};
 }
 }
 $('orgDialogo').showModal();$('orgCampos').querySelector('input,select,textarea')?.focus();
}
async function ejecutar(accion,datos){await escribir(()=>guardarOrganizacion(accion,{id_ciclo:panel.id_ciclo,...datos}));sucio=false;await alCambiar?.();}
async function cambiarEstado(tipo,g){if(!confirm(`¿${g.es_activa?'Desactivar':'Reactivar'} ${g.nombre}?`))return;const rev=revision;bloquear(true);try{await ejecutar(`estado_${tipo}`,{id:g[tipo==='unidad'?'id_unidad':'id_clase'],version:g.version,activo:!g.es_activa});if(rev===revision)await cargar(panel.id_ciclo);}catch(e){if(rev!==revision||esConflicto(e)&&!await cargar(panel.id_ciclo))return;mensaje(mensajeError(e));}finally{if(rev===revision)bloquear(false);}}
$('orgForm').oninput=()=>{sucio=true;};
$('orgForm').onsubmit=async e=>{e.preventDefault();if(ocupado||!editando)return;const rev=revision,{tipo,g}=editando,fd=new FormData(e.target);bloquear(true);
 try{
 const datos=Object.fromEntries([...fd].filter(([k])=>!['foto','quitar','selector'].includes(k)));datos.id=(['asignar','inscribir','baja'].includes(tipo)?g.id_usuario:tipo==='unidad'?g.id_unidad:g.id_clase)||crypto.randomUUID();datos.version=g.version??null;
 if(tipo==='unidad'){datos.foto_path=g.foto_path||null;const texto=fd.get('foto')?.trim()||'';if(texto||fd.get('quitar')||g.url_foto){datos.url_foto=fd.get('quitar')?null:rutaFoto(texto,'unidades');datos.foto_path=null;}}
 await ejecutar(tipo==='unidad'&&!admin()?'identidad':tipo,datos);
 if(rev!==revision)return;editando=null;sucio=false;$('orgDialogo').close();await cargar(panel.id_ciclo);
 }catch(err){if(rev===revision){$('orgError').textContent=esConflicto(err)?'Alguien más cambió estos datos. Cierra esta ventana y vuelve a abrirla para ver lo más reciente.':mensajeError(err);
 // La lista de atrás se renueva; lo escrito en la ventana se conserva hasta cerrarla.
 if(esConflicto(err))await cargar(panel.id_ciclo);}}finally{if(rev===revision)bloquear(false);}
};
$('orgCancelar').onclick=()=>{if(sucio&&!confirm('¿Descartar los cambios?'))return;editando=null;sucio=false;$('orgDialogo').close();};
$('orgDialogo').addEventListener('cancel',e=>{if(ocupado||(sucio&&!confirm('¿Descartar los cambios?')))e.preventDefault();else{editando=null;sucio=false;}});
$('orgNuevaUnidad').onclick=()=>editar('unidad');$('orgNuevaClase').onclick=()=>editar('clase');$('orgBuscar').oninput=$('orgFiltro').onchange=pintarMiembros;
$('orgCiclo').onchange=()=>{unidadSeleccionada=null;claseSeleccionada=null;cargar($('orgCiclo').value);};
for(const b of vista.querySelectorAll('[data-tab]'))b.onclick=()=>{tab=b.dataset.tab;pestañas();};
window.addEventListener('beforeunload',e=>{if(sucio){e.preventDefault();e.returnValue='';}});

function pintarPerfilClase(){
 const clase=panel?.clases.find(c=>c.id_clase===claseSeleccionada);if(!clase)claseSeleccionada=null;
 $('orgClaseLista').hidden=$('orgClaseCabecera').hidden=Boolean(clase);const destino=$('orgClasePerfil');destino.hidden=!clase;destino.replaceChildren();if(!clase)return;
 destino.append(btn('← Clases',()=>{claseSeleccionada=null;pintarPerfilClase();document.querySelector('#orgClaseLista button')?.focus();}));
 const cabecera=crear('div');cabecera.className='org-perfil-cabecera org-panel';const avatar=avatarUnidad(clase);avatar.style.background=colorHex(clase.color_distintivo)||'';cabecera.append(avatar);const nombre=crear('h2',clase.nombre);nombre.id='orgClaseNombre';nombre.tabIndex=-1;cabecera.append(nombre);
 if(puedeAdministrar()){const editarClase=btn('Editar clase',()=>editar('clase',clase));editarClase.id='orgEditarClase';cabecera.append(editarClase,btn(clase.es_activa?'Desactivar':'Reactivar',()=>cambiarEstado('clase',clase)));}destino.append(cabecera);
 const miembros=crear('section');miembros.className='org-panel';miembros.append(crear('h3','Integrantes'));const lista=crear('div');lista.className='org-miembros-perfil';
 for(const u of panel.integrantes.filter(u=>u.id_clase===clase.id_clase&&u.activo&&u.rol!=='directiva').sort(ordenarIntegrantes)){const a=crear('a');a.className='org-miembro';a.href=`#perfil/${u.id_usuario}`;const texto=crear('span');texto.append(colorearNombre(crear('strong',u.nombre),u.id_usuario),crear('small',etiquetaRol(u.rol)));a.append(texto);lista.append(a);}
 if(!lista.children.length)lista.append(vacio('personas','Aún no hay integrantes','',puedeAdministrar()?{texto:'Asignar integrantes',href:'#administracion/asignaciones'}:null));miembros.append(lista);destino.append(miembros);
}
