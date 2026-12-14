// Sección Especialidades en un navegador real.
import {abrirPortal} from './lib/portal.mjs';
import assert from 'node:assert/strict';
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,eid=n=>`f0000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
const setup=`
const persona=(n,nombres,apellido,rol,unidad,clase)=>({id_usuario:'d0000000-0000-4000-8000-'+String(n).padStart(12,'0'),nombres,apellido,rol,unidad,clase,es_activo:true,es_directiva:rol==='directiva'});
const especialidad=(n,nombre,categoria,imagen,es_activa=true)=>({id:'f0000000-0000-4000-8000-'+String(n).padStart(12,'0'),nombre,categoria,url_imagen:imagen,es_activa,version:1});
window.fixture={actor:JSON.parse(localStorage.getItem('test-actor')||'null'),listener:null,llamadas:[],
 users:[persona(1,'Ezequiel','Morales','directiva',null,null),persona(2,'Laura','Mendoza','consejero','Jaspe',null),persona(3,'Daniel','Torres','capitan','Jaspe','Amigo'),persona(4,'Ana','Pérez','conquistador','Jaspe','Amigo'),persona(5,'Luis','Cruz','conquistador','Diamante','Compañero'),persona(6,'Sofía','Ramos','conquistador','Diamante','Amigo')],
 especialidades:[especialidad(1,'Primeros Auxilios','Ciencia y salud','img/especialidades/primeros_auxilios.png'),especialidad(2,'Nudos','Actividades recreativas','img/especialidades/nudos.png'),especialidad(3,'Astronomía','Naturaleza','img/especialidades/no-existe.png'),especialidad(4,'Ejercicios y Marchas',null,null)],
 insignias:[],historial:[],cursos:[],materiales:[]};
