import assert from 'node:assert/strict';
import http from 'node:http';
import {abrirPortal} from './lib/portal.mjs';
// Las pantallas hablan con las funciones SQL reales en una base efímera, no con una imitación.
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
await db.exec(sql('migrations/057_pagina.sql'));
const ciclo=(await q('select id_ciclo c from ciclos where es_activo')).rows[0].c;
const unidad=(await q("insert into unidades(id_unidad,id_ciclo,nombre) values(gen_random_uuid(),$1,'Diamante') returning id_unidad u",[ciclo])).rows[0].u,clase=(await q('select id_clase c,nombre from clases where es_activa order by nombre limit 1')).rows[0];
await q("update usuarios set nombres='Raquel',apellido='Méndez' where id_usuario=$1",[uid(4)]);
// [número, nombre, cargo, horas desde que entró, dispositivos]
const gente=[[5,'Marcos','Salinas','directiva',26,2],[6,'Elena','Fuentes','directiva',100,1],[7,'Laura','Mendoza','consejero',1,1],[8,'Daniel','Torres','capitan',1,1],[9,'Luis','Cruz','conquistador',300,1],[10,'Mateo','Ríos','conquistador',null,0]];
for(const [n,nombres,apellido,rol,horas,equipos] of gente){
 await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,$3,'conquistador')",[uid(n),nombres,apellido]);
 await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo]);
 await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4,id_clase=$5 where id_usuario=$1',[uid(n),rol,ciclo,rol==='directiva'?null:unidad,rol==='consejero'?clase.c:null]);
 await q("insert into auth.users(id,email,last_sign_in_at) values($1,$2,now()-$3*interval '1 hour')",[aid(n),`p${n}@club.test`,horas]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);
 for(let i=0;i<equipos;i++)await q("insert into auth.sessions(user_id,updated_at) values($1,now()-$2*interval '1 hour')",[aid(n),horas]);
}
await q("insert into privado.administradores(id_usuario,principal) values($1,true)",[uid(4)]);await q('update auth.users set last_sign_in_at=now() where id=$1',[aid(4)]);
await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Sara','Ponce','conquistador')",[uid(11)]);await q("insert into privado.invitaciones_cuenta(id_usuario,correo,estado) values($1,'sara@club.test','Aprobada')",[uid(11)]);
await q("insert into privado.hojas_salud(generada_por,actividad,cuantos,generada_en) values($1,'Camporee',24,now()-interval '1 day')",[uid(6)]).catch(()=>q("insert into privado.hojas_salud(id,generada_por,actividad,cuantos,generada_en) values(gen_random_uuid(),$1,'Camporee',24,now()-interval '1 day')",[uid(6)]));
let fila=Promise.resolve();const cuentas=[4,5,7];
const servidor=http.createServer((req,res)=>{let t='';req.on('data',d=>t+=d);req.on('end',()=>{fila=fila.then(async()=>{
 res.setHeader('Access-Control-Allow-Origin','*');const {actor,nombre,datos}=JSON.parse(t),k=Object.keys(datos);
 try{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(cuentas[actor])]);await db.exec('SET ROLE authenticated');
  res.end(JSON.stringify({r:(await q(`select public.${nombre}(${k.map((x,i)=>`${x}=>$${i+1}`).join()}) r`,k.map(x=>datos[x]))).rows[0].r}));
 }catch(e){res.end(JSON.stringify({code:e.code,message:e.message}));}
});});});
await new Promise(r=>servidor.listen(8205,'127.0.0.1',r));
const setup=`const f=window.fixture={actor:null,listener:null,llamadas:[],emit(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});},
users:${JSON.stringify([[4,'Raquel','Méndez','directiva'],gente[0],gente[2]].map(([n,nombres,apellido,rol])=>({id_usuario:uid(n),nombres,apellido,rol,unidad:null,id_unidad:null,clase:null,es_activo:true,version_perfil:1})))}};
f.rpc=Object.fromEntries(${JSON.stringify(['permiso','directiva','cuentas','estado','historial','nombrar','quitar_cargo','respaldo','cerrar_sesiones','bloquear'])}.map(n=>['pagina_'+n,async datos=>{if(f.corta)throw new Error('Failed to fetch');const x=await (await fetch('http://127.0.0.1:8205',{method:'POST',body:JSON.stringify({actor:f.actor,nombre:'pagina_'+n,datos})})).json();if(x.code)throw Object.assign(new Error(x.message),{code:x.code});return x.r;}]));`;
const t=await abrirPortal({nombre:'pagina',puerto:8204,cdp:9404,setup,vista:'#vistaPagina',dialogo:'paginaVentana',conWorker:true});
const {evaluate,waitFor}=t,V='#paginaVentana ',abierta="document.getElementById('paginaVentana').open",listo="!document.getElementById('vistaPagina').hidden&&!document.querySelector('#paContenido .cargando')&&document.getElementById('paContenido').childElementCount>0";
const estado=s=>waitFor(`document.getElementById('paEstado').textContent.includes(${JSON.stringify(s)})`),abrir=async b=>{await t.pulsar(b);await waitFor(abierta);},guardar=async s=>{await t.enviar();await waitFor(t.cerrado);await estado(s);};
const ruta=r=>t.ir('pagina/'+r,`${listo}&&document.querySelector('[data-pa][aria-current]').dataset.pa===${JSON.stringify(r)}`),contenido=()=>t.texto('#paContenido');
const botones=n=>evaluate(`[...document.querySelectorAll('[data-cuenta="${uid(n)}"] button')].map(b=>b.textContent).join()`),fuera=s=>evaluate(`document.getElementById('avisoGlobal').textContent.includes(${JSON.stringify(s)})`);
try{
 await waitFor('navigator.serviceWorker.controller');
 // Directiva: yo primero, sin botones sobre mí.
 await t.entrar(0);await waitFor("!document.getElementById('panelPagina').hidden");assert.equal(await t.texto('#sesionRol'),'Directiva');const flecha="document.getElementById('botonRegresar')";assert.equal(await evaluate(flecha+'.hidden'),true);
 // La flecha regresa por donde se vino, sin salir del portal; en Inicio no aparece.
 await t.ir('pagina/historial',listo);await t.ir('pagina/estado',listo);assert.equal(await evaluate(flecha+'.hidden'),false);await evaluate(flecha+'.click()');await waitFor("location.hash==='#pagina/historial'");
 await evaluate(flecha+'.click()');await waitFor("location.hash==='#inicio'&&"+flecha+'.hidden');await t.ir('pagina',listo);
 assert.deepEqual(await evaluate("[...document.querySelectorAll('#paContenido .pa-fila strong')].map(s=>s.textContent)"),['Raquel Méndez','Elena Fuentes','Marcos Salinas','Raquel Méndez','Sin respaldo']);assert.match(await contenido(),/Raquel MéndezTúEntró hoy, \d+:\d\d/);assert.equal(await evaluate("[...document.querySelectorAll('#paContenido button')].filter(b=>b.textContent==='Quitar cargo').length"),2);await t.shot('directiva');
 // Nombrar: dice qué podrá ver y qué deja.
 await abrir('Nombrar directivo');assert.match(await t.texto(V+'select'),/Laura Mendoza · Consejero/);await t.poner('integrante',uid(7));assert.equal(await t.texto(V+'.pa-efecto'),`Podrá ver fichas de salud, dinero y cuentas.Dejará la unidad Diamante y la clase ${clase.nombre}.`);await t.shot('nombrar');
 await t.poner('integrante',uid(10));assert.match(await t.texto(V+'.pa-efecto'),/Dejará la unidad Diamante\./);await guardar('Mateo Ríos ya es parte de la Directiva');assert.match(await contenido(),/Mateo RíosTodavía no ha entrado/);
 await abrir('Quitar cargo a Mateo Ríos');assert.equal(await evaluate(`document.querySelector('${V}.boton-peligro').textContent`),'Quitar cargo');await t.shot('quitar');await guardar('ya no es parte');
 await abrir('Elegir respaldo');await t.shot('respaldo');await t.poner('directivo',uid(5));await guardar('Respaldo guardado');assert.match(await contenido(),/Marcos SalinasRespaldo/);assert.equal(await evaluate("[...document.querySelectorAll('#paContenido button')].filter(b=>b.textContent==='Quitar cargo').length"),1);

 // Cuentas: buscar sin acentos, filtrar, cerrar sesiones, bloquear y desbloquear.
 await ruta('cuentas');assert.equal(await botones(4),'');assert.equal(await botones(5),'Cerrar sesiones');assert.equal(await botones(9),'Cerrar sesiones,Bloquear');assert.match(await contenido(),/Daniel TorresCapitán · 1 dispositivo · Entró/);await t.shot('cuentas');
 const antes=t.dialogos.length;await t.pulsar('Cerrar sesiones de Daniel Torres');await estado('Se cerraron las sesiones de Daniel Torres');assert.equal(t.dialogos.length,antes+1);assert.equal(await botones(8),'Bloquear');
 await abrir('Bloquear a Luis Cruz');await t.shot('bloquear');await guardar('quedó bloqueada');assert.equal(await botones(9),'Desbloquear');
 const filas=()=>evaluate("[...document.querySelectorAll('[data-cuenta] strong')].map(s=>s.textContent).join()");await t.pulsar('Bloqueadas 1');assert.equal(await filas(),'Luis Cruz');await t.pulsar('Todas 7');
 await evaluate("{const b=document.querySelector('#vistaPagina input[type=search]');b.value='rios';b.dispatchEvent(new Event('input'));}");assert.equal(await filas(),'Mateo Ríos');await evaluate("{const b=document.querySelector('#vistaPagina input[type=search]');b.value='';b.dispatchEvent(new Event('input'));}");
 await t.pulsar('Desbloquear a Luis Cruz');await estado('Luis Cruz ya puede entrar');assert.equal(await botones(9),'Bloquear');

 // Estado: la versión la informa el propio programa instalado.
 await ruta('estado');assert.match(await contenido(),/NotificacionesSin configurar/);assert.match(await contenido(),/Correos1 sin enviar.*Sin enviarSara PonceVer cuenta/);assert.match(await contenido(),/Espacio✓ Con espacioDatos\d+ MB de 500 MBFotos0 MB de 1 GB/);assert.match(await contenido(),/Versión✓ Al díaPágina\d+ de \w+Base de datos0[56]\d/);assert.equal(await evaluate("document.querySelector('#paContenido a').getAttribute('href')"),'#perfil/'+uid(11));await t.shot('estado');

 // Historial: lo de hoy y lo que ya existía, por grupo.
 await ruta('historial');const hechos=()=>evaluate("[...document.querySelectorAll('.pa-hecho strong')].map(s=>s.textContent)");
 assert.deepEqual((await hechos()).slice(0,6),['Desbloqueó la cuenta de Luis Cruz','Bloqueó la cuenta de Luis Cruz','Cerró las sesiones de Daniel Torres','Eligió de respaldo a Marcos Salinas','Quitó el cargo de Directiva a Mateo Ríos','Nombró directivo a Mateo Ríos']);await t.shot('historial');
 await t.pulsar('Salud');await waitFor("document.querySelectorAll('.pa-hecho').length===1");assert.match(await contenido(),/Ayer, \d+:\d\dGeneró la hoja de salud de 24 integrantesElena Fuentes/);await t.pulsar('Dinero');await waitFor("document.querySelector('.te-nadie')");assert.match(await contenido(),/Aún no hay movimientos/);
 await db.exec('RESET ROLE');await q("insert into privado.pagina_bitacora(autor,accion,afectado,creado_en) select $1,'sesiones',$2,now()-n*interval '1 hour' from generate_series(1,60) n",[uid(4),uid(8)]);
 await t.pulsar('Cuentas','#paContenido');await waitFor("document.querySelectorAll('.pa-hecho').length===50");await t.pulsar('Ver más');await waitFor("document.querySelectorAll('.pa-hecho').length>60");assert.equal(await evaluate("[...document.querySelectorAll('#paContenido button')].some(b=>b.textContent==='Ver más')"),false);
 // Sin señal se puede reintentar.
 await evaluate('fixture.corta=true');await t.ir('pagina/estado',"!!document.querySelector('#paContenido .vacio')");await evaluate('fixture.corta=false');await t.pulsar('Reintentar');await waitFor(listo+"&&!document.querySelector('#paContenido .vacio')");

 // Celular.
 await t.movil();for(const r of ['directiva','cuentas','estado','historial']){await ruta(r);await t.sinDesborde(r);assert.equal(await evaluate("(n=>n.scrollWidth<=n.clientWidth)(document.querySelector('#vistaPagina .pestanas'))"),true,'Pestañas completas en '+r);await evaluate('scrollTo(0,0)');await t.shot(r+'-celular');}
 await ruta('directiva');await abrir('Nombrar directivo');await t.sinDesborde('nombrar');await t.shot('nombrar-celular');await t.pulsar('Cancelar');await waitFor(t.cerrado);await t.escritorio();

 // El respaldo entra, pero no cambia al principal ni elige respaldo.
 await t.entrar(1);await waitFor("!document.getElementById('panelPagina').hidden");await t.ir('pagina',listo);assert.equal(await evaluate("[...document.querySelectorAll('#paContenido button')].map(b=>b.getAttribute('aria-label')).join()"),'Quitar cargo a Elena Fuentes');await ruta('cuentas');assert.equal(await botones(4),'');
 // Otro directivo: ni menú ni dirección. Un consejero tampoco.
 await db.exec('RESET ROLE');await q('delete from privado.administradores where not principal');
 await t.entrar(2);await t.entrar(1);await evaluate("location.hash='pagina/cuentas'");await waitFor("location.hash==='#inicio'");assert.equal(await fuera('solo para el administrador'),true);assert.equal(await evaluate("document.getElementById('panelPagina').hidden"),true);
 await t.ir('registrar',"!document.getElementById('editor').hidden&&document.querySelector('#editor [name=rol] [value=directiva]').disabled");
 await t.entrar(2);await evaluate("location.hash='pagina'");await waitFor("location.hash==='#inicio'");assert.equal(await evaluate("document.getElementById('panelPagina').hidden"),true);
 // Bloqueo con el portal abierto: el siguiente rechazo del servidor lleva a la pantalla que lo explica.
 await evaluate("fixture.rpc.cuenta_situacion=()=>fixture.situacion;fixture.rpc.directiva_publicada=()=>[{nombre:'Raquel Méndez',cargo:'Directora',telefono:'921 555 01 11'},{nombre:'Marcos Salinas',cargo:'Tesorero',telefono:null}];fixture.situacion='bloqueada';fixture.sinPerfil=true;window.dispatchEvent(new Event('acceso-negado'))");
 const aviso="document.getElementById('sinAcceso')";await waitFor(aviso+".querySelector('li')");assert.equal(await t.texto('#sinAcceso h1'),'Tu cuenta está bloqueada');assert.deepEqual(await evaluate("[...document.querySelectorAll('#sinAcceso a')].map(a=>a.getAttribute('href'))"),['tel:9215550111']);assert.equal(await evaluate("document.getElementById('aplicacion').hidden&&document.getElementById('panelEstadoAcceso').hidden"),true);
 await t.shot('cuenta-bloqueada');await t.movil();await t.sinDesborde('cuenta bloqueada');await t.shot('cuenta-bloqueada-celular');await t.escritorio();
 // Volver a intentar: sigue bloqueada y después ya puede entrar.
 const otra=()=>t.pulsar('Volver a intentar','#sinAcceso');await otra();await waitFor(aviso+".querySelector('li')&&!"+aviso+".hidden");
 await evaluate("fixture.situacion='inactiva'");await otra();await waitFor(aviso+".querySelector('h1')?.textContent==='Tu perfil está desactivado'");
 await evaluate("fixture.situacion='activa';fixture.sinPerfil=false");await otra();await waitFor("!document.getElementById('aplicacion').hidden&&"+aviso+".hidden");
 await evaluate("fixture.situacion='bloqueada';fixture.sinPerfil=true;fixture.emit(1)");await waitFor(aviso+".querySelector('li')");await t.pulsar('Cerrar sesión','#sinAcceso');await waitFor(aviso+".hidden&&!document.getElementById('portadaPublica').hidden");
 // Entró con el enlace de la invitación sin crear su contraseña: se le pide antes de abrir el portal.
 await evaluate("fixture.situacion='sin_clave';fixture.sinPerfil=false;fixture.emit(2)");await waitFor("document.querySelector('#activarCuenta h1')?.textContent==='Crea tu contraseña'");assert.equal(await evaluate("document.getElementById('aplicacion').hidden&&location.search==='?activar=1'"),true);await t.shot('falta-contrasena');
 assert.deepEqual(t.excepciones,[]);console.log('Página UI OK: cargos, respaldo, cuentas, estado, historial, celular y accesos. Capturas: '+t.output);
}finally{t.cerrar();servidor.close();await db.close();}
