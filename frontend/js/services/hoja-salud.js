import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc();
// Cada lectura queda registrada en el servidor. No se guarda copia en el dispositivo.
export const generarHoja=(ids,actividad)=>rpc('admin_hoja_salud',{p_usuarios:ids,p_actividad:actividad||null});
