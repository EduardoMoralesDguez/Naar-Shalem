import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE authenticated');};
const libre=async(s,a)=>{await db.exec('RESET ROLE');const r=await q(s,a);await db.exec('SET ROLE authenticated');return r;};
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const clases=async()=>(await one('select clases_cuadernillo() p')).p,ver=async c=>(await one('select cuadernillo_clase($1) p',[c])).p;
const agregar=async(c,s,lista)=>(await one('select cuadernillo_agregar($1,$2,$3) n',[c,s,JSON.stringify(lista)])).n;
const editar=async(id,v,s,t)=>Number((await one('select cuadernillo_editar($1,$2,$3,$4) v',[id,v,s,t])).v);
const quitar=id=>q('select cuadernillo_quitar($1)',[id]),ordenar=(c,ids)=>q('select cuadernillo_ordenar($1,$2)',[c,ids]);
const perfil=async n=>(await one('select cuadernillo_perfil($1) p',[uid(n)])).p;
try{
 await db.exec(sql('migrations/046_cuadernillos.sql'));
 const ciclo=await one('select id_ciclo,anio from ciclos where es_activo'),U=crypto.randomUUID(),A=crypto.randomUUID(),B=crypto.randomUUID();
 const hoy=(await one("select (now() at time zone 'America/Mexico_City')::date::text d")).d;
 const avance=async(c,marcar,fuera=[],fecha=hoy)=>(await one('select cuadernillo_avance($1,$2,$3,$4) p',[c,fecha,JSON.stringify(marcar),JSON.stringify(fuera)])).p;
 const par=(requisito,n)=>({requisito,usuario:uid(n)});
 await q('insert into unidades(id_unidad,nombre,id_ciclo) values($1,$2,$3)',[U,'Unidad',ciclo.id_ciclo]);for(const [id,n] of [[A,'Clase A'],[B,'Clase B']])await q("insert into clases(id_clase,nombre,color_distintivo) values($1,$2,'#13854a')",[id,n]);
 const alta=async(n,rol,clase)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
  await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo.id_ciclo]);
  await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4,id_clase=$5 where id_usuario=$1',[uid(n),rol,ciclo.id_ciclo,U,clase]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);};
 await alta(60,'conquistador',A);await alta(61,'capitan',A);await alta(62,'conquistador',B);await alta(63,'conquistador',null);await alta(70,'consejero',A);await alta(71,'consejero',B);await alta(72,'consejero',null);
 const R=[1,2,3,4].map(()=>crypto.randomUUID()),lista=R.slice(0,3).map((id,i)=>({id,texto:' Requisito '+(i+1)+' '}));

 // El consejero de la clase captura; repetir el envío no duplica y la sección no se separa por mayúsculas.
 await entrar(70);assert.deepEqual((await clases()).map(c=>[c.nombre,c.alumnos]),[['Clase A',2]]);
 assert.equal(await agregar(A,'Historia',lista),3);assert.equal(await agregar(A,'Historia',lista),0);assert.equal(await agregar(A,' historia ',[{id:R[3],texto:'Requisito 4'}]),1);
 let c=await ver(A);assert.equal(c.dirijo,true);assert.equal(c.anio,ciclo.anio);assert.deepEqual(c.requisitos.map(r=>[r.seccion,r.texto]),[1,2,3,4].map(n=>['Historia','Requisito '+n]));assert.deepEqual(c.alumnos.map(a=>a.nombre),['Persona 60','Persona 61']);
 for(const malo of [['H',lista],['Historia',[]],['Historia',{}],['Historia',[{id:crypto.randomUUID(),texto:' '}]],['Historia',[{texto:'Sin identificador'}]],['Historia',[{id:crypto.randomUUID(),texto:'x'.repeat(501)}]]])await falla(agregar(A,...malo),'22023');
 // Directiva también, en cualquier clase.
 await entrar(4);assert.ok((await clases()).length>=2);const RB=crypto.randomUUID();assert.equal(await agregar(B,'Naturaleza',[{id:RB,texto:'De la clase B'}]),1);await falla(agregar(crypto.randomUUID(),'Historia',lista),'22023');

 // Nadie fuera de la clase captura, marca ni consulta; el alumno solo consulta lo suyo.
 for(const n of [60,61,62,63,71,72]){await entrar(n);
  for(const p of [()=>agregar(A,'Historia',lista),()=>editar(R[0],1,'Historia','Otro'),()=>quitar(R[0]),()=>ordenar(A,R),()=>avance(A,[par(R[0],60)])])await falla(p(),'42501');
  if(n>61)await falla(ver(A),'42501');}
 await entrar(60);c=await ver(A);assert.equal(c.dirijo,false);assert.equal(c.alumnos,null);assert.equal(c.historial,null);assert.equal((await clases())[0].alumnos,null);await falla(ver(B),'42501');
 await entrar(63);assert.deepEqual(await clases(),[]);await entrar(72);assert.deepEqual(await clases(),[]);

 // Marcar a varios, repetir sin cambiar la fecha y quitar con registro.
 await entrar(70);assert.deepEqual(await avance(A,[par(R[0],60),par(R[0],61),par(R[1],60)],[],`${ciclo.anio}-01-01`),{marcados:3,quitados:0});assert.deepEqual(await avance(A,[par(R[0],60)]),{marcados:0,quitados:0});
 c=await ver(A);assert.deepEqual(c.alumnos[0].avances,{[R[0]]:`${ciclo.anio}-01-01`,[R[1]]:`${ciclo.anio}-01-01`});
 await falla(avance(A,[par(RB,60)]),'40001');await falla(avance(B,[par(RB,62)]),'42501');for(const n of [62,63,70])await falla(avance(A,[par(R[0],n)]),'22023',/clase/);
 await falla(avance(A,[par(R[2],60)],[],'2999-01-01'),'22023');await falla(avance(A,[par(R[2],60)],[],null),'22023');await falla(avance(A,[]),'22023');
 // Todo o nada: un alumno ajeno no deja avances a medias.
 await falla(avance(A,[par(R[2],60),par(R[2],62)]),'22023');assert.equal(Object.keys((await ver(A)).alumnos[0].avances).length,2);
 assert.deepEqual(await avance(A,[],[par(R[1],60)]),{marcados:0,quitados:1});assert.deepEqual(await avance(A,[],[par(R[1],60)]),{marcados:0,quitados:0});
 assert.deepEqual((await ver(A)).historial[0].datos,{integrante:'Persona 60',requisito:'Requisito 2'});

 // Resumen del perfil: la persona, su consejero de clase y Directiva.
 for(const n of [60,70,4]){await entrar(n);const p=await perfil(60);assert.deepEqual([p.nombre,p.total,p.cumplidos],['Clase A',4,1]);}
 for(const n of [61,62,71,72]){await entrar(n);assert.equal(await perfil(60),null);}
 await entrar(60);assert.equal((await ver(A)).requisitos[0].mio,`${ciclo.anio}-01-01`);

 // Editar, ordenar y quitar. Con avances se retira sin borrar el trabajo hecho.
 await entrar(70);assert.equal(await editar(R[1],1,'HISTORIA','Requisito dos'),2);await falla(editar(R[1],1,'Historia','Otro'),'40001');await falla(editar(R[1],2,'Historia',''),'22023');
 await falla(ordenar(A,R.slice(0,3)),'40001');await falla(ordenar(A,[...R.slice(0,3),RB]),'40001');await ordenar(A,[...R].reverse());assert.deepEqual((await ver(A)).requisitos.map(r=>r.id),[...R].reverse());assert.equal((await ver(A)).requisitos[2].seccion,'Historia');
 await quitar(R[0]);await quitar(R[0]);await quitar(R[3]);await falla(editar(R[0],1,'Historia','Otro'),'40001');await falla(avance(A,[par(R[0],60)]),'40001');
 assert.equal((await ver(A)).requisitos.length,2);assert.equal((await perfil(60)).cumplidos,0);assert.equal((await libre('select count(*)::int n from privado.clase_avances where id_requisito=$1',[R[0]])).rows[0].n,2);assert.equal((await libre('select count(*)::int n from privado.clase_requisitos where id=$1',[R[3]])).rows[0].n,0);

 // Cambiar de clase quita el permiso al momento; el avance anterior se conserva al volver.
 await avance(A,[par(R[1],60)]);await libre('update usuarios set id_clase=$2 where id_usuario=$1',[uid(60),B]);await entrar(60);await falla(ver(A),'42501');assert.equal((await perfil(60)).nombre,'Clase B');
 await libre('update usuarios set id_clase=$2 where id_usuario=$1',[uid(60),A]);await entrar(60);assert.equal((await perfil(60)).cumplidos,1);
 await libre('update usuarios set id_clase=$2 where id_usuario=$1',[uid(70),B]);await entrar(70);await falla(ver(A),'42501');await falla(avance(A,[par(R[1],61)]),'42501');assert.equal((await ver(B)).dirijo,true);

 // Un ciclo nuevo empieza en cero y conserva los requisitos. Sin ciclo no se marca, pero Directiva sí prepara el cuadernillo.
 await libre('update ciclos set es_activo=false where id_ciclo=$1',[ciclo.id_ciclo]);await entrar(4);c=await ver(A);assert.equal(c.anio,null);assert.equal(c.requisitos.length,2);assert.deepEqual(c.alumnos,[]);await falla(avance(A,[par(R[1],60)]),'22023',/ciclo/);assert.equal(await agregar(A,'Historia',[{id:crypto.randomUUID(),texto:'Para el año próximo'}]),1);
 await entrar(70);await falla(ver(B),'42501');
 const N=crypto.randomUUID();await libre('insert into ciclos(id_ciclo,anio,es_activo) values($1,$2,true)',[N,ciclo.anio+1]);await libre("insert into privado.inscripciones(id_usuario,id_ciclo,id_clase,rol,activo,fecha_incorporacion) values($1,$2,$3,'conquistador',true,current_date)",[uid(60),N,A]);
 await entrar(4);assert.deepEqual((await ver(A)).alumnos.map(a=>a.avances),[{}]);assert.deepEqual(await avance(A,[par(R[1],60)]),{marcados:1,quitados:0});assert.equal((await libre('select count(*)::int n from privado.clase_avances where id_requisito=$1 and id_usuario=$2',[R[1],uid(60)])).rows[0].n,2);

 // Sin sesión y sin acceso directo a las tablas.
 await entrar(60);for(const t of ['clase_requisitos','clase_avances','clases_historial'])await falla(q('select * from privado.'+t),'42501');await falla(q('select privado.dirige_clase($1)',[A]),'42501');await entrar(null);await falla(clases(),'42501');await falla(ver(A),'42501');await falla(quitar(crypto.randomUUID()),'42501');
 console.log('Cuadernillos SQL OK: captura del consejero, orden, avance en grupo, ciclos, historial y permisos.');
}finally{await db.close();}
