import './lib/reloj.mjs'; // 17 de junio: hay reuniones pasadas y futuras en el mismo ciclo.
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f'),A=randomUUID(),B=randomUUID();
const anio=(await one("select extract(year from now() at time zone 'America/Mexico_City')::int a")).a,f=md=>anio+'-'+md,codigo=c=>e=>e.code===c;
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const dueno=async fn=>{await db.exec('RESET ROLE');const r=await fn();await entrar(4);return r;};
const listar=async()=>(await one('select retos_listar() r')).r,reto=async id=>(await listar()).retos.find(r=>r.id===id);
const base={nombre:'Versículos',desde:f('06-01'),hasta:f('06-30'),tipo:'unidad',fuente:'manual',medida:'versículos',meta:5,premio_puntos:50,premio_texto:null};
const guardar=(id,version,d={})=>q('select reto_guardar($1,$2,$3)',[id,version,JSON.stringify({...base,...d})]);
const anotar=(id,avances,{fecha='06-10',op=randomUUID()}={})=>q('select reto_anotar($1,$2,$3,$4)',[op,id,f(fecha),JSON.stringify(Object.fromEntries(Object.entries(avances).map(([n,c])=>[uid(n),c])))]);
const terminar=async(id,reunion=null,ganadores=null)=>{const r=await reto(id);return q('select reto_terminar($1,$2,$3,$4)',[id,r.version,ganadores||r.ganadores,reunion]);};
const barras=async id=>(await reto(id)).barras.map(b=>`${b.nombre} ${b.valor}/${b.meta}${b.mia?'*':''}`).join(', ');
const panel=async id=>(await one("select competencia_panel($1) p",[id])).p;
const puntos=async()=>dueno(async()=>(await q("select coalesce(id_usuario::text,unidad) quien,puntos,motivo from privado.competencia_extras order by 1")).rows.map(r=>`${r.quien.replace(/^d0.*?-0+(\d+)$/,'$1')} ${r.puntos} ${r.motivo}`).join(', '));
const ciclo=(await one('select id_ciclo c from ciclos where es_activo')).c;
const op=(accion,d)=>q('select competencia_guardar($1,$2,$3)',[randomUUID(),accion,JSON.stringify({id_ciclo:ciclo,...d})]);
const capturar=async(id,extras=null)=>{const c=(await panel(id)).captura;return op('captura',{reunion:id,version:c.version,version_reunion:c.version_reunion,version_config:c.version_config,integrantes:c.integrantes.map(u=>({id_usuario:u.id_usuario,cumplidos:[]})),extras:extras??c.extras});};
try{
 await db.exec(sql('migrations/054_retos.sql'));
 await q("update usuarios set es_activo=false where rol<>'directiva'");
 for(const [id,n] of [[A,'Amatista'],[B,'Berilo']])await q('insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)',[id,ciclo,n]);
 for(const [n,u,rol] of [[10,A,'conquistador'],[11,A,'capitan'],[12,A,'consejero'],[20,B,'conquistador'],[21,B,'consejero'],[30,null,'conquistador']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,$3)",[uid(n),ciclo,f('01-01')]);await q('insert into privado.inscripcion_tramos(id_usuario,id_ciclo,desde) values($1,$2,$3)',[uid(n),ciclo,f('01-01')]);await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4 where id_usuario=$1',[uid(n),rol,ciclo,u]);await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 await entrar(4);await op('periodo',{nombre:'Junio',desde:f('06-01'),hasta:f('06-30')});
 const R=[randomUUID(),randomUUID()];for(const [i,d] of ['06-07','06-14'].entries())await q("select calendario_guardar($1,null,$2,'10:00','General',false,'regular',$2,null,null)",[R[i],f(d)]);

 // Alta: reintento sin duplicar, nombre único y datos válidos.
 const v=randomUUID();await guardar(v,null);await guardar(v,null);assert.equal((await listar()).retos.length,1);
 await assert.rejects(guardar(randomUUID(),null,{nombre:' versículos '}),codigo('22023'));
 for(const d of [{nombre:' '},{hasta:f('05-01')},{desde:`${anio-1}-12-01`},{tipo:'otro'},{meta:0},{medida:''},{premio_puntos:0},{premio_texto:'Parche'}])await assert.rejects(guardar(randomUUID(),null,{nombre:'Otro',...d}),codigo('22023'),JSON.stringify(d));
 // La meta es por integrante; el consejero no cuenta.
 assert.equal(await barras(v),'Amatista 0/10, Berilo 0/5');

 // Avance: cada consejero en su unidad; un reintento no suma dos veces.
 const o=randomUUID();await entrar(12);await anotar(v,{10:7},{op:o});await anotar(v,{10:7},{op:o});await anotar(v,{11:3});assert.equal(await barras(v),'Amatista 10/10*, Berilo 0/5');
 await assert.rejects(anotar(v,{20:1}),codigo('42501'));await assert.rejects(anotar(v,{12:1}),codigo('42501'));
 for(const [d,c] of [['06-18','22023'],['05-31','22023']])await assert.rejects(anotar(v,{10:1},{fecha:d}),codigo(c));
 for(const a of [{},{10:0},{10:-2},{10:'x'}])await assert.rejects(anotar(v,a),codigo('22023'));
 await entrar(21);await anotar(v,{20:2});await assert.rejects(anotar(v,{20:2},{op:o}),codigo('22023'));
 // Cada quien ve lo suyo: barras para todos, personas solo para quien corresponde.
 let r=await reto(v);assert.deepEqual(r.integrantes.map(i=>i.id_usuario),[uid(20)]);assert.equal(r.ganadores,null);assert.equal(r.puede_anotar,true);
 await entrar(10);r=await reto(v);assert.equal(r.integrantes,null);assert.equal(r.mio,7);assert.equal(r.puede_anotar,false);assert.equal(r.barras.length,2);assert.deepEqual((await listar()).reuniones,[]);
 for(const n of [10,11]){await entrar(n);await assert.rejects(anotar(v,{10:1}),codigo('42501'));await assert.rejects(q('select reto_movimientos($1)',[v]),codigo('42501'));await assert.rejects(guardar(randomUUID(),null,{nombre:'X'}),codigo('42501'));}
 await entrar(null);await assert.rejects(listar(),codigo('42501'));await entrar(10);await assert.rejects(q('select * from privado.retos'),codigo('42501'));
 // Corregir: se quita y queda registro de quién; un consejero no toca otra unidad.
 await entrar(21);let m=(await one('select reto_movimientos($1) m',[v])).m;assert.deepEqual(m.map(x=>[x.nombre,x.cantidad,x.autor]),[['Persona 20',2,'Persona 21']]);
 await entrar(12);await assert.rejects(q('select reto_quitar_avance($1)',[m[0].id]),codigo('42501'));await entrar(21);await q('select reto_quitar_avance($1)',[m[0].id]);assert.equal(await barras(v),'Amatista 10/10, Berilo 0/5*');
 await anotar(v,{20:4});await entrar(4);
 // Editar respeta lo ya anotado.
 await assert.rejects(guardar(v,1,{desde:f('06-15')}),codigo('22023'));await assert.rejects(guardar(v,1,{fuente:'asistencia'}),codigo('22023'));await guardar(v,1,{meta:4});await assert.rejects(guardar(v,1),codigo('40001'));assert.equal(await barras(v),'Amatista 10/8, Berilo 4/4');await guardar(v,2);

 // Terminar: sin reunión con puntos no hay a dónde sumar; si el avance cambió, no se entrega.
 assert.deepEqual((await listar()).reuniones,[]);await assert.rejects(terminar(v),codigo('22023'));await capturar(R[0]);assert.deepEqual((await listar()).reuniones.map(x=>x.id),[R[0]]);
 await assert.rejects(terminar(v,R[1]),codigo('22023'));await assert.rejects(terminar(v,R[0],[A,B]),codigo('40001'));
 for(const n of [12,10]){await entrar(n);await assert.rejects(q('select reto_terminar($1,3,$2,$3)',[v,[A],R[0]]),codigo('42501'));}await entrar(4);
 const antes=(await panel(R[0])).captura.version;await terminar(v,R[0]);assert.equal(await puntos(),'Amatista 50 Reto: Versículos');assert.equal((await panel(R[0])).captura.version,antes+1);
 // Guardar después la reunión conserva el premio. El resultado ya no cambia.
 await capturar(R[0]);assert.equal(await puntos(),'Amatista 50 Reto: Versículos');await assert.rejects(anotar(v,{20:1}),codigo('22023'));await assert.rejects(guardar(v,4),codigo('22023'));await assert.rejects(q('select reto_eliminar($1,4)',[v]),codigo('40001'));
 await dueno(()=>q('update usuarios set es_activo=false where id_usuario=$1',[uid(11)]));assert.equal(await barras(v),'Amatista 10/10, Berilo 4/5');await dueno(()=>q('update usuarios set es_activo=true where id_usuario=$1',[uid(11)]));
 // Reabrir retira los puntos, pero no si ya se cambiaron a mano o el periodo cerró.
 await q('select reto_reabrir($1,4)',[v]);assert.equal(await puntos(),'');await entrar(21);await anotar(v,{20:1});await entrar(4);await terminar(v,R[0]);assert.equal(await puntos(),'Amatista 50 Reto: Versículos, Berilo 50 Reto: Versículos');
 const ex=(await panel(R[0])).captura.extras;await capturar(R[0],ex.map(e=>({...e,puntos:20})));await assert.rejects(q('select reto_reabrir($1,$2)',[v,(await reto(v)).version]),codigo('22023'));await capturar(R[0],ex);

 // Por integrante con asistencias: solo cuentan las reuniones cerradas.
 const s=randomUUID();await guardar(s,null,{nombre:'Asistencia',tipo:'integrante',fuente:'asistencia',medida:'',meta:1});assert.equal((await reto(s)).medida,'asistencias');assert.equal((await reto(s)).barras,null);await assert.rejects(anotar(s,{10:1}),codigo('22023'));
 await dueno(async()=>{await q("insert into asistencias(id_usuario,id_reunion,fecha,estado,id_ciclo) select x::uuid,$1,$2,'asistencia',$4 from unnest($3::text[]) x",[R[1],f('06-14'),[uid(10),uid(30)],ciclo]);});
 assert.deepEqual((await reto(s)).ganadores,[]);await dueno(()=>q("update privado.reuniones set estado='cerrada' where id=$1",[R[1]]));assert.deepEqual((await reto(s)).ganadores,[uid(10),uid(30)]);
 await entrar(30);assert.equal((await reto(s)).mio,1);await entrar(4);await terminar(s,R[0]);assert.match(await puntos(),/10 50 Reto: Asistencia, 30 50 Reto: Asistencia/);
 // Premio escrito: no toca los puntos ni pide reunión.
 const p=randomUUID(),previos=await puntos();await guardar(p,null,{nombre:'Parche',premio_puntos:null,premio_texto:'Parche especial',meta:1});await anotar(p,{20:1});await terminar(p);assert.equal(await puntos(),previos);assert.equal((await reto(p)).terminado,true);await q('select reto_reabrir($1,2)',[p]);
 await assert.rejects(q('select reto_terminar($1,3,$2)',[p,[]]),codigo('40001'));
 // Todavía no empieza; eliminar lo quita de la lista y libera el nombre.
 const z=randomUUID();await guardar(z,null,{nombre:'Julio',desde:f('07-01'),hasta:f('07-31')});await assert.rejects(terminar(z),codigo('22023'));assert.equal((await reto(z)).puede_anotar,false);await q('select reto_eliminar($1,1)',[z]);assert.equal(await reto(z),undefined);await guardar(randomUUID(),null,{nombre:'Julio'});
 // Con el periodo cerrado los puntos ya no se mueven.
 const mes=(await panel(null)).periodos[0].id;await op('finalizar',{periodo:mes,revision:(await one('select periodo_previsualizar($1) p',[mes])).p.revision});assert.deepEqual((await listar()).reuniones,[]);await assert.rejects(q('select reto_reabrir($1,$2)',[v,(await reto(v)).version]),codigo('22023'));
 console.log('Retos SQL OK: meta por unidad, avances, correcciones, premio en puntos, reapertura, asistencias, privacidad y permisos.');
}finally{await db.close();}
