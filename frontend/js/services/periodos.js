import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(20000);
export const previsualizarPeriodo=(id=null)=>rpc('periodo_previsualizar',{p_periodo:id});
export const obtenerNotificacionesResultados=()=>rpc('resultados_notificaciones',{});
export const marcarResultado=(id,tipo)=>rpc('resultados_marcar',{p_publicacion:id,p_tipo:tipo});
export const obtenerResultadoPublicado=id=>rpc('resultados_detalle',{p_publicacion:id});
export const obtenerPeriodosCiclo=(id=null)=>rpc('periodos_ciclo',{p_ciclo:id});
export const consultarPeriodoArchivado=id=>rpc('periodos_resultado',{p_periodo:id});
