import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(15000);
export const obtenerAvisos=async()=>rpc('avisos_panel');
export const marcarAvisosLeidos=async ids=>rpc('avisos_leer',{p_ids:ids});
export const elegirAvisos=async apagados=>rpc('avisos_elegir',{p_apagados:apagados});
export const registrarCelular=async({direccion,p256dh,auth})=>rpc('avisos_activar',{p_direccion:direccion,p_p256dh:p256dh,p_auth:auth});
export const quitarCelular=async direccion=>rpc('avisos_desactivar',{p_direccion:direccion});
