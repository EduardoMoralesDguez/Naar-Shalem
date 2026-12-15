import {fileURLToPath} from 'node:url';
import {temporary,chromium} from './lib/browser.mjs';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';
import WebSocket from 'ws';
import assert from 'node:assert/strict';
const root=fileURLToPath(new URL('../frontend/',import.meta.url));
const output=temporary('naar-ui-');
const setup=`
window.fixture={actor:null,listener:null,progress:[],saves:0,
 users:[{id_usuario:'d0000000-0000-4000-8000-000000000004',nombres:'Ezequiel Eduardo',apellido:'Morales Dominguez',rol:'directiva',unidad:'Jaspe',clase:null,es_activo:true,version_perfil:1},
{id_usuario:'d0000000-0000-4000-8000-000000000003',nombres:'Ana',apellido:'Pérez',rol:'conquistador',unidad:'Diamante',clase:'Compañero',es_activo:true,version_perfil:1}]};
window.fixture.emit=function(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}})};
window.fixture.storage=new Map();
// Permite adelantar las consultas periódicas sin esperar 30 segundos.
window.fixture.cada30=[];{const original=window.setInterval;window.setInterval=(fn,ms,...r)=>{if(ms===30000)window.fixture.cada30.push(fn);return original(fn,ms,...r);};}
`;
const lib=`export function obtenerSupabase(){return {auth:{onAuthStateChange(cb){window.fixture.listener=cb;cb('INITIAL_SESSION',null)},async getSession(){return {data:{session:{access_token:'token-'+window.fixture.actor,user:{id:'auth-'+window.fixture.actor}}}}}},storage:{from(){return {
async upload(path,blob){window.fixture.storage.set(path,URL.createObjectURL(blob));return {error:null}},
async createSignedUrls(paths){return {data:paths.map(path=>({path,signedUrl:window.fixture.storage.get(path)}))}},
async remove(paths){for(const p of paths)if(!window.fixture.users.some(u=>u.foto_path===p))window.fixture.storage.delete(p);return {error:null}}
}}}}}`;
const auth=`export async function iniciarSesion(){window.fixture.emit(0)}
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
export async function obtenerCompetencia(reunion=null,desde=null,hasta=null,seccion='todo'){init();f.lecturas ||= [];f.lecturas.push({reunion,seccion});await f.esperaLectura;const p=structuredClone(f.cp);p.admin=f.actor===0;p.desde=desde||p.desde;p.hasta=hasta||p.hasta;p.captura=reunion?structuredClone(f.captura):null;p.historial_puntos=f.captura.integrantes.map(u=>({...u,reunion:'meeting-1',fecha:'2026-10-16',reunion_nombre:'Regular',puntos:5}));if(p.captura){p.captura.version_reunion=f.meeting.version;p.captura.guardada=f.captura.version>0;p.captura.puede_reabrir=!!f.captura.puntaje_cerrado;p.captura.cerrada ||= !!f.captura.puntaje_cerrado;}
if(f.actor===2&&f.cobro&&p.captura)Object.assign(p,{capitan_captura:false,cobro_capitan:f.cobro,cobros_en_revision:f.enRevision||[]});if(!p.admin){p.criterios=[];p.resultados.individual=[];p.anual=null;if(p.captura){p.captura.cerrada=true;p.captura.solo_lectura=true;p.captura.integrantes=p.captura.integrantes.filter(u=>u.id_unidad===f.users[f.actor].unidad);}}
p.destacados_anual={destacados:p.resultados.destacados};p.destacados_periodo={destacados:p.resultados.destacados};p.periodo_actual=f.sinPeriodoActual?null:{nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-31',cerrado:!!f.periodoActualCerrado};if(f.sinPeriodo)p.periodo_captura=null;
p.publicacion=f.cp.cortes.length||p.ciclo_finalizado?{nombre:p.ciclo_finalizado?'Ciclo 2026':'Octubre',desde:p.desde,hasta:p.hasta,anual:!!p.ciclo_finalizado,publicado_hasta:f.publicacionHasta||new Date(Date.now()+86400000).toISOString()}:null;
if(p.publicacion)p.publicados={unidades:p.resultados.unidades,top_ordenado:[{id_usuario:f.users[1].id_usuario,nombre:'Ana Pérez',puntos:20}],consejeros:[{id_usuario:f.users[3].id_usuario,nombre:'Laura Mendoza',puntos:15}]};if(f.porPeriodo){p.periodos_ciclo=[{id:'sep',nombre:'Septiembre',desde:'2026-09-01',hasta:'2026-09-30',cerrado:true},{id:'oct',nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-31',cerrado:false},{id:'nov',nombre:'Noviembre',desde:'2026-11-01',hasta:'2026-11-30',cerrado:false}];p.unidades_compiten=['Diamante','Zafiro'];p.ciclo_finalizado=false;if(p.admin)p.resumen_anual=[{id:'z',nombre:'Zafiro',total:230,periodos:{sep:100,oct:130}},{id:'u',nombre:'Diamante',total:210,periodos:{sep:120,oct:90}}];}return p;}
export async function guardarCompetencia(id,accion,datos){f.intentos ||= [];f.intentos.push({id,accion,datos});await f.esperaEscritura;if(accion==='capitan_cobrar'&&f.actor===2&&f.cobro){if(f.cortarCobro){f.cortarCobro=false;f.cobrosHechos=[...(f.cobrosHechos||[]),id];for(const p of datos.pagos)f.cp.finanzas.cargos.find(u=>u.id_usuario===p.id_usuario).pagado=1000;throw new Error('Failed to fetch');}if((f.cobrosHechos||[]).includes(id))return;f.cobrosHechos=[...(f.cobrosHechos||[]),id];for(const p of datos.pagos)f.cp.finanzas.cargos.find(u=>u.id_usuario===p.id_usuario).pagado=1000;return;}if(f.fallar){f.fallar=false;throw new Error('Sin confirmación');}if(f.actor!==0)throw new Error('Solo directiva');f.ultimaOperacion={id,accion,datos};if(['captura','unidad_integrada'].includes(accion)&&datos.version_reunion!==f.meeting.version)throw {code:'40001',message:'Cambió el pase'};if(['captura','unidad_integrada'].includes(accion)){f.captura.version++;for(const u of f.captura.integrantes)u.cumplidos=datos.integrantes.find(i=>i.id_usuario===u.id_usuario)?.cumplidos||u.cumplidos;f.captura.extras=datos.extras;f.cp.reuniones[0].guardada=true;if(accion==='unidad_integrada'){f.captura.unidades_guardadas=[...new Set([...(f.captura.unidades_guardadas||[]),datos.unidad])];for(const a of datos.asistencias)f.captura.integrantes.find(u=>u.id_usuario===a.id_usuario).asistencia=a.estado;f.meeting.version++;for(const pago of datos.pagos){f.cp.finanzas.ingresos.push(pago);f.cp.finanzas.integrantes.find(u=>u.id_usuario===pago.id_usuario).version++;f.cp.finanzas.cargos.find(u=>u.id_usuario===pago.id_usuario).pagado+=pago.importe;}}}if(accion==='cerrar_integrada'||accion==='cerrar_puntajes'||accion==='reabrir_puntajes'){f.captura.puntaje_cerrado=accion!=='reabrir_puntajes';f.captura.version++;f.cp.reuniones[0].puntaje_cerrado=f.captura.puntaje_cerrado;}if(accion==='criterios'){for(const k of datos.criterios){let v=f.cp.criterios.find(c=>c.id===k.id);if(v)Object.assign(v,k);else f.cp.criterios.push({...k,id:'nuevo',fuente:'manual'});}f.cp.version_config++;}if(accion==='finalizar_ciclo'){f.cp.ciclo_finalizado=true;f.captura.cerrada=true;}if(accion==='reabrir_ciclo'){f.cp.ciclo_finalizado=false;f.captura.cerrada=false;f.cp.cortes=[];}if(accion==='reabrir_corte'){f.cp.cortes=[];f.cp.periodos[0].corte=null;f.captura.cerrada=false;}if(accion==='periodo')f.cp.periodos.push({...datos,id:'periodo',corte:null});if(accion==='finalizar'){f.cp.periodos[0].corte='corte';f.cp.cortes.push({...f.cp.periodos[0],id:'corte'});f.captura.cerrada=true;}}
`;
const periodosMock=`const f=window.fixture;
export async function obtenerPeriodosCiclo(id){(f.lecturas||=[]).push({seccion:'cortes'});await f.esperaLectura;const p=structuredClone(f.cp);p.vigente=id!=='anterior';p.id_ciclo=id||'ciclo';p.anio=p.vigente?2026:2025;p.ciclos=[{id_ciclo:'ciclo',anio:2026,es_activo:true},{id_ciclo:'anterior',anio:2025,es_activo:false}];p.integrantes=(p.vigente?f.users.slice(0,2):f.users.slice(2,3)).map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,rol:u.rol,activo:true,inscrito:true,fecha_incorporacion:p.anio+'-01-01',unidad:p.vigente?'Diamante':'Unidad histórica',clase:'Amigo'}));p.catalogo_integrantes=f.users.map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,activo_club:true}));if(!p.vigente)p.periodos=[];if(f.sinCiclo){p.id_ciclo=null;p.vigente=false;p.ciclos=[];p.periodos=[];p.ciclo_finalizado=false;}return p;}
export async function consultarPeriodoArchivado(id){return previsualizarPeriodo(id);}

export async function previsualizarPeriodo(id){const p=f.cp.periodos.find(p=>p.id===id);return {periodo:id,id_ciclo:'ciclo',nombre:p?.nombre||'Ciclo 2026',desde:p?.desde||'2026-01-01',hasta:p?.hasta||'2026-12-31',hasta_prevista:p?.hasta,anual:!id,anticipado:false,resultados:{...f.cp.resultados,consejeros:[]},ganadores:{},pendientes:[],puede_cerrar:!(!id&&f.cp.periodos.some(p=>!p.corte)),bloqueo:!id&&f.cp.periodos.some(p=>!p.corte)?'Cierra todos los periodos':null,revision:'preview'};}
export async function obtenerNotificacionesResultados(){return structuredClone((f.notis||(f.cp?.ciclo_finalizado?[{id:'11111111-1111-4111-8111-111111111111',nombre:'Ciclo 2026',vigente:true,anual:true,creado_en:new Date().toISOString(),ganadores:{}}]:[])).map(p=>({...p,vista:!!f.vistos?.[f.actor+':'+p.id],leida:!!f.leidos?.[f.actor+':'+p.id]})));}
export async function obtenerResultadoPublicado(id){return {...(f.notis?.find(p=>p.id===id)||{nombre:'Ciclo 2026',anual:true}),resultados:{individual:[{nombre:'Ana Pérez',puntos:20},{nombre:'Daniel Torres',puntos:20}],consejeros:[],unidades:[]}};}
export async function marcarResultado(id,tipo){const key=f.actor+':'+id;const mapa=tipo==='aviso'?(f.vistos||={}):(f.leidos||={});if(tipo==='aviso'&&mapa[key])return false;mapa[key]=true;return true;}
`;
const mocks={'/js/services/ciclo.js':`export function invalidarCiclo(){}export async function obtenerEstadoCiclo(){if(window.fixture.ciclo==='error')throw new Error('Sin respuesta');return window.fixture.ciclo||{situacion:'vigente',finalizado:false,id_ciclo:'ciclo',anio:2026,anio_actual:2026,hoy:'2026-10-16',periodos:[{id:'oct',nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-31',cerrado:false}]};}`,'/js/services/organizacion.js':`export async function guardarOrganizacion(accion,datos){window.fixture.cicloCreado={accion,datos};}export async function obtenerOrganizacion(){return {};}`, '/js/services/periodos.js':periodosMock,'/js/services/cuotas.js':`export async function verificarCuenta(id){if(id!=='auth-'+window.fixture.actor)throw new Error('Cuenta incorrecta');}export async function enviarCuota(o){window.fixture.ultimoAbono=o;}export async function obtenerCobrosPorRevisar(){return structuredClone(window.fixture.revision||[]);}export async function resolverCobro(id,accion){(window.fixture.resueltos||=[]).push([id,accion]);window.fixture.revision=window.fixture.revision.filter(c=>c.id!==id);}export async function obtenerCuotas(){await window.fixture.esperaLectura;return {epoca:'epoca',id_ciclo:'ciclo',periodos:[],cargos:[],integrantes:[{id_usuario:'d0000000-0000-4000-8000-000000000003',nombre:'Ana Pérez',unidad:'Diamante',id_unidad:'u',version:1,saldo:0}],ingresos:[],aplicaciones:[],bitacora:[]};}`, '/js/services/competencia.js':competencia+`export async function obtenerPublicacion(){return window.fixture.cp?.cortes.length?{nombre:'Octubre',publicado_hasta:new Date(Date.now()+86400000).toISOString()}:null;}export async function obtenerPuntajeUnidad(){return null;}export async function obtenerPuntajePerfil(){return {nombre:'Octubre',desde:'2026-10-01',hasta:'2026-10-16',puntos:20};}`,'/js/services/asistencias.js':attendance,'/js/lib/supabase.js':lib,'/js/services/auth.js':auth,'/js/services/catalogo.js':catalogo,'/js/services/integrantes-admin.js':admin};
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
await send('Page.enable');await send('Runtime.enable');await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await send('Page.navigate',{url:'http://127.0.0.1:8100/#login'});await waitFor("document.getElementById('panelLogin')&&!document.getElementById('panelLogin').hidden");
await evaluate('fixture.emit(0)');await waitFor("!document.getElementById('inicio').hidden");
assert.equal(await evaluate("document.getElementById('vistaCompetencia')"),null);
assert.equal(await evaluate("document.querySelectorAll('#inicio a[href=\"#cuotas\"]').length"),0);
assert.equal(await evaluate("document.getElementById('inicioPuntos').getAttribute('href')"),'#competencia/puntaje');
assert.equal(await evaluate("document.getElementById('inicioPuntosTexto').textContent"),'Asignar puntos');
await evaluate("location.hash='competencia/puntaje'");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.querySelectorAll('#vistaCompetencia > .cp-menu .cp-tarjeta').length===3"),true);
await evaluate("fixture.sinPeriodo=true;window.dispatchEvent(new Event('online'))");await waitFor("document.getElementById('cpFaltaPeriodo')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.getElementById('cpGuardar')"),null);
assert.equal(await evaluate("document.querySelector('#cpFaltaPeriodo a').getAttribute('href')"),'#periodos/'+await evaluate('fixture.captura.fecha'));
await shot('periodo-obligatorio');
// «Crear periodo» abre el formulario con las fechas que faltan.
await evaluate("fixture.fechaLibre='2026-12-12';location.hash='periodos/'+fixture.fechaLibre");await waitFor("location.hash==='#periodos'&&document.getElementById('peCrear').open");
assert.deepEqual(await evaluate("['cpCorteNombre','cpCorteDesde','cpCorteHasta'].map(id=>document.getElementById(id).value)"),['Diciembre','2026-12-01','2026-12-31']);
await evaluate("document.querySelector('#peCrear [data-pe-cerrar]').click();location.hash='competencia/puntaje'");await waitFor("!document.getElementById('cpPuntaje').hidden&&document.getElementById('cpFaltaPeriodo')&&!document.getElementById('cpCampos').disabled");
await evaluate("fixture.sinPeriodo=false;window.dispatchEvent(new Event('online'))");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");

