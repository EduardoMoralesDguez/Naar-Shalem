import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(),q=(s,a=[])=>db.query(s,a),n=async(t)=>(await q(`select count(*)::int n from ${t}`)).rows[0].n;
let serie=0;
// Envía como la página: rol anon y cabeceras de la petición.
async function enviar(cabeceras,extra={}){
 const d={menor:'Menor '+(++serie),correo:`p${serie}@example.com`,mensaje:'Hola',version:'2026-11-18',...extra};
 await db.exec('RESET ROLE');await q("select set_config('request.headers',$1,false)",[cabeceras?JSON.stringify(cabeceras):'']);await db.exec('SET ROLE anon');
 try{await q("insert into solicitudes_ingreso(nombre_tutor,nombre_menor,fecha_nacimiento,telefono,correo,mensaje,privacidad_aceptada,privacidad_version) values('Tutor Prueba',$1,'2014-05-05','2281234567',$2,$3,true,$4)",[d.menor,d.correo,d.mensaje,d.version]);return 'ok';}
 catch(e){return e.code;}finally{await db.exec('RESET ROLE');}
}
const cf=ip=>({'cf-connecting-ip':ip});
const limpiar=async()=>{await q('delete from privado.solicitudes_envios where true');await q('delete from solicitudes_ingreso where true');};
try{
 await db.exec(sql('migrations/040_limite_solicitudes.sql'));await limpiar();
 // Tres por hora y por conexión; otra conexión sigue libre.
 for(let i=0;i<3;i++)assert.equal(await enviar(cf('203.0.113.5')),'ok');
 assert.equal(await enviar(cf('203.0.113.5')),'PT429');assert.equal(await enviar(cf('203.0.113.6')),'ok');
 // Cambiar x-forwarded-for no evita el límite.
 assert.equal(await enviar({...cf('203.0.113.5'),'x-forwarded-for':'198.51.100.1'}),'PT429');
 assert.equal(await n('solicitudes_ingreso'),4);
 // La dirección no se guarda en ninguna parte.
 assert.equal((await q("select count(*)::int n from privado.solicitudes_envios where clave like '%203.0%' or clave is null")).rows[0].n,0);
 // IPv6: la misma red cuenta junta.
 await limpiar();for(let i=1;i<=3;i++)assert.equal(await enviar(cf('2001:db8:1:2::'+i)),'ok');
 assert.equal(await enviar(cf('2001:db8:1:2::99')),'PT429');assert.equal(await enviar(cf('2001:db8:1:3::1')),'ok');
 // Repetir lo mismo no duplica ni consume; corregir un dato sí llega.
 await limpiar();const igual={menor:'Ana Pérez',correo:'ana@example.com'};
 assert.equal(await enviar(cf('203.0.113.7'),igual),'ok');for(let i=0;i<5;i++)assert.equal(await enviar(cf('203.0.113.7'),{...igual,correo:'ANA@example.com'}),'ok');
 assert.equal(await n('solicitudes_ingreso'),1);assert.equal(await n('privado.solicitudes_envios'),1);
 assert.equal(await enviar(cf('203.0.113.7'),{...igual,mensaje:'Cambió mi teléfono'}),'ok');assert.equal(await n('solicitudes_ingreso'),2);
 // Una solicitud inválida se rechaza por RLS y no consume el límite.
 assert.equal(await enviar(cf('203.0.113.7'),{version:'vieja'}),'42501');assert.equal(await n('privado.solicitudes_envios'),2);
 // Diez al día, contadas con una hora de diferencia (sin cruzar la medianoche).
 await limpiar();const clave=async()=>(await q('select clave from privado.solicitudes_envios limit 1')).rows[0].clave;
 assert.equal(await enviar(cf('203.0.113.8')),'ok');const k=await clave();
 await q("delete from privado.solicitudes_envios where true");await q("insert into privado.solicitudes_envios(clave,creado_en) select $1,date_trunc('day',now() at time zone 'America/Mexico_City') at time zone 'America/Mexico_City' from generate_series(1,9)",[k]);
 const primera=await enviar(cf('203.0.113.8'));
 if(primera==='ok')assert.equal(await enviar(cf('203.0.113.8')),'PT429');else assert.equal(primera,'PT429'); // Entre 0:00 y 1:00 ya aplica el límite por hora.
 // Tope general desde muchas conexiones, también sin dirección válida.
 await limpiar();for(let i=1;i<=30;i++)assert.equal(await enviar(i%2?cf('198.51.100.'+i):{'cf-connecting-ip':'no-es-ip'}),'ok');
 assert.equal(await enviar(cf('192.0.2.1')),'PT429');
 // Al día siguiente se borran la sal y los registros anteriores.
 await q("update privado.solicitudes_envios set creado_en=creado_en-interval '1 day' where true");await q('update privado.solicitudes_sal set dia=dia-1 where true');
 const vieja=(await q('select sal from privado.solicitudes_sal')).rows[0].sal;assert.equal(await enviar(cf('192.0.2.1')),'ok');
 assert.equal(await n('privado.solicitudes_envios'),1);assert.equal(await n('privado.solicitudes_sal'),1);assert.notEqual((await q('select sal from privado.solicitudes_sal')).rows[0].sal,vieja);
 // Nadie lee los registros y el SQL Editor no se limita.
 for(const rol of ['anon','authenticated']){await db.exec('SET ROLE '+rol);await assert.rejects(q('select * from privado.solicitudes_envios'),e=>e.code==='42501');await db.exec('RESET ROLE');}
 await limpiar();for(let i=0;i<5;i++)assert.equal(await enviar(null),'ok');
 console.log('Límite de solicitudes SQL OK: por conexión, IPv6, total, repetidas, privacidad y limpieza diaria.');
}finally{await db.close();}
