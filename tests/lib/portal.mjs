// Portal en un navegador real con el servidor simulado a nivel RPC: los servicios del portal sí se ejecutan.
// setup define window.fixture con actor, users y rpc; vista y dialogo son los de la sección que se prueba.
import {fileURLToPath} from 'node:url';
import {temporary,chromium} from './browser.mjs';
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import {spawn} from 'node:child_process';
import WebSocket from 'ws';
import assert from 'node:assert/strict';
const root=fileURLToPath(new URL('../../frontend/',import.meta.url));
export async function abrirPortal({nombre,puerto,cdp,setup,vista,dialogo,conWorker=false}){
const output=temporary('naar-'+nombre+'-ui-');
const lib=`const f=window.fixture,sesion=()=>f.actor===null?null:{access_token:'token-'+f.actor,user:{id:'auth-'+f.actor}};
const consulta=(nombre,datos)=>{let pagina=null;const q={order:()=>q,range:(a,b)=>{pagina=[a,b+1];return q;},abortSignal:()=>q,then(ok,mal){return (async()=>{if(f.espera)await f.espera;if(!f.rpc[nombre])return {data:null,error:{code:'X',message:'function does not exist '+nombre}};f.llamadas.push({nombre,datos});try{const data=structuredClone(await f.rpc[nombre](datos||{}));return {data:pagina&&Array.isArray(data)?data.slice(...pagina):data,error:null};}catch(e){return {data:null,error:{code:e.code,message:e.message}};}})().then(ok,mal);}};return q;};
export function obtenerSupabase(){return {rpc:consulta,from(tabla){const q={select:()=>q,eq:()=>q,order:()=>q,range:async(a,b)=>({data:structuredClone((f.tablas?.[tabla]||[]).slice(a,b+1)),error:null})};return q;},auth:{onAuthStateChange(cb){f.listener=cb;cb('INITIAL_SESSION',sesion());},async getSession(){return {data:{session:sesion()}};}},storage:{}};}`;
const mocks={'/js/lib/supabase.js':lib,
 '/js/services/auth.js':`export async function iniciarSesion(){}export async function cerrarSesion(){window.fixture.actor=null;window.fixture.listener('SIGNED_OUT',null);}export async function obtenerMiPerfil(){if(window.fixture.sinPerfil)throw Object.assign(new Error('Sin expediente'),{code:'SIN_EXPEDIENTE'});return {...window.fixture.users[window.fixture.actor]};}`,
 '/js/services/ciclo.js':`export function invalidarCiclo(){}export async function obtenerEstadoCiclo(){return {situacion:'vigente',finalizado:false,anio:2026,anio_actual:2026,hoy:'2026-10-16',periodos:[{desde:'2026-01-01',hasta:'2026-12-31'}]};}`,
 '/js/services/catalogo.js':`import {obtenerSupabase} from '../lib/supabase.js';export function invalidarCatalogo(){}export async function obtenerUsuarios(){return window.fixture.users.filter(u=>u.es_activo).map(u=>({...u,rol:window.fixture.users[window.fixture.actor]?.rol==='directiva'||u===window.fixture.users[window.fixture.actor]?u.rol:null}));}export async function obtenerProgreso(){return {asistencia:{porcentaje:0,asistencias:0,justificados:0,total_registros:0},cuotas:{porcentaje:0,semanas_pagadas:0,semanas_registradas:0,total_pagado:0}};}export async function obtenerEspecialidades(id){const {data,error}=await obtenerSupabase().rpc('especialidades_visibles',{p_id_usuario:id});if(error)throw error;return data;}`};
const tipos={'.html':'text/html','.css':'text/css','.js':'text/javascript','.json':'application/json','.png':'image/png','.webp':'image/webp'};
const server=http.createServer((req,res)=>{
 const url=new URL(req.url,'http://localhost').pathname;
 if(mocks[url]){res.setHeader('Content-Type','text/javascript');return res.end(mocks[url]);}
 const p=path.join(root,url==='/'?'index.html':url);
 if(url==='/sw.js'&&!conWorker||!p.startsWith(root)||!fs.existsSync(p)){res.statusCode=404;return res.end();}
 let data=fs.readFileSync(p);if(p.endsWith('.html'))data=data.toString().replace(/<script(?: defer)? src="[^"]*supabase[^>]+><\/script>/,()=>'<script>'+setup+'</script>');
 res.setHeader('Content-Type',tipos[path.extname(p)]||'application/octet-stream');res.end(data);
});
await new Promise(r=>server.listen(puerto,'127.0.0.1',r));
const chrome=spawn(chromium(),['--headless','--no-sandbox','--disable-dev-shm-usage','--remote-debugging-port='+cdp,'--user-data-dir='+output+'/chrome','about:blank'],{stdio:'ignore',windowsHide:true});
let pages;for(let i=0;i<100;i++){try{pages=await (await fetch(`http://127.0.0.1:${cdp}/json`)).json();break;}catch{await new Promise(r=>setTimeout(r,100));}}
const ws=new WebSocket(pages.find(p=>p.type==='page').webSocketDebuggerUrl);const eventos=[];await new Promise(r=>ws.on('open',r));let seq=0;const jobs=new Map(),excepciones=[],dialogos=[];
ws.on('message',raw=>{const m=JSON.parse(raw);if(m.id){const j=jobs.get(m.id);jobs.delete(m.id);m.error?j.reject(new Error(m.error.message)):j.resolve(m.result);}else if(m.method==='Runtime.exceptionThrown')excepciones.push(m.params.exceptionDetails.exception?.description||m.params.exceptionDetails.text);else if(m.method.startsWith('ServiceWorker.'))eventos.push(m);else if(m.method==='Page.javascriptDialogOpening'){dialogos.push(m.params.message);void send('Page.handleJavaScriptDialog',{accept:true});}});
function send(method,params={}){return new Promise((resolve,reject)=>{const id=++seq,timer=setTimeout(()=>reject(new Error('CDP timeout: '+method)),15000);jobs.set(id,{resolve:r=>{clearTimeout(timer);resolve(r);},reject:e=>{clearTimeout(timer);reject(e);}});ws.send(JSON.stringify({id,method,params}));});}
async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true,userGesture:true});if(r.exceptionDetails)throw new Error(r.exceptionDetails.exception?.description||r.exceptionDetails.text);return r.result.value;}
async function waitFor(expr){for(let i=0;i<125;i++){try{if(await evaluate(expr))return;}catch(e){if(!/of null|of undefined/.test(e.message))throw e;}await new Promise(r=>setTimeout(r,40));}throw new Error('Timeout: '+expr);}
async function shot(name){await new Promise(r=>setTimeout(r,120));const r=await send('Page.captureScreenshot',{format:'png'});fs.writeFileSync(output+'/'+name+'.png',Buffer.from(r.data,'base64'));}
const texto=sel=>evaluate(`document.querySelector(${JSON.stringify(sel)})?.textContent??null`);
const pulsar=(rotulo,dentro=vista)=>evaluate(`(()=>{const b=[...document.querySelectorAll(${JSON.stringify(dentro+' button,'+dentro+' a')})].find(b=>b.textContent.trim()===${JSON.stringify(rotulo)}||b.getAttribute('aria-label')===${JSON.stringify(rotulo)});if(!b)throw new Error('Falta el botón '+${JSON.stringify(rotulo)});b.click();})()`);
const ir=async(ruta,listo)=>{await evaluate(`location.hash=${JSON.stringify(ruta)}`);await waitFor(listo);};
const entrar=async n=>{await evaluate(`location.hash='inicio';fixture.emit(${n})`);await waitFor(`!document.getElementById('inicio').hidden&&document.getElementById('saludoNombre').textContent===fixture.users[${n}].nombres`);};
const poner=(nombre,valor)=>evaluate(`(()=>{const c=document.querySelector('#${dialogo} form').elements[${JSON.stringify(nombre)}];c.value=${JSON.stringify(valor)};c.dispatchEvent(new Event('input',{bubbles:true}));c.dispatchEvent(new Event('change',{bubbles:true}));})()`);
const enviar=()=>evaluate(`document.querySelector('#${dialogo} form').requestSubmit()`);
const marcar=id=>evaluate(`document.querySelector('#${dialogo} input[value="${id}"]').click()`);
const cerrado=`!document.getElementById('${dialogo}').open`;
const sinDesborde=async donde=>assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true,'Se desborda: '+donde);
const escritorio=()=>send('Emulation.setDeviceMetricsOverride',{width:1440,height:950,deviceScaleFactor:1,mobile:false}),movil=()=>send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
await send('Page.enable');await send('Runtime.enable');await escritorio();
await send('Page.navigate',{url:`http://127.0.0.1:${puerto}/#login`});await waitFor('window.fixture&&fixture.listener');
const cerrar=()=>{ws.close();chrome.kill();server.close();};
return {output,excepciones,dialogos,eventos,send,evaluate,waitFor,shot,texto,pulsar,ir,entrar,poner,enviar,marcar,cerrado,sinDesborde,escritorio,movil,cerrar};
}
