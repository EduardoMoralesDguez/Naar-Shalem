import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
const db=await historical();
const q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(n)]);await db.exec('SET ROLE authenticated');};
const falla=(p,code)=>assert.rejects(p,e=>e.code===code,'Se esperaba '+code);
const buscar=async(s,t=null)=>(await one('select admin_perfiles_solicitud($1,$2) p',[s,t])).p;
const ligar=(s,u,d)=>q('select admin_ligar_solicitud($1,$2,$3)',[s,uid(u),JSON.stringify(d)]);
const perfil=async n=>(await one('select perfil_personales($1) p',[uid(n)])).p;
try{
 await db.exec(sql('migrations/039_ligar_solicitud_a_perfil.sql'));
 const alta=async(n,nombres,apellido,contacto={},activo=true)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol,es_activo) values($1,$2,$3,'conquistador',$4)",[uid(n),nombres,apellido,activo]);
  await q('insert into privado.usuarios_contacto(id_usuario,nombre_tutor,celular_tutor,fecha_nacimiento,correo_personal) values($1,$2,$3,$4,$5) on conflict(id_usuario) do update set nombre_tutor=excluded.nombre_tutor,celular_tutor=excluded.celular_tutor,fecha_nacimiento=excluded.fecha_nacimiento,correo_personal=excluded.correo_personal',[uid(n),contacto.tutor||null,contacto.tel||null,contacto.nace||null,contacto.correo||null]);};
 await alta(21,'José Ángel','de la Cruz Peña',{tutor:'María Peña',tel:'228 123 45 67',nace:'2014-05-05'});
 await alta(22,'Lucía','de la Cruz Peña',{tutor:'María Peña',tel:'+52 228-123-4567',nace:'2016-02-01'});
 await alta(23,'Pedro','Ruiz',{tel:'2290000000'});await alta(24,'Jose','Cruz Lara',{},false);
 await q("insert into privado.usuarios_salud(id_usuario,tipo_sangre) values($1,'O+') on conflict(id_usuario) do update set tipo_sangre='O+'",[uid(21)]);
 const pedir=async(nombre,extra={})=>{const id=crypto.randomUUID();await q("insert into solicitudes_ingreso(id,nombre_tutor,nombre_menor,telefono,correo,fecha_nacimiento,telefono_personal) values($1,'Maria P.',$2,$3,$4,$5,'2281112233')",[id,nombre,extra.tel||'2281234567',extra.correo||'jose@example.com',extra.nace||'2014-05-05']);return id;};
 const s1=await pedir('Jose Angel Cruz Peña'),s2=await pedir('Otra Persona',{tel:'2299999999',nace:'2010-01-01',correo:'otra@example.com'});

 // Coincidencias sin acentos, con el teléfono escrito distinto; el hermano queda después.
 await entrar(4);let lista=await buscar(s1);
 assert.equal(lista[0].id_usuario,uid(21));assert.deepEqual(lista[0].coincide,['nombre','fecha_nacimiento','telefono_tutor']);assert.equal(lista[0].cuenta,'Sin cuenta');assert.equal(lista[0].datos.correo_personal,null);
 assert.ok(lista.slice(1).some(p=>p.id_usuario===uid(22)));assert.ok(!lista.some(p=>p.id_usuario===uid(23)));
 assert.deepEqual(await buscar(s2),[]);
 assert.deepEqual((await buscar(s2,'pedr rui')).map(p=>p.id_usuario),[uid(23)]);assert.deepEqual(await buscar(s2,'%'),[]);

 // Solo Directiva consulta y liga.
 await db.exec('RESET ROLE');await q('insert into auth.users(id,email) values($1,$2)',[aid(23),'pedro@example.com']);await q('select privado.vincular_cuenta($1,$2)',[uid(23),aid(23)]);
 await entrar(23);await falla(buscar(s1),'42501');await falla(ligar(s1,21,{}),'42501');
 await db.exec("RESET ROLE;SET ROLE anon");await falla(buscar(s1),'42501');

 // Ligar completa el perfil existente sin crear otro ni tocar lo demás.
 await entrar(4);const anterior=lista[0].datos,total=(await one('select count(*)::int n from usuarios')).n;
 const datos={fecha_nacimiento:'2014-05-05',correo_personal:'jose@example.com',telefono_personal:'2281112233',nombre_tutor:'María Peña',telefono_tutor:'228 123 45 67',anterior};
 await falla(ligar(s1,21,{...datos,anterior:{...anterior,nombre_tutor:'Otro'}}),'40001');await falla(ligar(s1,21,{anterior}),'40001');
 await falla(ligar(s1,24,datos),'22023');
 await ligar(s1,21,datos);await ligar(s1,21,datos);
 assert.equal((await one('select count(*)::int n from usuarios')).n,total);
 let p=await perfil(21);assert.equal(p.correo_personal,'jose@example.com');assert.equal(p.tipo_sangre,'O+');assert.equal(p.nombre_tutor,'María Peña');
 const s=await one('select estado,id_usuario,resuelto_por,nombre_tutor from solicitudes_ingreso where id=$1',[s1]);assert.deepEqual(s,{estado:'Aceptada',id_usuario:uid(21),resuelto_por:uid(4),nombre_tutor:'Maria P.'});
 assert.equal((await one('select nombres||apellido n from usuarios where id_usuario=$1',[uid(21)])).n,'José Ángelde la Cruz Peña');
 await falla(ligar(s1,22,datos),'40001');
 await q('select admin_decidir_cuenta($1,true)',[uid(21)]);

 // Segunda solicitud de la misma persona; correo repetido entre hermanos; cuenta ya vinculada.
 await db.exec('RESET ROLE');const s3=await pedir('José Cruz'),s4=await pedir('Lucia Cruz Peña',{nace:'2016-02-01'}),s5=await pedir('Pedro Ruiz',{correo:'nuevo@example.com',tel:'2290000000'});
 await entrar(4);await ligar(s3,21,{...(await buscar(s3)).find(x=>x.id_usuario===uid(21)).datos,anterior:(await buscar(s3)).find(x=>x.id_usuario===uid(21)).datos});
 const lu=(await buscar(s4)).find(x=>x.id_usuario===uid(22)).datos;
 await assert.rejects(ligar(s4,22,{...lu,correo_personal:'jose@example.com',anterior:lu}),/pertenece a otro perfil/);
 assert.equal((await one('select estado from solicitudes_ingreso where id=$1',[s4])).estado,'Pendiente');
 const pe=(await buscar(s5))[0];assert.equal(pe.cuenta,'Cuenta vinculada');assert.equal(pe.correo_cuenta,'pedro@example.com');
 await assert.rejects(ligar(s5,23,{...pe.datos,correo_personal:'nuevo@example.com',anterior:pe.datos}),/coincidir con la cuenta/);
 await ligar(s5,23,{...pe.datos,correo_personal:pe.correo_cuenta,anterior:pe.datos});
 console.log('Ligar solicitud SQL OK: coincidencias, permisos, datos conservados, conflictos y cuentas existentes.');
}finally{await db.close();}
