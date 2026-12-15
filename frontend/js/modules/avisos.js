// Instalar la app, activar notificaciones y elegir cuáles llegan. La lista se pinta en la campana.
import {crearNodo as node} from '../lib/dom.js';
import {icono} from '../lib/iconos.js';
import {crearVentana} from '../lib/ventana.js';
import {mensajeError} from '../lib/errores.js';
import {obtenerAvisos,marcarAvisosLeidos,elegirAvisos} from '../services/avisos.js';
import {activarAvisos,apagarAvisos,avisosActivos,avisosBloqueados,compartirEnMenu,esCelular,instalada,instalar,recibeAvisos,renovarAvisos,sePuedeInstalar} from '../lib/celular.js';
const $=id=>document.getElementById(id),TIPOS={reuniones:'Reuniones y eventos',turnos:'Programas de mi unidad',tareas:'Tareas de clase',resultados:'Resultados y retos',solicitudes:'Solicitudes de ingreso'};
const enlaces=[['calendario','Ver calendario'],['clases','Ver tareas'],['competencia/retos','Ver retos'],['administracion','Ver solicitudes']];
const ventana=crearVentana($('aplicacion'),'avVentana');
const tarjeta=node('section');tarjeta.id='avTarjeta';tarjeta.className='av-tarjeta';tarjeta.hidden=true;$('inicioAvisos').before(tarjeta);
const opcion=node('a');opcion.id='avInstalar';opcion.href='#inicio';opcion.hidden=true;opcion.append(icono('instalar'),'Instalar en el celular');document.querySelector('.panel-lateral nav').append(opcion);
export const fila=node('div');fila.id='avAparato';fila.hidden=true;
export const pie=node('div');pie.className='acciones av-pie';pie.hidden=true;
const elegir=node('button','Elegir avisos');elegir.type='button';elegir.className='boton-volver';pie.append(elegir);

let usuario=null,panel=null,consultado=0,consultando=false,activo=false,ocupado=false,cerrada=false,alCambiar=()=>{};
export const alCambiarAvisos=f=>{alCambiar=f;};
export const listaAvisos=()=>(panel?.avisos||[]).map(a=>({...a,enlace:enlaces.find(([r])=>a.ruta.startsWith(r))?.[1]||'Ver'}));
const clave=t=>t==='instalar'?'naar-sin-instalar':`naar-sin-avisos-${usuario}`;
const descartada=t=>{try{return localStorage.getItem(clave(t))==='1';}catch{return false;}};
const interruptor=(titulo,encendido,nombre)=>{const l=node('label'),c=node('input');l.className='interruptor';c.type='checkbox';c.setAttribute('role','switch');c.checked=encendido;if(nombre)c.name=nombre;l.append(node('span',titulo),c);return l;};

