// Sección Clases (cuadernillo) en un navegador real.
import {abrirPortal} from './lib/portal.mjs';
import assert from 'node:assert/strict';
const uid=n=>`d0000000-0000-4000-8000-${String(n).padStart(12,'0')}`,cid=n=>`b0000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
const setup=`
const persona=(n,nombres,apellido,rol,unidad,clase)=>({id_usuario:'d0000000-0000-4000-8000-'+String(n).padStart(12,'0'),nombres,apellido,rol,unidad,clase,es_activo:true,es_directiva:rol==='directiva'});
window.fixture={actor:JSON.parse(localStorage.getItem('test-actor')||'null'),listener:null,llamadas:[],anio:2026,
 users:[persona(1,'Ezequiel','Morales','directiva',null,null),persona(2,'Laura','Mendoza','consejero','Jaspe','Amigo'),persona(3,'Daniel','Torres','capitan','Jaspe','Amigo'),persona(4,'Ana','Pérez','conquistador','Jaspe','Amigo'),persona(5,'Luis','Cruz','conquistador','Diamante','Compañero'),persona(6,'Sofía','Ramos','conquistador','Diamante',null)],
 clases:[{id:'b0000000-0000-4000-8000-000000000001',nombre:'Amigo',color:'#2454c6'},{id:'b0000000-0000-4000-8000-000000000002',nombre:'Compañero',color:'#c92a36'}],requisitos:[],avances:[],historial:[]};
