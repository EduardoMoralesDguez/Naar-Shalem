// Hoja de salud para campamentos: Directiva elige quiénes van, la revisa y la imprime.
// null = nadie lo ha registrado; '' = la familia confirmó que no hay.
import {crearNodo as node} from '../lib/dom.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {telefonoLegible} from '../lib/campos.js';
import {vacio} from '../lib/vacio.js';
import {rangoFechas,fechaTexto} from '../lib/fechas.js';
import {mensajeError} from '../lib/errores.js';
import {obtenerUsuarios} from '../services/catalogo.js';
import {listarActividades} from '../services/calendario.js';
import {generarHoja} from '../services/hoja-salud.js';
const DATOS=[['alergias','Alergias','Ninguna'],['alergia_medicamentos','Alergia a medicamentos','Ninguna'],['padecimientos','Lesión o enfermedad','Ninguna'],['medicamentos','Medicamentos','Ninguno']];
// Historia médica: lo marcado en la ficha (059) más «otro».
const historia=i=>i.historial==null&&!i.historial_otro?null:[...(i.historial||[]),...(i.historial_otro?[i.historial_otro]:[])].join(', ');
let vista,ventana,imprimir,avisos,cuerpo,revision=0;
// Solo a quiénes se eligió, para volver después de completar una ficha. Los datos de salud no se conservan.
let seleccion=null;
const fechas=a=>rangoFechas(a.fecha,a.fecha_fin);
const incompleta=i=>DATOS.some(([c])=>i[c]==null)||i.historial==null||!i.emergencia_telefono;
const cuidados=i=>DATOS.some(([c])=>i[c])||Boolean(historia(i));
const clase=(e,nombre)=>{e.className=nombre;return e;};

function crear(){
 vista=document.getElementById('vistaSalud');
 const cabecera=clase(node('header'),'vista-cabecera'),titulo=node('h1','Hoja de salud');titulo.id='saludTitulo';titulo.tabIndex=-1;
 imprimir=clase(node('button','Imprimir'),'boton-principal');imprimir.type='button';imprimir.id='saludImprimir';imprimir.hidden=true;
 imprimir.onclick=()=>{const antes=document.title;document.title=cuerpo.querySelector('h2')?.textContent||antes;window.addEventListener('afterprint',()=>{document.title=antes;},{once:true});window.print();};
 cabecera.append(titulo,imprimir);
 const barra=clase(node('div'),'hs-barra'),volver=clase(node('a','← Integrantes'),'boton-volver'),cambiar=clase(node('button','Elegir quiénes van'),'boton-volver');volver.href='#consultar';cambiar.type='button';cambiar.id='saludElegir';cambiar.onclick=()=>void elegir();barra.append(volver,cambiar);
 avisos=clase(node('div'),'hs-aviso');avisos.hidden=true;cuerpo=node('div');cuerpo.setAttribute('aria-live','polite');
 vista.append(cabecera,barra,avisos,cuerpo);ventana=crearVentana(vista,'saludVentana');
}
function limpiar(){imprimir.hidden=true;avisos.hidden=true;avisos.replaceChildren();cuerpo.replaceChildren();}
export function reiniciarHojaSalud(){revision++;if(!vista)return;ventana.cerrar();limpiar();}
export const puedeSalirHojaSalud=()=>ventana?.puedeSalir()??true;

