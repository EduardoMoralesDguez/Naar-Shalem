// Biblioteca de especialidades: enlaces a archivos que viven fuera, por ejemplo en Google Drive. Solo Directiva agrega, edita y quita.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {icono} from '../lib/iconos.js';
import {mensajeError} from '../lib/errores.js';
import {campo} from '../lib/ventana.js';
import {nuevoId} from '../services/fotos.js';
import * as servicio from '../services/biblioteca.js';
const AUDIENCIAS=[['alumnos','Quienes la llevan o ya la tienen'],['club','Todo el club']];
const conClase=(tag,texto,clase)=>{const e=node(tag,texto);e.className=clase;return e;};
const boton=(texto,alPulsar)=>{const b=conClase('button',texto,'boton-volver');b.type='button';b.onclick=alPulsar;return b;};
const sitio=enlace=>{try{const h=new URL(enlace).hostname.replace(/^www\./,'');return ['drive.google.com','docs.google.com'].includes(h)?'Google Drive':h;}catch{return 'Enlace';}};

// ctx: admin, ventana, catalogo, listo(texto), avisar(texto), recargar(), vigente().
function fila(m,ctx){
 const li=conClase('li','','es-material'),texto=conClase('span','','es-texto'),titulo=node('a',m.titulo);
 titulo.href=m.enlace;titulo.target='_blank';titulo.rel='noopener noreferrer';titulo.append(conClase('span',' (se abre en otra pestaña)','sr-only'));
 texto.append(titulo,node('small',[sitio(m.enlace),ctx.admin&&(m.audiencia==='club'?'Todo el club':'Solo alumnos')].filter(Boolean).join(' · ')));
 li.append(icono('documento'),texto);
 if(ctx.admin){const acciones=conClase('span','','es-material-acciones'),editar=boton('Editar',()=>editarMaterial(m,ctx)),quitar=boton('Quitar',()=>void quitarMaterial(m,ctx));editar.setAttribute('aria-label','Editar '+m.titulo);quitar.setAttribute('aria-label','Quitar '+m.titulo);acciones.append(editar,quitar);li.append(acciones);}
 return li;
}
export function listaMateriales(materiales,ctx){const ul=conClase('ul','','es-materiales');ul.append(...materiales.map(m=>fila(m,ctx)));return ul;}

export function pintarBiblioteca(materiales,ctx){
 if(!materiales.length)return [vacio('documento','Aún no hay materiales',ctx.admin?'Agrega enlaces a manuales, por ejemplo de Google Drive.':'Aquí verás los de las especialidades que lleves o ya tengas.',ctx.admin&&ctx.catalogo.length?{texto:'Agregar material',alPulsar:()=>agregarMaterial(ctx)}:null)];
 const barra=conClase('div','','barra-seccion filtros'),buscar=campo('texto','Buscar',{tipo:'search',placeholder:'Material o especialidad'}),lista=node('div');buscar.className='crece';barra.append(buscar);lista.id='esBiblioteca';
 const pintar=()=>{
  const t=buscar.querySelector('input').value.trim().toLocaleLowerCase('es'),grupos=new Map();
  for(const m of materiales)if(`${m.titulo} ${m.especialidad}`.toLocaleLowerCase('es').includes(t)){if(!grupos.has(m.id_especialidad))grupos.set(m.id_especialidad,[]);grupos.get(m.id_especialidad).push(m);}
  lista.replaceChildren(...[...grupos].map(([id,grupo])=>{const s=conClase('section','','org-panel es-grupo'),h=node('h2'),a=node('a',grupo[0].especialidad);a.href='#especialidades/'+id;h.append(a);s.append(h,listaMateriales(grupo,ctx));return s;}));
  if(!grupos.size)lista.append(vacio('buscar','Sin resultados','Prueba con otra palabra.'));
 };
 barra.oninput=pintar;pintar();return [barra,lista];
}
const audiencia=valor=>campo('audiencia','Quién puede verlo',{valor,opciones:AUDIENCIAS});
const enlace=valor=>{const c=campo('enlace','Enlace',{valor,tipo:'url',required:true,maxlength:500,placeholder:'https://drive.google.com/…'});c.append(conClase('small','En Drive: Compartir → Cualquier persona con el enlace → Lector.','texto-suave'));return c;};
function leer(form){const f=form.elements,url=f.enlace.value.trim();if(!/^https:\/\//i.test(url))throw new Error('El enlace debe empezar con https://');return {titulo:f.titulo.value,audiencia:f.audiencia.value,enlace:url};}
const titulo=valor=>campo('titulo','Título',{valor,required:true,minlength:2,maxlength:120});
export function agregarMaterial(ctx,especialidad=null){
 const id=nuevoId(),opciones=especialidad?[[especialidad.id,especialidad.nombre]]:[['','Elige una'],...ctx.catalogo.map(e=>[e.id,e.nombre])];
 const cual=campo('especialidad','Especialidad',{valor:especialidad?.id,required:true,opciones});cual.hidden=Boolean(especialidad);
 ctx.ventana.abrir({titulo:especialidad?'Agregar material a '+especialidad.nombre:'Agregar material',accion:'Agregar',campos:[cual,titulo(),enlace(),audiencia('alumnos')],
  guardar:async form=>{await servicio.guardarMaterial(id,{...leer(form),id_especialidad:form.elements.especialidad.value});void ctx.listo('Material agregado.');}});
}
function editarMaterial(m,ctx){
 ctx.ventana.abrir({titulo:'Editar material',campos:[titulo(m.titulo),enlace(m.enlace),audiencia(m.audiencia)],
  guardar:async form=>{await servicio.guardarMaterial(m.id,{...leer(form),editar:true});void ctx.listo('Material guardado.');}});
}
async function quitarMaterial(m,ctx){
 if(!confirm(`¿Quitar ${m.titulo} de la biblioteca? El archivo original no se borra.`))return;
 const vigente=ctx.vigente();
 try{await servicio.quitarMaterial(m.id);if(vigente())await ctx.listo('Material quitado.');}catch(error){if(vigente())ctx.avisar(mensajeError(error));}
}
