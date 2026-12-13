import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical(),sql=readFileSync('database/maintenance/reiniciar_conservando_ezequiel.sql','utf8');
try{
 await assert.rejects(db.exec(sql),/exactamente un Ezequiel/);await db.exec('ROLLBACK');
 await db.exec("update usuarios set nombres='Ezequiel Prueba' where id_usuario='d0000000-0000-4000-8000-000000000004'");
 const auth=(await db.query('select * from auth.users')).rows;const tables=(await db.query("select count(*) n from pg_tables where schemaname in ('public','privado')")).rows;
 await db.exec(sql);
 assert.deepEqual((await db.query('select * from auth.users')).rows,auth);assert.deepEqual((await db.query("select count(*) n from pg_tables where schemaname in ('public','privado')")).rows,tables);
 assert.equal((await db.query('select count(*)::int n from usuarios')).rows[0].n,1);assert.equal((await db.query('select count(*)::int n from ciclos')).rows[0].n,0);
 await db.exec("select set_config('request.jwt.claim.sub','f0000000-0000-4000-8000-000000000004',false);set role authenticated");
 assert.equal((await db.query('select * from mi_perfil()')).rows[0].rol,'directiva');
 // La protección alojada no está instalada en PGlite: verifica además los UPDATE de las dos funciones.
 await db.exec('reset role');
 for(const nombre of ['public.organizacion_guardar(text,jsonb)','public.organizacion_guardar_023(text,jsonb)']){
 const fuente=(await db.query('select pg_get_functiondef($1::regprocedure) f',[nombre])).rows[0].f;
 for(const update of fuente.matchAll(/\bUPDATE\s+(?:public|privado)\.[^;]+;/gi))assert.match(update[0],/\bWHERE\b/i,'UPDATE sin filtro: '+nombre);
 }
 await db.exec('set role authenticated');
 const id='d0000000-0000-4000-8000-000000000004';
 const anio=(await db.query("select extract(year from now() at time zone 'America/Mexico_City')::int anio")).rows[0].anio;
 await db.query("select organizacion_guardar('ciclo',$1)",[{id_ciclo:null,anio,integrantes:[id]}]);
 await db.exec('reset role');
 const ciclo=(await db.query('select id_ciclo from ciclos where es_activo')).rows[0].id_ciclo;
 assert.equal((await db.query('select count(*)::int n from privado.inscripciones where id_ciclo=$1',[ciclo])).rows[0].n,1);
 const anterior=(await db.query('select * from privado.inscripciones where id_ciclo=$1',[ciclo])).rows;
 await db.query("insert into privado.competencia_finales(id_ciclo,desde,hasta,detalle) values($1,make_date($2,1,1),make_date($2,12,31),'[]')",[ciclo,anio]);
 await db.exec('set role authenticated');
 await db.query("select organizacion_guardar('ciclo',$1)",[{id_ciclo:ciclo,anio:anio+1,integrantes:[]}]);
 await db.exec('reset role');
 assert.equal((await db.query('select anio from ciclos where es_activo')).rows[0].anio,anio+1);
 assert.equal((await db.query('select id_ciclo from usuarios where id_usuario=$1',[id])).rows[0].id_ciclo,null);
 assert.deepEqual((await db.query('select * from privado.inscripciones where id_ciclo=$1',[ciclo])).rows,anterior);
 console.log('Reinicio OK: no elimina tablas ni Auth; conserva Ezequiel Directiva sin ciclo.');
}finally{await db.close();}
