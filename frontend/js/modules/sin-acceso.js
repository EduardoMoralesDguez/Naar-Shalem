// Pantalla de quien tiene sesión pero no puede usar el portal: qué pasa y a quién llamar.
import {crearNodo as node} from '../lib/dom.js';
import {icono} from '../lib/iconos.js';
import {telefonoLegible} from '../lib/campos.js';
import {directivaPublicada} from '../services/publica.js';
const TITULOS={bloqueada:'Tu cuenta está bloqueada',inactiva:'Tu perfil está desactivado',sin_perfil:'Tu cuenta no tiene un perfil del club',desconocida:'No puedes entrar con esta cuenta'};
export const impideEntrar=situacion=>situacion in TITULOS;
const panel=document.getElementById('sinAcceso');let revision=0;
export function ocultarSinAcceso(){revision++;panel.hidden=true;panel.replaceChildren();}
export function mostrarSinAcceso(situacion,{salir,reintentar}){
 const rev=++revision,marca=icono('candado'),titulo=node('h1',TITULOS[situacion]),contactos=node('ul'),acciones=node('div');
 marca.classList.add('sin-acceso-marca');titulo.tabIndex=-1;contactos.hidden=true;acciones.className='sin-acceso-acciones';
 const boton=(texto,clase,fn)=>{const b=node('button',texto);b.type='button';b.className=clase;b.onclick=async()=>{b.disabled=true;try{await fn();}finally{b.disabled=false;}};acciones.append(b);};
 boton('Volver a intentar','boton-volver',reintentar);boton('Cerrar sesión','boton-principal',salir);
 panel.replaceChildren(marca,titulo,node('p','Comunícate con la Directiva.'),contactos,acciones);panel.hidden=false;titulo.focus();
 // Los teléfonos son los mismos que ya están publicados en la portada.
 void directivaPublicada().then(lista=>{
  if(rev!==revision)return;
  for(const d of lista.filter(d=>d.telefono)){const li=node('li'),quien=node('div'),a=node('a',telefonoLegible(d.telefono));a.href='tel:'+d.telefono.replace(/[^+0-9]/g,'');quien.append(node('strong',d.nombre),node('small',d.cargo));li.append(quien,a);contactos.append(li);}
  contactos.hidden=!contactos.children.length;
 }).catch(()=>{});
}
