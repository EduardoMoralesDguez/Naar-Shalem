import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(25);
try {
 await db.exec(sql('migrations/025_lecturas_por_vista.sql'));
 const users=(await db.query('SELECT id_usuario,rol FROM usuarios ORDER BY id_usuario')).rows;
 const auths=new Map();
 for(const u of users){
  let auth=(await db.query('SELECT auth_id FROM privado.cuentas_miembros WHERE id_usuario=$1',[u.id_usuario])).rows[0]?.auth_id;
  if(!auth){auth=crypto.randomUUID();await db.query('INSERT INTO auth.users(id) VALUES($1)',[auth]);await db.query('SELECT privado.vincular_cuenta($1,$2)',[u.id_usuario,auth]);}
  auths.set(u.id_usuario,auth);
 }
 async function actor(u){await db.exec('RESET ROLE');await db.query("SELECT set_config('request.jwt.claim.sub',$1,false)",[u?auths.get(u.id_usuario):'']);await db.exec(u?'SET ROLE authenticated':'SET ROLE anon');}
 const admin=users.find(u=>u.rol==='directiva');
 await actor(admin);
 const id=(await db.query("SELECT reunion_crear_turno((now() AT TIME ZONE 'America/Mexico_City')::date,'Lectura optimizada') id")).rows[0].id;
 const legacy=async reunion=>(await db.query('SELECT reunion_integrada_panel($1) p',[reunion])).rows[0].p;
 const view=async(seccion,reunion=null)=>(await db.query('SELECT competencia_vista($1,null,null,$2) p',[reunion,seccion])).rows[0].p;
 const old=await legacy(id),fast=await view('puntaje',id);
 assert.equal(fast.vista_version,25);
 assert.deepEqual(fast.captura,old.captura);
 assert.deepEqual(fast.pase,old.pase);
 assert.deepEqual(fast.resultados,{});
 assert.deepEqual(fast.estadisticas,[]);
 assert.equal(fast.historial_puntos,undefined);
 assert.equal(fast.finanzas.ingresos,undefined);
 for(const c of fast.finanzas.cargos){const original=old.finanzas.cargos.find(o=>o.periodo===c.periodo&&o.id_usuario===c.id_usuario);assert.equal(c.pagado,original.pagado);}
 for(const u of fast.finanzas.integrantes){const original=old.finanzas.integrantes.find(o=>o.id_usuario===u.id_usuario);if(original)assert.equal(u.version,original.version);}
 for(const [section,fields] of [['resultados',['resultados','anual','cortes']],['estadisticas',['estadisticas','estadisticas_consejeros']],['historial',['historial_puntos']],['criterios',['criterios','version_config']],['cortes',['periodos','cortes']],['bitacora',['bitacora']]]){
  const p=await view(section,id);
  assert.equal(p.captura,null);
  for(const field of fields)assert.deepEqual(p[field],old[field],section+': '+field);
 }
 await assert.rejects(view('desconocida'),e=>e.code==='22023');
 for(const u of users){
  await actor(u);
  const basic=(await db.query('SELECT * FROM directorio_portal() ORDER BY id_usuario')).rows;
  const complete=(await db.query('SELECT * FROM directorio_completo() ORDER BY id_usuario')).rows;
  assert.deepEqual(complete.map(({es_directiva,cobra_cuotas,color_clase,...d})=>d),basic);
  if(u.rol!=='directiva'){
   const a=await legacy(null),b=await view('resultados');
   assert.deepEqual(b.resultados,a.resultados);
   assert.deepEqual(b.bitacora,[]);
   await assert.rejects(db.query('SELECT privado.cuotas_reunion_025($1)',[id]),e=>e.code==='42501');
  }
 }
 await actor(null);
 await assert.rejects(view('puntaje',id),e=>e.code==='42501');
 await assert.rejects(db.query('SELECT * FROM directorio_completo()'),e=>e.code==='42501');
 // Prueba de trabajo evitado: la captura sigue funcionando si ranking/estadísticas fallan.
 await db.exec('RESET ROLE');
 for(const name of ['competencia_ranking','competencia_estadisticas']){
  const def=(await db.query('SELECT pg_get_functiondef(p.oid) d FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname=\'privado\' AND p.proname=$1',[name])).rows[0].d;
  await db.exec(def.replace('LANGUAGE sql','LANGUAGE plpgsql').replace(/AS \$function\$[\s\S]*\$function\$/, "AS $function$ BEGIN RAISE EXCEPTION 'Cálculo global innecesario'; END $function$"));
 }
 await actor(admin);assert.equal((await view('puntaje',id)).captura.id,id);
 console.log(`Lecturas optimizadas OK: captura equivalente, vistas, permisos y sin cálculos globales; JSON captura ${JSON.stringify(old).length} → ${JSON.stringify(fast).length} caracteres en fixture local.`);
} finally {await db.close();}
