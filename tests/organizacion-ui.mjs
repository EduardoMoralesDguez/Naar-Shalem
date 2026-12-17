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
window.fixture.actor=JSON.parse(localStorage.getItem('test-actor')||'null');
const emitOriginal=window.fixture.emit;window.fixture.emit=function(n){localStorage.setItem('test-actor',JSON.stringify(n));emitOriginal.call(this,n)};
`;
const lib=`export function obtenerSupabase(){return {auth:{onAuthStateChange(cb){window.fixture.listener=cb;cb('INITIAL_SESSION',window.fixture.actor===null?null:{access_token:'token-'+window.fixture.actor,user:{id:'auth-'+window.fixture.actor}})},async getSession(){return {data:{session:{access_token:'token-'+window.fixture.actor,user:{id:'auth-'+window.fixture.actor}}}}}},storage:{from(){return {
async upload(path,blob){window.fixture.storage.set(path,URL.createObjectURL(blob));return {error:null}},
async createSignedUrls(paths){return {data:paths.map(path=>({path,signedUrl:window.fixture.storage.get(path)}))}},
async remove(paths){for(const p of paths)if(!window.fixture.users.some(u=>u.foto_path===p))window.fixture.storage.delete(p);return {error:null}}
}}}}}`;
const auth=`export async function iniciarSesion(){window.fixture.emit(0)}
export async function cerrarSesion(){window.fixture.actor=null;window.fixture.listener('SIGNED_OUT',null)}
export async function obtenerMiPerfil(){return {...window.fixture.users[window.fixture.actor]}}`;
const catalogo=`export function invalidarCatalogo(){}
import {firmarFotos} from './fotos.js';
export async function obtenerUsuarios(){const f=window.fixture;return firmarFotos(f.users.filter(u=>f.actor===0||u.es_activo).map(u=>({...u,color_clase:f.org?.clases.find(c=>c.id_clase===f.org.integrantes.find(i=>i.id_usuario===u.id_usuario)?.id_clase)?.color_distintivo,es_directiva:u.rol==='directiva',rol:f.actor===0||u===f.users[f.actor]?u.rol:null})));}
export async function obtenerProgreso(id,cobraCuotas){window.fixture.progress.push({id,cobraCuotas});return {asistencia:{porcentaje:50,asistencias:2,justificados:0,total_registros:4},cuotas:{porcentaje:50,semanas_pagadas:2,semanas_registradas:4,total_pagado:20}};}
export async function obtenerEspecialidades(){return []}`;
const admin=`export async function obtenerOpcionesIntegrante(){if(globalThis.fixture.sinCiclo)return {unidades:[],clases:[],ciclos:[]};return {unidades:[{id_unidad:'u',nombre:'Jaspe'}],clases:[{id_clase:'c',nombre:'Amigo'}],ciclos:[{anio:2026}]}}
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
const mocks={'/js/services/ciclo.js':`export function invalidarCiclo(){}export async function obtenerEstadoCiclo(){return {situacion:'vigente',finalizado:true,anio:2026,anio_actual:2026,hoy:'2026-10-16',periodos:[]};}`,'/js/services/asistencias.js':attendance,'/js/lib/supabase.js':lib,'/js/services/auth.js':auth,'/js/services/catalogo.js':catalogo,'/js/services/integrantes-admin.js':admin};


