// Cierre de la clase: quien dirige propone quiénes la terminaron; Directiva confirma o devuelve.
import {crearNodo as node} from '../lib/dom.js';
import {fechaInsignia as fechaLarga} from '../lib/insignia.js';
import {campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import * as servicio from '../services/clases.js';
const conClase=(tag,texto,c)=>{const e=node(tag,texto);e.className=c;return e;};
const boton=(texto,alPulsar,c='boton-volver')=>{const b=conClase('button',texto,c);b.type='button';b.onclick=alPulsar;return b;};
const cuantos=n=>n===1?'1 alumno':`${n} alumnos`;

// ctx: clase (cuadernillo), cierre, admin, ventana, hoy(), directo(tarea,texto), listo(texto), recargar().
export function panelCierre(ctx){
 const {clase:c,cierre:k,admin}=ctx,s=conClase('section','','org-panel cla-cierre'),texto=conClase('div','','es-texto'),acciones=conClase('div','','acciones');s.id='claCierre';
 const terminados=Object.keys(k.terminados).length,faltan=c.alumnos.filter(u=>!k.terminados[u.id_usuario]).length;
 texto.append(node('h3','Cierre de la clase'));
 const linea=t=>texto.append(conClase('p',t,'texto-suave'));
 if(k.estado==='propuesto'){
  s.dataset.estado='propuesto';linea(`${k.propuesto_por} propuso ${cuantos(k.usuarios.length)}: ${nombres(c,k.usuarios)}.`);if(k.nota)texto.append(conClase('p','Nota: '+k.nota,'es-nota'));
  linea(admin?'Revisa y confirma la fecha de investidura.':'Espera la confirmación de la Directiva.');
  if(admin){acciones.append(boton('Confirmar cierre',()=>confirmar(ctx),'boton-principal'),boton('Devolver',()=>devolver(ctx)));}
  else acciones.append(boton('Cambiar propuesta',()=>proponer(ctx)),boton('Retirar',()=>{if(confirm('¿Retirar la propuesta de cierre?'))void ctx.directo(()=>servicio.proponerCierre(c.id,k.version,[]),'Propuesta retirada.');}));
 }else{
  if(k.estado==='devuelto'&&k.nota){s.dataset.estado='devuelto';texto.append(conClase('p','La Directiva la devolvió: '+k.nota,'es-nota'));}
  linea(terminados?`${cuantos(terminados)} ya ${terminados===1?'terminó':'terminaron'} la clase.`:'Cuando terminen el cuadernillo, propón quiénes terminaron la clase.');
  if(faltan&&c.anio)acciones.append(admin?boton('Cerrar clase',()=>confirmar(ctx),'boton-principal'):boton('Proponer cierre',()=>proponer(ctx),'boton-principal'));
 }
 s.append(texto,acciones);return s;
}
const nombres=(c,ids)=>ids.map(id=>c.alumnos.find(u=>u.id_usuario===id)?.nombre).filter(Boolean).join(', ');
// Insignia de cada alumno en la lista.
export function estadoCierre(u,ctx){
 const fecha=ctx.cierre.terminados[u.id_usuario];
 if(fecha)return conClase('span','Terminó el '+fechaLarga(fecha),'insignia ta-entregada');
 if(ctx.cierre.estado==='propuesto'&&ctx.cierre.usuarios.includes(u.id_usuario))return conClase('span','Propuesto','insignia ta-enviada');
 return null;
}
function selector(ctx,marcados){
 const c=ctx.clase,total=c.requisitos.length;
 const avance=u=>{const hechos=Object.keys(u.avances).length;return [u.unidad||'Sin unidad',total&&(hechos>=total?'Cuadernillo completo':`Le faltan ${total-hechos} de ${total}`)].filter(Boolean).join(' · ');};
 return elegirIntegrantes(c.alumnos.map(u=>({id_usuario:u.id_usuario,nombres:u.nombre,apellido:'',unidad:u.unidad,clase:c.nombre})),
  {marcados,detalles:new Map(c.alumnos.map(u=>[u.id_usuario,avance(u)])),bloqueados:new Map(Object.entries(ctx.cierre.terminados).map(([id,f])=>[id,'Terminó el '+fechaLarga(f)]))});
}
// Se marcan solos quienes completaron el cuadernillo.
const completos=ctx=>ctx.clase.requisitos.length?ctx.clase.alumnos.filter(u=>!ctx.cierre.terminados[u.id_usuario]&&Object.keys(u.avances).length>=ctx.clase.requisitos.length).map(u=>u.id_usuario):[];
function proponer(ctx){
 const k=ctx.cierre,s=selector(ctx,k.estado==='propuesto'?k.usuarios:completos(ctx));
 ctx.ventana.abrir({titulo:'¿Quiénes terminaron '+ctx.clase.nombre+'?',accion:'Enviar a la Directiva',alConflicto:ctx.recargar,
  campos:[conClase('p','Ya vienen marcados quienes cumplieron todo el cuadernillo. La Directiva confirma el cierre.','texto-suave'),s.caja,campo('nota','Nota para la Directiva (opcional)',{tipo:'textarea',valor:k.estado==='propuesto'?k.nota:'',maxlength:300,rows:2})],
  guardar:async form=>{const ids=s.elegidos();if(!ids.length)throw new Error('Marca quién terminó la clase.');await servicio.proponerCierre(ctx.clase.id,k.version??null,ids,form.elements.nota.value);void ctx.listo('Propuesta enviada a la Directiva.');}});
}
function confirmar(ctx){
 const k=ctx.cierre,c=ctx.clase,s=selector(ctx,k.estado==='propuesto'?k.usuarios:completos(ctx)),hoy=ctx.hoy();
 ctx.ventana.abrir({titulo:'Cerrar '+c.nombre,accion:'Confirmar cierre',alConflicto:ctx.recargar,
  campos:[campo('fecha','Fecha de investidura',{tipo:'date',valor:hoy,max:hoy,min:`${c.anio}-01-01`,required:true}),s.caja],
  guardar:async form=>{const ids=s.elegidos();if(!ids.length)throw new Error('Marca quién terminó la clase.');const n=await servicio.resolverCierre(c.id,k.version??null,'confirmar',ids,form.elements.fecha.value);void ctx.listo(n===1?'Cierre confirmado: 1 alumno terminó la clase.':`Cierre confirmado: ${n} alumnos terminaron la clase.`);}});
}
function devolver(ctx){
 ctx.ventana.abrir({titulo:'Devolver el cierre',accion:'Devolver',alConflicto:ctx.recargar,campos:[campo('nota','Qué falta',{tipo:'textarea',required:true,minlength:3,maxlength:300,rows:3})],
  guardar:async form=>{await servicio.resolverCierre(ctx.clase.id,ctx.cierre.version,'devolver',[],null,form.elements.nota.value);void ctx.listo('Cierre devuelto al consejero.');}});
}
// Corrección de Directiva.
export function quitarTerminada(u,ctx){
 if(confirm(`¿Quitar a ${u.nombre} de quienes terminaron ${ctx.clase.nombre}? Se borra de su historial.`))void ctx.directo(()=>servicio.quitarTerminada(u.id_usuario,ctx.clase.id),'Se quitó del historial.');
}
