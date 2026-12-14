import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc(15000);
export const obtenerClases=()=>rpc('clases_cuadernillo');
export const obtenerCuadernillo=clase=>rpc('cuadernillo_clase',{p_clase:clase});
export const obtenerCuadernilloPerfil=usuario=>rpc('cuadernillo_perfil',{p_usuario:usuario});
export const agregarRequisitos=(clase,seccion,requisitos)=>rpc('cuadernillo_agregar',{p_clase:clase,p_seccion:seccion,p_requisitos:requisitos});
export const editarRequisito=(id,version,seccion,texto)=>rpc('cuadernillo_editar',{p_id:id,p_version:version,p_seccion:seccion,p_texto:texto});
export const quitarRequisito=id=>rpc('cuadernillo_quitar',{p_id:id});
export const ordenarRequisitos=(clase,ids)=>rpc('cuadernillo_ordenar',{p_clase:clase,p_ids:ids});
export const obtenerTareas=clase=>rpc('clase_tareas',{p_clase:clase});
export const misTareas=()=>rpc('mis_tareas');
export const guardarTarea=(id,version,datos)=>rpc('clase_tarea_guardar',{p_id:id,p_version:version,p_datos:datos});
export const quitarTarea=id=>rpc('clase_tarea_quitar',{p_id:id});
export const enviarTarea=(id,enlace)=>rpc('clase_tarea_enviar',{p_id:id,p_enlace:enlace});
export const revisarTarea=(id,usuarios,estado,nota=null)=>rpc('clase_tarea_revisar',{p_id:id,p_usuarios:usuarios,p_estado:estado,p_nota:nota});
// marcar y quitar: listas de {requisito,usuario}, solo con lo que cambió.
export const guardarAvance=(clase,fecha,marcar,quitar)=>rpc('cuadernillo_avance',{p_clase:clase,p_fecha:fecha,p_marcar:marcar,p_quitar:quitar});
