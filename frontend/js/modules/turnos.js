// Turnos de programa: qué unidad dirige cada reunión por venir. El reparto lo hace el servidor.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {campo} from '../lib/ventana.js';
import {crearListaOrden} from '../lib/lista-orden.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {obtenerTurnos,ordenarTurnos,intercambiarTurno} from '../services/turnos.js';
const LAPIZ='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.800" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20l1-4.500L16.500 4a2.100 2.100 0 0 1 3 3L8 18.500 4 20ZM14.500 6l3 3"/></svg>';
const A_LA_VISTA=8,CAMBIOS=6;
const dia=f=>new Date(`${f}T12:00:00`),corta=f=>f?dia(f).toLocaleDateString('es-MX',{day:'numeric',month:'short'}):'Sin fecha';
export const fechaLarga=f=>{const t=dia(f).toLocaleDateString('es-MX',{weekday:'long',day:'numeric',month:'long'}).replace(',','');return t[0].toUpperCase()+t.slice(1);};
const conClase=(tag,texto,clase)=>{const e=node(tag,texto);e.className=clase;return e;};
const vigentes=turnos=>turnos.filter(t=>!t.cancelada&&t.id_unidad);

// Cada unidad toma la siguiente fecha vigente; la última espera la próxima reunión que se programe.
export function recorrido(turnos,id){
 const lista=vigentes(turnos),i=lista.findIndex(t=>t.id===id);
 return i<0?[]:lista.slice(i).map((t,k,resto)=>({unidad:t.unidad,antes:t.fecha,despues:resto[k+1]?.fecha||null}));
}
export function listaCambios(cambios){
 const caja=conClase('ul','','tur-cambios');
 for(const c of cambios.slice(0,CAMBIOS)){const fila=node('li');fila.append(node('strong',c.unidad),node('span',corta(c.antes)),node('span','→'),node('b',corta(c.despues)));caja.append(fila);}
 const resto=cambios.length-CAMBIOS;if(resto>0)caja.append(conClase('li',`y ${resto} ${resto===1?'turno':'turnos'} más`,'tur-resto'));
 return caja;
}
// El mismo criterio del servidor: el turno siguiente de esa unidad, si no el anterior, si no el que espera fecha.
function contraparte(turnos,turno,unidad){
 const lista=vigentes(turnos),i=lista.findIndex(t=>t.id===turno.id);
 return lista.slice(i+1).find(t=>t.id_unidad===unidad)||lista.slice(0,i).reverse().find(t=>t.id_unidad===unidad)||null;
}
export function crearTurnos(ventana){
 const caja=conClase('div','','tur-columnas');caja.id='calTurnos';caja.hidden=true;
 let revision=0,admin=false,datos=null,todos=false;
 function cambiar(turno){
  const otras=datos.orden.filter(u=>u.id_unidad!==turno.id_unidad),cambios=node('div');let otra=null;
  const elegir=campo('unidad','Dirige el programa',{opciones:otras.map(u=>[u.id_unidad,u.nombre]),valor:otras[0].id_unidad}),select=elegir.querySelector('select');
  const pintarCambio=()=>{const u=otras.find(u=>u.id_unidad===select.value);otra=contraparte(datos.turnos,turno,u.id_unidad);cambios.replaceChildren(listaCambios([{unidad:u.nombre,antes:otra?.fecha,despues:turno.fecha},{unidad:turno.unidad,antes:turno.fecha,despues:otra?.fecha}]));};
  select.onchange=pintarCambio;pintarCambio();
  ventana.abrir({titulo:fechaLarga(turno.fecha),accion:'Intercambiar',campos:[elegir,cambios],guardar:async()=>{await intercambiarTurno(turno.id,turno.id_unidad,select.value,otra?.id||null);void cargar();},alConflicto:()=>void cargar()});
 }
 function fila(t,siguiente){
  const e=conClase('li','','tur-fila'),fecha=conClase('span','','tur-dia'),texto=conClase('span','','tur-texto'),d=dia(t.fecha);e.dataset.id=t.id;
  if(t.cancelada)e.dataset.estado='cancelada';else if(siguiente)e.dataset.estado='siguiente';
  fecha.append(node('b',d.getDate()),node('span',d.toLocaleDateString('es-MX',{month:'short'})));
  const nombre=node('strong',t.cancelada?'Cancelada':t.unidad||'Sin unidad');if(t.mia)nombre.append(' ',conClase('span','Tu unidad','insignia'));
  texto.append(nombre,node('small',t.cancelada?[t.motivo,t.nombre].filter(Boolean).join(' · '):`${t.nombre} · ${t.hora}`));e.append(fecha,texto);
  if(admin&&!t.cancelada&&t.id_unidad&&datos.orden.length>1){const b=conClase('button','','orden-editar');b.type='button';b.innerHTML=LAPIZ;b.setAttribute('aria-label',`Cambiar turno del ${corta(t.fecha)}`);b.onclick=()=>cambiar(t);e.append(b);}
  return e;
 }
 function verProximos(){
  const proximos=conClase('section','','tarjeta-panel');proximos.append(node('h2','Próximos programas'));
  if(!datos.turnos.length)proximos.append(vacio('calendario','Aún no hay reuniones programadas','',admin?{texto:'Programar reunión',href:'#calendario/nueva'}:null));
  else{
   const lista=conClase('ol','','tur-lista'),siguiente=vigentes(datos.turnos)[0];
   lista.append(...(todos?datos.turnos:datos.turnos.slice(0,A_LA_VISTA)).map(t=>fila(t,t===siguiente)));proximos.append(lista);
   if(!todos&&datos.turnos.length>A_LA_VISTA){const ver=conClase('button','Ver todos','boton-volver');ver.type='button';ver.onclick=()=>{todos=true;caja.firstElementChild.replaceWith(verProximos());caja.querySelectorAll('.tur-fila button')[A_LA_VISTA]?.focus();};proximos.append(ver);}
  }
  return proximos;
 }
 function verOrden(){
  const orden=conClase('section','','tarjeta-panel');orden.append(node('h2','Orden de las unidades'));
  if(!datos.orden.length)orden.append(vacio('unidad','Aún no hay unidades','',admin?{texto:'Crear unidad',href:'#organizacion'}:null));
  else if(admin)orden.append(crearListaOrden(datos.orden.map(u=>({id:u.id_unidad,nombre:u.nombre,detalle:''})),async ids=>{await ordenarTurnos(ids);await cargar(true);},e=>{if(esConflicto(e))void cargar();}));
  else{const lista=conClase('ol','','orden-lista');datos.orden.forEach((u,i)=>{const e=conClase('li','','orden-fila orden-quieta'),texto=conClase('span','','orden-texto');texto.append(node('strong',u.nombre));e.append(conClase('span',i+1,'orden-lugar'),texto);lista.append(e);});orden.append(lista);}
  return orden;
 }
 // soloProximos conserva la lista que se está arrastrando y su foco.
 async function cargar(soloProximos=false){
  const actual=++revision;
  try{const nuevos=await obtenerTurnos();if(actual!==revision)return;datos=nuevos;
   if(soloProximos&&caja.children.length===2)caja.firstElementChild.replaceWith(verProximos());else caja.replaceChildren(verProximos(),verOrden());}
  catch(e){if(actual!==revision)return;caja.replaceChildren(vacio('sinconexion',mensajeError(e,'No se pudieron cargar los turnos.'),'',{texto:'Reintentar',alPulsar:()=>void cargar()}));}
 }
 return {caja,cargar,abrir(esAdmin){admin=esAdmin;todos=false;caja.replaceChildren(conClase('p','Cargando…','cargando'));return cargar();},reiniciar(){revision++;datos=null;caja.replaceChildren();}};
}
