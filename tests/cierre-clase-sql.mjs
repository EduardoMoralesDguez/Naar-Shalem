import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const libre=async(s,a)=>{await db.exec('RESET ROLE');const r=await q(s,a);await db.exec('SET ROLE authenticated');return r;};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const ver=async c=>(await one('select clase_cierre($1) p',[c])).p,pendientes=async()=>(await one('select cierres_pendientes() p')).p,historia=async n=>(await one('select clases_terminadas($1) p',[uid(n)])).p;
const proponer=async(c,v,lista,nota=null)=>Number((await one('select clase_cierre_proponer($1,$2,$3,$4) v',[c,v,lista.map(uid),nota])).v);
const resolver=async(c,v,accion,lista=[],fecha=null,nota=null)=>(await one('select clase_cierre_resolver($1,$2,$3,$4,$5,$6) n',[c,v,accion,lista.map(uid),fecha,nota])).n;
const quitar=(n,c)=>q('select clase_terminada_quitar($1,$2)',[uid(n),c]);
try{
 for(const m of ['047_tareas_clase','048_cierre_clase'])await db.exec(sql(`migrations/${m}.sql`));
 const ciclo=await one('select id_ciclo,anio from ciclos where es_activo'),A=crypto.randomUUID(),B=crypto.randomUUID();
 const dia=async n=>(await one("select ((now() at time zone 'America/Mexico_City')::date+$1::int)::text d",[n])).d,hoy=await dia(0),manana=await dia(1),antes=`${ciclo.anio-1}-12-31`;
 for(const [id,n] of [[A,'Amigo'],[B,'Compañero']])await q("insert into clases(id_clase,nombre,color_distintivo) values($1,$2,'#13854a')",[id,n]);
 const alta=async(n,rol,clase)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
  await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo.id_ciclo]);
  await q('update usuarios set rol=$2,id_ciclo=$3,id_clase=$4 where id_usuario=$1',[uid(n),rol,ciclo.id_ciclo,clase]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);};
 await alta(60,'conquistador',A);await alta(61,'conquistador',A);await alta(62,'conquistador',B);await alta(70,'consejero',A);await alta(71,'consejero',B);

 // Sin propuesta: el consejero ve el estado vacío; el alumno solo lo suyo.
 await entrar(70);let c=await ver(A);assert.equal(c.estado,null);assert.deepEqual(c.usuarios,[]);assert.deepEqual(c.terminados,{});assert.deepEqual(await pendientes(),[]);
 await entrar(60);assert.deepEqual(await ver(A),{mia:null});await falla(ver(B),'42501');

 // Permisos: otro consejero, alumnos y sin sesión no proponen; solo Directiva resuelve.
 for(const n of [60,62,71,null]){await entrar(n);await falla(proponer(A,null,[60]),'42501');await falla(resolver(A,null,'confirmar',[60],hoy),'42501');await falla(quitar(60,A),'42501');}
 await entrar(70);await falla(resolver(A,null,'confirmar',[60],hoy),'42501');

 // Propuesta validada; repetirla reemplaza la lista.
 await entrar(70);for(const malo of [[],[62],[70]])await falla(proponer(A,null,malo),malo.length?'40001':'22023');await falla(proponer(A,null,[60],'x'.repeat(301)),'22023');
 assert.equal(await proponer(A,null,[60,60],'Terminó todo'),1);await falla(proponer(A,null,[60]),'40001');assert.equal(await proponer(A,1,[60,61]),2);
 c=await ver(A);assert.equal(c.estado,'propuesto');assert.deepEqual(c.usuarios.sort(),[uid(60),uid(61)]);assert.equal(c.propuesto_por,'Persona 70');assert.deepEqual(await pendientes(),[]);
 await entrar(4);let p=await pendientes();assert.deepEqual(p.map(x=>[x.nombre,x.estado,x.cuantos]),[['Amigo','propuesto',2]]);

 // Devolver exige nota y avisa al consejero, no a otros.
 await falla(resolver(A,2,'devolver'),'22023',/qué falta/);await falla(resolver(A,1,'devolver',[],null,'Falta'),'40001');assert.equal(await resolver(A,2,'devolver',[],null,'Falta la investidura de 61'),0);
 assert.deepEqual(await pendientes(),[]);await entrar(70);assert.deepEqual((await pendientes()).map(x=>[x.estado,x.nota]),[['devuelto','Falta la investidura de 61']]);await entrar(71);assert.deepEqual(await pendientes(),[]);
 await entrar(70);await falla(proponer(A,3,[]),'22023',/por retirar/);
 // Retirar una propuesta no deja aviso.
 assert.equal(await proponer(A,3,[60,61]),4);assert.equal(await proponer(A,4,[]),5);assert.deepEqual(await pendientes(),[]);assert.equal((await ver(A)).estado,'devuelto');assert.equal(await proponer(A,5,[60]),6);

 // Confirmar con otra lista y fecha válida.
 await entrar(4);for(const f of [null,manana,antes])await falla(resolver(A,6,'confirmar',[60],f),'22023');await falla(resolver(A,6,'otra',[60],hoy),'22023');await falla(resolver(A,6,'confirmar',[],hoy),'22023');
 assert.equal(await resolver(A,6,'confirmar',[60],hoy),1);c=await ver(A);assert.equal(c.estado,'confirmado');assert.deepEqual(c.terminados,{[uid(60)]:hoy});assert.deepEqual(await pendientes(),[]);
 await falla(resolver(A,7,'devolver',[],null,'Nada'),'22023');await falla(resolver(A,7,'confirmar',[60],hoy),'40001',/ya terminó/);
 // Directiva cierra directo otra clase, sin propuesta.
 assert.equal(await resolver(B,null,'confirmar',[62],hoy),1);

 // El alumno lo ve; el historial del perfil sigue el alcance del directorio.
 await entrar(60);assert.deepEqual(await ver(A),{mia:hoy});assert.deepEqual((await historia(60)).map(x=>[x.nombre,x.anio,x.fecha]),[['Amigo',ciclo.anio,hoy]]);
 await entrar(61);assert.deepEqual(await ver(A),{mia:null});assert.deepEqual(await historia(61),[]);
 await entrar(70);assert.equal((await historia(60)).length,1);await entrar(null);assert.deepEqual(await historia(60),[]);
 // Quien ya terminó no entra en otra propuesta; el resto sí.
 await entrar(70);await falla(proponer(A,7,[60,61]),'40001',/ya terminó/);assert.equal(await proponer(A,7,[61]),8);

 // Corregir quita del historial y deja registro.
 await entrar(4);await quitar(60,A);await quitar(60,A);assert.deepEqual(await historia(60),[]);assert.equal((await one('select cuadernillo_clase($1) p',[A])).p.historial[0].accion,'terminada_quitar');
 const acciones=(await one('select cuadernillo_clase($1) p',[A])).p.historial.map(h=>h.accion);for(const a of ['cierre_proponer','cierre_devolver','cierre_retirar','cierre_confirmar'])assert.ok(acciones.includes(a),a);

 // El historial sobrevive al cierre del ciclo; la propuesta abierta deja de mostrarse.
 await resolver(A,8,'confirmar',[61],hoy);await libre('update ciclos set es_activo=false where id_ciclo=$1',[ciclo.id_ciclo]);
 await entrar(4);assert.equal((await historia(61)).length,1);assert.deepEqual(await pendientes(),[]);await falla(proponer(A,null,[61]),'22023',/ciclo/);
 for(const tabla of ['clase_cierres','clases_terminadas'])await falla(q('select * from privado.'+tabla),'42501');
 console.log('Cierre de clase SQL OK: propuesta, devolución, retiro, confirmación, cierre directo, historial del perfil, ciclos y permisos.');
}finally{await db.close();}