// volver: se regresa de un perfil, así que la misma lista se genera otra vez con los datos nuevos.
export async function abrirHojaSalud(perfil,volver=false){
 if(!vista)crear();
 revision++;limpiar();
 if(seleccion?.cuenta!==perfil.id_usuario)seleccion={cuenta:perfil.id_usuario,ids:[],actividad:null};
 if(volver&&seleccion.ids.length)return cargar();
 cuerpo.replaceChildren(vacio('personas','Nadie en la hoja todavía','',{texto:'Elegir quiénes van',alPulsar:()=>void elegir()}));
 await elegir();
}
async function cargar(){
 const rev=revision;
 try{const hoja=await generarHoja(seleccion.ids,seleccion.actividad);if(rev===revision)pintar(hoja);}
 catch(error){if(rev!==revision)return;limpiar();cuerpo.append(vacio('sinconexion','No se generó la hoja',mensajeError(error),{texto:'Elegir quiénes van',alPulsar:()=>void elegir()}));}
}
async function elegir(){
 const rev=revision,hoy=new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date()),limite=new Date(hoy+'T12:00:00Z');limite.setUTCFullYear(limite.getUTCFullYear()+1);
 let usuarios,actividades;
 try{[usuarios,actividades]=await Promise.all([obtenerUsuarios(),listarActividades(hoy,limite.toISOString().slice(0,10)).catch(()=>[])]);}
 catch(error){if(rev===revision){limpiar();cuerpo.append(vacio('sinconexion','No se cargaron los integrantes',mensajeError(error),{texto:'Reintentar',alPulsar:()=>void elegir()}));}return;}
 if(rev!==revision)return;
 usuarios=usuarios.filter(u=>u.es_activo);const activos=new Set(usuarios.map(u=>u.id_usuario));
 actividades=actividades.filter(a=>a.tipo!=='regular'&&a.estado!=='anulada');
 const directiva=u=>u.es_directiva||u.rol==='directiva',cargo=u=>directiva(u)?'Directiva':u.rol==='consejero'?'Consejero':'';
 const detalles=new Map(usuarios.filter(cargo).map(u=>[u.id_usuario,[u.unidad,cargo(u)].filter(Boolean).join(' · ')]));
 let enviar=null;
 const selector=elegirIntegrantes(usuarios,{marcados:seleccion.ids.filter(id=>activos.has(id)),detalles,alCambiar:n=>{if(enviar)enviar.disabled=!n;}});
 const elegida=seleccion.ids.length?seleccion.actividad:actividades[0]?.id;
 const actividad=campo('actividad','Actividad',{opciones:[...actividades.map(a=>[a.id,`${a.nombre} · ${fechas(a)}`]),['','Sin actividad']],valor:actividades.some(a=>a.id===elegida)?elegida:''});
 ({enviar}=ventana.abrir({titulo:'Hoja de salud',accion:'Ver hoja',espera:'Preparando…',campos:[actividad,selector.caja],guardar:async form=>{
  const ids=selector.elegidos(),a=form.elements.actividad.value||null,hoja=await generarHoja(ids,a);
  if(rev!==revision)return;seleccion={...seleccion,ids,actividad:a};pintar(hoja);
 }}));
 enviar.disabled=!selector.elegidos().length;
}
function pintar(hoja){
 limpiar();const lista=hoja.integrantes,faltan=lista.filter(incompleta),n=lista.filter(cuidados).length;
 if(faltan.length){
  avisos.append(node('strong',faltan.length===1?'1 ficha incompleta:':`${faltan.length} fichas incompletas:`));
  for(const i of faltan){const a=node('a',i.nombre);a.href='#perfil/'+i.id_usuario;avisos.append(a);}avisos.hidden=false;
 }
 const papel=clase(node('article'),'hs'),cab=clase(node('header'),'hs-cab'),logo=node('img'),textos=node('div');logo.src='img/logo-390.webp';logo.alt='';
 textos.append(node('h2','Hoja de salud'+(hoja.actividad?' · '+hoja.actividad.nombre:'')),node('p',[hoja.actividad&&fechas(hoja.actividad),`${lista.length} ${lista.length===1?'integrante':'integrantes'}`,n?`${n} con cuidados especiales`:''].filter(Boolean).join(' · ')));
 cab.append(logo,textos,node('b','CONFIDENCIAL'));papel.append(cab);
 const grupos=new Map();for(const i of lista){if(!grupos.has(i.grupo))grupos.set(i.grupo,[]);grupos.get(i.grupo).push(i);}
 for(const [nombre,gente] of grupos)papel.append(node('h3',`${nombre} · ${gente.length}`),tabla(nombre,gente));
 const pie=clase(node('footer'),'hs-pie');pie.append(node('span',`Generada por ${hoja.generada_por} el ${fechaTexto(hoja.fecha,true)}`),node('span','Destruir al terminar la actividad'));papel.append(pie);
 const marco=clase(node('div'),'hs-marco');marco.append(papel);cuerpo.append(marco);imprimir.hidden=false;
}
function tabla(grupo,gente){
 const t=node('table'),cabeza=node('thead'),fila=node('tr'),cuerpoTabla=node('tbody'),titulos=['Nombre','Sangre',...DATOS.map(d=>d[1]),'Historia médica','Emergencia'];t.setAttribute('aria-label',grupo);
 for(const x of titulos){const th=node('th',x);th.scope='col';fila.append(th);}cabeza.append(fila);
 const sinDato=()=>clase(node('span','Sin registrar'),'hs-falta');
 for(const i of gente){
  const tr=node('tr');if(cuidados(i))tr.className='hs-cuidado';
  const celda=(titulo,...hijos)=>{const td=node('td');td.dataset.titulo=titulo;td.append(...hijos);tr.append(td);return td;};
  celda('Nombre',node('strong',i.nombre),node('small',i.edad==null?'Edad sin registrar':`${i.edad} años`));
  celda('Sangre',node('span',i.tipo_sangre||'—'));
  for(const [c,titulo,nada] of DATOS)celda(titulo,i[c]==null?sinDato():clase(node('span',i[c]||nada),i[c]?'hs-si':'hs-no'));
  {const h=historia(i);celda('Historia médica',h==null?sinDato():clase(node('span',h||'Nada'),h?'hs-si':'hs-no'));}
  if(i.emergencia_telefono&&i.contacto_emergencia){const tel=node('a',telefonoLegible(i.emergencia_telefono));tel.href='tel:'+i.emergencia_telefono.replace(/[^+0-9]/g,'');celda('Emergencia',tel,node('small',[i.contacto_emergencia,i.emergencia_parentesco].filter(Boolean).join(', ')));}
  else celda('Emergencia',sinDato());
  cuerpoTabla.append(tr);
 }
 t.append(cabeza,cuerpoTabla);return t;
}
