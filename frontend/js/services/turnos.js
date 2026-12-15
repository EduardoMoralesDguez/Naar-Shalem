import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(15000);
export const obtenerTurnos=async()=>rpc('turnos_listar');
export const obtenerTurnosAgenda=async(desde,hasta)=>rpc('turnos_agenda',{p_desde:desde,p_hasta:hasta});
export const obtenerMiTurno=async()=>rpc('mi_turno');
export const ordenarTurnos=async ids=>rpc('turnos_ordenar',{p_ids:ids});
export const intercambiarTurno=async(reunion,de,unidad,otra)=>rpc('turnos_intercambiar',{p_reunion:reunion,p_de:de,p_unidad:unidad,p_otra:otra});
