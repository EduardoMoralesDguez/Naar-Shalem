import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical();
try{
const id=crypto.randomUUID();
await db.query("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Nuevo','Sin ciclo','conquistador')",[id]);
await db.exec("select set_config('request.jwt.claim.sub','f0000000-0000-4000-8000-000000000004',false);set role authenticated");
assert.equal((await db.query('select * from directorio_completo() where id_usuario=$1',[id])).rows.length,1);
await db.exec("reset role;select set_config('request.jwt.claim.sub','',false);set role authenticated");
assert.equal((await db.query('select * from directorio_completo() where id_usuario=$1',[id])).rows.length,0);
console.log('Perfil sin ciclo visible para Directiva; cuenta no vinculada sin acceso.');
}finally{await db.close();}
