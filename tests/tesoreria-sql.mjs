import './lib/reloj.mjs'; // 17 de junio: hay fechas pasadas y futuras en el mismo ciclo.
import assert from 'node:assert/strict';
import {randomUUID as id} from 'node:crypto';
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f'),A=id(),codigo=c=>e=>e.code===c,con=r=>e=>e.code==='22023'&&r.test(e.message);
const anio=(await one("select extract(year from now() at time zone 'America/Mexico_City')::int a")).a,f=md=>anio+'-'+md,J=JSON.stringify;
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const ciclo=(await one('select id_ciclo c from ciclos where es_activo')).c,ver=async()=>(await one('select tesoreria_panel() r')).r;
const cobro=(x,v,d={})=>q('select tesoreria_cobro_guardar($1,$2,$3)',[x,v,J({nombre:'Inscripción',importe:35000,limite:f('01-31'),integrantes:[uid(10),uid(11),uid(12)],...d})]);
const pago=(n,aplica,{x=id(),corrige=null,...d}={})=>q('select tesoreria_pago($1,$2,$3)',[x,J({id_usuario:uid(n),fecha:f('06-10'),forma:'transferencia',referencia:'004821',aplica,...d}),corrige]);
const cargo=async(c,n)=>(await ver()).cobros.find(b=>b.id===c).cargos.find(g=>g.id_usuario===uid(n));
const encargo=(x,v,n,piezas)=>q('select tesoreria_encargo_guardar($1,$2,$3)',[x,v,J({id_usuario:uid(n),piezas})]);
const gasto=(x,v,d={})=>q('select tesoreria_gasto_guardar($1,$2,$3)',[x,v,J({concepto:'Seguro',importe:88000,fecha:f('06-01'),area:'general',...d})]);
const enc=async x=>(await ver()).encargos.find(e=>e.id===x);
try{
 await db.exec(sql('migrations/055_tesoreria.sql'));
 await q('insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)',[A,ciclo,'Amatista']);
 for(const [n,rol] of [[10,'conquistador'],[11,'capitan'],[12,'consejero'],[13,'conquistador']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,$3)",[uid(n),ciclo,f('01-01')]);await q('insert into privado.inscripcion_tramos(id_usuario,id_ciclo,desde) values($1,$2,$3)',[uid(n),ciclo,f('01-01')]);await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4 where id_usuario=$1',[uid(n),rol,ciclo,A]);await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 await entrar(4);

 // Cobro: reintento, nombre único, datos válidos y lista completa.
 const c=id(),k=id();await cobro(c,null);await cobro(c,null);let p=await ver();assert.equal(p.cobros.length,1);assert.equal(p.cobros[0].cargos.length,3);assert.equal(p.integrantes.find(i=>i.id_usuario===uid(10)).unidad,'Amatista');
 await assert.rejects(cobro(id(),null,{nombre:' inscripción '}),con(/ese nombre/));await assert.rejects(cobro(id(),null,{nombre:'X',integrantes:[]}),codigo('22023'));await assert.rejects(cobro(id(),null,{nombre:'X',importe:0}),codigo('22023'));await assert.rejects(cobro(id(),null,{nombre:'X',limite:'1999-01-01'}),codigo('22023'));await assert.rejects(cobro(id(),null,{nombre:'X',integrantes:[uid(4)]}),codigo('22023'));await assert.rejects(cobro(c,9),codigo('40001'));
 await cobro(k,null,{nombre:'Campamento',importe:85000,limite:f('07-12'),integrantes:[uid(10)]});

 // Un pago se reparte, no se duplica y no puede pasar de lo que debe.
 const x=id(),reparte=[{cobro:c,importe:35000},{cobro:k,importe:15000}];await pago(10,reparte,{x});await pago(10,reparte,{x});assert.equal((await cargo(c,10)).pagado,35000);assert.equal((await cargo(k,10)).pagado,15000);assert.equal((await ver()).pagos.length,1);
 await assert.rejects(pago(10,[{cobro:k,importe:70001}]),con(/Campamento solo debe \$700\.00/));await assert.rejects(pago(10,[{cobro:c,importe:1}]),codigo('22023'));await assert.rejects(pago(11,[{cobro:k,importe:100}]),codigo('40001'));await assert.rejects(pago(10,[{cobro:k,importe:100},{cobro:k,importe:100}]));
 for(const mal of [{fecha:f('06-18')},{fecha:'1999-01-01'},{forma:'cheque'},{referencia:'4111 1111 1111 1111'},{referencia:'012345678901234567'}])await assert.rejects(pago(10,[{cobro:k,importe:100}],mal),codigo('22023'));
 assert.equal((await ver()).pagos.length,1);
 // Corregir anula el anterior en la misma operación; si falla, todo queda igual.
 await assert.rejects(pago(10,[{cobro:k,importe:99999}],{corrige:x}),codigo('22023'));assert.equal((await cargo(c,10)).pagado,35000);
 const y=id();await pago(10,[{cobro:c,importe:20000}],{x:y,corrige:x});p=await ver();assert.deepEqual(p.pagos.map(g=>[g.id===x,g.anulado]).sort(),[[false,false],[true,true]]);assert.equal(p.pagos.find(g=>g.anulado).anulo.length>0,true);assert.equal((await cargo(c,10)).pagado,20000);assert.equal((await cargo(k,10)).pagado,0);await assert.rejects(pago(10,[{cobro:c,importe:100}],{corrige:x}),codigo('40001'));

 // Becas: conservan su importe al editar el cobro y no bajan de lo pagado.
 const beca=(n,m,t,v)=>q('select tesoreria_beca($1,$2,$3,$4,$5)',[c,v,uid(n),m,t]);await assert.rejects(beca(11,17500,' ',1),con(/motivo/));await assert.rejects(beca(11,40000,'Acuerdo',1),codigo('22023'));await assert.rejects(beca(10,10000,'Acuerdo',1),con(/Ya pagó/));await beca(11,17500,'Acuerdo',1);await assert.rejects(beca(11,0,'Otra',1),codigo('40001'));
 await cobro(c,2,{importe:40000,integrantes:[uid(10),uid(11),uid(13)]});assert.deepEqual([await cargo(c,10),await cargo(c,11),await cargo(c,13)].map(g=>g.importe),[40000,17500,40000]);assert.equal(await cargo(c,12),undefined);
 await assert.rejects(cobro(c,3,{integrantes:[uid(11)]}),con(/ya pagó/));await assert.rejects(cobro(c,3,{importe:10000,integrantes:[uid(10)]}),codigo('22023'));await beca(11,40000,'',3);assert.equal((await cargo(c,11)).motivo,null);
 await assert.rejects(q('select tesoreria_cobro_eliminar($1,4)',[c]),con(/pagos o gastos/));await q('select tesoreria_pago_anular($1)',[y]);await q('select tesoreria_pago_anular($1)',[y]);assert.equal((await cargo(c,10)).pagado,0);

 // Parches: precio fijo al encargar, compra de lo que se vio, deshacer y entregar.
 const club=id(),amigo=id(),e1=id(),e2=id();await encargo(e1,null,10,[{parche:club,nombre:'Parche del club',precio:4500,cantidad:2},{parche:amigo,nombre:'Parche de Amigo',precio:3500,cantidad:1}]);await encargo(e1,null,10,[{parche:club,cantidad:2}]);assert.equal((await enc(e1)).importe,12500);
 await assert.rejects(encargo(id(),null,10,[{parche:id(),nombre:'parche DEL club',precio:100,cantidad:1}]),con(/ya está/));await assert.rejects(encargo(id(),null,10,[{parche:club,cantidad:0}]),codigo('22023'));await assert.rejects(encargo(id(),null,10,[{parche:id(),cantidad:1}]),codigo('22023'));
 await q('select tesoreria_parches_guardar($1)',[J([{id:club,nombre:'Parche del club',precio:5000}])]);assert.deepEqual((await ver()).parches.map(t=>t.precio),[5000]);assert.equal((await enc(e1)).importe,12500);await encargo(e2,null,11,[{parche:club,cantidad:1}]);assert.equal((await enc(e2)).importe,5000);
 await pago(10,[{encargo:e1,importe:12500}]);await assert.rejects(encargo(e1,1,10,[{parche:club,cantidad:1}]),con(/Ya pagó/));await assert.rejects(q('select tesoreria_encargo_eliminar($1,1)',[e1]),con(/pago/));await encargo(e1,1,10,[{parche:club,cantidad:3},{parche:amigo,cantidad:1}]);assert.equal((await enc(e1)).importe,17000);
 const compra=id(),comprar=(m,x=compra)=>q('select tesoreria_comprar($1,$2,$3,$4)',[x,f('06-12'),20000,J(m)]);await assert.rejects(comprar({[e1]:1,[e2]:1}),codigo('40001'));assert.deepEqual((await ver()).compras,[]);await comprar({[e1]:2,[e2]:1});await comprar({[e1]:2,[e2]:1});assert.equal((await ver()).compras.length,1);await assert.rejects(encargo(e2,2,11,[{parche:club,cantidad:2}]),con(/ya se compró/));
 const entregar=(x,v,si)=>q('select tesoreria_entregar($1,$2,$3)',[x,v,si]);await entregar(e2,2,true);await assert.rejects(entregar(e2,2,true),codigo('40001'));await assert.rejects(q('select tesoreria_compra_deshacer($1)',[compra]),con(/entregó/));await entregar(e2,3,false);await q('select tesoreria_compra_deshacer($1)',[compra]);p=await ver();assert.deepEqual(p.compras,[]);assert.ok(p.encargos.every(e=>e.estado==='encargado'));

 // Gastos ligados a un cobro, a las reuniones o generales.
 const g=id();await gasto(g,null,{cobro:c,area:null});await gasto(g,null,{cobro:c,area:null});assert.equal((await ver()).gastos.length,1);await assert.rejects(q('select tesoreria_cobro_eliminar($1,4)',[c]),con(/gastos/));await gasto(g,1,{area:'reuniones',importe:24000});assert.deepEqual((await ver()).gastos.map(t=>[t.cobro,t.area,t.importe]),[[null,'reuniones',24000]]);
 await assert.rejects(gasto(g,1),codigo('40001'));await assert.rejects(gasto(id(),null,{fecha:f('06-18')}),codigo('22023'));await assert.rejects(gasto(id(),null,{area:'fiesta'}),codigo('22023'));await q('select tesoreria_gasto_eliminar($1,2)',[g]);assert.deepEqual((await ver()).gastos,[]);
 await q('select tesoreria_cobro_eliminar($1,1)',[k]);assert.equal((await ver()).cobros.length,1);

 // Los $10 recibidos se suman por mes sin volver a capturarlos; lo anulado no cuenta.
 await db.exec('RESET ROLE');for(const [d,m,anulado] of [['05-03',1000,false],['06-07',1000,false],['06-14',1000,false],['06-14',1000,true]])await q("insert into privado.cuota_ingresos(id,id_usuario,id_ciclo,importe,fecha,anulado,nota,legado) values($1,$2,$3,$4,$5,$6,'',false)",[id(),uid(10),ciclo,m,f(d),anulado]);
 await entrar(4);assert.deepEqual((await ver()).cuotas.filter(t=>t.mes<anio+'-07'),[{mes:anio+'-05',importe:1000},{mes:anio+'-06',importe:2000}]);assert.equal((await one('select cuotas_resumen($1) r',[uid(10)])).r.total_pagado,30);

 // Nadie más ve dinero ni puede escribir; el capitán conserva lo necesario para cobrar a su unidad.
 for(const n of [10,11,12]){await entrar(n);await assert.rejects(ver(),codigo('42501'));await assert.rejects(q('select cuotas_resumen($1)',[uid(n)]),codigo('42501'));await assert.rejects(pago(10,[{cobro:c,importe:100}]),codigo('42501'));await assert.rejects(gasto(id(),null),codigo('42501'));await assert.rejects(q('select * from privado.tesoreria_pagos'),codigo('42501'));await assert.rejects(q("select privado.tesoreria_escribir('x','{}')"),codigo('42501'));}
 await entrar(10);const mia=(await one('select cuotas_panel() r')).r;assert.deepEqual([mia.cumplimiento,mia.cargos,mia.ingresos,mia.integrantes],[null,[],[],[]]);await entrar(11);assert.ok(Array.isArray((await one('select cuotas_panel() r')).r.cargos));
 // Los puntos por reunión tampoco revelan quién pagó: la columna solo llega a Directiva y al capitán.
 await entrar(4);await q('select competencia_guardar($1,$2,$3)',[id(),'periodo',J({id_ciclo:ciclo,nombre:'Junio',desde:f('06-01'),hasta:f('06-30')})]);const r=id();await q("select calendario_guardar($1,null,$2,'10:00','General',true,'regular',$2,null,null)",[r,f('06-17')]);
 for(const [n,ve] of [[4,true],[10,false],[12,false],[11,true]]){await entrar(n);for(const s of ['select competencia_vista($1,null,null) p','select competencia_panel($1) p']){const k=(await one(s,[r])).p.captura,cuota=k.criterios.filter(x=>x.fuente==='cuota');assert.equal(cuota.length,ve?1:0,n+s);assert.ok(k.criterios.length>1&&k.integrantes.length);if(!ve)assert.ok(k.integrantes.every(u=>!u.cobra&&u.automaticos.every(x=>k.criterios.some(y=>y.id===x))));else assert.ok(k.integrantes.some(u=>u.cobra));}}
 await entrar(null);await assert.rejects(ver(),codigo('42501'));
 // Cada cambio queda con su autor.
 await db.exec('RESET ROLE');const b=(await q('select distinct autor,accion from privado.tesoreria_bitacora')).rows;assert.ok(b.every(r=>r.autor===uid(4)));for(const a of ['cobro','beca','pago','pago_anular','compra','gasto_eliminar'])assert.ok(b.some(r=>r.accion===a),a);
 console.log('Tesorería SQL OK: cobros, becas, pagos, correcciones, parches, compras, gastos, cuotas, bitácora y permisos.');
}finally{await db.close();}
