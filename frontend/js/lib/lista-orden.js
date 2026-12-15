// Lista que se ordena arrastrando, como una playlist. Con ratón se toma de cualquier parte; con el dedo,
// del agarre, para que el resto siga desplazando la página. Con teclado, flechas sobre el agarre.
import {crearNodo as node} from './dom.js';
import {mensajeError} from './errores.js';
const AGARRE='<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><circle cx="9" cy="6" r="1.700"/><circle cx="15" cy="6" r="1.700"/><circle cx="9" cy="12" r="1.700"/><circle cx="15" cy="12" r="1.700"/><circle cx="9" cy="18" r="1.700"/><circle cx="15" cy="18" r="1.700"/></svg>';
const BORDE=90;
// elementos: [{id,nombre,detalle,accion}]; accion es un botón propio de la fila. guardar(ids) recibe el orden completo; si falla, la lista regresa a lo guardado.
export function crearListaOrden(elementos,guardar,alFallar){
 const caja=node('div'),lista=node('ol'),estado=node('p');caja.className='orden';lista.className='orden-lista';estado.className='orden-estado';estado.setAttribute('role','status');caja.append(lista,estado);
 const filas=()=>[...lista.children],ids=()=>filas().map(f=>f.dataset.id);
 const numerar=()=>filas().forEach((f,i)=>{f.querySelector('.orden-lugar').textContent=i+1;});
 for(const e of elementos){const fila=node('li'),lugar=node('span'),texto=node('span'),agarre=node('button');fila.dataset.id=e.id;fila.className='orden-fila';lugar.className='orden-lugar';texto.className='orden-texto';
  texto.append(node('strong',e.nombre),node('small',e.detalle));agarre.type='button';agarre.className='orden-agarre';agarre.innerHTML=AGARRE;agarre.setAttribute('aria-label','Mover a '+e.nombre);agarre.hidden=elementos.length<2;fila.append(lugar,texto,...(e.accion?[e.accion]:[]),agarre);lista.append(fila);}
 numerar();
 let guardado=ids(),enviando=false;
 const acomodar=orden=>{if(ids().join()===orden.join())return;for(const id of orden){const f=filas().find(f=>f.dataset.id===id);if(f)lista.append(f);}numerar();};
 // Un envío a la vez: si se vuelve a mover mientras tanto, al terminar se manda el último orden.
 async function enviar(){
  if(enviando||ids().join()===guardado.join())return;enviando=true;
  try{while(ids().join()!==guardado.join()){const orden=ids();estado.textContent='Guardando…';await guardar(orden);guardado=orden;}estado.textContent='Orden guardado.';}
  catch(error){soltar(false);acomodar(guardado);estado.textContent=mensajeError(error,'No se pudo guardar el orden. Inténtalo de nuevo.');alFallar?.(error);}
  finally{enviando=false;}
 }
 const deslizar=(f,desde)=>{if(matchMedia('(prefers-reduced-motion: reduce)').matches)return;const d=desde-f.offsetTop;if(d)f.animate([{transform:`translateY(${d}px)`},{transform:'none'}],{duration:160,easing:'ease-out'});};
 // Se mueve la vecina y no la fila tomada: así conserva el puntero y el foco.
 function pasar(fila,haciaAbajo){const vecina=haciaAbajo?fila.nextElementSibling:fila.previousElementSibling;if(!vecina)return false;const antes=vecina.offsetTop;if(haciaAbajo)fila.before(vecina);else fila.after(vecina);numerar();deslizar(vecina,antes);return true;}
 let toma=null;
 function colocar(){
  if(!toma)return;const {fila}=toma,y=toma.y+scrollY;
  for(;;){const arriba=y-toma.dentro-(lista.getBoundingClientRect().top+scrollY),centro=arriba+fila.offsetHeight/2,base=lista.offsetTop,sig=fila.nextElementSibling,ant=fila.previousElementSibling;
   if(sig&&centro>sig.offsetTop-base+sig.offsetHeight/2)pasar(fila,true);else if(ant&&centro<ant.offsetTop-base+ant.offsetHeight/2)pasar(fila,false);
   else{const tope=lista.offsetHeight-fila.offsetHeight;fila.style.transform=`translateY(${Math.max(-6,Math.min(tope+6,arriba))-(fila.offsetTop-base)}px)`;break;}}
 }
 function cuadro(){if(!toma)return;const paso=toma.y<BORDE?-8:toma.y>innerHeight-BORDE?8:0;if(paso&&toma.movida){scrollBy({top:paso,behavior:'instant'});colocar();}toma.cuadro=requestAnimationFrame(cuadro);}
 function soltar(conservar=true){if(!toma)return;const {fila,puntero,cuadro:c,inicio}=toma;toma=null;cancelAnimationFrame(c);fila.classList.remove('orden-tomada');fila.style.transform='';if(fila.hasPointerCapture(puntero))fila.releasePointerCapture(puntero);if(!conservar)acomodar(inicio);else void enviar();}
 lista.addEventListener('pointerdown',e=>{const fila=e.target.closest('.orden-fila');if(!fila||elementos.length<2||toma||e.button||e.target.closest('button,a')&&!e.target.closest('.orden-agarre')||e.pointerType!=='mouse'&&!e.target.closest('.orden-agarre'))return;
  if(e.pointerType==='mouse'&&!e.target.closest('.orden-agarre'))e.preventDefault();
  toma={fila,puntero:e.pointerId,y:e.clientY,desde:e.clientY,dentro:e.clientY-fila.getBoundingClientRect().top,inicio:ids(),movida:false};fila.setPointerCapture(e.pointerId);toma.cuadro=requestAnimationFrame(cuadro);});
 lista.addEventListener('pointermove',e=>{if(!toma||e.pointerId!==toma.puntero)return;toma.y=e.clientY;if(!toma.movida&&Math.abs(e.clientY-toma.desde)<4)return;toma.movida=true;toma.fila.classList.add('orden-tomada');colocar();});
 lista.addEventListener('pointerup',e=>{if(e.pointerId===toma?.puntero)soltar(toma.movida);});
 lista.addEventListener('pointercancel',e=>{if(e.pointerId===toma?.puntero)soltar(false);});
 lista.addEventListener('keydown',e=>{const fila=e.target.closest('.orden-agarre')&&e.target.closest('.orden-fila');
  if(e.key==='Escape'&&toma){e.preventDefault();soltar(false);return;}
  if(!fila||toma||!['ArrowUp','ArrowDown'].includes(e.key))return;e.preventDefault();if(pasar(fila,e.key==='ArrowDown')){fila.scrollIntoView({block:'nearest'});void enviar();}});
 return caja;
}