mocks['/js/services/organizacion.js']=`
const f=window.fixture;
function init(){return f.org ||= {id_ciclo:'ciclo',vigente:true,ciclos:[{id_ciclo:'ciclo',anio:2026,es_activo:true}],unidades:[{id_unidad:'u',nombre:'Jaspe',lema:'Firmes',porra:'Jaspe',asistencia:{total:3,asistencias:1,justificados:1,faltas:1,porcentaje:67},es_activa:true,version:1}],clases:[{id_clase:'c',nombre:'Amigo',es_activa:true,version:1}],integrantes:f.users.map(u=>({id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,rol:u.rol,activo:true,version:1,id_unidad:u.rol==='directiva'?null:'u',id_clase:'c'}))};}
export async function obtenerOrganizacion(ciclo){f.lecturas=(f.lecturas||0)+1;await f.esperaLectura;const d=structuredClone(init()),a=f.users[f.actor];d.rol=a.rol;d.catalogo_integrantes=d.integrantes.map(u=>({...u,inscrito:u.activo,activo_club:true,fecha_incorporacion:'2026-01-01'}));if(f.sinCiclo){d.id_ciclo=null;d.ciclos=[];d.vigente=false;d.unidades=[];d.integrantes=[];d.catalogo_integrantes.forEach(u=>u.inscrito=false);}d.unidades.forEach(u=>u.editable=a.rol==='directiva'||['capitan','consejero','subcapitan'].includes(a.rol));return d;}
export async function subirFotoUnidad(id,file){f.fotoSubida=file.name;return id+'/foto.webp';}
export async function guardarOrganizacion(a,d){f.escrituras=(f.escrituras||0)+1;await f.esperaEscritura;const p=init();f.ultimaOperacion={a,d};if(f.conflicto){f.conflicto=false;throw new Error('El registro cambió. Actualiza.');}
if(a==='inscribir'){Object.assign(p.integrantes.find(u=>u.id_usuario===d.id),{activo:true,rol:d.rol,id_unidad:d.unidad||null,id_clase:d.clase||null,fecha_incorporacion:d.fecha});}
else if(a==='baja'){p.integrantes.find(u=>u.id_usuario===d.id).activo=false;}
else if(a==='asignar'){Object.assign(p.integrantes.find(u=>u.id_usuario===d.id),{rol:d.rol,id_unidad:d.unidad,id_clase:d.clase});}
else if(a==='ciclo'){p.id_ciclo='nuevo';p.ciclos.push({id_ciclo:'nuevo',anio:d.anio,es_activo:true});p.ciclos[0].es_activo=false;p.unidades=[];p.integrantes.forEach(u=>{u.id_unidad=null;u.id_clase=null;});}
else if(a.startsWith('estado_')){const items=a==='estado_unidad'?p.unidades:p.clases;items.find(u=>(u.id_unidad||u.id_clase)===d.id).es_activa=d.activo;}
else {const unidades=a==='unidad'||a==='identidad',items=unidades?p.unidades:p.clases,key=unidades?'id_unidad':'id_clase';let g=items.find(u=>u[key]===d.id);if(!g){g={[key]:d.id,es_activa:true,version:1};items.push(g);}Object.assign(g,d);if(a==='clase')g.color_distintivo=d.color;}
}
`;

