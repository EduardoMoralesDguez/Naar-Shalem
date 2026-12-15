import './lib/reloj.mjs'; // 17 de junio: hay reuniones pasadas y futuras en el mismo ciclo.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(51),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f'),un=n=>`a5000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
const anio=(await one("select extract(year from now() at time zone 'America/Mexico_City')::int a")).a,f=md=>anio+'-'+md;
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const dueno=async(fn)=>{await db.exec('RESET ROLE');const r=await fn();await entrar(4);return r;};
const listar=async()=>(await one('select turnos_listar() t')).t,U={};
const fila=async()=>(await listar()).turnos.map(t=>t.fecha.slice(5)+(t.cancelada?' —':' '+(t.unidad||'?'))).join(', ');
const ids={},guardar=async(md,{tipo='regular',nombre='General',id=randomUUID(),version=null,unidad=null}={})=>{ids[md]=id;await q('select calendario_guardar($1,$2,$3,$4,$5,false,$6,$3,$7,null)',[id,version,f(md),'10:00',nombre,tipo,unidad]);};
const version=async id=>(await one('select version from calendario_listar($1,$2) where id=$3',[f('01-01'),f('12-31'),id])).version;
const cancelar=async md=>q("select calendario_cancelar($1,$2,'Lluvia fuerte')",[ids[md],await version(ids[md])]);
const codigo=c=>e=>e.code===c;
const cambiar=(md,de,a,otra)=>q('select turnos_intercambiar($1,$2,$3,$4)',[ids[md],U[de],U[a],otra?ids[otra]:null]);
try{
 const ciclo=(await one('select id_ciclo c from ciclos where es_activo')).c;
 await q('delete from unidades where not exists(select 1 from usuarios u where u.id_unidad=unidades.id_unidad)').catch(()=>{});await q('update unidades set es_activa=false');await q('update privado.reuniones set eliminado=true');
 for(const [i,n] of ['Amatista','Berilo','Coral'].entries()){U[n[0]]=un(i+1);await q('insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)',[un(i+1),ciclo,n]);}

 for(const [n,u,rol] of [[10,'A','capitan'],[11,'B','conquistador'],[12,'C','consejero']]){await q("insert into usuarios(id_usuario,id_ciclo,nombres,apellido,rol,id_unidad) values($1,$2,'Persona',$3,$4,$5)",[uid(n),ciclo,String(n),rol,U[u]]);await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 await entrar(4);await guardar('06-07');await guardar('06-21');await guardar('06-28');
 await dueno(async()=>{for(let i=0;i<2;i++)await db.exec(sql('migrations/052_turnos_programa.sql'));});

 // Las ya programadas reciben turno; lo pasado no. Solo las regulares.
 assert.equal(await fila(),'06-21 Amatista, 06-28 Berilo');await guardar('07-05');await guardar('07-12');await guardar('07-04',{tipo:'practica',nombre:'Nudos'});await guardar('07-08',{tipo:'parcial',nombre:'Ensayo',unidad:U.A});
 assert.equal(await fila(),'06-21 Amatista, 06-28 Berilo, 07-05 Coral, 07-12 Amatista');
 // Cancelar recorre, y el turno que se queda sin fecha toma la siguiente que se programe.
 await cancelar('06-28');assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-05 Berilo, 07-12 Coral');assert.equal((await listar()).turnos[1].motivo,'Lluvia fuerte');
 await guardar('07-19');await guardar('07-26');assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-05 Berilo, 07-12 Coral, 07-19 Amatista, 07-26 Berilo');
 // Una reunión entre dos fechas toma el turno que tocaba; moverla o eliminarla vuelve a recorrer.
 await guardar('07-01');assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-01 Berilo, 07-05 Coral, 07-12 Amatista, 07-19 Berilo, 07-26 Coral');
 await guardar('08-02',{id:ids['07-01'],version:await version(ids['07-01'])});assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-05 Berilo, 07-12 Coral, 07-19 Amatista, 07-26 Berilo, 08-02 Coral');
 await q('select calendario_eliminar($1,$2)',[ids['08-02'],await version(ids['08-02'])]);assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-05 Berilo, 07-12 Coral, 07-19 Amatista, 07-26 Berilo');
 // Editar el nombre no mueve nada.
 await guardar('07-05',{id:ids['07-05'],nombre:'Especial',version:await version(ids['07-05'])});assert.equal((await listar()).turnos[2].unidad,'Berilo');

 // Intercambio: solo esas dos fechas; sobrevive a una cancelación y el orden general sigue igual.
 await cambiar('07-05','B','C','07-12');assert.equal(await fila(),'06-21 Amatista, 06-28 —, 07-05 Coral, 07-12 Berilo, 07-19 Amatista, 07-26 Berilo');
 await assert.rejects(cambiar('07-05','B','A','07-19'),codigo('40001'));await assert.rejects(cambiar('07-05','C','A','07-12'),codigo('40001'));await assert.rejects(cambiar('07-05','C','C','07-05'),codigo('22023'));
 await cancelar('06-21');assert.equal(await fila(),'06-21 —, 06-28 —, 07-05 Amatista, 07-12 Coral, 07-19 Berilo, 07-26 Amatista');
 await guardar('08-09');await guardar('08-16');assert.match(await fila(),/08-09 Berilo, 08-16 Coral$/);
 // Con una unidad sin fecha por venir, se intercambia con su turno en espera.
 await cambiar('08-16','C','A','07-26');assert.match(await fila(),/07-26 Coral, 08-09 Berilo, 08-16 Amatista$/);

 // Ordenar rehace lo que viene; una unidad nueva entra al final y una inactiva sale.
 await q('select turnos_ordenar($1)',[[U.C,U.A,U.B]]);assert.deepEqual((await listar()).orden.map(o=>o.nombre),['Coral','Amatista','Berilo']);assert.equal(await fila(),'06-21 —, 06-28 —, 07-05 Coral, 07-12 Amatista, 07-19 Berilo, 07-26 Coral, 08-09 Amatista, 08-16 Berilo');
 await assert.rejects(q('select turnos_ordenar($1)',[[U.C,U.A]]),codigo('40001'));await assert.rejects(q('select turnos_ordenar($1)',[[U.C,U.A,U.B,U.B]]),codigo('40001'));
 await dueno(()=>q("insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,'Diamante')",[un(4),ciclo]));assert.match(await fila(),/07-19 Berilo, 07-26 Diamante, 08-09 Coral/);
 await dueno(()=>q('update unidades set es_activa=false where id_unidad=$1',[U.A]));assert.match(await fila(),/07-05 Coral, 07-12 Berilo, 07-19 Diamante, 07-26 Coral/);assert.equal((await listar()).orden.length,3);

 // Al pasar la fecha el turno queda fijo, aunque después se ordene o se cancele esa reunión.
 await guardar('06-18');assert.match(await fila(),/^06-18 Coral, /);
 await dueno(()=>q("update privado.reuniones set fecha=$2,fecha_fin=$2 where id=$1",[ids['06-18'],f('06-16')]));
 const agenda=async()=>(await one('select turnos_agenda($1,$2) a',[f('06-01'),f('06-30')])).a;assert.equal((await agenda())[ids['06-18']],'Coral');assert.equal((await agenda())[ids['06-07']],undefined);assert.match(await fila(),/07-05 Berilo/);
 await q('select turnos_ordenar($1)',[[U.B,un(4),U.C]]);assert.equal((await agenda())[ids['06-18']],'Coral');assert.match(await fila(),/07-05 Berilo, 07-12 Diamante, 07-19 Coral/);
 await cancelar('06-18');assert.match(await fila(),/07-05 Berilo, 07-12 Diamante, 07-19 Coral/);
 // Intercambio con una unidad sin fecha: su turno espera y lo toma quien cedió.
 for(const md of ['07-12','07-19','07-26','08-09','08-16'])await cancelar(md);await cambiar('07-05','B','C',null);assert.match(await fila(),/07-05 Coral/);
 await guardar('08-23');await guardar('08-30');assert.match(await fila(),/07-05 Coral.*08-23 Diamante, 08-30 Berilo/);

 // Aviso de 7 días, solo a su unidad.
 const mio=async n=>{await entrar(n);return (await one('select mi_turno() m')).m;};
 assert.equal(await mio(12),null);await entrar(4);await guardar('06-24');assert.equal((await mio(12)).fecha,f('06-24'));assert.equal((await mio(12)).unidad,'Coral');assert.equal(await mio(11),null);assert.equal(await mio(4),null);
 await entrar(4);await guardar('06-25',{id:ids['06-24'],version:await version(ids['06-24'])});assert.equal(await mio(12),null);

 // Todos consultan; solo Directiva cambia, y el motivo es solo suyo.
 await entrar(10);const visto=await listar();assert.ok(visto.turnos.some(t=>t.cancelada));assert.ok(visto.turnos.every(t=>t.motivo===null&&!t.mia));await entrar(12);assert.ok((await listar()).turnos.every(t=>t.mia===(t.unidad==='Coral')));await entrar(10);
 await assert.rejects(q('select turnos_ordenar($1)',[[U.B,un(4),U.C]]),codigo('42501'));await assert.rejects(cambiar('06-24','C','B',null),codigo('42501'));await assert.rejects(q('select * from privado.turnos'),codigo('42501'));await assert.rejects(q('select privado.turnos_repartir(true)'),codigo('42501'));
 await entrar(null);await assert.rejects(q('select turnos_listar()'),codigo('42501'));await assert.rejects(q('select mi_turno()'),codigo('42501'));
 console.log('Turnos SQL OK: reparto, recorrido, intercambios, orden, unidades, pasado fijo, aviso y permisos.');
}finally{await db.close();}
