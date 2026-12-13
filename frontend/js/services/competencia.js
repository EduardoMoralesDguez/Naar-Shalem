import {crearRpc} from '../lib/rpc.js';
const rpc = crearRpc(20000);
export async function obtenerCompetencia(reunion=null,desde=null,hasta=null,seccion='todo'){
 try {
  const p=await rpc('competencia_vista',{p_reunion:reunion,p_desde:desde,p_hasta:hasta,p_seccion:seccion});
  if(p?.api_version!==22||p?.vista_version!==25||p?.periodos_version!==26)throw new Error('Aplica la migración 026_periodos_inscripciones.sql en Supabase.');
  return p;
 }catch(error){
  if(error.code==='PGRST202')throw new Error('Falta actualizar Supabase: aplica 025_lecturas_por_vista.sql después de 024.');
  throw error;
 }
}
// Meses, cambios y bajas de periodos se administran aparte de las capturas.
export const guardarCompetencia=(id,accion,datos)=>rpc(/^periodo_(meses|editar|eliminar)$/.test(accion)?'periodo_administrar':'reunion_integrada_guardar',{p_operacion:id,p_accion:accion,p_datos:datos});

export const obtenerPuntajePerfil=usuario=>rpc('competencia_perfil',{p_usuario:usuario});
export const obtenerPublicacion=()=>rpc('competencia_publicacion',{});
export const obtenerPuntajeUnidad=unidad=>rpc('competencia_unidad',{p_unidad:unidad});
