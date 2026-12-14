import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const catalogo=async()=>(await one('select especialidades_catalogo() p')).p,detalle=async id=>(await one('select especialidad_detalle($1) p',[id])).p;
const guardar=(id,v,d)=>one('select admin_especialidad($1,$2,$3) v',[id,v,JSON.stringify(d)]);
const otorgar=async(id,lista,fecha='2026-01-10',quien='Luis')=>(await one('select admin_otorgar_especialidad($1,$2,$3,$4) p',[id,lista,fecha,quien])).p;
const visibles=async n=>(await q('select * from especialidades_visibles($1)',[uid(n)])).rows;
try{
 await db.exec(sql('migrations/042_especialidades.sql'));
 for(const [n,rol] of [[60,'conquistador'],[61,'conquistador'],[62,'consejero'],[63,'capitan'],[64,'conquistador']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,$3)",[uid(n),String(n),rol]);
  if(n<64){await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}}
 const E=crypto.randomUUID(),datos={nombre:' Acuarela  básica ',categoria:'Artes',url_imagen:''};
 // Crear, reintentar y editar.
 await entrar(4);assert.equal(Number((await guardar(E,null,datos)).v),1);assert.equal(Number((await guardar(E,null,datos)).v),1);
 let e=(await catalogo()).find(x=>x.id===E);assert.equal(e.nombre,'Acuarela básica');assert.equal(e.url_imagen,null);assert.equal(e.total,0);
 await falla(guardar(crypto.randomUUID(),null,{nombre:'ACUARELA BÁSICA'}),'22023',/Ya hay/);await falla(guardar(crypto.randomUUID(),null,{nombre:'x'}),'22023');
 for(const url_imagen of ['https://x.mx/a.png','img/especialidades/../a.png','javascript:alert(1)'])await falla(guardar(E,1,{...datos,url_imagen}),'22023');
 assert.equal(Number((await guardar(E,1,{...datos,url_imagen:'img/especialidades/nudos.png'})).v),2);await falla(guardar(E,1,datos),'40001');
 // Otorgar en grupo: sin duplicar y sin entregas a medias.
 assert.deepEqual(await otorgar(E,[uid(60),uid(62),uid(60)]),{otorgadas:2,ya_tenian:0});assert.deepEqual(await otorgar(E,[uid(60),uid(61)],'2026-02-01','Otra'),{otorgadas:1,ya_tenian:1});
 let v=await visibles(60);assert.equal(v.length,1);assert.equal(v[0].instructor,'Luis');
 await falla(otorgar(E,[uid(63),crypto.randomUUID()]),'22023');assert.equal((await visibles(63)).length,0);await falla(otorgar(E,[]),'22023');await falla(otorgar(E,[uid(63)],'2999-01-01'),'22023',/futura/);
 await db.exec('RESET ROLE');await q('update usuarios set es_activo=false where id_usuario=$1',[uid(64)]);await entrar(4);await falla(otorgar(E,[uid(64)]),'22023');
 // Quitar pide motivo y deja rastro; repetirlo no falla.
 const quitar=m=>q('select admin_quitar_especialidad($1,$2,$3)',[E,uid(61),m]);await falla(quitar('  '),'22023');await quitar('Se marcó por error');await quitar('Se marcó por error');
 let d=await detalle(E);assert.deepEqual(d.integrantes.map(x=>x.id_usuario),[uid(60),uid(62)]);assert.equal(d.historial.filter(h=>h.accion==='quitar').length,1);assert.equal(d.historial.find(h=>h.accion==='quitar').datos.motivo,'Se marcó por error');assert.ok(d.historial[0].autor);
 // Desactivar conserva las insignias y la oculta a quien no la tiene.
 await guardar(E,2,{...datos,es_activa:false});await falla(otorgar(E,[uid(63)]),'22023',/desactivada/);assert.equal((await visibles(60)).length,1);
 await entrar(61);assert.ok(!(await catalogo()).some(x=>x.id===E));await entrar(60);e=(await catalogo()).find(x=>x.id===E);assert.equal(e.mia,'2026-01-10');assert.equal(e.total,2);
 // Los demás cargos consultan, pero no editan, otorgan, quitan ni ven el historial.
 for(const n of [60,62,63]){await entrar(n);assert.equal((await detalle(E)).integrantes.length,2);assert.deepEqual((await detalle(E)).historial,[]);await falla(guardar(E,3,datos),'42501');await falla(otorgar(E,[uid(n)]),'42501');await falla(quitar('Porque sí'),'42501');
  await falla(q('insert into conquistador_especialidades(id_usuario,id_especialidad) values($1,$2)',[uid(61),E]),'42501');await falla(q('select * from privado.especialidades_historial'),'42501');await falla(q('select privado.otorgar_especialidad($1,$2,$3,$4)',[E,[uid(n)],'2026-01-01','']),'42501');}
 await entrar(null);await falla(catalogo(),'42501');await falla(detalle(E),'42501');await db.exec('RESET ROLE');await db.exec('SET ROLE anon');await falla(catalogo(),'42501');
 console.log('Especialidades SQL OK: catálogo, entrega en grupo, corrección con motivo, historial y permisos.');
}finally{await db.close();}