assert.equal(await evaluate("document.querySelectorAll('[data-cp-sub]').length"),0);assert.equal(await evaluate("document.getElementById('cpPorCriterio').getAttribute('aria-pressed')"),'true');assert.equal(await evaluate("document.getElementById('cpPorReunion').getAttribute('aria-pressed')"),'false');
assert.equal(await evaluate("document.getElementById('cpExtraForm').hidden"),false);
await evaluate("window.dispatchEvent(new Event('online'))");await waitFor("!document.getElementById('cpCampos').disabled&&document.getElementById('cpConexion').dataset.pendientes==='0'");
assert.equal(await evaluate("[...document.querySelectorAll('#cpMatriz tbody tr')].filter(r=>r.querySelector('select').value==='falta').every(r=>[...r.querySelectorAll('input')].every(i=>i.disabled))"),true);
await evaluate("const a=document.querySelector('#cpMatriz select');a.value='asistencia';a.dispatchEvent(new Event('change'))");
await evaluate("Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>false});document.querySelector('.cp-matriz input').click();document.querySelector('.cp-matriz input[aria-label^=\"Dinero recibido\"]').click();document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("fixture.captura.version"),0);
await evaluate("Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>true});window.dispatchEvent(new Event('online'))");await waitFor("fixture.captura.version===1&&!document.getElementById('cpCampos').disabled");assert.equal(await evaluate('fixture.cp.finanzas.ingresos.length'),1);assert.equal(await evaluate("document.getElementById('cpGuardar').classList.contains('cp-guardado')"),true);
assert.ok(await evaluate("document.querySelector('#cpMatriz tfoot').textContent.includes('5')"));
// Un fallo de conexión conserva el mismo UUID y una sola captura pendiente.
await evaluate("fixture.fallar=true;document.querySelector('.cp-matriz input').click()");assert.equal(await evaluate("document.getElementById('cpGuardar').classList.contains('cp-guardado')"),false);await evaluate("document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("fixture.captura.version"),1);
await evaluate("window.dispatchEvent(new Event('online'))");await waitFor("fixture.captura.version===2&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("fixture.intentos.at(-1).id===fixture.intentos.at(-2).id"),true);
// Un pase modificado por otra persona exige revisar, sin perder el intento local.
await evaluate("Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>false});document.querySelector('.cp-matriz input').click();document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&!document.getElementById('cpCampos').disabled");
await evaluate("fixture.meeting.version++;Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>true});window.dispatchEvent(new Event('online'))");await waitFor("document.getElementById('cpPendientes').textContent.includes('Cambió el pase')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("fixture.captura.version"),2);
await evaluate("document.querySelector('#cpPendientes button').click()");await waitFor("document.getElementById('cpPendientes').hidden&&!document.getElementById('cpCampos').disabled");
await evaluate("document.getElementById('cpPorReunion').click()");await waitFor("!document.getElementById('cpCampos').disabled && !!document.querySelector('#cpHistorialPuntos tfoot')");assert.equal(await evaluate("document.getElementById('cpHistorialPuntos').hidden"),false);assert.ok(await evaluate("document.querySelector('#cpHistorialPuntos tfoot')!==null"));await shot('puntos-por-reunion');
await evaluate("document.getElementById('cpPorCriterio').click()");await waitFor("!document.getElementById('cpCampos').disabled && !!document.getElementById('cpGuardar')");await shot('puntos-criterios-extras');
assert.equal(await evaluate("document.getElementById('cpEstadoPuntaje').textContent"),'Guardado ✓');
assert.equal(await evaluate("document.getElementById('cpCerrar').disabled"),false);
await evaluate("document.getElementById('cpCerrar').click()");await waitFor("document.getElementById('cpReabrir')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.getElementById('cpEstadoPuntaje').textContent"),'Puntaje cerrado ✓');
assert.equal(await evaluate("document.getElementById('cpGuardar')"),null);
await shot('puntaje-cerrado');
await evaluate("document.getElementById('cpReabrir').click()");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
await evaluate("location.hash='asistencias'");await waitFor("location.hash==='#competencia/puntaje'&&!document.getElementById('vistaCompetencia').hidden&&!document.getElementById('cpCampos').disabled");assert.equal(await evaluate("document.getElementById('vistaAsistencias')"),null);
await evaluate("location.hash='cuotas'");await waitFor("!document.getElementById('cpFinanzas').hidden&&!document.getElementById('cuVistaHistorial').hidden");assert.equal(await evaluate("document.getElementById('cpAdminNav').hidden"),false);assert.equal(await evaluate("document.querySelector('[data-cp-tab=finanzas]').getAttribute('aria-pressed')"),'true');
assert.deepEqual(await evaluate("['cuPorUnidad','cuPorIntegrante'].map(id=>{const s=getComputedStyle(document.getElementById(id));return [s.color,s.backgroundColor]})"),[['rgb(255, 255, 255)','rgb(23, 59, 112)'],['rgb(23, 59, 112)','rgba(0, 0, 0, 0)']]);
await evaluate("document.getElementById('cuPorIntegrante').click()");
await waitFor("getComputedStyle(document.getElementById('cuPorIntegrante')).backgroundColor==='rgb(23, 59, 112)'");
assert.equal(await evaluate("getComputedStyle(document.getElementById('cuPorIntegrante')).backgroundColor"),'rgb(23, 59, 112)');
assert.equal(await evaluate("getComputedStyle(document.getElementById('cuPorUnidad')).color"),'rgb(23, 59, 112)');
assert.equal(await evaluate("location.hash"),'#administracion/finanzas');
// Cobros de capitanes que Directiva debe resolver.
assert.equal(await evaluate("document.getElementById('cuRevision').hidden"),true);
await evaluate("fixture.revision=[{id:'r1',id_usuario:fixture.users[1].id_usuario,nombre:'Ana Pérez',importe:1000,motivo:'fuera_plazo',reunion:'Reunión regular',fecha:'2026-10-10',cobro:'Daniel Torres',ya_pagada:false},{id:'r2',id_usuario:fixture.users[2].id_usuario,nombre:'Daniel Torres',importe:1000,motivo:'reunion_cerrada',reunion:'Reunión regular',fecha:'2026-10-10',cobro:'Daniel Torres',ya_pagada:true}];location.hash='inicio'");
await waitFor("document.getElementById('inicioAvisos').textContent.includes('2 cobros de capitanes por revisar')");
await evaluate("document.querySelector('#inicioAvisos a[href=\"#administracion/finanzas\"]').click()");await waitFor("document.querySelectorAll('.cu-revision').length===2&&!document.getElementById('vistaCuotas').hidden");await shot('cobros-por-revisar');
await evaluate("document.querySelector('[data-cobro=r1] button').click()");await waitFor("document.querySelectorAll('.cu-revision').length===1&&document.getElementById('cuEstado').textContent==='Pago registrado.'");
await evaluate("window.confirm=()=>true;document.querySelectorAll('[data-cobro=r2] button')[1].click()");await waitFor("document.getElementById('cuRevision').hidden");
assert.deepEqual(await evaluate('fixture.resueltos'),[['r1','aplicar'],['r2','descartar']]);
assert.equal(await evaluate("document.querySelector('#vistaCompetencia h1').textContent"),'Administración');
assert.equal(await evaluate("document.querySelector('#vistaCompetencia > .cp-menu').hidden"),true);
assert.equal(await evaluate("document.getElementById('panelAdministracion').getAttribute('aria-current')"),'page');
await shot('historial-financiero-integrado');
await evaluate("document.getElementById('cuPorIntegrante').click();document.querySelector('#cuIntegrantes button').click();document.getElementById('cuAbono').click()");
assert.equal(await evaluate("document.getElementById('cuDialogo').open"),true);
assert.ok(await evaluate("document.getElementById('cuTitulo').textContent.startsWith('Registrar abono')"));
await evaluate("document.getElementById('cuMonto').value='50';document.getElementById('cuFormulario').requestSubmit()");
await waitFor("!!fixture.ultimoAbono && !document.getElementById('cuDialogo').open");
assert.equal(await evaluate("fixture.ultimoAbono.datos.importe"),5000);
await evaluate("document.querySelector('[data-cp-tab=criterios]').click()");await waitFor("!document.getElementById('cpCriterios').hidden&&!document.getElementById('cpCampos').disabled");assert.equal(await evaluate("document.getElementById('cpFinanzas').hidden"),true);assert.equal(await evaluate("document.querySelector('[data-cp-tab=criterios]').getAttribute('aria-pressed')"),'true');
await evaluate("location.hash='consultar'");await waitFor("!document.getElementById('directorio').hidden");assert.equal(await evaluate("getComputedStyle(document.querySelector('.integrante-avatar')).color"),'rgb(255, 255, 255)');
assert.equal(await evaluate("getComputedStyle(document.querySelector('a[href=\"#perfil/'+fixture.users[0].id_usuario+'\"] .integrante-nombre')).color"),'rgb(17, 17, 17)');
assert.equal(await evaluate("document.getElementById('panelPeriodos').hidden"),false);
await evaluate("location.hash='competencia/cortes'");await waitFor("!document.getElementById('cpCortes').hidden&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.getElementById('panelPeriodos').getAttribute('aria-current')"),'page');
assert.equal(await evaluate("document.querySelector('#vistaCompetencia h1').textContent"),'Periodos');
assert.equal(await evaluate("document.getElementById('cpAdminNav').hidden"),true);
await shot('periodos-modulo');
await evaluate("document.getElementById('peTabIntegrantes').click()");assert.equal(await evaluate("document.querySelectorAll('#peMiembrosTabla tbody tr').length"),2);await shot('ciclo-integrantes');
await evaluate("document.getElementById('peCiclo').value='anterior';document.getElementById('peCiclo').dispatchEvent(new Event('change'))");await waitFor("!document.getElementById('cpCampos').disabled&&document.getElementById('peMiembrosTabla').textContent.includes('Unidad histórica')");assert.equal(await evaluate("document.querySelectorAll('#peMiembrosTabla tbody tr').length"),1);assert.equal(await evaluate("document.getElementById('peNuevo').hidden"),true);
await evaluate("document.getElementById('peCiclo').value='ciclo';document.getElementById('peCiclo').dispatchEvent(new Event('change'))");await waitFor("!document.getElementById('cpCampos').disabled&&document.querySelectorAll('#peMiembrosTabla tbody tr').length===2");
await evaluate("document.getElementById('peNuevoCiclo').click();document.getElementById('peCopiar').click()");assert.equal(await evaluate("document.querySelectorAll('#peSeleccion input:checked').length"),2);await shot('nuevo-ciclo-ventana');await evaluate("document.querySelector('#peCicloDialogo [data-pe-cerrar]').click();document.getElementById('peTabPeriodos').click()");


await evaluate("document.getElementById('peNuevo').click();document.getElementById('cpCorteNombre').value='Servicio y amistad';document.getElementById('cpCorteDesde').value='2026-10-01';document.getElementById('cpCorteHasta').value='2026-10-16';document.getElementById('cpCortar').requestSubmit()");await waitFor("fixture.cp.periodos.length===1&&!document.getElementById('cpCampos').disabled");
await evaluate("document.getElementById('peNuevo').click();document.getElementById('cpCorteNombre').value='Otro';document.getElementById('cpCorteDesde').value='2026-10-01';document.getElementById('cpCorteHasta').value='2026-10-20';document.getElementById('cpCortar').requestSubmit()");
assert.equal(await evaluate("document.getElementById('peCrearError').textContent.includes('superponen')"),true);
assert.equal(await evaluate("fixture.cp.periodos.length"),1);
await shot('periodo-fechas-conflicto');
await evaluate("document.querySelector('#peCrear [data-pe-cerrar]').click()");
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('periodos-mobile');assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
await evaluate("[...document.querySelectorAll('#cpCortesLista button')].find(b=>b.textContent==='Finalizar').click()");await waitFor("!document.getElementById('peConfirmar').hidden");await shot('periodos-previa');await evaluate("document.getElementById('peConfirmar').click()");await waitFor("fixture.cp.cortes.length===1&&!document.getElementById('cpCampos').disabled");
await evaluate("[...document.querySelectorAll('#cpCortesLista button')].find(b=>b.textContent==='Reabrir').click()");await waitFor("fixture.cp.cortes.length===0&&!document.getElementById('cpCampos').disabled");
await evaluate("[...document.querySelectorAll('#cpCortesLista button')].find(b=>b.textContent==='Finalizar').click()");await waitFor("!document.getElementById('peConfirmar').hidden");await evaluate("document.getElementById('peConfirmar').click()");await waitFor("fixture.cp.cortes.length===1&&!document.getElementById('cpCampos').disabled");
await evaluate("document.getElementById('cpFinalizarCiclo').click()");await waitFor("!document.getElementById('peConfirmar').hidden");await evaluate("document.getElementById('peConfirmar').click()");await waitFor("fixture.cp.ciclo_finalizado&&!document.getElementById('cpCampos').disabled");
await evaluate("location.hash='competencia/resultados'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpResultados').hidden");
assert.equal(await evaluate("!!document.querySelector('#cpPeriodo option[value=anual]')"),true);
await waitFor("document.getElementById('cpRanking').textContent.includes('Ciclo 2026')");
await evaluate("location.hash='administracion/cortes'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpCortes').hidden");
await evaluate("document.getElementById('cpFinalizarCiclo').click()");await waitFor("!fixture.cp.ciclo_finalizado&&!document.getElementById('cpCampos').disabled");
await evaluate("location.hash='competencia/resultados'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpResultados').hidden");
assert.equal(await evaluate("!!document.querySelector('#cpPeriodo option[value=anual]')"),true);
await evaluate("document.getElementById('cpPeriodo').value='anual';document.getElementById('cpPeriodo').dispatchEvent(new Event('change'))");
assert.equal(await evaluate("document.getElementById('cpRanking').textContent.includes('al cerrar el ciclo')"),false);
assert.equal(await evaluate("document.querySelector('#cpRanking tbody').textContent.includes('40')"),true);
await evaluate("fixture.cp.periodos.push({id:'periodo-pasado',nombre:'Periodo pasado',desde:'2026-01-01',hasta:'2026-01-31',corte:'cerrado'});location.hash='competencia/puntaje'");
await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpPuntaje').hidden");
await evaluate("location.hash='competencia/resultados'");
await waitFor("!document.getElementById('cpCampos').disabled&&!!document.querySelector('#cpPeriodo option[value=periodo-pasado]')");
await evaluate("document.getElementById('cpPeriodo').value='periodo-pasado';document.getElementById('cpPeriodo').dispatchEvent(new Event('change'))");
await waitFor("!document.getElementById('cpCampos').disabled&&!!document.querySelector('#cpRanking tbody')");
assert.equal(await evaluate("document.querySelector('#cpRanking tbody').textContent.includes('Diamante')"),true);
await evaluate("fixture.cp.periodos=fixture.cp.periodos.filter(p=>p.id!=='periodo-pasado')");

await evaluate("document.getElementById('cpPeriodo').value='actual';document.getElementById('cpPeriodo').dispatchEvent(new Event('change'))");
await waitFor("!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.getElementById('cpRanking').textContent.includes('Ciclo 2026')"),false);
await evaluate("location.hash='competencia/puntaje'");await waitFor("!document.getElementById('cpCampos').disabled&&!!document.getElementById('cpGuardar')");
await evaluate("fixture.users[2].clase='Amigo';fixture.users[4].clase='Compañero';fixture.cp.resultados.destacados=[fixture.users[4],fixture.users[1],fixture.users[2]].map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido}));fixture.emit(2)");await waitFor("!document.getElementById('cpCampos').disabled&&document.getElementById('cpGuardar')===null&&document.querySelector('.cp-matriz')");
assert.equal(await evaluate("document.querySelectorAll('.cp-matriz tbody tr').length"),2);assert.equal(await evaluate("[...document.querySelectorAll('.cp-matriz input')].every(e=>e.disabled)"),true);
assert.equal(await evaluate("document.getElementById('panelPeriodos').hidden"),true);
assert.equal(await evaluate("document.getElementById('panelAdministracion').hidden"),true);assert.equal(await evaluate("!document.querySelector('#vistaCompetencia [data-competencia-enlace=cuotas]')"),true);
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('lectura-unidad-mobile');assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);

