import {crearNodo as node} from '../lib/dom.js';
import {obtenerNotificacionesResultados,marcarResultado,obtenerResultadoPublicado} from '../services/periodos.js';
const $=id=>document.getElementById(id);
const campana=document.createElement('button');campana.id='resultadosCampana';campana.className='re-campana';campana.type='button';campana.setAttribute('aria-label','Notificaciones');
campana.innerHTML='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9ZM10 21h4"/></svg><span id="reNoLeidas" hidden></span>';
document.querySelector('.cabecera-derecha').prepend(campana);
const avisos=document.createElement('dialog');avisos.id='reNotificaciones';avisos.setAttribute('aria-labelledby','reNotificacionesTitulo');
avisos.innerHTML='<div class="pe-dialogo-cabecera"><h2 id="reNotificacionesTitulo">Notificaciones</h2><button class="boton-volver" type="button" aria-label="Cerrar">✕</button></div><div id="reLista"></div>';
const anuncio=document.createElement('dialog');anuncio.id='reAnuncio';anuncio.setAttribute('aria-labelledby','reAnuncioTitulo');
anuncio.innerHTML='<div class="pe-dialogo-cabecera"><span class="sobre-titulo">RESULTADOS DEL CLUB</span><button class="boton-volver" type="button" aria-label="Cerrar">✕</button></div><h2 id="reAnuncioTitulo">¡Resultados publicados!</h2><div id="reAnuncioContenido"></div><div class="pe-acciones"><button class="boton-volver" type="button" id="reDespues">Cerrar</button><a class="boton-principal" href="#competencia/resultados">Ver resultados</a></div>';
$('aplicacion').append(avisos,anuncio);
avisos.querySelector('button').onclick=()=>avisos.close();anuncio.querySelector('button').onclick=()=>anuncio.close();$('reDespues').onclick=()=>anuncio.close();
let usuario=null,enInicio=false,datos=[],revision=0,timer=null,anuncioId=null,cargando=false;
function reconocimientos(p){
 const grid=node('div');grid.className='re-reconocimientos';
 for(const [clave,titulo,insignia] of [['unidades','Unidad del mes','♜'],['conquistadores','Conquistador del mes','★'],['consejeros','Consejero del mes','✦']]){
  const card=node('section');card.className='re-reconocimiento';const icon=node('span',insignia);icon.className='re-insignia';icon.setAttribute('aria-hidden','true');card.append(icon,node('h3',p.anual?titulo.replace('del mes','del año'):titulo));
  const ganadores=p.ganadores?.[clave]||[];
  for(const g of ganadores){const nombre=node('strong',g.nombre);card.append(nombre);}
  if(!ganadores.length)card.append(node('p','Sin puntajes para reconocer.'));
  if(ganadores.length>1)card.append(node('small','Reconocimiento compartido por empate'));
  grid.append(card);
 }
 return grid;
}
function vigente(p){return p.vigente&&(p.anual||new Date(p.publicado_hasta)>new Date());}
function verResultados(p){avisos.close();anuncio.close();location.hash='competencia/resultados/'+p.id;}
export async function mostrarPublicaciones(destino,seleccion=null,alTerminar=()=>{}){
 const bloque=node('section');bloque.className='re-clasificacion';destino.prepend(bloque);
 try{
  const publicaciones=(await obtenerNotificacionesResultados()).filter(vigente);if(!bloque.isConnected)return;
  if(!publicaciones.length){bloque.remove();return false;}
  const actual=seleccion?publicaciones.find(p=>p.id===seleccion):publicaciones[0];
  if(!actual){bloque.remove();return false;}
  const detalle=await obtenerResultadoPublicado(actual.id);if(!bloque.isConnected)return;
  const cabecera=node('header');cabecera.className='cp-clasificacion-cabecera';const titulo=node('div');titulo.append(node('span','RESULTADOS PUBLICADOS'),node('h2',detalle.nombre));cabecera.append(titulo);
  bloque.append(cabecera,reconocimientos(detalle));
  for(const [clave,titulo] of [['unidades','Unidades'],['individual','Conquistadores'],['consejeros','Consejeros']]){
   bloque.append(node('h3',titulo));const filas=detalle.resultados[clave]||[];if(!filas.length){bloque.append(node('p','Sin puntos registrados.'));continue;}
   const wrap=node('div');wrap.className='cp-scroll';const tabla=node('table');tabla.className='cp-tabla';const head=node('thead'),tr=node('tr');for(const texto of ['Lugar','Nombre','Puntos']){const th=node('th',texto);th.scope='col';tr.append(th);}head.append(tr);tabla.append(head);const body=node('tbody');let puntos=null,lugar=0;
   filas.forEach((f,i)=>{if(f.puntos!==puntos)lugar=i+1;puntos=f.puntos;const fila=node('tr');fila.append(node('td',lugar),node('td',f.nombre),node('td',f.puntos));body.append(fila);});tabla.append(body);wrap.append(tabla);bloque.append(wrap);
  }
  let vencimiento;const detener=()=>{clearInterval(control);clearTimeout(vencimiento);};
  const revisar=()=>{if(!bloque.isConnected||bloque.closest('.vista')?.hidden){detener();return;}if(!vigente(actual)){bloque.remove();detener();alTerminar();return;}void obtenerNotificacionesResultados().then(lista=>{if(!lista.some(p=>p.id===actual.id&&vigente(p))){bloque.remove();detener();alTerminar();}}).catch(()=>{});};
  const control=setInterval(revisar,15000);
  if(!actual.anual)vencimiento=setTimeout(()=>{if(bloque.isConnected){bloque.remove();detener();alTerminar();}},Math.max(0,Math.min(new Date(actual.publicado_hasta)-Date.now(),2147483647)));
  return true;
 }catch(e){if(bloque.isConnected)bloque.replaceChildren(node('p',e.message));return true;}
}
function pintar(){
 const noLeidas=datos.filter(p=>!p.leida).length;$('reNoLeidas').hidden=!noLeidas;$('reNoLeidas').textContent=noLeidas;campana.setAttribute('aria-label',noLeidas?`Notificaciones: ${noLeidas} sin leer`:'Notificaciones');
 const lista=$('reLista');lista.replaceChildren();
 if(!datos.length)lista.append(node('p','No hay publicaciones de resultados.'));
 for(const p of datos){
  const item=node('article');item.className='re-notificacion';item.dataset.leida=String(p.leida);item.append(node('h3',p.nombre),node('p',p.retirada?'Publicación retirada para corrección.':vigente(p)?'Resultados publicados.': 'La publicación de resultados terminó.'));
  const fecha=node('time',new Date(p.creado_en).toLocaleDateString('es-MX',{timeZone:'America/Mexico_City',day:'numeric',month:'short',year:'numeric'}));fecha.dateTime=p.creado_en;item.append(fecha);
  if(vigente(p)){const enlace=node('a','Ver resultados');enlace.href='#competencia/resultados';enlace.onclick=e=>{e.preventDefault();void verResultados(p);};item.append(enlace);}lista.append(item);
 }
 const inicio=$('inicioPublicacion');inicio.replaceChildren();
 const actual=datos.find(vigente);
 const card=node('section');card.className='re-inicio re-acceso';const icon=node('span','♜');icon.className='re-insignia';icon.setAttribute('aria-hidden','true');const texto=node('div');texto.append(node('span',actual?'RESULTADOS PUBLICADOS':'COMPETENCIA'),node('h2',actual?actual.nombre:'Clasificación'),node('p',actual?'Conoce a la unidad, al conquistador y al consejero del mes.':'Consulta las unidades en competencia y los resultados publicados.'));const enlace=node('a',actual?'Ver resultados →':'Ver clasificación →');enlace.href=actual?'#competencia/resultados/'+actual.id:'#competencia/resultados';card.append(icon,texto,enlace);inicio.append(card);

 if(anuncio.open&&!datos.some(p=>p.id===anuncioId&&vigente(p)))anuncio.close();
}
campana.onclick=async()=>{
 if(!usuario)return;avisos.showModal();const rev=revision;const pendientes=datos.filter(p=>!p.leida);
 await Promise.allSettled(pendientes.map(async p=>{await marcarResultado(p.id,'notificacion');if(rev===revision)p.leida=true;}));if(rev===revision)pintar();
};
async function cargar(){
 if(!usuario||cargando)return;if(!navigator.onLine){programar();return;}const rev=revision;cargando=true;
 try{
  const nuevos=await obtenerNotificacionesResultados();if(rev!==revision)return;datos=nuevos;pintar();
  const p=enInicio&&!anuncio.open&&!avisos.open?datos.find(p=>vigente(p)&&!p.vista):null;
  if(p&&await marcarResultado(p.id,'aviso')){if(rev!==revision||!enInicio)return;p.vista=true;anuncioId=p.id;$('reAnuncioTitulo').textContent=p.nombre;$('reAnuncioContenido').replaceChildren(node('p',p.anual?'Ya puedes consultar el resultado anual.':'Ya puedes conocer los reconocimientos del mes. Los resultados estarán publicados durante 3 días.'),reconocimientos(p));const enlace=anuncio.querySelector('a');enlace.hidden=false;enlace.onclick=e=>{e.preventDefault();void verResultados(p);};anuncio.showModal();}
 }catch{/* La navegación no depende de la conexión a notificaciones. */}
 finally{cargando=false;if(rev===revision)programar();}
}
function programar(){clearTimeout(timer);if(!usuario)return;const restantes=datos.filter(p=>vigente(p)&&!p.anual).map(p=>new Date(p.publicado_hasta)-Date.now());timer=setTimeout(()=>{pintar();void cargar();},Math.max(100,Math.min(60000,...restantes)));}
export function actualizarResultados(id,inicio){
 revision++;cargando=false;clearTimeout(timer);if(usuario!==id){datos=[];avisos.close();anuncio.close();}usuario=id;enInicio=inicio;if(!inicio)anuncio.close();if(id){pintar();void cargar();}
}
export function limpiarResultados(){revision++;usuario=null;datos=[];clearTimeout(timer);cargando=false;anuncio.close();avisos.close();$('inicioPublicacion').replaceChildren();$('reNoLeidas').hidden=true;}
window.addEventListener('focus',()=>{if(usuario){pintar();void cargar();}});
window.addEventListener('online',()=>{if(usuario)void cargar();});
window.addEventListener('resultados-publicados',()=>{if(usuario)void cargar();});
