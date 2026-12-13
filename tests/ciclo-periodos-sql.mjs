import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical();
const q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const directiva='f0000000-0000-4000-8000-000000000004',perfil='d0000000-0000-4000-8000-000000000004';
const entrar=async id=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[id]);await db.exec('SET ROLE authenticated');};
const estado=async()=>(await one('select estado_ciclo() p')).p;
const org=(a,d)=>q('select organizacion_guardar($1,$2)',[a,JSON.stringify(d)]);
const administrar=(a,d,op=crypto.randomUUID())=>q('select periodo_administrar($1,$2,$3)',[op,a,JSON.stringify(d)]);
const resultados=async()=>(await one("select competencia_vista(null,null,null,'resultados') p")).p;
try{
 const {hoy,anio,mes}=await one("select h::text hoy,extract(year from h)::int anio,extract(month from h)::int mes from (select (now() at time zone 'America/Mexico_City')::date h) t");
 // La migración se puede repetir sin envolver dos veces las funciones.
 await db.exec(sql('migrations/037_ciclo_y_competencia_por_periodo.sql'));
 await db.exec(sql('admin/limpiar_actividad.sql'));
 await db.exec('delete from privado.inscripcion_tramos;delete from privado.inscripciones;update usuarios set id_ciclo=null,id_unidad=null,id_clase=null where true;delete from unidades;delete from ciclos;');
 await entrar(directiva);
 let e=await estado();assert.equal(e.situacion,'sin_ciclo');assert.equal(e.anio_actual,anio);assert.deepEqual(e.periodos,[]);
 for(const malo of [anio-1,anio+2,anio+10,null])await assert.rejects(org('ciclo',{id_ciclo:null,anio:malo,integrantes:[]}),e=>e.code==='22023');
 await org('ciclo',{id_ciclo:null,anio,integrantes:[perfil],meses:true});
 e=await estado();const ciclo=e.id_ciclo;assert.equal(e.situacion,'vigente');assert.equal(e.finalizado,false);
 assert.equal(e.periodos.length,13-mes,'Solo el mes actual y los siguientes');
 assert.ok(e.periodos[0].desde<=hoy&&e.periodos[0].hasta>=hoy);assert.equal(e.periodos.at(-1).nombre,'Diciembre');assert.equal(e.periodos.at(-1).hasta,`${anio}-12-31`);

 // Periodos personalizados: cambiar, conflicto, eliminar y volver a crear.
 const p=e.periodos.at(-1),anterior={nombre:p.nombre,desde:p.desde,hasta:p.hasta};
 const op=crypto.randomUUID(),cambio={id_ciclo:ciclo,periodo:p.id,anterior,nombre:'Campamento',desde:p.desde,hasta:`${anio}-12-30`};
 await administrar('periodo_editar',cambio,op);await administrar('periodo_editar',cambio,op);
 await assert.rejects(administrar('periodo_editar',{...cambio,nombre:'Otro'},op),e=>e.code==='22023');
 await assert.rejects(administrar('periodo_editar',cambio),e=>e.code==='40001','No sobrescribe cambios ajenos');
 const vigente={nombre:'Campamento',desde:p.desde,hasta:`${anio}-12-30`};
 await assert.rejects(administrar('periodo_editar',{...cambio,anterior:vigente,hasta:`${anio+1}-01-02`}),e=>e.code==='22023');
 await assert.rejects(administrar('periodo_meses',{id_ciclo:ciclo}),e=>e.code==='22023','No superpone meses');
 await administrar('periodo_eliminar',{id_ciclo:ciclo,periodo:p.id,anterior:vigente});
 await administrar('periodo_meses',{id_ciclo:ciclo});
 e=await estado();assert.equal(e.periodos.at(-1).nombre,'Diciembre');
 await assert.rejects(administrar('otra',{id_ciclo:ciclo}),e=>e.code==='22023');

 // Dos periodos, dos unidades: el año es la suma y cada captura conserva su periodo.
 await db.exec('RESET ROLE');
 await q('delete from privado.competencia_periodos where id_ciclo=$1',[ciclo]);
 const enero=crypto.randomUUID(),febrero=crypto.randomUUID(),jaspe=crypto.randomUUID(),zafiro=crypto.randomUUID();
 for(const [id,n] of [[jaspe,'Jaspe'],[zafiro,'Zafiro']])await q('insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)',[id,ciclo,n]);
 for(const [id,n,d,h] of [[enero,'Enero','01-01','01-31'],[febrero,'Febrero','02-01','02-28']])await q('insert into privado.competencia_periodos(id,id_ciclo,nombre,desde,hasta) values($1,$2,$3,$4,$5)',[id,ciclo,n,`${anio}-${d}`,`${anio}-${h}`]);
 for(const [dia,a,b] of [['01-10',120,100],['02-10',90,130]]){
  const r=crypto.randomUUID(),f=`${anio}-${dia}`;
  await q("insert into privado.reuniones(id,id_ciclo,fecha,nombre,hora,tipo) values($1,$2,$3,'Reunión','09:00','regular')",[r,ciclo,f]);
  await q("insert into privado.competencia_hojas(reunion,id_ciclo,fecha,criterios,justificados) values($1,$2,$3,'[]',true)",[r,ciclo,f]);
  for(const [u,n,x] of [[jaspe,'Jaspe',a],[zafiro,'Zafiro',b]])await q("insert into privado.competencia_extras(reunion,id_unidad,unidad,puntos,motivo) values($1,$2,$3,$4,'Prueba')",[r,u,n,x]);
 }
 await entrar(directiva);
 let v=await resultados();
 assert.deepEqual(v.resumen_anual.map(u=>[u.nombre,u.periodos[enero],u.periodos[febrero],u.total]),[['Zafiro',100,130,230],['Jaspe',120,90,210]]);
 for(const u of v.resumen_anual)assert.equal(u.total,v.anual.unidades.find(x=>x.id_unidad===u.id).puntos,'Coincide con el resultado anual');
 assert.equal(v.periodos_ciclo.length,2);assert.deepEqual(v.unidades_compiten,['Jaspe','Zafiro']);
 const datos={id_ciclo:ciclo,periodo:enero,anterior:{nombre:'Enero',desde:`${anio}-01-01`,hasta:`${anio}-01-31`}};
 await assert.rejects(administrar('periodo_eliminar',datos),/puntajes guardados/);
 await assert.rejects(administrar('periodo_editar',{...datos,nombre:'Enero',desde:`${anio}-01-11`,hasta:`${anio}-01-31`}),/puntajes guardados/);
 await administrar('periodo_editar',{...datos,nombre:'Inicio',desde:`${anio}-01-05`,hasta:`${anio}-01-31`});

 // Otros integrantes: situación y nombres, nunca puntos ni administración.
 await db.exec('RESET ROLE');const u=crypto.randomUUID(),ua=crypto.randomUUID();
 await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Ana','Prueba','conquistador')",[u]);await q('insert into auth.users(id) values($1)',[ua]);await q('select privado.vincular_cuenta($1,$2)',[u,ua]);
 await entrar(ua);v=await resultados();
 assert.equal('resumen_anual' in v,false);assert.deepEqual(v.unidades_compiten,['Jaspe','Zafiro']);assert.deepEqual(v.resultados.unidades,[]);
 assert.equal((await estado()).situacion,'vigente');
 await assert.rejects(administrar('periodo_meses',{id_ciclo:ciclo}),e=>e.code==='42501');
 await assert.rejects(q('select privado.competencia_resumen_anual($1,$2)',[ciclo,anio]),e=>e.code==='42501');
 await assert.rejects(q('select privado.crear_meses_ciclo($1)',[ciclo]),e=>e.code==='42501');
 await db.exec('RESET ROLE;SET ROLE anon');await assert.rejects(estado(),e=>e.code==='42501');

 // Al cambiar el año, el ciclo anterior queda vencido y se abre el siguiente con sus meses.
 await db.exec('RESET ROLE');
 await q("insert into privado.competencia_finales(id_ciclo,desde,hasta,detalle) values($1,make_date($2,1,1),make_date($2,12,31),'[]')",[ciclo,anio]);
 await entrar(directiva);e=await estado();assert.equal(e.finalizado,true);
 await assert.rejects(administrar('periodo_meses',{id_ciclo:ciclo}),/Reabre el ciclo/);
 await org('ciclo',{id_ciclo:ciclo,anio:anio+1,integrantes:[perfil],meses:true});
 e=await estado();assert.equal(e.anio,anio+1);assert.equal(e.situacion,'vigente');assert.equal(e.periodos.length,12);
 await db.exec('RESET ROLE');await q('update ciclos set anio=$1 where es_activo',[anio-1]);await entrar(directiva);
 assert.equal((await estado()).situacion,'vencido');
 console.log('Ciclo/periodos OK: situación, año válido, meses, edición, suma anual por unidad, conflictos y permisos.');
}catch(e){console.error(e.message,e.where||e.stack);process.exitCode=1;}finally{await db.close();}
