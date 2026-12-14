// Sección Especialidades: catálogo y detalle. Solo Directiva edita, otorga y quita.
import {crearNodo as node} from '../lib/dom.js';
import {vacio} from '../lib/vacio.js';
import {mensajeError} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import {rutaFoto} from '../lib/foto-estatica.js';
import {crearInsignia,fechaInsignia} from '../lib/insignia.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {nuevoId} from '../services/fotos.js';
import {obtenerUsuarios} from '../services/catalogo.js';
import {pintarBiblioteca,listaMateriales,agregarMaterial} from './especialidades-biblioteca.js';
import {obtenerMateriales} from '../services/biblioteca.js';
import {pintarCursos,editarCurso} from './especialidades-cursos.js';
import * as servicio from '../services/especialidades.js';
const CATEGORIAS=['Actividades misioneras','Actividades recreativas','Artes y manualidades','Ciencia y salud','Habilidades domésticas','Naturaleza','Oficios'];
const ACCIONES={crear:'Creada',editar:'Editada',desactivar:'Desactivada',reactivar:'Reactivada',otorgar:'Otorgada a',quitar:'Retirada a',curso_abrir:'Curso abierto',curso_confirmar:'Curso terminado',curso_cancelar:'Curso cancelado',material_agregar:'Material agregado:',material_quitar:'Material quitado:'};
const PESTANAS=[['','Catálogo'],['cursos','Cursos'],['biblioteca','Biblioteca']];
const SIN_FILTRO={texto:'',categoria:'',mostrar:''};
const vista=node('section');vista.id='vistaEspecialidades';vista.className='vista';vista.hidden=true;
const cabecera=node('header'),titulo=node('h1','Especialidades'),nueva=node('button','Nueva especialidad'),aviso=node('p'),cuerpo=node('div'),pestanas=node('nav');
cabecera.className='vista-cabecera';nueva.type='button';nueva.id='esNueva';nueva.className='boton-principal';
aviso.className='aviso';aviso.id='esAviso';aviso.setAttribute('role','status');cuerpo.id='esCuerpo';cabecera.append(titulo,nueva);
pestanas.className='pestanas';pestanas.setAttribute('aria-label','Especialidades');
vista.append(cabecera,pestanas,aviso,cuerpo);document.getElementById('aplicacion').append(vista);
const ventana=crearVentana(vista,'esDialogo');
let perfil=null,seccion=null,catalogo=[],revision=0,filtros={...SIN_FILTRO};
const enDetalle=()=>Boolean(seccion)&&!PESTANAS.some(([id])=>id===seccion);
const admin=()=>perfil?.rol==='directiva';
const hoy=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());
const boton=(texto,alPulsar,clase='boton-volver')=>{const b=node('button',texto);b.type='button';b.className=clase;b.onclick=alPulsar;return b;};
const conClase=(tag,texto,clase)=>{const e=node(tag,texto);e.className=clase;return e;};

export const puedeSalirEspecialidades=()=>ventana.puedeSalir();
export function reiniciarEspecialidadesClub(){revision++;perfil=null;seccion=null;catalogo=[];ventana.cerrar();cuerpo.replaceChildren();aviso.textContent='';}

