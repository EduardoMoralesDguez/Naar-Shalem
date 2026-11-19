import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
const db=await historical(34),one=async(q,a=[])=>(await db.query(q,a)).rows[0];
const director='d0000000-0000-4000-8000-000000000004',otro=crypto.randomUUID(),sinCuenta=crypto.randomUUID();
try{
 await db.query("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Otro','Perfil','conquistador'),($2,'Sin','Cuenta','directiva')",[otro,sinCuenta]);
 await db.query("update usuarios set foto_path=$1 where id_usuario=$2",[director+'/perfil.webp',director]);
 await db.query("insert into storage.objects(bucket_id,name) values('integrantes-fotos',$1),('integrantes-fotos',$2)",[director+'/perfil.webp',otro+'/foto.webp']);
 await db.exec('set role anon');
 const lista=(await one('select directiva_publicada() d')).d;assert.equal(lista.length,1);assert.equal(lista[0].id_usuario,director);assert.equal(lista[0].foto_path,director+'/perfil.webp');
 const fotos=(await db.query("select name from storage.objects where bucket_id='integrantes-fotos'")).rows;assert.deepEqual(fotos.map(f=>f.name),[director+'/perfil.webp']);
 await assert.rejects(one('select * from usuarios'),e=>e.code==='42501');
 const insert="insert into solicitudes_ingreso(nombre_tutor,nombre_menor,edad,telefono,correo,privacidad_aceptada,privacidad_version) values('Tutor Prueba','Ana Pérez',12,'2291234567','tutor@example.com',$1,$2)";
 await assert.rejects(db.query(insert,[false,'2026-11-15']),e=>e.code==='42501');
 await assert.rejects(db.query(insert,[true,'otra-version']),e=>e.code==='42501');
 await assert.rejects(db.query(insert,[null,null]),e=>e.code==='42501');
 await db.query(insert,[true,'2026-11-15']);
 await assert.rejects(one('select * from solicitudes_ingreso'),e=>e.code==='42501');
 await db.exec("reset role;select set_config('request.jwt.claim.sub','f0000000-0000-4000-8000-000000000004',false);set role authenticated");
 const solicitud=await one('select * from solicitudes_ingreso');assert.equal(solicitud.privacidad_aceptada,true);assert.equal(solicitud.privacidad_version,'2026-11-15');assert.ok(solicitud.privacidad_aceptada_en);
 await db.query("select admin_contacto_directiva($1,'Director','2291234567')",[director]);
 assert.equal((await one('select directiva_publicada() d')).d[0].telefono,'2291234567');
 await assert.rejects(one("select admin_contacto_directiva($1,'Director','2291234567')",[sinCuenta]),e=>e.code==='22023');
 await db.exec('reset role');await db.query("update usuarios set es_activo=false where id_usuario=$1",[director]);await db.exec('set role anon');
 assert.deepEqual((await one('select directiva_publicada() d')).d,[]);
 assert.equal((await db.query("select name from storage.objects where bucket_id='integrantes-fotos'")).rows.length,0);
 await assert.rejects(one("select admin_contacto_directiva($1,'Director','2291234567')",[director]),e=>e.code==='42501');
 console.log('Directiva/privacidad OK: cuentas vinculadas, fotos de perfil limitadas al directorio, baja automática, contacto y consentimiento obligatorio.');
}finally{await db.close();}
