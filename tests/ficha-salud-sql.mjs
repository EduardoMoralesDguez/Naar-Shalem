import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(n)]);await db.exec('SET ROLE authenticated');};
const ver=async n=>(await one('select perfil_personales($1) p',[uid(n)])).p;
const niega=async n=>assert.rejects(ver(n),e=>e.code==='42501','No debía ver a '+n);
const guardar=(n,v,d)=>one('select admin_salud($1,$2,$3) v',[uid(n),v,JSON.stringify(d)]);
const pendientes=async()=>(await one('select admin_fichas_pendientes() p')).p;
const falla=(p,code)=>assert.rejects(p,e=>e.code===code,'Se esperaba '+code);
try{
 // Dos unidades y dos clases en el ciclo activo.
 const ciclo=(await one('select id_ciclo from ciclos where es_activo')).id_ciclo,U=[crypto.randomUUID(),crypto.randomUUID()],C=[crypto.randomUUID(),crypto.randomUUID()];
 for(const i of [0,1]){await q('insert into unidades(id_unidad,nombre,id_ciclo) values($1,$2,$3)',[U[i],'Unidad '+i,ciclo]);await q("insert into clases(id_clase,nombre,color_distintivo) values($1,$2,'#13854a')",[C[i],'Clase '+i]);}
 const alta=async(n,rol,u,c,cuenta=false)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
  await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo]);
  await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4,id_clase=$5 where id_usuario=$1',[uid(n),rol,ciclo,u===null?null:U[u],c===null?null:C[c]]);
  if(cuenta){await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}};
 await alta(40,'conquistador',0,0,true);await alta(41,'conquistador',0,1);await alta(42,'conquistador',1,0);await alta(43,'conquistador',1,1);await alta(44,'conquistador',null,null);
 await alta(50,'consejero',0,null,true);await alta(51,'consejero',null,0,true);await alta(52,'consejero',0,0,true);await alta(53,'consejero',null,null,true);await alta(54,'capitan',0,1,true);

 // Directiva guarda; «ninguno» y «no registrado» son distintos.
 await entrar(4);
 // 059: la ficha lleva seguro, alergia a medicamentos e historia; el contacto de emergencia es el tutor.
 const ficha={seguro:'IMSS',tipo_sangre:'O+',alergias:' Penicilina ',alergia_medicamentos:'',padecimientos:'Asma',medicamentos:'',historial:[],historial_otro:null};
 const tutor={nombre_tutor:'Rosa Pérez',parentesco:'Abuela',telefono_tutor:'228 123 4567'};
 for(const n of [40,41])await q('select admin_personales($1,$2)',[uid(n),JSON.stringify(tutor)]);
 assert.ok((await pendientes()).includes(uid(40)));
 assert.equal(Number((await guardar(40,0,ficha)).v),1);let p=await ver(40);
 assert.equal(p.alergias,'Penicilina');assert.equal(p.medicamentos,'');assert.equal(p.version_salud,1);assert.ok(p.salud_actualizada_en&&p.salud_actualizada_por);
 assert.ok(!(await pendientes()).includes(uid(40)));assert.ok((await pendientes()).includes(uid(41)));assert.ok(!(await pendientes()).includes(uid(50)));
 await guardar(41,0,{...ficha,medicamentos:null});assert.ok((await pendientes()).includes(uid(41)));assert.equal((await ver(41)).medicamentos,null);
 // Conflicto y datos inválidos no cambian nada.
 await falla(guardar(40,0,{...ficha,alergias:''}),'40001');
 for(const malo of [{tipo_sangre:'X'},{historial:['Gripa']},{alergias:'x'.repeat(501)}])await falla(guardar(40,1,{...ficha,...malo}),'22023');
 const {padecimientos,...sinCampo}=ficha;await falla(guardar(40,1,sinCampo),'22023');assert.equal((await ver(40)).alergias,'Penicilina');
 // Guardar los datos personales no borra la sangre ni la ficha; el tutor queda como contacto de emergencia.
 const personales={fecha_nacimiento:'2014-05-05',correo_personal:'p40@example.com',telefono_personal:'',nombre_tutor:'Tutor',telefono_tutor:'2281234567'};
 await q('select admin_personales($1,$2)',[uid(40),JSON.stringify(personales)]);p=await ver(40);assert.equal(p.tipo_sangre,'O+');assert.equal(p.alergias,'Penicilina');assert.equal(p.nombre_tutor,'Tutor');assert.equal(p.emergencia_telefono,'228 123 45 67');
 await q('select admin_personales($1,$2)',[uid(40),JSON.stringify({...personales,tipo_sangre:'A+'})]);p=await ver(40);assert.equal(p.tipo_sangre,'O+');assert.equal(p.version_salud,1);
 await guardar(40,1,ficha);

 // Consejero de unidad, de clase y de ambas: solo los suyos y la ficha completa.
 const alcance=async(quien,si,no)=>{await entrar(quien);for(const n of si){const d=await ver(n);assert.deepEqual(Object.keys(d).sort(),['acceso','alergia_medicamentos','alergias','emergencia_telefono','parentesco','tipo_sangre']);}for(const n of no)await niega(n);};
 await alcance(50,[40,41,54],[42,43,44,50,51,52,4]);
 await alcance(51,[40,42],[41,43,44,50,51,54]);
 await alcance(52,[40,41,42,54],[43,44,50,51]);
 await alcance(53,[],[40,41,42,43,44,53]); // Sin asignación, dos vacíos no coinciden.
 assert.equal((await (await entrar(50),ver(40))).alergias,'Penicilina');
 await falla(guardar(40,2,ficha),'42501');await falla(pendientes(),'42501');await falla(q('select * from privado.usuarios_salud'),'42501');
 // Capitán: solo su unidad, aunque comparta clase, y solo lo urgente.
 await entrar(54);p=await ver(40);assert.equal(p.alergias,'Penicilina');assert.equal(p.emergencia_telefono,'228 123 45 67');assert.ok(!('padecimientos' in p)&&!('medicamentos' in p));await niega(43);await falla(guardar(40,2,ficha),'42501');
 // El titular y quien no tiene sesión no acceden.
 await entrar(40);await niega(40);await niega(41);await db.exec('RESET ROLE;SET ROLE anon');await niega(40);
 // Perder el cargo, la clase o la inscripción quita el acceso enseguida.
 await db.exec('RESET ROLE');await q('update usuarios set id_clase=$2 where id_usuario=$1',[uid(51),C[1]]);await alcance(51,[41,43],[40,42]);
 await db.exec('RESET ROLE');await q('update privado.inscripciones set activo=false where id_usuario=$1',[uid(50)]);await alcance(50,[],[40,41]);
 await db.exec('RESET ROLE');await q("update usuarios set rol='conquistador' where id_usuario=$1",[uid(52)]);await alcance(52,[],[40,41]);
 await db.exec('RESET ROLE');await q('update usuarios set es_activo=false where id_usuario=$1',[uid(43)]);await alcance(51,[41],[43]);
 // El aviso nuevo y el anterior se aceptan; otro no.
 const pedir=async v=>{await db.exec('RESET ROLE;SET ROLE anon');return q("insert into solicitudes_ingreso(nombre_tutor,nombre_menor,fecha_nacimiento,telefono,correo,mensaje,privacidad_aceptada,privacidad_version) values('Tutor','Menor','2014-05-05','2281234567','x@example.com','',true,$1)",[v]);};
 await pedir('2026-12-14');await pedir('2026-11-18');await falla(pedir('2026-12-17'),'42501');await falla(pedir('2026-11-15'),'42501');
 console.log('Ficha de salud SQL OK: Directiva, capitán, consejeros de unidad y clase, titular, conflictos y aviso.');
}finally{await db.close();}
