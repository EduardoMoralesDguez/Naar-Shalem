import {crearNodo} from './dom.js';
import {icono} from './iconos.js';
// Imagen de una especialidad; sin archivo, o si no carga, muestra un icono.
function direccion(ruta){
 if(typeof ruta!=='string'||!ruta.trim())return null;
 try{const url=new URL(ruta,document.baseURI);return ['http:','https:','file:'].includes(url.protocol)?url.href:null;}catch{return null;}
}
export function crearInsignia(ruta){
 const caja=crearNodo('span');caja.className='insignia-imagen';caja.setAttribute('aria-hidden','true');
 const src=direccion(ruta),alterno=()=>{caja.classList.add('sin-imagen');caja.replaceChildren(icono('estrella'));};
 if(!src){alterno();return caja;}
 const img=crearNodo('img');img.alt='';img.width=img.height=80;img.decoding='async';img.loading='lazy';img.addEventListener('error',alterno,{once:true});img.src=src;caja.append(img);
 return caja;
}
export const fechaInsignia=valor=>new Date(valor+'T12:00:00').toLocaleDateString('es-MX',{day:'numeric',month:'short',year:'numeric'});
