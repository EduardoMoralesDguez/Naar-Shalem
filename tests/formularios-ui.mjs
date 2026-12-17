// Reglas de captura de los formularios, escribiendo con teclado en un navegador real.
import {abrirPortal} from './lib/portal.mjs';
import assert from 'node:assert/strict';
const setup=`
const persona=(n,nombres,apellido,rol)=>({id_usuario:'d0000000-0000-4000-8000-'+String(n).padStart(12,'0'),nombres,apellido,rol,unidad:'Jaspe',clase:'Amigo',es_activo:true,es_directiva:rol==='directiva'});
window.fixture={actor:null,listener:null,llamadas:[],users:[persona(1,'Raquel','Méndez','directiva'),persona(2,'Ana','Pérez','conquistador')]};
const f=window.fixture;f.emit=n=>{f.actor=n;f.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});};
f.datos={fecha_nacimiento:'2014-03-09',correo_personal:'ana@example.com',telefono_personal:'+52 921 555 0111',nombre_tutor:'Marta Ramos',telefono_tutor:'+1 305 555 0199',cuenta_estado:'Sin cuenta',version_salud:1,alergias:'',padecimientos:'',medicamentos:'',tipo_sangre:null,contacto_emergencia:'Marta Ramos',emergencia_parentesco:null,emergencia_telefono:'+52 921 555 0122'};
f.rpc={perfil_personales:()=>f.datos,admin_personales:({p_datos})=>{f.guardado=p_datos;return null;},admin_salud:({p_datos})=>{f.salud=p_datos;return 2;}};`;
const t=await abrirPortal({nombre:'formularios',puerto:8196,cdp:9396,setup,vista:'#consulta',dialogo:'prueba'});
const {send,evaluate,waitFor}=t,igual=async(expr,valor,nota)=>assert.equal(await evaluate(expr),valor,nota);
const s=x=>JSON.stringify(x),valor=sel=>evaluate(`document.querySelector(${s(sel)}).value`),error=sel=>evaluate(`document.querySelector(${s(sel)}).closest('label').querySelector('.campo-error')?.textContent||''`);
const foco=sel=>evaluate(`{const e=document.querySelector(${s(sel)});e.focus();e.select?.();}`),salir=()=>evaluate('document.activeElement.blur()');
const teclear=async texto=>{for(const c of texto)await send('Input.dispatchKeyEvent',{type:'char',text:c});};
const borrar=async()=>{for(const type of ['keyDown','keyUp'])await send('Input.dispatchKeyEvent',{type,key:'Backspace',code:'Backspace',windowsVirtualKeyCode:8});};
const escribir=async(sel,texto)=>{await foco(sel);await teclear(texto);await salir();return valor(sel);};
try{
 await send('Emulation.setFocusEmulationEnabled',{enabled:true});
 // Solicitud pública: teléfono, nombre, correo y fecha.
 await evaluate("location.hash='publica-contacto'");await waitFor("document.querySelector('#lpSolicitud .campo-tel')");
 const L='#lpSolicitud ',tel=L+'[name=telefono]',pasos=v=>evaluate(`document.querySelectorAll('#lpSolicitud .lp-paso').forEach(f=>{f.hidden=${v}&&f.dataset.paso!=='1';})`);
 // La solicitud va en tres pasos; aquí se muestran juntos para revisar cada campo.
 await pasos(false);await igual(`document.querySelectorAll('#lpSolicitud .campo-bandera').length`,3);
 await foco(tel);await teclear('921a228-56149');assert.equal(await valor(tel),'921 228 56 14');
 await borrar();await borrar();await borrar();assert.equal(await valor(tel),'921 228 5');
 await evaluate(`document.querySelector(${s(tel)}).setSelectionRange(4,4)`);await borrar();assert.equal(await valor(tel),'922 285');await igual(`document.querySelector(${s(tel)}).selectionStart`,2);
 await salir();assert.equal(await error(tel),'Faltan 4 dígitos');await igual(`document.querySelector(${s(tel)}).getAttribute('aria-invalid')`,'true');
 for(const texto of ['+52 921 228 5614','5219212285614','(921) 228-5614']){await foco(tel);await send('Input.insertText',{text:texto});assert.equal(await valor(tel),'921 228 56 14',texto);}
 await salir();assert.equal(await error(tel),'');
 assert.equal(await escribir(L+'[name=nombre_tutor]',"  María  José O'Neil-Nuñ3z "),"María José O'Neil-Nuñz");
 assert.equal(await escribir(L+'[name=correo]','Ana Ruiz@GMAIL.com'),'anaruiz@gmail.com');
 for(const [c,m] of [['ana','Falta la @'],['ana@gmail','El correo está incompleto']]){await escribir(L+'[name=correo]',c);assert.equal(await error(L+'[name=correo]'),m);}
 const nace=L+'[name=fecha_nacimiento]',ponerFecha=v=>evaluate(`{const e=document.querySelector(${s(nace)});e.focus();e.value='${v}';e.dispatchEvent(new Event('input',{bubbles:true}));e.blur();}`);
 await ponerFecha('2999-01-01');assert.equal(await error(nace),'No puede ser una fecha futura');await igual("document.querySelector('#lpSolicitud .campo-edad')",null);
 await ponerFecha('2000-01-01');assert.match(await t.texto('#lpSolicitud .campo-edad'),/^\d+ años$/);
 // Al enviar incompleto se marca lo que falta y el foco va al primero.
 await evaluate("document.querySelector('#lpSolicitud [type=submit]').click()");await igual("document.activeElement.name",'nombre_menor');assert.equal(await error(L+'[name=nombre_menor]'),'Falta este dato');
 await t.movil();await t.sinDesborde('solicitud');await t.shot('solicitud');await t.escritorio();
 await evaluate("document.getElementById('lpSolicitud').reset()");await pasos(true);await waitFor("!document.querySelector('#lpSolicitud .campo-error')");

 // Datos personales: lo guardado se ve sin +52 y un número anterior no se pierde.
 await t.entrar(0);await t.ir('perfil/d0000000-0000-4000-8000-000000000002',"document.querySelector('#personalesForm .campo-tel')");
 const P='#personalesForm ',personal=P+'[name=telefono_personal]',tutor=P+'[name=telefono_tutor]',guardar=()=>evaluate("fixture.guardado=null;document.querySelector('#personalesForm button').click()");
 assert.equal(await valor(personal),'921 555 01 11');assert.equal(await valor(tutor),'+1 305 555 0199');
 await guardar();await waitFor('fixture.guardado');await igual('fixture.guardado.telefono_personal','921 555 01 11');await igual('fixture.guardado.telefono_tutor','+1 305 555 0199');
 await waitFor("!document.querySelector('#personalesForm button').disabled");
 await escribir(personal,'921');await guardar();await igual('fixture.guardado',null);await igual('document.activeElement.name','telefono_personal');
 await foco(personal);await borrar();await guardar();await waitFor('fixture.guardado');await igual('fixture.guardado.telefono_personal','');
 await t.shot('personales');
 // El teléfono del tutor es el de emergencia en la ficha.
 await t.ir('ficha/d0000000-0000-4000-8000-000000000002',"document.querySelector('#vistaFicha .ficha-grid a')");
 await igual("document.querySelector('#vistaFicha .ficha-grid a').getAttribute('href')",'tel:+13055550199');

 // Campos que se agregan después: dinero, enteros, enlace y color.
 await evaluate(`document.body.insertAdjacentHTML('beforeend','<dialog id="prueba" open><form><label>Importe<input id="cuMonto" type="number" min="0.01" max="100000" step="0.01" required></label><label>Puntos<input name="puntos" type="number" min="1" max="10000"></label><label>Enlace<input name="enlace" type="url"></label><label>Color<input name="color"></label></form></dialog>')`);
 {const D='#prueba ';await waitFor("document.querySelector('#prueba .campo-dinero')");
 assert.equal(await escribir('#prueba #cuMonto','-1e0.5'),'10.5');assert.equal(await error('#prueba #cuMonto'),'');
 assert.equal(await escribir('#prueba #cuMonto','12.349'),'12.34');await escribir('#prueba #cuMonto','0');assert.equal(await error('#prueba #cuMonto'),'Mínimo 0.01');
 assert.equal(await escribir(D+'[name=puntos]','1.5e'),'15');await escribir(D+'[name=puntos]','99999');assert.equal(await error(D+'[name=puntos]'),'Máximo 10,000');
 assert.equal(await escribir(D+'[name=enlace]','drive.google.com/x'),'https://drive.google.com/x');assert.equal(await error(D+'[name=enlace]'),'');await escribir(D+'[name=enlace]','hola');assert.equal(await error(D+'[name=enlace]'),'El enlace está incompleto');
 assert.equal(await escribir(D+'[name=color]','13g854a9'),'#13854A');await escribir(D+'[name=color]','12');assert.equal(await error(D+'[name=color]'),'Faltan caracteres del color');}
 assert.deepEqual(t.excepciones,[]);
 console.log('Formularios UI OK: teléfonos, nombres, correo, fechas, importes, enlaces, color y errores. '+t.output);
}finally{t.cerrar();}