function pasosIphone(){
 const pasos=[[compartirEnMenu?'Toca ••• y luego Compartir':'Toca Compartir','compartir'],['Elige «Agregar a inicio»','agregar'],['Toca «Agregar»',null]],lista=node('ol');lista.className='av-pasos';
 pasos.forEach(([texto,dibujo],i)=>{const li=node('li'),gesto=node('span',dibujo?'':'Agregar');gesto.className='av-gesto';gesto.setAttribute('aria-hidden','true');if(dibujo)gesto.append(icono(dibujo));li.append(node('b',i+1),node('strong',texto),gesto);lista.append(li);});
 const d=$('avPasos')||node('dialog'),cabecera=node('div'),h=node('h2','Instalar en iPhone'),x=node('button','✕');d.id='avPasos';d.setAttribute('aria-labelledby','avPasosTitulo');h.id='avPasosTitulo';cabecera.className='pe-dialogo-cabecera';x.type='button';x.className='boton-icono';x.setAttribute('aria-label','Cerrar');x.onclick=()=>d.close();
 cabecera.append(h,x);d.replaceChildren(cabecera,lista);if(!d.isConnected)$('aplicacion').append(d);d.showModal();
}
const pedirInstalar=async()=>{if(!await instalar())pasosIphone();};
opcion.onclick=e=>{e.preventDefault();void pedirInstalar();};
async function activar(){
 if(ocupado)return;ocupado=true;
 try{await activarAvisos(usuario,panel.llave);return '';}catch(e){return mensajeError(e,'No se pudieron activar las notificaciones. Inténtalo de nuevo.');}
 finally{ocupado=false;await revisar();}
}
function pintarTarjeta(){
 const tipo=cerrada||!usuario?null:sePuedeInstalar()&&!descartada('instalar')?'instalar':panel?.llave&&recibeAvisos()&&!avisosBloqueados()&&!activo&&!descartada('avisos')?'avisos':null;
 tarjeta.hidden=!tipo;opcion.hidden=!sePuedeInstalar();if(!tipo){tarjeta.replaceChildren();delete tarjeta.dataset.tipo;return;}
 if(tarjeta.dataset.tipo===tipo)return;tarjeta.dataset.tipo=tipo;
 const boton=node('button',tipo==='instalar'?'Instalar':'Activar notificaciones'),cerrar=node('button','✕'),error=node('p'),titulo=node('strong',tipo==='instalar'?'Naar-Shalem en tu celular':'Entérate de reuniones y cambios');let dibujo;
 if(tipo==='instalar'){dibujo=node('img');dibujo.src='img/icon-192.png';dibujo.alt='';dibujo.width=dibujo.height=54;}else dibujo=icono('campana');
 boton.type=cerrar.type='button';boton.className='boton-principal';cerrar.className='boton-icono';cerrar.setAttribute('aria-label','Cerrar');error.setAttribute('role','alert');
 boton.onclick=async()=>{if(tipo==='instalar')return pedirInstalar();boton.disabled=true;error.textContent=await activar();boton.disabled=false;};
 // Al cerrarla no aparece otra enseguida: lo demás sigue en el menú y en la campana.
 cerrar.onclick=()=>{try{localStorage.setItem(clave(tipo),'1');}catch{/* Sin almacenamiento vuelve a mostrarse. */}cerrada=true;pintarTarjeta();};
 tarjeta.replaceChildren(dibujo,titulo,cerrar,boton,error);
}
function pintarFila(){
 const nombre=esCelular?'En este celular':'En esta computadora';fila.replaceChildren();pie.hidden=!panel?.llave;fila.hidden=false;
 if(!panel?.llave)fila.hidden=true;
 else if(avisosBloqueados())fila.append(node('span',esCelular?'Bloqueadas en los ajustes del celular':'Bloqueadas en el navegador'));
 else if(recibeAvisos()){
  const control=interruptor(nombre,activo),c=control.querySelector('input'),error=node('p');error.setAttribute('role','alert');fila.append(control,error);
  c.onchange=async()=>{c.disabled=true;let mensaje='';
   if(c.checked)mensaje=await activar();else try{await apagarAvisos(usuario);await revisar();}catch(e){mensaje=mensajeError(e);await revisar();}
   const alerta=fila.querySelector('[role=alert]');if(alerta)alerta.textContent=mensaje;fila.querySelector('input')?.focus();};
 }else if(sePuedeInstalar()){const b=node('button','Instalar');b.type='button';b.className='boton-volver';b.onclick=()=>void pedirInstalar();fila.append(node('span',nombre),b);}
 else fila.hidden=true;
}
async function revisar(){const de=usuario,ahora=de?await avisosActivos(de).catch(()=>false):false;if(de!==usuario)return;activo=ahora;pintarTarjeta();pintarFila();}
elegir.onclick=()=>{
 const tipos=panel.tipos.filter(t=>TIPOS[t]);
 ventana.abrir({titulo:'Elegir avisos',campos:tipos.map(t=>interruptor(TIPOS[t],!panel.apagados.includes(t),t)),
  guardar:async form=>{const apagados=tipos.filter(t=>!form.elements[t].checked);await elegirAvisos(apagados);if(panel)panel.apagados=apagados;}});
};
export async function leerAvisos(){
 const nuevos=(panel?.avisos||[]).filter(a=>!a.leido);if(!nuevos.length)return;
 try{await marcarAvisosLeidos(nuevos.map(a=>a.id));for(const a of nuevos)a.leido=true;}catch{/* Siguen sin leer y se marcan la próxima vez. */}
}
// Cambian poco: cada 5 minutos, o enseguida si llega una notificación con la app abierta.
export async function cargarAvisos(forzar=false){
 if(!usuario||consultando||!navigator.onLine||!forzar&&Date.now()-consultado<300000)return;const de=usuario,primera=!panel;consultando=true;consultado=Date.now();
 try{const p=await obtenerAvisos();if(usuario!==de)return;panel=p;alCambiar();if(primera&&p.llave)await renovarAvisos(de,p.llave).catch(()=>{});}
 catch{if(usuario===de)consultado=0;}finally{consultando=false;if(usuario===de)await revisar();else void cargarAvisos();}
}
export function iniciarAvisos(id){if(usuario!==id){panel=null;consultado=0;activo=cerrada=false;usuario=id;}void revisar();void cargarAvisos();}
export function limpiarAvisos(){usuario=panel=null;consultado=0;activo=cerrada=false;ventana.cerrar();$('avPasos')?.close();pintarTarjeta();pintarFila();}
window.addEventListener('celular-cambio',()=>{if(instalada())$('avPasos')?.close();void revisar();});
navigator.serviceWorker?.addEventListener('message',e=>{
 if(e.data?.tipo==='AVISO')void cargarAvisos(true);
 if(e.data?.tipo==='ABRIR'&&typeof e.data.ruta==='string'){document.querySelectorAll('#reNotificaciones[open],#reAnuncio[open],#avPasos[open]').forEach(d=>d.close());location.hash=e.data.ruta;}
});
