// Pausa el formulario tras varios intentos fallidos en este dispositivo.
// Es una ayuda: el límite que no se puede saltar lo aplica Supabase.
const CLAVE='naar-intentos',LIBRES=5,PRIMERA=30,MAXIMA=300,OLVIDO=15*60*1000;
function leer(){try{const d=JSON.parse(localStorage.getItem(CLAVE));if(d&&Date.now()-d.ultimo<OLVIDO&&d.ultimo<=Date.now())return d;}catch{/* Sin almacenamiento no hay pausa local. */}return {fallos:0,hasta:0,ultimo:0};}
function guardar(d){try{localStorage.setItem(CLAVE,JSON.stringify(d));}catch{/* Igual que arriba. */}}
export const segundosDeEspera=()=>Math.min(MAXIMA,Math.max(0,Math.ceil((leer().hasta-Date.now())/1000)));
export function registrarFallo(){
 const ahora=Date.now(),fallos=leer().fallos+1,espera=fallos<LIBRES?0:Math.min(MAXIMA,PRIMERA*2**(fallos-LIBRES));
 guardar({fallos,ultimo:ahora,hasta:espera?ahora+espera*1000:0});
}
// Supabase ya está rechazando: insistir solo alarga el bloqueo.
export function registrarBloqueo(){const ahora=Date.now();guardar({fallos:Math.max(LIBRES,leer().fallos),ultimo:ahora,hasta:ahora+60000});}
export function olvidarIntentos(){try{localStorage.removeItem(CLAVE);}catch{/* Nada que borrar. */}}