const f=window.fixture;
f.emit=n=>{f.actor=n;localStorage.setItem('test-actor',JSON.stringify(n));f.listener('SIGNED_IN',{access_token:'token-'+n,user:{id:'auth-'+n}});};
const error=(code,message)=>{throw Object.assign(new Error(message),{code});};
const yo=()=>f.users[f.actor],nombre=id=>{const u=f.users.find(u=>u.id_usuario===id);return u.nombres+' '+u.apellido;};
const clase=id=>f.clases.find(c=>c.id===id),dirige=id=>yo().rol==='directiva'||yo().rol==='consejero'&&yo().clase===clase(id).nombre;
const exige=id=>{if(!dirige(id))error('42501','Solo el consejero de la clase o la Directiva cambian el cuadernillo.');};
const alumnos=id=>f.users.filter(u=>u.clase===clase(id).nombre&&['conquistador','capitan'].includes(u.rol));
const activos=id=>f.requisitos.filter(r=>r.id_clase===id);
const apunta=(accion,id_clase,datos)=>f.historial.unshift({id_clase,fecha:new Date().toISOString(),accion,autor:nombre(yo().id_usuario),datos});
const fecha=(r,u)=>f.avances.find(a=>a.requisito===r&&a.usuario===u)?.fecha||null;
const perdida=()=>{if(f.respuestaPerdida){f.respuestaPerdida=false;error('X','Failed to fetch');}};
f.rpc={
 clases_cuadernillo(){return f.clases.filter(c=>yo().rol==='directiva'||yo().clase===c.nombre).map(c=>({...c,requisitos:activos(c.id).length,alumnos:dirige(c.id)?alumnos(c.id).length:null}));},
 cuadernillo_clase({p_clase}){const d=dirige(p_clase),mio=alumnos(p_clase).includes(yo());if(!d&&!mio)error('42501','No tienes acceso a este cuadernillo.');
  return {...clase(p_clase),anio:f.anio,dirijo:d,soy_alumno:mio,requisitos:activos(p_clase).map(r=>({id:r.id,seccion:r.seccion,texto:r.texto,version:r.version,mio:mio?fecha(r.id,yo().id_usuario):null})),
   alumnos:d?alumnos(p_clase).map(u=>({id_usuario:u.id_usuario,nombre:nombre(u.id_usuario),unidad:u.unidad,avances:Object.fromEntries(activos(p_clase).filter(r=>fecha(r.id,u.id_usuario)).map(r=>[r.id,fecha(r.id,u.id_usuario)]))})):null,historial:d?f.historial.filter(h=>h.id_clase===p_clase):null};},
 cuadernillo_agregar({p_clase,p_seccion,p_requisitos}){exige(p_clase);const n=p_requisitos.filter(x=>!f.requisitos.some(r=>r.id===x.id));f.requisitos.push(...n.map(x=>({...x,id_clase:p_clase,seccion:p_seccion,version:1})));if(n.length)apunta('agregar',p_clase,{seccion:p_seccion,cuantos:n.length});perdida();return n.length;},
 cuadernillo_editar({p_id,p_version,p_seccion,p_texto}){const r=f.requisitos.find(r=>r.id===p_id);exige(r.id_clase);if(r.version!==p_version)error('40001','Otra persona cambió este requisito.');Object.assign(r,{seccion:p_seccion,texto:p_texto,version:r.version+1});return r.version;},
 cuadernillo_quitar({p_id}){const r=f.requisitos.find(r=>r.id===p_id);exige(r.id_clase);f.requisitos=f.requisitos.filter(x=>x!==r);apunta('quitar',r.id_clase,{requisito:r.texto});return null;},
 cuadernillo_ordenar({p_clase,p_ids}){exige(p_clase);if(p_ids.length!==activos(p_clase).length)error('40001','Otra persona cambió el cuadernillo.');const n=p_ids.map(id=>f.requisitos.find(r=>r.id===id));f.requisitos=[...f.requisitos.filter(r=>r.id_clase!==p_clase),...n];return null;},
 cuadernillo_avance({p_clase,p_fecha,p_marcar,p_quitar}){exige(p_clase);let marcados=0;for(const x of p_marcar)if(!fecha(x.requisito,x.usuario)){marcados++;f.avances.push({...x,fecha:p_fecha});}for(const x of p_quitar){f.avances=f.avances.filter(a=>!(a.requisito===x.requisito&&a.usuario===x.usuario));apunta('desmarcar',p_clase,{integrante:nombre(x.usuario),requisito:f.requisitos.find(r=>r.id===x.requisito).texto});}perdida();return {marcados,quitados:p_quitar.length};},
 cuadernillo_perfil({p_usuario}){const u=f.users.find(u=>u.id_usuario===p_usuario),c=f.clases.find(c=>c.nombre===u.clase);if(!c||!alumnos(c.id).includes(u)||(u!==yo()&&!dirige(c.id)))return null;return {id_clase:c.id,nombre:c.nombre,color:c.color,total:activos(c.id).length,cumplidos:activos(c.id).filter(r=>fecha(r.id,p_usuario)).length};},
 especialidades_visibles(){return [];},especialidades_en_curso(){return [];},
};`;
const {output,excepciones,dialogos,send,evaluate,waitFor,shot,texto,pulsar,ir,entrar,poner,enviar,marcar,cerrado,sinDesborde,escritorio,movil,cerrar}=await abrirPortal({nombre:'clases',puerto:8098,cdp:9238,setup,vista:'#vistaClases',dialogo:'claDialogo'});
const A=cid(1),alerta=t=>waitFor(`document.querySelector('#claDialogo [role=alert]').textContent.includes(${JSON.stringify(t)})`);
const requisitos=()=>evaluate("[...document.querySelectorAll('.cla-requisitos li .es-texto > span')].map(s=>s.textContent)");
const avisoDice=t=>waitFor(`document.getElementById('claAviso').textContent===${JSON.stringify(t)}`);
try{
// El consejero entra directo a su clase, vacía, y pega la lista completa.
await entrar(1);await evaluate("document.querySelector('[data-panel-ruta=clases]').click()");await waitFor("document.getElementById('claTitulo')?.textContent==='Amigo'");assert.equal(await evaluate("document.querySelector('[data-panel-ruta=clases]').getAttribute('aria-current')"),'page');
assert.match(await texto('#claCuerpo'),/Aún no hay requisitos/);await shot('vacio');
await pulsar('Agregar requisitos');await poner('seccion','Historia');await poner('requisitos','1. Tener 10 años.\n2) Leer el libro de la clase.\n\n• Aprender el voto.\nx');await enviar();await alerta('Revisa el requisito 4');
await poner('requisitos','1. Tener 10 años.\n2) Leer el libro de la clase.\n\n• Aprender el voto.');await shot('agregar');
// Se guardó, pero la respuesta se perdió: reintentar no duplica.
await evaluate('fixture.respuestaPerdida=true');await enviar();await alerta('No hay conexión');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('.cla-requisitos li').length===3");assert.deepEqual(await requisitos(),['Tener 10 años.','Leer el libro de la clase.','Aprender el voto.']);assert.equal(await evaluate('fixture.requisitos.length'),3);
await pulsar('Agregar requisitos');await poner('seccion','Naturaleza');await poner('requisitos','Conocer 10 árboles <b>locales</b>.');await enviar();await waitFor(cerrado+"&&document.querySelectorAll('.cla-requisitos').length===2");assert.equal((await requisitos())[3],'Conocer 10 árboles <b>locales</b>.');
// Marcar un requisito a varios.
await pulsar('Marcar: Tener 10 años.');await enviar();await alerta('No hay cambios');await marcar(uid(3));await marcar(uid(4));await shot('marcar-requisito');await enviar();await waitFor(cerrado);await avisoDice('Avance guardado.');assert.match(await texto('.cla-requisitos li'),/2 de 2 alumnos/);await shot('requisitos');
// Marcar por alumno. Quitar pide confirmación y solo se envía lo que cambió.
await ir('clases/'+A+'/alumnos',"document.querySelectorAll('#claAlumnos li').length===2");assert.match(await texto('#claAlumnos li:last-child'),/Ana Pérez.*Jaspe.*1 de 4/);await pulsar('Marcar avance de Ana Pérez');await waitFor("document.querySelectorAll('#claDialogo .elegir-fila').length===4");
await evaluate("[...document.querySelectorAll('#claDialogo .elegir-fila input')].slice(0,3).forEach(c=>c.click())");await shot('marcar-alumno');dialogos.length=0;await evaluate('fixture.respuestaPerdida=true');await enviar();await alerta('No hay conexión');await enviar();await waitFor(cerrado);await avisoDice('Avance guardado.');assert.match(dialogos[0],/1 avance que ya estaba marcado/);
const ultima=await evaluate("fixture.llamadas.filter(l=>l.nombre==='cuadernillo_avance').at(-1).datos");assert.equal(ultima.p_marcar.length,2);assert.equal(ultima.p_quitar.length,1);assert.match(await texto('#claAlumnos li:last-child'),/2 de 4/);await shot('alumnos');assert.match(await texto('.es-historial'),/Avance quitado a Ana Pérez/);
// Editar, ordenar y quitar.
await ir('clases/'+A,"document.getElementById('claOrganizar')");await pulsar('Editar cuadernillo');assert.equal(await evaluate("document.querySelector('[aria-label=\"Subir: Tener 10 años.\"]').disabled"),true);await pulsar('Bajar: Tener 10 años.');await avisoDice('Orden guardado.');assert.deepEqual((await requisitos()).slice(0,2),['Leer el libro de la clase.','Tener 10 años.']);await shot('organizar');
await pulsar('Editar: Aprender el voto.');await evaluate("fixture.requisitos.find(r=>r.texto==='Aprender el voto.').version=9");await poner('texto','Aprender el voto y la ley.');await enviar();await alerta('Alguien más cambió');await pulsar('Cancelar','#claDialogo');await pulsar('Editar: Aprender el voto.');await poner('texto','Aprender el voto y la ley.');await enviar();await waitFor(cerrado);await avisoDice('Requisito guardado.');
dialogos.length=0;await pulsar('Quitar: Leer el libro de la clase.');await avisoDice('Requisito quitado.');assert.match(dialogos[0],/1 alumno ya lo cumplió/);assert.equal((await requisitos()).length,3);await movil();await shot('organizar-movil');await sinDesborde('editar cuadernillo');await pulsar('Terminar');await shot('requisitos-movil');
// El alumno ve lo suyo, sin botones; su perfil muestra el avance.
await entrar(3);await ir('clases',"document.querySelectorAll('.cla-requisitos li').length===3");assert.equal(await evaluate("document.querySelectorAll('#claCuerpo button').length"),0);assert.match(await texto('.org-perfil-identidad'),/1 de 3/);assert.equal(await evaluate("document.querySelectorAll('[data-cumplido=true]').length"),1);await shot('alumno-movil');await sinDesborde('alumno');
await ir('perfil/'+uid(4),"!document.getElementById('perfilClase').hidden");assert.match(await texto('#perfilClase'),/Clase Amigo.*1 de 3/);await escritorio();await shot('perfil');await ir('perfil/'+uid(3),"!document.getElementById('vistaPerfil').hidden");assert.equal(await evaluate("document.getElementById('perfilClase').hidden"),true);
await ir('clases/'+cid(2),"document.getElementById('claCuerpo').textContent.includes('No tienes acceso')");
// Sin clase se explica. Directiva ve todas y puede capturar en cualquiera.
await entrar(5);await ir('clases',"document.getElementById('claCuerpo').textContent.includes('Aún no tienes clase')");
await entrar(0);await ir('clases',"document.querySelectorAll('#claLista .es-tarjeta').length===2");assert.match(await texto('#claLista'),/Amigo.*3 requisitos · 2 alumnos/);await shot('directiva');await evaluate("document.querySelectorAll('#claLista a')[1].click()");await waitFor("document.getElementById('claTitulo')?.textContent==='Compañero'");assert.equal(await evaluate("Boolean(document.querySelector('[href=\"#clases\"].boton-volver'))"),true);
// Salir con algo escrito pregunta antes.
await evaluate("window.preguntas=0;window.confirm=()=>{preguntas++;return false;}");await pulsar('Agregar requisitos');await poner('seccion','Historia');await evaluate("location.hash='inicio'");await waitFor("preguntas===1&&location.hash.startsWith('#clases')");assert.equal(await evaluate("document.getElementById('claDialogo').open"),true);
assert.deepEqual(excepciones,[]);
console.log('Clases UI OK: captura en lista, avance por requisito y por alumno, orden, conflicto, perfil, permisos y móvil. Capturas: '+output);
}catch(e){console.error(await evaluate('document.body.innerText').catch(()=>''));await shot('error').catch(()=>{});console.error(excepciones,output);throw e;}finally{cerrar();}
