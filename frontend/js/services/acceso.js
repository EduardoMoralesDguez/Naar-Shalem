import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(8000);
// activa, sin_clave, bloqueada, inactiva o sin_perfil. null: no se pudo saber y se sigue como siempre.
export const cuentaSituacion=async()=>{try{return await rpc('cuenta_situacion')||null;}catch{return null;}};
