import {fileURLToPath} from 'node:url';
import {temporary,chromium} from './lib/browser.mjs';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import WebSocket from 'ws';
import assert from 'node:assert/strict';
const root=fileURLToPath(new URL('../frontend/',import.meta.url));
const output=temporary('naar-portada-ui-');
const setup=`
window.fixture={actor:null,listener:null,progress:[],saves:0,
 users:[{id_usuario:'d0000000-0000-4000-8000-000000000004',nombres:'Ezequiel Eduardo',apellido:'Morales Dominguez',rol:'directiva',unidad:'Jaspe',clase:null,es_activo:true,version_perfil:1},
{id_usuario:'d0000000-0000-4000-8000-000000000003',nombres:'Ana',apellido:'Pérez',rol:'conquistador',unidad:'Diamante',clase:'Compañero',es_activo:true,version_perfil:1}]};
window.fixture.emit=function(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}})};
window.fixture.storage=new Map();
`;
const lib=`export function obtenerSupabase(){return {rpc:async n=>{if(window.fixture.fallaActivacion){window.fixture.fallaActivacion=false;return {error:{message:'Failed to fetch'}};}sessionStorage.setItem('rpcActivacion',n);return {};},auth:{async resetPasswordForEmail(correo,opciones){window.fixture.recuperacion={correo,...opciones};return {error:window.fixture.errorRecuperacion||null};},async updateUser(d){sessionStorage.setItem('claveActualizada',String(d.password.length));sessionStorage.setItem('cambiosClave',String(Number(sessionStorage.getItem('cambiosClave')||0)+1));return {};},onAuthStateChange(cb){window.fixture.listener=cb;cb('INITIAL_SESSION',null)},async getSession(){return {data:{session:{access_token:'token-'+window.fixture.actor,user:{id:'auth-'+window.fixture.actor}}}}}},storage:{from(){return {
async upload(path,blob){window.fixture.storage.set(path,URL.createObjectURL(blob));return {error:null}},
async createSignedUrls(paths){return {data:paths.map(path=>({path,signedUrl:window.fixture.storage.get(path)}))}},
async remove(paths){for(const p of paths)if(!window.fixture.users.some(u=>u.foto_path===p))window.fixture.storage.delete(p);return {error:null}}
}}}}}`;
const auth=`export async function iniciarSesion(){const e=window.fixture.errorLogin;if(e){window.fixture.errorLogin=null;throw e;}window.fixture.emit(0)}
export async function cerrarSesion(){window.fixture.actor=null;window.fixture.listener('SIGNED_OUT',null)}
export async function obtenerMiPerfil(){return {...window.fixture.users[window.fixture.actor]}}`;
const catalogo=`export function invalidarCatalogo(){}
import {firmarFotos} from './fotos.js';
export async function obtenerUsuarios(){const f=window.fixture;return firmarFotos(f.users.filter(u=>f.actor===0||u.es_activo).map(u=>({...u,color_clase:'#13854a',es_directiva:u.rol==='directiva',rol:f.actor===0||u===f.users[f.actor]?u.rol:null})));}
export async function obtenerProgreso(id,cobraCuotas){window.fixture.progress.push({id,cobraCuotas});return {asistencia:{porcentaje:50,asistencias:2,justificados:0,total_registros:4},cuotas:{porcentaje:50,semanas_pagadas:2,semanas_registradas:4,total_pagado:20}};}
export async function obtenerEspecialidades(){return []}`;
const admin=`export async function obtenerOpcionesIntegrante(){return {unidades:[{id_unidad:'u',nombre:'Jaspe'}],clases:[{id_clase:'c',nombre:'Amigo'}],ciclos:[{anio:2026}]}}
export async function obtenerIntegranteEditable(id){return {...window.fixture.users.find(u=>u.id_usuario===id)}}
export async function guardarIntegrante(u){window.fixture.saves++;const i=window.fixture.users.findIndex(x=>x.id_usuario===u.id_usuario);const val={...u,es_activo:true,version_perfil:(u.version_perfil||0)+1};if(i>=0)window.fixture.users[i]=val;else window.fixture.users.push(val);return u.id_usuario}
export async function cambiarEstado(u,a){const t=window.fixture.users.find(x=>x.id_usuario===u.id_usuario);t.es_activo=a;t.version_perfil++}`;
const attendance=`
const f=window.fixture;
f.users[0].unidad=null;
f.users.push({id_usuario:'d0000000-0000-4000-8000-000000000002',nombres:'Daniel',apellido:'Torres',rol:'capitan',unidad:'Jaspe',es_activo:true},
{id_usuario:'d0000000-0000-4000-8000-000000000001',nombres:'Laura',apellido:'Mendoza',rol:'consejero',unidad:'Jaspe',es_activo:true},{id_usuario:'d0000000-0000-4000-8000-000000000005',nombres:'Otro',apellido:'Integrante',rol:'conquistador',unidad:null,es_activo:true});
const parts=new Intl.DateTimeFormat('en',{timeZone:'America/Mexico_City',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(new Date());const today=['year','month','day'].map(t=>parts.find(p=>p.type===t).value).join('-');
f.meeting={id:'meeting-1',nombre:'General',numero:1,fecha:today,hoy:today,estado:'borrador',version:1,importada:false,
 grupos:[{clave:'Diamante',nombre:'Diamante',revisada:false},{clave:'Jaspe',nombre:'Jaspe',revisada:false},{clave:'sin-unidad',nombre:'Sin unidad',revisada:false}],
 integrantes:f.users.filter(u=>u.rol!=='directiva').map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,clave:u.unidad||'sin-unidad',estado:'falta',motivo:null}))};
f.meetings=[f.meeting];
export async function listarReuniones(){return [{id:'future',fecha:'2099-01-01',nombre:'Futuro',numero:1,estado:'borrador'},...f.meetings.slice().reverse().map(m=>({id:m.id,fecha:m.fecha,nombre:m.nombre,numero:m.numero,estado:m.estado})),{id:'older',fecha:'2020-01-01',nombre:'General',numero:1,estado:'cerrada'}];}
export async function crearReunion(fecha,nombre){const previo=f.meetings.find(m=>m.nombre.toLowerCase()===nombre.trim().toLowerCase());if(previo)return previo.id;const m=structuredClone(f.meeting);m.id='meeting-'+(f.meetings.length+1);m.nombre=nombre.trim();m.numero=f.meetings.length+1;m.estado='borrador';m.grupos.forEach(g=>g.revisada=false);m.integrantes.forEach(u=>u.estado='falta');f.meetings.push(m);return m.id;}
export async function obtenerReunion(id=f.meeting.id){const actor=f.users[f.actor];const p=structuredClone(f.meetings.find(m=>m.id===id)||{...f.meeting,id,fecha:id==='future'?'2099-01-01':'2020-01-01',estado:id==='future'?'borrador':'cerrada'});p.rol=actor.rol;p.clave_actor=actor.unidad||'sin-unidad';p.puede_justificar=actor.rol==='capitan';if(actor.rol!=='directiva'){p.integrantes=p.integrantes.filter(u=>['capitan','consejero'].includes(actor.rol)?u.clave===actor.unidad:u.id_usuario===actor.id_usuario);p.grupos=p.grupos.filter(g=>p.integrantes.some(u=>u.clave===g.clave));}p.integrantes.forEach(u=>u.puede_justificar=p.puede_justificar);return p;}
export async function actuarReunion(p,accion,datos){const m=f.meetings.find(m=>m.id===p.id);if(f.conflict){f.conflict=false;throw {code:'40001'};}
 if(accion==='unidad'){for(const x of datos.integrantes)Object.assign(m.integrantes.find(u=>u.id_usuario===x.id_usuario),x);m.grupos.find(g=>g.clave===datos.clave).revisada=true;}
 if(accion==='celda')Object.assign(m.integrantes.find(u=>u.id_usuario===datos.id_usuario),{estado:datos.estado});
 if(accion==='cerrar')m.estado='cerrada';
 if(accion==='justificar')Object.assign(m.integrantes.find(u=>u.id_usuario===datos.id_usuario),{estado:'justificado',motivo:datos.motivo});
 if(accion==='anular')m.estado='anulada';
 if(accion==='restaurar'){m.estado='borrador';m.grupos.forEach(g=>g.revisada=false);}
 m.version++;
}
export async function obtenerListaAsistencias(){const a=f.users[f.actor];return f.users.filter(u=>a.rol==='directiva'||u.id_usuario===a.id_usuario||(['capitan','consejero'].includes(a.rol)&&u.unidad===a.unidad));}
export async function obtenerMatriz(){const registros=[];for(const m of f.meetings){if(m.estado!=='cerrada')continue;const p=await obtenerReunion(m.id);for(const u of p.integrantes)registros.push({reunion:p.id,fecha:p.fecha,version:p.version,id_usuario:u.id_usuario,nombre:u.nombre,unidad_clave:u.clave,unidad:u.clave==='sin-unidad'?'Sin unidad':u.clave,estado:u.estado,nombre_pase:p.nombre,numero:p.numero});}const p=await obtenerReunion();return [...p.integrantes.map(u=>({reunion:'older',fecha:'2020-01-01',version:1,id_usuario:u.id_usuario,nombre:u.nombre,unidad_clave:u.clave,unidad:u.clave==='sin-unidad'?'Sin unidad':u.clave,estado:'falta',nombre_pase:'General',numero:1})),...registros];}
export async function obtenerHistorialAsistencias(id){return f.meeting.estado==='cerrada'?f.meeting.integrantes.filter(u=>u.id_usuario===id).map(u=>({...u,fecha:f.meeting.fecha})):[];}

export async function obtenerContextoAsistencias(){return {epoca:'test-epoca',ciclo:'test-ciclo'};}
export async function verificarAsistenciaCuenta(id){if(!navigator.onLine)throw new Error('Offline');if(id!=='auth-'+f.actor)throw new Error('Cuenta incorrecta');}
export async function obtenerBitacoraAsistencias(){return [];}
export async function enviarAsistencia(o){if(!navigator.onLine)throw new Error('Offline');f.ops ||= [];if(f.ops.includes(o.id))return;await actuarReunion({id:o.reunion,version:o.version},o.accion,o.datos);f.ops.push(o.id);if(f.respuestaPerdida){f.respuestaPerdida=false;throw new Error('Respuesta perdida');}}
`;
const competencia=`
const f=window.fixture;
const criterios=['Biblia','Puntualidad','Versículo','Cuadernillo','Limpieza','Asistencia','Cuota'].map((nombre,i)=>({id:'k'+i,nombre,valor:5,activo:true,fuente:i<5?'manual':i===5?'asistencia':'cuota'}));
function init(){if(f.cp)return;f.cp={epoca:'epoca',finanzas:{periodos:[],cargos:[],integrantes:[]},api_version:22,periodos_version:26,periodo_captura:{id:'periodo-puntos',nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-31',cerrado:false},admin:true,id_ciclo:'ciclo',anio:2026,hoy:'2026-10-16',desde:'2026-10-01',hasta:'2026-10-16',version_config:1,justificados:true,criterios,unidades:[{id:'u',nombre:'Diamante'}],reuniones:[{id:'meeting-1',nombre:'Reunión regular',fecha:'2026-10-16',hora:'09:00',guardada:false}],periodos:[],cortes:[],bitacora:[],estadisticas:[{criterio:'Biblia',integrantes:[{id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez',puntos:5}]}],estadisticas_consejeros:[{criterio:'Puntualidad',integrantes:[{id_usuario:f.users[3].id_usuario,nombre:'Laura Mendoza',puntos:5}]}],resultados:{unidades:[{id_unidad:'u',nombre:'Diamante',puntos:40}],individual:[{id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez',puntos:20}],destacados:[{id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez'}]},anual:{unidades:[{id_unidad:'u',nombre:'Diamante',puntos:40}],individual:[]}};
f.captura={id:'meeting-1',nombre:'Reunión regular',fecha:'2026-10-16',version:0,version_reunion:1,version_config:1,cerrada:false,criterios:structuredClone(criterios),integrantes:f.users.filter(u=>u.rol!=='directiva').map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,id_unidad:u.unidad,unidad:u.unidad||'Sin unidad',rol:u.rol,asistencia:'asistencia',cobra:u.rol!=='consejero',cumplidos:[],automaticos:[]})),extras:[]};f.captura.integrantes[0].asistencia=null;f.cp.periodo_cuota='periodo';f.cp.finanzas={periodos:[{id:'periodo'}],cargos:f.captura.integrantes.filter(u=>u.cobra).map(u=>({id_usuario:u.id_usuario,periodo:'periodo',importe:1000,pagado:0})),integrantes:f.captura.integrantes.filter(u=>u.cobra).map(u=>({...u,version:1})),ingresos:[]};}
export async function obtenerCompetencia(reunion=null,desde=null,hasta=null,seccion='todo'){init();f.lecturas ||= [];f.lecturas.push({reunion,seccion});const p=structuredClone(f.cp);p.admin=f.actor===0;p.desde=desde||p.desde;p.hasta=hasta||p.hasta;p.captura=reunion?structuredClone(f.captura):null;p.historial_puntos=f.captura.integrantes.map(u=>({...u,reunion:'meeting-1',fecha:'2026-10-16',reunion_nombre:'Regular',puntos:5}));if(p.captura){p.captura.version_reunion=f.meeting.version;p.captura.guardada=f.captura.version>0;p.captura.puede_reabrir=!!f.captura.puntaje_cerrado;p.captura.cerrada ||= !!f.captura.puntaje_cerrado;}
if(!p.admin){p.criterios=[];p.resultados.individual=[];p.anual=null;if(p.captura){p.captura.cerrada=true;p.captura.solo_lectura=true;p.captura.integrantes=p.captura.integrantes.filter(u=>u.id_unidad===f.users[f.actor].unidad);}}
p.destacados_anual={destacados:p.resultados.destacados};p.destacados_periodo={destacados:p.resultados.destacados};p.periodo_actual=f.sinPeriodoActual?null:{nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-31',cerrado:!!f.periodoActualCerrado};if(f.sinPeriodo)p.periodo_captura=null;
p.publicacion=f.cp.cortes.length||p.ciclo_finalizado?{nombre:p.ciclo_finalizado?'Ciclo 2026':'Octubre',desde:p.desde,hasta:p.hasta,anual:!!p.ciclo_finalizado,publicado_hasta:f.publicacionHasta||new Date(Date.now()+86400000).toISOString()}:null;
if(p.publicacion)p.publicados={unidades:p.resultados.unidades,top_ordenado:[{id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez',puntos:20}],consejeros:[{id_usuario:f.users[3].id_usuario,nombre:'Laura Mendoza',puntos:15}]};return p;}
export async function guardarCompetencia(id,accion,datos){f.intentos ||= [];f.intentos.push({id,accion,datos});if(f.fallar){f.fallar=false;throw new Error('Sin confirmación');}if(f.actor!==0)throw new Error('Solo directiva');f.ultimaOperacion={id,accion,datos};if(['captura','unidad_integrada'].includes(accion)&&datos.version_reunion!==f.meeting.version)throw {code:'40001',message:'Cambió el pase'};if(['captura','unidad_integrada'].includes(accion)){f.captura.version++;for(const u of f.captura.integrantes)u.cumplidos=datos.integrantes.find(i=>i.id_usuario===u.id_usuario)?.cumplidos||u.cumplidos;f.captura.extras=datos.extras;f.cp.reuniones[0].guardada=true;if(accion==='unidad_integrada'){f.captura.unidades_guardadas=[...new Set([...(f.captura.unidades_guardadas||[]),datos.unidad])];for(const a of datos.asistencias)f.captura.integrantes.find(u=>u.id_usuario===a.id_usuario).asistencia=a.estado;f.meeting.version++;for(const pago of datos.pagos){f.cp.finanzas.ingresos.push(pago);f.cp.finanzas.integrantes.find(u=>u.id_usuario===pago.id_usuario).version++;f.cp.finanzas.cargos.find(u=>u.id_usuario===pago.id_usuario).pagado+=pago.importe;}}}if(accion==='cerrar_integrada'||accion==='cerrar_puntajes'||accion==='reabrir_puntajes'){f.captura.puntaje_cerrado=accion!=='reabrir_puntajes';f.captura.version++;f.cp.reuniones[0].puntaje_cerrado=f.captura.puntaje_cerrado;}if(accion==='criterios'){for(const k of datos.criterios){let v=f.cp.criterios.find(c=>c.id===k.id);if(v)Object.assign(v,k);else f.cp.criterios.push({...k,id:'nuevo',fuente:'manual'});}f.cp.version_config++;}if(accion==='finalizar_ciclo'){f.cp.ciclo_finalizado=true;f.captura.cerrada=true;}if(accion==='reabrir_ciclo'){f.cp.ciclo_finalizado=false;f.captura.cerrada=false;f.cp.cortes=[];}if(accion==='reabrir_corte'){f.cp.cortes=[];f.cp.periodos[0].corte=null;f.captura.cerrada=false;}if(accion==='periodo')f.cp.periodos.push({...datos,id:'periodo',corte:null});if(accion==='finalizar'){f.cp.periodos[0].corte='corte';f.cp.cortes.push({...f.cp.periodos[0],id:'corte'});f.captura.cerrada=true;}}
`;
const periodosMock=`const f=window.fixture;
export async function obtenerPeriodosCiclo(id){const p=structuredClone(f.cp);p.vigente=id!=='anterior';p.id_ciclo=id||'ciclo';p.anio=p.vigente?2026:2025;p.ciclos=[{id_ciclo:'ciclo',anio:2026,es_activo:true},{id_ciclo:'anterior',anio:2025,es_activo:false}];p.integrantes=(p.vigente?f.users.slice(0,2):f.users.slice(2,3)).map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,rol:u.rol,activo:true,inscrito:true,fecha_incorporacion:p.anio+'-01-01',unidad:p.vigente?'Diamante':'Unidad histórica',clase:'Amigo'}));p.catalogo_integrantes=f.users.map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,activo_club:true}));if(!p.vigente)p.periodos=[];return p;}
export async function consultarPeriodoArchivado(id){return previsualizarPeriodo(id);}

export async function previsualizarPeriodo(id){const p=f.cp.periodos.find(p=>p.id===id);return {periodo:id,id_ciclo:'ciclo',nombre:p?.nombre||'Ciclo 2026',desde:p?.desde||'2026-01-01',hasta:p?.hasta||'2026-12-31',hasta_prevista:p?.hasta,anual:!id,anticipado:false,resultados:{...f.cp.resultados,consejeros:[]},ganadores:{},pendientes:[],puede_cerrar:!(!id&&f.cp.periodos.some(p=>!p.corte)),bloqueo:!id&&f.cp.periodos.some(p=>!p.corte)?'Cierra todos los periodos':null,revision:'preview'};}
export async function obtenerNotificacionesResultados(){return structuredClone((f.notis||(f.cp?.ciclo_finalizado?[{id:'11111111-1111-4111-8111-111111111111',nombre:'Ciclo 2026',vigente:true,anual:true,creado_en:new Date().toISOString(),ganadores:{}}]:[])).map(p=>({...p,vista:!!f.vistos?.[f.actor+':'+p.id],leida:!!f.leidos?.[f.actor+':'+p.id]})));}
export async function obtenerResultadoPublicado(id){return {...(f.notis?.find(p=>p.id===id)||{nombre:'Ciclo 2026',anual:true}),resultados:{individual:[{nombre:'Ana Pérez',puntos:20},{nombre:'Daniel Torres',puntos:20}],consejeros:[],unidades:[]}};}
export async function marcarResultado(id,tipo){const key=f.actor+':'+id;const mapa=tipo==='aviso'?(f.vistos||={}):(f.leidos||={});if(tipo==='aviso'&&mapa[key])return false;mapa[key]=true;return true;}
`;
const publicaMock=`const f=window.fixture;f.solicitudes=[];f.publicos=[];
export async function aceptarSolicitud(d){const s=f.solicitudes.find(s=>s.id===d.p_solicitud);s.estado='Aceptada';s.id_usuario='d0000000-0000-4000-8000-000000000099';f.users.push({id_usuario:s.id_usuario,nombres:d.p_nombres,apellido:d.p_apellido,rol:'conquistador',es_activo:true,version_perfil:1});f.personales={...d.p_datos,tipo_sangre:null,cuenta_estado:'Sin cuenta'};return s.id_usuario;}
export async function perfilesSolicitud(d){f.buscado=d;const ana={id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez',activo:true,unidad:'Diamante',clase:'Compañero',cuenta:'Sin cuenta',correo_cuenta:null,coincide:['nombre','telefono_tutor'],datos:{fecha_nacimiento:null,correo_personal:null,telefono_personal:null,nombre_tutor:'María López',telefono_tutor:'229 123 45 67'}};return d.p_buscar&&!'ana pérez'.includes(d.p_buscar.toLowerCase())?[]:[{...ana,...f.perfilParecido}];}
export async function ligarSolicitud(d){if(f.fallaLigar){const e=f.fallaLigar;f.fallaLigar=null;throw e;}f.ligada=d;const s=f.solicitudes.find(s=>s.id===d.p_solicitud);s.estado='Aceptada';s.id_usuario=d.p_usuario;f.personales={...d.p_datos,tipo_sangre:null,cuenta_estado:'Sin cuenta'};return d.p_usuario;}
export async function directivaPublicada(){return f.users.filter(u=>u.rol==='directiva').map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,cargo:f.publicos[0]?.cargo||'Directiva',telefono:f.publicos[0]?.telefono||'',url_foto:null}))}
export function fotoPublica(){return null}
export async function enviarSolicitud(d){if(f.limiteSolicitud){f.limiteSolicitud=false;throw {code:'PT429',message:'Demasiadas solicitudes.'};}f.solicitudes.push({...d,id:'solicitud',estado:'Pendiente',creado_en:new Date().toISOString()})}
export async function listarSolicitudes(e){return f.solicitudes.filter(s=>!e||s.estado===e)}
export async function resolverSolicitud(d){const s=f.solicitudes.find(s=>s.id===d.p_solicitud);s.estado=d.p_accion==='Aceptar'?'Aceptada':'Rechazada';s.id_usuario=d.p_accion==='Aceptar'?'d0000000-0000-4000-8000-000000000099':null;return s.id_usuario}
export async function directivaEditable(){return [{id_usuario:f.users[0].id_usuario,nombre:'Ezequiel Morales',cargo:'Director',telefono:'',visible:false}]}
export async function ordenarDirectiva(){}
export async function publicarDirectivo(d){f.publicos=[{nombre:'Ezequiel Morales',cargo:d.p_cargo,telefono:d.p_telefono,visible:true}]}
export async function subirFotoPublica(){return 'foto.webp'}
`;
const personalesMock=`const f=window.fixture;
const CAMPOS=['seguro','padecimientos','alergias','alergia_medicamentos','medicamentos','tipo_sangre','historial'];
export async function leerPersonales(){const salud=f.salud||={version_salud:0,seguro:null,tipo_sangre:null,alergias:null,alergia_medicamentos:null,padecimientos:null,medicamentos:null,historial:null,historial_otro:null,salud_actualizada_en:null};
 const d={...(f.personales||{cuenta_estado:'Sin cuenta'}),...salud};d.emergencia_telefono=d.telefono_tutor||null;d.ficha_completa=CAMPOS.every(c=>d[c]!=null)&&Boolean(d.emergencia_telefono);
 if(f.users[f.actor].rol!=='directiva')return {acceso:'unidad',alergias:d.alergias,alergia_medicamentos:d.alergia_medicamentos,tipo_sangre:d.tipo_sangre,emergencia_telefono:d.emergencia_telefono,parentesco:d.parentesco||null};return d;}
export async function guardarSalud(id,v,d){if(v!==f.salud.version_salud)throw {code:'40001',message:'Otra persona cambió esta ficha.'};f.salud={...d,version_salud:v+1,salud_actualizada_en:new Date().toISOString(),salud_actualizada_por:'Ezequiel Morales'};}
export async function fichasPendientes(){return f.salud?.alergias==null?[f.users[1].id_usuario]:[];}
export async function sinNacimiento(){return f.sinFecha||[];}
export async function guardarPersonales(id,d){f.personales={...f.personales,...d}}
export async function decidirCuenta(id,aprobar){f.personales.cuenta_estado=aprobar?'Aprobada':'Rechazada'}
export async function invitarCuenta(){if(f.fallaInvitar){f.fallaInvitar=false;throw new Error('No se envió la invitación: el servicio de correos no responde. La cuenta sigue aprobada; inténtalo más tarde.');}f.personales.cuenta_estado='Invitación enviada'}
`;
const mocks={'/js/services/ciclo.js':`export function invalidarCiclo(){}export async function obtenerEstadoCiclo(){return {situacion:'vigente',finalizado:true,anio:2026,anio_actual:2026,hoy:'2026-10-16',periodos:[]};}`,'/js/services/personales.js':personalesMock,'/js/services/publica.js':publicaMock,'/js/services/organizacion.js':`export async function guardarOrganizacion(accion,datos){window.fixture.cicloCreado={accion,datos};}export async function obtenerOrganizacion(){return {};}`, '/js/services/periodos.js':periodosMock,'/js/services/cuotas.js':`export async function verificarCuenta(id){if(id!=='auth-'+window.fixture.actor)throw new Error('Cuenta incorrecta');}export async function enviarCuota(o){window.fixture.ultimoAbono=o;}export async function obtenerCobrosPorRevisar(){return [];}export async function resolverCobro(){}export async function obtenerCuotas(){return {epoca:'epoca',id_ciclo:'ciclo',periodos:[],cargos:[],integrantes:[{id_usuario:'d0000000-0000-4000-8000-000000000003',nombre:'Ana Pérez',unidad:'Diamante',id_unidad:'u',version:1,saldo:0}],ingresos:[],aplicaciones:[],bitacora:[]};}`, '/js/services/competencia.js':competencia+`export async function obtenerPublicacion(){return window.fixture.cp?.cortes.length?{nombre:'Octubre',publicado_hasta:new Date(Date.now()+86400000).toISOString()}:null;}export async function obtenerPuntajeUnidad(){return null;}export async function obtenerPuntajePerfil(){return {nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-16',puntos:20};}`,'/js/services/asistencias.js':attendance,'/js/lib/supabase.js':lib,'/js/services/auth.js':auth,'/js/services/catalogo.js':catalogo,'/js/services/integrantes-admin.js':admin};
const server=http.createServer((req,res)=>{
 let url=new URL(req.url,'http://localhost').pathname;
 if(url==='/sw.js'){res.statusCode=404;return res.end();}
 if(mocks[url]){res.setHeader('Content-Type','text/javascript');return res.end(mocks[url]);}
 const p=path.join(root,url==='/'?'index.html':url);
 if(!p.startsWith(root)||!fs.existsSync(p)){res.statusCode=404;return res.end('missing');}
 let data=fs.readFileSync(p);if(p.endsWith('.html'))data=data.toString().replace(/<script(?: defer)? src="[^"]*supabase[^>]+><\/script>/,'<script>'+setup+'</script>');
 res.setHeader('Content-Type',p.endsWith('.html')?'text/html':p.endsWith('.css')?'text/css':p.endsWith('.js')?'text/javascript':'image/png');res.end(data);
});
await new Promise(r=>server.listen(8100,'127.0.0.1',r));
const chrome=spawn(chromium(),['--headless','--no-sandbox','--disable-dev-shm-usage','--remote-debugging-port=9240','--user-data-dir='+temporary('naar-competencia-chrome-'),'about:blank'],{stdio:'ignore',windowsHide:true});
let pages;
for(let i=0;i<100;i++){try{pages=await (await fetch('http://127.0.0.1:9240/json')).json();break;}catch{await new Promise(r=>setTimeout(r,100));}}
const ws=new WebSocket(pages[0].webSocketDebuggerUrl);await new Promise(r=>ws.on('open',r));let seq=0;const jobs=new Map();
ws.on('message',raw=>{const m=JSON.parse(raw);if(m.id){const j=jobs.get(m.id);jobs.delete(m.id);m.error?j.reject(m.error):j.resolve(m.result)}else if(m.method==='Page.javascriptDialogOpening')void send('Page.handleJavaScriptDialog',{accept:true,promptText:'Motivo de prueba'})});
function send(method,params={}){return new Promise((resolve,reject)=>{const id=++seq;jobs.set(id,{resolve,reject});ws.send(JSON.stringify({id,method,params}))})}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true,userGesture:true});if(r.exceptionDetails)throw new Error(JSON.stringify(r.exceptionDetails));return r.result.value;}
async function waitFor(expr){for(let i=0;i<100;i++){try{if(await evaluate(expr))return;}catch(e){if(!e.message.includes('Cannot read properties of null'))throw e;}await new Promise(r=>setTimeout(r,40));}throw new Error('Timeout: '+expr)}
async function shot(name){await new Promise(r=>setTimeout(r,220));const r=await send('Page.captureScreenshot',{format:'png'});fs.writeFileSync(output+'/'+name+'.png',Buffer.from(r.data,'base64'))}

