import {crearNodo as node} from './dom.js';
import {mensajeError,esConflicto} from './errores.js';
// Ventana con formulario: evita envíos dobles y avisa antes de perder lo escrito.
export function crearVentana(contenedor,id){
 const dialogo=node('dialog');dialogo.id=id;dialogo.setAttribute('aria-labelledby',id+'Titulo');contenedor.append(dialogo);
 let sucio=false,ocupado=false;
 const cerrar=()=>{sucio=ocupado=false;if(dialogo.open)dialogo.close();dialogo.replaceChildren();};
 const puedeCerrar=()=>!ocupado&&(!sucio||confirm('¿Descartar los cambios?'));
 dialogo.addEventListener('cancel',e=>{e.preventDefault();if(puedeCerrar())cerrar();});
 return {
  cerrar,
  puedeSalir:()=>{if(!dialogo.open)return true;if(!puedeCerrar())return false;cerrar();return true;},
  // guardar() lanza un Error para seguir en la ventana; alConflicto renueva lo que está detrás.
  abrir({titulo,campos,accion='Guardar',salir='Cancelar',peligro=false,espera='Guardando…',guardar,alConflicto}){
   sucio=ocupado=false;
   const form=node('form'),h=node('h2',titulo),error=node('p'),acciones=node('div'),cancelar=node('button',salir),enviar=node('button',accion);
   h.id=id+'Titulo';h.tabIndex=-1;error.setAttribute('role','alert');acciones.className='acciones';cancelar.type='button';cancelar.className='boton-volver';enviar.className=peligro?'boton-peligro':'boton-principal';
   cancelar.onclick=()=>{if(puedeCerrar())cerrar();};
   const bloque=node('fieldset');bloque.className='ventana-campos';bloque.append(...campos);acciones.append(cancelar,enviar);form.append(h,bloque,error,acciones);
   form.oninput=()=>{sucio=true;error.textContent='';};
   form.onsubmit=async e=>{e.preventDefault();if(ocupado)return;
    const rotulo=enviar.textContent;ocupado=true;error.textContent='';enviar.textContent=espera;bloque.disabled=cancelar.disabled=enviar.disabled=true;
    try{await guardar(form);if(form.isConnected)cerrar();}
    catch(fallo){if(!form.isConnected)return;ocupado=false;enviar.textContent=rotulo;bloque.disabled=cancelar.disabled=enviar.disabled=false;
     error.textContent=esConflicto(fallo)?'Alguien más cambió estos datos. Cierra esta ventana y vuelve a abrirla para ver lo más reciente.':mensajeError(fallo);
     if(esConflicto(fallo))void alConflicto?.();}
   };
   dialogo.replaceChildren(form);dialogo.showModal();(bloque.querySelector('input:not([type=hidden]),select,textarea')||h).focus();
   return {form,enviar};
  },
 };
}
export function campo(nombre,titulo,{valor='',tipo='text',opciones=null,...atributos}={}){
 const etiqueta=node('label',titulo),e=node(opciones?'select':tipo==='textarea'?'textarea':'input');e.name=nombre;
 if(opciones)for(const [id,texto] of opciones){const o=node('option',texto);o.value=id;e.append(o);}else if(tipo!=='textarea')e.type=tipo;
 for(const [k,v] of Object.entries(atributos))if(v!=null&&v!==false)e.setAttribute(k,v===true?'':v);
 e.value=valor??'';etiqueta.append(e);return etiqueta;
}
