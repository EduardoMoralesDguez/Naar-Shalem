import {crearNodo as node} from '../lib/dom.js';
import {icono} from '../lib/iconos.js';
import {vacio} from '../lib/vacio.js';
import {alCambiarAvisos,cargarAvisos,fila,iniciarAvisos,leerAvisos,limpiarAvisos,listaAvisos,pie} from './avisos.js';
import {obtenerMiTurno} from '../services/turnos.js';
import {mensajeError} from '../lib/errores.js';
import {obtenerNotificacionesResultados,marcarResultado,obtenerResultadoPublicado} from '../services/periodos.js';
const $=id=>document.getElementById(id);
const campana=document.createElement('button');campana.id='resultadosCampana';campana.className='boton-icono re-campana';campana.type='button';campana.setAttribute('aria-label','Notificaciones');
campana.innerHTML='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true"><path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9ZM10 21h4"/></svg><span id="reNoLeidas" hidden></span>';
document.querySelector('.cabecera-derecha').prepend(campana);
const avisos=document.createElement('dialog');avisos.id='reNotificaciones';avisos.setAttribute('aria-labelledby','reNotificacionesTitulo');
avisos.innerHTML='<div class="pe-dialogo-cabecera"><h2 id="reNotificacionesTitulo">Notificaciones</h2><button class="boton-icono" type="button" aria-label="Cerrar">✕</button></div><div id="reLista"></div>';
const anuncio=document.createElement('dialog');anuncio.id='reAnuncio';anuncio.setAttribute('aria-labelledby','reAnuncioTitulo');
anuncio.innerHTML='<div class="pe-dialogo-cabecera"><h2 id="reAnuncioTitulo"></h2><button class="boton-icono" type="button" aria-label="Cerrar">✕</button></div><div id="reAnuncioContenido"></div><div class="pe-acciones"><button class="boton-volver" type="button" id="reDespues">Cerrar</button><a class="boton-principal" href="#competencia/resultados">Ver resultados</a></div>';
$('aplicacion').append(avisos,anuncio);$('reLista').before(fila);avisos.append(pie);alCambiarAvisos(()=>pintar());
avisos.querySelector('button').onclick=()=>avisos.close();anuncio.querySelector('button').onclick=()=>anuncio.close();$('reDespues').onclick=()=>anuncio.close();
let usuario=null,enInicio=false,datos=[],revision=0,timer=null,anuncioId=null,cargando=false;
// El turno de la unidad cambia poco: se consulta al entrar y cada 10 minutos. Lo leído se recuerda en el dispositivo.
let turno=null,turnoEn=0;
const claveTurno=()=>`naar-turno-${usuario}`,turnoLeido=()=>{try{return localStorage.getItem(claveTurno())===turno.id+turno.fecha;}catch{return false;}};
async function cargarTurno(){
 if(!usuario||!navigator.onLine||Date.now()-turnoEn<600000)return;const de=usuario;turnoEn=Date.now();
 try{const t=await obtenerMiTurno();if(usuario===de){turno=t;pintar();}}catch{if(usuario===de)turnoEn=0;}
}
function reconocimientos(p){
 const grid=node('div');grid.className='re-reconocimientos';
 for(const [clave,titulo,insignia] of [['unidades','Unidad del mes','unidad'],['conquistadores','Conquistador del mes','estrella'],['consejeros','Consejero del mes','persona']]){
  const card=node('section');card.className='re-reconocimiento';card.append(icono(insignia),node('h3',p.anual?titulo.replace('del mes','del año'):titulo));
  const ganadores=p.ganadores?.[clave]||[];
  for(const g of ganadores){const nombre=node('strong',g.nombre);card.append(nombre);}
  if(!ganadores.length)card.append(node('p','Sin puntos este periodo'));
  if(ganadores.length>1)card.append(node('small','Empate'));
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
  const cabecera=node('header');cabecera.className='cp-clasificacion-cabecera';const titulo=node('div');titulo.append(node('h2',detalle.nombre));cabecera.append(titulo);
  bloque.append(cabecera,reconocimientos(detalle));
  for(const [clave,titulo] of [['unidades','Unidades'],['individual','Conquistadores'],['consejeros','Consejeros']]){
   const filas=detalle.resultados[clave]||[];if(!filas.length)continue;bloque.append(node('h3',titulo));
   const wrap=node('div');wrap.className='tabla-caja cp-scroll';const tabla=node('table');tabla.className='cp-tabla';const head=node('thead'),tr=node('tr');for(const texto of ['Lugar','Nombre','Puntos']){const th=node('th',texto);th.scope='col';tr.append(th);}head.append(tr);tabla.append(head);const body=node('tbody');let puntos=null,lugar=0;
   filas.forEach((f,i)=>{if(f.puntos!==puntos)lugar=i+1;puntos=f.puntos;const fila=node('tr');fila.append(node('td',lugar),node('td',f.nombre),node('td',f.puntos));body.append(fila);});tabla.append(body);wrap.append(tabla);bloque.append(wrap);
  }
  let vencimiento;const detener=()=>{clearInterval(control);clearTimeout(vencimiento);};
  const revisar=()=>{if(!bloque.isConnected||bloque.closest('.vista')?.hidden){detener();return;}if(!vigente(actual)){bloque.remove();detener();alTerminar();return;}void obtenerNotificacionesResultados().then(lista=>{if(!lista.some(p=>p.id===actual.id&&vigente(p))){bloque.remove();detener();alTerminar();}}).catch(()=>{});};
  const control=setInterval(revisar,15000);
  if(!actual.anual)vencimiento=setTimeout(()=>{if(bloque.isConnected){bloque.remove();detener();alTerminar();}},Math.max(0,Math.min(new Date(actual.publicado_hasta)-Date.now(),2147483647)));
  return true;
 }catch(e){if(bloque.isConnected)bloque.replaceChildren(node('p',mensajeError(e,'No se pudieron cargar los resultados.')));return true;}
}
function pintar(){
 const otros=listaAvisos(),noLeidas=datos.filter(p=>!p.leida).length+otros.filter(a=>!a.leido).length+(turno&&!turnoLeido()?1:0);$('reNoLeidas').hidden=!noLeidas;$('reNoLeidas').textContent=noLeidas;campana.setAttribute('aria-label',noLeidas?`Notificaciones: ${noLeidas} sin leer`:'Notificaciones');
 const lista=$('reLista');lista.replaceChildren();
 if(turno){const item=node('article'),fecha=node('time',new Date(turno.fecha+'T12:00:00').toLocaleDateString('es-MX',{weekday:'long',day:'numeric',month:'long'})+', '+turno.hora),enlace=node('a','Ver turnos');item.className='re-notificacion';item.dataset.leida=String(turnoLeido());fecha.dateTime=turno.fecha;enlace.href='#calendario/turnos';enlace.onclick=()=>avisos.close();item.append(node('h3',`${turno.unidad} dirige el programa`),fecha,enlace);lista.append(item);}
 if(!datos.length&&!otros.length&&!turno)lista.append(vacio('campana','Aún no hay notificaciones'));
 const entradas=[];
 for(const a of otros){const item=node('article'),enlace=node('a',a.enlace);item.className='re-notificacion';item.dataset.leida=String(a.leido);enlace.href='#'+a.ruta;enlace.onclick=()=>avisos.close();item.append(node('h3',a.titulo),node('p',a.texto),enlace);entradas.push([a.creado_en,item]);}
 for(const p of datos){
  const item=node('article');item.className='re-notificacion';item.dataset.leida=String(p.leida);item.append(node('h3',p.nombre));if(!vigente(p))item.append(node('p',p.retirada?'Resultados en corrección':'Publicación terminada'));
  const fecha=node('time',new Date(p.creado_en).toLocaleDateString('es-MX',{timeZone:'America/Mexico_City',day:'numeric',month:'short',year:'numeric'}));fecha.dateTime=p.creado_en;item.append(fecha);
  if(vigente(p)){const enlace=node('a','Ver resultados');enlace.href='#competencia/resultados';enlace.onclick=e=>{e.preventDefault();void verResultados(p);};item.append(enlace);}entradas.push([p.creado_en,item]);
 }
 lista.append(...entradas.sort((a,b)=>new Date(b[0])-new Date(a[0])).map(([,item])=>item));
 const inicio=$('inicioPublicacion');inicio.replaceChildren();
 const actual=datos.find(vigente);
 const card=node('section');card.className='tarjeta-panel re-inicio re-acceso';const icon=icono('trofeo');const texto=node('div');texto.append(node('h2',actual?actual.nombre:'Clasificación'));const enlace=node('a',actual?'Ver resultados':'Ver clasificación');enlace.href=actual?'#competencia/resultados/'+actual.id:'#competencia/resultados';card.append(icon,texto,enlace);inicio.append(card);

 if(anuncio.open&&!datos.some(p=>p.id===anuncioId&&vigente(p)))anuncio.close();
}
campana.onclick=async()=>{
 if(!usuario)return;avisos.showModal();const rev=revision;if(turno)try{localStorage.setItem(claveTurno(),turno.id+turno.fecha);}catch{/* Sin almacenamiento se muestra otra vez. */}const pendientes=datos.filter(p=>!p.leida);
 await leerAvisos();await Promise.allSettled(pendientes.map(async p=>{await marcarResultado(p.id,'notificacion');if(rev===revision)p.leida=true;}));if(rev===revision)pintar();
};
async function cargar(){
 if(!usuario||cargando)return;if(!navigator.onLine){programar();return;}void cargarAvisos();const rev=revision;cargando=true;
 try{
  const nuevos=await obtenerNotificacionesResultados();if(rev!==revision)return;datos=nuevos;pintar();
  const p=enInicio&&!anuncio.open&&!avisos.open?datos.find(p=>vigente(p)&&!p.vista):null;
  if(p&&await marcarResultado(p.id,'aviso')){if(rev!==revision||!enInicio)return;p.vista=true;anuncioId=p.id;$('reAnuncioTitulo').textContent=p.nombre;$('reAnuncioContenido').replaceChildren(...(p.anual?[]:[node('p','Hasta el '+new Date(p.publicado_hasta).toLocaleDateString('es-MX',{timeZone:'America/Mexico_City',day:'numeric',month:'long'}))]),reconocimientos(p));const enlace=anuncio.querySelector('a');enlace.hidden=false;enlace.onclick=e=>{e.preventDefault();void verResultados(p);};anuncio.showModal();}
 }catch{/* La navegación no depende de la conexión a notificaciones. */}
 finally{cargando=false;if(rev===revision)programar();}
}
function programar(){clearTimeout(timer);if(!usuario)return;const restantes=datos.filter(p=>vigente(p)&&!p.anual).map(p=>new Date(p.publicado_hasta)-Date.now());timer=setTimeout(()=>{pintar();void cargar();},Math.max(100,Math.min(60000,...restantes)));}
export function actualizarResultados(id,inicio){
 revision++;cargando=false;clearTimeout(timer);if(usuario!==id){datos=[];turno=null;turnoEn=0;avisos.close();anuncio.close();}usuario=id;enInicio=inicio;if(!inicio)anuncio.close();if(id){iniciarAvisos(id);pintar();void cargar();void cargarTurno();}
}
export function limpiarResultados(){limpiarAvisos();revision++;usuario=null;datos=[];turno=null;turnoEn=0;clearTimeout(timer);cargando=false;anuncio.close();avisos.close();$('inicioPublicacion').replaceChildren();$('reNoLeidas').hidden=true;}
window.addEventListener('focus',()=>{if(usuario){pintar();void cargar();void cargarTurno();}});
window.addEventListener('online',()=>{if(usuario){void cargar();void cargarTurno();}});
window.addEventListener('resultados-publicados',()=>{if(usuario)void cargar();});
