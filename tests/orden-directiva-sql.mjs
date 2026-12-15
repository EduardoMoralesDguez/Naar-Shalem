import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(49),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const lista=async()=>(await one('select directiva_publicada() d')).d.map(d=>Number(d.id_usuario.slice(-12)));
const ordenar=ids=>q('select admin_ordenar_directiva($1)',[ids?.map(uid)??null]),falla=(p,code)=>assert.rejects(p,e=>e.code===code,'Se esperaba '+code);
const alta=async(n,nombre,rol='directiva')=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,'Prueba',$3)",[uid(n),nombre,rol]);await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);};
try{
 await alta(20,'Ana');await alta(21,'Beto');await alta(22,'Carla');await alta(30,'Luis','conquistador');
 await entrar(4);await q("select admin_contacto_directiva($1,'Secretaria','9215550101')",[uid(21)]);const antes=await lista();
 await db.exec('RESET ROLE');for(let i=0;i<2;i++)await db.exec(sql('migrations/050_orden_directiva.sql'));
 assert.deepEqual(await lista(),antes,'Sin ordenar se conserva el orden anterior');

 await entrar(4);await ordenar([22,4,21,20]);assert.deepEqual(await lista(),[22,4,21,20]);
 const beto=(await one('select directiva_publicada() d')).d[2];assert.equal(beto.cargo,'Secretaria');assert.equal(beto.telefono,'921 555 01 01');
 // Editar el contacto no mueve a nadie.
 await q("select admin_contacto_directiva($1,'Asesora','')",[uid(22)]);assert.deepEqual(await lista(),[22,4,21,20]);
 // Una lista incompleta, repetida, ajena o vacía no cambia nada.
 for(const mala of [[22,4,21],[22,4,21,21],[22,4,21,30],[22,4,21,20,30],[],null])await falla(ordenar(mala),'40001');
 assert.deepEqual(await lista(),[22,4,21,20]);
 // La página pública ve el orden, pero solo Directiva lo cambia.
 await entrar(null);assert.deepEqual(await lista(),[22,4,21,20]);await falla(ordenar([4,20,21,22]),'42501');
 await entrar(30);await falla(ordenar([4,20,21,22]),'42501');
 // Un directivo nuevo queda al final; quien sale no estorba.
 await db.exec('RESET ROLE');await alta(23,'Abel');assert.deepEqual(await lista(),[22,4,21,20,23]);
 await q('update usuarios set es_activo=false where id_usuario=$1',[uid(4)]);await entrar(21);await ordenar([23,22,21,20]);assert.deepEqual(await lista(),[23,22,21,20]);
 console.log('Orden de Directiva SQL OK: orden elegido, altas al final, contacto conservado, listas inválidas y permisos.');
}finally{await db.close();}
