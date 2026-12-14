import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(15000);
// La biblioteca solo guarda enlaces; los archivos no pasan por Supabase.
export const obtenerMateriales=(especialidad=null)=>rpc('materiales_especialidades',{p_especialidad:especialidad});
export const guardarMaterial=(id,datos)=>rpc('admin_material',{p_id:id,p_datos:datos});
export const quitarMaterial=id=>rpc('admin_quitar_material',{p_id:id});
