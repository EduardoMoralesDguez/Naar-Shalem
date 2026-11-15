import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical();const one=async(s,a=[])=>(await db.query(s,a)).rows[0];
try{
 const actual=(await one('select id_ciclo from ciclos where es_activo')).id_ciclo;
 const anterior=crypto.randomUUID(),persona=crypto.randomUUID(),periodo=crypto.randomUUID();
 await db.query('insert into ciclos(id_ciclo,anio,es_activo) values($1,2020,false)',[anterior]);
 await db.query("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Histórico','Integrante','conquistador')",[persona]);
 await db.query("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,nombre_unidad,nombre_clase,fecha_incorporacion) values($1,$2,'conquistador',true,'Unidad anterior','Amigo','2020-02-01')",[persona,anterior]);
 await db.query("insert into privado.competencia_periodos(id,id_ciclo,nombre,desde,hasta) values($1,$2,'Primer periodo','2020-02-01','2020-03-01')",[periodo,anterior]);
 await db.exec("select set_config('request.jwt.claim.sub','f0000000-0000-4000-8000-000000000004',false);SET ROLE authenticated;");
 const nuevo=(await one('select periodos_ciclo(null) p')).p;
 const viejo=(await one('select periodos_ciclo($1) p',[anterior])).p;
 assert.equal(nuevo.id_ciclo,actual);assert.equal(viejo.id_ciclo,anterior);assert.equal(viejo.vigente,false);assert.equal(viejo.integrantes.length,1);assert.equal(viejo.integrantes[0].unidad,'Unidad anterior');assert.equal(viejo.periodos[0].id,periodo);
 assert.equal((await one('select id_ciclo from ciclos where es_activo')).id_ciclo,actual,'Consultar no cambia el ciclo activo');
 assert.equal((await one('select periodos_resultado($1) p',[periodo])).p.puede_cerrar,false);
 await db.exec('RESET ROLE');const cuenta=crypto.randomUUID();await db.query('insert into auth.users(id) values($1)',[cuenta]);await db.query('select privado.vincular_cuenta($1,$2)',[persona,cuenta]);await db.query("select set_config('request.jwt.claim.sub',$1,false)",[cuenta]);await db.exec('SET ROLE authenticated');
 await assert.rejects(one('select periodos_ciclo($1)',[anterior]),e=>e.code==='42501');await assert.rejects(one('select periodos_resultado($1)',[periodo]),e=>e.code==='42501');
 console.log('Periodos y ciclos OK: inscripciones por año, archivo, periodos históricos, consulta sin cambiar ciclo y permisos.');
}finally{await db.close();}
