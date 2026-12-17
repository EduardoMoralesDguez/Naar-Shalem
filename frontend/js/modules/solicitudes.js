import {telefonoLegible} from '../lib/campos.js';
import {listarSolicitudes,resolverSolicitud,aceptarSolicitud,perfilesSolicitud,ligarSolicitud,directivaEditable,publicarDirectivo,ordenarDirectiva} from '../services/publica.js';
import {obtenerUsuarios} from '../services/catalogo.js';
import {decidirCuenta,invitarCuenta} from '../services/personales.js';
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {icono} from '../lib/iconos.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {crearListaOrden} from '../lib/lista-orden.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {alVolver} from '../lib/recarga.js';
import {navegacionAdministracion} from '../lib/competencia-nav.js';
const vista=node('section');vista.id='vistaSolicitudes';vista.className='vista';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Administración</h1></header><nav class="pestanas admin-nav" aria-label="Administración">${navegacionAdministracion('solicitudes')}</nav><section class="so-bandeja"><header class="barra-seccion"><h2>Solicitudes de ingreso</h2><label class="campo-linea">Ver<select id="soFiltro"><option value="Pendiente">Pendientes</option><option value="Aceptada">Aceptadas</option><option value="Rechazada">Rechazadas</option><option value="">Todas</option></select></label></header><p id="soEstado" role="status"></p><div id="soLista" class="so-lista"></div></section><details class="tarjeta-panel so-contactos"><summary>Directiva en la página del club</summary><div id="soDirectiva"></div></details><dialog id="soDialogo" aria-labelledby="soTitulo"><h2 id="soTitulo" tabindex="-1"></h2>
<section id="soElegir" class="so-paso"><p id="soElegirTexto" role="status"></p><div id="soPerfiles" class="so-lista"></div><form id="soBuscar" class="so-buscar"><label>Buscar por nombre<input name="texto" type="search" maxlength="100" autocomplete="off"></label><button class="boton-volver">Buscar</button></form><div class="so-acciones"><button type="button" data-cancelar class="boton-volver">Cancelar</button><button type="button" id="soNuevo" class="boton-volver">Crear perfil nuevo</button></div></section>
<form id="soAceptar" hidden><label>Nombres<input name="nombres" maxlength="100" required></label><label>Apellidos<input name="apellido" maxlength="100" required></label><div id="soDatosRevision" class="so-datos-revision"></div><div class="so-acciones"><button type="button" data-elegir class="boton-volver">Ya tiene perfil</button><button class="boton-principal">Crear perfil</button></div></form>
<form id="soLigar" hidden><p id="soLigarTexto"></p><div id="soComparar" class="so-comparar"></div><div class="so-acciones"><button type="button" data-elegir class="boton-volver">Volver</button><button class="boton-principal">Ligar a este perfil</button></div></form>
<section id="soInvitar" class="so-paso" hidden><p id="soInvitarTexto"></p><div class="so-acciones"><button type="button" id="soVerPerfil" class="boton-volver">Ahora no</button><button type="button" id="soEnviarInvitacion" class="boton-principal">Enviar invitación</button></div></section>
<p id="soError" role="alert"></p></dialog>`;
document.getElementById('aplicacion').append(vista);
const $=id=>document.getElementById(id);
const dia=valor=>new Date(valor).toLocaleDateString('es-MX',{day:'numeric',month:'short',year:'numeric'});
let revision=0,ocupado=false,seleccion=null,elegido=null,ligado=null,busqueda=0,autorizado=false;
const boton=(t,fn)=>{const b=node('button',t);b.type='button';b.className='boton-volver';b.onclick=fn;return b;};
export function puedeSalirSolicitudes(){return !ocupado&&contacto.puedeSalir()&&(!$('soDialogo').open||ligado||confirm('¿Cerrar la revisión sin terminarla?'));}
export function reiniciarSolicitudes(){revision++;autorizado=false;seleccion=elegido=ligado=null;busqueda++;$('soDialogo').close();$('soPerfiles').replaceChildren();$('soComparar').replaceChildren();$('soLista').replaceChildren();$('soDirectiva').replaceChildren();contacto.cerrar();}
export async function abrirSolicitudes(perfil){autorizado=perfil.rol==='directiva';if(!autorizado){vista.hidden=true;return;}await Promise.all([cargar(),cargarDirectiva()]);}
async function cargar(){if(!autorizado)return;const rev=revision;if(!$('soLista').children.length)$('soEstado').textContent='Cargando…';
 try{const filas=await listarSolicitudes($('soFiltro').value);if(rev!==revision)return;$('soLista').replaceChildren();$('soEstado').textContent='';
 if(!filas.length)$('soLista').append(vacio('sobre',({Pendiente:'No hay solicitudes pendientes',Aceptada:'Aún no hay solicitudes aceptadas',Rechazada:'No hay solicitudes rechazadas'})[$('soFiltro').value]||'Aún no hay solicitudes',''));
 for(const s of filas){const card=node('article'),cabecera=node('header'),estado=node('span',s.estado);estado.className='so-insignia';estado.dataset.estado=s.estado;cabecera.className='so-fila';cabecera.append(node('h3',s.nombre_menor),estado);card.append(cabecera,node('p','Recibida el '+dia(s.creado_en)+(s.fecha_nacimiento?' · Nació el '+dia(s.fecha_nacimiento+'T12:00:00'):'')),node('p','Tutor: '+s.nombre_tutor));
 const tel=node('a',telefonoLegible(s.telefono));tel.href='tel:'+s.telefono.replace(/[^+0-9]/g,'');card.append(tel);if(s.parentesco)card.append(node('span',' · '+s.parentesco));
 if(s.correo){const mail=node('a',s.correo);mail.href='mailto:'+s.correo;card.append(node('span',' · '),mail);}
 // 059: lo que pide la solicitud en tres pasos. La ficha completa se ve en el perfil al aceptarla.
 const extra=[s.clase&&'Clase a cursar: '+s.clase,[s.domicilio_calle,s.domicilio_ciudad,s.domicilio_estado,s.domicilio_cp].filter(Boolean).join(', '),
  s.bautizado!=null&&((s.bautizado?'Bautizado':'No bautizado')+(s.iglesia?' · '+s.iglesia:'')),s.ficha&&('Ficha de salud llena'+(s.ficha.alergias?' · Alergias: '+s.ficha.alergias:'')+(s.ficha.alergia_medicamentos?' · Alergia a medicamentos: '+s.ficha.alergia_medicamentos:''))].filter(Boolean);
 for(const linea of extra){const p=node('p',linea);p.className='so-extra';card.append(p);}const mensaje=node('p',s.mensaje);mensaje.className='so-mensaje';card.append(mensaje);
 const acciones=node('div');acciones.className='so-acciones';
 if(s.estado==='Pendiente'){acciones.append(boton('Revisar',()=>revisar(s)),boton('Rechazar',async()=>{if(ocupado||!confirm('¿Rechazar esta solicitud?'))return;ocupado=true;try{await resolverSolicitud({p_solicitud:s.id,p_accion:'Rechazar'});await cargar();}catch(e){$('soEstado').textContent=mensajeError(e);}finally{ocupado=false;}}));}
 if(s.id_usuario){const a=node('a','Ver perfil');a.href='#perfil/'+s.id_usuario;const asignar=node('a','Asignar unidad y clase');asignar.href='#administracion/asignaciones/'+s.id_usuario;a.className=asignar.className='boton-volver';acciones.append(a,asignar);}card.append(acciones);$('soLista').append(card);}
 }catch(e){if(rev===revision)$('soEstado').textContent=mensajeError(e);}}
// Revisión: elegir el perfil que ya existe o crear uno nuevo. Directiva siempre decide.
const CAMPOS=[['fecha_nacimiento','Fecha de nacimiento'],['correo_personal','Correo personal'],['telefono_personal','Teléfono personal'],['nombre_tutor','Padre, madre o tutor'],['telefono_tutor','Teléfono del tutor']];
const COINCIDE={nombre:'nombre',fecha_nacimiento:'fecha de nacimiento',telefono_tutor:'teléfono del tutor',correo_personal:'correo'};
const deSolicitud=s=>({fecha_nacimiento:s.fecha_nacimiento,correo_personal:s.correo?.toLowerCase(),telefono_personal:s.telefono_personal,nombre_tutor:s.nombre_tutor,telefono_tutor:s.telefono});
const comparable=(campo,valor)=>campo.startsWith('telefono')?valor.replace(/[^0-9]/g,'').slice(-10):valor.trim().toLowerCase();
const legible=(campo,valor)=>campo==='fecha_nacimiento'?dia(valor+'T12:00:00'):campo.startsWith('telefono')?telefonoLegible(valor):valor;
function paso(id,titulo){for(const x of ['soElegir','soAceptar','soLigar','soInvitar'])$(x).hidden=x!==id;$('soTitulo').textContent=titulo;$('soError').textContent='';if($('soDialogo').open){$('soDialogo').scrollTop=0;$('soTitulo').focus();}}
function bloquear(si){ocupado=si;$('soDialogo').querySelectorAll('button').forEach(b=>b.disabled=si);}
function revisar(s){seleccion=s;elegido=ligado=null;$('soBuscar').reset();llenarNuevo(s);paso('soElegir','Revisar solicitud');$('soDialogo').showModal();$('soTitulo').focus();void buscarPerfiles();}
async function buscarPerfiles(texto=''){const turno=++busqueda,s=seleccion;$('soPerfiles').replaceChildren();$('soElegirTexto').textContent='Buscando perfiles…';$('soError').textContent='';
 try{const lista=await perfilesSolicitud({p_solicitud:s.id,p_buscar:texto||null});if(turno!==busqueda||seleccion!==s)return;
 $('soElegirTexto').textContent=lista.length?(texto?'Elige el perfil de '+s.nombre_menor+'.':'Perfiles parecidos a '+s.nombre_menor):(texto?'No hay perfiles con ese nombre.':'No encontramos perfiles parecidos a '+s.nombre_menor+'.');
 for(const p of lista){const card=node('article'),fila=node('div');fila.className='so-fila';fila.append(node('h3',p.nombre));if(p.cuenta!=='Sin cuenta'){const c=node('span',p.cuenta);c.className='so-insignia';fila.append(c);}card.append(fila,node('p',[p.unidad||'Sin unidad',p.clase||'Sin clase'].join(' · ')));
 if(p.coincide.length)card.append(node('p','Coincide: '+p.coincide.map(c=>COINCIDE[c]).join(', ')+'.'));
 const acciones=node('div');acciones.className='so-acciones';
 if(p.activo){const b=boton('Es esta persona',()=>comparar(p));b.setAttribute('aria-label','Es esta persona: '+p.nombre);acciones.append(b);}else acciones.append(node('p','Perfil inactivo'));
 card.append(acciones);$('soPerfiles').append(card);}
 }catch(e){if(turno===busqueda&&seleccion===s){$('soElegirTexto').textContent='';$('soError').textContent=mensajeError(e,'No se pudieron buscar perfiles.');}}}
function llenarNuevo(s){$('soAceptar').reset();$('soAceptar').elements.nombres.value=s.nombre_menor;$('soDatosRevision').replaceChildren();
 for(const [nombre,titulo,valor,tipo,requerido] of [['fecha_nacimiento','Fecha de nacimiento',s.fecha_nacimiento,'date',true],['correo_personal','Correo personal (opcional)',s.correo,'email',false],['telefono_personal','Teléfono personal (opcional)',s.telefono_personal,'tel',false],['nombre_tutor','Padre, madre o tutor',s.nombre_tutor,'text',true],['telefono_tutor','Teléfono del tutor',s.telefono,'tel',true],['mensaje','Mensaje',s.mensaje,'textarea',false]]){const campo=node('label',titulo),input=node(tipo==='textarea'?'textarea':'input');input.name=nombre;if(tipo!=='textarea')input.type=tipo;input.value=valor||'';input.required=requerido;if(tipo==='tel')input.maxLength=20;if(tipo==='date'){input.min='1900-01-01';input.max=new Date().toLocaleDateString('en-CA');}campo.append(input);$('soDatosRevision').append(campo);}}
// Lo vacío se completa y lo distinto se elige; de inicio se conserva lo que ya tiene el perfil.
function comparar(p){elegido=p;const pedida=deSolicitud(seleccion),correoFijo=p.correo_cuenta||(['Aprobada','Invitación enviada'].includes(p.cuenta)?p.datos.correo_personal:null);$('soComparar').replaceChildren();
 $('soLigarTexto').textContent=p.cuenta==='Cuenta vinculada'?'Ya tiene cuenta':'';
 for(const [campo,titulo] of CAMPOS){const actual=(campo==='correo_personal'&&correoFijo)||p.datos[campo]||'',nuevo=pedida[campo]||'';
 const oculto=valor=>{const i=node('input');i.type='hidden';i.name=campo;i.value=valor;return i;};
 if(actual&&nuevo&&comparable(campo,actual)!==comparable(campo,nuevo)&&!(campo==='correo_personal'&&correoFijo)){const grupo=node('fieldset');grupo.append(node('legend',titulo));
 for(const [origen,valor,marcado] of [['Perfil',actual,true],['Solicitud',nuevo,false]]){const label=node('label'),radio=node('input'),texto=node('span',legible(campo,valor));radio.type='radio';radio.name=campo;radio.value=valor;radio.defaultChecked=marcado;texto.append(node('small',origen));label.append(radio,texto);grupo.append(label);}$('soComparar').append(grupo);continue;}
 const fila=node('div'),valor=actual||nuevo;fila.className='so-dato';fila.append(node('span',titulo),node('strong',valor?legible(campo,valor):'Sin registrar'));if(!actual&&nuevo){const marca=node('small','Se agrega');marca.className='so-agrega';fila.append(marca);}fila.append(oculto(valor));$('soComparar').append(fila);}
 paso('soLigar',p.nombre);}
function irAlPerfil(){const id=ligado.id;ligado=null;$('soDialogo').close();location.hash='#perfil/'+id;}
alVolver(()=>{if(autorizado&&!vista.hidden&&!ocupado&&!$('soDialogo').open)return cargar();});
$('soFiltro').onchange=cargar;$('soDialogo').querySelector('[data-cancelar]').onclick=()=>{if(!ocupado)$('soDialogo').close();};$('soDialogo').querySelectorAll('[data-elegir]').forEach(b=>b.onclick=()=>paso('soElegir','Revisar solicitud'));$('soNuevo').onclick=()=>paso('soAceptar','Crear perfil');$('soBuscar').onsubmit=e=>{e.preventDefault();if(!ocupado&&seleccion)void buscarPerfiles(e.target.elements.texto.value.trim());};$('soDialogo').oncancel=e=>{if(ocupado)e.preventDefault();};
$('soAceptar').onsubmit=async e=>{e.preventDefault();if(ocupado||!seleccion||!autorizado)return;const form=e.target;bloquear(true);
 try{const datos=Object.fromEntries(new FormData(form));const id=await aceptarSolicitud({p_solicitud:seleccion.id,p_nombres:datos.nombres.trim(),p_apellido:datos.apellido.trim(),p_datos:datos});$('soDialogo').close();window.dispatchEvent(new Event('solicitud-aceptada'));bloquear(false);location.hash='#perfil/'+id;}
 catch(err){$('soError').textContent=mensajeError(err);}finally{bloquear(false);}};
$('soLigar').onsubmit=async e=>{e.preventDefault();if(ocupado||!seleccion||!elegido||!autorizado)return;const rev=revision,p=elegido,datos=Object.fromEntries(new FormData(e.target));$('soError').textContent='';bloquear(true);
 try{await ligarSolicitud({p_solicitud:seleccion.id,p_usuario:p.id_usuario,p_datos:{...datos,anterior:p.datos}});if(rev!==revision)return;ligado={id:p.id_usuario,cuenta:p.cuenta};bloquear(false);void cargar();
 if(p.cuenta==='Cuenta vinculada')irAlPerfil();else{$('soInvitarTexto').textContent=p.nombre+' · '+datos.correo_personal;paso('soInvitar','Crear su cuenta');}}
 catch(err){if(rev!==revision)return;bloquear(false);if(err?.code==='40001'){await cargar();if(rev!==revision)return;paso('soElegir','Revisar solicitud');void buscarPerfiles().then(()=>{if(rev===revision)$('soError').textContent=mensajeError(err);});}else $('soError').textContent=mensajeError(err);}
 finally{if(rev===revision)bloquear(false);else ocupado=false;}};
$('soVerPerfil').onclick=()=>{if(!ocupado&&ligado)irAlPerfil();};
$('soEnviarInvitacion').onclick=async()=>{if(ocupado||!ligado||!autorizado)return;const rev=revision,actual=ligado;$('soError').textContent='';bloquear(true);
 try{if(!['Aprobada','Invitación enviada'].includes(actual.cuenta)){await decidirCuenta(actual.id,true);actual.cuenta='Aprobada';}await invitarCuenta(actual.id);if(rev!==revision)return;bloquear(false);irAlPerfil();}
 catch(err){if(rev===revision)$('soError').textContent=mensajeError(err,'No se pudo enviar la invitación. Inténtalo de nuevo o hazlo desde su perfil.');}finally{bloquear(false);}};
// Tras ligar, cerrar con Escape equivale a «Ahora no».
$('soDialogo').onclose=()=>{busqueda++;if(ligado)ligado=null;};
const LAPIZ='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20l1-4.500L16.500 4a2.100 2.100 0 0 1 3 3L8 18.500 4 20ZM14.500 6l3 3"/></svg>';
const contacto=crearVentana(vista,'soContacto');
const resumen=d=>[d.cargo,d.telefono?telefonoLegible(d.telefono):d.telefono_perfil?'Teléfono sin publicar':'Sin teléfono'].join(' · ');
function editarContacto(d,fila){
 const perfil=node('a');perfil.className='boton-volver orden-perfil';perfil.append(icono('persona'),'Editar perfil');perfil.href='#editar/'+d.id_usuario;
 // El teléfono del perfil es privado: se propone aquí y solo se publica al guardar.
 contacto.abrir({titulo:d.nombre,accion:d.telefono_perfil?'Publicar':'Guardar',campos:[campo('cargo','Cargo',{valor:d.cargo,required:true,minlength:2,maxlength:80}),campo('telefono','Teléfono en la página (opcional)',{tipo:'tel',valor:d.telefono||d.telefono_perfil}),perfil],
  guardar:async form=>{const cargo=form.elements.cargo.value.trim(),telefono=form.elements.telefono.value.trim();await publicarDirectivo({p_usuario:d.id_usuario,p_cargo:cargo,p_telefono:telefono});Object.assign(d,{cargo,telefono,telefono_perfil:null});fila().textContent=resumen(d);}});}
function listaDirectiva(lista){
 const caja=crearListaOrden(lista.map(d=>{const accion=node('button');accion.type='button';accion.className='orden-editar';accion.innerHTML=LAPIZ;accion.setAttribute('aria-label','Editar a '+d.nombre);accion.onclick=()=>editarContacto(d,()=>accion.closest('.orden-fila').querySelector('small'));return {id:d.id_usuario,nombre:d.nombre,detalle:resumen(d),accion};}),ordenarDirectiva,e=>{if(esConflicto(e))void cargarDirectiva();});
 return caja;}
async function cargarDirectiva(){if(!autorizado)return;const rev=revision;try{const [lista,todos]=await Promise.all([directivaEditable(),obtenerUsuarios(true).catch(()=>[])]);if(rev!==revision)return;const publicos=new Set(lista.map(d=>d.id_usuario)),faltan=todos.filter(u=>u.rol==='directiva'&&u.es_activo&&!publicos.has(u.id_usuario));$('soDirectiva').replaceChildren();if(!lista.length&&!faltan.length)$('soDirectiva').append(vacio('personas','Aún no hay directivos','',{texto:'Ver integrantes',href:'#consultar'}));
 if(lista.length)$('soDirectiva').append(listaDirectiva(lista));
 if(faltan.length){const sinCuenta=node('ul');sinCuenta.className='orden-lista';for(const u of faltan){const nombre=`${u.nombres} ${u.apellido}`,fila=node('li'),texto=node('span'),invitar=node('a','Invitar');fila.className='orden-fila orden-fija';texto.className='orden-texto';texto.append(node('strong',nombre),node('small','Sin cuenta'));invitar.className='boton-volver';invitar.href='#perfil/'+u.id_usuario;invitar.setAttribute('aria-label','Invitar a '+nombre);fila.append(texto,invitar);sinCuenta.append(fila);}$('soDirectiva').append(sinCuenta);}
 }catch(e){if(rev===revision)$('soDirectiva').textContent=mensajeError(e);}}
