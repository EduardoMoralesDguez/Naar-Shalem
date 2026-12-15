// Orden de la Directiva: arrastrar con ratón y con el dedo, teclado, fallas y cómo queda en la página pública.
import {abrirPortal} from './lib/portal.mjs';
import assert from 'node:assert/strict';
const setup=`
const persona=(n,nombres,apellido,rol)=>({id_usuario:'d'+n,nombres,apellido,rol,unidad:null,clase:null,es_activo:true,es_directiva:rol==='directiva'});
window.fixture={actor:null,listener:null,llamadas:[],users:[persona(1,'Raquel','Méndez','directiva'),persona(2,'Samuel','Ortega','directiva'),persona(3,'Noemí','Lara','directiva'),persona(4,'Elías','Ortiz','directiva'),persona(5,'Ana','Pérez','conquistador')],orden:['d1','d2','d3','d4'],cargos:{d1:'Directora',d2:'Subdirector',d3:'Secretaria',d4:'Tesorero'},guardados:[],telefonos:{},perfil:{d2:'921 555 01 20'}};
const f=window.fixture;f.emit=n=>{f.actor=n;f.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});};
const lista=()=>f.orden.map(id=>{const u=f.users.find(u=>u.id_usuario===id);return {id_usuario:id,nombre:u.nombres+' '+u.apellido,cargo:f.cargos[id],telefono:f.telefonos[id]||'',foto_path:null,url_foto:null};});
f.rpc={directiva_publicada:lista,admin_directiva_publica:()=>lista().map(d=>({...d,telefono_perfil:f.perfil[d.id_usuario]||null})),admin_contacto_directiva:({p_usuario,p_cargo,p_telefono})=>{f.cargos[p_usuario]=p_cargo;f.telefonos[p_usuario]=p_telefono;delete f.perfil[p_usuario];return null;},
 admin_ordenar_directiva:async({p_ids})=>{f.guardados.push(p_ids.join());if(f.lento)await new Promise(r=>setTimeout(r,f.lento));if(f.falla){const e=f.falla;f.falla=null;throw Object.assign(new Error(e.message),e);}f.orden=p_ids;return null;}};`;
