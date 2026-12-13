// Sustituye a los botones «Actualizar»: la vista abierta se consulta de nuevo
// al recuperar la conexión o al regresar a la aplicación.
export function alVolver(recargar,minimo=30000){
 let ultima=Date.now();
 const intentar=()=>{ultima=Date.now();void recargar();};
 window.addEventListener('online',intentar);
 document.addEventListener('visibilitychange',()=>{
  if(document.visibilityState==='visible'&&navigator.onLine&&Date.now()-ultima>=minimo)intentar();
 });
}
export const hayDialogo=()=>Boolean(document.querySelector('dialog[open]'));
