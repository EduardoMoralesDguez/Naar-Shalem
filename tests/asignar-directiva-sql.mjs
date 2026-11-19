import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical();const one=async(q,a=[])=>(await db.query(q,a)).rows[0];
try{
const id=crypto.randomUUID();await db.query("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Nueva','Directiva','conquistador')",[id]);
const ciclo=await one('select id_ciclo,anio from ciclos where es_activo');
await db.exec("select set_config('request.jwt.claim.sub','f0000000-0000-4000-8000-000000000004',false);set role authenticated");
let u=await one('select version_perfil from usuarios where id_usuario=$1',[id]);
await db.query("select organizacion_guardar('inscribir',$1)",[JSON.stringify({id,id_ciclo:ciclo.id_ciclo,version:u.version_perfil,fecha:ciclo.anio+'-01-01',rol:'directiva'})]);
assert.equal((await one('select rol from usuarios where id_usuario=$1',[id])).rol,'directiva');
await db.exec('reset role');assert.equal((await one('select rol from privado.inscripciones where id_usuario=$1',[id])).rol,'directiva');
console.log('Inscripción Directiva y rol del ciclo correctos.');
}finally{await db.close();}
