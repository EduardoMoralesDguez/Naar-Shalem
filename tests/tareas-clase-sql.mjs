import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const libre=async(s,a)=>{await db.exec('RESET ROLE');const r=await q(s,a);await db.exec('SET ROLE authenticated');return r;};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const ver=async c=>(await one('select clase_tareas($1) p',[c])).p,mias=async()=>(await one('select mis_tareas() p')).p;
const guardar=async(id,v,d)=>Number((await one('select clase_tarea_guardar($1,$2,$3) v',[id,v,JSON.stringify(d)])).v);
const quitar=id=>q('select clase_tarea_quitar($1)',[id]),enviar=(id,e=null)=>q('select clase_tarea_enviar($1,$2)',[id,e]);
const revisar=async(id,lista,estado,nota=null)=>(await one('select clase_tarea_revisar($1,$2,$3,$4) n',[id,lista.map(uid),estado,nota])).n;
const cumplidos=async n=>(await one('select cuadernillo_perfil($1) p',[uid(n)])).p.cumplidos;
try{
 await db.exec(sql('migrations/047_tareas_clase.sql'));
 const ciclo=await one('select id_ciclo,anio from ciclos where es_activo'),A=crypto.randomUUID(),B=crypto.randomUUID();
 const dia=async n=>(await one("select ((now() at time zone 'America/Mexico_City')::date+$1::int)::text d",[n])).d,manana=await dia(1),ayer=await dia(-1),lejos=await dia(400);
 for(const [id,n] of [[A,'Clase A'],[B,'Clase B']])await q("insert into clases(id_clase,nombre,color_distintivo) values($1,$2,'#13854a')",[id,n]);
 const alta=async(n,rol,clase)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
  await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo.id_ciclo]);
  await q('update usuarios set rol=$2,id_ciclo=$3,id_clase=$4 where id_usuario=$1',[uid(n),rol,ciclo.id_ciclo,clase]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);};
 await alta(60,'conquistador',A);await alta(61,'conquistador',A);await alta(62,'conquistador',B);await alta(63,'conquistador',null);await alta(70,'consejero',A);await alta(71,'consejero',B);
 const R=crypto.randomUUID(),RB=crypto.randomUUID(),T=crypto.randomUUID();await entrar(4);await q('select cuadernillo_agregar($1,$2,$3)',[A,'Historia',JSON.stringify([{id:R,texto:'Leer el libro'}])]);await q('select cuadernillo_agregar($1,$2,$3)',[B,'Historia',JSON.stringify([{id:RB,texto:'Otro'}])]);
 const datos={id_clase:A,titulo:' Resumen del libro ',indicaciones:'Una hoja',enlace:'https://ejemplo.mx/libro',entrega:manana,id_requisito:R};

 // Alta validada; un reintento no duplica.
 await entrar(70);assert.equal(await guardar(T,null,datos),1);assert.equal(await guardar(T,null,datos),1);let t=(await ver(A))[0];assert.equal((await ver(A)).length,1);assert.equal(t.titulo,'Resumen del libro');assert.equal(t.requisito,'Leer el libro');assert.equal(t.mia,null);assert.deepEqual(t.alumnos.map(a=>a.estado),['pendiente','pendiente']);
 for(const malo of [{titulo:' '},{entrega:ayer},{entrega:lejos},{entrega:null},{enlace:'http://a.mx'},{enlace:'javascript:alert(1)'},{id_requisito:RB},{indicaciones:'x'.repeat(1001)}])await falla(guardar(crypto.randomUUID(),null,{...datos,...malo}),'22023');
 assert.equal(await guardar(T,1,{...datos,titulo:'Resumen'}),2);await falla(guardar(T,1,datos),'40001');
 // La fecha vencida se conserva al editar otra cosa.
 await libre('update privado.clase_tareas set entrega=$2 where id=$1',[T,ayer]);assert.equal(await guardar(T,2,{...datos,titulo:'Resumen',entrega:ayer}),3);
 // Una tarea no se muda de clase por editarla.
 await entrar(71);await falla(guardar(T,3,{...datos,id_clase:B}),'42501');

 // Permisos: otro consejero, otra clase y el propio alumno.
 for(const n of [60,62,63,71]){await entrar(n);for(const p of [()=>guardar(crypto.randomUUID(),null,datos),()=>quitar(T),()=>revisar(T,[60],'entregada')])await falla(p(),'42501');if(n>60){await falla(ver(A),'42501');await falla(enviar(T),'42501');}}
 await entrar(70);await falla(enviar(T),'42501');

 // El alumno avisa; solo ve lo suyo.
 await entrar(60);let m=await mias();assert.equal(m.id_clase,A);assert.equal(m.por_revisar,0);assert.deepEqual(m.por_hacer.map(x=>[x.titulo,x.devuelta]),[['Resumen',false]]);
 await falla(enviar(T,'http://a.mx'),'22023');await enviar(T,'https://ejemplo.mx/mio');await enviar(T,'https://ejemplo.mx/mio');t=(await ver(A))[0];assert.equal(t.alumnos,null);assert.deepEqual(t.mia,{estado:'enviada',enlace:'https://ejemplo.mx/mio',nota:null});assert.deepEqual((await mias()).por_hacer,[]);
 await entrar(61);assert.deepEqual((await ver(A))[0].mia,{estado:'pendiente'});

 // Devolver exige nota; entregar marca el requisito ligado una sola vez.
 await entrar(70);assert.equal((await mias()).por_revisar,1);await falla(revisar(T,[60],'devuelta'),'22023',/qué falta/);assert.equal(await revisar(T,[60],'devuelta','Falta la portada'),1);assert.equal((await mias()).por_revisar,0);
 await entrar(60);assert.equal((await ver(A))[0].mia.nota,'Falta la portada');assert.equal((await mias()).por_hacer[0].devuelta,true);await enviar(T);assert.equal((await ver(A))[0].mia.nota,null);assert.equal(await cumplidos(60),0);
 await entrar(70);for(const malo of [[[]],[[62]],[[70]]])await falla(revisar(T,malo[0],'entregada'),'22023');await falla(revisar(T,[60],'otra'),'22023');await falla(revisar(T,[60,62],'entregada'),'22023');assert.equal((await ver(A))[0].alumnos[0].estado,'enviada');
 assert.equal(await revisar(T,[60,61],'entregada'),2);assert.equal(await revisar(T,[60,61],'entregada'),0);assert.equal(await cumplidos(60),1);
 await entrar(60);await falla(enviar(T,'https://ejemplo.mx/otro'),'22023',/ya está entregada/);assert.deepEqual((await mias()).por_hacer,[]);
 // Deshacer regresa a pendiente sin tocar el cuadernillo y deja registro.
 await entrar(70);assert.equal(await revisar(T,[61],'pendiente'),1);assert.equal(await revisar(T,[61],'pendiente'),0);assert.equal((await ver(A))[0].alumnos[1].estado,'pendiente');assert.equal((await one('select cuadernillo_clase($1) p',[A])).p.historial[0].accion,'tarea_deshacer');

 // Quitar un requisito no borra la tarea. Quitar la tarea no borra el avance.
 const R2=crypto.randomUUID(),T2=crypto.randomUUID();await q('select cuadernillo_agregar($1,$2,$3)',[A,'Historia',JSON.stringify([{id:R2,texto:'Sin avances'}])]);await guardar(T2,null,{...datos,titulo:'Segunda',id_requisito:R2,enlace:'',indicaciones:''});await q('select cuadernillo_quitar($1)',[R2]);
 t=(await ver(A)).find(x=>x.id===T2);assert.deepEqual([t.requisito,t.enlace,t.indicaciones],[null,null,null]);assert.equal(await revisar(T2,[61],'entregada'),1);
 await quitar(T);await quitar(T);await falla(revisar(T,[60],'entregada'),'40001');assert.equal((await ver(A)).length,1);assert.equal(await cumplidos(60),1);

 // Directiva puede todo, sin avisos. Quien cambia de clase deja de ver y de contar.
 await entrar(4);assert.equal((await ver(A)).length,1);assert.equal(await mias(),null);const T3=crypto.randomUUID();await guardar(T3,null,{...datos,titulo:'Tercera'});
 await entrar(60);await enviar(T3);await libre('update usuarios set id_clase=$2 where id_usuario=$1',[uid(60),B]);await entrar(60);await falla(ver(A),'42501');await entrar(70);assert.equal((await mias()).por_revisar,0);assert.equal((await ver(A))[0].alumnos.length,1);
 // Al terminar el ciclo las tareas dejan de mostrarse y de cambiar.
 await libre('update ciclos set es_activo=false where id_ciclo=$1',[ciclo.id_ciclo]);await entrar(4);assert.deepEqual(await ver(A),[]);await falla(guardar(crypto.randomUUID(),null,datos),'22023',/ciclo/);
 await entrar(61);await falla(enviar(T3),'40001');for(const tabla of ['clase_tareas','clase_entregas'])await falla(q('select * from privado.'+tabla),'42501');await entrar(null);await falla(ver(A),'42501');await falla(quitar(T3),'42501');assert.equal(await mias(),null);
 console.log('Tareas de clase SQL OK: alta, envío, devolución, entrega ligada al requisito, avisos, ciclos y permisos.');
}finally{await db.close();}