let servidorDesconectado=false;
const server=http.createServer((req,res)=>{
 if(servidorDesconectado){req.socket.destroy();return;}
 let url=new URL(req.url,'http://localhost').pathname;

 if(mocks[url]){res.setHeader('Content-Type','text/javascript');return res.end(mocks[url]);}
 const p=path.join(root,url==='/'?'index.html':url);
 if(!p.startsWith(root)||!fs.existsSync(p)){res.statusCode=404;return res.end('missing');}
 let data=fs.readFileSync(p);if(p.endsWith('.html'))data=data.toString().replace(/<script(?: defer)? src="[^"]*supabase[^>]+><\/script>/,'<script>'+setup+'</script>');
 res.setHeader('Content-Type',p.endsWith('.html')?'text/html':p.endsWith('.css')?'text/css':p.endsWith('.js')?'text/javascript':'image/png');res.end(data);
});
await new Promise(r=>server.listen(8098,'127.0.0.1',r));
const chrome=spawn(chromium(),['--headless','--no-sandbox','--disable-dev-shm-usage','--remote-debugging-port=9238','--user-data-dir='+output+'/chrome','about:blank'],{stdio:'ignore',windowsHide:true});
let pages;
for(let i=0;i<100;i++){try{pages=await (await fetch('http://127.0.0.1:9238/json')).json();break;}catch{await new Promise(r=>setTimeout(r,100));}}
const ws=new WebSocket(pages[0].webSocketDebuggerUrl);await new Promise(r=>ws.on('open',r));let seq=0;const jobs=new Map();
ws.on('message',raw=>{const m=JSON.parse(raw);if(m.id){const j=jobs.get(m.id);jobs.delete(m.id);m.error?j.reject(m.error):j.resolve(m.result)}else if(m.method==='Runtime.exceptionThrown')console.error(JSON.stringify(m.params.exceptionDetails));else if(m.method==='Page.javascriptDialogOpening')void send('Page.handleJavaScriptDialog',{accept:true,promptText:'Motivo de prueba'})});
function send(method,params={}){return new Promise((resolve,reject)=>{const id=++seq;const timer=setTimeout(()=>reject(new Error('CDP timeout: '+method)),15000);jobs.set(id,{resolve:r=>{clearTimeout(timer);resolve(r)},reject:e=>{clearTimeout(timer);reject(e)}});ws.send(JSON.stringify({id,method,params}))})}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true,userGesture:true});if(r.exceptionDetails)throw new Error(JSON.stringify(r.exceptionDetails));return r.result.value;}
async function waitFor(expr){for(let i=0;i<100;i++){try{if(await evaluate(expr))return;}catch(e){if(!e.message.includes('Cannot read properties of null'))throw e;}await new Promise(r=>setTimeout(r,40));}throw new Error('Timeout: '+expr)}
async function shot(name){const r=await send('Page.captureScreenshot',{format:'png'});fs.writeFileSync(output+'/'+name+'.png',Buffer.from(r.data,'base64'))}
try {
await send('Page.enable');await send('Runtime.enable');await send('Network.enable');
await send('Page.addScriptToEvaluateOnNewDocument',{source: "Object.defineProperty(navigator,'onLine',{get:()=>localStorage.getItem('test-offline')!=='true'})"});
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:950,deviceScaleFactor:1,mobile:false});
await send('Page.navigate',{url:'http://127.0.0.1:8098/#login'});
await waitFor("window.fixture&&fixture.listener");await evaluate('fixture.emit(0)');await waitFor("!document.getElementById('inicio').hidden");
await evaluate("location.hash='editar/d0000000-0000-4000-8000-000000000003'");
await waitFor("!document.getElementById('adminCampos').disabled");
assert.equal(await evaluate("Boolean(document.querySelector('#adminFormulario option[value=subcapitan]'))"),false);
await evaluate("document.getElementById('fotoRuta').value='ana.webp';document.getElementById('adminFormulario').requestSubmit()");
await waitFor("fixture.saves===1");
assert.equal(await evaluate("fixture.users[1].url_foto"),'img/perfiles/ana.webp');
assert.equal(await evaluate("fixture.users[1].foto_path"),null);
assert.equal(await evaluate("fixture.storage.size"),0);
await waitFor("location.hash.startsWith('#perfil/')");
await evaluate("location.hash='organizacion'");await waitFor("document.querySelectorAll('#orgUnidadLista article').length===1&&!document.getElementById('orgNuevaClase').disabled");
await evaluate("document.getElementById('orgNuevaUnidad').click();document.querySelector('#orgCampos [name=nombre]').value='Diamante';document.getElementById('orgForm').requestSubmit()");
await waitFor("document.querySelectorAll('#orgUnidadLista article').length===2&&!document.getElementById('orgDialogo').open");
await evaluate("location.hash='administracion/asignaciones'");await waitFor("!document.getElementById('orgAsignaciones').hidden&&!document.getElementById('orgNuevaClase').disabled");
assert.equal(await evaluate("document.querySelector('#vistaOrganizacion h1').textContent"),'Administración');
assert.equal(await evaluate("document.getElementById('panelAdministracion').getAttribute('aria-current')"),'page');
await evaluate("document.querySelector('#orgMiembros button').click();document.querySelector('#orgCampos [name=rol]').value='capitan';document.getElementById('orgForm').requestSubmit()");
await waitFor("!document.getElementById('orgDialogo').open");
assert.equal(await evaluate("fixture.ultimaOperacion.d.id"),'d0000000-0000-4000-8000-000000000003');
assert.equal(await evaluate("fixture.ultimaOperacion.d.rol"),'capitan');
await shot('organizacion-asignaciones');
await evaluate("fixture.miembroDemo=structuredClone(fixture.org.integrantes.find(u=>u.rol!=='directiva'));fixture.org.integrantes.find(u=>u.id_usuario===fixture.miembroDemo.id_usuario).activo=false;window.dispatchEvent(new Event('online'))");
await waitFor("!document.getElementById('orgNuevaClase').disabled&&[...document.querySelectorAll('#orgMiembros button')].some(b=>b.textContent==='Inscribir en el ciclo')");
await evaluate("[...document.querySelectorAll('#orgMiembros button')].find(b=>b.textContent==='Inscribir en el ciclo').click()");
assert.ok(await evaluate("document.querySelector('#orgCampos [name=fecha]').required"));
assert.ok(await evaluate("document.querySelector('#orgCampos [name=unidad]')!==null"));
await shot('inscripcion-dialogo');
await evaluate("document.getElementById('orgForm').requestSubmit()");await waitFor("!document.getElementById('orgDialogo').open&&!document.getElementById('orgNuevaClase').disabled");
assert.equal(await evaluate("fixture.ultimaOperacion.a"),'inscribir');
assert.ok(await evaluate("Boolean(fixture.ultimaOperacion.d.fecha)"));
await evaluate("Object.assign(fixture.org.integrantes.find(u=>u.id_usuario===fixture.miembroDemo.id_usuario),fixture.miembroDemo);window.dispatchEvent(new Event('online'))");await waitFor("!document.getElementById('orgNuevaClase').disabled");