// Devuelve false si la pantalla se abandonó mientras respondía la red.
async function cargar(silencioso=false){
 const rev=++revision;if(!silencioso)cuerpo.replaceChildren(conClase('p','Cargando…','cargando'));
 try{
  const [lista,datos]=await Promise.all([servicio.obtenerCatalogoEspecialidades(),seccion==='cursos'?servicio.obtenerCursos():seccion==='biblioteca'?obtenerMateriales():seccion?Promise.all([servicio.obtenerDetalleEspecialidad(seccion),obtenerMateriales(seccion)]).then(([d,materiales])=>({...d,materiales})):null]);
  if(rev!==revision)return false;
  catalogo=lista;if(seccion==='cursos')cuerpo.replaceChildren(...pintarCursos(datos,contexto()));else if(seccion==='biblioteca')cuerpo.replaceChildren(...pintarBiblioteca(datos,contexto()));else if(seccion)pintarDetalle(datos);else pintarCatalogo();return true;
 }catch(error){
  if(rev!==revision)return false;
  if(silencioso)aviso.textContent=mensajeError(error);
  else cuerpo.replaceChildren(vacio('sinconexion','No se cargaron las especialidades',mensajeError(error),{texto:'Reintentar',alPulsar:()=>void cargar()}));
  return false;
 }
}
alVolver(()=>{if(perfil&&!vista.hidden&&!hayDialogo())void cargar(true);});
export async function abrirEspecialidades(p,id=null){if(!id)filtros={...SIN_FILTRO};perfil=p;seccion=id;
 pestanas.hidden=enDetalle();pestanas.replaceChildren(...PESTANAS.map(([id,nombre])=>{const a=node('a',nombre);a.href='#especialidades'+(id&&'/'+id);if(id===(seccion||''))a.setAttribute('aria-current','page');return a;}));
 nueva.hidden=!admin()||enDetalle();nueva.textContent=({cursos:'Abrir curso',biblioteca:'Agregar material'})[seccion]||'Nueva especialidad';await cargar();}
// Lo que necesitan las pestañas para abrir ventanas y renovar la pantalla.
const contexto=()=>({admin:admin(),ventana,catalogo,hoy,listo,recargar:()=>cargar(true),avisar:texto=>{aviso.textContent=texto;},vigente:()=>{const rev=revision;return ()=>rev===revision;}});

function pintarCatalogo(){
 if(!catalogo.length){cuerpo.replaceChildren(vacio('estrella','Aún no hay especialidades',admin()?'Agrega las que imparte el club.':'La Directiva las agregará.',admin()?{texto:'Agregar especialidad',alPulsar:()=>editar()}:null));return;}
 const barra=conClase('div','','barra-seccion filtros');
 const lb=campo('texto','Buscar',{tipo:'search',valor:filtros.texto,placeholder:'Nombre de la especialidad'});lb.className='crece';
 const categorias=[...new Set(catalogo.map(e=>e.categoria).filter(Boolean))].sort((a,b)=>a.localeCompare(b,'es'));
 const lc=campo('categoria','Categoría',{valor:filtros.categoria,opciones:[['','Todas'],...categorias.map(c=>[c,c])]});lc.hidden=!categorias.length;
 const lm=campo('mostrar','Mostrar',{valor:filtros.mostrar,opciones:[['',admin()?'Activas':'Todas'],['mias','Las que tengo'],...(admin()?[['inactivas','Desactivadas']]:[])]});
 barra.append(lb,lc,lm);const lista=conClase('ul','','es-grid');lista.id='esLista';
 const pintar=()=>{
  const t=filtros.texto.trim().toLocaleLowerCase('es');
  const visibles=catalogo.filter(e=>e.nombre.toLocaleLowerCase('es').includes(t)&&(!filtros.categoria||e.categoria===filtros.categoria)&&(filtros.mostrar==='mias'?e.mia:filtros.mostrar==='inactivas'?!e.es_activa:e.es_activa||e.mia));
  lista.replaceChildren(...visibles.map(tarjeta));
  if(!visibles.length){const li=conClase('li','','es-vacio');li.append(filtros.mostrar==='mias'&&!t&&!filtros.categoria?vacio('estrella','Aún no tienes especialidades','Aparecerán aquí cuando las completes.'):vacio('buscar','Sin resultados','Prueba con otro nombre o filtro.'));lista.append(li);}
 };
 barra.oninput=e=>{filtros[e.target.name]=e.target.value;pintar();};
 pintar();cuerpo.replaceChildren(barra,lista);
}
function tarjeta(e){
 const li=node('li'),a=conClase('a','','es-tarjeta'),texto=conClase('span','','es-texto');a.href='#especialidades/'+e.id;
 texto.append(node('strong',e.nombre),node('small',e.categoria||'Sin categoría'));a.append(crearInsignia(e.url_imagen),texto);
 const nota=!e.es_activa?'Desactivada':e.mia?'La tienes':'';
 if(nota)a.append(conClase('span',nota,'insignia'+(e.mia&&e.es_activa?' es-mia':'')));
 li.append(a);return li;
}

