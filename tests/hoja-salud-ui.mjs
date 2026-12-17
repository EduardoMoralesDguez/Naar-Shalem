import assert from 'node:assert/strict';
import fs from 'node:fs';
import {abrirPortal} from './lib/portal.mjs';
const U=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
const setup=`const f=window.fixture={actor:null,listener:null,llamadas:[],impresas:0,emit(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});},
users:[['Raquel','Méndez','directiva',null],['Laura','Mendoza','consejero','Diamante'],['Ana','Pérez','conquistador','Diamante'],['Luis','Cruz','capitan','Diamante'],['Josué','Herrera','conquistador','Jaspe'],['Baja','Ortiz','conquistador','Jaspe']].map(([nombres,apellido,rol,unidad],i)=>({id_usuario:'d0000000-0000-4000-8000-'+String(i).padStart(12,'0'),nombres,apellido,rol,unidad,clase:null,es_activo:i!==5,version_perfil:1})),
salud:{2:['O+','Penicilina','','','Rosa Pérez','mamá','9215550131'],3:['A+','','Asma',"Salbutamol\\n2 disparos <b>si hay crisis</b>",'Jorge Cruz','papá','921 555 01 32']}};
window.print=()=>{f.impresas++;f.titulo=document.title;window.dispatchEvent(new Event('afterprint'));};
const hoy=new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());
f.rpc={calendario_listar:()=>[{id:'r',fecha:hoy,fecha_fin:hoy,hora:'10:00',nombre:'Reunión',tipo:'regular',estado:'borrador'},{id:'x',fecha:hoy,fecha_fin:hoy,hora:'10:00',nombre:'Cancelado',tipo:'evento',estado:'anulada'},{id:'e',fecha:'2026-12-18',fecha_fin:'2026-12-20',hora:'08:00',nombre:'Campamento de invierno',tipo:'evento',estado:'borrador'}],
 admin_fichas_pendientes:()=>[],
 admin_hoja_salud:({p_usuarios,p_actividad})=>{if(f.falla)throw Object.assign(new Error(f.falla),{code:'22023'});return {actividad:p_actividad?{nombre:'Campamento de invierno',fecha:'2026-12-18',fecha_fin:'2026-12-20'}:null,generada_por:'Raquel Méndez',fecha:'2026-12-15',
  integrantes:f.users.flatMap((u,i)=>{if(!p_usuarios.includes(u.id_usuario))return [];const s=f.salud[i]||[null,null,null,null,null,null,null];return [{id_usuario:u.id_usuario,nombre:u.nombres+' '+u.apellido,grupo:u.unidad||'Directiva',edad:i===2?12:null,tipo_sangre:s[0],alergias:s[1],padecimientos:s[2],medicamentos:s[3],contacto_emergencia:s[4],emergencia_parentesco:s[5],emergencia_telefono:s[6],alergia_medicamentos:s[1]==null?null:'',historial:s[1]==null?null:[],historial_otro:null}];})};}};`;
