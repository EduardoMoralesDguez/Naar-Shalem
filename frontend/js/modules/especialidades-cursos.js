// Cursos de especialidades. El instructor propone quién terminó; la insignia la otorga Directiva.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {mensajeError} from '../lib/errores.js';
import {crearInsignia,fechaInsignia} from '../lib/insignia.js';
import {campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {nuevoId} from '../services/fotos.js';
import {obtenerUsuarios} from '../services/catalogo.js';
import * as servicio from '../services/especialidades.js';
const ESTADOS={abierto:'En curso',propuesto:'Por confirmar',terminado:'Terminado',cancelado:'Cancelado'};
const GRUPOS=[['propuesto','Por confirmar'],['abierto','En curso'],['cerrados','Cerrados este año']];
const conClase=(tag,texto,clase)=>{const e=node(tag,texto);e.className=clase;return e;};
const boton=(texto,alPulsar,clase='boton-volver')=>{const b=conClase('button',texto,clase);b.type='button';b.onclick=alPulsar;return b;};

// ctx: admin, ventana, catalogo, hoy(), vigente(), listo(texto), avisar(texto), recargar().
export function pintarCursos(cursos,ctx){
 if(!cursos.length)return [vacio('clase',ctx.admin?'Aún no hay cursos':'No tienes cursos',ctx.admin?'Abre uno con su instructor y sus alumnos.':'Aquí verás los que lleves o impartas.',ctx.admin&&ctx.catalogo.some(e=>e.es_activa)?{texto:'Abrir curso',alPulsar:()=>void editarCurso(ctx)}:null)];
 const partes=[];
 for(const [clave,titulo] of GRUPOS){
  const grupo=cursos.filter(c=>clave==='cerrados'?['terminado','cancelado'].includes(c.estado):c.estado===clave);if(!grupo.length)continue;
  const s=conClase('section','','es-grupo'),lista=conClase('div','','es-cursos');s.append(node('h2',titulo),lista);lista.append(...grupo.map(c=>tarjeta(c,ctx)));partes.push(s);
 }
 return partes;
}
function tarjeta(c,ctx){
 const caja=conClase('article','','org-panel es-curso'),cabeza=conClase('header','','es-curso-cabeza'),texto=node('div'),enlace=node('a',c.nombre),h=node('h3');enlace.href='#especialidades/'+c.id_especialidad;h.append(enlace);
 texto.append(h,node('p',`Instructor: ${c.instructor}`),node('p','Desde el '+fechaInsignia(c.inicio)));cabeza.append(crearInsignia(c.url_imagen),texto,conClase('span',ESTADOS[c.estado],'insignia es-'+c.estado));caja.append(cabeza);
 if(c.nota&&c.estado!=='terminado')caja.append(conClase('p',(c.estado==='cancelado'?'Motivo: ':'Falta: ')+c.nota,'es-nota'));
 const abierto=['abierto','propuesto'].includes(c.estado);
 if(c.alumnos){
  const listos=c.alumnos.filter(a=>a.completo).length,d=node('details'),ul=node('ul');d.className='es-alumnos';
  d.append(node('summary',`${listos} de ${c.alumnos.length} ${listos===1?'completó':'completaron'}`));
  for(const a of c.alumnos){const li=node('li'),n=node('a',a.nombre);n.href='#perfil/'+a.id_usuario;li.append(n);if(a.completo)li.append(conClase('span','Completó','insignia es-mia'));ul.append(li);}
  d.append(ul);caja.append(d);
 }else if(c.soy_alumno&&abierto)caja.append(conClase('p',c.estado==='propuesto'?'La Directiva está revisando quién terminó.':'Estás inscrito en este curso.','texto-suave'));
 const acciones=conClase('div','','acciones');
 if(ctx.admin&&abierto)acciones.append(boton(c.estado==='propuesto'?'Revisar y confirmar':'Terminar curso',()=>terminar(c,ctx),c.estado==='propuesto'?'boton-principal':'boton-volver'));
 if(c.instruyo&&c.estado==='abierto')acciones.prepend(boton('Marcar avance',()=>marcarAvance(c,ctx),'boton-principal'));
 if(ctx.admin&&c.estado==='propuesto')acciones.append(boton('Devolver',()=>conNota(c,ctx,'devolver','Devolver al instructor','Qué falta','Devolver','Curso devuelto al instructor.')));
 if(ctx.admin&&c.estado==='abierto')acciones.append(boton('Editar',()=>void editarCurso(ctx,c)));
 if(ctx.admin&&abierto)acciones.append(boton('Cancelar curso',()=>conNota(c,ctx,'cancelar',`Cancelar el curso de ${c.nombre}`,'Motivo','Cancelar curso','Curso cancelado.')));
 if(acciones.children.length)caja.append(acciones);
 return caja;
}
function listaAlumnos(c,marcados){
 const caja=conClase('fieldset','','elegir'),lista=conClase('div','','elegir-lista');caja.append(node('legend','Marca a quienes la completaron'),lista);
 for(const a of c.alumnos){const l=conClase('label','','elegir-fila'),i=node('input');i.type='checkbox';i.name='alumno';i.value=a.id_usuario;i.checked=marcados.has(a.id_usuario);l.append(i,node('span',a.nombre));lista.append(l);}
 return {caja,elegidos:()=>[...caja.querySelectorAll('[name=alumno]:checked')].map(i=>i.value)};
}
const completos=c=>new Set(c.alumnos.filter(a=>a.completo).map(a=>a.id_usuario));
function marcarAvance(c,ctx){
 const alumnos=listaAlumnos(c,completos(c)),enviar=campo('enviar','',{tipo:'checkbox'});enviar.append(node('span','El curso terminó: enviar a la Directiva para que entregue las insignias'));
 ctx.ventana.abrir({titulo:'Avance de '+c.nombre,campos:[alumnos.caja,enviar],alConflicto:ctx.recargar,
  guardar:async form=>{const manda=form.elements.enviar.checked,ids=alumnos.elegidos();if(manda&&!ids.length)throw new Error('Marca quién la completó antes de enviarla.');
   await servicio.guardarAvanceCurso(c.id,c.version,ids,manda);void ctx.listo(manda?'Curso enviado a la Directiva.':'Avance guardado.');}});
}
function terminar(c,ctx){
 const alumnos=listaAlumnos(c,completos(c));
 ctx.ventana.abrir({titulo:'Entregar '+c.nombre,accion:'Entregar insignias',campos:[conClase('p','Recibirán la insignia solo quienes marques. El curso se cierra al guardar.','texto-suave'),campo('fecha','Fecha en que la completaron',{tipo:'date',valor:ctx.hoy(),min:c.inicio,max:ctx.hoy(),required:true}),alumnos.caja],alConflicto:ctx.recargar,
  guardar:async form=>{const ids=alumnos.elegidos();if(!ids.length)throw new Error('Marca quién la completó.');
   const r=await servicio.resolverCurso(c.id,c.version,'confirmar',{completos:ids,fecha:form.elements.fecha.value});void ctx.listo(r.otorgadas===1?'Curso terminado. 1 integrante recibió la insignia.':`Curso terminado. ${r.otorgadas} integrantes recibieron la insignia.`);}});
}
function conNota(c,ctx,accion,titulo,rotulo,enviar,aviso){
 ctx.ventana.abrir({titulo,accion:enviar,campos:[campo('nota',rotulo,{tipo:'textarea',required:true,maxlength:300})],alConflicto:ctx.recargar,
  guardar:async form=>{await servicio.resolverCurso(c.id,c.version,accion,{nota:form.elements.nota.value});void ctx.listo(aviso);}});
}
export async function editarCurso(ctx,c=null){
 const vigente=ctx.vigente();let usuarios;
 try{usuarios=await obtenerUsuarios();}catch(error){if(vigente())ctx.avisar(mensajeError(error));return;}
 if(!vigente())return;
 const nombre=u=>`${u.nombres} ${u.apellido}`.trim(),inscritos=new Set(c?.alumnos.map(a=>a.id_usuario));
 const instructores=usuarios.filter(u=>u.es_activo&&(u.es_directiva||['directiva','consejero'].includes(u.rol))).map(u=>[u.id_usuario,nombre(u)]);
 if(c&&!instructores.some(([id])=>id===c.id_instructor))instructores.unshift([c.id_instructor,c.instructor+' (ya no puede impartir)']);
 const selector=elegirIntegrantes(usuarios.filter(u=>u.es_activo||inscritos.has(u.id_usuario)),{marcados:inscritos});
 const especialidad=campo('especialidad','Especialidad',{valor:c?.id_especialidad,required:true,opciones:c?[[c.id_especialidad,c.nombre]]:[['','Elige una'],...ctx.catalogo.filter(e=>e.es_activa).map(e=>[e.id,e.nombre])]});especialidad.querySelector('select').disabled=Boolean(c);
 const id=c?.id||nuevoId(),grupo=conClase('fieldset','','elegir');grupo.append(node('legend','Alumnos'),selector.caja);
 ctx.ventana.abrir({titulo:c?'Editar curso':'Abrir curso',accion:c?'Guardar':'Abrir curso',alConflicto:ctx.recargar,
  campos:[especialidad,campo('instructor','Instructor',{valor:c?.id_instructor,required:true,opciones:[['','Elige uno'],...instructores]}),campo('inicio','Fecha de inicio',{tipo:'date',valor:c?.inicio||ctx.hoy(),required:true}),grupo],
  guardar:async form=>{const f=form.elements,alumnos=selector.elegidos();if(!alumnos.length)throw new Error('Elige al menos un alumno.');
   await servicio.guardarCurso(id,c?.version??null,{id_especialidad:f.especialidad.value,id_instructor:f.instructor.value,inicio:f.inicio.value,alumnos});void ctx.listo(c?'Curso guardado.':'Curso abierto.');}});
}
