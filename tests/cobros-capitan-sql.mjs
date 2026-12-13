import './lib/reloj.mjs';
import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical();
const q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const id=(l,n)=>`${l}0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,uid=n=>id('d',n),aid=n=>id('f',n);
// 4 Directiva; 11 y 12 capitanes de la misma unidad; 21-26 integrantes; 31 de otra unidad.
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(n)]);await db.exec('SET ROLE authenticated');};
const raiz=()=>db.exec('RESET ROLE');
const guardar=(accion,datos,op=crypto.randomUUID())=>q('select reunion_integrada_guardar($1,$2,$3)',[op,accion,JSON.stringify(datos)]);
const ver=async(r,s='puntaje')=>(await one('select competencia_vista($1,null,null,$2) p',[r,s])).p;
const revisar=async()=>(await one('select cobros_por_revisar() p')).p;
const falla=(p,code)=>assert.rejects(p,e=>e.code===code,'Se esperaba '+code);
try{
 await db.exec(sql('migrations/038_cobros_capitan_sin_conexion.sql'));
 const ciclo=(await one('select id_ciclo from ciclos where es_activo')).id_ciclo;
 const hoy=(await one("select (now() at time zone 'America/Mexico_City')::date::text h")).h;
 const dia=n=>new Date(Date.parse(hoy+'T12:00:00Z')+n*864e5).toISOString().slice(0,10);
 await q("insert into unidades(id_unidad,id_ciclo,nombre) values($1,$3,'Jaspe prueba'),($2,$3,'Zafiro prueba')",[id('a',91),id('a',92),ciclo]);
 const alta=async(n,rol,unidad)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,'Prueba','conquistador')",[uid(n),'Persona '+n]);const enero=hoy.slice(0,4)+'-01-01';await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,$3)",[uid(n),ciclo,enero]);await q('insert into privado.inscripcion_tramos(id_usuario,id_ciclo,desde) values($1,$2,$3)',[uid(n),ciclo,enero]);await q('update usuarios set id_ciclo=$2,id_unidad=$3,rol=$4 where id_usuario=$1',[uid(n),ciclo,unidad,rol]);await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);};
 await alta(11,'capitan',id('a',91));await alta(12,'capitan',id('a',91));
 for(const n of [21,22,23,24,25,26])await alta(n,'conquistador',id('a',91));await alta(31,'conquistador',id('a',92));
  await q("insert into privado.competencia_periodos(id_ciclo,nombre,desde,hasta) values($1,'Anterior',$2,$3),($1,'Actual',$4,$5)",[ciclo,dia(-30),dia(-3),dia(-2),dia(30)]);
 const crear=async(nombre,fecha)=>{const r=crypto.randomUUID();await entrar(4);await q('select calendario_guardar($1,null,$2,$3,$4,true,$5,$2,null,null)',[r,fecha,'09:00',nombre,'regular']);return r;};
 const ayer=await crear('Ayer',dia(-1)),limite=await crear('Límite',dia(-3)),vieja=await crear('Vieja',dia(-4)),cerrada=await crear('Cerrada',hoy),anulada=await crear('Anulada',hoy),futura=await crear('Futura',dia(1));
 await raiz();const epoca=(await one('select token from privado.cuota_epoca')).token;
 const pagado=async(r,n)=>{await raiz();return Number((await one('select coalesce(sum(a.importe),0) n from privado.reuniones r left join privado.cuota_aplicaciones a on a.periodo=r.periodo_cuota and a.id_usuario=$2 where r.id=$1',[r,uid(n)])).n);};
 const ingresos=async n=>{await raiz();return (await q('select id,importe,fecha::text fecha,nota,anulado,creado_en::date::text enviado from privado.cuota_ingresos where id_usuario=$1 order by creado_en,id',[uid(n)])).rows;};
 const cobro=(r,...ns)=>({id_ciclo:ciclo,reunion:r,epoca,pagos:ns.map(n=>({id_usuario:uid(n),importe:1000}))});

 // Sin lista de asistencia, un día después: fecha de la reunión, envío de hoy y sin marcar asistencia.
 await entrar(11);let p=await ver(ayer);
 assert.equal(p.capitan_captura,true);assert.deepEqual(p.cobro_capitan,{desde:dia(-1),hasta:dia(2)});assert.deepEqual(p.cobros_en_revision,[]);assert.equal(p.captura.integrantes.find(u=>u.id_usuario===uid(21)).asistencia,null);
 assert.equal((await ver(futura)).capitan_captura,false);assert.equal((await ver(futura)).cobro_capitan.desde,dia(1),'Se puede preparar la reunión del día siguiente');
 const op=crypto.randomUUID(),lote=cobro(ayer,21,22);
 await guardar('capitan_cobrar',lote,op);await entrar(11);await guardar('capitan_cobrar',lote,op);
 await falla(guardar('capitan_cobrar',cobro(ayer,21),op),'22023');
 let filas=await ingresos(21);assert.equal(filas.length,1);assert.equal(filas[0].fecha,dia(-1));assert.notEqual(filas[0].enviado,filas[0].fecha);assert.equal(await pagado(ayer,21),1000);
 await entrar(11);p=await ver(ayer);assert.equal(p.captura.integrantes.find(u=>u.id_usuario===uid(21)).asistencia,null,'Cobrar no pasa lista');

 // Dos capitanes sin señal reportan el mismo dinero junto con otro cobro nuevo.
 await entrar(12);await guardar('capitan_cobrar',cobro(ayer,21,23));
 assert.equal((await ingresos(21)).length,1);assert.equal((await ingresos(23)).length,1);
 // Permisos, importes y épocas.
 await entrar(11);await falla(guardar('capitan_cobrar',cobro(ayer,31)),'42501');
 await falla(guardar('capitan_cobrar',{...cobro(ayer,24),pagos:[{id_usuario:uid(24),importe:2000}]}),'42501');
 await falla(guardar('capitan_cobrar',{...cobro(ayer,24),epoca:crypto.randomUUID()}),'40001');await falla(guardar('capitan_cobrar',cobro(ayer)),'22023');
 await entrar(21);await falla(guardar('capitan_cobrar',cobro(ayer,24)),'42501');await falla(revisar(),'42501');
 await entrar(4);await falla(guardar('capitan_cobrar',cobro(ayer,24)),'42501');
 await entrar(11);await falla(revisar(),'42501');await falla(q("select cobro_resolver($1,'aplicar')",[crypto.randomUUID()]),'42501');
 assert.equal((await ingresos(24)).length,0);

 // La captura de Directiva, hecha con una copia anterior, no repite el cobro ni se rechaza.
 await entrar(4);p=await ver(ayer);const miembros=p.captura.integrantes.filter(u=>u.id_unidad===id('a',91));
 const captura={id_ciclo:ciclo,reunion:ayer,unidad:id('a',91),epoca,version:p.captura.version,version_reunion:p.captura.version_reunion,version_config:p.captura.version_config,
  asistencias:miembros.map(u=>({id_usuario:u.id_usuario,estado:u.id_usuario===uid(21)?'falta':'asistencia'})),integrantes:miembros.map(u=>({id_usuario:u.id_usuario,cumplidos:[]})),extras:[],pagos:[21,24].map(n=>({id_usuario:uid(n),importe:1000,version:1}))};
 const opc=crypto.randomUUID();await guardar('unidad_integrada',captura,opc);await guardar('unidad_integrada',captura,opc);
 assert.equal((await ingresos(21)).length,1);assert.equal((await ingresos(24)).length,1);
 assert.equal(await pagado(ayer,21),1000,'Pagó y faltó: el pago se conserva');
 await entrar(11);assert.equal((await ver(ayer)).captura.integrantes.find(u=>u.id_usuario===uid(21)).asistencia,'falta');
 await guardar('capitan_cobrar',cobro(ayer,24));assert.equal((await ingresos(24)).length,1);

 // Tercer día entra; el cuarto queda en revisión y no se duplica con el segundo capitán.
 await raiz();await q("update privado.competencia_periodos set hasta=$1 where nombre='Anterior'",[dia(-3)]);
 await entrar(11);await guardar('capitan_cobrar',cobro(limite,21));assert.equal(await pagado(limite,21),1000);
 await entrar(11);assert.equal((await ver(vieja)).capitan_captura,false);await guardar('capitan_cobrar',cobro(vieja,22));await entrar(12);await guardar('capitan_cobrar',cobro(vieja,22));
 assert.equal(await pagado(vieja,22),0);await entrar(11);assert.deepEqual((await ver(vieja)).cobros_en_revision,[uid(22)]);
 // Reunión cerrada, reunión eliminada, abono parcial y periodo cerrado.
 await raiz();await q("insert into privado.competencia_hojas(reunion,id_ciclo,fecha,criterios,justificados,cerrado) select id,id_ciclo,fecha,'[]',true,true from privado.reuniones where id=$1 on conflict(reunion) do update set cerrado=true",[cerrada]);
 await entrar(11);await guardar('capitan_cobrar',cobro(cerrada,23));
 await entrar(4);const v=Number((await (async()=>{await raiz();return one('select version from privado.reuniones where id=$1',[anulada]);})()).version);await entrar(4);await q('select calendario_eliminar($1,$2)',[anulada,v]);
 await entrar(11);await guardar('capitan_cobrar',cobro(anulada,24));
 await raiz();const per=(await one('select periodo_cuota p from privado.reuniones where id=$1',[ayer])).p,ver25=Number((await one('select privado.cuota_version($1,$2) v',[uid(25),ciclo])).v);
 await entrar(4);await q("select cuotas_operar($1,'pago',$2)",[crypto.randomUUID(),JSON.stringify({id_usuario:uid(25),importe:400,version:ver25,id_ciclo:ciclo,epoca,periodos:[per],fecha:hoy})]);
 await entrar(11);await guardar('capitan_cobrar',cobro(ayer,25));
 await raiz();await db.exec("alter table privado.competencia_periodos disable trigger user");await q("insert into privado.competencia_cortes(id,id_ciclo,nombre,desde,hasta,resultados,auth_id) values($1,$2,'Anterior',$3,$4,'[]',$5)",[id('c',77),ciclo,dia(-30),dia(-3),aid(4)]);await q("update privado.competencia_periodos set corte=$1 where nombre='Anterior'",[id('c',77)]);await db.exec("alter table privado.competencia_periodos enable trigger user");
 await entrar(11);assert.equal((await ver(limite)).cobro_capitan,null);await guardar('capitan_cobrar',cobro(limite,26));
 await entrar(4);let lista=await revisar();
 assert.deepEqual(lista.map(x=>[x.id_usuario,x.motivo]),[[uid(22),'fuera_plazo'],[uid(23),'reunion_cerrada'],[uid(24),'reunion_cancelada'],[uid(25),'abono_previo'],[uid(26),'periodo_cerrado']]);
 assert.equal(lista[0].cobro,'Persona 11 Prueba');

 // Directiva aplica (una sola vez), descarta y no puede cambiar la decisión.
 const de=n=>lista.find(x=>x.id_usuario===uid(n)).id,resolver=(n,a)=>q('select cobro_resolver($1,$2)',[de(n),a]);
 await resolver(22,'aplicar');await resolver(22,'aplicar');assert.equal(await pagado(vieja,22),1000);assert.equal((await ingresos(22)).at(-1).fecha,dia(-4));assert.equal((await ingresos(22)).length,2);
 await entrar(4);await falla(resolver(22,'descartar'),'40001');await falla(resolver(22,'otra'),'22023');
 await resolver(23,'aplicar');assert.equal(await pagado(cerrada,23),1000);
 await entrar(4);await resolver(24,'aplicar');filas=await ingresos(24);assert.equal(filas.length,2);assert.equal(await pagado(anulada,24),0,'Reunión cancelada: queda como saldo a favor');
 await entrar(4);await resolver(25,'aplicar');assert.equal(await pagado(ayer,25),1000,'Completa los $6 que faltaban; lo demás es saldo');
 await entrar(4);await resolver(26,'descartar');assert.equal((await ingresos(26)).length,0);
 await entrar(4);assert.deepEqual(await revisar(),[]);
 // Las limpiezas manuales también retiran las revisiones.
 await raiz();await db.exec("update privado.cobros_revision set estado='pendiente' where true");await db.exec(sql('admin/limpiar_cuotas_asistencias.sql'));assert.equal((await one('select count(*)::int n from privado.cobros_revision')).n,0);
 console.log('Cobros del capitán SQL OK: sin lista, días después, dos capitanes, captura simultánea y revisión.');
}finally{await db.close();}
