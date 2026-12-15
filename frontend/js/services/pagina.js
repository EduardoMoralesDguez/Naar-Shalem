import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(15000);
export const leerDirectiva=()=>rpc('pagina_directiva');
export const leerCuentas=()=>rpc('pagina_cuentas');
export const leerEstado=()=>rpc('pagina_estado');
export const leerHistorial=(grupo,antes=null)=>rpc('pagina_historial',{p_grupo:grupo||null,p_antes:antes});
export const nombrar=(id,version)=>rpc('pagina_nombrar',{p_id:id,p_version:version});
export const quitarCargo=(id,version,rol)=>rpc('pagina_quitar_cargo',{p_id:id,p_version:version,p_rol:rol});
export const elegirRespaldo=id=>rpc('pagina_respaldo',{p_id:id});
export const cerrarSesiones=id=>rpc('pagina_cerrar_sesiones',{p_id:id});
export const bloquear=(id,si)=>rpc('pagina_bloquear',{p_id:id,p_bloquear:si});
// Versión instalada en este dispositivo: la informa el propio service worker.
export async function versionInstalada(){
 const worker=(await navigator.serviceWorker?.getRegistration())?.active;if(!worker)return null;
 return new Promise(listo=>{
  const canal=new MessageChannel(),t=setTimeout(()=>listo(null),3000);
  canal.port1.onmessage=e=>{clearTimeout(t);listo(e.data);};worker.postMessage({tipo:'VERSION'},[canal.port2]);
 });
}
