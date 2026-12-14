import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const libre=async(s,a)=>{await db.exec('RESET ROLE');const r=await q(s,a);await db.exec('SET ROLE authenticated');return r;};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const cursos=async()=>(await one('select cursos_especialidades() p')).p,curso=async id=>(await cursos()).find(c=>c.id===id);
const guardar=async(id,v,d)=>Number((await one('select admin_curso($1,$2,$3) v',[id,v,JSON.stringify(d)])).v);
const avance=async(id,v,lista,enviar=false)=>Number((await one('select curso_avance($1,$2,$3,$4) v',[id,v,lista,enviar])).v);
const resolver=async(id,v,accion,lista=null,fecha='2026-03-01',nota=null)=>(await one('select admin_resolver_curso($1,$2,$3,$4,$5,$6) p',[id,v,accion,lista,fecha,nota])).p;
const tiene=async(e,n)=>(await libre('select * from conquistador_especialidades where id_especialidad=$1 and id_usuario=$2',[e,uid(n)])).rows[0];
const enCurso=async n=>(await one('select especialidades_en_curso($1) p',[uid(n)])).p;
try{
 await db.exec(sql('migrations/043_cursos_especialidades.sql'));
 for(const [n,rol] of [[60,'conquistador'],[61,'conquistador'],[62,'conquistador'],[70,'consejero'],[71,'consejero'],[72,'capitan']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,$3)",[uid(n),String(n),rol]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 const E=crypto.randomUUID(),C=crypto.randomUUID();await q("insert into especialidades(id_especialidad,nombre) values($1,'Acuarela')",[E]);
 const datos={id_especialidad:E,id_instructor:uid(70),inicio:'2026-02-01',alumnos:[uid(60),uid(61)]};
 // Abrir valida instructor y alumnos; un reintento no duplica.
 await entrar(4);
 for(const malo of [{id_instructor:uid(72)},{id_instructor:uid(60)},{alumnos:[]},{alumnos:[uid(60),uid(70)]},{alumnos:[crypto.randomUUID()]},{inicio:null},{id_especialidad:crypto.randomUUID()}])await falla(guardar(C,null,{...datos,...malo}),'22023');
 assert.equal(await guardar(C,null,datos),1);assert.equal(await guardar(C,null,datos),1);assert.equal((await cursos()).length,1);assert.equal((await curso(C)).alumnos.length,2);
 assert.equal(await guardar(C,1,{...datos,alumnos:[uid(60),uid(61),uid(62)]}),2);await falla(guardar(C,1,datos),'40001');
 // Cada quien ve lo suyo.
 assert.deepEqual((await enCurso(60)).map(x=>x.nombre),['Acuarela']);
 await entrar(60);let c=await curso(C);assert.equal(c.soy_alumno,true);assert.equal(c.alumnos,null);assert.equal(c.nota,null);
 for(const n of [71,72]){await entrar(n);assert.deepEqual(await cursos(),[]);}
 // Nadie más marca avance ni confirma.
 for(const n of [60,71,72]){await entrar(n);await falla(avance(C,2,[uid(60)]),'42501');await falla(resolver(C,2,'confirmar',[uid(60)]),'42501');await falla(guardar(C,2,datos),'42501');await falla(q('select admin_cursos_por_confirmar()'),'42501');}
 // El instructor guarda avance y propone; no puede otorgar.
 await entrar(70);c=await curso(C);assert.equal(c.instruyo,true);assert.equal(c.alumnos.length,3);
 assert.equal(await avance(C,2,[uid(60)]),3);await falla(avance(C,3,[uid(4)]),'22023');await falla(avance(C,3,[],true),'22023');await falla(resolver(C,3,'confirmar',[uid(60)]),'42501');
 assert.equal(await avance(C,3,[uid(60),uid(61)],true),4);assert.equal(await tiene(E,60),undefined);await falla(avance(C,4,[uid(60)]),'22023',/abierto/);
 // Directiva devuelve con una nota y después confirma a otra selección.
 await entrar(4);assert.equal((await one('select admin_cursos_por_confirmar() n')).n,1);await falla(resolver(C,4,'devolver'),'22023');await resolver(C,4,'devolver',null,null,'Falta la práctica de Persona 61');
 await entrar(70);c=await curso(C);assert.equal(c.estado,'abierto');assert.match(c.nota,/práctica/);assert.deepEqual(c.alumnos.map(a=>a.completo),[true,true,false]);await avance(C,5,[uid(60),uid(61)],true);
 await entrar(4);await falla(resolver(C,6,'confirmar',[uid(60)],'2026-01-01'),'22023',/anterior/);await falla(resolver(C,6,'confirmar',[]),'22023');await falla(resolver(C,6,'confirmar',[uid(60)],'2999-01-01'),'22023');assert.equal((await curso(C)).estado,'propuesto');
 assert.deepEqual(await resolver(C,6,'confirmar',[uid(60)]),{otorgadas:1});await falla(resolver(C,6,'confirmar',[uid(60)]),'40001');await falla(resolver(C,7,'cancelar',null,null,'x'),'22023',/cerrado/);
 const insignia=await tiene(E,60);assert.equal(insignia.instructor,'Persona 70');assert.equal(await tiene(E,61),undefined);assert.deepEqual(await enCurso(60),[]);assert.deepEqual(await enCurso(61),[]);
 // Quien ya la tiene no vuelve a inscribirse. Cancelar no otorga.
 const D=crypto.randomUUID();await falla(guardar(D,null,datos),'22023',/ya tiene/);await guardar(D,null,{...datos,alumnos:[uid(61)]});await falla(resolver(D,1,'cancelar'),'22023');await resolver(D,1,'cancelar',null,null,'No hubo instructor');assert.equal(await tiene(E,61),undefined);
 // Si deja de ser consejero pierde el curso; Directiva lo puede terminar.
 const F=crypto.randomUUID();await guardar(F,null,{...datos,alumnos:[uid(61)]});await libre("update usuarios set rol='conquistador' where id_usuario=$1",[uid(70)]);
 await entrar(70);assert.deepEqual(await cursos(),[]);await falla(avance(F,1,[uid(61)]),'42501');await entrar(4);assert.deepEqual(await resolver(F,1,'confirmar',[uid(61)]),{otorgadas:1});
 const h=(await one('select especialidad_detalle($1) p',[E])).p.historial.map(x=>x.accion);for(const a of ['curso_abrir','curso_confirmar','curso_cancelar','otorgar'])assert.ok(h.includes(a),a);
 // Sin acceso directo a las tablas ni a las funciones internas.
 await entrar(60);await falla(q('select * from privado.especialidad_alumnos'),'42501');await falla(q('select privado.marcar_avance($1,$2)',[F,[]]),'42501');await entrar(null);await falla(cursos(),'42501');assert.deepEqual(await enCurso(61),[]);
 console.log('Cursos de especialidades SQL OK: alta, avance del instructor, devolución, confirmación, cancelación y permisos.');
}finally{await db.close();}