function pintarDetalle(detalle){
 const e=catalogo.find(x=>x.id===seccion),volver=conClase('a','← Especialidades','boton-volver');volver.href='#especialidades';
 if(!e){cuerpo.replaceChildren(volver,vacio('estrella','Esta especialidad no está disponible'));return;}
 const panel=conClase('section','','org-panel org-perfil-cabecera es-cabecera'),identidad=conClase('div','','org-perfil-identidad'),h=node('h2',e.nombre),acciones=conClase('div','','org-perfil-acciones');
 h.id='esTitulo';identidad.append(h,node('p',[e.categoria,e.es_activa?'':'Desactivada'].filter(Boolean).join(' · ')));
 if(e.mia)identidad.append(conClase('span','La tienes desde el '+fechaInsignia(e.mia),'insignia es-mia'));
 if(admin()){
  if(e.es_activa){const b=boton('Otorgar',()=>void otorgar(e,detalle),'boton-principal');b.id='esOtorgar';acciones.append(b);}
  acciones.append(boton('Editar',()=>editar(e)),boton(e.es_activa?'Desactivar':'Reactivar',()=>void cambiarEstado(e)));
 }
 panel.append(crearInsignia(e.url_imagen),identidad,acciones);
 const quienes=conClase('section','','org-panel');quienes.append(node('h3','Quiénes la tienen'));
 if(detalle.integrantes.length){
  const ul=conClase('ul','','es-integrantes');ul.id='esIntegrantes';
  for(const u of detalle.integrantes){
   const li=node('li'),a=node('a',u.nombre),t=node('span');a.href='#perfil/'+u.id_usuario;
   t.append(a,node('small',fechaInsignia(u.fecha)+(u.instructor?` · Instructor: ${u.instructor}`:'')));li.append(t);
   if(admin()){const b=boton('Quitar',()=>quitar(e,u));b.setAttribute('aria-label','Quitar a '+u.nombre);li.append(b);}
   ul.append(li);
  }
  quienes.append(ul);
 }else quienes.append(vacio('personas','Nadie la tiene aún'));
 const partes=[volver,panel];
 if(admin()||detalle.materiales.length){
  const s=conClase('section','','org-panel es-grupo'),cabeza=conClase('div','','barra-seccion');s.id='esMateriales';cabeza.append(node('h3','Materiales'));
  if(admin())cabeza.append(boton('Agregar material',()=>agregarMaterial(contexto(),e)));
  s.append(cabeza,detalle.materiales.length?listaMateriales(detalle.materiales,contexto()):conClase('p','Aún no hay materiales.','texto-suave'));partes.push(s);
 }
 partes.push(quienes);
 if(admin()&&detalle.historial.length){
  const d=conClase('details','','org-panel es-historial'),ul=node('ul');d.append(node('summary','Historial de cambios'));
  for(const m of detalle.historial){const li=node('li');
   li.append(node('strong',[ACCIONES[m.accion]||m.accion,m.datos.integrante||m.datos.material].filter(Boolean).join(' ')),
    node('small',[new Date(m.fecha).toLocaleString('es-MX',{dateStyle:'medium',timeStyle:'short',timeZone:'America/Mexico_City'}),m.autor,m.datos.motivo&&'Motivo: '+m.datos.motivo].filter(Boolean).join(' · ')));ul.append(li);}
  d.append(ul);partes.push(d);
 }
 cuerpo.replaceChildren(...partes);
}

