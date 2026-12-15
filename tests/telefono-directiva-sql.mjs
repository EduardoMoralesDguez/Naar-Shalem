import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(50),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const de=(lista,n)=>lista.find(d=>d.id_usuario===uid(n)),admin=async n=>de((await one('select admin_directiva_publica() d')).d,n),publico=async()=>(await one('select directiva_publicada() d')).d;
const guardar=(n,tel)=>q("select admin_contacto_directiva($1,'Directiva',$2)",[uid(n),tel]);
const alta=async(n,celular,rol='directiva')=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,$3)",[uid(n),String(n),rol]);await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);
 await q('insert into privado.usuarios_contacto(id_usuario,celular) values($1,$2) on conflict(id_usuario) do update set celular=excluded.celular',[uid(n),celular]);};
try{
 await alta(20,'+52 921 555 0120');await alta(21,'9215550121');await alta(22,null);await alta(23,'9215550123');await alta(30,'9215550130','conquistador');
 await entrar(4);await guardar(21,'9215550199');await guardar(23,'');await q('select admin_ordenar_directiva($1)',[(await publico()).map(d=>d.id_usuario).reverse()]);const orden=(await publico()).map(d=>d.id_usuario);
 await db.exec('RESET ROLE');for(let i=0;i<2;i++)await db.exec(sql('migrations/051_telefono_directiva_perfil.sql'));

 // Propone el del perfil solo si falta; lo ya publicado manda y el orden no cambia.
 await entrar(4);assert.equal((await admin(20)).telefono_perfil,'921 555 01 20');assert.equal((await admin(20)).telefono,'');
 assert.equal((await admin(21)).telefono_perfil,null);assert.equal((await admin(21)).telefono,'921 555 01 99');assert.equal((await admin(22)).telefono_perfil,null);assert.equal((await admin(23)).telefono_perfil,'921 555 01 23');
 assert.deepEqual((await one('select admin_directiva_publica() d')).d.map(d=>d.id_usuario),orden);
 // El teléfono privado no llega a la página pública ni a otros cargos.
 await entrar(null);assert.ok(!JSON.stringify(await publico()).match(/telefono_perfil|555 01 20|555 01 23|5550120/));await assert.rejects(q('select admin_directiva_publica()'),e=>e.code==='42501');
 await entrar(30);await assert.rejects(q('select admin_directiva_publica()'),e=>e.code==='42501');await assert.rejects(guardar(20,''),e=>e.code==='42501');

 // Al guardar se publica el elegido, sin tocar el del perfil; después son independientes.
 await entrar(4);await guardar(20,'921 555 01 88');assert.equal(de(await publico(),20).telefono,'921 555 01 88');assert.equal((await one('select perfil_personales($1) p',[uid(20)])).p.telefono_personal,'921 555 01 20');
 // Vacío a propósito se respeta, también tras reordenar.
 await guardar(23,'');assert.equal((await admin(23)).telefono_perfil,null);await q('select admin_ordenar_directiva($1)',[orden]);assert.equal((await admin(23)).telefono_perfil,null);assert.equal(de(await publico(),23).telefono,'');
 console.log('Teléfono de Directiva SQL OK: propuesta del perfil, privacidad, elección propia, vacío y orden.');
}finally{await db.close();}
