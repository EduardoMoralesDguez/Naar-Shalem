import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
// 060: Directiva visible para todos, estado de la cuenta y situación de quien entra.
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async(n,metodo='otp')=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false),set_config('request.jwt.claims',$2,false)",[aid(n),JSON.stringify({sub:aid(n),amr:[{method:metodo,timestamp:1}]})]);await db.exec('SET ROLE authenticated');};
const dueno=async(s,a)=>{await db.exec('RESET ROLE');return q(s,a);};
const situacion=async()=>(await one('select cuenta_situacion() s')).s,estado=async n=>{await entrar(4);return (await one('select perfil_personales($1) p',[uid(n)])).p.cuenta_estado;};
try{
 const ciclo=(await one('select id_ciclo from ciclos where es_activo')).id_ciclo;
 const unidad=crypto.randomUUID();await q("insert into unidades(id_unidad,nombre,id_ciclo) values($1,'Unidad',$2)",[unidad,ciclo]);
 const alta=async(n,rol,enCiclo,cuenta)=>{await dueno("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,$3)",[uid(n),String(n),rol]);
  if(enCiclo){await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,$3,true,current_date)",[uid(n),ciclo,rol]);await q('update usuarios set id_ciclo=$2,id_unidad=$3 where id_usuario=$1',[uid(n),ciclo,rol==='capitan'?unidad:null]);}
  if(cuenta){await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}};
 await alta(60,'directiva',false,false);await alta(61,'directiva',false,false);await alta(62,'conquistador',false,false);
 await alta(70,'conquistador',true,true);await alta(71,'consejero',true,true);await alta(72,'capitan',true,true);
 await dueno('update usuarios set es_activo=false where id_usuario=$1',[uid(61)]);

 // Todos ven a los directivos activos, sin su cargo en «rol»; quien no está en el ciclo sigue sin salir.
 for(const n of [70,71,72]){await entrar(n);const filas=(await q('select * from directorio_completo()')).rows,de=x=>filas.find(f=>f.id_usuario===uid(x));
  assert.equal(de(60)?.es_directiva,true,'Debe ver al directivo sin ciclo');assert.equal(de(60).rol,null);assert.ok(de(4));assert.equal(de(61),undefined);assert.equal(de(62),undefined);}

 // Invitación: enviada → abierta sin contraseña → creada.
 await alta(80,'conquistador',true,false);await dueno('insert into auth.users(id,email) values($1,$2)',[aid(80),'p80@example.com']);
 await q("insert into privado.invitaciones_cuenta(id_usuario,correo,estado) values($1,'p80@example.com','Aprobada')",[uid(80)]);await q('select cuenta_invitacion_vincular($1,$2)',[uid(80),aid(80)]);
 assert.equal(await estado(80),'Invitación enviada');
 await dueno('update auth.users set last_sign_in_at=now() where id=$1',[aid(80)]);assert.equal(await estado(80),'Falta crear su contraseña');
 await entrar(80);assert.equal(await situacion(),'sin_clave');assert.equal(await estado(80),'Falta crear su contraseña');
 // Entrar con contraseña corrige a quien quedó como pendiente.
 await entrar(80,'password');assert.equal(await situacion(),'activa');assert.equal(await estado(80),'Cuenta vinculada');await entrar(80);assert.equal(await situacion(),'activa');

 // Por qué no puede entrar.
 await entrar(70);assert.equal(await situacion(),'activa');
 await dueno('insert into privado.administradores(id_usuario,principal) values($1,true)',[uid(4)]);await entrar(4);await q('select pagina_bloquear($1,true)',[uid(70)]);assert.equal(await estado(70),'Bloqueada');
 await entrar(70,'password');assert.equal(await situacion(),'bloqueada');
 await entrar(4);await q('select pagina_bloquear($1,false)',[uid(70)]);await entrar(70);assert.equal(await situacion(),'activa');assert.equal(await estado(70),'Cuenta vinculada');
 await dueno('update usuarios set es_activo=false where id_usuario=$1',[uid(71)]);await entrar(71);assert.equal(await situacion(),'inactiva');
 await entrar(99);assert.equal(await situacion(),'sin_perfil');
 await db.exec('RESET ROLE;SET ROLE anon');await assert.rejects(q('select cuenta_situacion()'),e=>e.code==='42501');
 console.log('Directiva y cuentas SQL OK: directorio, invitación abierta, contraseña, bloqueo, desactivado y sin perfil.');
}finally{await db.close();}