const t=await abrirPortal({nombre:'hoja-salud',puerto:8199,cdp:9399,setup,vista:'#vistaSalud',dialogo:'saludVentana'});
const {evaluate,waitFor}=t,abierta="document.getElementById('saludVentana')?.open",lista="!!document.querySelector('.hs')",llamadas=()=>evaluate("fixture.llamadas.filter(l=>l.nombre==='admin_hoja_salud').length");
const fila=n=>evaluate(`[...document.querySelectorAll('.hs tbody tr')].find(r=>r.textContent.includes(${JSON.stringify(n)})).innerText`);
try{
 await t.entrar(0);await t.ir('consultar',"!document.getElementById('directorioSalud').hidden");await t.shot('directorio');
 await evaluate("document.getElementById('directorioSalud').click()");await waitFor(abierta);
 // Solo actividades vigentes que no son reuniones; la más próxima ya está elegida.
 assert.equal(await evaluate("[...document.querySelector('#saludVentana [name=actividad]').options].map(o=>o.textContent).join('|')"),'Campamento de invierno · 18 al 20 de diciembre|Sin actividad');
 assert.match(await t.texto('#saludVentana .elegir-lista'),/Raquel MéndezDirectiva.*Laura MendozaDiamante · Consejero/);assert.doesNotMatch(await t.texto('#saludVentana .elegir-lista'),/Baja/);
 assert.equal(await evaluate("document.querySelector('#saludVentana .boton-principal').disabled"),true);
 for(const n of [2,3,4])await t.marcar(U(n));await t.shot('elegir');
 // Si el servidor la rechaza, la selección sigue ahí.
 await evaluate("fixture.falla='Alguien de la lista ya no está activo. Revisa quiénes van.'");await t.enviar();await waitFor("document.querySelector('#saludVentana [role=alert]').textContent.includes('ya no está activo')");await evaluate('fixture.falla=null');
 await t.enviar();await waitFor(t.cerrado);await waitFor(lista);
 assert.equal(await t.texto('.hs h2'),'Hoja de salud · Campamento de invierno');assert.equal(await t.texto('.hs-cab p'),'18 al 20 de diciembre · 3 integrantes · 2 con cuidados especiales');assert.equal(await evaluate("[...document.querySelectorAll('.hs h3')].map(h=>h.textContent).join()"),'Diamante · 2,Jaspe · 1');
 assert.match(await fila('Ana'),/12 años[\s\S]*O\+[\s\S]*Penicilina[\s\S]*Ninguno[\s\S]*921 555 01 31[\s\S]*Rosa Pérez, mamá/);assert.match(await fila('Luis'),/<b>si hay crisis<\/b>/);assert.equal((await fila('Josué')).match(/Sin registrar/g).length,6);
 assert.equal(await t.texto('.hs-aviso'),'1 ficha incompleta:Josué Herrera');assert.match(await t.texto('.hs-pie'),/Generada por Raquel Méndez el 15 de diciembre de 2026/);await t.shot('hoja');
 await t.pulsar('Imprimir');assert.equal(await evaluate("fixture.impresas+fixture.titulo"),'1Hoja de salud · Campamento de invierno');assert.doesNotMatch(await evaluate('document.title'),/Campamento/);
 // En papel solo queda la hoja, en una página horizontal.
 await t.send('Emulation.setEmulatedMedia',{media:'print'});assert.deepEqual(await evaluate("['.panel-lateral','.portal-cabecera','#vistaSalud > .vista-cabecera','.hs-barra','.hs-aviso','.hs','.hs-pie'].map(s=>!!document.querySelector(s)?.getClientRects().length)"),[false,false,false,false,false,true,true]);await t.send('Emulation.setEmulatedMedia',{media:''});
 const pdf=async nombre=>{const b=Buffer.from((await t.send('Page.printToPDF',{preferCSSPageSize:true})).data,'base64');fs.writeFileSync(t.output+'/'+nombre+'.pdf',b);const x=b.toString('latin1');return {paginas:(x.match(/\/Type\s*\/Page\b/g)||[]).length,medida:x.match(/\/MediaBox\s*\[([^\]]+)\]/)[1].trim()};};
 assert.deepEqual(await pdf('hoja'),{paginas:1,medida:'0 0 792 612'});
 await t.movil();await t.sinDesborde('hoja');await t.shot('celular');await t.pulsar('Elegir quiénes van');await waitFor(abierta);assert.equal(await evaluate("document.querySelectorAll('#saludVentana input:checked').length"),3);await t.sinDesborde('elegir');await t.shot('celular-elegir');await t.pulsar('Cancelar','#saludVentana');await t.escritorio();
 // Completar una ficha y volver: misma lista, datos nuevos, sin elegir otra vez.
 const antes=await llamadas();await t.pulsar('Josué Herrera');await waitFor("!document.getElementById('vistaPerfil').hidden");assert.equal(await evaluate("document.querySelectorAll('.hs').length"),0);assert.equal(await evaluate("document.getElementById('volverPerfil').getAttribute('href')"),'#consultar/salud');
 await evaluate("fixture.salud[4]=['B+','','','','Elena','mamá','9215550133'];document.getElementById('volverPerfil').click()");await waitFor(lista);assert.equal(await llamadas(),antes+1);assert.equal(await evaluate("document.querySelector('.hs-aviso').hidden&&!document.getElementById('saludVentana').open"),true);assert.equal(await t.texto('.hs-cab p'),'18 al 20 de diciembre · 3 integrantes · 2 con cuidados especiales');
 // Lista larga: varias páginas con los datos completos.
 await evaluate("for(let i=10;i<60;i++){fixture.users.push({...fixture.users[2],id_usuario:'d0000000-0000-4000-8000-'+String(i).padStart(12,'0'),nombres:'Persona '+i});fixture.salud[fixture.users.length-1]=fixture.salud[3];}");
 await t.pulsar('Elegir quiénes van');await waitFor(abierta);await t.pulsar('Marcar los que se ven','#saludVentana');await t.poner('actividad','');await t.enviar();await waitFor(t.cerrado);await waitFor("document.querySelectorAll('.hs tbody tr').length===55");assert.equal(await t.texto('.hs h2'),'Hoja de salud');assert.ok((await pdf('larga')).paginas>2);
 // Al cerrar sesión no queda nada; otra cuenta no llega a la hoja.
 await t.entrar(1);assert.equal(await evaluate("document.querySelectorAll('.hs').length"),0);const total=await llamadas();await t.ir('consultar',"!document.getElementById('directorio').hidden");assert.equal(await evaluate("document.getElementById('directorioSalud').hidden"),true);
 await evaluate("location.hash='consultar/salud'");await waitFor("location.hash==='#consultar'");assert.equal(await evaluate("document.getElementById('vistaSalud').hidden"),true);assert.equal(await llamadas(),total);
 assert.deepEqual(t.excepciones,[]);
 console.log('Hoja de salud UI OK: selección, hoja, faltantes, impresión, regreso, celular y permisos. '+t.output);
}finally{t.cerrar();}
