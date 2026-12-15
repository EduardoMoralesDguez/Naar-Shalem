import './lib/reloj.mjs'; // 17 de junio: el servidor decide la fecha de hoy.
import assert from 'node:assert/strict';
import http from 'node:http';
import fs from 'node:fs';
import {abrirPortal} from './lib/portal.mjs';
// Las pantallas hablan con las funciones SQL reales en una base efímera, no con una imitación.
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
await db.exec(sql('migrations/055_tesoreria.sql'));
const ciclo=(await db.query('select id_ciclo c,anio from ciclos where es_activo')).rows[0],anio=ciclo.anio;
const gente=[[10,'Sofía','Ramos','conquistador','Diamante'],[11,'Luis','Cruz','capitan','Diamante'],[12,'Laura','Mendoza','consejero','Diamante'],[13,'Ana','Ríos','conquistador','Jaspe']],unidades={};
await db.query('update privado.inscripciones set activo=false where id_ciclo=$1',[ciclo.c]);
for(const u of ['Diamante','Jaspe'])unidades[u]=(await db.query('insert into unidades(id_unidad,id_ciclo,nombre) values(gen_random_uuid(),$1,$2) returning id_unidad',[ciclo.c,u])).rows[0].id_unidad;
for(const [n,nombres,apellido,rol,u] of gente){
 await db.query("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,$3,'conquistador')",[uid(n),nombres,apellido]);
 await db.query("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,$3)",[uid(n),ciclo.c,anio+'-01-01']);
 await db.query('insert into privado.inscripcion_tramos(id_usuario,id_ciclo,desde) values($1,$2,$3)',[uid(n),ciclo.c,anio+'-01-01']);
 await db.query('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4 where id_usuario=$1',[uid(n),rol,ciclo.c,unidades[u]]);
 await db.query('insert into auth.users(id) values($1)',[aid(n)]);await db.query('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);
}
let fila=Promise.resolve();const cuentas=[4,10,11];
const servidor=http.createServer((req,res)=>{let t='';req.on('data',d=>t+=d);req.on('end',()=>{fila=fila.then(async()=>{
 res.setHeader('Access-Control-Allow-Origin','*');const {actor,nombre,datos}=JSON.parse(t),k=Object.keys(datos);
 try{await db.exec('RESET ROLE');await db.query("select set_config('request.jwt.claim.sub',$1,false)",[aid(cuentas[actor])]);await db.exec('SET ROLE authenticated');
  const r=await db.query(`select public.${nombre}(${k.map((x,i)=>`${x}=>$${i+1}`).join()}) r`,k.map(x=>datos[x]&&typeof datos[x]==='object'?JSON.stringify(datos[x]):datos[x]));res.end(JSON.stringify({r:r.rows[0].r}));
 }catch(e){res.end(JSON.stringify({code:e.code,message:e.message}));}
});});});
await new Promise(r=>servidor.listen(8202,'127.0.0.1',r));
const setup=`const f=window.fixture={actor:null,listener:null,llamadas:[],emit(n){this.actor=n;this.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});},
users:${JSON.stringify([[4,'Raquel','Méndez','directiva',null],...gente.slice(0,2)].map(([n,nombres,apellido,rol,u])=>({id_usuario:uid(n),nombres,apellido,rol,unidad:u,id_unidad:u&&unidades[u],clase:null,es_activo:true,version_perfil:1})))}};
f.rpc=Object.fromEntries(${JSON.stringify(['panel','cobro_guardar','cobro_eliminar','beca','pago','pago_anular','parches_guardar','encargo_guardar','encargo_eliminar','comprar','compra_deshacer','entregar','gasto_guardar','gasto_eliminar'])}.map(n=>['tesoreria_'+n,async datos=>{if(f.corta)throw new Error('Failed to fetch');const x=await (await fetch('http://127.0.0.1:8202',{method:'POST',body:JSON.stringify({actor:f.actor,nombre:'tesoreria_'+n,datos})})).json();if(x.code)throw Object.assign(new Error(x.message),{code:x.code});return x.r;}]));
URL.createObjectURL=b=>{f.archivo=b;return 'blob:x';};HTMLAnchorElement.prototype.click=new Proxy(HTMLAnchorElement.prototype.click,{apply(fn,a,x){if(a.download){f.nombre=a.download;return;}return Reflect.apply(fn,a,x);}});`;
const t=await abrirPortal({nombre:'tesoreria',puerto:8201,cdp:9401,setup,vista:'#vistaTesoreria',dialogo:'tesoreriaVentana'});
const {evaluate,waitFor}=t,V='#tesoreriaVentana ',abierta="document.getElementById('tesoreriaVentana').open",listo="!document.getElementById('vistaTesoreria').hidden&&!document.querySelector('#teContenido .cargando')&&document.getElementById('teContenido').childElementCount>0";
const estado=s=>waitFor(`document.getElementById('teEstado').textContent.includes(${JSON.stringify(s)})`),alerta=s=>waitFor(`document.querySelector('${V}form > [role=alert]').textContent.includes(${JSON.stringify(s)})`);
const guardar=async s=>{await t.enviar();await waitFor(t.cerrado);await estado(s);},abrir=async b=>{await t.pulsar(b);await waitFor(abierta);},ruta=r=>t.ir('tesoreria/'+r,`${listo}&&document.querySelector('[data-te][aria-current]').dataset.te===${JSON.stringify(r.split('/')[0])}`);
const contenido=()=>t.texto('#teContenido'),cifras=()=>evaluate("[...document.querySelectorAll('.te-cifras b')].map(b=>b.textContent).join()"),resumen=()=>t.texto(V+'.te-resumen');
const reparto=()=>evaluate(`[...document.querySelectorAll('${V}.te-deuda')].map(l=>l.querySelector('strong').textContent+'='+l.querySelector('input').value).join()`);
const repartir=(i,v)=>evaluate(`(()=>{const c=document.querySelectorAll('${V}.te-deuda input')[${i}];c.value='${v}';c.dispatchEvent(new Event('input',{bubbles:true}));})()`);
try{
 // Directiva empieza sin cobros y crea uno para todos.
 await t.entrar(0);assert.equal(await evaluate("document.getElementById('panelTesoreria').hidden"),false);await t.ir('tesoreria',listo);assert.equal(await t.texto('#teContenido .vacio h3'),'Aún no hay cobros');assert.equal(await t.texto('#teCiclo'),'Ciclo '+anio);await t.shot('vacio');
 await abrir('Nuevo cobro');assert.equal(await evaluate(`document.querySelector('${V}.elegir')?.hidden??document.querySelector('${V}.te-resumen').previousElementSibling.hidden`),true);
 await t.poner('nombre','Inscripción '+anio);await t.poner('importe','350');await t.poner('limite',anio+'-01-31');assert.equal(await resumen(),'3 integrantesTotal $1,050');await t.shot('nuevo-cobro');await guardar('Cobro creado');
 assert.match(await contenido(),/\$0 de \$1,0500 pagados3 sin pagar/);assert.match(await contenido(),/3 atrasados/);
 // Otro eligiendo integrantes; el nombre repetido no borra lo escrito.
 await abrir('Nuevo cobro');await t.poner('nombre','Inscripción '+anio);await t.poner('importe','850.50');await t.poner('limite',anio+'-07-12');await t.poner('quienes','elegir');await t.enviar();await alerta('Elige al menos a un integrante');for(const n of [10,12])await t.marcar(uid(n));assert.equal(await resumen(),'2 integrantesTotal $1,701');await t.enviar();await alerta('ese nombre');await t.poner('nombre','Campamento de julio');await guardar('Cobro creado');
 assert.equal(await cifras(),'$0,$2,751,$1,050');assert.match(await contenido(),/Faltan 25 días/);

 // Pago repartido: primero lo que vence antes, se puede cambiar y no pasa de lo que debe.
 await ruta('integrantes');assert.match(await contenido(),/^IntegrantesDeben\$2,751/);await t.shot('integrantes');
 await abrir('Registrar pago');await t.poner('usuario',uid(10));await t.poner('importe','500');assert.equal(await reparto(),`Inscripción ${anio}=350,Campamento de julio=150`);assert.equal(await resumen(),'Después de este pago debe$700.50');assert.equal(await t.texto(V+'.boton-principal'),'Guardar $500');
 await repartir(0,'200');assert.equal(await resumen(),'Falta repartir$150');await t.enviar();await alerta('Reparte los $500 completos');await repartir(1,'300');await t.poner('referencia','003105');await t.shot('pago');
 // Sin conexión no se guarda ni se pierde lo escrito.
 await evaluate('fixture.corta=true');await t.enviar();await alerta('No hay conexión');assert.equal(await reparto(),`Inscripción ${anio}=200,Campamento de julio=300`);await evaluate('fixture.corta=false');await guardar('Pago guardado');
 await t.ir('tesoreria/integrantes/'+uid(10),`${listo}&&!!document.querySelector('.te-saldo')&&document.querySelector('#teContenido h2').textContent==='Sofía Ramos'`);assert.match(await contenido(),/Debe\$700\.50/);assert.match(await contenido(),/Pagó \$200 de \$350/);assert.match(await contenido(),/Transferencia 003105 · Anotó/);
 // Corregir reemplaza el pago anterior y lo deja a la vista como anulado.
 await t.pulsar('Corregir pago del 17 de junio');await waitFor(abierta);assert.equal(await reparto(),`Inscripción ${anio}=200,Campamento de julio=300`);await t.poner('importe','350');assert.equal(await reparto(),`Inscripción ${anio}=350,Campamento de julio=0`.replace('=0','='));await t.shot('corregir');await guardar('Pago corregido');assert.match(await contenido(),/Anuló/);assert.match(await contenido(),/Debe\$850\.50/);await t.shot('cuenta');
 // Una referencia repetida pregunta antes.
 await ruta('cobros');await t.pulsar('Ver quién falta: Inscripción '+anio);await waitFor("!!document.querySelector('.te-tabla')");assert.match(await t.texto('.te-tabla'),/Ana Ríos.*Luis Cruz.*Sofía Ramos/);
 await abrir('Registrar pago de Ana Ríos');assert.equal(await evaluate(`document.querySelector('${V}[name=usuario]').value`),uid(13));await t.poner('importe','100');await t.poner('referencia','003105');await guardar('Pago guardado');assert.ok(t.dialogos.at(-1).includes('La referencia 003105 ya está en un pago de Sofía Ramos'));
 // Beca con su motivo, filtros y edición que conserva lo pagado.
 await abrir('Dar beca');await t.poner('usuario',uid(11));await t.poner('importe','175');await t.poner('motivo','Apoyo del club');await guardar('Beca guardada');assert.match(await contenido(),/Luis CruzBeca 50%/);await t.shot('detalle');
 await t.pulsar('Deben 2');assert.equal(await evaluate("document.querySelectorAll('.te-tabla .te-fila').length"),3);await t.pulsar('Pagados 1');assert.match(await t.texto('.te-tabla'),/Sofía Ramos/);
 await abrir('Editar');assert.equal(await resumen(),'3 integrantesTotal $875');assert.equal(await evaluate(`document.querySelector('${V}input[value="${uid(10)}"]').disabled`),true);await t.shot('editar-cobro');await t.pulsar('Eliminar cobro');await alerta('pagos');await t.pulsar('Cancelar');
 await t.movil();await t.sinDesborde('detalle');await t.shot('movil-detalle');await ruta('cobros');await t.sinDesborde('cobros');await t.shot('movil-cobros');await t.escritorio();

 // Parches: precios, encargo con uno nuevo, compra y entrega.
 await ruta('parches');await abrir('Precios');await evaluate(`(()=>{const [a,b]=document.querySelectorAll('${V}.te-parche input');a.value='Parche del club';b.value='45';a.dispatchEvent(new Event('input',{bubbles:true}));})()`);await guardar('Precios guardados');
 await abrir('Nuevo encargo');await t.poner('usuario',uid(13));await repartir(0,'2');await t.pulsar('Agregar otro parche');await evaluate(`(()=>{const [a,b,c]=document.querySelectorAll('${V}.te-parche input');a.value='Parche de Amigo';b.value='35.50';c.value='1';c.dispatchEvent(new Event('input',{bubbles:true}));})()`);assert.equal(await resumen(),'3 parchesTotal $125.50');await t.shot('encargo');await guardar('Encargo guardado');
 assert.match(await t.texto('.te-columna'),/Parche de Amigo1Parche del club2Costo\$125\.50/);await abrir('Registrar pago de Ana Ríos');assert.match(await reparto(),/^Parches: /);await t.poner('importe','125.50');await guardar('Pago guardado');assert.match(await t.texto('.te-encargo'),/✓ Pagado/);await t.shot('parches');
 await abrir('Ya los compré');await t.poner('importe','120');await guardar('Compra guardada');assert.equal(await t.texto('.te-filtro[aria-pressed=true]'),'Por entregar 1');await t.pulsar('Entregar a Ana Ríos');await estado('Parches entregados');await t.pulsar('Entregados 1');await t.pulsar('Deshacer entrega de Ana Ríos');await estado('Entrega deshecha');await t.movil();await t.sinDesborde('parches');await t.shot('movil-parches');
 await abrir('Nuevo encargo');await t.sinDesborde('encargo');await t.shot('movil-encargo');await t.pulsar('Cancelar');await t.escritorio();

 // Gastos y reporte: los parches no se suman al dinero del club.
 await ruta('gastos');await abrir('Nuevo gasto');await t.poner('concepto','=Seguro');await t.poner('importe','220');await t.poner('de',await evaluate(`[...document.querySelector('${V}[name=de]').options].find(o=>o.textContent.startsWith('Inscripción')).value`));await guardar('Gasto guardado');await abrir('Nuevo gasto');await t.poner('concepto','Hojas');await t.poner('importe','30');await t.poner('de','reuniones');await guardar('Gasto guardado');await t.shot('gastos');
 await ruta('reporte');assert.equal(await cifras(),'$500,$250,$250');assert.match(await contenido(),/Cuotas de reunión\$50/);assert.match(await contenido(),/Dinero de parchesRecibido \$125\.50 · Comprado \$120\$5\.50/);await t.shot('reporte');
 await t.pulsar('Por mes');await evaluate("(()=>{const s=document.querySelector('.te-elegir select');s.value='"+anio+"-06';s.onchange({target:s});})()");assert.equal(await cifras(),'$450,$250,$200');await t.pulsar('Por cobro');await evaluate("(()=>{const s=document.querySelector('.te-elegir select');s.value=[...s.options].find(o=>o.textContent.startsWith('Inscripción')).value;s.onchange({target:s});})()");assert.equal(await cifras(),'$450,$220,$230');assert.match(await contenido(),/Ana Ríos\$100Sofía Ramos\$350/);
 await t.movil();await t.sinDesborde('reporte');await t.shot('movil-reporte');await t.escritorio();
 await t.pulsar('Descargar para Excel');assert.equal(await evaluate('fixture.nombre'),`Tesoreria ${anio}.xlsx`);fs.writeFileSync(t.output+'/reporte.xlsx',Buffer.from(await evaluate("fixture.archivo.arrayBuffer().then(b=>btoa(String.fromCharCode(...new Uint8Array(b))))"),'base64'));

 // Salir con algo escrito pregunta. Integrantes y capitán no entran ni ven el enlace.
 await ruta('gastos');await abrir('Nuevo gasto');await t.poner('concepto','Sin guardar');await evaluate("location.hash='inicio'");await waitFor("!document.getElementById('inicio').hidden");assert.equal(t.dialogos.at(-1),'¿Descartar los cambios?');
 const llamadas=await evaluate("fixture.llamadas.filter(l=>l.nombre.startsWith('tesoreria_')).length");
 for(const n of [1,2]){await t.entrar(n);assert.equal(await evaluate("document.getElementById('panelTesoreria').hidden"),true);await evaluate("location.hash='tesoreria/reporte'");await waitFor("document.body.textContent.includes('Esa sección es solo para la Directiva.')");assert.equal(await evaluate("document.getElementById('vistaTesoreria').hidden&&document.getElementById('teContenido').childElementCount===0"),true);
  // En su perfil tampoco hay cuotas.
  await t.ir('perfil/'+uid(cuentas[n]),"document.getElementById('asistenciaPorcentaje').offsetParent!==null");assert.equal(await evaluate("document.getElementById('cuotasPorcentaje').offsetParent===null&&document.getElementById('totalPagado').offsetParent===null"),true);}
 assert.equal(await evaluate("fixture.llamadas.filter(l=>l.nombre.startsWith('tesoreria_')).length"),llamadas);
 assert.deepEqual(t.excepciones,[]);
 console.log('Tesorería UI OK: cobros, pagos, correcciones, becas, parches, gastos, reporte, Excel y permisos. '+t.output);
}catch(e){await t.shot('falla');console.error(t.output,await t.texto('#tesoreriaVentana form > [role=alert]'),t.excepciones);throw e;}finally{t.cerrar();servidor.close();await db.close();}