assert.equal(await evaluate("Boolean(document.querySelector('#orgUnidadLista ul'))"),false);
await evaluate("location.hash='organizacion'");await waitFor("!document.getElementById('orgUnidades').hidden&&!document.getElementById('orgNuevaClase').disabled");
await evaluate("document.querySelector('#orgUnidadLista button').click()");
assert.equal(await evaluate("document.getElementById('orgPorcentajeUnidad').textContent"),'67%');
assert.equal(await evaluate("document.querySelectorAll('#orgUnidadPerfil .org-miembro').length>0"),true);
assert.equal(await evaluate('document.documentElement.scrollWidth<=window.innerWidth'),true);
await shot('unidad-perfil-desktop');
await evaluate("document.querySelector('#orgUnidadPerfil button').click()");
assert.equal(await evaluate("document.getElementById('orgUnidadLista').hidden"),false);

await evaluate("document.querySelector('[data-tab=clases]').click();document.getElementById('orgNuevaClase').click();document.querySelector('#orgCampos [name=nombre]').value='Explorador';document.getElementById('orgForm').requestSubmit()");await waitFor("document.querySelectorAll('#orgClaseLista article').length===2&&!document.getElementById('orgDialogo').open");
await evaluate("document.querySelector('#orgClaseLista button').click()");
assert.equal(await evaluate("document.getElementById('orgClaseNombre').textContent"),'Amigo');
assert.equal(await evaluate("document.querySelectorAll('#orgClasePerfil .org-miembro').length"),4);
assert.equal(await evaluate("document.getElementById('orgClasePerfil').textContent.includes('Asistencia')"),false);
await evaluate("document.getElementById('orgEditarClase').click();document.querySelector('[name=color]').value='#13854a';document.querySelector('[name=color]').dispatchEvent(new Event('input',{bubbles:true}))");
assert.equal(await evaluate("document.querySelector('[name=selector]').value"),'#13854a');
await evaluate("document.getElementById('orgForm').requestSubmit()");await waitFor("!document.getElementById('orgDialogo').open");
assert.equal(await evaluate("document.querySelector('#orgClasePerfil .org-miembro strong').style.color"),'rgb(19, 133, 74)');
assert.equal(await evaluate("Boolean(document.querySelector('#inicio [data-color-integrante]'))"),false);
await shot('clase-perfil-desktop');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('clase-perfil-mobile');
assert.equal(await evaluate('document.documentElement.scrollWidth<=window.innerWidth'),true);
await send('Emulation.setDeviceMetricsOverride',{width:1440,height:950,deviceScaleFactor:1,mobile:false});
await evaluate("document.querySelector('#orgClasePerfil button').click()");
await evaluate("document.querySelector('[data-tab=unidades]').click();document.querySelector('#orgUnidadLista button').click();document.getElementById('orgEditarUnidad').click();document.querySelector('#orgCampos [name=lema]').value='Unidos';fixture.conflicto=true;document.getElementById('orgForm').requestSubmit()");await waitFor("document.getElementById('orgError').textContent.includes('vuelve a')");
assert.equal(await evaluate("document.getElementById('orgDialogo').open"),true);
await evaluate("document.getElementById('orgForm').requestSubmit()");await waitFor("!document.getElementById('orgDialogo').open");
await evaluate("fixture.users[1].rol='capitan';fixture.emit(1)");await waitFor("document.getElementById('orgNuevaUnidad').hidden&&!document.getElementById('orgNuevaClase').disabled");
assert.equal(await evaluate("document.querySelector('[data-tab=asignaciones]')===null"),true);
await evaluate("document.querySelector('#orgUnidadLista button').click();document.getElementById('orgEditarUnidad').click()");assert.equal(await evaluate("Boolean(document.querySelector('#orgCampos [name=nombre]'))"),false);
await evaluate("document.querySelector('#orgCampos [name=foto]').value='jaspe.webp';document.querySelector('#orgCampos [name=porra]').value='Nuestra unidad';document.getElementById('orgForm').requestSubmit()");await waitFor("!document.getElementById('orgDialogo').open");assert.equal(await evaluate("fixture.ultimaOperacion.a"),'identidad');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('organizacion-mobile');
assert.equal(await evaluate("fixture.ultimaOperacion.d.url_foto"),'img/unidades/jaspe.webp');
assert.deepEqual(await evaluate("[...document.querySelectorAll('#barraMovil > *')].map(e=>e.textContent.trim())"),['Inicio','Calendario','Competencia','Clases','Más']);assert.equal(await evaluate("document.querySelector('#barraMovil button').getBoundingClientRect().bottom<=innerHeight&&document.querySelector('#barraMovil button').offsetParent!==undefined"),true);
await evaluate("document.querySelector('#barraMovil button').click()");assert.equal(await evaluate("document.querySelector('#barraMovil button').getAttribute('aria-expanded')"),'true');
await evaluate("document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape'}))");assert.equal(await evaluate("document.activeElement===document.querySelector('#barraMovil button')&&!document.body.classList.contains('panel-abierto')"),true);
await evaluate("document.getElementById('panelMenu').click()");assert.equal(await evaluate("document.getElementById('panelMenu').getAttribute('aria-expanded')"),'true');await shot('menu-mobile');
await evaluate("document.getElementById('panelSombra').click()");assert.equal(await evaluate("document.getElementById('panelMenu').getAttribute('aria-expanded')"),'false');
assert.equal(await evaluate("document.documentElement.scrollWidth<=window.innerWidth"),true);
await evaluate("fixture.emit(0)");await waitFor("!document.getElementById('orgNuevaUnidad').hidden&&!document.getElementById('orgNuevaClase').disabled");
// El aviso de Inicio abre la lista ya filtrada, y el perfil lleva a la asignación de esa persona.
await evaluate("fixture.sinUnidad=fixture.org.integrantes.find(u=>u.rol!=='directiva');fixture.sinUnidad.id_unidad=null;location.hash='inicio'");await waitFor("!!document.querySelector('.inicio-aviso')");
assert.equal(await evaluate("document.querySelector('.inicio-aviso').getAttribute('href')"),'#administracion/asignaciones/sin-unidad');await shot('inicio-avisos-mobile');
await evaluate("document.querySelector('.inicio-aviso').click()");await waitFor("!document.getElementById('orgAsignaciones').hidden&&!document.getElementById('orgNuevaClase').disabled");
assert.equal(await evaluate("document.getElementById('orgFiltro').value"),'sin-unidad');assert.equal(await evaluate("document.querySelectorAll('#orgMiembros tr').length"),1);
assert.equal(await evaluate("document.documentElement.scrollWidth<=window.innerWidth"),true);
await evaluate("location.hash='perfil/'+fixture.sinUnidad.id_usuario");await waitFor("!document.getElementById('tarjeta').hidden&&!document.getElementById('asignarCicloPerfil').hidden");assert.equal(await evaluate("document.getElementById('perfilSalir').hidden"),true);

