import assert from 'node:assert/strict';
import {historical} from '../scripts/lib/database.mjs';
// 059: ficha completa, datos de domicilio e iglesia, solicitud en tres pasos y fecha de nacimiento obligatoria.
const db=await historical(),q=(s,a=[])=>db.query(s,a),one=async(s,a=[])=>(await q(s,a)).rows[0];
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,aid=n=>uid(n).replace('d','f');
const entrar=async n=>{await db.exec('RESET ROLE');await q("select set_config('request.jwt.claim.sub',$1,false)",[aid(n)]);await db.exec('SET ROLE authenticated');};
const ver=async n=>(await one('select perfil_personales($1) p',[uid(n)])).p;
const guardar=(n,v,d)=>one('select admin_salud($1,$2,$3) v',[uid(n),v,JSON.stringify(d)]);
const lista=async f=>(await one(`select ${f}() p`)).p;
const falla=(p,code,texto)=>assert.rejects(p,e=>e.code===code&&(!texto||texto.test(e.message)),'Se esperaba '+code);
const FICHA={seguro:'IMSS',padecimientos:'',alergias:'Polvo',alergia_medicamentos:'Penicilina',medicamentos:'',tipo_sangre:'O+',historial:['Asma','Usa lentes'],historial_otro:null};
const URGENTE=['acceso','alergia_medicamentos','alergias','emergencia_telefono','parentesco','tipo_sangre'];
try{
 const ciclo=(await one('select id_ciclo from ciclos where es_activo')).id_ciclo,U=[crypto.randomUUID(),crypto.randomUUID()],C=[crypto.randomUUID(),crypto.randomUUID()];
 for(const i of [0,1]){await q('insert into unidades(id_unidad,nombre,id_ciclo) values($1,$2,$3)',[U[i],'Unidad '+i,ciclo]);await q("insert into clases(id_clase,nombre,color_distintivo) values($1,$2,'#13854a')",[C[i],'Clase '+i]);}
 const alta=async(n,rol,u,c,cuenta=false)=>{await q("insert into usuarios(id_usuario,nombres,apellido,rol) values($1,'Persona',$2,'conquistador')",[uid(n),String(n)]);
  await q("insert into privado.inscripciones(id_usuario,id_ciclo,rol,activo,fecha_incorporacion) values($1,$2,'conquistador',true,current_date)",[uid(n),ciclo]);
  await q('update usuarios set rol=$2,id_ciclo=$3,id_unidad=$4,id_clase=$5 where id_usuario=$1',[uid(n),rol,ciclo,u===null?null:U[u],c===null?null:C[c]]);
  if(cuenta){await q('insert into auth.users(id,email) values($1,$2)',[aid(n),`p${n}@example.com`]);await q('select privado.vincular_cuenta($1,$2)',[uid(n),aid(n)]);}};
 await alta(40,'conquistador',0,0);await alta(41,'conquistador',1,1);
 await alta(50,'consejero',0,null,true);await alta(51,'consejero',null,0,true);await alta(53,'consejero',1,1,true);await alta(54,'capitan',0,1,true);

 // Directiva: la ficha nueva exige todas las claves y valida cada respuesta.
 await entrar(4);
 assert.ok((await lista('admin_fichas_pendientes')).includes(uid(40)));
 assert.equal(Number((await guardar(40,0,{...FICHA,historial:['Usa lentes','Asma','Asma']})).v),1);
 let p=await ver(40);assert.deepEqual(p.historial,['Asma','Usa lentes']);assert.equal(p.alergia_medicamentos,'Penicilina');assert.equal(p.ficha_completa,false,'Falta el teléfono de emergencia');
 assert.ok((await lista('admin_fichas_pendientes')).includes(uid(40)));
 await q('select admin_personales($1,$2)',[uid(40),JSON.stringify({nombre_tutor:'Laura',parentesco:'Madre',telefono_tutor:'9211234567',fecha_nacimiento:'2014-03-08'})]);
 p=await ver(40);assert.equal(p.ficha_completa,true);assert.equal(p.emergencia_telefono,'921 123 45 67');assert.ok(!(await lista('admin_fichas_pendientes')).includes(uid(40)));
 // El tutor también queda como contacto de emergencia para la hoja de salud.
 await db.exec('RESET ROLE');assert.deepEqual({...await one('select contacto_emergencia,emergencia_parentesco,emergencia_telefono from privado.usuarios_contacto where id_usuario=$1',[uid(40)])},{contacto_emergencia:'Laura',emergencia_parentesco:'Madre',emergencia_telefono:'921 123 45 67'});await entrar(4);
 for(const malo of [{tipo_sangre:'X'},{historial:['Gripa']},{historial:'Asma'},{alergias:'x'.repeat(501)},{seguro:'x'.repeat(61)}])await falla(guardar(40,1,{...FICHA,...malo}),'22023');
 const {historial,...sinHistorial}=FICHA;await falla(guardar(40,1,sinHistorial),'22023',/incompleta/);
 await falla(guardar(40,0,FICHA),'40001');
 await guardar(40,1,{...FICHA,tipo_sangre:'No sé',historial:null});p=await ver(40);assert.equal(p.tipo_sangre,'No sé');assert.equal(p.historial,null);assert.equal(p.ficha_completa,false);
 await guardar(40,2,FICHA);

 // Consejeros de unidad o de clase y capitán de la unidad: solo lo urgente.
 for(const n of [50,51,54]){await entrar(n);const d=await ver(40);assert.deepEqual(Object.keys(d).sort(),URGENTE,'Consejero o capitán '+n);assert.equal(d.alergias,'Polvo');assert.equal(d.alergia_medicamentos,'Penicilina');assert.equal(d.emergencia_telefono,'921 123 45 67');}
 await entrar(53);await falla(ver(40),'42501');
 await entrar(40);await falla(ver(40),'42501');
 await entrar(4);
 // Hoja de salud: alergia a medicamentos, seguro e historial; el tutor es el contacto de emergencia.
 const hoja=(await one('select admin_hoja_salud($1) h',[[uid(40)]])).h.integrantes[0];
 assert.deepEqual([hoja.alergia_medicamentos,hoja.seguro,hoja.historial,hoja.contacto_emergencia,hoja.emergencia_parentesco,hoja.emergencia_telefono],['Penicilina','IMSS',['Asma','Usa lentes'],'Laura','Madre','921 123 45 67']);

 // Fecha de nacimiento: Inicio avisa quién no la tiene y un registro nuevo la exige.
 assert.ok((await lista('admin_sin_nacimiento')).includes(uid(41)));assert.ok(!(await lista('admin_sin_nacimiento')).includes(uid(40)));
 const nuevo=crypto.randomUUID();
 await falla(q("select admin_guardar_perfil($1,null,'Ana','Vela','consejero',null,null,null,null)",[nuevo]),'22023',/fecha de nacimiento/);
 await falla(q("select admin_registrar_integrante($1,'Ana','Vela','consejero',null,null,null,null,$2)",[nuevo,'2999-01-01']),'22023',/fecha/);
 await q("select admin_registrar_integrante($1,'Ana','Vela','consejero',null,null,null,null,'1990-02-03')",[nuevo]);
 assert.equal((await one('select perfil_personales($1) p',[nuevo])).p.fecha_nacimiento,'1990-02-03');assert.ok(!(await lista('admin_sin_nacimiento')).includes(nuevo));
 await entrar(50);await falla(q("select admin_registrar_integrante($1,'X','Y','conquistador',null,null,null,null,'2012-01-01')",[crypto.randomUUID()]),'42501');

 // Solicitud del padre: correo opcional, ficha completa y aviso nuevo.
 await db.exec('RESET ROLE');await db.exec('SET ROLE anon');
 const enviar=(d={})=>q(`insert into solicitudes_ingreso(nombre_tutor,nombre_menor,fecha_nacimiento,telefono,correo,privacidad_aceptada,privacidad_version,parentesco,telefono_casa,domicilio_calle,domicilio_ciudad,domicilio_estado,domicilio_cp,bautizado,iglesia,clase,ficha)
  values($1,$2,'2015-03-08','9219876543',$3,true,$4,'Madre',$5,'Av. Juárez 214','Coatzacoalcos','Veracruz',$6,false,'Iglesia Central',$7,$8)`,
  [d.tutor??'Laura Cano',d.nombre??'Mateo Ruiz Cano',d.correo??null,d.version??'2026-12-17',d.casa??null,d.cp??'96400',d.clase??'Explorador',JSON.stringify(d.ficha===undefined?FICHA:d.ficha)]);
 await assert.rejects(enviar({version:'2026-12-14'}),'Con el aviso anterior no se acepta la ficha');
 await assert.rejects(enviar({ficha:null}),'El aviso nuevo pide la ficha');
 await assert.rejects(enviar({ficha:{...FICHA,medicamentos:null}}),/Responde todas/);
 await assert.rejects(enviar({ficha:{...FICHA,historial:['Inventada']}}),/historia/);
 await assert.rejects(enviar({cp:'123'}));await assert.rejects(enviar({clase:'Maestro'}));await assert.rejects(enviar({casa:'123'}),/10 dígitos/);
 await enviar({casa:'921 222 33 44'});await enviar({nombre:'Luis Ruiz Cano',correo:'luis@example.com',ficha:{...FICHA,alergias:''}});
 await entrar(4);
 const s=await one("select * from solicitudes_ingreso where nombre_menor='Mateo Ruiz Cano'");
 assert.equal(s.correo,null);assert.equal(s.telefono_casa,'921 222 33 44');assert.deepEqual(s.ficha.historial,['Asma','Usa lentes']);

 // Crear perfil: copia domicilio, iglesia y ficha, que queda marcada como llenada en la solicitud.
 const datos={fecha_nacimiento:'2015-03-08',correo_personal:'',telefono_personal:'',nombre_tutor:'Laura Cano',telefono_tutor:'9219876543',mensaje:''};
 const id=(await one("select admin_aceptar_solicitud($1,'Mateo','Ruiz Cano',$2) id",[s.id,datos])).id;
 p=(await one('select perfil_personales($1) p',[id])).p;
 assert.deepEqual([p.correo_personal,p.parentesco,p.telefono_casa,p.domicilio_calle,p.domicilio_cp,p.bautizado,p.iglesia,p.salud_origen,p.ficha_completa],[null,'Madre','921 222 33 44','Av. Juárez 214','96400','no','Iglesia Central','solicitud',true]);
 assert.equal(p.alergias,'Polvo');assert.ok(p.salud_aceptada_en);
 // Editarla después quita la marca de solicitud pero conserva la fecha del aviso.
 await one('select admin_salud($1,$2,$3) v',[id,p.version_salud,JSON.stringify({...FICHA,medicamentos:'Salbutamol'})]);
 p=(await one('select perfil_personales($1) p',[id])).p;assert.equal(p.salud_origen,null);assert.ok(p.salud_aceptada_en);assert.equal(p.medicamentos,'Salbutamol');

 // Ligar a un perfil que ya existe: solo llena lo vacío; la ficha guardada no se reemplaza.
 const s2=await one("select * from solicitudes_ingreso where nombre_menor='Luis Ruiz Cano'");
 await q('select admin_personales($1,$2)',[uid(41),JSON.stringify({iglesia:'Otra iglesia',fecha_nacimiento:'2015-03-08'})]);
 const antes=(await one('select perfil_personales($1) p',[uid(41)])).p;
 const pedido={fecha_nacimiento:'2015-03-08',correo_personal:'luis@example.com',telefono_personal:'',nombre_tutor:'Laura Cano',telefono_tutor:'9219876543',
  anterior:{fecha_nacimiento:antes.fecha_nacimiento,correo_personal:antes.correo_personal,telefono_personal:antes.telefono_personal,nombre_tutor:antes.nombre_tutor,telefono_tutor:antes.telefono_tutor}};
 await one('select admin_ligar_solicitud($1,$2,$3) id',[s2.id,uid(41),JSON.stringify(pedido)]);
 p=await ver(41);assert.equal(p.iglesia,'Otra iglesia');assert.equal(p.domicilio_calle,'Av. Juárez 214');assert.equal(p.alergias,'','La ficha vacía se llena con la de la solicitud');assert.equal(p.salud_origen,'solicitud');
 await entrar(4);
 console.log('Ficha y datos OK: ficha nueva, permisos por cargo, hoja, fecha obligatoria, solicitud en tres pasos, crear y ligar perfil.');
}finally{await db.close();}
