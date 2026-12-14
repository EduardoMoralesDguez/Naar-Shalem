import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(44),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const cubetas=async()=>(await q("select count(*)::int n from storage.buckets where id like '%material%'")).rows[0].n;
const libre=async(s,a)=>{await db.exec('RESET ROLE');const r=await q(s,a);await db.exec('SET ROLE authenticated');return r;};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const lista=async(e=null)=>(await one('select materiales_especialidades($1) p',[e])).p;
const guardar=(id,d)=>q('select admin_material($1,$2)',[id,JSON.stringify(d)]);
try{
 // Paso de 044 (con PDF) a 045: con un PDF registrado no cambia nada; los enlaces se conservan.
 const V=crypto.randomUUID(),P=crypto.randomUUID();await q("insert into especialidades(id_especialidad,nombre) values($1,'Previa')",[V]);assert.equal(await cubetas(),1);
 await q("insert into privado.especialidad_materiales(id,id_especialidad,titulo,archivo) values($1,$2,'PDF','x.pdf')",[P,V]);await assert.rejects(db.exec(sql('migrations/045_biblioteca_enlaces.sql')),/Hay materiales con PDF/);await db.exec('ROLLBACK');
 await q("update privado.especialidad_materiales set archivo=null,enlace='https://ejemplo.mx/previo' where id=$1",[P]);
 await db.exec(sql('migrations/045_biblioteca_enlaces.sql'));await db.exec(sql('migrations/045_biblioteca_enlaces.sql'));
 assert.equal((await one('select enlace from privado.especialidad_materiales where id=$1',[P])).enlace,'https://ejemplo.mx/previo');await q('delete from privado.especialidad_materiales where id=$1',[P]);
 for(const [n,rol] of [[60,'conquistador'],[61,'conquistador'],[62,'capitan'],[70,'consejero']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,$3)",[uid(n),String(n),rol]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 const E=crypto.randomUUID(),O=crypto.randomUUID();await q("insert into especialidades(id_especialidad,nombre) values($1,'Acuarela'),($2,'Cometas')",[E,O]);
 const M=crypto.randomUUID(),datos={id_especialidad:E,titulo:'Manual',audiencia:'alumnos',enlace:'https://drive.google.com/file/d/abc/view?usp=sharing'};
 // No se crea espacio de archivos. Un reintento no duplica.
 assert.equal(await cubetas(),0);await entrar(4);await guardar(M,datos);await guardar(M,datos);assert.equal((await lista()).length,1);
 for(const malo of [{titulo:' '},{audiencia:'todos'},{enlace:''},{id_especialidad:crypto.randomUUID()}])await falla(guardar(crypto.randomUUID(),{...datos,...malo}),'22023');
 for(const enlace of ['http://a.mx/x','javascript:alert(1)','https://a b.mx','https://'])await falla(guardar(crypto.randomUUID(),{...datos,enlace}),'22023',/https/);
 await guardar(crypto.randomUUID(),{id_especialidad:O,titulo:'Video',audiencia:'club',enlace:'https://ejemplo.mx/video'});await falla(guardar(crypto.randomUUID(),{...datos,editar:true}),'22023',/ya no existe/);
 // Consejero ve todo. Quien no lleva la especialidad solo ve lo del club y nunca recibe el otro enlace.
 await entrar(70);assert.equal((await lista()).length,2);
 for(const n of [60,61,62]){await entrar(n);assert.deepEqual((await lista()).map(m=>m.titulo),['Video']);assert.deepEqual(await lista(E),[]);}
 // Inscribirse o tener la insignia abre el material; cancelar el curso lo cierra.
 const C=crypto.randomUUID();await entrar(4);await q('select admin_curso($1,null,$2)',[C,JSON.stringify({id_especialidad:E,id_instructor:uid(70),inicio:'2026-02-01',alumnos:[uid(60)]})]);await q("select admin_otorgar_especialidad($1,$2,'2026-02-01',null)",[E,[uid(61)]]);
 for(const n of [60,61]){await entrar(n);assert.equal((await lista(E)).length,1);}
 await entrar(4);await q("select admin_resolver_curso($1,1,'cancelar',null,null,'x')",[C]);await entrar(60);assert.deepEqual(await lista(E),[]);
 // Editar cambia título, enlace y audiencia.
 await entrar(4);await guardar(M,{...datos,titulo:'Manual 2026',audiencia:'club',enlace:'https://ejemplo.mx/nuevo'});await entrar(62);assert.deepEqual((await lista(E)).map(m=>[m.titulo,m.enlace]),[['Manual 2026','https://ejemplo.mx/nuevo']]);
 // Nadie más agrega ni quita; una cuenta inactiva no ve nada.
 for(const n of [60,62,70]){await entrar(n);await falla(guardar(crypto.randomUUID(),datos),'42501');await falla(q('select admin_quitar_material($1)',[M]),'42501');await falla(q('select * from privado.especialidad_materiales'),'42501');}
 await libre('update usuarios set es_activo=false where id_usuario=$1',[uid(62)]);await entrar(62);await falla(lista(),'42501');await entrar(null);await falla(lista(),'42501');
 await entrar(4);await q('select admin_quitar_material($1)',[M]);await q('select admin_quitar_material($1)',[M]);assert.equal((await lista()).length,1);
 const h=(await one('select especialidad_detalle($1) p',[E])).p.historial;assert.equal(h.filter(x=>x.accion==='material_quitar').length,1);
 console.log('Biblioteca SQL OK: enlaces, audiencias, reintentos y permisos.');
}finally{await db.close();}
