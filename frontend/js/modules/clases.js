// Cuadernillo de cada clase. Lo dirigen su consejero y Directiva; el alumno solo consulta lo suyo.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {icono} from '../lib/iconos.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import {fechaInsignia as fechaLarga} from '../lib/insignia.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {crearAvance} from '../lib/avance.js';
import {nuevoId} from '../services/fotos.js';
import {pintarTareas,editarTarea} from './clases-tareas.js';
import {panelCierre,estadoCierre,quitarTerminada} from './clases-cierre.js';
import * as servicio from '../services/clases.js';
const vista=node('section');vista.id='vistaClases';vista.className='vista';vista.hidden=true;
const aviso=node('p'),cuerpo=node('div'),cabecera=node('header');cabecera.className='vista-cabecera';cabecera.append(node('h1','Clases'));
aviso.className='aviso';aviso.id='claAviso';aviso.setAttribute('role','status');cuerpo.id='claCuerpo';vista.append(cabecera,aviso,cuerpo);document.getElementById('aplicacion').append(vista);
const ventana=crearVentana(vista,'claDialogo');
let perfil=null,clase=null,pestana='',clases=[],datos=null,tareas=[],cierre=null,organizando=false,ocupado=false,revision=0;
// Listas de entregas desplegadas: se conservan al guardar.
const abiertas=new Set();
const admin=()=>perfil?.rol==='directiva';
const hoy=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());
const conClase=(tag,texto,c)=>{const e=node(tag,texto);e.className=c;return e;};
const boton=(texto,alPulsar,c='boton-volver')=>{const b=conClase('button',texto,c);b.type='button';b.onclick=alPulsar;return b;};
const cuantos=(n,uno,varios)=>`${n} ${n===1?uno:varios}`;
const color=hex=>/^#[0-9a-f]{6}$/i.test(hex||'')?hex:'';
const distintivo=hex=>{const s=conClase('span','','cla-color');s.style.background=color(hex);s.append(icono('clase'));return s;};
const numero=u=>Object.keys(u.avances).length;

export const puedeSalirClases=()=>ventana.puedeSalir();
export function reiniciarClases(){revision++;perfil=clase=datos=cierre=null;clases=[];tareas=[];abiertas.clear();organizando=ocupado=false;ventana.cerrar();cuerpo.replaceChildren();aviso.textContent='';}
// Devuelve false si la pantalla se abandonó mientras respondía la red.
async function cargar(silencioso=false){
 const rev=++revision;if(!silencioso)cuerpo.replaceChildren(conClase('p','Cargando…','cargando'));
 try{
  const lista=await servicio.obtenerClases();if(rev!==revision)return false;
  // Con una sola clase se abre directo.
  const id=clase||(!admin()&&lista.length===1?lista[0].id:null),[detalle,lasTareas,elCierre]=id?await Promise.all([servicio.obtenerCuadernillo(id),pestana==='tareas'?servicio.obtenerTareas(id):[],servicio.obtenerCierre(id)]):[null,[],null];
  if(rev!==revision)return false;
  clases=lista;datos=detalle;tareas=lasTareas;cierre=elCierre;if(datos)pintarClase();else pintarLista();return true;
 }catch(error){
  if(rev!==revision)return false;
  if(silencioso)aviso.textContent=mensajeError(error);
  else cuerpo.replaceChildren(vacio('sinconexion','No se cargó el cuadernillo',mensajeError(error),{texto:'Reintentar',alPulsar:()=>void cargar()}));
  return false;
 }
}
alVolver(()=>{if(perfil&&!vista.hidden&&!hayDialogo()&&!ocupado)void cargar(true);});
export async function abrirClases(p,id=null,cual=''){perfil=p;clase=id;pestana=cual;organizando=false;await cargar();}
async function listo(texto){const propio=perfil;if(await cargar(true)&&perfil===propio)aviso.textContent=texto;}