// Capitán: cobra sin lista y sin señal, se envía una sola vez y ve lo que registran otros.
const ficha=()=>evaluate("[...document.querySelectorAll('#cpMatriz tbody tr')].map(tr=>{const i=tr.querySelector('input[aria-label^=\"Dinero\"]');return i&&[i.getAttribute('aria-label').slice(17),i.checked,i.disabled,tr.querySelector('td small')?.hidden===false?tr.querySelector('td small').textContent:'']}).filter(Boolean)");
const conectado=v=>evaluate(`Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>${v}});window.dispatchEvent(new Event('${v?'online':'offline'}'))`);
const ticks=()=>evaluate('Promise.all(fixture.cada30.map(f=>f())).then(()=>null)');
const listo="!document.getElementById('cpCampos').disabled&&!!document.querySelector('.cp-matriz')";
await evaluate("{const hoy=new Intl.DateTimeFormat('sv-SE',{timeZone:'America/Mexico_City'}).format(new Date());fixture.cobro={desde:hoy,hasta:'2099-12-31'};fixture.integrantesPrevios=structuredClone(fixture.captura.integrantes);fixture.cargosPrevios=structuredClone(fixture.cp.finanzas.cargos);for(const u of fixture.captura.integrantes){u.asistencia=null;if(u.id_unidad===fixture.users[2].unidad&&!u.cobra){u.cobra=true;fixture.cp.finanzas.cargos.push({id_usuario:u.id_usuario,periodo:'periodo',importe:1000,pagado:0});}}for(const c of fixture.cp.finanzas.cargos)c.pagado=0;fixture.intentos=[];location.hash='inicio'}");await waitFor("!document.getElementById('inicio').hidden");
await evaluate("location.hash='competencia/puntaje'");await waitFor(listo+"&&!!document.getElementById('cpCobrar')");
assert.deepEqual((await ficha()).map(f=>f.slice(1)),[[false,false,''],[false,false,'']]);
assert.equal(await evaluate("[...document.querySelectorAll('#cpMatriz select')].every(s=>s.disabled&&s.selectedOptions[0].textContent==='Pendiente')"),true);
await evaluate("document.getElementById('cpCobrar').click()");assert.equal(await evaluate("document.getElementById('cpMensaje').textContent"),'Marca a quién le cobraste.');
assert.equal(await evaluate("document.querySelector('#cpMatriz input[aria-label^=Dinero]').getBoundingClientRect().right<innerWidth"),true);await shot('capitan-cobro');
await conectado(false);await waitFor(listo);
await evaluate("document.querySelector('#cpMatriz input[aria-label^=Dinero]').click();document.getElementById('cpCobrar').click()");
await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&"+listo);
assert.deepEqual((await ficha())[0].slice(1),[true,true,'Por enviar']);assert.equal(await evaluate('fixture.intentos.length'),0);await shot('capitan-cobro-sin-senal');assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);
// Se confirma en el servidor pero la respuesta se pierde: el reintento usa el mismo identificador.
await evaluate('fixture.cortarCobro=true');await conectado(true);await waitFor("fixture.intentos.length===1&&"+listo);
await conectado(true);await waitFor("fixture.intentos.length===2&&document.getElementById('cpConexion').dataset.pendientes==='0'&&"+listo);
assert.equal(await evaluate("fixture.intentos[0].id===fixture.intentos[1].id&&fixture.intentos[1].datos.pagos.length===1&&!('version' in fixture.intentos[1].datos.pagos[0])"),true);
assert.deepEqual((await ficha())[0].slice(1),[true,true,'']);
// Otro capitán o Directiva registran: la pantalla cambia sola, salvo con marcas sin guardar.
await evaluate("document.querySelectorAll('#cpMatriz input[aria-label^=Dinero]')[1].click();fixture.cp.finanzas.cargos.forEach(c=>c.pagado=1000)");await ticks();assert.equal((await ficha())[1][2],false);
await evaluate("document.querySelectorAll('#cpMatriz input[aria-label^=Dinero]')[1].click()");await ticks();await waitFor("[...document.querySelectorAll('#cpMatriz input[aria-label^=Dinero]')].every(i=>i.checked&&i.disabled)");
// En revisión no se vuelve a cobrar. Desde Inicio también se envía lo pendiente.
await evaluate("fixture.cp.finanzas.cargos.forEach(c=>c.pagado=0);fixture.enRevision=[fixture.captura.integrantes.find(u=>u.id_unidad===fixture.users[2].unidad&&u.id_usuario!==fixture.users[2].id_usuario).id_usuario]");await ticks();await waitFor("document.getElementById('cpMatriz').textContent.includes('En revisión')");
await conectado(false);await waitFor(listo);await evaluate("[...document.querySelectorAll('#cpMatriz input[aria-label^=Dinero]')].find(i=>!i.disabled).click();document.getElementById('cpCobrar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&"+listo);
await evaluate("location.hash='inicio'");await waitFor("document.getElementById('inicioAvisos').textContent.includes('1 registro guardado')");
await conectado(true);await waitFor("fixture.intentos.length===3&&!document.getElementById('inicioAvisos').textContent.includes('por enviar')");
await evaluate("fixture.cobro=null;fixture.enRevision=null;fixture.captura.integrantes=fixture.integrantesPrevios;fixture.cp.finanzas.cargos=fixture.cargosPrevios");
await evaluate("location.hash='competencia/resultados'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpResultados').hidden");assert.equal(await evaluate("document.querySelectorAll('.cp-destacado strong').length"),3);
assert.deepEqual(await evaluate("[...document.querySelectorAll('.cp-top-clase h3')].map(e=>e.textContent)"),[]);assert.deepEqual(await evaluate("[...document.querySelectorAll('.cp-destacado strong')].map(e=>e.textContent).sort()"),['Ana Pérez','Daniel Torres','Otro Integrante']);assert.equal(await evaluate("getComputedStyle(document.querySelector('.cp-top-lista')).gridTemplateColumns.split(' ').length"),2);assert.equal(await evaluate("document.querySelectorAll('#cpDesde,#cpHasta,#cpEstadisticas,#inicioTomarAsistencia,.cp-destacado .cp-avatar').length"),0);await shot('top-permanente-mobile');assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);
assert.equal(await evaluate("document.getElementById('cpRanking').textContent.includes('Destacados del año')"),false);
assert.equal(await evaluate("document.getElementById('cpFiltro').hidden"),true);
await evaluate("fixture.notis=[{id:'22222222-2222-4222-8222-222222222222',nombre:'Periodo publicado',vigente:true,anual:false,publicado_hasta:new Date(Date.now()+1800).toISOString()}];window.dispatchEvent(new Event('resultados-publicados'))");
await waitFor("!!document.querySelector('#cpRanking .re-clasificacion .cp-tabla')");
assert.equal(await evaluate("document.querySelectorAll('#cpRanking .cp-destacado').length"),0);
assert.equal(await evaluate("document.querySelectorAll('#cpRanking select').length"),0);
await waitFor("document.querySelectorAll('#cpRanking .cp-destacado').length===3");
assert.equal(await evaluate("document.querySelectorAll('#cpRanking .re-clasificacion').length"),0);
await evaluate("fixture.periodoActualCerrado=true;window.dispatchEvent(new Event('resultados-publicados'))");
await waitFor("!document.getElementById('cpCampos').disabled&&document.querySelectorAll('#cpRanking .cp-destacado').length===0");
await evaluate("fixture.periodoActualCerrado=false;fixture.sinPeriodoActual=true;window.dispatchEvent(new Event('resultados-publicados'))");
await waitFor("!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.querySelectorAll('#cpRanking .cp-destacados-periodo').length"),0);
await evaluate("fixture.sinPeriodoActual=false;fixture.notis=[]");

