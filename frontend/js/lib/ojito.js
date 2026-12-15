// Botón para ver u ocultar una contraseña. El icono dice cómo está ahora: ojo abierto, se ve; tachado, oculta. Al enviar el formulario se vuelve a ocultar.
import {icono} from './iconos.js';
export function ponerOjito(input){
 const boton=document.createElement('button');boton.type='button';boton.className='ojito';
 const pintar=visible=>{input.type=visible?'text':'password';boton.replaceChildren(icono(visible?'ojo':'ojocerrado'));boton.setAttribute('aria-label',visible?'Ocultar contraseña':'Mostrar contraseña');};
 boton.onclick=()=>pintar(input.type==='password');
 input.form?.addEventListener('submit',()=>pintar(false));
 pintar(false);input.after(boton);
}
