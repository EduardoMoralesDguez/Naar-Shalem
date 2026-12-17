import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import {abrirPortal} from './lib/portal.mjs';
// El programa que recibe los avisos (sw.js) es el real. Solo se simula el servicio de Google o Apple, que necesita internet.
const setup=`const f=window.fixture={actor:null,listener:null,llamadas:[],push:null,emit(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n+Math.random(),user:{id:'auth-'+n}});},
users:[['d1','Raquel','Méndez','directiva'],['d2','Ana','Ríos','conquistador']].map(([id_usuario,nombres,apellido,rol])=>({id_usuario,nombres,apellido,rol,unidad:null,id_unidad:null,clase:null,es_activo:true,version_perfil:1})),
llave:'B'+'A'.repeat(86),celulares:{},apagados:[],avisos:[['a1','Cambió de fecha: Práctica de marcha','sábado 19 de diciembre, 16:00','calendario/2026-12-19',false,3],['a2','Nueva tarea de Amigo','Para el domingo 20 de diciembre','clases/c1/tareas',true,2],['a3','Nuevo reto','Versículos, hasta el jueves 31 de diciembre','competencia/retos',true,1]].map(([id,titulo,texto,ruta,leido,h])=>({id,titulo,texto,ruta,leido,creado_en:new Date(Date.now()-h*3600000).toISOString()}))};
const yo=()=>f.users[f.actor];
f.rpc={avisos_panel:()=>({llave:f.llave,apagados:f.apagados,tipos:['reuniones','turnos','tareas','resultados',...(yo().rol==='directiva'?['solicitudes']:[])],avisos:f.avisos}),
 avisos_leer:({p_ids})=>{for(const a of f.avisos)if(p_ids.includes(a.id))a.leido=true;return null;},avisos_elegir:({p_apagados})=>{f.apagados=p_apagados;return null;},
 avisos_activar:({p_direccion})=>{if(f.falla)throw new Error('Este navegador no permite activar las notificaciones.');f.celulares[p_direccion]=yo().id_usuario;return null;},avisos_desactivar:({p_direccion})=>{if(f.celulares[p_direccion]===yo()?.id_usuario)delete f.celulares[p_direccion];return null;},
 resultados_notificaciones:()=>[],mi_turno:()=>null,mis_tareas:()=>null,cierres_pendientes:()=>[],calendario_listar:()=>[]};
let n=0;PushManager.prototype.getSubscription=async()=>f.push;
PushManager.prototype.subscribe=async({applicationServerKey:k})=>{if(k!==f.llave)throw new Error('llave');const endpoint='https://fcm.googleapis.com/'+ ++n;return f.push={endpoint,options:{applicationServerKey:Uint8Array.from(atob(k.replaceAll('-','+').replaceAll('_','/')),c=>c.charCodeAt(0)).buffer},toJSON:()=>({endpoint,keys:{p256dh:'p',auth:'a'}}),unsubscribe:async()=>{f.push=null;return true;}};};
if(/iPhone/.test(navigator.userAgent)&&!window.name)delete window.PushManager;`;
const t=await abrirPortal({nombre:'notificaciones',puerto:8203,cdp:9403,setup,vista:'#inicio',dialogo:'avVentana',conWorker:true});
const {evaluate,waitFor,send}=t,origen='http://127.0.0.1:8203',tarjeta="document.getElementById('avTarjeta')",campana="document.getElementById('reNotificaciones')",interruptor="document.querySelector('#avAparato input')";
const como=async(agente,plataforma)=>{await send('Emulation.setUserAgentOverride',{userAgent:agente,platform:plataforma});await send('Page.reload');await waitFor('window.fixture?.listener&&performance.now()<60000&&!fixture.llamadas.length');};
const celulares=()=>evaluate('Object.values(fixture.celulares).join()'),activo=si=>waitFor(`${interruptor}?.checked===${si}&&!${interruptor}.disabled`);
const permiso=setting=>send('Browser.setPermission',{permission:{name:'notifications'},setting,origin:origen});
try{
 await permiso('granted');await waitFor('navigator.serviceWorker.controller');
 // Computadora: sin botón de instalar; se activan desde Inicio y una falla se explica sin cerrar la tarjeta.
 await t.entrar(1);await waitFor(`!${tarjeta}.hidden`);assert.equal(await t.texto('#avTarjeta strong'),'Entérate de reuniones y cambios');assert.equal(await evaluate("document.getElementById('avInstalar').hidden"),true);assert.equal(await t.texto('#reNoLeidas'),'1');await t.shot('tarjeta-computadora');
 await evaluate('fixture.falla=true');await t.pulsar('Activar notificaciones');await waitFor("document.querySelector('#avTarjeta [role=alert]').textContent.includes('no permite activar')");await evaluate('fixture.falla=false');await t.pulsar('Activar notificaciones');await waitFor(`${tarjeta}.hidden`);assert.equal(await celulares(),'d2');
 // Campana: lo nuevo primero; al abrirla queda leído.
 await evaluate("document.getElementById('resultadosCampana').click()");await activo(true);await waitFor("document.getElementById('reNoLeidas').hidden");assert.deepEqual(await evaluate("[...document.querySelectorAll('#reLista h3')].map(h=>h.textContent)"),['Nuevo reto','Nueva tarea de Amigo','Cambió de fecha: Práctica de marcha']);assert.equal(await t.texto('#avAparato span'),'En esta computadora');await t.shot('campana-computadora');
 // Elegir: un integrante no ve las solicitudes de ingreso.
 await t.pulsar('Elegir avisos','#reNotificaciones');await waitFor("document.getElementById('avVentana').open");assert.deepEqual(await evaluate("[...document.querySelectorAll('#avVentana .interruptor')].map(l=>l.textContent)"),['Reuniones y eventos','Programas de mi unidad','Tareas de clase','Resultados y retos']);await evaluate("document.querySelector('#avVentana [name=tareas]').click()");await t.shot('elegir');await t.enviar();await waitFor(t.cerrado);assert.deepEqual(await evaluate('fixture.apagados'),['tareas']);await t.pulsar('Elegir avisos','#reNotificaciones');assert.equal(await evaluate("document.querySelector('#avVentana [name=tareas]').checked+'/'+document.querySelector('#avVentana [name=turnos]').checked"),'false/true');await t.pulsar('Cancelar','#avVentana');
 // Apagar y encender desde la campana.
 await evaluate(`${interruptor}.click()`);await activo(false);await waitFor('!fixture.push');assert.equal(await celulares(),'');await evaluate(`${interruptor}.click()`);await activo(true);await waitFor('fixture.push');assert.equal(await celulares(),'d2');
 // Llega un aviso de verdad al programa en segundo plano: se muestra y la campana se renueva.
 await send('ServiceWorker.enable');await waitFor('navigator.serviceWorker.controller');for(let i=0;i<100&&!t.eventos.some(e=>e.params.registrations?.length);i++)await new Promise(r=>setTimeout(r,40));
 const registrationId=t.eventos.flatMap(e=>e.params.registrations||[]).find(r=>r.scopeURL.startsWith(origen)).registrationId;
 await evaluate("fixture.avisos.unshift({id:'a9',titulo:'Reunión cancelada',texto:'General, domingo 20 de diciembre',ruta:'calendario/2026-12-20',leido:false,creado_en:new Date().toISOString()})");
 await send('ServiceWorker.deliverPushMessage',{origin:origen,registrationId,data:JSON.stringify({id:'a9',titulo:'Reunión cancelada',texto:'General, domingo 20 de diciembre',ruta:'calendario/2026-12-20'})});
 await waitFor("document.getElementById('reNoLeidas').textContent==='1'&&!document.getElementById('reNoLeidas').hidden");assert.deepEqual(await evaluate("navigator.serviceWorker.ready.then(r=>r.getNotifications()).then(l=>l.map(n=>[n.title,n.body,n.tag,n.data.ruta,new URL(n.icon).pathname,new URL(n.badge).pathname]))"),[['Reunión cancelada','General, domingo 20 de diciembre','a9','calendario/2026-12-20','/img/icon-192.png','/img/notificacion.png']]);
 // Cerrar sesión quita este aparato; al volver a entrar se renueva solo. Otra cuenta no lo hereda.
 await t.pulsar('Cerrar','#reNotificaciones');await evaluate("document.getElementById('perfilSalir').click()");await waitFor("fixture.actor===null&&document.getElementById('aplicacion').hidden");assert.equal(await evaluate('fixture.push===null&&Object.keys(fixture.celulares).length===0'),true);
 await t.entrar(0);await waitFor(`!${tarjeta}.hidden`);assert.equal(await celulares(),'');await evaluate("document.getElementById('resultadosCampana').click()");await t.pulsar('Elegir avisos','#reNotificaciones');assert.equal(await evaluate("!!document.querySelector('#avVentana [name=solicitudes]')"),true);await t.pulsar('Cancelar','#avVentana');await t.pulsar('Cerrar','#reNotificaciones');
 await t.entrar(1);await waitFor('fixture.push');await waitFor("Object.values(fixture.celulares).join()==='d2'");
 // Permiso negado: se dice dónde está bloqueado, sin botón que no sirve.
 await permiso('denied');await evaluate("window.dispatchEvent(new Event('celular-cambio'))");await evaluate("document.getElementById('resultadosCampana').click()");await waitFor("document.getElementById('avAparato').textContent==='Bloqueadas en el navegador'");assert.equal(await evaluate(`${tarjeta}.hidden`),true);await permiso('granted');

 // Android: instalar con la ventana del sistema. Al cerrar la tarjeta queda en «Más».
 await t.movil();await como('Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/140.0 Mobile Safari/537.36','Linux armv8l');await evaluate('localStorage.clear()');await t.entrar(1);
 // Aquí la oferta es la de Chrome: confirma que cumple todo para instalarse.
 await waitFor(`${tarjeta}.dataset.tipo==='instalar'`);
 const ofrecer="{const e=new Event('beforeinstallprompt',{cancelable:true});e.prompt=async()=>{window.pedido=(window.pedido||0)+1;};e.userChoice=Promise.resolve({outcome:'dismissed'});window.dispatchEvent(e);window.evitado=e.defaultPrevented;}";
 await evaluate(ofrecer);await waitFor(`${tarjeta}.dataset.tipo==='instalar'`);assert.equal(await evaluate('evitado'),true);await t.sinDesborde('tarjeta');await t.shot('tarjeta-celular');await t.pulsar('Instalar');await waitFor('window.pedido===1');assert.equal(await evaluate("document.getElementById('avPasos')"),null);
 await evaluate(ofrecer);await waitFor(`${tarjeta}.dataset.tipo==='instalar'`);await t.pulsar('Cerrar','#avTarjeta');assert.equal(await evaluate(`${tarjeta}.hidden`),true);await evaluate("document.querySelector('#barraMovil button').click()");assert.equal(await evaluate("getComputedStyle(document.getElementById('avInstalar')).display"),'flex');await t.shot('menu');await evaluate("document.getElementById('avInstalar').click()");await waitFor('window.pedido===2');
 await evaluate("document.getElementById('resultadosCampana').click()");await waitFor(`${campana}.open&&${interruptor}`);assert.equal(await t.texto('#avAparato span'),'En este celular');await evaluate(`${interruptor}.click()`);await activo(true);await t.sinDesborde('campana');await t.shot('campana-celular');await t.pulsar('Elegir avisos','#reNotificaciones');await t.sinDesborde('elegir');await t.shot('elegir-celular');

 // iPhone: pasos dibujados; sin instalar, la campana ofrece instalar en vez de un interruptor que no funciona.
 const iphone=v=>`Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/${v} Mobile/15E148 Safari/604.1`;
 await como(iphone('18.6'),'iPhone');await evaluate('localStorage.clear()');await t.entrar(1);await waitFor(`${tarjeta}.dataset.tipo==='instalar'`);await t.pulsar('Instalar');await waitFor("document.getElementById('avPasos').open");assert.deepEqual(await evaluate("[...document.querySelectorAll('.av-pasos strong')].map(s=>s.textContent)"),['Toca Compartir','Elige «Agregar a inicio»','Toca «Agregar»']);await t.sinDesborde('pasos');await t.shot('iphone');await t.pulsar('Cerrar','#avPasos');
 await evaluate("document.getElementById('resultadosCampana').click()");await waitFor("document.querySelector('#avAparato button')?.textContent==='Instalar'");await t.shot('iphone-campana');
 await como(iphone('26.1'),'iPhone');await t.entrar(1);await waitFor(`${tarjeta}.dataset.tipo==='instalar'`);await t.pulsar('Instalar');assert.equal(await t.texto('.av-pasos strong'),'Toca ••• y luego Compartir');
 // Ya instalada: desaparece la opción y se ofrece activar.
 await evaluate("window.name='instalada'");await como(iphone('26.1'),'iPhone');await evaluate("Object.defineProperty(navigator,'standalone',{value:true,configurable:true})");await t.entrar(1);await waitFor(`${tarjeta}.dataset.tipo==='avisos'`);assert.equal(await evaluate("document.getElementById('avInstalar').hidden"),true);
 // Sin las claves del servidor no se ofrece nada que no vaya a funcionar.
 await evaluate('fixture.llave=null');await t.entrar(0);await waitFor("fixture.llamadas.at(-1)");await evaluate("document.getElementById('resultadosCampana').click()");await waitFor(`${campana}.open&&document.querySelectorAll('#reLista h3').length===3`);assert.equal(await evaluate(`${tarjeta}.hidden&&document.getElementById('avAparato').hidden&&document.querySelector('.av-pie').hidden`),true);

 // Tocar la notificación: usa la ventana abierta o abre una nueva.
 const oyentes={},abiertas=[],mensajes=[];let ventanas=[];vm.runInNewContext(fs.readFileSync('frontend/sw.js','utf8'),{URL,Request,caches:{},self:{addEventListener:(n,fn)=>{oyentes[n]=fn;},location:{origin:origen},registration:{scope:origen+'/'},clients:{matchAll:async()=>ventanas,openWindow:async u=>abiertas.push(u)}}});
 const tocar=async()=>{let fin,cerrada=false;oyentes.notificationclick({notification:{close:()=>{cerrada=true;},data:{ruta:'calendario/turnos'}},waitUntil:p=>{fin=p;}});await fin;assert.ok(cerrada);};
 await tocar();assert.deepEqual(abiertas,[origen+'/index.html#calendario/turnos']);ventanas=[{postMessage:m=>mensajes.push(m),focus:async()=>mensajes.push('foco')}];await tocar();assert.equal(JSON.stringify(mensajes),'[{"tipo":"ABRIR","ruta":"calendario/turnos"},"foco"]');
 await evaluate("navigator.serviceWorker.dispatchEvent(new MessageEvent('message',{data:{tipo:'ABRIR',ruta:'competencia/resultados'}}))");await waitFor(`!${campana}.open&&location.hash==='#competencia/resultados'`);
 assert.deepEqual(t.excepciones,[]);console.log('Notificaciones UI OK: instalar en Android y iPhone, activar, campana, preferencias, aviso real, cerrar sesión y bloqueos. Capturas: '+t.output);
}catch(e){await t.shot('error').catch(()=>{});console.error(t.output,t.excepciones);throw e;}finally{t.cerrar();}