async function listo(texto){const propio=perfil;if(await cargar(true)&&perfil===propio)aviso.textContent=texto;}
function editar(e=null){
 const id=e?.id||nuevoId(),categoria=campo('categoria','Categoría (opcional)',{valor:e?.categoria,maxlength:60,list:'esCategorias'}),lista=node('datalist');lista.id='esCategorias';
 lista.append(...[...new Set([...CATEGORIAS,...catalogo.map(x=>x.categoria).filter(Boolean)])].map(c=>new Option(c,c)));categoria.append(lista);
 const imagen=campo('imagen','Imagen (opcional)',{valor:e?.url_imagen,maxlength:200,placeholder:'nudos.png'});imagen.append(conClase('small','Nombre del archivo guardado en img/especialidades. Sin imagen se muestra una estrella.','texto-suave'));
 ventana.abrir({titulo:e?'Editar especialidad':'Nueva especialidad',campos:[campo('nombre','Nombre',{valor:e?.nombre,required:true,minlength:2,maxlength:100}),categoria,imagen],alConflicto:()=>cargar(true),
  guardar:async form=>{
   const f=form.elements,texto=f.imagen.value.trim();
   // Una imagen anterior se conserva tal cual si no se toca.
   const url=texto&&texto===e?.url_imagen?texto:rutaFoto(texto,'especialidades');
   await servicio.guardarEspecialidad(id,e?.version??null,{nombre:f.nombre.value,categoria:f.categoria.value,url_imagen:url,es_activa:e?.es_activa??true});void listo('Especialidad guardada.');
  }});
}
nueva.onclick=()=>{if(seccion==='cursos')void editarCurso(contexto());else if(seccion==='biblioteca')agregarMaterial(contexto());else editar();};
async function cambiarEstado(e){
 if(!confirm(e.es_activa?`¿Desactivar ${e.nombre}? Quienes ya la tienen la conservan.`:`¿Reactivar ${e.nombre}?`))return;
 const propio=perfil;
 try{await servicio.guardarEspecialidad(e.id,e.version,{nombre:e.nombre,categoria:e.categoria,url_imagen:e.url_imagen,es_activa:!e.es_activa});if(perfil===propio)await listo(e.es_activa?'Especialidad desactivada.':'Especialidad reactivada.');}
 catch(error){if(perfil!==propio)return;await cargar(true);aviso.textContent=mensajeError(error);}
}
async function otorgar(e,detalle){
 const rev=revision;let usuarios;
 try{usuarios=(await obtenerUsuarios()).filter(u=>u.es_activo);}catch(error){if(rev===revision)aviso.textContent=mensajeError(error);return;}
 if(rev!==revision)return;
 let enviar=null;const bloqueados=new Map(detalle.integrantes.map(u=>[u.id_usuario,'Ya la tiene']));
 const selector=elegirIntegrantes(usuarios,{bloqueados,alCambiar:n=>{if(enviar)enviar.textContent=n?`Otorgar a ${n}`:'Otorgar';}});
 const instructor=campo('instructor','Quién la impartió (opcional)',{maxlength:150,list:'esInstructores'}),lista=node('datalist');lista.id='esInstructores';
 lista.append(...usuarios.filter(u=>u.es_directiva||['directiva','consejero'].includes(u.rol)).map(u=>new Option(`${u.nombres} ${u.apellido}`)));instructor.append(lista);
 ({enviar}=ventana.abrir({titulo:'Otorgar '+e.nombre,accion:'Otorgar',campos:[campo('fecha','Fecha en que la completaron',{tipo:'date',valor:hoy(),max:hoy(),required:true}),instructor,selector.caja],alConflicto:()=>cargar(true),
  guardar:async form=>{
   const ids=selector.elegidos();if(!ids.length)throw new Error('Elige al menos un integrante.');
   const r=await servicio.otorgarEspecialidad(e.id,ids,form.elements.fecha.value,form.elements.instructor.value);
   void listo((r.otorgadas===1?'Insignia otorgada a 1 integrante.':`Insignia otorgada a ${r.otorgadas} integrantes.`)+(r.ya_tenian?` ${r.ya_tenian} ya la ${r.ya_tenian===1?'tenía':'tenían'}.`:''));
  }}));
}
function quitar(e,u){
 ventana.abrir({titulo:`Quitar ${e.nombre} a ${u.nombre}`,accion:'Quitar insignia',campos:[campo('motivo','Motivo',{tipo:'textarea',required:true,minlength:3,maxlength:300})],
  guardar:async form=>{await servicio.quitarEspecialidad(e.id,u.id_usuario,form.elements.motivo.value);void listo('Insignia retirada.');}});
}
