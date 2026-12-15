import assert from 'node:assert/strict';
import {abrirPortal} from './lib/portal.mjs';
// El servidor simulado reparte igual que la migración 052: una fila de turnos sobre las fechas vigentes.
const setup=`const f=window.fixture={actor:null,listener:null,llamadas:[],emit(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});},
users:[['d1','Raquel','Méndez','directiva',null],['d2','Daniel','Torres','capitan','j'],['d3','Ana','Ríos','conquistador','z']].map(([id_usuario,nombres,apellido,rol,u])=>({id_usuario,nombres,apellido,rol,unidad:u,id_unidad:u,clase:null,es_activo:true,version_perfil:1})),
nombres:{a:'Diamante',j:'Jaspe',z:'Zafiro'},orden:['a','j','z'],fila:[],act:[]};
const hoy=new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());f.mas=n=>{const d=new Date(hoy+'T12:00:00Z');d.setUTCDate(d.getUTCDate()+n);return d.toISOString().slice(0,10);};
f.crear=(id,n,tipo='regular')=>f.act.push({id,fecha:f.mas(n),fecha_fin:f.mas(n),hora:'10:00',nombre:tipo==='regular'?'Reunión general':'Nudos',tipo,estado:'borrador',version:1,cobra_cuota:true,cobro_compartido:false});
const orden=()=>f.act.filter(a=>a.tipo==='regular').sort((a,b)=>a.fecha<b.fecha?-1:1),vivas=()=>orden().filter(a=>a.estado!=='anulada');
const turnos=()=>{const v=vivas();while(f.fila.length<v.length)f.fila.push(f.orden[f.fila.length%f.orden.length]);return orden().map(a=>{const i=v.indexOf(a),u=i<0?null:f.fila[i];return {id:a.id,fecha:a.fecha,hora:a.hora,nombre:a.nombre,cancelada:i<0,id_unidad:u,unidad:u&&f.nombres[u]||null,mia:!!u&&u===f.users[f.actor].id_unidad,motivo:i<0&&f.users[f.actor].rol==='directiva'?a.motivo:null};});};
f.rpc={turnos_listar:()=>({orden:f.orden.map(u=>({id_unidad:u,nombre:f.nombres[u]})),turnos:f.orden.length?turnos():turnos().map(t=>({...t,id_unidad:null,unidad:null}))}),
 turnos_agenda:({p_desde,p_hasta})=>Object.fromEntries(turnos().filter(t=>t.unidad&&t.fecha>=p_desde&&t.fecha<=p_hasta).map(t=>[t.id,t.unidad])),
 mi_turno:()=>turnos().find(t=>t.mia&&t.fecha<=f.mas(7))||null,
 turnos_ordenar:({p_ids})=>{f.orden=p_ids;f.fila=[];return null;},
 turnos_intercambiar:({p_reunion,p_de,p_unidad,p_otra})=>{if(f.choca){f.choca=false;throw Object.assign(new Error('Los turnos cambiaron.'),{code:'40001'});}const v=vivas().map(a=>a.id),i=v.indexOf(p_reunion),j=v.indexOf(p_otra);f.fila[i]=p_unidad;f.fila[j]=p_de;return null;},
 calendario_listar:({p_desde,p_hasta})=>f.act.filter(a=>a.fecha>=p_desde&&a.fecha<=p_hasta),
 calendario_cancelar:({p_id,p_motivo})=>{const a=f.act.find(a=>a.id===p_id);a.estado='anulada';a.motivo=p_motivo;return null;}};
for(let i=0;i<10;i++)f.crear('r'+i,5+i*7);f.crear('p1',5,'practica');`;
const t=await abrirPortal({nombre:'turnos',puerto:8198,cdp:9398,setup,vista:'#vistaCalendario',dialogo:'calVentana'});
const {evaluate,waitFor}=t,ver=()=>evaluate("[...document.querySelectorAll('.tur-fila')].map(f=>f.querySelector('strong').firstChild.textContent[0]).join('')"),cambios=()=>evaluate("[...document.querySelectorAll('.tur-cambios li')].map(l=>[...l.children].map(c=>c.textContent).join(' ')).join('|')");
const corta=n=>evaluate(`new Date(fixture.mas(${n})+'T12:00:00').toLocaleDateString('es-MX',{day:'numeric',month:'short'})`);
const lapiz=i=>evaluate(`document.querySelectorAll('.tur-fila')[${i}].querySelector('.orden-editar').click()`),filas="document.querySelectorAll('.tur-fila').length===8";
try{
 // Directiva: lista por venir, la siguiente marcada y el resto a un toque.
 await t.entrar(0);assert.equal(await evaluate("document.getElementById('inicioAvisos').textContent.includes('dirige el programa')"),false);
 await t.ir('calendario/turnos',filas);assert.equal(await ver(),'DJZDJZDJ');assert.equal(await evaluate("document.querySelector('.tur-fila').dataset.estado+document.querySelectorAll('[data-estado=siguiente]').length"),'siguiente1');
 assert.equal(await evaluate("document.querySelector('#vistaCalendario .pestanas [aria-current]').textContent+document.querySelector('.cal-columnas').hidden+document.getElementById('calNueva').hidden"),'Turnostruetrue');await t.shot('turnos');
 await t.pulsar('Ver todos');assert.equal(await ver(),'DJZDJZDJZD');
 // Cambiar: la ventana dice las dos fechas antes de guardar.
 await lapiz(0);assert.equal(await cambios(),`Jaspe ${await corta(12)} → ${await corta(5)}|Diamante ${await corta(5)} → ${await corta(12)}`);
 await t.poner('unidad','z');assert.equal(await cambios(),`Zafiro ${await corta(19)} → ${await corta(5)}|Diamante ${await corta(5)} → ${await corta(19)}`);await t.shot('cambiar');
 await t.enviar();await waitFor(t.cerrado);await waitFor("document.querySelector('.tur-fila strong').textContent==='Zafiro'");assert.equal(await ver(),'ZJDDJZDJZD');
 // Si alguien lo cambió antes, no guarda y lo dice.
 await evaluate('fixture.choca=true');await lapiz(1);await t.enviar();await waitFor("document.querySelector('#calVentana [role=alert]').textContent.includes('Alguien más')");await t.pulsar('Cancelar','#calVentana');assert.equal(await evaluate(t.cerrado),true);
 // Ordenar rehace la lista sin perder el foco.
 await evaluate("document.querySelector('.orden-agarre').focus()");for(const type of ['keyDown','keyUp'])await t.send('Input.dispatchKeyEvent',{type,key:'ArrowDown',code:'ArrowDown',windowsVirtualKeyCode:40});
 await waitFor("fixture.orden.join('')==='jaz'&&document.querySelector('.tur-fila strong').textContent==='Jaspe'");assert.equal(await ver(),'JDZJDZJDZJ');assert.equal(await evaluate("document.activeElement.getAttribute('aria-label')"),'Mover a Diamante');

 // Cancelar desde la agenda muestra a qué fecha pasa cada unidad.
 await evaluate("location.hash='calendario/'+fixture.mas(5)");await waitFor("document.querySelectorAll('.cal-actividad').length===2&&!document.getElementById('calNueva').disabled");
 assert.equal(await evaluate("[...document.querySelectorAll('.cal-dirige')].map(e=>e.textContent).join()"),'Dirige Jaspe');await t.shot('agenda');
 await evaluate("[...document.querySelector('.cal-dirige').closest('.cal-actividad').querySelectorAll('button')].find(b=>b.textContent==='Cancelar actividad').click()");await waitFor("document.getElementById('calVentana').open");
 assert.match(await cambios(),new RegExp(`^Jaspe ${await corta(5)} → ${await corta(12)}\\|Diamante ${await corta(12)} → ${await corta(19)}\\|.*\\|$`));assert.equal(await t.texto('.tur-resto'),'y 4 turnos más');assert.match(await t.texto('#calVentana'),/saldo a favor/);await t.shot('cancelar');
 await t.enviar();assert.equal(await evaluate(t.cerrado),false);await t.poner('motivo','Lluvia fuerte');await t.enviar();await waitFor(t.cerrado);await waitFor("document.querySelector('.cal-actividad[data-estado=anulada]')");assert.equal(await evaluate("document.querySelectorAll('.cal-dirige').length"),0);
 await t.ir('calendario/turnos',filas);assert.equal(await ver(),'CJDZJDZJ');assert.match(await t.texto('.tur-fila small'),/Lluvia fuerte/);await t.shot('cancelada');
 await t.movil();await t.sinDesborde('turnos');await t.shot('celular');await lapiz(1);await t.sinDesborde('cambiar');await t.shot('celular-cambiar');await t.pulsar('Cancelar','#calVentana');

 // La unidad que sigue recibe el aviso en Inicio y en la campana; consulta sin poder cambiar.
 await evaluate("fixture.act.find(a=>a.id==='r1').fecha=fixture.act.find(a=>a.id==='r1').fecha_fin=fixture.mas(6)");
 await t.entrar(1);await waitFor("document.getElementById('inicioAvisos').textContent.includes('Tu unidad dirige el programa el ')");await waitFor("document.getElementById('reNoLeidas').textContent==='1'&&!document.getElementById('reNoLeidas').hidden");await t.shot('aviso');
 await evaluate("document.getElementById('resultadosCampana').click()");await waitFor("document.getElementById('reLista').textContent.includes('Jaspe dirige el programa')&&document.getElementById('reNoLeidas').hidden");await t.shot('campana');
 await t.pulsar('Ver turnos','#reLista');await waitFor("document.querySelectorAll('.tur-fila').length===8&&!document.getElementById('reNotificaciones').open");
 assert.equal(await evaluate("document.querySelectorAll('#calTurnos .orden-editar,#calTurnos .orden-agarre').length"),0);assert.ok(await evaluate("[...document.querySelectorAll('.tur-fila .insignia')].every(e=>e.closest('.tur-fila').textContent.includes('Jaspe'))&&document.querySelectorAll('.tur-fila .insignia').length>1"));assert.doesNotMatch(await t.texto('#calTurnos'),/Lluvia/);await t.sinDesborde('consulta');await t.shot('consulta');
 await t.entrar(2);await t.ir('calendario/turnos',filas);await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");assert.equal(await evaluate("document.getElementById('inicioAvisos').textContent.includes('dirige')||!document.getElementById('reNoLeidas').hidden"),false);

 // Sin unidades, sin reuniones, o sin la migración: se dice qué falta y la agenda sigue funcionando.
 await t.escritorio();await t.entrar(0);await evaluate("fixture.orden=[];fixture.act=[]");await t.ir('calendario/turnos',"document.querySelectorAll('#calTurnos .vacio').length===2");
 await evaluate("delete fixture.rpc.turnos_listar;delete fixture.rpc.turnos_agenda;fixture.orden=['a'];fixture.crear('x',0)");await t.ir('calendario',"document.querySelectorAll('.cal-actividad').length===1");assert.equal(await evaluate("document.getElementById('calTurnos').hidden&&!document.getElementById('calNueva').hidden"),true);
 await t.ir('calendario/turnos',"[...document.querySelectorAll('#calTurnos button')].some(b=>b.textContent==='Reintentar')");
 assert.deepEqual(t.excepciones,[]);
 console.log('Turnos UI OK: lista, intercambio, conflicto, orden, cancelación, avisos, consulta y celular. '+t.output);
}finally{t.cerrar();}
