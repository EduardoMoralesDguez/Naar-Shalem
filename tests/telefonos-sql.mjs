import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical(48),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const directiva=async()=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(4)]);await db.exec('SET ROLE authenticated');};
const falla=p=>assert.rejects(p,e=>e.code==='22023'&&/10 dígitos/.test(e.message));
const base={correo_personal:'',fecha_nacimiento:'2014-05-05',nombre_tutor:'Tutor',telefono_personal:'',telefono_tutor:''};
const personales=(n,d)=>q('select admin_personales($1,$2)',[uid(n),JSON.stringify({...base,...d})]);
const ver=async n=>(await one('select perfil_personales($1) p',[uid(n)])).p;
const solicitud=async(telefono,personal=null,correo='a@example.com')=>{const id=crypto.randomUUID();await q("insert into solicitudes_ingreso(id,nombre_tutor,nombre_menor,telefono,correo,fecha_nacimiento,telefono_personal) values($1,'Tutor','Menor Prueba',$2,$3,'2014-05-05',$4)",[id,telefono,correo,personal]);return id;};
try{
 // Datos anteriores a la regla.
 for(const n of [30,31,32])await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
 const guardar=(n,cel,tutor)=>q('insert into privado.usuarios_contacto(id_usuario,celular,celular_tutor) values($1,$2,$3) on conflict(id_usuario) do update set celular=excluded.celular,celular_tutor=excluded.celular_tutor',[uid(n),cel,tutor]);
 await guardar(30,'+52 921 555 0111','+1 305 555 0199');const viejaNueva=await solicitud('555 0144'),viejaLigar=await solicitud('555 0145',null,'b@example.com');
 for(let i=0;i<2;i++)await db.exec(sql('migrations/049_telefonos_mexico.sql'));
 assert.deepEqual(await one('select celular,celular_tutor from privado.usuarios_contacto where id_usuario=$1',[uid(30)]),{celular:'+52 921 555 0111',celular_tutor:'+1 305 555 0199'});

 for(const [t,r] of [['9215550111','921 555 01 11'],['+52 921 555 0111','921 555 01 11'],['+5219215550111','921 555 01 11'],['(921) 555-0111','921 555 01 11'],['5255501112','525 550 11 12'],['921555011',null],['92155501112',null],['+1 305 555 0199',null],['',null],[null,null]])assert.equal((await one('select privado.telefono_mexico($1) t',[t])).t,r,String(t));

 // Al guardar se limpia lo bueno, se conserva lo anterior sin cambios y se rechaza lo nuevo que no cumple.
 await directiva();
 await personales(30,{telefono_personal:'+52 921 555 0111',telefono_tutor:'+1 305 555 0199'});let p=await ver(30);assert.equal(p.telefono_personal,'921 555 01 11');assert.equal(p.telefono_tutor,'+1 305 555 0199');
 await falla(personales(30,{telefono_personal:'921 555 011',telefono_tutor:'+1 305 555 0199'}));await falla(personales(30,{telefono_tutor:'+1 305 555 0198'}));
 assert.equal((await ver(30)).telefono_personal,'921 555 01 11');
 await personales(30,{});assert.equal((await ver(30)).telefono_personal,null);
 const ficha={tipo_sangre:null,alergias:'',padecimientos:'',medicamentos:'',contacto_emergencia:'Rosa',emergencia_parentesco:null,emergencia_telefono:'9215550122'};
 const salud=(v,d)=>q('select admin_salud($1,$2,$3)',[uid(31),v,JSON.stringify({...ficha,...d})]);
 await salud(0,{});assert.equal((await ver(31)).emergencia_telefono,'921 555 01 22');await falla(salud(1,{emergencia_telefono:'5550122'}));assert.equal((await ver(31)).version_salud,1);

 // Una solicitud anterior se acepta o se liga; el perfil conserva el número recibido.
 const nuevo=(await one('select admin_aceptar_solicitud($1,$2,$3,$4) id',[viejaNueva,'Menor','Prueba',JSON.stringify({...base,correo_personal:'a@example.com',telefono_tutor:'555 0144',mensaje:''})])).id;
 assert.equal((await one('select perfil_personales($1) p',[nuevo])).p.telefono_tutor,'555 0144');
 const anterior=await ver(32)||{},datos=Object.fromEntries(Object.keys(base).map(k=>[k,anterior[k]??'']));
 await q('select admin_ligar_solicitud($1,$2,$3)',[viejaLigar,uid(32),JSON.stringify({...datos,telefono_tutor:'555 0145',anterior:datos})]);assert.equal((await ver(32)).telefono_tutor,'555 0145');

 // Contacto publicado de Directiva.
 const firma=(await one("select pg_get_function_identity_arguments(oid) a from pg_proc where proname='admin_publicar_directivo' limit 1")).a;
 const n=firma.split(',').length,publicar=t=>q(`select admin_publicar_directivo(${['$1','$2','$3',...Array(n-3).fill(null).map((_,i)=>firma.split(',')[i+3].includes('boolean')?'true':'null')].join(',')})`,[uid(4),'Directora',t]);
 await publicar('+52 9215550101');assert.equal((await one('select admin_directiva_publica() p')).p[0].telefono,'921 555 01 01');await falla(publicar('5550101'));await publicar('');

 // La página pública escribe como anónimo y no puede usar las funciones internas.
 await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub','',false)");await db.exec('SET ROLE anon');
 const publica=(t,x='')=>q("insert into solicitudes_ingreso(nombre_tutor,nombre_menor,fecha_nacimiento,telefono,telefono_personal,correo,mensaje,privacidad_aceptada,privacidad_version) values('Tutor','Menor','2014-05-05',$1,$2,'c@example.com','',true,'2026-11-18')",[t,x]);
 await falla(publica('5550101'));await falla(publica('921 555 01 01','123 4567'));await publica('(921) 555-0101');
 await assert.rejects(q("select privado.telefono_mexico('9215550101')"),e=>e.code==='42501');
 await db.exec('RESET ROLE');assert.equal((await one("select telefono from solicitudes_ingreso where correo='c@example.com'")).telefono,'921 555 01 01');
 console.log('Teléfonos SQL OK: 10 dígitos, +52, datos anteriores conservados, solicitudes, ficha y Directiva.');
}finally{await db.close();}