const f=window.fixture;
f.insignias.push({e:f.especialidades[0].id,u:f.users[3].id_usuario,fecha:'2026-03-14',instructor:'Laura Mendoza'});
f.emit=n=>{f.actor=n;localStorage.setItem('test-actor',JSON.stringify(n));f.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});};
const error=(code,message)=>{throw Object.assign(new Error(message),{code});};
const yo=()=>f.users[f.actor],nombre=id=>{const u=f.users.find(u=>u.id_usuario===id);return u?u.nombres+' '+u.apellido:null;};
const directiva=()=>{if(yo().rol!=='directiva')error('42501','Solo Directiva.');};
f.rpc={
 especialidades_catalogo(){const a=yo();return f.especialidades.map(e=>({...e,mia:f.insignias.find(i=>i.e===e.id&&i.u===a.id_usuario)?.fecha||null,total:f.insignias.filter(i=>i.e===e.id).length})).filter(e=>e.es_activa||a.rol==='directiva'||e.mia).sort((x,y)=>x.nombre.localeCompare(y.nombre,'es'));},
 especialidad_detalle({p_especialidad}){return {integrantes:f.insignias.filter(i=>i.e===p_especialidad).map(i=>({id_usuario:i.u,nombre:nombre(i.u),fecha:i.fecha,instructor:i.instructor})),historial:yo().rol==='directiva'?f.historial.filter(h=>h.e===p_especialidad):[]};},
 admin_especialidad({p_id,p_version,p_datos}){directiva();const e=f.especialidades.find(x=>x.id===p_id);if(p_version===null){f.especialidades.push({id:p_id,version:1,...p_datos,categoria:p_datos.categoria||null});return 1;}if(e.version!==p_version)error('40001','Otra persona cambió esta especialidad.');Object.assign(e,p_datos,{version:e.version+1});return e.version;},
 admin_otorgar_especialidad({p_especialidad,p_usuarios,p_fecha,p_instructor}){directiva();let n=0;for(const u of p_usuarios)if(!f.insignias.some(i=>i.e===p_especialidad&&i.u===u)){n++;f.insignias.push({e:p_especialidad,u,fecha:p_fecha,instructor:p_instructor||null});f.historial.unshift({e:p_especialidad,fecha:new Date().toISOString(),accion:'otorgar',autor:nombre(yo().id_usuario),datos:{integrante:nombre(u)}});}return {otorgadas:n,ya_tenian:p_usuarios.length-n};},
 admin_quitar_especialidad({p_especialidad,p_usuario,p_motivo}){directiva();f.insignias=f.insignias.filter(i=>!(i.e===p_especialidad&&i.u===p_usuario));f.historial.unshift({e:p_especialidad,fecha:new Date().toISOString(),accion:'quitar',autor:nombre(yo().id_usuario),datos:{integrante:nombre(p_usuario),motivo:p_motivo}});return null;},
 cursos_especialidades(){const a=yo();return f.cursos.map(c=>{const e=f.especialidades.find(e=>e.id===c.id_especialidad),instruyo=c.id_instructor===a.id_usuario&&['consejero','directiva'].includes(a.rol),ve=instruyo||a.rol==='directiva';return {...c,nombre:e.nombre,url_imagen:e.url_imagen,instructor:nombre(c.id_instructor),instruyo,soy_alumno:c.alumnos.some(x=>x.id===a.id_usuario),nota:ve?c.nota:null,alumnos:ve?c.alumnos.map(x=>({id_usuario:x.id,nombre:nombre(x.id),completo:x.completo})):null};}).filter(c=>c.instruyo||c.soy_alumno||a.rol==='directiva');},
 admin_curso({p_id,p_version,p_datos}){directiva();let c=f.cursos.find(c=>c.id===p_id);if(!c){c={id:p_id,id_especialidad:p_datos.id_especialidad,estado:'abierto',nota:null,version:0,alumnos:[]};f.cursos.push(c);}else if(c.version!==p_version)error('40001','Otra persona cambió este curso.');Object.assign(c,{id_instructor:p_datos.id_instructor,inicio:p_datos.inicio,version:c.version+1,alumnos:p_datos.alumnos.map(id=>c.alumnos.find(x=>x.id===id)||{id,completo:false})});return c.version;},
 curso_avance({p_id,p_version,p_completos,p_enviar}){const c=f.cursos.find(c=>c.id===p_id);if(c.id_instructor!==yo().id_usuario)error('42501','Solo el instructor marca el avance.');if(c.version!==p_version)error('40001','Otra persona cambió este curso.');c.alumnos.forEach(a=>{a.completo=p_completos.includes(a.id);});if(p_enviar){c.estado='propuesto';c.nota=null;}return ++c.version;},
 admin_resolver_curso({p_id,p_version,p_accion,p_completos,p_fecha,p_nota}){directiva();const c=f.cursos.find(c=>c.id===p_id);if(c.version!==p_version)error('40001','Otra persona cambió este curso.');c.version++;c.nota=p_nota;c.estado={confirmar:'terminado',devolver:'abierto',cancelar:'cancelado'}[p_accion];let n=0;if(p_accion==='confirmar')n=f.rpc.admin_otorgar_especialidad({p_especialidad:c.id_especialidad,p_usuarios:p_completos,p_fecha,p_instructor:nombre(c.id_instructor)}).otorgadas;return {otorgadas:n};},
 admin_cursos_por_confirmar(){directiva();return f.cursos.filter(c=>c.estado==='propuesto').length;},
 especialidades_en_curso({p_usuario}){return f.cursos.filter(c=>['abierto','propuesto'].includes(c.estado)&&c.alumnos.some(a=>a.id===p_usuario)&&!f.insignias.some(i=>i.e===c.id_especialidad&&i.u===p_usuario)).map(c=>{const e=f.especialidades.find(e=>e.id===c.id_especialidad);return {id_especialidad:e.id,nombre:e.nombre,url_imagen:e.url_imagen};});},
 materiales_especialidades({p_especialidad}){const a=yo();return f.materiales.filter(m=>(!p_especialidad||m.id_especialidad===p_especialidad)&&(['directiva','consejero'].includes(a.rol)||m.audiencia==='club'||f.insignias.some(i=>i.e===m.id_especialidad&&i.u===a.id_usuario))).map(m=>({...m,especialidad:f.especialidades.find(e=>e.id===m.id_especialidad).nombre}));},
 admin_material({p_id,p_datos}){directiva();const {editar,...d}=p_datos;const m=f.materiales.find(m=>m.id===p_id);if(m)Object.assign(m,d);else f.materiales.push({id:p_id,...d});if(f.respuestaPerdida){f.respuestaPerdida=false;error('X','Failed to fetch');}return null;},
 admin_quitar_material({p_id}){directiva();f.materiales=f.materiales.filter(m=>m.id!==p_id);return null;},
 especialidades_visibles({p_id_usuario}){return f.insignias.filter(i=>i.u===p_id_usuario).map(i=>{const e=f.especialidades.find(e=>e.id===i.e);return {id_especialidad:e.id,nombre:e.nombre,url_imagen:e.url_imagen,fecha:i.fecha,instructor:i.instructor};});},
};`;
const {output,excepciones,dialogos,evaluate,waitFor,shot,texto,pulsar,ir,entrar,poner,enviar,marcar,cerrado,sinDesborde,escritorio,movil,cerrar}=await abrirPortal({nombre:'especialidades',puerto:8097,cdp:9237,setup,vista:'#vistaEspecialidades',dialogo:'esDialogo'});
try{
await entrar(0);
// Catálogo: buscar, filtrar, imagen ausente.
await evaluate("document.querySelector('[data-panel-ruta=especialidades]').click()");await waitFor("document.querySelectorAll('#esLista .es-tarjeta').length===4");
assert.equal(await evaluate("document.querySelector('[data-panel-ruta=especialidades]').getAttribute('aria-current')"),'page');
await waitFor("document.querySelectorAll('#esLista .sin-imagen').length===2");await shot('catalogo');
const filtrar=(n,v)=>evaluate(`(()=>{const c=document.querySelector('#esCuerpo [name=${n}]');c.value=${JSON.stringify(v)};c.dispatchEvent(new Event('input',{bubbles:true}));})()`);
await filtrar('texto','nud');assert.equal(await evaluate("document.querySelectorAll('#esLista .es-tarjeta').length"),1);await filtrar('texto','zzz');assert.match(await texto('#esLista'),/Sin resultados/);await filtrar('texto','');
// Alta: imagen inválida no se envía.
await pulsar('Nueva especialidad');await poner('nombre','Acuarela');await poner('categoria','Artes y manualidades');await poner('imagen','../otra foto.png');await enviar();await waitFor("document.querySelector('#esDialogo [role=alert]').textContent.includes('img/especialidades')");
assert.equal(await evaluate("fixture.llamadas.some(l=>l.nombre==='admin_especialidad')"),false);await poner('imagen','');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('#esLista .es-tarjeta').length===5");assert.equal(await texto('#esAviso'),'Especialidad guardada.');
// Entrega en grupo: lo marcado se conserva al filtrar y quien ya la tiene no se puede marcar.
await ir('especialidades/'+eid(1),"document.getElementById('esTitulo')?.textContent==='Primeros Auxilios'");assert.match(await texto('#esIntegrantes'),/Ana Pérez.*Laura Mendoza/);
await pulsar('Otorgar');await waitFor("document.getElementById('esDialogo').open");assert.equal(await evaluate(`document.querySelector('#esDialogo input[value="${uid(4)}"]').disabled`),true);
await enviar();await waitFor("document.querySelector('#esDialogo [role=alert]').textContent==='Elige al menos un integrante.'");
await marcar(uid(3));await evaluate("(()=>{const s=document.querySelectorAll('#esDialogo .elegir-filtros select')[0];s.value='Diamante';s.dispatchEvent(new Event('input',{bubbles:true}));})()");assert.equal(await evaluate("document.querySelectorAll('#esDialogo .elegir-fila').length"),2);
await pulsar('Marcar los que se ven','#esDialogo');assert.equal(await texto('#esDialogo .boton-principal'),'Otorgar a 3');await poner('instructor','Pastor invitado');await shot('otorgar');
// Doble envío: una sola petición.
await evaluate("document.querySelector('#esDialogo form').requestSubmit();document.querySelector('#esDialogo form')?.requestSubmit()");await waitFor(cerrado+"&&document.querySelectorAll('#esIntegrantes li').length===4");
assert.equal(await evaluate("fixture.llamadas.filter(l=>l.nombre==='admin_otorgar_especialidad').length"),1);assert.equal(await texto('#esAviso'),'Insignia otorgada a 3 integrantes.');await shot('detalle');
// Quitar con motivo; aparece en el historial.
await pulsar('Quitar a Luis Cruz');await poner('motivo','Se marcó por error');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('#esIntegrantes li').length===3");assert.match(await texto('.es-historial'),/Retirada a Luis Cruz.*Se marcó por error/);
// Conflicto: se avisa, se conserva lo escrito y lo de atrás se renueva.
await pulsar('Editar');await poner('nombre','Otro nombre');await evaluate(`fixture.especialidades[0].version=9;fixture.especialidades[0].categoria='Salud'`);await enviar();await waitFor("document.querySelector('#esDialogo [role=alert]').textContent.startsWith('Alguien más cambió')");
assert.equal(await evaluate("document.querySelector('#esDialogo [name=nombre]').value"),'Otro nombre');await waitFor("document.querySelector('.es-cabecera').textContent.includes('Salud')");
// Salir con cambios pregunta antes.
dialogos.length=0;await ir('especialidades',"document.querySelectorAll('#esLista .es-tarjeta').length===5");assert.deepEqual(dialogos,['¿Descartar los cambios?']);assert.equal(await evaluate(cerrado),true);
// Desactivar conserva insignias.
await ir('especialidades/'+eid(1),"document.getElementById('esTitulo')");await pulsar('Desactivar');await waitFor("document.getElementById('esAviso').textContent==='Especialidad desactivada.'");assert.equal(await evaluate("Boolean(document.getElementById('esOtorgar'))"),false);
// El perfil muestra la insignia con su fecha y regresa aquí.
await evaluate(`document.querySelector('#esIntegrantes a').click()`);await waitFor("document.querySelectorAll('#especialidadesLista li').length===1");assert.match(await texto('#especialidadesLista'),/Primeros Auxilios14 mar 2026/);assert.equal(await evaluate("document.getElementById('volverPerfil').getAttribute('href')"),'#especialidades/'+eid(1));
// Conquistador: consulta sin controles de edición.
await entrar(3);await ir('especialidades',"document.querySelectorAll('#esLista .es-tarjeta').length>0");assert.equal(await evaluate("document.getElementById('esNueva').hidden"),true);await filtrar('mostrar','mias');assert.equal(await evaluate("document.querySelectorAll('#esLista .es-tarjeta').length"),1);
await ir('especialidades/'+eid(1),"document.getElementById('esTitulo')");assert.equal(await evaluate("document.querySelectorAll('#esCuerpo button,.es-historial').length"),0);assert.match(await texto('.es-cabecera'),/La tienes desde el 14 mar 2026/);
// Teléfono.
await movil();await shot('detalle-movil');await sinDesborde('detalle');await ir('especialidades',"document.querySelectorAll('#esLista .es-tarjeta').length===5");await shot('catalogo-movil');await sinDesborde('catálogo');
await entrar(0);await ir('especialidades/'+eid(2),"document.getElementById('esOtorgar')");await pulsar('Otorgar');await waitFor("document.getElementById('esDialogo').open");await shot('otorgar-movil');await sinDesborde('otorgar');await pulsar('Cancelar','#esDialogo');
// Cursos: Directiva abre, el instructor propone, Directiva devuelve y confirma.
await escritorio();await ir('especialidades/cursos',"document.getElementById('esCuerpo').textContent.includes('Aún no hay cursos')");assert.equal(await texto('#vistaEspecialidades .pestanas [aria-current]'),'Cursos');
await pulsar('Abrir curso');await waitFor("document.getElementById('esDialogo').open");assert.equal(await evaluate("[...document.querySelectorAll('#esDialogo [name=instructor] option')].map(o=>o.textContent).join()"),'Elige uno,Ezequiel Morales,Laura Mendoza');
await poner('especialidad',eid(2));await poner('instructor',uid(2));await enviar();await waitFor("document.querySelector('#esDialogo [role=alert]').textContent==='Elige al menos un alumno.'");
for(const n of [4,5,6])await marcar(uid(n));await shot('curso-abrir');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('.es-curso').length===1");assert.equal(await texto('#esAviso'),'Curso abierto.');assert.match(await texto('.es-curso'),/0 de 3 completaron/);
await entrar(1);await ir('especialidades/cursos',"document.querySelectorAll('.es-curso').length===1");assert.deepEqual(await evaluate("[...document.querySelectorAll('.es-curso button')].map(b=>b.textContent)"),['Marcar avance']);
await pulsar('Marcar avance');await marcar(uid(4));await enviar();await waitFor(cerrado+"&&document.querySelector('.es-alumnos summary').textContent==='1 de 3 completó'");
await pulsar('Marcar avance');await marcar(uid(5));await evaluate("document.querySelector('#esDialogo [name=enviar]').click()");await movil();await shot('curso-avance-movil');await sinDesborde('avance');await escritorio();await enviar();await waitFor(cerrado+"&&document.querySelector('.es-curso .insignia').textContent==='Por confirmar'");assert.equal(await evaluate("document.querySelectorAll('.es-curso button').length"),0);assert.equal(await evaluate("fixture.insignias.some(i=>i.e==='"+eid(2)+"')"),false);
await entrar(0);await waitFor("document.getElementById('inicioAvisos').textContent.includes('1 curso de especialidades por confirmar.')");await evaluate("document.querySelector('#inicioAvisos a[href=\"#especialidades/cursos\"]').click()");await waitFor("document.querySelectorAll('.es-curso').length===1");await shot('cursos');
await pulsar('Devolver');await poner('nota','La práctica de Luis');await enviar();await waitFor(cerrado+"&&document.querySelector('.es-nota')?.textContent==='Falta: La práctica de Luis'");
// El perfil distingue lo que lleva en curso.
await ir('perfil/'+uid(5),"document.querySelectorAll('#especialidadesLista li').length===1");assert.match(await texto('#especialidadesLista'),/NudosEn curso/);await shot('perfil-en-curso');
await entrar(3);await ir('especialidades/cursos',"document.querySelectorAll('.es-curso').length===1");assert.equal(await evaluate("document.querySelectorAll('.es-curso button,.es-alumnos,.es-nota').length"),0);assert.match(await texto('.es-curso'),/Estás inscrito/);await movil();await shot('curso-alumno-movil');await sinDesborde('curso');await escritorio();
await entrar(2);await ir('especialidades/cursos',"document.getElementById('esCuerpo').textContent.includes('No tienes cursos')");
await entrar(0);await ir('especialidades/cursos',"document.querySelectorAll('.es-curso').length===1");await pulsar('Terminar curso');assert.deepEqual(await evaluate("[...document.querySelectorAll('#esDialogo [name=alumno]')].map(i=>i.checked)"),[true,true,false]);await marcar(uid(5));await shot('curso-terminar');await enviar();await waitFor(cerrado+"&&document.querySelector('.es-curso .insignia').textContent==='Terminado'");assert.equal(await texto('#esAviso'),'Curso terminado. 1 integrante recibió la insignia.');
await ir('especialidades/'+eid(2),"document.querySelectorAll('#esIntegrantes li').length===1");assert.match(await texto('#esIntegrantes'),/Ana Pérez.*Instructor: Laura Mendoza/);
// Biblioteca: solo enlaces.
await ir('especialidades/biblioteca',"document.getElementById('esCuerpo').textContent.includes('Aún no hay materiales')");
const alerta=t=>waitFor(`document.querySelector('#esDialogo [role=alert]').textContent.includes('${t}')`);
await pulsar('Agregar material');assert.equal(await evaluate("document.querySelectorAll('#esDialogo [type=file]').length"),0);await poner('especialidad',eid(2));await poner('titulo','Manual de nudos');await poner('enlace','http://ejemplo.mx/manual');await enviar();await alerta('https://');await poner('enlace','https://drive.google.com/file/d/abc/view');await shot('biblioteca-agregar');
// Se guardó, pero la respuesta se perdió: reintentar no duplica.
await evaluate('fixture.respuestaPerdida=true');await enviar();await alerta('No hay conexión');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('.es-material').length===1");assert.equal(await evaluate('fixture.materiales.length'),1);assert.match(await texto('.es-material'),/Google Drive · Solo alumnos/);
assert.equal(await evaluate("document.querySelector('.es-material a').rel"),'noopener noreferrer');
await ir('especialidades/'+eid(3),"document.getElementById('esMateriales')");await pulsar('Agregar material');await poner('titulo','Mapa del cielo');await poner('enlace','https://www.ejemplo.mx/mapa');await poner('audiencia','club');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('#esMateriales .es-material').length===1");assert.match(await texto('#esMateriales'),/ejemplo\.mx · Todo el club/);
await ir('especialidades/biblioteca',"document.querySelectorAll('.es-material').length===2");await shot('biblioteca');
// Quien no lleva Nudos solo ve lo del club; quien la tiene ve su manual, sin botones.
await entrar(5);await ir('especialidades/biblioteca',"document.querySelectorAll('.es-material').length===1");assert.match(await texto('.es-material'),/Mapa del cielo/);await ir('especialidades/'+eid(2),"document.getElementById('esTitulo')");assert.equal(await evaluate("Boolean(document.getElementById('esMateriales'))"),false);
await entrar(3);await ir('especialidades/biblioteca',"document.querySelectorAll('.es-material').length===2");assert.equal(await evaluate("document.querySelectorAll('#esCuerpo button').length"),0);await movil();await shot('biblioteca-movil');await sinDesborde('biblioteca');
await entrar(0);await ir('especialidades/biblioteca',"document.querySelectorAll('.es-material').length===2");await shot('biblioteca-admin-movil');await sinDesborde('biblioteca de Directiva');await pulsar('Editar Manual de nudos');await poner('audiencia','club');await enviar();await waitFor(cerrado+"&&!document.getElementById('esBiblioteca').textContent.includes('Solo alumnos')");
dialogos.length=0;await pulsar('Quitar Manual de nudos');await waitFor("document.querySelectorAll('.es-material').length===1");assert.match(dialogos[0],/original no se borra/);await escritorio();
// Sin conexión con el servidor se ofrece reintentar.
await evaluate("fixture.respaldo=fixture.rpc.especialidades_catalogo;fixture.rpc.especialidades_catalogo=()=>{throw new Error('Failed to fetch')}");await ir('especialidades',"document.getElementById('esCuerpo').textContent.includes('No se cargaron')");await evaluate("fixture.rpc.especialidades_catalogo=fixture.respaldo");await pulsar('Reintentar');await waitFor("document.querySelectorAll('#esLista .es-tarjeta').length===4");await filtrar('mostrar','inactivas');assert.match(await texto('#esLista'),/Primeros Auxilios.*Desactivada/);
assert.deepEqual(excepciones,[]);
console.log('Especialidades UI OK: catálogo, entrega en grupo, corrección, cursos, biblioteca, conflicto, permisos y móvil. Capturas: '+output);
}catch(e){console.error(await evaluate('document.body.innerText').catch(()=>''));await shot('error').catch(()=>{});console.error(excepciones,output);throw e;}finally{cerrar();}