const t=await abrirPortal({nombre:'orden',puerto:8197,cdp:9397,setup,vista:'#vistaSolicitudes',dialogo:'soContacto'});
const {send,evaluate,waitFor}=t,ver=()=>evaluate("[...document.querySelectorAll('.orden-fila')].map(f=>f.dataset.id).join()"),espera=ms=>new Promise(r=>setTimeout(r,ms));
const lugares=()=>evaluate("[...document.querySelectorAll('.orden-lugar')].map(f=>f.textContent).join()"),estado=()=>t.texto('.orden-estado');
const punto=(id,sel)=>evaluate(`(()=>{const r=document.querySelector('[data-id=${id}] ${sel}').getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2};})()`);
async function arrastrar(id,hasta,{dedo=false,sel='.orden-agarre',soltar=true}={}){
 const a=await punto(id,sel),b=await punto(hasta,'.orden-agarre'),y=b.y+(b.y>a.y?6:-6);
 const manda=(tipo,y)=>dedo?send('Input.dispatchTouchEvent',{type:{inicio:'touchStart',mueve:'touchMove',fin:'touchEnd'}[tipo],touchPoints:tipo==='fin'?[]:[{x:a.x,y}]}):send('Input.dispatchMouseEvent',{type:{inicio:'mousePressed',mueve:'mouseMoved',fin:'mouseReleased'}[tipo],x:a.x,y,button:'left',buttons:tipo==='fin'?0:1,clickCount:1});
 await manda('inicio',a.y);for(let i=1;i<=8;i++)await manda('mueve',a.y+(y-a.y)*i/8);if(soltar)await manda('fin',y);await espera(80);return ()=>manda('fin',y);
}
const tecla=async(key,code)=>{for(const type of ['keyDown','keyUp'])await send('Input.dispatchKeyEvent',{type,key,code:key,windowsVirtualKeyCode:code});await espera(60);};
const abrir=async()=>{await t.ir('administracion/solicitudes',"document.querySelectorAll('.orden-fila').length===4");await evaluate("document.querySelector('.so-contactos').open=true;document.getElementById('soDirectiva').scrollIntoView({block:'center',behavior:'instant'})");await espera(100);};
try{
 await t.entrar(0);await abrir();assert.equal(await ver(),'d1,d2,d3,d4');
 // Una sola lista; el lápiz abre a cada persona. El teléfono del perfil llega escrito, pero no se publica hasta guardar.
 const detalle=id=>t.texto(`[data-id=${id}] small`),editar=async id=>{await evaluate(`document.querySelector('[data-id=${id}] .orden-editar').click()`);await waitFor("document.querySelector('#soContacto .campo-tel')");},valorTel=()=>evaluate("document.querySelector('#soContacto form').elements.telefono.value");
 assert.equal(await evaluate("document.querySelectorAll('#soDirectiva form').length"),0);assert.equal(await detalle('d1'),'Directora · Sin teléfono');assert.equal(await detalle('d2'),'Subdirector · Teléfono sin publicar');
 const lapiz=await punto('d2','.orden-editar');for(const type of ['mousePressed','mouseReleased'])await send('Input.dispatchMouseEvent',{type,...lapiz,button:'left',clickCount:1});
 await waitFor("document.querySelector('#soContacto .campo-tel')");assert.equal(await t.texto('#soContacto h2'),'Samuel Ortega');assert.equal(await valorTel(),'921 555 01 20');assert.equal(await t.texto('#soContacto .boton-principal'),'Publicar');await t.shot('editar');
 await t.pulsar('Cancelar','#soContacto');assert.equal(await evaluate("JSON.stringify(fixture.telefonos)"),'{}');assert.equal(await detalle('d2'),'Subdirector · Teléfono sin publicar');
 await editar('d2');await t.poner('telefono','9215550188');await t.enviar();await waitFor(t.cerrado);assert.equal(await evaluate('fixture.telefonos.d2'),'921 555 01 88');assert.equal(await detalle('d2'),'Subdirector · 921 555 01 88');assert.equal(await evaluate("document.activeElement.getAttribute('aria-label')"),'Editar a Samuel Ortega');
 await editar('d2');assert.equal(await t.texto('#soContacto .boton-principal'),'Guardar');await t.poner('telefono','921');await t.enviar();assert.equal(await evaluate("document.getElementById('soContacto').open"),true);await t.poner('telefono','');await t.enviar();await waitFor(t.cerrado);assert.equal(await detalle('d2'),'Subdirector · Sin teléfono');
 await editar('d1');assert.equal(await evaluate("document.querySelector('#soContacto a').getAttribute('href')"),'#editar/d1');await t.pulsar('Editar perfil','#soContacto');await waitFor("document.getElementById('vistaSolicitudes').hidden&&!document.getElementById('soContacto').open");await abrir();assert.equal(await evaluate('fixture.guardados.length'),0);
 // Ratón: hacia abajo, hacia arriba y desde cualquier parte de la fila.
 const suelta=await arrastrar('d1','d3',{soltar:false});assert.equal(await ver(),'d2,d3,d1,d4');assert.equal(await lugares(),'1,2,3,4');await t.shot('arrastrando');await suelta();await waitFor("fixture.orden.join()==='d2,d3,d1,d4'");
 await waitFor("document.querySelector('.orden-estado').textContent==='Orden guardado.'");await t.shot('escritorio');
 await arrastrar('d4','d2',{sel:'.orden-texto'});await waitFor("fixture.orden.join()==='d4,d2,d3,d1'");assert.equal(await evaluate('fixture.guardados.length'),2);
 // Un clic sin mover no guarda; Escape cancela.
 await arrastrar('d2','d2');const a=await punto('d4','.orden-agarre');for(const type of ['mousePressed','mouseReleased'])await send('Input.dispatchMouseEvent',{type,...a,button:'left',clickCount:1});assert.equal(await evaluate('fixture.guardados.length'),2);
 const cancela=await arrastrar('d4','d3',{soltar:false});await tecla('Escape',27);await cancela();assert.equal(await ver(),'d4,d2,d3,d1');assert.equal(await evaluate('fixture.guardados.length'),2);
 // Teclado: el foco acompaña a la persona y varios movimientos seguidos terminan en el último orden.
 await evaluate("fixture.lento=150;document.querySelector('[data-id=d4] .orden-agarre').focus()");await tecla('ArrowDown',40);await tecla('ArrowDown',40);await tecla('ArrowDown',40);await tecla('ArrowDown',40);
 assert.equal(await ver(),'d2,d3,d1,d4');assert.equal(await evaluate("document.activeElement.getAttribute('aria-label')"),'Mover a Elías Ortiz');await waitFor("fixture.orden.join()==='d2,d3,d1,d4'");await tecla('ArrowUp',38);await waitFor("fixture.orden.join()==='d2,d3,d4,d1'");await evaluate('fixture.lento=0');await waitFor("document.querySelector('.orden-estado').textContent==='Orden guardado.'");
 // Si no se guarda, vuelve al orden real y lo dice.
 await evaluate("fixture.falla={code:'X',message:'function does not exist'}");await arrastrar('d1','d2');await waitFor("document.querySelector('.orden-estado').textContent.startsWith('No se pudo guardar')");assert.equal(await ver(),'d2,d3,d4,d1');assert.equal(await lugares(),'1,2,3,4');
 // Cambiar el cargo se refleja sin perder el orden.
 await editar('d2');await t.poner('cargo','Asesor');await t.enviar();await waitFor(t.cerrado);assert.equal(await detalle('d2'),'Asesor · Sin teléfono');assert.equal(await ver(),'d2,d3,d4,d1');
 // Dedo, en el celular; sobre el nombre no se toma la fila.
 await t.movil();await send('Emulation.setTouchEmulationEnabled',{enabled:true});await t.ir('inicio',"document.getElementById('vistaSolicitudes').hidden");await abrir();await t.sinDesborde('orden');
 const n=await evaluate('fixture.guardados.length');await arrastrar('d2','d4',{dedo:true,sel:'.orden-texto'});assert.equal(await evaluate('fixture.guardados.length'),n);await evaluate("document.getElementById('soDirectiva').scrollIntoView({block:'center',behavior:'instant'})");await espera(100);
 await arrastrar('d1','d2',{dedo:true});await waitFor("fixture.orden.join()==='d1,d2,d3,d4'");await waitFor("document.querySelector('.orden-estado').textContent==='Orden guardado.'");await t.shot('celular');
 // La página pública usa ese orden y con un solo directivo no hay agarre.
 await evaluate("fixture.orden=['d3','d1','d4','d2'];fixture.actor=null;fixture.listener('SIGNED_OUT',null);location.hash='publica-inicio'");await waitFor("document.querySelectorAll('#lpDirectivos article').length===4");
 assert.equal(await evaluate("[...document.querySelectorAll('#lpDirectivos h3')].map(h=>h.textContent.split(' ')[0]).join()"),'Noemí,Raquel,Elías,Samuel');
 await evaluate("fixture.orden=['d1']");await t.entrar(0);await t.ir('administracion/solicitudes',"document.querySelectorAll('.orden-editar').length===1");assert.equal(await evaluate("document.querySelector('.orden-agarre').hidden"),true);
 assert.deepEqual(t.excepciones,[]);
 console.log('Orden de Directiva UI OK: lápiz, teléfono, ratón, dedo, teclado, cancelar, fallas y página pública. '+t.output);
}finally{t.cerrar();}
