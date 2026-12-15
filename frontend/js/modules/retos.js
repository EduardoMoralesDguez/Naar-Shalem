// Retos: meta por integrante, avance con barra y premio. Los permisos y las cuentas los decide el servidor.
import {crearNodo as node} from '../lib/dom.js';
import {navegacionCompetencia} from '../lib/competencia-nav.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {vacio} from '../lib/vacio.js';
import {rangoFechas,fechaTexto} from '../lib/fechas.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import {nuevoId} from '../services/fotos.js';
import * as servicio from '../services/retos.js';
const conClase=(tag,texto,clase)=>{const e=node(tag,texto);e.className=clase;return e;};
const boton=(texto,fn,clase='boton-volver')=>{const b=conClase('button',texto,clase);b.type='button';b.onclick=fn;return b;};
const contar=(n,uno,varios)=>`${n} ${n===1?uno:varios}`;
const premio=r=>r.premio_puntos?contar(r.premio_puntos,'punto','puntos'):r.premio_texto;
const enLista=nombres=>new Intl.ListFormat('es-MX').format(nombres);
const empezo=r=>r.desde<=datos.hoy;

const vista=conClase('section','','vista');vista.id='vistaRetos';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Competencia</h1><span id="rtCiclo" class="cp-separador"></span><button id="rtNuevo" class="boton-principal" type="button" hidden>Nuevo reto</button></header>${navegacionCompetencia('retos')}<p id="rtEstado" role="status"></p><div id="rtLista"></div>`;
document.getElementById('aplicacion').append(vista);
const $=id=>document.getElementById(id),ventana=crearVentana(vista,'retoVentana');
let revision=0,datos=null;
$('rtNuevo').onclick=()=>editar(null);
export function reiniciarRetos(){revision++;datos=null;ventana.cerrar();$('rtNuevo').hidden=true;$('rtEstado').textContent='';$('rtLista').replaceChildren();}
export const puedeSalirRetos=()=>ventana.puedeSalir();
export async function abrirRetos(){$('rtLista').replaceChildren(conClase('p','Cargando…','cargando'));await cargar();}
async function cargar(mensaje=''){
 const rev=++revision;
 try{const nuevos=await servicio.listarRetos();if(rev!==revision)return;datos=nuevos;pintar();$('rtEstado').textContent=mensaje;}
 catch(error){if(rev!==revision)return;$('rtEstado').textContent=datos?mensajeError(error):'';
  if(!datos)$('rtLista').replaceChildren(vacio('sinconexion',mensajeError(error,'No se pudieron cargar los retos.'),'',{texto:'Reintentar',alPulsar:()=>void cargar()}));}
}
alVolver(()=>{if(!vista.hidden&&datos&&!hayDialogo()&&!vista.querySelector('details[open]'))return cargar();});

function barra(nombre,valor,meta,{mia=false,logro=true}={}){
 const llego=logro&&valor>=meta,fila=conClase('div','','rt-fila'+(llego?' rt-logrado':'')+(mia?' rt-mia':'')),pista=conClase('div','','rt-barra'),relleno=node('i');
 pista.setAttribute('role','progressbar');pista.setAttribute('aria-label',nombre);pista.setAttribute('aria-valuemin',0);pista.setAttribute('aria-valuemax',meta);pista.setAttribute('aria-valuenow',Math.min(valor,meta));
 relleno.style.width=`${meta?Math.min(100,valor/meta*100):0}%`;pista.append(relleno);fila.append(node('strong',nombre),pista,node('span',`${llego?'✓ ':''}${valor} de ${meta}`));return fila;
}
const barras=r=>r.tipo==='unidad'?r.barras.map(b=>barra(b.nombre,b.valor,b.meta,{mia:b.mia})):[];
const descripcion=r=>[rangoFechas(r.desde,r.hasta),r.tipo==='unidad'?'Por unidad':'Por integrante',`${r.meta} ${r.fuente==='asistencia'&&r.meta===1?'asistencia':r.medida}${r.tipo==='unidad'?' por integrante':''}`].join(' · ');
const lograron=r=>r.tipo==='unidad'?r.barras.filter(b=>b.valor>=b.meta).map(b=>b.nombre):(r.integrantes||[]).filter(i=>i.valor>=r.meta).map(i=>i.nombre);

function pintar(){
 $('rtCiclo').textContent=datos.anio?'Ciclo '+datos.anio:'';$('rtNuevo').hidden=!datos.admin;
 const activos=datos.retos.filter(r=>!r.terminado&&empezo(r)),proximos=datos.retos.filter(r=>!r.terminado&&!empezo(r)),terminados=datos.retos.filter(r=>r.terminado).reverse(),lista=$('rtLista');
 lista.replaceChildren(...activos.map(tarjeta));
 if(!activos.length)lista.append(vacio('trofeo',datos.retos.length?'No hay retos en curso':'Aún no hay retos','',datos.admin?{texto:'Nuevo reto',alPulsar:()=>editar(null)}:null));
 if(proximos.length)lista.append(conClase('h2','Por empezar','rt-seccion'),...proximos.map(r=>linea(r,descripcion(r),datos.admin?[boton('Editar',()=>editar(r))]:[])));
 if(terminados.length)lista.append(conClase('h2','Terminados','rt-seccion'),...terminados.map(terminado));
}
function linea(r,detalle,acciones,extra=[]){const caja=conClase('article','','rt-linea'),texto=node('div');caja.dataset.id=r.id;texto.append(node('strong',r.nombre),node('small',detalle));caja.append(texto,...acciones,...extra);return caja;}
function tarjeta(r){
 const caja=conClase('article','','rt-tarjeta'),cab=conClase('header','','rt-cabecera'),texto=node('div');caja.dataset.id=r.id;
 texto.append(node('h2',r.nombre),node('p',descripcion(r)));cab.append(texto);if(premio(r))cab.append(conClase('span','Premio: '+premio(r),'rt-premio'));caja.append(cab);
 if(r.hasta<datos.hoy)caja.append(conClase('p',`Cerró el ${fechaTexto(r.hasta)}. Falta el resultado.`,'rt-cerro'));
 const filas=conClase('div','','rt-filas');filas.append(...barras(r));
 if(r.tipo==='integrante'&&r.integrantes)filas.append(barra('Ya llegaron',lograron(r).length,r.integrantes.length,{logro:false}));
 if(filas.childElementCount)caja.append(filas);
 if(r.mio!=null)caja.append(propio(r));
 const acciones=conClase('div','','acciones');
 if(r.puede_anotar&&r.integrantes?.length)acciones.append(boton('Anotar avance',()=>anotar(r),'boton-principal'));
 if(datos.admin)acciones.append(boton('Editar',()=>editar(r)),boton('Terminar reto',()=>terminar(r)));
 if(acciones.childElementCount)caja.append(acciones);
 caja.append(...detalles(r));return caja;
}
function propio(r){
 const p=conClase('div','','rt-propio');
 if(r.tipo==='unidad'){p.append(node('b',r.mio),` ${r.medida} tuyos`);return p;}
 const falta=r.meta-r.mio;p.append(node('b',r.mio),` de ${r.meta} · ${falta>0?`te ${falta===1?'falta':'faltan'} ${falta}`:'lo lograste'}`);const b=barra('Tu avance',r.mio,r.meta).querySelector('.rt-barra');if(falta<=0)p.classList.add('rt-logrado');p.append(b);return p;
}
// Solo llegan al consejero (su unidad) y a Directiva.
function detalles(r){
 if(!r.integrantes?.length)return [];
 const desplegar=(titulo,contenido,alAbrir)=>{const d=conClase('details','','rt-detalle');d.append(node('summary',titulo),contenido);if(alAbrir)d.ontoggle=()=>{if(d.open)void alAbrir();};return d;};
 const personas=node('ul');for(const i of r.integrantes){const li=node('li'),t=node('div');t.append(node('strong',i.nombre),node('small',i.unidad||'Sin unidad'));li.append(t,node('span',r.tipo==='unidad'?i.valor:`${i.valor>=r.meta?'✓ ':''}${i.valor} de ${r.meta}`));personas.append(li);}
 const lista=[desplegar('Integrantes',personas)];
 if(r.fuente==='manual'){const caja=node('div'),ver=async()=>{const rev=revision;caja.replaceChildren(conClase('p','Cargando…','cargando'));
  try{const m=await servicio.movimientosReto(r.id);if(rev!==revision)return;if(!m.length){caja.replaceChildren(node('p','Sin avances anotados.'));return;}
   const ul=node('ul');for(const a of m){const li=node('li'),t=node('div');t.append(node('strong',`${a.nombre} +${a.cantidad}`),node('small',`${fechaTexto(a.fecha)} · Anotó ${a.autor||'Directiva'}`));li.append(t);if(!r.terminado){const q=boton('Quitar',async()=>{if(!confirm(`¿Quitar ${a.cantidad} a ${a.nombre}?`))return;q.disabled=true;try{await servicio.quitarAvance(a.id);await cargar('Avance quitado.');}catch(e){q.disabled=false;$('rtEstado').textContent=mensajeError(e);}});q.setAttribute('aria-label',`Quitar ${a.cantidad} a ${a.nombre}`);li.append(q);}ul.append(li);}caja.replaceChildren(ul);}
  catch(e){if(rev===revision)caja.replaceChildren(node('p',mensajeError(e)));}};lista.push(desplegar('Avances anotados',caja,ver));}
 return lista;
}
function terminado(r){
 const gana=lograron(r),conLista=r.tipo==='unidad'||r.integrantes;
 const resultado=r.tipo==='integrante'&&!datos.admin&&r.mio!=null?(r.mio>=r.meta?'Lo lograste':`Llegaste a ${r.mio} de ${r.meta}`):!conLista?'':!gana.length?'Nadie llegó a la meta':r.tipo==='integrante'&&gana.length>4?`Lo lograron ${gana.length} integrantes`:`${gana.length===1?'Lo logró':'Lo lograron'} ${enLista(gana)}`;
 const extra=detalles(r);if(r.tipo==='unidad'){const d=conClase('details','','rt-detalle'),f=conClase('div','','rt-filas');f.append(...barras(r));d.append(node('summary','Resultado'),f);extra.unshift(d);}
 return linea(r,[rangoFechas(r.desde,r.hasta),resultado,premio(r)&&'Premio: '+premio(r)].filter(Boolean).join(' · '),datos.admin?[boton('Reabrir',()=>void reabrir(r))]:[],extra);
}
async function reabrir(r){
 if(!confirm(r.premio_puntos&&r.ganadores?.length?`¿Reabrir «${r.nombre}»? Se quitarán los puntos que entregó.`:`¿Reabrir «${r.nombre}»?`))return;
 try{await servicio.reabrirReto(r.id,r.version);await cargar('Reto reabierto.');}catch(e){if(esConflicto(e))await cargar('El reto cambió. Revisa los datos nuevos.');else $('rtEstado').textContent=mensajeError(e);}
}

function editar(r){
 const id=r?.id||nuevoId(),a=datos.anio,doble=(...c)=>{const d=conClase('div','','rt-doble');d.append(...c);return d;};
 const medida=campo('medida','De qué',{valor:r?.fuente==='manual'?r.medida:'',maxlength:40,placeholder:'versículos'}),fuente=campo('fuente','Qué se cuenta',{opciones:[['manual','A mano'],['asistencia','Asistencias']],valor:r?.fuente||'manual'});
 const tipoPremio=campo('premio','Premio',{opciones:[['puntos','Puntos'],['texto','Otro premio'],['','Sin premio']],valor:r?(r.premio_puntos?'puntos':r.premio_texto?'texto':''):'puntos'}),puntos=campo('premio_puntos','Puntos para cada uno',{tipo:'number',min:1,max:10000,valor:r?.premio_puntos||''}),texto=campo('premio_texto','Cuál',{valor:r?.premio_texto||'',maxlength:100});
 const campos=[campo('nombre','Nombre',{valor:r?.nombre||'',maxlength:80,required:true}),
  doble(campo('desde','Empieza',{tipo:'date',valor:r?.desde||datos.hoy,min:a+'-01-01',max:a+'-12-31',required:true}),campo('hasta','Termina',{tipo:'date',valor:r?.hasta||'',min:a+'-01-01',max:a+'-12-31',required:true})),
  campo('tipo','Quién compite',{opciones:[['unidad','Cada unidad, en equipo'],['integrante','Cada integrante']],valor:r?.tipo||'unidad'}),doble(fuente,medida),
  campo('meta','Meta por integrante',{tipo:'number',min:1,max:10000,valor:r?.meta||'',required:true}),doble(tipoPremio,puntos,texto)];
 if(r)campos.push(boton('Eliminar reto',async()=>{if(!confirm(`¿Eliminar «${r.nombre}» y sus avances?`))return;try{await servicio.eliminarReto(r.id,r.version);ventana.cerrar();await cargar('Reto eliminado.');}catch(e){form.querySelector('[role=alert]').textContent=esConflicto(e)?'El reto cambió. Cierra esta ventana y vuelve a abrirla.':mensajeError(e);}},'boton-peligro'));
 const {form}=ventana.abrir({titulo:r?'Editar reto':'Nuevo reto',accion:r?'Guardar':'Crear reto',campos,alConflicto:()=>void cargar(),guardar:async f=>{
  const v=Object.fromEntries([...f.elements].filter(e=>e.name).map(e=>[e.name,e.value])); // FormData omite los campos bloqueados durante el envío.
  if(v.hasta<v.desde)throw new Error('La fecha de término va después del inicio.');
  await servicio.guardarReto(id,r?.version??null,{nombre:v.nombre.trim(),desde:v.desde,hasta:v.hasta,tipo:v.tipo,fuente:v.fuente,medida:v.medida?.trim()||'',meta:Number(v.meta),premio_puntos:v.premio==='puntos'?Number(v.premio_puntos):null,premio_texto:v.premio==='texto'?v.premio_texto.trim():null});
  void cargar(r?'Reto guardado.':'Reto creado.');}});
 const mostrar=(etiqueta,si)=>{etiqueta.hidden=!si;const e=etiqueta.querySelector('input');e.disabled=!si;e.required=si;};
 const ajustar=()=>{mostrar(medida,form.elements.fuente.value==='manual');mostrar(puntos,form.elements.premio.value==='puntos');mostrar(texto,form.elements.premio.value==='texto');};form.addEventListener('change',ajustar);ajustar();
}
function anotar(r){
 const operacion=nuevoId(),grupos=new Map();for(const i of r.integrantes){const k=i.id_unidad||'';if(!grupos.has(k))grupos.set(k,{nombre:i.unidad||'Sin unidad',gente:[]});grupos.get(k).gente.push(i);}
 const limite=r.hasta<datos.hoy?r.hasta:datos.hoy,caja=conClase('div','','rt-captura'),valores=new Map();let enviar;
 const unidad=campo('unidad','Unidad',{opciones:[...grupos].map(([k,g])=>[k,g.nombre]),valor:[...grupos.keys()][0]}),select=unidad.querySelector('select');unidad.hidden=grupos.size<2;
 const total=()=>{const n=[...valores.values()].reduce((a,b)=>a+b,0);if(enviar){enviar.textContent=n?'Sumar '+n:'Sumar';enviar.disabled=!n;}};
 // Lo escrito en una unidad se conserva al pasar a otra.
 const pintarGente=()=>caja.replaceChildren(...grupos.get(select.value).gente.map(i=>{const l=conClase('label','','rt-persona'),e=node('input');e.type='number';e.min=0;e.max=10000;e.step=1;e.placeholder='0';e.name='avance-'+i.id_usuario;e.value=valores.get(i.id_usuario)||'';e.oninput=()=>{const n=Number(e.value);if(n>0)valores.set(i.id_usuario,n);else valores.delete(i.id_usuario);total();};l.append(node('strong',i.nombre),node('small','Lleva '+i.valor),e);return l;}));
 select.onchange=pintarGente;pintarGente();
 ({enviar}=ventana.abrir({titulo:r.nombre,accion:'Sumar',campos:[unidad,campo('fecha','Fecha',{tipo:'date',valor:limite,min:r.desde,max:limite,required:true}),caja],alConflicto:()=>void cargar(),
  guardar:async f=>{await servicio.anotarReto(operacion,r.id,f.elements.fecha.value,Object.fromEntries(valores));void cargar('Avance anotado.');}}));total();
}
function terminar(r){
 const gana=r.ganadores||[],suma=Boolean(r.premio_puntos&&gana.length);
 if(suma&&!datos.reuniones.length){$('rtEstado').replaceChildren('Para sumar el premio hace falta una reunión con puntos guardados y el periodo abierto. ');const a=node('a','Ir a Reuniones');a.href='#competencia/puntaje';$('rtEstado').append(a);$('rtEstado').scrollIntoView({block:'center'});return;}
 const nombres=lograron(r),campos=[],filas=conClase('div','','rt-filas');filas.append(...(r.tipo==='unidad'?barras(r):[barra('Ya llegaron',nombres.length,r.integrantes.length,{logro:false})]));campos.push(filas);
 if(r.hasta>datos.hoy)campos.push(conClase('p',`El reto sigue abierto hasta el ${fechaTexto(r.hasta)}.`,'rt-cerro'));
 if(suma)campos.push(campo('reunion','Sumar los puntos en',{opciones:datos.reuniones.map(x=>[x.id,`${fechaTexto(x.fecha)} · ${x.nombre}`]),valor:datos.reuniones[0].id}));
 const resumen=conClase('p','','rt-resumen');resumen.append(node('strong',nombres.length?suma?`+${premio(r)}: ${enLista(nombres)}`:`${nombres.length===1?'Lo logró':'Lo lograron'}: ${enLista(nombres)}`:'Nadie llegó a la meta'));campos.push(resumen);
 ventana.abrir({titulo:`Terminar «${r.nombre}»`,accion:suma?'Terminar y sumar':'Terminar reto',campos,alConflicto:()=>void cargar(),guardar:async f=>{await servicio.terminarReto(r.id,r.version,gana,f.elements.reunion?.value);void cargar('Reto terminado.');}});
}