function pintarLista(){
 if(!clases.length){cuerpo.replaceChildren(vacio('clase',admin()?'Aún no hay clases':'Aún no tienes clase',admin()?'Créalas en Organización.':'La Directiva te asignará una.',admin()?{texto:'Ir a Organización',href:'#organizacion'}:null));return;}
 const ul=conClase('ul','','es-grid');ul.id='claLista';
 ul.append(...clases.map(c=>{const li=node('li'),a=conClase('a','','es-tarjeta'),t=conClase('span','','es-texto');a.href='#clases/'+c.id;
  t.append(node('strong',c.nombre),node('small',[c.requisitos?cuantos(c.requisitos,'requisito','requisitos'):'Sin requisitos',c.alumnos!==null&&cuantos(c.alumnos,'alumno','alumnos')].filter(Boolean).join(' · ')));a.append(distintivo(c.color),t);li.append(a);return li;}));
 cuerpo.replaceChildren(ul);
}
// Agrupa conservando el orden en que aparece cada sección.
function secciones(){const m=new Map();for(const r of datos.requisitos){if(!m.has(r.seccion))m.set(r.seccion,[]);m.get(r.seccion).push(r);}return m;}
function pintarClase(){
 const partes=[],panel=conClase('section','','org-panel org-perfil-cabecera'),identidad=conClase('div','','org-perfil-identidad'),h=node('h2',datos.nombre),acciones=conClase('div','','org-perfil-acciones');h.id='claTitulo';
 if(admin()){const v=conClase('a','← Clases','boton-volver');v.href='#clases';partes.push(v);}
 identidad.append(h,node('p',[datos.anio?'Año '+datos.anio:'Sin ciclo abierto',cuantos(datos.requisitos.length,'requisito','requisitos')].join(' · ')));
 if(cierre?.mia)identidad.append(conClase('p','Terminaste esta clase el '+fechaLarga(cierre.mia)+'.','cla-terminada'));
 if(datos.soy_alumno)identidad.append(crearAvance(datos.requisitos.filter(r=>r.mio).length,datos.requisitos.length));
 if(datos.dirijo)acciones.append(pestana==='tareas'?boton('Nueva tarea',()=>editarTarea(contexto()),'boton-principal'):boton('Agregar requisitos',agregar,'boton-principal'));
 if(pestana==='tareas'&&!datos.anio)acciones.replaceChildren();
 panel.append(distintivo(datos.color),identidad,acciones);partes.push(panel);
 {const nav=conClase('nav','','pestanas');nav.setAttribute('aria-label','Cuadernillo');
  for(const [id,t] of [['','Requisitos'],['tareas','Tareas'],...(datos.dirijo?[['alumnos',`Alumnos (${datos.alumnos.length})`]]:[])]){const a=node('a',t);a.href='#clases/'+datos.id+(id&&'/'+id);if(id===pestana)a.setAttribute('aria-current','page');nav.append(a);}partes.push(nav);}
 partes.push(...(pestana==='tareas'?pintarTareas(tareas,contexto()):datos.dirijo&&pestana==='alumnos'?vistaAlumnos():vistaRequisitos()));
 if(datos.dirijo&&datos.historial.length)partes.push(historial());
 cuerpo.replaceChildren(...partes);
}
const contexto=()=>({clase:datos,cierre,admin:admin(),ventana,hoy,abiertas,directo,listo,recargar:()=>cargar(true)});
function vistaRequisitos(){
 if(!datos.requisitos.length)return [vacio('clase','Aún no hay requisitos',datos.dirijo?'Puedes pegar la lista completa, uno por línea.':'Tu consejero los agregará.',datos.dirijo?{texto:'Agregar requisitos',alPulsar:agregar}:null)];
 const partes=[];
 if(datos.dirijo){const barra=conClase('div','','barra-seccion'),b=boton(organizando?'Terminar':'Editar cuadernillo',()=>{organizando=!organizando;pintarClase();});b.id='claOrganizar';barra.append(conClase('p',organizando?'Cambia el texto, el orden o quita requisitos.':datos.alumnos.length?'Pulsa «Marcar» para elegir quiénes cumplieron.':'Aún no hay alumnos en esta clase.','texto-suave'),b);partes.push(barra);}
 for(const [nombre,lista] of secciones()){const s=conClase('section','','org-panel es-grupo'),ol=conClase('ul','','cla-requisitos');s.append(node('h3',nombre),ol);ol.append(...lista.map((r,i)=>requisito(r,i,lista)));partes.push(s);}
 return partes;
}
function requisito(r,i,lista){
 const li=node('li'),t=conClase('div','','es-texto');t.append(node('span',r.texto));li.append(t);
 if(datos.soy_alumno){li.dataset.cumplido=String(Boolean(r.mio));t.append(node('small',r.mio?'Cumplido el '+fechaLarga(r.mio):'Pendiente'));}
 if(!datos.dirijo)return li;
 const acciones=conClase('div','','cla-acciones'),accion=(texto,alPulsar,quieto=false)=>{const b=boton(texto,alPulsar);b.setAttribute('aria-label',`${texto}: ${r.texto}`);b.disabled=quieto;acciones.append(b);};
 if(organizando){
  accion('Subir',()=>void mover(r,lista[i-1]),!i);accion('Bajar',()=>void mover(r,lista[i+1]),i===lista.length-1);accion('Editar',()=>editar(r));accion('Quitar',()=>void quitar(r));
 }else if(datos.alumnos.length){t.append(node('small',`${datos.alumnos.filter(u=>u.avances[r.id]).length} de ${cuantos(datos.alumnos.length,'alumno','alumnos')}`));accion('Marcar',()=>marcarRequisito(r));}
 li.append(acciones);return li;
}
function vistaAlumnos(){
 if(!datos.alumnos.length)return [vacio('personas','Aún no hay alumnos en esta clase',datos.anio?admin()?'Asígnales la clase desde Administración.':'La Directiva los asigna.':'Primero se abre el ciclo del año.',admin()?{texto:datos.anio?'Ir a Asignaciones':'Abrir ciclo',href:datos.anio?'#administracion/asignaciones':'#periodos/ciclo'}:null)];
 const s=conClase('section','','org-panel'),ul=conClase('ul','','cla-alumnos');ul.id='claAlumnos';s.append(ul);
 ul.append(...datos.alumnos.map(u=>{const li=node('li'),t=conClase('div','','es-texto'),a=node('a',u.nombre),b=boton('Marcar',()=>marcarAlumno(u));a.href='#perfil/'+u.id_usuario;b.setAttribute('aria-label','Marcar avance de '+u.nombre);b.disabled=!datos.requisitos.length;
  t.append(a,node('small',u.unidad||'Sin unidad'));const e=estadoCierre(u,contexto());if(e)t.append(e);li.append(t,crearAvance(numero(u),datos.requisitos.length),b);
  if(admin()&&cierre.terminados[u.id_usuario]){const q=boton('Quitar cierre',()=>quitarTerminada(u,contexto()));q.setAttribute('aria-label','Quitar cierre: '+u.nombre);li.append(q);}return li;}));
 return [panelCierre(contexto()),s];
}
const ACCIONES={agregar:'Se agregaron',editar:'Requisito editado',quitar:'Requisito quitado',desmarcar:'Avance quitado a',tarea_crear:'Tarea nueva:',tarea_quitar:'Tarea quitada:',tarea_deshacer:'Entrega deshecha a',cierre_proponer:'Cierre propuesto:',cierre_retirar:'Propuesta de cierre retirada',cierre_devolver:'Cierre devuelto',cierre_confirmar:'Cierre confirmado:',terminada_quitar:'Cierre quitado a'};
function historial(){
 const d=conClase('details','','org-panel es-historial'),ul=node('ul');d.append(node('summary','Historial de cambios'),ul);
 ul.append(...datos.historial.map(h=>{const li=node('li'),x=h.datos;
  li.append(node('strong',h.accion==='agregar'?`${ACCIONES.agregar} ${cuantos(x.cuantos,'requisito','requisitos')} a ${x.seccion}`:[ACCIONES[h.accion]||h.accion,x.integrante||x.tarea||(x.cuantos&&cuantos(x.cuantos,'alumno','alumnos'))].filter(Boolean).join(' ')),
   node('small',[new Date(h.fecha).toLocaleString('es-MX',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Mexico_City'}),h.autor,x.requisito,x.integrante&&x.tarea,x.motivo,x.antes&&'Antes: '+x.antes].filter(Boolean).join(' · ')));return li;}));
 return d;
}

function campoSeccion(valor=''){const c=campo('seccion','Sección',{valor,required:true,minlength:2,maxlength:80,list:'claSecciones',placeholder:'Por ejemplo, Historia'}),l=node('datalist');l.id='claSecciones';l.append(...[...secciones().keys()].map(s=>new Option(s,s)));c.append(l);return c;}
// Quita la numeración o viñeta que traiga la lista pegada.
const limpio=l=>l.replace(/^\s*(?:\d{1,3}\s*[.)-]+|[-–•*])\s+/,'').trim();
function agregar(){
 const ids=new Map(),id=clave=>{if(!ids.has(clave))ids.set(clave,nuevoId());return ids.get(clave);},actual=datos.id;
 const lista=campo('requisitos','Requisitos, uno por línea',{tipo:'textarea',required:true,rows:8});lista.append(conClase('small','Puedes pegar la lista completa de la sección. Los números del inicio se quitan solos.','texto-suave'));
 ventana.abrir({titulo:'Agregar requisitos',accion:'Agregar',campos:[campoSeccion(),lista],guardar:async form=>{
  const lineas=form.elements.requisitos.value.split('\n').map(limpio).filter(Boolean);
  if(!lineas.length)throw new Error('Escribe al menos un requisito.');if(lineas.length>100)throw new Error('Agrega hasta 100 requisitos a la vez.');
  const mala=lineas.findIndex(l=>l.length<2||l.length>500);if(mala>=0)throw new Error(`Revisa el requisito ${mala+1}: lleva de 2 a 500 caracteres.`);
  await servicio.agregarRequisitos(actual,form.elements.seccion.value.trim(),lineas.map((texto,i)=>({id:id(i+texto),texto})));
  void listo(lineas.length===1?'Requisito agregado.':`${lineas.length} requisitos agregados.`);
 }});
}
function editar(r){ventana.abrir({titulo:'Editar requisito',campos:[campoSeccion(r.seccion),campo('texto','Requisito',{tipo:'textarea',valor:r.texto,required:true,minlength:2,maxlength:500,rows:4})],alConflicto:()=>cargar(true),
 guardar:async form=>{await servicio.editarRequisito(r.id,r.version,form.elements.seccion.value,form.elements.texto.value);void listo('Requisito guardado.');}});}
async function directo(tarea,texto){
 if(ocupado)return;ocupado=true;const propio=perfil;
 try{await tarea();if(perfil===propio)await listo(texto);}
 catch(error){if(perfil!==propio)return;await cargar(true);aviso.textContent=esConflicto(error)?'Alguien más cambió el cuadernillo. Ya ves lo más reciente; vuelve a intentarlo.':mensajeError(error);}
 finally{ocupado=false;}
}
const quitar=r=>{const n=datos.alumnos.filter(u=>u.avances[r.id]).length;if(confirm(`¿Quitar «${r.texto}» del cuadernillo?${n?` ${cuantos(n,'alumno ya lo cumplió','alumnos ya lo cumplieron')} y dejará de contar en su avance.`:''}`))return directo(()=>servicio.quitarRequisito(r.id),'Requisito quitado.');};
const mover=(r,otro)=>{const ids=datos.requisitos.map(x=>x.id),a=ids.indexOf(r.id),b=ids.indexOf(otro.id);[ids[a],ids[b]]=[ids[b],ids[a]];return directo(()=>servicio.ordenarRequisitos(datos.id,ids),'Orden guardado.');};

// Las dos formas de marcar comparten el guardado: solo se envía lo que cambió.
async function guardarAvance(id,fecha,marcar,quitar){
 if(!marcar.length&&!quitar.length)throw new Error('No hay cambios por guardar.');
 if(quitar.length&&!confirm(`¿Quitar ${cuantos(quitar.length,'avance que ya estaba marcado','avances que ya estaban marcados')}?`))throw new Error('No se guardó. Vuelve a marcar las casillas que no querías quitar.');
 await servicio.guardarAvance(id,fecha,marcar,quitar);void listo('Avance guardado.');
}
const campoFecha=()=>campo('fecha','Fecha en que se cumplió',{tipo:'date',valor:hoy(),max:hoy(),required:true});
function marcarRequisito(r){
 const id=datos.id,antes=new Set(datos.alumnos.filter(u=>u.avances[r.id]).map(u=>u.id_usuario));
 const selector=elegirIntegrantes(datos.alumnos.map(u=>({id_usuario:u.id_usuario,nombres:u.nombre,apellido:'',unidad:u.unidad,clase:datos.nombre})),{marcados:antes});
 ventana.abrir({titulo:'¿Quiénes cumplieron?',campos:[conClase('p',r.texto,'cla-cita'),campoFecha(),selector.caja],alConflicto:()=>cargar(true),guardar:form=>{
  const ahora=new Set(selector.elegidos()),par=usuario=>({requisito:r.id,usuario});
  return guardarAvance(id,form.elements.fecha.value,[...ahora].filter(u=>!antes.has(u)).map(par),[...antes].filter(u=>!ahora.has(u)).map(par));
 }});
}
function marcarAlumno(u){
 const id=datos.id,lista=conClase('div','','elegir-lista cla-lista');
 for(const [nombre,requisitos] of secciones()){const g=node('div');g.setAttribute('role','group');g.setAttribute('aria-label',nombre);g.append(node('h3',nombre));
  for(const r of requisitos){const l=conClase('label','','elegir-fila'),c=node('input'),t=node('span');c.type='checkbox';c.value=r.id;c.checked=Boolean(u.avances[r.id]);t.append(node('span',r.texto));if(c.checked)t.append(node('small','Cumplido el '+fechaLarga(u.avances[r.id])));l.append(c,t);g.append(l);}
  lista.append(g);}
 ventana.abrir({titulo:'Avance de '+u.nombre,campos:[campoFecha(),lista],alConflicto:()=>cargar(true),guardar:form=>{
  const casillas=[...lista.querySelectorAll('input')],par=c=>({requisito:c.value,usuario:u.id_usuario});
  return guardarAvance(id,form.elements.fecha.value,casillas.filter(c=>c.checked&&!u.avances[c.value]).map(par),casillas.filter(c=>!c.checked&&u.avances[c.value]).map(par));
 }});
}