assert.equal(await evaluate("document.getElementById('volverPerfil').getAttribute('href')"),'#administracion/asignaciones/sin-unidad');
await evaluate("document.getElementById('asignarCicloPerfil').click()");await waitFor("!document.getElementById('orgAsignaciones').hidden&&document.getElementById('orgBuscar').value!==''");
assert.equal(await evaluate("document.querySelector('#orgMiembros th').textContent"),await evaluate("fixture.sinUnidad.nombre"));
// Una consulta en curso no impide salir; una escritura sí.
const retener=tipo=>evaluate(`{fixture.${tipo}=new Promise(r=>{fixture.soltar=r;});fixture.lecturas=fixture.escrituras=0;null}`);
const soltar=tipo=>evaluate(`{fixture.${tipo}=null;fixture.soltar();new Promise(r=>setTimeout(r,150))}`);
const alDirectorio=async caso=>{await evaluate("location.hash='consultar'");await waitFor("!document.getElementById('directorio').hidden");await soltar('esperaLectura');assert.deepEqual(await evaluate("[location.hash,document.getElementById('vistaOrganizacion').hidden,!!document.querySelector('dialog[open]')]"),['#consultar',true,false],caso);};
const retenido=async()=>{await evaluate("location.hash='inicio'");await waitFor("location.hash==='#organizacion'");await evaluate('new Promise(r=>setTimeout(r,100))');assert.deepEqual(await evaluate("[location.hash,document.getElementById('inicio').hidden,document.getElementById('vistaOrganizacion').hidden]"),['#organizacion',true,false]);};
// Al confirmarse la escritura se retiene la recarga: desde ahí ya se puede salir.
const confirmar=()=>evaluate("{const guardar=fixture.soltar;fixture.esperaEscritura=null;fixture.lecturas=0;fixture.esperaLectura=new Promise(r=>{fixture.soltar=r;});guardar();}");
const listo="!document.getElementById('orgUnidades').hidden&&!document.getElementById('orgNuevaClase').disabled";
for(const ruta of ['organizacion','administracion/asignaciones','administracion/asignaciones/sin-unidad']){
 await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");
 await retener('esperaLectura');await evaluate(`location.hash='${ruta}'`);await waitFor("fixture.lecturas>0&&document.getElementById('orgNuevaClase').disabled&&!document.getElementById('vistaOrganizacion').hidden");
 await alDirectorio(ruta);
}
await evaluate("location.hash='organizacion'");await waitFor(listo);
await retener('esperaEscritura');await evaluate("document.getElementById('orgNuevaUnidad').click();document.querySelector('#orgCampos [name=nombre]').value='Retenida';document.getElementById('orgForm').dispatchEvent(new Event('input'));document.getElementById('orgForm').requestSubmit()");await waitFor('fixture.escrituras===1');
await retenido();assert.equal(await evaluate("document.getElementById('orgDialogo').open"),true);
await confirmar();await waitFor("fixture.lecturas>0&&fixture.org.unidades.some(u=>u.nombre==='Retenida')");await alDirectorio('recarga tras guardar');
await evaluate("location.hash='organizacion'");await waitFor(listo);
await evaluate("[...document.querySelectorAll('#orgUnidadLista button')].find(b=>b.textContent.includes('Retenida')).click()");
await retener('esperaEscritura');await evaluate("[...document.querySelectorAll('#orgUnidadPerfil button')].find(b=>b.textContent==='Desactivar').click()");await waitFor('fixture.escrituras===1');
await retenido();await confirmar();await waitFor("fixture.lecturas>0&&fixture.org.unidades.find(u=>u.nombre==='Retenida').es_activa===false");await alDirectorio('recarga tras desactivar');
await evaluate("fixture.sinCiclo=true");
await evaluate("location.hash='registrar'");await waitFor("!document.getElementById('adminGuardar').disabled");
assert.equal(await evaluate("document.querySelector('[name=id_unidad]').closest('label').hidden"),true);
assert.equal(await evaluate("document.querySelector('[name=id_clase]').closest('label').hidden"),true);
await shot('perfil-sin-ciclo');
// «Cerrar sesión» solo está en el perfil propio; arriba ya no hay botón de salir.
await evaluate("document.getElementById('miPerfil').click()");await waitFor("!document.getElementById('perfilSalir').hidden&&!document.getElementById('tarjeta').hidden");assert.equal(await evaluate("getComputedStyle(document.getElementById('botonSalir')).display"),'none');
await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await evaluate('scrollTo(0,0)');await shot('perfil-propio-celular');
console.log('Organización UI OK: altas, asignación por ID, conflicto conservado, permisos, identidad, móvil y ciclo. Capturas: '+output);
} catch (e) { console.error(await evaluate('document.body.innerText')); await shot('error'); console.error(output); throw e; } finally { ws.close();chrome.kill();server.close(); }