try{
await send('Page.enable');await send('Runtime.enable');
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await send('Page.navigate',{url:'http://127.0.0.1:8100/'});
await waitFor("document.getElementById('portadaPublica')&&!document.getElementById('portadaPublica').hidden");
assert.equal(await evaluate("document.getElementById('panelLogin').hidden"),true);
await shot('portada-desktop');
await evaluate("location.hash='publica-identidad'");await shot('identidad-desktop');
assert.equal(await evaluate("document.querySelectorAll('.lp-ley li').length"),8);
assert.equal(await evaluate("document.querySelectorAll('.lp-legion li').length"),6);
assert.equal(await evaluate("document.querySelector('.lp-hero h1').textContent"),'Naar-Shalem');
assert.equal(await evaluate("document.querySelectorAll('#lpDirectivos article').length"),1);
assert.equal(await evaluate("!!document.querySelector('#lpDirectivos .lp-avatar svg')"),true);
await evaluate("location.hash='publica-directiva'");await shot('directiva-perfiles');
await evaluate("location.hash='publica-galeria'");await shot('galeria-desktop');
assert.equal(await evaluate("document.querySelectorAll('.lp-fotos img[loading=lazy]').length"),7);
await evaluate("location.hash='publica-contacto'");
const llenar=o=>evaluate("var f=document.getElementById('lpSolicitud');Object.entries("+JSON.stringify(o)+").forEach(([k,v])=>f.elements[k].value=v)");
const pasoVisible=()=>evaluate("document.querySelector('#lpSolicitud .lp-paso:not([hidden])').dataset.paso");
// Paso 1: el conquistador; el correo es opcional, la fecha no.
await llenar({nombre_menor:'Ana Pérez',clase:'Amigo',correo:'tutor@example.com',telefono_personal:''});await evaluate("document.getElementById('lpSiguiente').click()");assert.equal(await pasoVisible(),'1');
await llenar({fecha_nacimiento:'2012-05-12'});await evaluate("document.getElementById('lpSiguiente').click()");assert.equal(await pasoVisible(),'2');
assert.equal(await evaluate("document.querySelector('#lpPasos li.hecho b').textContent"),'✓');await shot('solicitud-paso-2');
// Paso 2: tutor, domicilio e iglesia.
await llenar({nombre_tutor:'María Pérez',parentesco:'Madre',telefono:'2291234567',domicilio_calle:'Av. Juárez 214',domicilio_ciudad:'Coatzacoalcos',domicilio_cp:'964'});
await evaluate("document.querySelector('#lpSolicitud [name=bautizado][value=si]').click();document.getElementById('lpSiguiente').click()");assert.equal(await pasoVisible(),'2');
await llenar({domicilio_cp:'96400'});await evaluate("document.getElementById('lpSiguiente').click()");assert.equal(await pasoVisible(),'3');
// Paso 3: la ficha completa y el aviso aceptado.
await evaluate("document.getElementById('lpSolicitud').requestSubmit()");assert.equal(await evaluate("document.getElementById('lpRespuesta').textContent"),'Elige el seguro médico.');
await evaluate("var F=document.getElementById('lpFicha'),r=x=>F.querySelector(x).click();r('[value=IMSS]');for(const c of ['padecimientos','alergia_medicamentos','medicamentos'])r('[name='+c+'_si][value=no]');r('[name=alergias_si][value=si]');F.querySelector('[name=alergias]').value='Polvo';r('[value=\"O+\"]');r('[name=historial][value=Asma]');document.getElementById('lpSolicitud').requestSubmit()");
assert.equal(await evaluate("fixture.solicitudes.length"),0);assert.equal(await evaluate("document.getElementById('lpRespuesta').textContent"),'Acepta el aviso de privacidad para enviar tu solicitud.');await shot('solicitud-paso-3');
await evaluate("fixture.limiteSolicitud=true;document.getElementById('lpCerrarPrivacidad').click();document.getElementById('lpSolicitud').elements.privacidad_aceptada.checked=true;document.getElementById('lpSolicitud').requestSubmit()");await waitFor("document.getElementById('lpRespuesta').textContent.startsWith('Ya recibimos varias')");assert.equal(await evaluate("fixture.solicitudes.length===0&&document.getElementById('lpSolicitud').elements.nombre_menor.value==='Ana Pérez'"),true);await evaluate("document.getElementById('lpSolicitud').requestSubmit()");
await waitFor("document.getElementById('lpEnviada').open");assert.equal(await evaluate("document.querySelector('#lpEnviada h2').textContent"),'¡Solicitud enviada!');
assert.deepEqual(await evaluate("[...document.querySelectorAll('#lpEnviada dd')].map(d=>d.textContent)"),['Ana Pérez','Amigo','229 123 45 67']);await shot('solicitud-enviada');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('solicitud-enviada-mobile');await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await evaluate("document.querySelector('#lpEnviada button').click()");assert.equal(await evaluate("document.getElementById('lpEnviada').open"),false);
assert.equal(await evaluate("fixture.solicitudes[0].privacidad_aceptada"),true);
assert.equal(await evaluate("fixture.solicitudes[0].privacidad_version"),'2026-12-17');
assert.deepEqual(await evaluate("(s=>[s.clase,s.parentesco,s.domicilio_cp,s.bautizado,s.iglesia,s.ficha.seguro,s.ficha.alergias,s.ficha.padecimientos,s.ficha.tipo_sangre,s.ficha.historial])(fixture.solicitudes[0])"),['Amigo','Madre','96400',true,null,'IMSS','Polvo','','O+',['Asma']]);
assert.equal(await pasoVisible(),'1');
assert.equal(await evaluate("fixture.solicitudes.length"),1);
await shot('solicitud-confirmada');
await evaluate("location.hash='login'");await waitFor("!document.getElementById('panelLogin').hidden");
assert.equal(await evaluate("document.getElementById('portadaPublica').hidden"),true);
await evaluate("fixture.emit(0)");await waitFor("!document.getElementById('inicio').hidden");
await evaluate("location.hash='administracion/solicitudes'");await waitFor("document.querySelector('#soLista article')");
await shot('bandeja-directiva');
await evaluate("document.querySelector('#soLista button').click()");
await waitFor("document.getElementById('soDialogo').open");
await waitFor("document.querySelector('#soPerfiles article')");
assert.match(await evaluate("document.querySelector('#soPerfiles article').textContent"),/Ana Pérez.*Coincide: nombre, teléfono del tutor/);
assert.equal(await evaluate("document.getElementById('soAceptar').hidden"),true);
await shot('solicitud-parecidos');
await evaluate("document.querySelector('#soBuscar input').value='zzz';document.getElementById('soBuscar').requestSubmit()");await waitFor("document.getElementById('soElegirTexto').textContent==='No hay perfiles con ese nombre.'");
// Ligar al perfil existente: completa lo vacío, conserva lo distinto salvo que Directiva elija y no crea otro.
await evaluate("window.usuariosAntes=fixture.users.length;document.querySelector('#soBuscar input').value='ana';document.getElementById('soBuscar').requestSubmit()");await waitFor("document.querySelector('#soPerfiles article button')");
await evaluate("document.querySelector('#soPerfiles article button').click()");await waitFor("!document.getElementById('soLigar').hidden");
assert.deepEqual(await evaluate("Object.fromEntries(new FormData(document.getElementById('soLigar')))"),{fecha_nacimiento:'2012-05-12',correo_personal:'tutor@example.com',telefono_personal:'',nombre_tutor:'María López',telefono_tutor:'229 123 45 67'});
assert.equal(await evaluate("document.querySelectorAll('#soComparar fieldset').length"),1);
await shot('solicitud-comparar');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('solicitud-comparar-mobile');
assert.equal(await evaluate("(d=>d.scrollWidth<=d.clientWidth)(document.getElementById('soDialogo'))"),true);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await evaluate("fixture.fallaLigar={message:'El correo pertenece a otro perfil.'};document.getElementById('soLigar').requestSubmit()");await waitFor("document.getElementById('soError').textContent==='El correo pertenece a otro perfil.'");
await evaluate("fixture.fallaLigar={code:'40001',message:'Los datos del perfil cambiaron. Vuelve a revisar la solicitud.'};document.getElementById('soLigar').requestSubmit()");await waitFor("!document.getElementById('soElegir').hidden&&document.getElementById('soError').textContent.startsWith('Los datos del perfil cambiaron')");
await evaluate("document.querySelector('#soPerfiles article button').click();document.querySelectorAll('#soComparar [name=nombre_tutor]')[1].click();document.getElementById('soLigar').requestSubmit()");await waitFor("!document.getElementById('soInvitar').hidden");
assert.equal(await evaluate("fixture.ligada.p_datos.nombre_tutor"),'María Pérez');assert.equal(await evaluate("fixture.ligada.p_datos.anterior.nombre_tutor"),'María López');
assert.equal(await evaluate("fixture.users.length===usuariosAntes"),true);
await shot('solicitud-invitar');
await evaluate("document.getElementById('soEnviarInvitacion').click()");await waitFor("location.hash==='#perfil/d0000000-0000-4000-8000-000000000003'&&document.getElementById('perfilPersonales')");
assert.equal(await evaluate("fixture.personales.cuenta_estado"),'Invitación enviada');
// Con cuenta existente no se ofrece otra y se conserva su correo.
await evaluate("fixture.solicitudes[0].estado='Pendiente';fixture.solicitudes[0].id_usuario=null;fixture.perfilParecido={cuenta:'Cuenta vinculada',correo_cuenta:'ana@example.com'};location.hash='administracion/solicitudes'");await waitFor("[...document.querySelectorAll('#soLista button')].some(b=>b.textContent==='Revisar')");
await evaluate("document.querySelector('#soLista button').click()");await waitFor("document.querySelector('#soPerfiles article button')");
await evaluate("document.querySelector('#soPerfiles article button').click()");assert.equal(await evaluate("new FormData(document.getElementById('soLigar')).get('correo_personal')"),'ana@example.com');
assert.match(await evaluate("document.getElementById('soLigarTexto').textContent"),/^Ya tiene cuenta$/);
// Crear uno nuevo sigue disponible.
await evaluate("document.querySelector('#soLigar [data-elegir]').click();document.getElementById('soNuevo').click()");
await shot('revision-datos');
await evaluate("document.getElementById('soAceptar').elements.nombres.value='Ana';document.getElementById('soAceptar').elements.apellido.value='Pérez';document.getElementById('soAceptar').requestSubmit()");
await waitFor("fixture.solicitudes[0].estado==='Aceptada'&&!document.getElementById('soDialogo').open");
await waitFor("location.hash==='#perfil/d0000000-0000-4000-8000-000000000099'&&document.getElementById('perfilPersonales')");
assert.equal(await evaluate("document.querySelector('#perfilPersonales [name=correo_personal]').value"),'tutor@example.com');
assert.equal(await evaluate("document.querySelector('#perfilPersonales [name=fecha_nacimiento]').value"),'2012-05-12');
await evaluate("document.getElementById('personalesForm').requestSubmit()");await waitFor("document.querySelector('#personalesForm [role=status]').textContent==='Datos guardados.'");
// A los 18 años, y para un directivo, el tutor pasa a ser «Contacto de emergencia»; lo guardado no se pierde.
const tutorOculto=()=>evaluate("[...document.querySelectorAll('#personalesForm h3')].some(h=>h.textContent==='Contacto de emergencia')");
const nacio=f=>evaluate("(()=>{const i=document.querySelector('#personalesForm [name=fecha_nacimiento]');i.value='"+f+"';i.dispatchEvent(new Event('change',{bubbles:true}));})()");
const hace18=d=>{const f=new Date(Date.now()-6*36e5);f.setUTCFullYear(f.getUTCFullYear()-18);f.setUTCDate(f.getUTCDate()+d);return f.toISOString().slice(0,10);};
assert.equal(await tutorOculto(),false);const tutorAntes=await evaluate("document.querySelector('#personalesForm [name=nombre_tutor]').value");
await nacio(hace18(1));assert.equal(await tutorOculto(),false);await nacio(hace18(0));assert.equal(await tutorOculto(),true);
assert.equal(await evaluate("new FormData(document.getElementById('personalesForm')).get('nombre_tutor')"),tutorAntes);await nacio('2012-05-12');assert.equal(await tutorOculto(),false);assert.equal(await evaluate("document.getElementById('asignarCicloPerfil').hidden"),false);
// Un directivo no lleva tutor ni se le asigna unidad o clase.
const perfilAntes=await evaluate('location.hash'),idDirectivo=await evaluate('fixture.users[0].id_usuario'),nacimientoAntes=await evaluate("fixture.personales.fecha_nacimiento");await evaluate("fixture.personales.fecha_nacimiento=null;location.hash='perfil/'+fixture.users[0].id_usuario");await waitFor("document.getElementById('editarPerfil').hash==='#editar/"+idDirectivo+"'&&document.querySelector('#personalesForm [name=nombre_tutor]')");
assert.equal(await tutorOculto(),true);assert.equal(await evaluate("document.getElementById('asignarCicloPerfil').hidden"),true);await shot('perfil-directivo');
await evaluate("fixture.personales.fecha_nacimiento='"+nacimientoAntes+"';location.hash='"+perfilAntes+"'");await waitFor("document.getElementById('editarPerfil').hash==='#editar/'+location.hash.split('/')[1]&&document.querySelector('#personalesForm [name=nombre_tutor]')");
// Si el correo no sale, la cuenta queda aprobada: aviso en español y botón para reintentar, sin recargar.
await evaluate("window.confirm=()=>true;fixture.fallaInvitar=true;[...document.querySelectorAll('.personales-cuenta button')].find(b=>b.textContent==='Invitar a crear cuenta').click()");
await waitFor("document.querySelector('.personales-cuenta [role=alert]')?.textContent.includes('no responde')");assert.deepEqual(await evaluate("[...document.querySelectorAll('.personales-cuenta button')].map(b=>b.textContent)"),['Enviar invitación']);
await evaluate("document.querySelector('.personales-cuenta button').click()");await waitFor("document.querySelector('.personales-cuenta button')?.textContent==='Reenviar invitación'");await waitFor("document.querySelector('.personales-cuenta [role=alert]')?.textContent.startsWith('Correo enviado a ')");
assert.equal(await evaluate("'tipo_sangre' in fixture.personales&&fixture.personales.tipo_sangre!==null"),false);
// Ficha de salud: el perfil muestra el estado y la ficha completa abre en su pantalla.
const ficha=(donde='#vistaFicha')=>evaluate("Object.fromEntries([...document.querySelectorAll('"+donde+" .ficha-grid > div')].map(d=>[d.querySelector('dt').textContent,d.querySelector('dd').textContent]))");
assert.equal(await evaluate("document.querySelector('#perfilSaludResumen .insignia').textContent"),'Sin registrar');
await evaluate("document.getElementById('perfilVerFicha').click()");await waitFor("location.hash.startsWith('#ficha/')&&document.getElementById('fichaEditar')");
assert.equal((await ficha()).Alergias,'Sin registrar');assert.equal(await evaluate("document.getElementById('fichaEditar').textContent"),'Completar ficha');await shot('ficha-vacia');
await evaluate("document.getElementById('fichaEditar').click()");await waitFor("document.getElementById('fichaForm')");
await evaluate("var F=document.getElementById('fichaForm'),r=x=>F.querySelector(x).click();r('[value=IMSS]');r('[name=alergias_si][value=si]');F.elements.alergias.value='   ';for(const c of ['padecimientos','alergia_medicamentos','medicamentos'])r('[name='+c+'_si][value=no]');r('[value=\"O+\"]');r('[name=historial][value=Asma]');F.requestSubmit()");
assert.equal(await evaluate("document.querySelector('#fichaForm [role=alert]').textContent"),'Escribe los detalles de la respuesta «Sí».');await shot('ficha-editar');
await evaluate("F.elements.alergias.value='Penicilina y picadura de abeja';F.requestSubmit()");await waitFor("document.querySelector('#vistaFicha [role=status]')?.textContent==='Ficha guardada.'");
let vista=await ficha();assert.deepEqual([vista.Alergias,vista['Alergia a medicamentos'],vista['Tipo de sangre'],vista['Seguro médico'],vista['Lesión o enfermedad que limite su participación']],['Penicilina y picadura de abeja','No','O+','IMSS','No']);
assert.equal(await evaluate("[...document.querySelectorAll('#vistaFicha .marcadas li')].map(l=>l.textContent).join()"),'Asma');assert.equal(await evaluate("document.querySelector('#vistaFicha [data-tipo=alerta] dt').textContent"),'Alergias');
assert.equal(await evaluate("document.getElementById('fichaEditar').textContent"),'Editar ficha');await shot('ficha-completa');
// Otra persona guardó antes: se muestran sus datos y no se pisan.
await evaluate("document.getElementById('fichaEditar').click();fixture.salud={...fixture.salud,version_salud:9,padecimientos:'Asma'};document.getElementById('fichaForm').requestSubmit()");await waitFor("document.querySelector('#vistaFicha [role=status]')?.textContent.startsWith('Otra persona cambió')");
assert.equal((await ficha())['Lesión o enfermedad que limite su participación'],'Asma');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('ficha-mobile');assert.equal(await evaluate("document.documentElement.scrollWidth<=innerWidth"),true);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await evaluate("document.querySelector('#vistaFicha .boton-volver').click()");await waitFor("location.hash.startsWith('#perfil/')&&document.querySelector('#perfilSaludResumen .insignia')");
assert.equal(await evaluate("document.querySelector('#perfilSaludResumen .alertas').textContent"),'Alergia: Penicilina y picadura de abejaSangre O+');
await evaluate("document.getElementById('perfilPersonales').scrollIntoView({block:'center'})");
await shot('perfil-datos-personales');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
await evaluate("document.getElementById('perfilPersonales').scrollIntoView()");
await shot('perfil-personales-mobile');
assert.equal(await evaluate("document.documentElement.scrollWidth<=innerWidth"),true);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await evaluate("location.hash='administracion/solicitudes'");await waitFor("!document.getElementById('vistaSolicitudes').hidden");
await evaluate("document.querySelector('.so-contactos').open=true;document.querySelector('.orden-editar').click();var f=document.querySelector('#soContacto form');f.elements.telefono.value='2291234567';f.requestSubmit()");
await waitFor("fixture.publicos.length===1");
await shot('contactos-directiva');
// Un directivo sin cuenta también sale, con su invitación a la mano.
await evaluate("fixture.users.push({...fixture.users[0],id_usuario:'d0000000-0000-4000-8000-0000000000ff',nombres:'Daniela',apellido:'Sandoval',rol:'directiva',es_activo:true});location.hash='inicio'");await waitFor("document.getElementById('vistaSolicitudes').hidden");
await evaluate("location.hash='administracion/solicitudes'");await waitFor("document.querySelector('#soDirectiva [href$=\"0000000000ff\"]')");await evaluate("document.querySelector('.so-contactos').open=true");
assert.match(await evaluate("document.querySelector('#soDirectiva .orden-fija').textContent"),/Daniela Sandoval.*Sin cuenta.*Invitar/);assert.equal(await evaluate("document.querySelectorAll('.orden-editar').length"),1);await shot('directiva-sin-cuenta');await evaluate("fixture.users.pop();void 0");
await evaluate("fixture.salud={...fixture.salud,alergias:null};location.hash='inicio'");await waitFor("document.getElementById('inicioAvisos').textContent.includes('1 integrante sin ficha de salud completa.')");
await evaluate("document.querySelector('#inicioAvisos a[href=\"#consultar/sin-ficha\"]').click()");await waitFor("document.getElementById('filtroFicha').value==='incompleta'&&document.querySelectorAll('#listaIntegrantes li').length===1&&location.hash==='#consultar'");
await evaluate("document.getElementById('limpiarFiltros').click()");assert.equal(await evaluate("document.querySelectorAll('#listaIntegrantes li').length>1"),true);
await evaluate("fixture.sinFecha=[fixture.users[1].id_usuario];location.hash='inicio'");await waitFor("document.getElementById('inicioAvisos').textContent.includes('1 integrante sin fecha de nacimiento.')");
assert.equal(await evaluate("document.getElementById('inicioAvisos').parentElement.className"),'inicio-lateral');assert.equal(await evaluate("document.querySelector('.inicio-lateral > :first-child').getAttribute('aria-labelledby')"),'inicioAccionesTitulo');await shot('inicio-avisos');
await evaluate("document.querySelector('#inicioAvisos a[href=\"#consultar/sin-fecha\"]').click()");await waitFor("document.getElementById('filtroFicha').value==='sin-fecha'&&document.querySelectorAll('#listaIntegrantes li').length===1&&location.hash==='#consultar'");
await evaluate("fixture.sinFecha=[];document.getElementById('limpiarFiltros').click()");
await evaluate("fixture.salud={...fixture.salud,alergias:'Penicilina'}");
for(const rol of ['consejero','capitan']){
 await evaluate(`fixture.rolAnterior=fixture.users[2].rol;fixture.users[2].rol='${rol}';fixture.emit(2)`);await waitFor(`document.getElementById('miPerfil').textContent.includes('${rol==='consejero'?'Consejero':'Capitán'}')`);
 await evaluate("location.hash='perfil/'+fixture.users[1].id_usuario");await waitFor("document.querySelector('#perfilSaludResumen .ficha-grid')");
 const d=await ficha('#perfilSaludResumen');assert.deepEqual(Object.keys(d),['Alergias','Alergia a medicamentos','Tipo de sangre','Teléfono de emergencia']);assert.equal(d.Alergias,'Penicilina');
 assert.equal(await evaluate("document.querySelectorAll('#perfilPersonales input,#perfilPersonales select,#fichaEditar').length"),0);await evaluate("document.getElementById('perfilSaludResumen').scrollIntoView()");await shot('ficha-'+rol);
 await evaluate("fixture.users[2].rol=fixture.rolAnterior;location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");await evaluate("fixture.emit(1)");await waitFor("document.getElementById('miPerfil').textContent.includes('Conquistador')");
}
await evaluate("fixture.emit(1)");await waitFor("document.getElementById('vistaSolicitudes').hidden");
await evaluate("fixture.listener('SIGNED_OUT',null);location.hash='publica-inicio'");await waitFor("!document.getElementById('portadaPublica').hidden");
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
await shot('portada-mobile');
assert.equal(await evaluate("document.documentElement.scrollWidth<=innerWidth"),true);
await evaluate("document.getElementById('lpMenu').click()");
assert.equal(await evaluate("document.getElementById('lpMenu').getAttribute('aria-expanded')"),'true');
await evaluate("document.querySelector('.lp-header-acciones a[href=\"#publica-contacto\"]').click()");await shot('contacto-mobile');
assert.equal(await evaluate("document.documentElement.scrollWidth<=innerWidth"),true);
// Olvidé mi contraseña: conserva el correo escrito, no revela si existe y admite reintentar.
await evaluate("location.hash='login'");await waitFor("!document.getElementById('formLogin').hidden&&!document.getElementById('panelLogin').hidden");
await shot('login-mobile');
// Ojito: muestra la contraseña sin borrarla y se oculta al enviar.
await evaluate("document.getElementById('loginCorreo').value='ana@example.com';document.getElementById('loginPassword').value='Prueba12345';document.querySelector('#formLogin .ojito').click()");
assert.deepEqual(await evaluate("[document.getElementById('loginPassword').type,document.getElementById('loginPassword').value,document.querySelector('#formLogin .ojito').getAttribute('aria-label')]"),['text','Prueba12345','Ocultar contraseña']);await shot('login-ojito-mobile');
// Ojo abierto (con pupila) cuando se ve; tachado cuando está oculta.
const pupila=()=>evaluate("Boolean(document.querySelector('#formLogin .ojito circle'))");assert.equal(await pupila(),true);await evaluate("document.querySelector('#formLogin .ojito').click()");assert.equal(await pupila(),false);await evaluate("document.querySelector('#formLogin .ojito').click()");
// Cada error sale junto a su campo y quita el aviso del intento anterior.
await evaluate("document.getElementById('loginCorreo').value='';document.getElementById('loginPassword').value='';document.getElementById('errorLogin').hidden=false;document.getElementById('formLogin').requestSubmit()");
assert.deepEqual(await evaluate("[document.getElementById('loginCorreo').nextElementSibling.textContent,document.querySelector('#formLogin .password-campo').nextElementSibling.textContent,document.getElementById('errorLogin').hidden,document.querySelectorAll('#formLogin .campo-error').length]"),['Falta este dato','Falta este dato',true,2]);await shot('login-vacio-mobile');await evaluate("document.getElementById('loginCorreo').value='ana@example.com'");
// Cuatro fallos no detienen; el quinto pausa, y la pausa sobrevive a una recarga del estado.
for(let i=1;i<=5;i++){await evaluate("fixture.errorLogin={code:'invalid_credentials',status:400};document.getElementById('loginPassword').value='mala';document.getElementById('formLogin').requestSubmit()");await waitFor("fixture.errorLogin===null&&!document.getElementById('errorLogin').hidden&&document.getElementById('loginPassword').value===''");
 assert.equal(await evaluate("document.getElementById('botonLogin').disabled"),i===5);}
assert.equal(await evaluate("document.getElementById('loginPassword').type"),'password');
assert.match(await evaluate("document.getElementById('botonLogin').textContent"),/^Espera 0:(30|29)$/);await shot('login-espera-mobile');
await evaluate("fixture.errorLogin={code:'no-debe-usarse'};document.getElementById('loginPassword').value='x';document.getElementById('formLogin').requestSubmit()");assert.equal(await evaluate("fixture.errorLogin.code"),'no-debe-usarse');
await evaluate("(d=>{d.hasta=Date.now()+900;localStorage.setItem('naar-intentos',JSON.stringify(d));})(JSON.parse(localStorage.getItem('naar-intentos')))");await waitFor("!document.getElementById('botonLogin').disabled&&document.getElementById('botonLogin').textContent==='Iniciar sesión'");
await evaluate("fixture.errorLogin={code:'over_request_rate_limit',status:429};document.getElementById('formLogin').requestSubmit()");await waitFor("document.getElementById('errorLogin').textContent==='Demasiados intentos. Espera unos minutos.'&&document.getElementById('botonLogin').disabled");
await evaluate("localStorage.removeItem('naar-intentos')");await waitFor("!document.getElementById('botonLogin').disabled");
await evaluate("document.getElementById('loginCorreo').value='ana@example.com';document.querySelector('.login-olvido').click()");await waitFor("!document.getElementById('formRecuperar').hidden");
assert.equal(await evaluate("document.getElementById('formLogin').hidden"),true);
assert.equal(await evaluate("document.getElementById('recuperarCorreo').value"),'ana@example.com');await shot('recuperar-mobile');
await evaluate("fixture.errorRecuperacion={status:429,message:'email rate limit exceeded'};document.getElementById('formRecuperar').requestSubmit()");
await waitFor("document.getElementById('recuperarEstado').textContent.startsWith('Espera')&&!document.getElementById('botonRecuperar').disabled");
await evaluate("fixture.errorRecuperacion=null;document.getElementById('formRecuperar').requestSubmit()");
await waitFor("document.getElementById('recuperarEstado').textContent.startsWith('Si ese correo tiene cuenta')&&document.getElementById('recuperarCampos').hidden");
assert.deepEqual(await evaluate("fixture.recuperacion"),{correo:'ana@example.com',redirectTo:'http://127.0.0.1:8100/?activar=1'});await shot('recuperar-enviado-mobile');
await evaluate("document.getElementById('recuperarVolver').click()");await waitFor("!document.getElementById('formLogin').hidden&&document.getElementById('formRecuperar').hidden");
// Enlace que Supabase devuelve a la página principal, con la sesión ya aplicada.
await evaluate("fixture.emit(1)");await waitFor("!document.getElementById('inicio').hidden");
await evaluate("fixture.listener('PASSWORD_RECOVERY',{access_token:'token-1',user:{id:'auth-1'}})");await waitFor("document.querySelector('#activarCuenta form')&&location.search==='?activar=1'");
assert.equal(await evaluate("document.getElementById('aplicacion').hidden"),true);
// Un enlace vencido nunca cambia la contraseña de la sesión abierta en el dispositivo.
await send('Page.navigate',{url:'about:blank'});await waitFor("location.href==='about:blank'");await send('Page.navigate',{url:'http://127.0.0.1:8100/?activar=1#error=access_denied&error_code=otp_expired'});
await waitFor("document.querySelector('#activarCuenta h1')?.textContent==='Este enlace ya no sirve'");
await evaluate("fixture.emit(1)");await new Promise(r=>setTimeout(r,200));assert.equal(await evaluate("document.querySelector('#activarCuenta [type=password]')"),null);await shot('enlace-vencido-mobile');
// Desde ahí mismo se pide otro; un aviso de sesión no borra lo escrito.
await evaluate("fixture.errorRecuperacion={status:429,message:'x'};document.getElementById('enlaceCorreo').value='ana@example.com';document.querySelector('#activarCuenta form').requestSubmit()");await waitFor("document.querySelector('#activarCuenta [role=status]').textContent.startsWith('Espera')");
await evaluate("fixture.errorRecuperacion=null;fixture.emit(1)");assert.equal(await evaluate("document.getElementById('enlaceCorreo').value"),'ana@example.com');await evaluate("document.querySelector('#activarCuenta form').requestSubmit()");
await waitFor("document.querySelector('#activarCuenta .enviado')?.textContent.includes('no deseado')&&document.querySelector('#activarCuenta form').hidden");assert.deepEqual(await evaluate("fixture.recuperacion"),{correo:'ana@example.com',redirectTo:'http://127.0.0.1:8100/?activar=1'});await shot('enlace-pedido-mobile');
await send('Page.navigate',{url:'about:blank'});await waitFor("location.href==='about:blank'");await send('Page.navigate',{url:'http://127.0.0.1:8100/#login'});await waitFor("window.fixture&&fixture.listener&&!document.getElementById('panelLogin').hidden");
await evaluate("history.replaceState(null,'','/?activar=1');fixture.emit(1)");
await waitFor("document.querySelector('#activarCuenta form')");
await evaluate("var f=document.querySelector('#activarCuenta form');f.clave.value='Prueba12345';f.confirmacion.value='Otra123456';f.requestSubmit()");
assert.equal(await evaluate("document.querySelector('#activarCuenta [role=status]').textContent"),'Las contraseñas no coinciden.');
await evaluate("document.querySelector('#activarCuenta .ojito').click()");assert.deepEqual(await evaluate("['activarClave','activarConfirmacion'].map(id=>document.getElementById(id).type)"),['text','password']);await shot('activar-cuenta-mobile');
await evaluate("fixture.fallaActivacion=true;var f=document.querySelector('#activarCuenta form');f.confirmacion.value='Prueba12345';f.requestSubmit()");
await waitFor("document.querySelector('#activarCuenta [role=status]').textContent.startsWith('No hay conexión')&&!document.querySelector('#activarCuenta .boton-principal').disabled");
await evaluate("document.querySelector('#activarCuenta form').requestSubmit()");
await waitFor("!location.search&&sessionStorage.getItem('rpcActivacion')==='cuenta_activada'");
assert.equal(await evaluate("sessionStorage.getItem('claveActualizada')"),'11');
assert.equal(await evaluate("sessionStorage.getItem('cambiosClave')"),'1');
console.log('Portada UI OK: entrada pública, login, móvil, formulario, gestión exclusiva Directiva, aceptación y publicación de contactos. Capturas: '+output);
}catch(e){console.error(await evaluate('document.body.innerText'));await shot('error');throw e;}finally{ws.close();chrome.kill();server.close();}
