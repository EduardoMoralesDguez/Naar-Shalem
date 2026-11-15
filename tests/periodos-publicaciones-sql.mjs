import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical();
const q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const auth='f0000000-0000-4000-8000-000000000004';
try{
 const {id_ciclo:ciclo,anio}=await one('select * from ciclos where es_activo');
 const {hoy,fin}=await one("select (now() at time zone 'America/Mexico_City')::date::text hoy,make_date(extract(year from now() at time zone 'America/Mexico_City')::int,12,31)::text fin");
 const periodo=crypto.randomUUID(),meeting=crypto.randomUUID();
 await q("insert into privado.competencia_periodos(id,id_ciclo,nombre,desde,hasta) values($1,$2,'Servicio y amistad',$3,$4)",[periodo,ciclo,hoy,fin]);
 await q("insert into privado.reuniones(id,id_ciclo,fecha,nombre,hora,tipo) values($1,$2,$3,'Reunión de prueba','09:00','regular')",[meeting,ciclo,hoy]);
 await q("insert into privado.competencia_hojas(reunion,id_ciclo,fecha,criterios,justificados) values($1,$2,$3,'[]',true)",[meeting,ciclo,hoy]);
 const ids=[];for(let i=0;i<4;i++){
  const id=crypto.randomUUID(),unidad=i<2?crypto.randomUUID():null;ids.push(id);
  if(unidad)await q("insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)",[unidad,ciclo,'Unidad '+i]);
  await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,'Prueba',$3)",[id,'Integrante '+i,i<2?'conquistador':'consejero']);
  await q("insert into privado.competencia_marcas(reunion,id_usuario,id_unidad,nombre,unidad,rol) values($1,$2,$3,$4,$5,$6)",[meeting,id,unidad,'Integrante '+i,unidad?'Unidad '+i:'Sin unidad',i<2?'conquistador':'consejero']);
  await q("insert into privado.competencia_extras(reunion,id_usuario,id_unidad,nombre,unidad,puntos,motivo) values($1,$2,$3,$4,$5,10,'Prueba')",[meeting,id,unidad,'Integrante '+i,unidad?'Unidad '+i:'Sin unidad']);
 }
 const entrar=async a=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[a]);await db.exec('SET ROLE authenticated');};
 await entrar(auth);
 const preview=async id=>(await one('select periodo_previsualizar($1) p',[id])).p;
 const save=(a,d,op=crypto.randomUUID())=>q('select reunion_integrada_guardar($1,$2,$3)',[op,a,JSON.stringify({id_ciclo:ciclo,...d})]);
 let previa=await preview(periodo);assert.equal(previa.puede_cerrar,true);assert.equal(previa.anticipado,hoy<fin);assert.equal(previa.pendientes.length,1);
 assert.equal(previa.ganadores.conquistadores.length,2);assert.equal(previa.ganadores.consejeros.length,2);assert.equal(previa.ganadores.unidades.length,2);
 await assert.rejects(save('finalizar',{periodo,revision:'vieja'}),e=>e.code==='40001');
 const op=crypto.randomUUID(),datos={periodo,revision:previa.revision};await save('finalizar',datos,op);await save('finalizar',datos,op);
 let notis=(await one('select resultados_notificaciones() p')).p;assert.equal(notis.length,1);let pub=notis[0];assert.equal(pub.vigente,true);assert.equal(pub.hasta,hoy);assert.equal(pub.ganadores.conquistadores.length,2);
 assert.equal((await one('select resultados_detalle($1) p',[pub.id])).p.resultados.individual.length,2);
 assert.ok(new Date(pub.publicado_hasta)-Date.now()>71*3600000);
 assert.equal((await one("select resultados_marcar($1,'aviso') ok",[pub.id])).ok,true);assert.equal((await one("select resultados_marcar($1,'aviso') ok",[pub.id])).ok,false);
 await save('reabrir_corte',{corte:pub.corte});notis=(await one('select resultados_notificaciones() p')).p;assert.equal(notis[0].retirada,true);assert.equal(notis[0].ganadores,null);
 previa=await preview(periodo);await save('finalizar',{periodo,revision:previa.revision});notis=(await one('select resultados_notificaciones() p')).p;pub=notis.find(n=>n.vigente);assert.ok(pub);assert.notEqual(pub.id,notis.find(n=>n.retirada).id);assert.equal(pub.vista,false);
 const userAuth=crypto.randomUUID();await db.exec('RESET ROLE');await q('insert into auth.users(id) values($1)',[userAuth]);await q('select privado.vincular_cuenta($1,$2)',[ids[0],userAuth]);await entrar(userAuth);
 await assert.rejects(preview(periodo),e=>e.code==='42501');await assert.rejects(save('finalizar_ciclo',{}),e=>e.code==='42501');
 assert.equal((await one("select resultados_marcar($1,'aviso') ok",[pub.id])).ok,true,'Lectura independiente por integrante');
 await db.exec('RESET ROLE');await q("update privado.competencia_cortes set publicado_hasta=now()-interval '1 second' where id=$1",[pub.corte]);await entrar(userAuth);
 notis=(await one('select resultados_notificaciones() p')).p;assert.ok(notis.every(n=>!n.vigente&&n.ganadores===null));assert.equal(notis.length,2,'El aviso permanece al vencer');
 await assert.rejects(q('select resultados_detalle($1)',[pub.id]),e=>e.code==='22023');
 await entrar(auth);previa=await preview(null);assert.equal(previa.puede_cerrar,true);await save('finalizar_ciclo',{revision:previa.revision});notis=(await one('select resultados_notificaciones() p')).p;assert.ok(notis.some(p=>p.anual&&p.vigente));
 await save('reabrir_ciclo',{});notis=(await one('select resultados_notificaciones() p')).p;assert.ok(notis.every(p=>!p.vigente));
 await db.exec('RESET ROLE');await db.exec(sql('migrations/029_periodos_publicaciones.sql'));assert.equal((await one('select count(*)::int n from privado.resultados_publicaciones')).n,3);
 console.log('Periodos/publicaciones OK: cierre anticipado, empates, vista previa, conflictos, idempotencia, 3 días, permisos, avisos por usuario, reapertura y anual.');
}catch(e){console.error(e.message,e.where);process.exitCode=1;}finally{await db.close();}
