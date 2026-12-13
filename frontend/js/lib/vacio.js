import {crearNodo} from './dom.js';
import {icono} from './iconos.js';
// Pantalla sin información: dice qué falta y, si la cuenta puede resolverlo, cómo empezar.
// accion: {texto, href} o {texto, alPulsar}.
export function vacio(nombreIcono,titulo,texto='',accion=null){
 const caja=crearNodo('div');caja.className='vacio';caja.append(icono(nombreIcono),crearNodo('h3',titulo));
 if(texto)caja.append(crearNodo('p',texto));
 if(accion){
  const control=crearNodo(accion.href?'a':'button',accion.texto);control.className='boton-principal';
  if(accion.href)control.href=accion.href;else{control.type='button';control.onclick=accion.alPulsar;}
  caja.append(control);
 }
 return caja;
}