await evaluate("location.hash='periodos'");await waitFor("!document.getElementById('cpCampos').disabled&&document.getElementById('cpCortes').hidden");
assert.equal(await evaluate("document.getElementById('panelPeriodos').hidden"),true);
assert.notEqual(await evaluate("document.querySelector('#vistaCompetencia h1').textContent"),'Periodos');
await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");
assert.equal(await evaluate("document.getElementById('inicioPuntosTexto').textContent"),'Consultar puntos');
// Dos unidades se guardan sin red y se sincronizan en orden al volver.
await evaluate("fixture.emit(0);location.hash='competencia/puntaje'");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
await evaluate("window.dispatchEvent(new Event('online'))");await waitFor("!document.getElementById('cpCampos').disabled");
const versionInicial=await evaluate('fixture.captura.version');
await evaluate("Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>false});document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&!document.getElementById('cpCampos').disabled");
await evaluate("[...document.querySelectorAll('[data-cp-unidad]')].find(b=>b.getAttribute('aria-pressed')==='false').click();document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('2 registro')&&!document.getElementById('cpCampos').disabled");
await evaluate("Object.defineProperty(navigator,'onLine',{configurable:true,get:()=>true});window.dispatchEvent(new Event('online'))");await waitFor("document.getElementById('cpConexion').dataset.pendientes==='0'&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate('fixture.captura.version'),versionInicial+2);
// Una consulta en curso no impide salir y su respuesta tardía no toca la pantalla nueva.
const retener=tipo=>evaluate(`{fixture.${tipo}=new Promise(r=>{fixture.soltar=r;});fixture.lecturas=[];null}`);
const soltar=tipo=>evaluate(`{fixture.${tipo}=null;fixture.soltar();new Promise(r=>setTimeout(r,150))}`);
const alDirectorio=async caso=>{await evaluate("location.hash='consultar'");await waitFor("!document.getElementById('directorio').hidden");await soltar('esperaLectura');assert.deepEqual(await evaluate("[location.hash,document.getElementById('vistaCompetencia').hidden,!!document.querySelector('dialog[open]')]"),['#consultar',true,false],caso);};
for(const ruta of ['competencia/puntaje','competencia/resultados','administracion/criterios','administracion/finanzas','periodos']){
 await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");
 await retener('esperaLectura');await evaluate(`location.hash='${ruta}'`);await waitFor("fixture.lecturas.length>0&&document.getElementById('cpCampos').disabled");
 await alDirectorio(ruta);
}
// La respuesta vieja llega cuando Puntaje ya terminó de cargar.
await retener('esperaLectura');await evaluate("location.hash='periodos'");await waitFor("fixture.lecturas.length>0&&document.getElementById('cpCampos').disabled");
await evaluate("fixture.esperaLectura=null;location.hash='competencia/puntaje'");await waitFor("!document.getElementById('cpPuntaje').hidden&&document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
await soltar('esperaLectura');assert.deepEqual(await evaluate("[location.hash,document.querySelector('#vistaCompetencia h1').textContent,document.getElementById('cpCortes').hidden,!!document.getElementById('cpGuardar'),document.getElementById('cpCampos').disabled]"),['#competencia/puntaje','Competencia',true,true,false]);
// Navegar justo cuando termina la carga, antes de que llegue «hashchange», tampoco pierde el destino.
await evaluate("new MutationObserver((_,o)=>{const c=document.getElementById('cpCampos');if(c.disabled||document.getElementById('cpCortes').hidden)return;o.disconnect();location.hash='consultar';}).observe(document.getElementById('cpCampos'),{attributes:true,attributeFilter:['disabled']});location.hash='periodos'");
await waitFor("location.hash==='#consultar'&&!document.getElementById('directorio').hidden");
// Cuotas vuelve a consultar al recuperar la conexión: tampoco retiene.
await evaluate("location.hash='administracion/finanzas'");await waitFor("!document.getElementById('cpFinanzas').hidden&&!!document.querySelector('#cuMatriz *')&&!document.getElementById('cpCampos').disabled");await evaluate('new Promise(r=>setTimeout(r,150))');
await retener('esperaLectura');await evaluate("window.dispatchEvent(new Event('online'));new Promise(r=>setTimeout(r,100))");await alDirectorio('cuotas');
// Una escritura en curso sí retiene; confirmada, la recarga posterior ya no.
const retenido=async ruta=>{await evaluate("location.hash='inicio'");await waitFor(`location.hash==='#${ruta}'`);await evaluate('new Promise(r=>setTimeout(r,100))');assert.deepEqual(await evaluate("[location.hash,document.getElementById('inicio').hidden,document.getElementById('vistaCompetencia').hidden]"),['#'+ruta,true,false]);};
await evaluate("location.hash='competencia/puntaje'");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
const versionRetenida=await evaluate('fixture.captura.version');
await evaluate('fixture.intentos=[]');await retener('esperaEscritura');await evaluate("document.getElementById('cpGuardar').click()");await waitFor('fixture.intentos.length===1');
await retenido('competencia/puntaje');assert.equal(await evaluate('fixture.captura.version'),versionRetenida);
await evaluate("{const guardar=fixture.soltar;fixture.esperaEscritura=null;fixture.lecturas=[];fixture.esperaLectura=new Promise(r=>{fixture.soltar=r;});guardar();}");await waitFor('fixture.lecturas.length>0');
assert.equal(await evaluate('fixture.captura.version'),versionRetenida+1);await alDirectorio('recarga posterior al guardado');
// Lo mismo al enviar lo que se guardó sin señal.
await evaluate("location.hash='competencia/puntaje'");await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
await conectado(false);await waitFor("!document.getElementById('cpCampos').disabled");await evaluate("document.getElementById('cpGuardar').click()");await waitFor("document.getElementById('cpConexion').textContent.includes('1 registro')&&!document.getElementById('cpCampos').disabled");
await evaluate('fixture.intentos=[]');await retener('esperaEscritura');await conectado(true);await waitFor('fixture.intentos.length===1');
await retenido('competencia/puntaje');await soltar('esperaEscritura');await waitFor("document.getElementById('cpConexion').dataset.pendientes==='0'&&!document.getElementById('cpCampos').disabled");
assert.deepEqual(await evaluate('[fixture.captura.version,fixture.intentos.length]'),[versionRetenida+2,1]);
// Un formulario con cambios sigue preguntando antes de salir.
await evaluate("location.hash='periodos'");await waitFor("!document.getElementById('cpCortes').hidden&&!document.getElementById('cpCampos').disabled");
await evaluate("fixture.confirmar=window.confirm;window.confirm=()=>false;document.getElementById('peNuevo').click();document.getElementById('cpCorteNombre').value='A medias';document.getElementById('cpCortar').dispatchEvent(new Event('input'))");
await retenido('periodos');assert.equal(await evaluate("document.getElementById('peCrear').open"),true);
await evaluate("window.confirm=fixture.confirmar;document.querySelector('#peCrear [data-pe-cerrar]').click()");
// Un año con muchas reuniones sigue necesitando solamente listado + detalle seleccionado.
await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");
await evaluate("fixture.cp.reuniones.push(...Array.from({length:80},(_,i)=>({id:'extra-'+i,nombre:'Otra reunión',fecha:'2026-12-01',guardada:false})));fixture.lecturas=[];location.hash='competencia/puntaje'");
await waitFor("document.getElementById('cpGuardar')&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate('fixture.lecturas.length'),2);
assert.deepEqual(await evaluate('fixture.lecturas.map(x=>x.reunion)'),[null,'meeting-1']);
assert.equal(await evaluate("import('/js/services/competencia-local.js').then(m=>m.estadoCompetenciaLocal()).then(d=>Object.keys(d.competencia.capturas).length)"),1);
// Publicación en Inicio, empate, campana y aviso una sola vez por usuario.
await evaluate("fixture.notis=[{id:'22222222-2222-4222-8222-222222222222',nombre:'Servicio y amistad',creado_en:new Date().toISOString(),publicado_hasta:new Date(Date.now()+259200000).toISOString(),vigente:true,anual:false,ganadores:{conquistadores:[{nombre:'Ana Pérez'},{nombre:'Daniel Torres'}],consejeros:[{nombre:'Laura Mendoza'}],unidades:[{nombre:'Diamante'}]}}];location.hash='inicio'");
await waitFor("document.getElementById('reAnuncio').open");
assert.equal(await evaluate("document.querySelectorAll('#reAnuncio .re-reconocimiento:first-child strong').length"),1,'La unidad va primero');
assert.equal(await evaluate("document.querySelectorAll('#reAnuncio .re-reconocimiento:nth-child(2) strong').length"),2);
await shot('publicacion-reconocimientos');
assert.equal(await evaluate("!!document.querySelector('.inicio-aviso #inicioPublicacion')"),false);
assert.equal(await evaluate("!!document.querySelector('.inicio-principal #inicioPublicacion a[href^=\"#competencia/resultados/\"]')"),true);
await evaluate("document.querySelector('#reAnuncio a').click()");await waitFor("document.querySelector('#cpRanking .re-clasificacion .cp-tabla tbody tr')");assert.deepEqual(await evaluate("[...document.querySelectorAll('#cpRanking .re-clasificacion .cp-tabla:first-of-type tbody tr td:first-child')].map(e=>e.textContent)"),['1','1']);
assert.equal(await evaluate("document.getElementById('reAnuncio').open"),false);await shot('clasificacion-publicada-mobile');
await evaluate("document.getElementById('reDespues').click();location.hash='competencia/resultados'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpResultados').hidden");
await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");
assert.equal(await evaluate("document.getElementById('reAnuncio').open"),false);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});await shot('inicio-tarjeta-resultados');
await evaluate("document.getElementById('resultadosCampana').click()");await waitFor("document.getElementById('reNoLeidas').hidden");await shot('notificaciones-resultados');
await evaluate("document.getElementById('reNotificaciones').close();fixture.notis[0].vigente=false;fixture.notis[0].ganadores=null;window.dispatchEvent(new Event('resultados-publicados'))");await waitFor("document.querySelector('#inicioPublicacion .re-acceso h2').textContent==='Clasificación'");
assert.equal(await evaluate("document.getElementById('reLista').textContent.includes('Publicación terminada')"),true);
await evaluate("location.hash='administracion/ciclos'");await waitFor("!document.getElementById('cpCortes').hidden&&!document.getElementById('cpCampos').disabled");
assert.equal(await evaluate("document.querySelector('#vistaCompetencia h1').textContent"),'Periodos');
await evaluate("document.getElementById('peNuevoCiclo').click();document.getElementById('peCopiar').click();document.getElementById('peCicloForm').requestSubmit()");await waitFor("!!fixture.cicloCreado&&!document.getElementById('peCicloDialogo').open");assert.equal(await evaluate("fixture.cicloCreado.datos.integrantes.length"),2);assert.equal(await evaluate("fixture.cicloCreado.datos.anio"),2027);
// Competencia por periodo: selector, suma anual y vista sin puntos para integrantes.
await evaluate("fixture.porPeriodo=true;fixture.cp.ciclo_finalizado=false;location.hash='competencia/puntaje'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpPuntaje').hidden&&document.getElementById('cpPeriodoPuntaje').value==='oct'");
assert.deepEqual(await evaluate("[...document.getElementById('cpPeriodoPuntaje').options].map(o=>o.textContent)"),['Septiembre (cerrado)','Octubre (actual)','Noviembre','Sin periodo','Todo el año']);
await evaluate("{const s=document.getElementById('cpPeriodoPuntaje');s.value='nov';s.dispatchEvent(new Event('change'));}");await waitFor("document.getElementById('cpPuntaje').textContent.includes('Aún no hay reuniones en este periodo')");
await evaluate("{const s=document.getElementById('cpPeriodoPuntaje');s.value='oct';s.dispatchEvent(new Event('change'));}");await waitFor("!document.getElementById('cpCampos').disabled&&!!document.querySelector('.cp-matriz')");await shot('puntaje-por-periodo');
await evaluate("location.hash='competencia/resultados'");await waitFor("!document.getElementById('cpCampos').disabled&&!document.getElementById('cpResultados').hidden");
await evaluate("{const s=document.getElementById('cpPeriodo');s.value='anual';s.dispatchEvent(new Event('change'));}");await waitFor("!!document.getElementById('cpAnual')");
assert.deepEqual(await evaluate("[...document.querySelectorAll('#cpAnual tr')].map(r=>[...r.children].map(c=>c.textContent))"),[['Lugar','Unidad','Septiembre','Octubre (abierto)','Año'],['1','Zafiro','100','130','230'],['2','Diamante','120','90','210']]);await shot('resumen-anual');
await evaluate("fixture.emit(1)");await waitFor("location.hash&&document.querySelector('#saludoNombre')");await evaluate("location.hash='competencia/resultados'");await waitFor("!!document.querySelector('.cp-unidades-periodo li')&&!document.getElementById('cpCampos').disabled");
assert.deepEqual(await evaluate("[...document.querySelectorAll('.cp-unidades-periodo li')].map(e=>e.textContent)"),['Diamante','Zafiro']);assert.equal(await evaluate("!!document.getElementById('cpAnual')"),false);await shot('unidades-en-competencia');

// Sin ciclo: el integrante recibe el aviso y conserva Inicio.
await evaluate("fixture.ciclo={situacion:'sin_ciclo',finalizado:false,id_ciclo:null,anio:null,anio_actual:2026,hoy:'2026-10-16',periodos:[]};fixture.sinCiclo=true;location.hash='calendario'");await waitFor("location.hash==='#inicio'&&!document.getElementById('inicioCiclo').hidden");
assert.equal(await evaluate("document.getElementById('inicioCicloTitulo').textContent"),'La Directiva aún no ha abierto el ciclo 2026');assert.equal(await evaluate("document.getElementById('inicioCicloEnlace').hidden"),true);
// La Directiva debe crearlo antes de abrir las secciones que dependen del ciclo.
await evaluate("fixture.emit(0)");await evaluate("location.hash='inicio'");await waitFor("document.getElementById('inicioCicloTitulo').textContent==='No se ha abierto el ciclo 2026'&&!document.getElementById('inicioCicloEnlace').hidden");
assert.equal(await evaluate("document.getElementById('inicioNueva').hidden"),true);await shot('inicio-sin-ciclo');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('inicio-sin-ciclo-mobile');assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);await send('Emulation.setDeviceMetricsOverride',{width:1440,height:1000,deviceScaleFactor:1,mobile:false});
for(const ruta of ['calendario','competencia','organizacion']){
 await evaluate(`location.hash='inicio'`);await waitFor("!document.getElementById('inicio').hidden");
 await evaluate(`location.hash='${ruta}'`);await waitFor("location.hash==='#periodos'&&!document.getElementById('cpCampos').disabled&&!document.getElementById('cpCortes').hidden");
 // El formulario se ofrece en cada visita hasta que exista el ciclo.
 assert.equal(await evaluate("document.getElementById('peCicloDialogo').open"),true);
 if(ruta==='calendario')await shot('crear-ciclo-obligatorio');
 await evaluate("document.querySelector('#peCicloDialogo [data-pe-cerrar]').click()");
}
assert.equal(await evaluate("document.body.textContent.includes('Primero crea el ciclo 2026.')"),true);
await evaluate("document.getElementById('peNuevoCiclo').click()");
await evaluate("fixture.cicloCreado=null;document.getElementById('peCicloForm').requestSubmit()");await waitFor("!!fixture.cicloCreado");
assert.equal(await evaluate("fixture.cicloCreado.datos.meses"),true);assert.equal(await evaluate("fixture.cicloCreado.datos.anio>=2026"),true);
// Ciclo vencido: Calendario espera, Competencia permite terminar las capturas.
await evaluate("fixture.sinCiclo=false;fixture.ciclo={situacion:'vencido',finalizado:false,id_ciclo:'ciclo',anio:2026,anio_actual:2027,hoy:'2027-01-02',periodos:[]};location.hash='inicio'");await waitFor("document.getElementById('inicioCicloTitulo').textContent==='Falta cerrar el ciclo 2026'");
// Un destino elegido mientras se consulta el ciclo gana al desvío.
await evaluate("{const ciclo=fixture.ciclo;Object.defineProperty(fixture,'ciclo',{configurable:true,get(){Object.defineProperty(fixture,'ciclo',{configurable:true,writable:true,value:ciclo});location.hash='consultar';return ciclo;}});location.hash='calendario'}");await waitFor("location.hash==='#consultar'&&!document.getElementById('directorio').hidden");
await evaluate("location.hash='calendario'");await waitFor("location.hash==='#periodos'");
await evaluate("location.hash='competencia/puntaje'");await waitFor("!document.getElementById('cpPuntaje').hidden&&!document.getElementById('cpCampos').disabled");assert.equal(await evaluate("location.hash"),'#competencia/puntaje');
// Si el servidor no responde (por ejemplo, migración pendiente), la navegación continúa.
await evaluate("fixture.ciclo='error';location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");await evaluate("location.hash='calendario'");await waitFor("!!document.getElementById('vistaCalendario')&&!document.getElementById('vistaCalendario').hidden");
console.log('Competencia UI OK: ciclo obligatorio, periodos, suma anual, navegación uniforme, carga acotada con 81 reuniones, captura offline, sincronización, lectura por unidad, totales, reaperturas y Top permanente. Capturas: '+output);
}catch(e){console.error(await evaluate('document.body.innerText'));await shot('error');console.error(output);throw e;}finally{ws.close();chrome.kill();server.close();}
