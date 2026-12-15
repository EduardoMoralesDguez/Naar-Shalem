import {obtenerSupabase} from '../lib/supabase.js';
import {crearRpc} from '../lib/rpc.js';
import {consultarTodasLasFilas} from '../lib/consultas.js';
const rpc=crearRpc();
export const directivaPublicada=async()=>resolverFotos(await rpc('directiva_publicada'));
export const directivaEditable=async()=>resolverFotos(await rpc('admin_directiva_publica'));
export const ordenarDirectiva=ids=>rpc('admin_ordenar_directiva',{p_ids:ids});
export const publicarDirectivo=d=>rpc('admin_contacto_directiva',d);
export const resolverSolicitud=d=>rpc('admin_resolver_solicitud',d);
export async function enviarSolicitud(datos){const {error}=await obtenerSupabase().from('solicitudes_ingreso').insert(datos);if(error)throw error;}
export const listarSolicitudes=estado=>consultarTodasLasFilas(()=>{let q=obtenerSupabase().from('solicitudes_ingreso').select('*').order('creado_en',{ascending:false}).order('id');return estado?q.eq('estado',estado):q;});
export function fotoPublica(d){const url=d.url_foto;return url&&(/^(https:\/\/|img\/)/.test(url))?url:null;}
async function resolverFotos(lista){
 const paths=[...new Set(lista.map(d=>d.foto_path).filter(Boolean))];
 if(!paths.length)return lista;
 try{const {data,error}=await obtenerSupabase().storage.from('integrantes-fotos').createSignedUrls(paths,900);if(error)throw error;
 const urls=new Map((data||[]).filter(f=>f.signedUrl).map(f=>[f.path,f.signedUrl]));
 return lista.map(d=>({...d,url_foto:d.foto_path?urls.get(d.foto_path)||null:d.url_foto}));
 }catch{return lista.map(d=>({...d,url_foto:d.foto_path?null:d.url_foto}));}
}


export const aceptarSolicitud=d=>rpc('admin_aceptar_solicitud',d);
export const perfilesSolicitud=d=>rpc('admin_perfiles_solicitud',d);
export const ligarSolicitud=d=>rpc('admin_ligar_solicitud',d);
