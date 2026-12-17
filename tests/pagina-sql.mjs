import {readdirSync} from 'node:fs';
import assert from 'node:assert/strict';
import {randomUUID as id} from 'node:crypto';
import {readFileSync} from 'node:fs';
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0],J=JSON.stringify;
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f'),codigo=(c,t)=>e=>e.code===c&&(!t||t.test(e.message));
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n?'authenticated':'anon'));};
const dueno=async fn=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub','',false)");return fn();};
const persona=async n=>dueno(()=>one('select rol,es_activo activo,version_perfil v,id_unidad unidad from usuarios where id_usuario=$1',[uid(n)]));
const rpc=async(n,f,...a)=>{await entrar(n);return (await one(`select ${f}(${a.map((_,i)=>'$'+(i+1)).join()}) r`,a)).r;};
const textos=async g=>(await rpc(4,'pagina_historial',g??null)).hechos.map(h=>h.texto);
const ciclo=(await one('select id_ciclo c from ciclos where es_activo')).c,unidad=id();
try{
 await db.exec(sql('migrations/057_pagina.sql'));
 await q("insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,'Diamante')",[unidad,ciclo]);
 for(const [n,nombre] of [[5,'Ana'],[6,'Laura'],[7,'Luis']]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,$2,'Prueba','conquistador')",[uid(n),nombre]);await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo]);
  await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@club.test`]);await q('insert into privado.cuentas_miembros(id_usuario,auth_id) values($1,$2)',[uid(n),aid(n)]);}
 await q("update usuarios set rol='consejero',id_ciclo=$2,id_unidad=$3 where id_usuario=$1",[uid(6),ciclo,unidad]);

 // Sin administrador todo sigue como antes y nadie puede darse el permiso desde la página.
 assert.deepEqual(await rpc(4,'pagina_permiso'),{administrador:false,cargos:true});assert.deepEqual(await rpc(6,'pagina_permiso'),{administrador:false,cargos:false});
 await assert.rejects(rpc(4,'pagina_directiva'),codigo('42501'));await assert.rejects(rpc(4,'pagina_respaldo',uid(4)),codigo('42501'));
 for(const t of ['administradores','cuentas_bloqueadas','pagina_bitacora']){await entrar(4);await assert.rejects(q('select * from privado.'+t),codigo('42501'));}
 let u=await persona(5);await entrar(4);await q("select admin_guardar_integrante($1,$2,'Ana','Prueba','directiva',null,null,null)",[uid(5),u.v]);assert.equal((await persona(5)).rol,'directiva');

 // El archivo de Supabase nombra al principal por correo; si no coincide no cambia nada.
 await q('update auth.users set email=$2 where id=$1',[aid(4),'jefe@club.test']);
 const archivo=readFileSync(new URL('../database/admin/nombrar_administrador.sql',import.meta.url),'utf8');
 await assert.rejects(dueno(()=>db.exec(archivo)),/No se cambió nada/);await db.exec('ROLLBACK');
 await dueno(()=>db.exec(archivo.replace('ESCRIBE_AQUI_EL_CORREO',' JEFE@club.test')));await dueno(()=>db.exec(archivo.replace('ESCRIBE_AQUI_EL_CORREO','jefe@club.test')));
 assert.deepEqual(await rpc(4,'pagina_permiso'),{administrador:true,cargos:true});assert.deepEqual(await rpc(5,'pagina_permiso'),{administrador:false,cargos:false});
 for(const f of ['pagina_directiva','pagina_cuentas','pagina_estado','pagina_historial'])for(const n of [5,6])await assert.rejects(rpc(n,f),codigo('42501'));
 await entrar(null);await assert.rejects(q('select pagina_permiso()'),codigo('42501'));

 // Otro directivo ya no nombra, quita ni desactiva directivos por ninguna puerta, pero sí asigna consejeros.
 u=await persona(6);await entrar(5);
 await assert.rejects(q("select admin_guardar_integrante($1,$2,'Laura','Prueba','directiva',null,null,null)",[uid(6),u.v]),codigo('42501',/administrador/));
 await assert.rejects(q("select admin_guardar_integrante($1,null,'Nuevo','Jefe','directiva',null,null,null)",[id()]),codigo('42501',/administrador/));
 await assert.rejects(q("select organizacion_guardar('asignar',$1)",[J({id_ciclo:ciclo,id:uid(6),version:u.v,rol:'directiva',unidad:'',clase:''})]),codigo('42501',/administrador/));
 await assert.rejects(q('select pagina_nombrar($1,$2)',[uid(6),u.v]),codigo('42501'));
 u=await persona(7);await entrar(5);await q("select admin_guardar_integrante($1,$2,'Luis','Prueba','consejero',null,null,null)",[uid(7),u.v]);assert.equal((await persona(7)).rol,'consejero');
 u=await persona(4);await entrar(5);await assert.rejects(q('select admin_estado_integrante($1,$2,false)',[uid(4),u.v]),codigo('22023',/administrador/));
 await assert.rejects(rpc(5,'pagina_bloquear',uid(4),true),codigo('42501'));

 // Nombrar y quitar.
 let d=await rpc(4,'pagina_directiva');assert.equal(d.principal,true);assert.equal(d.yo,uid(4));assert.deepEqual(d.directiva.map(x=>x.id_usuario),[uid(4),uid(5)]);const laura=d.candidatos.find(x=>x.id_usuario===uid(6));assert.deepEqual([laura.rol,laura.unidad],['consejero','Diamante']);
 await assert.rejects(rpc(4,'pagina_nombrar',uid(6),laura.version+1),codigo('40001'));await rpc(4,'pagina_nombrar',uid(6),laura.version);u=await persona(6);assert.equal(u.rol,'directiva');assert.equal(u.unidad,null);
 assert.equal((await dueno(()=>one('select rol from privado.inscripciones where id_usuario=$1 and id_ciclo=$2',[uid(6),ciclo]))).rol,'directiva');
 await assert.rejects(rpc(4,'pagina_quitar_cargo',uid(6),u.v,'directiva'),codigo('22023'));await rpc(4,'pagina_quitar_cargo',uid(6),u.v,'consejero');assert.equal((await persona(6)).rol,'consejero');
 u=await persona(4);await assert.rejects(rpc(4,'pagina_quitar_cargo',uid(4),u.v,'consejero'),codigo('22023',/administrador/));

 // Respaldo: misma sección, sin poder sobre el principal.
 await assert.rejects(rpc(4,'pagina_respaldo',uid(6)),codigo('22023'));await assert.rejects(rpc(4,'pagina_respaldo',uid(4)),codigo('22023'));await rpc(4,'pagina_respaldo',uid(5));await rpc(4,'pagina_respaldo',uid(5));
 assert.equal((await rpc(5,'pagina_permiso')).administrador,true);assert.equal((await rpc(5,'pagina_directiva')).principal,false);
 await assert.rejects(rpc(5,'pagina_respaldo',null),codigo('42501'));u=await persona(4);await assert.rejects(rpc(5,'pagina_quitar_cargo',uid(4),u.v,'consejero'),codigo('22023'));
 await assert.rejects(rpc(5,'pagina_bloquear',uid(4),true),codigo('22023'));await assert.rejects(rpc(5,'pagina_cerrar_sesiones',uid(4)),codigo('42501'));
 u=await persona(5);await assert.rejects(rpc(4,'pagina_quitar_cargo',uid(5),u.v,'consejero'),codigo('22023'));await rpc(4,'pagina_respaldo',null);await assert.rejects(rpc(5,'pagina_cuentas'),codigo('42501'));

 // Sesiones y bloqueo: se corta al instante aunque el celular conserve su llave, y se recupera igual.
 await dueno(()=>q('insert into auth.sessions(user_id) values($1),($1),($2)',[aid(6),aid(7)]));await dueno(()=>q("insert into privado.avisos_dispositivos(id_usuario,direccion,p256dh,auth) values($1,'https://fcm.googleapis.com/x','a','b')",[uid(6)]).catch(()=>{}));
 let c=await rpc(4,'pagina_cuentas');const fila=n=>c.find(x=>x.id_usuario===uid(n));assert.equal(fila(6).dispositivos,2);assert.ok(fila(6).entro);assert.equal(fila(5).entro,null);assert.equal(fila(4).protegida,true);
 await rpc(4,'pagina_cerrar_sesiones',uid(6));c=await rpc(4,'pagina_cuentas');assert.equal(fila(6).dispositivos,0);assert.equal(fila(7).dispositivos,1);
 await rpc(4,'pagina_bloquear',uid(7),true);await rpc(4,'pagina_bloquear',uid(7),true);c=await rpc(4,'pagina_cuentas');assert.equal(fila(7).bloqueada,true);assert.equal(fila(7).dispositivos,0);
 await entrar(7);assert.equal((await q('select * from mi_perfil()')).rows.length,0);assert.equal((await q('select * from usuarios')).rows.length,0);await assert.rejects(q('select pagina_permiso()'),codigo('42501'));
 await assert.rejects(dueno(()=>q('insert into privado.cuentas_miembros(id_usuario,auth_id) values($1,$2)',[uid(7),aid(7)])),codigo('22023'));assert.equal((await persona(7)).activo,true);
 await rpc(4,'pagina_bloquear',uid(7),false);await entrar(7);assert.equal((await q('select * from mi_perfil()')).rows.length,1);

 // Un directivo bloqueado tampoco entra por su cargo.
 await rpc(4,'pagina_bloquear',uid(5),true);await entrar(5);assert.equal((await q('select * from mi_perfil()')).rows.length,0);await assert.rejects(q('select admin_hoja_salud()'));await rpc(4,'pagina_bloquear',uid(5),false);

 // Año cerrado: solo el administrador lo reabre.
 await dueno(()=>q("insert into privado.competencia_finales(id_ciclo,desde,hasta,detalle) values($1,now(),now(),'[]')",[ciclo]));
 const op=(a)=>q('select competencia_guardar($1,$2,$3)',[id(),a,J({id_ciclo:ciclo})]);
 await entrar(5);await assert.rejects(op('reabrir_ciclo'),codigo('42501',/administrador/));await entrar(4);await op('reabrir_ciclo');

 // Salud: queda quién y de quién, nunca el contenido.
 const ficha=J({seguro:'IMSS',tipo_sangre:'O+',alergias:'Nueces secretas',alergia_medicamentos:'',padecimientos:'',medicamentos:'',historial:[],historial_otro:null});await rpc(5,'admin_salud',uid(6),(await rpc(5,'perfil_personales',uid(6))).version_salud,ficha);
 const h=await rpc(4,'pagina_historial',null);assert.ok(h.hechos.some(x=>x.texto==='Cambió la ficha de salud de Laura Prueba'&&x.autor==='Ana Prueba'));assert.doesNotMatch(J(h),/Nueces|O\+/);assert.doesNotMatch(J((await dueno(()=>q('select * from privado.pagina_bitacora'))).rows),/Nueces/);
 assert.deepEqual((await textos('cargos')).slice(0,4),['Quitó de respaldo a Ana Prueba','Eligió de respaldo a Ana Prueba','Quitó el cargo de Directiva a Laura Prueba','Nombró directivo a Laura Prueba']);
 assert.deepEqual((await textos('cuentas')).filter(t=>/Luis/.test(t)),['Desbloqueó la cuenta de Luis Prueba','Bloqueó la cuenta de Luis Prueba']);assert.deepEqual(await textos('anios'),['Reabrió el año '+new Date().getFullYear()]);
 // Páginas de 50 sin repetir.
 await dueno(()=>q("insert into privado.pagina_bitacora(autor,accion,afectado,creado_en) select $1,'sesiones',$2,now()-n*interval '1 minute' from generate_series(1,70) n",[uid(4),uid(6)]));
 const p1=await rpc(4,'pagina_historial','cuentas');assert.equal(p1.hechos.length,50);assert.equal(p1.mas,true);await entrar(4);const p2=(await one('select pagina_historial($1,$2) r',['cuentas',p1.hechos.at(-1).fecha])).r;assert.ok(p2.hechos.every(x=>x.fecha<p1.hechos.at(-1).fecha));assert.equal(p2.mas,false);
 // Dinero: con importe y a quién; alergias y motivos no aparecen.
 const pago=id();await dueno(()=>q("insert into privado.tesoreria_pagos(id,id_ciclo,id_usuario,fecha,forma,anotado_por) values($1,$2,$3,current_date,'efectivo',$4)",[pago,ciclo,uid(6),uid(5)]));await rpc(4,'tesoreria_pago_anular',pago);assert.deepEqual(await textos('dinero'),['Anuló un pago de $0.00 de Laura Prueba']);

 // Estado: cuenta vueltas, envíos y espacio.
 let e=await rpc(4,'pagina_estado');assert.equal(e.version,readdirSync(new URL('../database/migrations/',import.meta.url)).filter(f=>f.endsWith('.sql')).sort().at(-1).slice(0,-4));assert.equal(e.avisos.al_dia,false);assert.ok(e.espacio.datos>0);assert.equal(e.espacio.fotos,0);
 await dueno(()=>q("insert into privado.invitaciones_cuenta(id_usuario,correo,estado) values($1,'x@club.test','Aprobada')",[uid(6)]));assert.equal((await rpc(4,'pagina_estado')).correos.pendientes[0].nombre,'Laura Prueba');assert.equal((await textos('cuentas'))[0],'Invitó a Laura Prueba');
 await dueno(async()=>{await q('insert into privado.avisos_servidor(llave) select gen_random_uuid() where not exists(select 1 from privado.avisos_servidor)').catch(()=>{});const k=(await one('select llave l from privado.avisos_servidor')).l;await db.exec('SET ROLE service_role');await q('select avisos_tomar($1)',[k]);});assert.equal((await rpc(4,'pagina_estado')).avisos.al_dia,true);
 await entrar(4);await assert.rejects(q('select avisos_tomar($1)',[id()]),codigo('42501'));
 console.log('Página: permiso, cargos, cuentas, estado e historial correctos.');
}finally{await db.close();}
