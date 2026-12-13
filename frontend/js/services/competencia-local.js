import * as remoto from './competencia.js';
import {localCuotas} from '../lib/cuotas-local.js';
import {enviarCuota,verificarCuenta} from './cuotas.js';
import {iniciarAsistenciasLocal,sincronizarAsistencias} from './asistencias-offline.js';
let cuenta=null,trabajando=null;
export function iniciarCompetenciaLocal(id){cuenta=id;}
export const pendientesPuntajes=async id=>id?((await localCuotas(id)).competencia?.cola||[]).length:0;
export async function estadoCompetenciaLocal(){if(!cuenta)return null;return localCuotas(cuenta);}
function vacio(){return {cola:[],panel:null,capturas:{},actualizado:null};}
function aplicarAsistencia(p,d){if(!p?.captura||p.captura.cerrada)return p;const a=d.asistencias?.paneles[p.captura.id];if(!a)return p;p.captura.version_reunion=a.version;for(const u of p.captura.integrantes){const fila=a.integrantes.find(x=>x.id_usuario===u.id_usuario);const g=a.grupos.find(g=>g.clave===(u.id_unidad||'sin-unidad'));if(fila&&(a.estado==='cerrada'||g?.revisada)){u.asistencia=fila.estado;u.cumplidos=u.asistencia==='asistencia'?u.cumplidos:[];for(const k of p.captura.criterios.filter(k=>k.fuente==='asistencia')){u.automaticos=u.automaticos.filter(id=>id!==k.id);if(u.asistencia==='asistencia'||u.asistencia==='justificado'&&p.captura.justificados)u.automaticos.push(k.id);}}}return p;}
// Los cobros del capitán guardados en el teléfono se muestran marcados mientras se envían.
const cobrosDe=(cola,reunion)=>new Set((cola||[]).filter(o=>o.accion==='capitan_cobrar'&&o.datos.reunion===reunion).flatMap(o=>o.datos.pagos.map(p=>p.id_usuario)));
function marcarCobros(p,cola){const ids=cobrosDe(cola,p.captura?.id);for(const c of p.finanzas?.cargos||[])c.por_enviar=ids.has(c.id_usuario);}
// Deja listas las reuniones cercanas para cobrar sin internet aunque no se hayan abierto.
export async function prepararReuniones(ids){for(const id of ids)try{if(cuenta&&navigator.onLine)await obtenerCompetenciaLocal(id,null,null,'puntaje');}catch{/* Se prepararán al abrirlas. */}}
export async function obtenerCompetenciaLocal(reunion=null,desde=null,hasta=null,seccion='todo'){
 if(!cuenta)return remoto.obtenerCompetencia(reunion,desde,hasta,seccion);
 const id=cuenta,d=await localCuotas(id);
 const clave=JSON.stringify([seccion,desde,hasta]);
 const pendientes=(d.competencia?.cola?.length||0)+(d.asistencias?.cola?.length||0)+(d.cola?.length||0);
 if(navigator.onLine&&!pendientes){
  const p=await remoto.obtenerCompetencia(reunion,desde,hasta,seccion);
  if(cuenta!==id)throw new Error('Cambió la cuenta.');
  let cambioLocal=false;
  await localCuotas(id,d=>{
   d.competencia ||= vacio();const c=d.competencia;
   // Una operación local puede haberse añadido mientras respondía la red.
   if((c.cola?.length||0)+(d.asistencias?.cola?.length||0)+(d.cola?.length||0)){cambioLocal=true;return;}
   if(c.panel&&c.panel.id_ciclo!==p.id_ciclo){c.capturas={};c.vistas={};}
   c.panel=p;c.vistas ||= {};
   // Las capturas tienen su propia copia; limita las consultas históricas cacheadas.
   if(!reunion){delete c.vistas[clave];c.vistas[clave]=p;for(const k of Object.keys(c.vistas).slice(0,-12))delete c.vistas[k];}
   if(reunion&&p.captura)c.capturas[reunion]=p;
   c.actualizado=Date.now();
  });
  if(cambioLocal)return obtenerCompetenciaLocal(reunion,desde,hasta,seccion);
  return p;
 }
 const p=structuredClone(reunion?d.competencia?.capturas[reunion]:(d.competencia?.vistas?.[clave]||(seccion==='todo'||seccion==='puntaje'?d.competencia?.panel:null)));
 if(!p)throw new Error(navigator.onLine?'Esta sección se abrirá cuando terminen de enviarse los registros guardados.':'Esta sección no está guardada en el dispositivo. Ábrela cuando tengas conexión.');
 if(p.api_version!==22||p.periodos_version!==26)throw new Error('Abre Competencia con conexión para renovar los datos.');
 if(reunion)marcarCobros(p,d.competencia?.cola);
 return d.competencia?.cola.some(o=>o.accion==='unidad_integrada'&&o.datos.reunion===reunion)?p:d.asistencias?.cola.some(o=>o.reunion===reunion)?aplicarAsistencia(p,d):p;
}
// El cobro siempre pasa por la cola: con señal sale enseguida y sin ella espera.
async function guardarCobro(id,datos){
 const duenio=cuenta;
 await localCuotas(duenio,d=>{d.competencia ||= vacio();const c=d.competencia;if(c.cola.some(o=>o.id===id))return;
  if(!c.capturas[datos.reunion])throw new Error('Abre esta reunión con conexión al menos una vez antes de cobrar.');
  const ya=cobrosDe(c.cola,datos.reunion);if(datos.pagos.some(p=>ya.has(p.id_usuario)))throw new Error('Uno de estos cobros ya está guardado en el teléfono.');
  c.cola.push({id,accion:'capitan_cobrar',datos,guardado:Date.now()});});
 if(navigator.onLine)try{await actualizarCompetenciaCompleta();}catch{/* El cobro ya está en el teléfono. */}
}
export async function guardarCompetenciaLocal(id,accion,datos){
 if(accion==='capitan_cobrar'&&cuenta)return guardarCobro(id,datos);
 if(!['captura','unidad_integrada'].includes(accion)){if(!navigator.onLine)throw new Error('Necesitas conexión para hacer este cambio.');const d=cuenta?await localCuotas(cuenta):null;if((d?.competencia?.cola.length||0)+(d?.cola.length||0)+(d?.asistencias?.cola.length||0))throw new Error('Aún hay registros por enviar en este dispositivo. Espera a que terminen.');return remoto.guardarCompetencia(id,accion,datos);}
 if(!cuenta)return remoto.guardarCompetencia(id,accion,datos);
 const cuentaGuardado=cuenta;
 const preparado=(await localCuotas(cuentaGuardado)).competencia?.capturas?.[datos.reunion];
 if(preparado?.periodos_version!==26||!preparado.periodo_captura||preparado.periodo_captura.cerrado||preparado.captura?.periodo_bloqueado)throw new Error('Esta reunión no tiene un periodo abierto.');
 await localCuotas(cuentaGuardado,d=>{d.competencia ||= vacio();const c=d.competencia;if(c.cola.some(o=>o.id===id))return;if(c.cola.some(o=>o.datos.reunion===datos.reunion&&(accion!=='unidad_integrada'||o.accion!=='unidad_integrada'||o.datos.unidad===datos.unidad||o.error||o.revisar)))throw new Error('Esta unidad tiene una captura por enviar. Espera a que termine.');c.cola.push({id,accion,datos,guardado:Date.now()});const p=c.capturas[datos.reunion];if(p?.captura){p.captura.version++;if(accion==='unidad_integrada'){p.captura.version_reunion++;p.captura.guardada=true;p.captura.unidades_guardadas=[...new Set([...(p.captura.unidades_guardadas||[]),datos.unidad])];for(const pago of datos.pagos){const u=p.finanzas?.integrantes.find(u=>u.id_usuario===pago.id_usuario);if(u)u.version++;}for(const u of p.captura.integrantes){const a=datos.asistencias.find(x=>x.id_usuario===u.id_usuario);if(a)u.asistencia=a.estado;}}for(const u of p.captura.integrantes)u.cumplidos=datos.integrantes.find(x=>x.id_usuario===u.id_usuario)?.cumplidos||u.cumplidos;p.captura.extras=accion==='unidad_integrada'?[...p.captura.extras.filter(e=>e.id_usuario?!datos.integrantes.some(u=>u.id_usuario===e.id_usuario):(e.id_unidad||'sin-unidad')!==datos.unidad),...datos.extras]:datos.extras;if(c.panel?.captura?.id===datos.reunion)c.panel=structuredClone(p);} });
 if(navigator.onLine)try{await actualizarCompetenciaCompleta();}catch{/* La captura ya está guardada localmente. */}
}
async function sincronizarCuotas(id){
 await verificarCuenta(id);const d=await localCuotas(id),bloqueados=new Set();for(const o of d.cola){if(cuenta!==id)throw new Error('Cambió la cuenta.');if(o.revisar){if(o.accion==='cerrar')break;bloqueados.add(o.datos.id_usuario);continue;}if(bloqueados.has(o.datos.id_usuario)){await localCuotas(id,d=>{const x=d.cola.find(x=>x.id===o.id);if(x){x.revisar=true;x.error='Un pago anterior de este integrante requiere revisión.';}});continue;}try{await enviarCuota(o);await localCuotas(id,d=>{d.cola=d.cola.filter(x=>x.id!==o.id);});}catch(e){const revisar=['40001','42501','22023','23505','22P02'].includes(e.code);await localCuotas(id,d=>{const x=d.cola.find(x=>x.id===o.id);if(x){x.revisar=revisar;x.error=e.message||'Pendiente de confirmar';}});bloqueados.add(o.datos.id_usuario);if(!revisar)throw e;if(o.accion==='cerrar')break;}}
 if(cuenta!==id)throw new Error('Cambió la cuenta.');
}
export async function actualizarCompetenciaCompleta(){
 if(trabajando?.cuenta===cuenta)return trabajando.promesa;if(!cuenta||!navigator.onLine)throw new Error('No hay conexión.');const id=cuenta;
 const tarea={cuenta:id};
 tarea.promesa=(async()=>{
 const inicial=await localCuotas(id);
 if(!(inicial.cola?.length||inicial.asistencias?.cola?.length||inicial.competencia?.cola?.length))return inicial;
 await verificarCuenta(id);iniciarAsistenciasLocal(id);
 if(inicial.asistencias?.cola?.length)await sincronizarAsistencias();
 if(cuenta!==id)throw new Error('Cambió la cuenta.');
 if(inicial.cola?.length)await sincronizarCuotas(id);
 const d=await localCuotas(id);for(const o of d.competencia?.cola||[]){if(cuenta!==id)throw new Error('Cambió la cuenta.');if(o.revisar)continue;if(d.asistencias?.cola.some(x=>x.reunion===o.datos.reunion)){continue;}
 try{await remoto.guardarCompetencia(o.id,o.accion,o.datos);await localCuotas(id,d=>{d.competencia.cola=d.competencia.cola.filter(x=>x.id!==o.id);});}catch(e){await localCuotas(id,d=>{const x=d.competencia.cola.find(x=>x.id===o.id);if(x){x.revisar=['40001','42501','22023','23505','22P02'].includes(e.code);x.error=e.message||'Sin confirmación';}});if(!['40001','42501','22023','23505','22P02'].includes(e.code))throw e;}}
 if(cuenta!==id)throw new Error('Cambió la cuenta.');
 return localCuotas(id);
 })();trabajando=tarea;try{return await tarea.promesa;}finally{if(trabajando===tarea)trabajando=null;}
}
export async function descartarPuntaje(idOp){await localCuotas(cuenta,d=>{d.competencia.cola=d.competencia.cola.filter(x=>x.id!==idOp);});}
