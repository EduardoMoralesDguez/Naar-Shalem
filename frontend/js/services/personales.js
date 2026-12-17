import {crearRpc} from '../lib/rpc.js';
import {obtenerSupabase} from '../lib/supabase.js';
const rpc=crearRpc();
export const leerPersonales=id=>rpc('perfil_personales',{p_usuario:id});
export const guardarPersonales=(id,datos)=>rpc('admin_personales',{p_usuario:id,p_datos:datos});
export const guardarSalud=(id,version,datos)=>rpc('admin_salud',{p_usuario:id,p_version:version,p_datos:datos});
export const fichasPendientes=()=>rpc('admin_fichas_pendientes');
export const sinNacimiento=()=>rpc('admin_sin_nacimiento');
export const decidirCuenta=(id,aprobar)=>rpc('admin_decidir_cuenta',{p_usuario:id,p_aprobar:aprobar});
export async function invitarCuenta(id){
 const {data,error}=await obtenerSupabase().functions.invoke('invitar-integrante',{body:{id_usuario:id}});
 // Sin respuesta: no hay red o la función no está instalada en Supabase.
 if(error?.name==='FunctionsFetchError'&&navigator.onLine){console.error(error);throw new Error('No se envió la invitación: el servicio de correos no responde. La cuenta sigue aprobada; inténtalo más tarde.');}
 if(error){let detalle;try{detalle=await error.context?.json();}catch{}throw new Error(detalle?.error||error.message);}
 if(data?.error)throw new Error(data.error);
 return data;
}
