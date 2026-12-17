import './lib/reloj.mjs';
import assert from 'node:assert/strict';
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const hoja=async(ids,act=null)=>(await one('select admin_hoja_salud($1,$2) h',[ids.map(uid),act])).h,codigo=c=>e=>e.code===c;
const registros=async()=>{await db.exec('RESET ROLE');const r=(await q('select * from privado.hojas_salud order by generada_en')).rows;await entrar(4);return r;};
try{
 await db.exec(sql('migrations/053_hoja_salud.sql'));
 const ciclo=(await one('select id_ciclo c,anio from ciclos where es_activo')),U=[crypto.randomUUID(),crypto.randomUUID()];
 for(const i of [0,1])await q('insert into unidades(id_unidad,nombre,id_ciclo) values($1,$2,$3)',[U[i],['Berilo','Amatista'][i],ciclo.c]);
 const alta=async(n,nombre,rol,u,cuenta)=>{await q('insert into usuarios(id_usuario,id_ciclo,nombres,apellido,rol,id_unidad) values($1,$2,$3,$4,$5,$6)',[uid(n),ciclo.c,nombre,'Prueba',rol,u===null?null:U[u]]);if(cuenta){await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}};
 await alta(40,'Zoe','conquistador',0,true);await alta(41,'Ana','conquistador',0);await alta(42,'Beto','conquistador',1);await alta(43,'Caro','consejero',1,true);await alta(44,'Dani','capitan',1,true);await alta(45,'Eva','conquistador',null);await alta(46,'Baja','conquistador',0);
 await q('update usuarios set es_activo=false where id_usuario=$1',[uid(46)]);
 await entrar(4);await q('select admin_salud($1,0,$2)',[uid(41),JSON.stringify({seguro:'IMSS',tipo_sangre:'O+',alergias:'Penicilina',alergia_medicamentos:'',padecimientos:'',medicamentos:'',historial:['Asma'],historial_otro:null})]);
 await q('select admin_personales($1,$2)',[uid(41),JSON.stringify({nombre_tutor:'Rosa',parentesco:'mamá',telefono_tutor:'9215550131'})]);
 await db.exec('RESET ROLE');await q("update privado.usuarios_contacto set fecha_nacimiento=$2 where id_usuario=$1",[uid(41),`${ciclo.anio-12}-06-18`]);await entrar(4);
 const act=crypto.randomUUID();await q("select calendario_guardar($1,null,$2,'08:00','Campamento',false,'evento',$3,null,null)",[act,`${ciclo.anio}-07-10`,`${ciclo.anio}-07-12`]);

 // Agrupa por unidad; sin unidad y Directiva al final. Distingue «sin registrar» de «no hay».
 const h=await hoja([41,4,45,40,42,41],act);assert.deepEqual(h.integrantes.map(i=>i.nombre.split(' ')[0]+'/'+i.grupo),['Beto/Amatista','Ana/Berilo','Zoe/Berilo','Eva/Sin unidad','Fixture/Directiva']);
 assert.deepEqual(h.actividad,{nombre:'Campamento',fecha:`${ciclo.anio}-07-10`,fecha_fin:`${ciclo.anio}-07-12`});assert.equal(h.generada_por,'Fixture Directiva');assert.equal(h.fecha,`${ciclo.anio}-06-17`);
 const ana=h.integrantes[1];assert.equal(ana.edad,11);assert.equal(ana.alergias,'Penicilina');assert.equal(ana.padecimientos,'');assert.equal(ana.emergencia_telefono,'921 555 01 31');
 const zoe=h.integrantes[2];assert.equal(zoe.alergias,null);assert.equal(zoe.edad,null);assert.ok(!JSON.stringify(h).includes('correo'));
 // Sin actividad también funciona. Queda registrado quién y cuántos, sin datos de nadie.
 assert.equal((await hoja([40])).actividad,null);const r=await registros();assert.deepEqual(r.map(x=>[x.generada_por,x.actividad,x.cuantos]),[[uid(4),'Campamento',5],[uid(4),null,1]]);assert.deepEqual(Object.keys(r[0]).sort(),['actividad','cuantos','generada_en','generada_por','id']);

 await assert.rejects(hoja([]),codigo('22023'));await assert.rejects(hoja([40,46]),codigo('22023'));await assert.rejects(hoja([40,999]),codigo('22023'));
 await q("select calendario_cancelar($1,1,'Lluvia')",[act]);await assert.rejects(hoja([40],act),codigo('22023'));
 // Ni consejero, ni capitán, ni titular, ni visitante; los intentos no se registran.
 for(const n of [43,44,40,null]){await entrar(n);await assert.rejects(hoja([40]),codigo('42501'));}
 await entrar(4);await assert.rejects(q('select * from privado.hojas_salud'),codigo('42501'));assert.equal((await registros()).length,2);
 console.log('Hoja de salud SQL OK: grupos, edad, sin registrar, actividad, registro y permisos.');
}finally{await db.close();}
