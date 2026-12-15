// Permisos de la página. Solo deciden qué botones se ven: el servidor vuelve a comprobar cada operación.
import {crearRpc} from './rpc.js';
const rpc=crearRpc(15000);
// cargos: puede nombrar o quitar directivos y reabrir un año. Lo tiene toda la Directiva mientras no haya administrador.
export const permiso={administrador:false,cargos:true};
let espera=null;
export function olvidarPermiso(){espera=null;Object.assign(permiso,{administrador:false,cargos:true});}
export function leerPermiso(){
 if(!espera){
  const actual=espera=rpc('pagina_permiso').then(p=>{if(espera===actual)Object.assign(permiso,p);}).catch(()=>{if(espera===actual)espera=null;});
 }
 return espera;
}
