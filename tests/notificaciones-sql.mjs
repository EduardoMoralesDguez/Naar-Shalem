import assert from 'node:assert/strict';
import {randomUUID as id,webcrypto} from 'node:crypto';
import {aBase64,cifrar,crearLlaves,deBase64,firmar} from '../supabase/functions/enviar-avisos/cifrado.js';
import {crearManejador} from '../supabase/functions/enviar-avisos/handler.js';
// El reloj se mueve durante la prueba: los avisos dependen de la hora.
const Real=Date;let diferencia=0;
globalThis.Date=class extends Real{constructor(...a){if(a.length)super(...a);else super(Real.now()+diferencia);}static now(){return Real.now()+diferencia;}};
const anio=2026,reloj=(md,hora)=>{diferencia=Real.parse(`${anio}-${md}T${hora}:00-06:00`)-Real.now();};reloj('06-17','12:00');
const {historical,sql}=await import('../scripts/lib/database.mjs');
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f'),f=md=>anio+'-'+md,J=JSON.stringify,codigo=c=>e=>e.code===c;
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[n?aid(n):'']);await db.exec('SET ROLE '+(n==='servidor'?'service_role':n?'authenticated':'anon'));};
const servidor=async()=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub','',false)");await db.exec('SET ROLE service_role');},dueno=async fn=>{await db.exec('RESET ROLE');return fn();};
const ciclo=(await one('select id_ciclo c from ciclos where es_activo')).c,A=id(),B=id(),AMIGO=(await one('select id_clase c from clases where es_activa order by nombre limit 1')).c;
const reunion=async(x,v,md,{hora='10:00',tipo='regular',nombre='General',unidad=null}={})=>q('select calendario_guardar($1,$2,$3,$4,$5,false,$6,$3,$7,null)',[x,v,f(md),hora,nombre,tipo,unidad]);
const version=async x=>(await dueno(()=>one('select version v from privado.reuniones where id=$1',[x]))).v;
const avisos=async()=>(await dueno(()=>q("select a.titulo||' / '||a.texto t,a.ruta,array(select right(id_usuario::text,2) from privado.avisos_destinos where aviso=a.id order by 1) para from privado.avisos a order by a.creado_en,a.titulo"))).rows;
const panel=async()=>(await one('select avisos_panel() r')).r;
const celular=async n=>{const par=await webcrypto.subtle.generateKey({name:'ECDH',namedCurve:'P-256'},true,['deriveBits']),auth=aBase64(webcrypto.getRandomValues(new Uint8Array(16)));const c={direccion:'https://fcm.googleapis.com/fcm/send/'+id(),p256dh:aBase64(await webcrypto.subtle.exportKey('raw',par.publicKey)),auth,par};if(n){await entrar(n);await q('select avisos_activar($1,$2,$3)',[c.direccion,c.p256dh,c.auth]);}return c;};
try{
 // Cifrado: el ejemplo oficial del estándar (RFC 8291) da exactamente el mismo resultado.
 const publica=deBase64('BP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A8'),jwk={kty:'EC',crv:'P-256',x:aBase64(publica.slice(1,33)),y:aBase64(publica.slice(33)),d:'yfWPiYE-n46HLnH0KqZOF1fJJU3MYrct3AELtAQ-oRw'},curva={name:'ECDH',namedCurve:'P-256'};
 const par={privateKey:await webcrypto.subtle.importKey('jwk',jwk,curva,false,['deriveBits']),publicKey:await webcrypto.subtle.importKey('raw',publica,curva,true,[])};
 assert.equal(aBase64(await cifrar('When I grow up, I want to be a watermelon',{p256dh:'BCVxsr7N_eNgVRqvHtD0zTZsEc6-VV-JvLexhqUzORcxaOzi6-AYWXvTBHm4bjyPjs7Vd8pZGH6SRpkNtoIAiw4',auth:'BTBZMqHH6r4Tts7J_aSIgg'},{sal:deBase64('DGv6ra1nlYgDCS1FRnbzlw'),par})),
  'DGv6ra1nlYgDCS1FRnbzlwAAEABBBP4z9KsN6nGRTbVYI_c7VJSPQTBtkgcy27mlmlMoZIIgDll6e3vCYLocInmYWAmS6TlzAC8wEqKK6PBru3jl7A_yl95bQpu6cVPTpK4Mqgkf1CXztLVBSt2Ks3oZwbuwXPXLWyouBWLVWGNWQexSgSxsj_Qulcy4a-fN');
 const llaves=await crearLlaves(),firma=await firmar('https://web.push.apple.com/abc',llaves,'https://club.example/',1e12),[,h,c,s]=firma.match(/^vapid t=([^.]+)\.([^.]+)\.([^,]+), k=/);
 assert.deepEqual(JSON.parse(Buffer.from(deBase64(c))),{aud:'https://web.push.apple.com',exp:1000043200,sub:'https://club.example/'});assert.equal(await webcrypto.subtle.verify({name:'ECDSA',hash:'SHA-256'},await webcrypto.subtle.importKey('raw',deBase64(llaves.publica),{name:'ECDSA',namedCurve:'P-256'},false,['verify']),deBase64(s),Buffer.from(h+'.'+c)),true);

 await db.exec(sql('migrations/056_notificaciones.sql'));
 await q('update privado.reuniones set eliminado=true');await q("update unidades set es_activa=false");
 for(const [u,n] of [[A,'Amatista'],[B,'Berilo']])await q('insert into unidades(id_unidad,id_ciclo,nombre) values($1,$2,$3)',[u,ciclo,n]);
 for(const [n,rol,u,cl] of [[10,'conquistador',A,AMIGO],[11,'capitan',B,null],[12,'consejero',A,AMIGO],[13,'conquistador',B,AMIGO]]){await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo]);await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4,id_clase=$5 where id_usuario=$1',[uid(n),rol,ciclo,u,cl]);await q('insert into auth.users(id) values($1)',[aid(n)]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}
 await q("insert into usuarios(id_usuario,id_ciclo,nombres,apellido,rol,id_unidad) values($1,$2,'Sin','Cuenta','conquistador',$3)",[uid(14),ciclo,A]);
 await q('delete from privado.avisos');

 // Cambios de una reunión: solo se conserva lo vigente y quien lo hace no se avisa a sí mismo.
 await entrar(4);const r=id(),p=id(),e=id();await reunion(r,null,'06-21');assert.deepEqual(await avisos(),[]);
 await entrar(4);await reunion(r,await version(r).then(async v=>{await entrar(4);return v;}),'06-28');assert.deepEqual(await avisos(),[{t:'Cambió de fecha: General / domingo 28 de junio, 10:00',ruta:'calendario/2026-06-28',para:['10','11','12','13']}]);
 let v=await version(r);await entrar(4);await reunion(r,v,'06-28',{hora:'16:30'});assert.deepEqual((await avisos()).map(a=>a.t),['Cambió de hora: General / domingo 28 de junio, 16:30']);
 v=await version(r);await entrar(4);await reunion(r,v,'06-28',{hora:'16:30',nombre:'Programa'});assert.equal((await avisos()).length,1);
 // Una actividad de una unidad solo la ven en esa unidad. El motivo de la cancelación no se envía.
 await entrar(4);await reunion(p,null,'06-20',{tipo:'parcial',nombre:'Ensayo',unidad:A});v=await version(p);await entrar(4);await q("select calendario_cancelar($1,$2,'Enfermedad de un integrante')",[p,v]);
 assert.deepEqual((await avisos()).find(a=>/cancelada/.test(a.t)),{t:'Reunión cancelada / Ensayo, sábado 20 de junio',ruta:'calendario/2026-06-20',para:['10','12']});
 // Eliminar una captura equivocada no avisa; si ya se había anunciado, sí.
 await entrar(4);await reunion(e,null,'06-18',{tipo:'evento',nombre:'Error'});v=await version(e);await entrar(4);await q('select calendario_eliminar($1,$2)',[e,v]);assert.equal((await avisos()).length,2);

 // Tareas: a los alumnos de la clase, no a quien la dirige. Al quitarla desaparece.
 const t=id();await entrar(12);await q('select clase_tarea_guardar($1,null,$2)',[t,J({id_clase:AMIGO,titulo:'Escribirle a Juan',entrega:f('06-25')})]);
 let a=(await avisos()).find(x=>/tarea/.test(x.t));assert.match(a.t,/^Nueva tarea de .+ \/ Para el jueves 25 de junio$/);assert.deepEqual(a.para,['10','13']);await entrar(12);await q('select clase_tarea_quitar($1)',[t]);assert.ok(!(await avisos()).some(x=>/tarea/.test(x.t)));
 // Retos, solicitudes y resultados.
 const reto=id();await entrar(4);await q('select reto_guardar($1,null,$2)',[reto,J({nombre:'Versículos',desde:f('06-17'),hasta:f('06-30'),tipo:'unidad',fuente:'manual',medida:'versículos',meta:5})]);a=(await avisos()).find(x=>/reto/.test(x.t));assert.equal(a.t,'Nuevo reto / Versículos, hasta el martes 30 de junio');assert.equal(a.para.length,4);
 await dueno(async()=>{await q("select set_config('request.jwt.claim.sub','',false)");await q("insert into solicitudes_ingreso(nombre_tutor,nombre_menor,fecha_nacimiento,telefono,correo,mensaje,privacidad_aceptada,privacidad_version) values('Marta Secreta','Niño Secreto','2014-05-05','2281234567','a@b.mx','Alergia',true,'2026-12-14')");await q("insert into privado.resultados_publicaciones(id_ciclo,nombre,desde,hasta,anual,publicado_hasta,ganadores) values($1,'Mayo',$2,$3,false,now()+interval '3 days','{}')",[ciclo,f('05-01'),f('05-31')]);});
 a=(await avisos()).find(x=>/solicitud/.test(x.t));assert.equal(a.t,'Nueva solicitud de ingreso / Revísala en Administración');assert.deepEqual(a.para,['04']);assert.ok((await avisos()).some(x=>x.t==='Resultados: Mayo / Ya puedes verlos en Competencia'));assert.doesNotMatch(J(await avisos()),/Secret|Alergia|Enfermedad/);

 // La campana: cada quien lo suyo; marcar leído no toca lo de otros.
 await entrar(10);let x=await panel();assert.equal(x.llave,null);assert.deepEqual(x.tipos,['reuniones','turnos','tareas','resultados']);assert.deepEqual(x.avisos.map(n=>n.titulo).sort(),['Cambió de hora: General','Nuevo reto','Reunión cancelada']);
 await q('select avisos_leer($1)',[x.avisos.map(n=>n.id)]);assert.ok((await panel()).avisos.every(n=>n.leido));await entrar(13);assert.ok((await panel()).avisos.every(n=>!n.leido));assert.ok(!(await panel()).avisos.some(n=>/cancelada/.test(n.titulo)));
 await entrar(4);assert.deepEqual((await panel()).avisos.map(n=>n.titulo),['Nueva solicitud de ingreso']);assert.ok((await panel()).tipos.includes('solicitudes'));

 // Activar: solo direcciones de los navegadores; el mismo celular cambia de cuenta.
 const uno=await celular(10);for(const mala of ['https://interno.example/x','http://fcm.googleapis.com/x','https://fcm.googleapis.com.malo.mx/x','https://fcm.googleapis.com@malo.mx/x','https://push.apple.com.malo.mx/x',null])await assert.rejects(q('select avisos_activar($1,$2,$3)',[mala,uno.p256dh,uno.auth]),codigo('22023'));await assert.rejects(q('select avisos_activar($1,$2,$3)',[uno.direccion,'corta',uno.auth]),codigo('22023'));
 for(const buena of ['https://web.push.apple.com/abc','https://wns2-by3p.notify.windows.com/w/?token=a','https://updates.push.services.mozilla.com/wpush/v2/abc']){await q('select avisos_activar($1,$2,$3)',[buena,uno.p256dh,uno.auth]);await q('select avisos_desactivar($1)',[buena]);}
 const dueñoDe=async c=>(await dueno(()=>q('select right(id_usuario::text,2) u from privado.avisos_dispositivos where direccion=$1',[c.direccion]))).rows.map(d=>d.u).join();
 await entrar(13);await q('select avisos_activar($1,$2,$3)',[uno.direccion,uno.p256dh,uno.auth]);assert.equal(await dueñoDe(uno),'13');await entrar(10);await q('select avisos_desactivar($1)',[uno.direccion]);assert.equal(await dueñoDe(uno),'13');await q('select avisos_activar($1,$2,$3)',[uno.direccion,uno.p256dh,uno.auth]);await q('select avisos_activar($1,$2,$3)',[uno.direccion,uno.p256dh,uno.auth]);assert.equal(await dueñoDe(uno),'10');
 for(let i=0;i<6;i++)await celular(12);assert.equal((await dueno(()=>one('select count(*)::int n from privado.avisos_dispositivos where id_usuario=$1',[uid(12)]))).n,5);await dueno(()=>q('delete from privado.avisos_dispositivos where id_usuario=$1',[uid(12)]));
 await entrar(13);await assert.rejects(q("select avisos_elegir('{dinero}')"),codigo('22023'));await q("select avisos_elegir('{resultados}')");assert.deepEqual((await panel()).apagados,['resultados']);const dos=await celular(13),jefe=await celular(4);

 // Envío completo con la función real: crea sus claves, cifra y anota.
 await dueno(()=>q('insert into privado.avisos_servidor default values'));const llave=(await dueno(()=>one('select llave from privado.avisos_servidor'))).llave;let recibidos=[],responde=()=>201;
 const clientes=()=>({rpc:async(n,d)=>{await servidor();try{const k=Object.keys(d);return {data:(await q(`select public.${n}(${k.map((z,i)=>`${z}=>$${i+1}`).join()}) r`,k.map(z=>d[z]&&typeof d[z]==='object'?J(d[z]):d[z]))).rows[0].r};}catch(error){return {error};}}});
 const manejar=crearManejador({createClient:clientes,env:()=>'https://club.example/',enviar:async(direccion,o)=>{const status=responde(direccion);if(status===201)recibidos.push({direccion,o});return new Response(null,{status});}});
 const llamar=async(l=llave)=>{recibidos=[];return manejar(new Request('https://x.example/',{method:'POST',headers:l?{'x-avisos-llave':l}:{}}));},titulos=async c=>Promise.all(recibidos.filter(z=>z.direccion===c.direccion).map(async z=>(await abrir(z.o.body,c)).titulo));
 const abrir=async(cuerpo,c)=>{const hk=async(k,salt,info,n)=>new Uint8Array(await webcrypto.subtle.deriveBits({name:'HKDF',hash:'SHA-256',salt,info},await webcrypto.subtle.importKey('raw',k,'HKDF',false,['deriveBits']),n*8)),sal=cuerpo.slice(0,16),otra=cuerpo.slice(21,86),comun=await webcrypto.subtle.deriveBits({name:'ECDH',public:await webcrypto.subtle.importKey('raw',otra,{name:'ECDH',namedCurve:'P-256'},false,[])},c.par.privateKey,256),b=await hk(comun,deBase64(c.auth),Buffer.concat([Buffer.from('WebPush: info\0'),deBase64(c.p256dh),otra]),32);
  const claro=new Uint8Array(await webcrypto.subtle.decrypt({name:'AES-GCM',iv:await hk(b,sal,Buffer.from('Content-Encoding: nonce\0'),12)},await webcrypto.subtle.importKey('raw',await hk(b,sal,Buffer.from('Content-Encoding: aes128gcm\0'),16),'AES-GCM',false,['decrypt']),cuerpo.slice(86)));assert.equal(claro.at(-1),2);return JSON.parse(new TextDecoder().decode(claro.slice(0,-1)));};
 assert.equal((await llamar(null)).status,401);const registro=console.error;console.error=()=>{};assert.equal((await llamar(id())).status,401);console.error=registro;
 // Lo anterior a activar no se manda de golpe: queda en la campana.
 assert.deepEqual(await (await llamar()).json(),{enviados:0});assert.match((await (await entrar(10),panel())).llave,/^[A-Za-z0-9_-]{87}$/);const guardada=(await panel()).llave;await llamar();await entrar(10);assert.equal((await panel()).llave,guardada);
 const nueva=id(),hecha=async()=>{await entrar(4);await reunion(nueva,null,'06-18',{nombre:'Mañanera'});};await hecha();
 await llamar();assert.deepEqual((await titulos(uno)).sort(),['Mañana hay reunión','Tu unidad dirige el programa']);assert.deepEqual(await titulos(dos),['Mañana hay reunión']);assert.deepEqual(await titulos(jefe),['Mañana hay reunión']);assert.match(recibidos[0].o.headers.Authorization,/^vapid t=/);assert.equal(recibidos[0].o.headers.TTL,String(Math.min(86400,Number(recibidos[0].o.headers.TTL))));await llamar();assert.equal(recibidos.length,0);
 // El turno llega a la unidad que dirige.
 const turno=(await dueno(()=>one("select right(array_agg(d.id_usuario order by d.id_usuario)::text,3) u,count(*)::int n from privado.avisos a join privado.avisos_destinos d on d.aviso=a.id where a.tipo='turnos' and a.referencia=$1",[nueva])));assert.equal(turno.n,2);
 // Cancelar después de anunciar: espera 5 minutos por si se corrige. Los fallos se reintentan; el celular dado de baja se borra.
 v=await version(nueva);await entrar(4);await q('select calendario_eliminar($1,$2)',[nueva,v]);await llamar();assert.equal(recibidos.length,0);reloj('06-17','12:30');console.error=()=>{};responde=d=>d===dos.direccion?410:500;await llamar();assert.equal(await dueñoDe(dos),'');responde=()=>201;await llamar();assert.equal(recibidos.length,0);reloj('06-17','12:45');await llamar();assert.deepEqual(await titulos(uno),['Reunión cancelada']);console.error=registro;
 // Preferencias, lo ya leído y la noche.
 await celular(13).then(async c=>{await entrar(4);await q('select reto_guardar($1,null,$2)',[id(),J({nombre:'Lectura',desde:f('06-17'),hasta:f('06-30'),tipo:'unidad',fuente:'manual',medida:'páginas',meta:5})]);reloj('06-17','21:30');assert.deepEqual(await (await llamar()).json(),{enviados:0});reloj('06-18','07:55');await llamar();assert.equal(recibidos.length,0);reloj('06-18','08:05');await llamar();assert.deepEqual(await titulos(uno),['Nuevo reto']);assert.deepEqual(await titulos(c),[]);});
 // Sin acceso directo ni llamadas de otros.
 await entrar(10);for(const s of ['select avisos_tomar($1)',"select avisos_llaves($1,'x','{}')","select avisos_resultado($1,'[]')"])await assert.rejects(q(s,[llave]),codigo('42501'));await assert.rejects(q('select * from privado.avisos'),codigo('42501'));await entrar(null);await assert.rejects(q('select avisos_panel()'),codigo('42501'));
 // Un problema con los avisos no impide guardar.
 await dueno(()=>q('alter table privado.avisos rename to avisos_x'));await entrar(4);v=await version(r);await entrar(4);await reunion(r,v,'06-29');assert.equal((await dueno(()=>one('select fecha::text f from privado.reuniones where id=$1',[r]))).f,f('06-29'));
 console.log('Notificaciones SQL OK: destinatarios, textos, campana, celulares, cifrado oficial, envío, reintentos, horario y permisos.');
}finally{await db.close();}
