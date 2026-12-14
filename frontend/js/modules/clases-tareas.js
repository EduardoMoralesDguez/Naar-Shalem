// Tareas de la clase. El alumno avisa que la hizo; la entrega la confirma quien dirige la clase.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {fechaInsignia as fechaLarga} from '../lib/insignia.js';
import {campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {nuevoId} from '../services/fotos.js';
import * as servicio from '../services/clases.js';
const ESTADOS={pendiente:'Pendiente',enviada:'Por revisar',devuelta:'Por corregir',entregada:'Entregada'};
const conClase=(tag,texto,c)=>{const e=node(tag,texto);e.className=c;return e;};
const boton=(texto,alPulsar,c='boton-volver')=>{const b=conClase('button',texto,c);b.type='button';b.onclick=alPulsar;return b;};
const estado=(e,texto=ESTADOS[e])=>conClase('span',texto,'insignia ta-'+e);
const enlaceSeguro=(url,texto)=>{const a=conClase('a',texto,'enlace');if(/^https:\/\//i.test(url))a.href=url;a.target='_blank';a.rel='noopener noreferrer';a.append(conClase('span',' (se abre en otra pestaña)','sr-only'));return a;};

// ctx: clase (datos del cuadernillo), ventana, hoy(), directo(tarea,texto), listo(texto), recargar().
export function pintarTareas(tareas,ctx){
 const {dirijo}=ctx.clase;
 if(!tareas.length)return [vacio('lista','Aún no hay tareas',dirijo?'Deja la primera a tu clase.':'Aquí verás las que deje tu consejero.',dirijo&&ctx.clase.anio?{texto:'Nueva tarea',alPulsar:()=>editarTarea(ctx)}:null)];
 // Primero lo que falta, de la entrega más cercana a la más lejana; después lo terminado.
 const faltan=t=>dirijo?t.alumnos.some(a=>a.estado!=='entregada'):t.mia.estado!=='entregada',partes=[];
 for(const [titulo,lista] of [['Por entregar',tareas.filter(faltan).reverse()],['Terminadas',tareas.filter(t=>!faltan(t))]]){
  if(!lista.length)continue;const s=conClase('section','','es-grupo'),caja=conClase('div','','ta-lista');s.append(node('h2',titulo),caja);caja.append(...lista.map(t=>tarjeta(t,ctx,titulo==='Terminadas')));partes.push(s);
 }
 return partes;
}
function tarjeta(t,ctx,terminada){
 const caja=conClase('article','','org-panel ta-tarea'),cabeza=conClase('header','','ta-cabeza'),texto=node('div'),vencida=!terminada&&t.entrega<ctx.hoy();
 texto.append(node('h3',t.titulo),conClase('p',(vencida?'Venció el ':t.entrega===ctx.hoy()?'Se entrega hoy, ':'Entrega: ')+fechaLarga(t.entrega),'ta-fecha'));if(vencida)texto.lastChild.dataset.vencida='true';
 cabeza.append(texto);if(t.mia)cabeza.append(t.mia.estado==='enviada'?estado('enviada','Enviada'):estado(t.mia.estado));caja.append(cabeza);
 if(t.indicaciones)caja.append(conClase('p',t.indicaciones,'ta-indicaciones'));
 if(t.requisito)caja.append(conClase('p','Cumple el requisito: '+t.requisito,'texto-suave'));
 if(t.enlace){const p=node('p');p.append(enlaceSeguro(t.enlace,'Abrir material'));caja.append(p);}
 if(t.mia)miEntrega(t,ctx,caja);
 if(t.alumnos)entregas(t,ctx,caja);
 return caja;
}
function miEntrega(t,ctx,caja){
 const m=t.mia;if(m.nota)caja.append(conClase('p','Falta: '+m.nota,'es-nota'));
 if(m.enlace){const p=node('p');p.append(enlaceSeguro(m.enlace,'Ver lo que enviaste'));caja.append(p);}
 if(m.estado==='entregada')return;
 if(m.estado==='enviada')caja.append(conClase('p','Tu consejero la revisará.','texto-suave'));
 const acciones=conClase('div','','acciones'),b=boton(m.estado==='enviada'?'Cambiar enlace':'Ya la hice',()=>enviar(t,ctx),m.estado==='enviada'?'boton-volver':'boton-principal');b.setAttribute('aria-label',`${b.textContent}: ${t.titulo}`);acciones.append(b);caja.append(acciones);
}
function entregas(t,ctx,caja){
 const cuenta=e=>t.alumnos.filter(a=>a.estado===e).length,porRevisar=cuenta('enviada');
 const d=conClase('details','','es-alumnos'),ul=node('ul');d.open=ctx.abiertas.has(t.id)||porRevisar>0;d.ontoggle=()=>{if(d.open)ctx.abiertas.add(t.id);else ctx.abiertas.delete(t.id);};
 d.append(node('summary',[`${cuenta('entregada')} de ${t.alumnos.length} entregadas`,porRevisar&&`${porRevisar} por revisar`].filter(Boolean).join(' · ')),ul);
 for(const a of t.alumnos){
  const li=node('li'),quien=conClase('div','','es-texto'),n=node('a',a.nombre),acciones=conClase('div','','cla-acciones');n.href='#perfil/'+a.id_usuario;quien.append(n,estado(a.estado));
  if(a.nota)quien.append(node('small','Falta: '+a.nota));if(a.enlace)quien.append(enlaceSeguro(a.enlace,'Ver trabajo'));
  const accion=(texto,alPulsar)=>{const b=boton(texto,alPulsar);b.setAttribute('aria-label',`${texto}: ${a.nombre}, ${t.titulo}`);acciones.append(b);};
  if(a.estado==='entregada')accion('Deshacer',()=>{if(confirm(`¿Regresar la tarea de ${a.nombre} a pendiente?${t.requisito?' El requisito sigue marcado en su cuadernillo.':''}`))void ctx.directo(()=>servicio.revisarTarea(t.id,[a.id_usuario],'pendiente'),'La tarea volvió a pendiente.');});
  else{accion('Entregada',()=>void ctx.directo(()=>servicio.revisarTarea(t.id,[a.id_usuario],'entregada'),`Entregada: ${a.nombre}.`));if(a.estado!=='devuelta')accion('Devolver',()=>devolver(t,a,ctx));}
  li.append(quien,acciones);ul.append(li);
 }
 const acciones=conClase('div','','acciones'),agrega=(texto,alPulsar)=>{const b=boton(texto,alPulsar);b.setAttribute('aria-label',`${texto}: ${t.titulo}`);acciones.append(b);};
 if(t.alumnos.filter(a=>a.estado!=='entregada').length>1)agrega('Marcar varios',()=>marcarVarios(t,ctx));
 agrega('Editar',()=>editarTarea(ctx,t));agrega('Quitar',()=>{const hechas=cuenta('entregada')+porRevisar;if(confirm(`¿Quitar la tarea «${t.titulo}»?${hechas?` Se borran también sus ${hechas===1?'1 entrega':hechas+' entregas'}.`:''}`))void ctx.directo(()=>servicio.quitarTarea(t.id),'Tarea quitada.');});
 caja.append(d,acciones);
}
export function editarTarea(ctx,t=null){
 const id=t?.id||nuevoId(),c=ctx.clase,hoy=ctx.hoy(),requisitos=c.requisitos.map(r=>[r.id,r.texto.length>90?r.texto.slice(0,89)+'…':r.texto]);
 const requisito=campo('requisito','Requisito que cumple (opcional)',{valor:t?.id_requisito,opciones:[['','Ninguno'],...requisitos]});requisito.append(conClase('small','Al darla por entregada, ese requisito se marca en el cuadernillo.','texto-suave'));requisito.hidden=!requisitos.length;
 ctx.ventana.abrir({titulo:t?'Editar tarea':'Nueva tarea para '+c.nombre,accion:t?'Guardar':'Dejar tarea',alConflicto:ctx.recargar,campos:[campo('titulo','Título',{valor:t?.titulo,required:true,minlength:2,maxlength:120}),campo('indicaciones','Indicaciones (opcional)',{tipo:'textarea',valor:t?.indicaciones,maxlength:1000,rows:4}),
  campo('entrega','Fecha de entrega',{tipo:'date',valor:t?.entrega,min:t&&t.entrega<hoy?t.entrega:hoy,required:true}),requisito,campo('enlace','Enlace de material (opcional)',{tipo:'url',valor:t?.enlace,maxlength:500,placeholder:'https://'})],
  guardar:async form=>{const f=form.elements;await servicio.guardarTarea(id,t?.version??null,{id_clase:c.id,titulo:f.titulo.value,indicaciones:f.indicaciones.value,entrega:f.entrega.value,id_requisito:f.requisito.value,enlace:f.enlace.value});void ctx.listo(t?'Tarea guardada.':'Tarea lista para la clase.');}});
}
function enviar(t,ctx){
 const enlace=campo('enlace','Enlace de tu trabajo (opcional)',{tipo:'url',valor:t.mia.enlace,maxlength:500,placeholder:'https://'});enlace.append(conClase('small','Si lo entregas en persona, déjalo vacío. Si es un archivo, compártelo para que tu consejero pueda abrirlo.','texto-suave'));
 ctx.ventana.abrir({titulo:t.titulo,accion:'Avisar a mi consejero',campos:[enlace],alConflicto:ctx.recargar,guardar:async form=>{await servicio.enviarTarea(t.id,form.elements.enlace.value);void ctx.listo('Listo. Tu consejero la revisará.');}});
}
function devolver(t,a,ctx){
 ctx.ventana.abrir({titulo:'Devolver a '+a.nombre,accion:'Devolver',campos:[campo('nota','Qué falta',{tipo:'textarea',required:true,minlength:3,maxlength:300,rows:3})],alConflicto:ctx.recargar,guardar:async form=>{await servicio.revisarTarea(t.id,[a.id_usuario],'devuelta',form.elements.nota.value);void ctx.listo('Tarea devuelta.');}});
}
function marcarVarios(t,ctx){
 const s=elegirIntegrantes(t.alumnos.map(a=>({id_usuario:a.id_usuario,nombres:a.nombre,apellido:'',unidad:ctx.clase.alumnos.find(u=>u.id_usuario===a.id_usuario)?.unidad,clase:ctx.clase.nombre})),{bloqueados:new Map(t.alumnos.filter(a=>a.estado==='entregada').map(a=>[a.id_usuario,'Ya la entregó']))});
 ctx.ventana.abrir({titulo:'¿Quiénes entregaron?',accion:'Dar por entregada',campos:[conClase('p',t.titulo,'cla-cita'),s.caja],alConflicto:ctx.recargar,guardar:async()=>{const ids=s.elegidos();if(!ids.length)throw new Error('Elige al menos un alumno.');await servicio.revisarTarea(t.id,ids,'entregada');void ctx.listo('Entregas guardadas.');}});
}
