import assert from 'node:assert/strict';
import http from 'node:http';
import fs from 'node:fs';
import {spawn} from 'node:child_process';
import WebSocket from 'ws';
import {temporary,chromium} from './lib/browser.mjs';
import {generarWorker} from '../scripts/lib/service-worker.mjs';
const output=temporary('naar-actualizacion-ui-');let version='uno',acceptDialog=false,beforeUnloadDialogs=0;
const html=()=>`<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="stylesheet" href="/css/actualizacion.css"><body style="background:#f4f6f9;font-family:Arial;color:#102b4e"><header style="background:#102b4e;color:white;padding:24px">Naar-Shalem</header><h1>Portada pública</h1><form id="lpSolicitud"><label>Solicitud <input name="nombre"></label><button type="button">Guardar</button></form><script type="module">import {iniciarActualizaciones} from '/js/modules/actualizacion.js';window.versionPagina='${version}';iniciarActualizaciones();</script></body></html>`;
const server=http.createServer((req,res)=>{
 const pathname=new URL(req.url,'http://localhost').pathname;res.setHeader('Cache-Control','no-store');
 if(pathname==='/sw.js'){res.setHeader('Content-Type','text/javascript');return res.end(generarWorker({version,assets:['index.html','js/modules/actualizacion.js','css/actualizacion.css'],resumen:version==='tres'?['Nuevo módulo de especialidades.']:['Corrección de bugs.','Mejoras de interfaz.']}));}
 if(pathname==='/'||pathname==='/index.html'){res.setHeader('Content-Type','text/html');return res.end(html());}
 if(['/js/modules/actualizacion.js','/css/actualizacion.css'].includes(pathname)){res.setHeader('Content-Type',pathname.endsWith('.js')?'text/javascript':'text/css');return res.end(fs.readFileSync('frontend'+pathname));}
 res.statusCode=404;res.end();
});
await new Promise(r=>server.listen(0,'127.0.0.1',r));const origin='http://127.0.0.1:'+server.address().port;
const chrome=spawn(chromium(),['--headless','--no-sandbox','--disable-dev-shm-usage','--remote-debugging-port=9257','--user-data-dir='+temporary('naar-update-chrome-'),'about:blank'],{stdio:'ignore',windowsHide:true});
let ws;
try{
 let pages;for(let i=0;i<100;i++){try{pages=await(await fetch('http://127.0.0.1:9257/json')).json();if(pages.length)break;}catch{}await new Promise(r=>setTimeout(r,100));}
 if(!pages?.length)throw new Error('No se pudo iniciar Chrome para las pruebas.');
 ws=new WebSocket(pages[0].webSocketDebuggerUrl);await new Promise(r=>ws.on('open',r));let seq=0;const jobs=new Map();
 ws.on('message',raw=>{const m=JSON.parse(raw);if(m.id){const j=jobs.get(m.id);jobs.delete(m.id);m.error?j.reject(m.error):j.resolve(m.result);}else if(m.method==='Page.javascriptDialogOpening'){if(m.params.type==='beforeunload')beforeUnloadDialogs++;void send('Page.handleJavaScriptDialog',{accept:acceptDialog});}});
 function send(method,params={}){return new Promise((resolve,reject)=>{const id=++seq;jobs.set(id,{resolve,reject});ws.send(JSON.stringify({id,method,params}));});}
 async function evaluate(expression){const r=await send('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true,userGesture:true});if(r.exceptionDetails)throw new Error(JSON.stringify(r.exceptionDetails));return r.result.value;}
 async function waitFor(expression){for(let i=0;i<150;i++){try{if(await evaluate(expression))return;}catch{}await new Promise(r=>setTimeout(r,100));}throw new Error('Timeout: '+expression);}
 async function shot(name){const r=await send('Page.captureScreenshot',{format:'png'});fs.writeFileSync(output+'/'+name+'.png',Buffer.from(r.data,'base64'));}
 await send('Page.enable');await send('Runtime.enable');await send('Page.navigate',{url:origin});
 await waitFor('navigator.serviceWorker.controller');
 assert.equal(await evaluate("document.getElementById('avisoActualizacion').hidden"),true,'primera instalación sin aviso');
 await evaluate("localStorage.setItem('sesion-prueba','conservar');new Promise((resolve,reject)=>{const r=indexedDB.open('pendientes-prueba',1);r.onupgradeneeded=()=>r.result.createObjectStore('cola');r.onsuccess=()=>{const db=r.result,t=db.transaction('cola','readwrite');t.objectStore('cola').put({importe:10},'pendiente');t.oncomplete=()=>{db.close();resolve()};};r.onerror=reject;})");
 version='dos';await evaluate('navigator.serviceWorker.getRegistration().then(r=>r.update())');
 await waitFor("!document.getElementById('avisoActualizacion').hidden");
 assert.equal(await evaluate('window.versionPagina'),'uno');
 assert.equal(await evaluate("document.querySelectorAll('#avisoActualizacion').length"),1);
 await shot('aviso-publico');
 await evaluate("location.hash='inicio';document.querySelector('h1').textContent='Portal del club';document.getElementById('posponerActualizacion').click()");
 await evaluate('navigator.serviceWorker.getRegistration().then(r=>r.update())');
 assert.equal(await evaluate("document.getElementById('avisoActualizacion').hidden"),true,'posponer no reaparece al cambiar de vista');
 await send('Page.reload');await waitFor("!document.getElementById('avisoActualizacion').hidden");
 await send('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});await shot('aviso-movil');
 assert.equal(await evaluate('document.documentElement.scrollWidth<=innerWidth'),true);
 // Bloquea la activación mientras otra pestaña pueda perder trabajo.
 const otra=await send('Target.createTarget',{url:origin});
 await new Promise(r=>setTimeout(r,500));
 await evaluate("document.getElementById('aplicarActualizacion').click()");
 await waitFor("document.getElementById('estadoActualizacion').textContent.includes('otras pestañas')");
 assert.equal(await evaluate('window.versionPagina'),'uno');await send('Target.closeTarget',{targetId:otra.targetId});
 // Una escritura en curso tampoco debe interrumpirse.
 await evaluate("document.querySelector('#lpSolicitud button').disabled=true;document.getElementById('aplicarActualizacion').click()");
 await waitFor("document.getElementById('estadoActualizacion').textContent.includes('formulario')");
 await evaluate("document.querySelector('#lpSolicitud button').disabled=false;var i=document.querySelector('input');i.value='Sin guardar';i.dispatchEvent(new Event('input',{bubbles:true}));document.getElementById('aplicarActualizacion').click()");
 await new Promise(r=>setTimeout(r,200));assert.equal(await evaluate('window.versionPagina'),'uno','cancelar conserva formulario');
 acceptDialog=true;
 await evaluate("window.addEventListener('beforeunload',e=>{e.preventDefault();e.returnValue='';});document.getElementById('aplicarActualizacion').click()");
 await waitFor("window.versionPagina==='dos'");
 assert.equal(beforeUnloadDialogs,0,'sin segunda confirmación tras autorizar la actualización');
 assert.equal(await evaluate("document.getElementById('avisoActualizacion').hidden"),true);
 assert.equal(await evaluate("localStorage.getItem('sesion-prueba')"),'conservar');
 assert.equal(await evaluate("new Promise(resolve=>{const r=indexedDB.open('pendientes-prueba');r.onsuccess=()=>{const db=r.result,q=db.transaction('cola').objectStore('cola').get('pendiente');q.onsuccess=()=>{resolve(q.result.importe);db.close();};};})"),10);
 version='tres';await evaluate('navigator.serviceWorker.getRegistration().then(r=>r.update())');await waitFor("document.querySelector('#resumenActualizacion').textContent.includes('especialidades')");
 await send('Network.enable');await send('Network.emulateNetworkConditions',{offline:true,latency:0,downloadThroughput:0,uploadThroughput:0});
 await evaluate("document.getElementById('aplicarActualizacion').click()");await waitFor("document.getElementById('estadoActualizacion').textContent.includes('internet')");
 assert.equal(await evaluate('window.versionPagina'),'dos');
 console.log('Actualizaciones OK: instalación inicial, aviso único, posponer, nueva versión, móvil, otras pestañas, formulario, offline y conservación de sesión/pendientes. Capturas: '+output);
}finally{ws?.close();chrome.kill();server.close();}
