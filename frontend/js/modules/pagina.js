// Página: quién es Directiva, cuentas, estado e historial. Solo el administrador; el servidor comprueba cada cambio.
import {crearNodo as node} from '../lib/dom.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {vacio} from '../lib/vacio.js';
import {fechaTexto} from '../lib/fechas.js';
import {mensajeError} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import * as servicio from '../services/pagina.js';

const con=(tag,clase,...hijos)=>{const e=node(tag);if(clase)e.className=clase;e.append(...hijos.filter(h=>h!=null&&h!==''));return e;};
const boton=(texto,fn,rotulo='',clase='boton-volver')=>{const b=con('button',clase,texto);b.type='button';b.onclick=fn;if(rotulo)b.setAttribute('aria-label',rotulo);return b;};
const marca=(texto,tono)=>con('span','te-marca te-'+tono,texto);
const contar=(n,uno,varios)=>`${n} ${n===1?uno:varios}`;
const ROLES={directiva:'Directiva',consejero:'Consejero',capitan:'Capitán',subcapitan:'Capitán',conquistador:'Conquistador'};

// Fechas en la hora del club: «Hoy, 9:12», «Ayer, 18:40», «13 dic, 12:30».
const zona={timeZone:'America/Mexico_City'},dia=f=>f.toLocaleDateString('en-CA',zona),anio=f=>dia(f).slice(0,4);
const hace=f=>Math.round((Date.parse(dia(new Date()))-Date.parse(dia(f)))/864e5);
const hora=f=>f.toLocaleTimeString('es-MX',{...zona,hour:'numeric',minute:'2-digit',hourCycle:'h23'});
function cuando(valor){
 const f=new Date(valor),d=hace(f);if(d===0)return 'Hoy, '+hora(f);if(d===1)return 'Ayer, '+hora(f);
 return f.toLocaleDateString('es-MX',{...zona,day:'numeric',month:'short',...(anio(f)===anio(new Date())?{}:{year:'numeric'})}).replaceAll(' de ',' ').replace('.','')+', '+hora(f);
}
function entro(valor,conHora=false){
 if(!valor)return 'Todavía no ha entrado';
 const f=new Date(valor),d=hace(f);return d===0?'Entró hoy'+(conHora?', '+hora(f):''):d===1?'Entró ayer':'Entró el '+fechaTexto(dia(f),anio(f)!==anio(new Date()));
}

const SECCIONES=[['directiva','Directiva'],['cuentas','Cuentas'],['estado','Estado'],['historial','Historial']];
const GRUPOS=[['','Todo'],['cargos','Cargos'],['cuentas','Cuentas'],['salud','Salud'],['dinero','Dinero'],['anios','Años']];
const vista=con('section','vista');vista.id='vistaPagina';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Página</h1><button id="paNombrar" class="boton-principal" type="button" hidden>Nombrar directivo</button></header><nav class="pestanas" aria-label="Página">${SECCIONES.map(([id,t])=>`<a href="#pagina/${id}" data-pa="${id}">${t}</a>`).join('')}</nav><p id="paEstado" role="status"></p><div id="paContenido"></div>`;
document.getElementById('aplicacion').append(vista);
const $=id=>document.getElementById(id),ventana=crearVentana(vista,'paginaVentana');
let revision=0,datos=null,seccion='directiva',filtro='',texto='',yo=null;

export function reiniciarPagina(){revision++;datos=null;yo=null;ventana.cerrar();$('paNombrar').hidden=true;$('paEstado').textContent='';$('paContenido').replaceChildren();}
export const puedeSalirPagina=()=>ventana.puedeSalir();
export async function abrirPagina(perfil,cual='directiva'){
 yo=perfil.id_usuario;seccion=cual||'directiva';filtro='';texto='';datos=null;
 for(const a of vista.querySelectorAll('[data-pa]')){if(a.dataset.pa===seccion)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');}
 $('paContenido').replaceChildren(con('p','cargando','Cargando…'));await cargar();
}
const LEER={directiva:servicio.leerDirectiva,cuentas:servicio.leerCuentas,historial:()=>servicio.leerHistorial(filtro),
 estado:async()=>{const [e,instalada]=await Promise.all([servicio.leerEstado(),servicio.versionInstalada().catch(()=>null)]);return {...e,instalada};}};
async function cargar(mensaje=''){
 const rev=++revision;
 try{const nuevos=await LEER[seccion]();if(rev!==revision)return;datos=nuevos;pintar();avisar(mensaje);}
 catch(error){
  if(rev!==revision)return;const t=mensajeError(error,'No se pudo abrir esta sección.');
  if(datos){avisar(t);return;}
  $('paContenido').replaceChildren(vacio('sinconexion',t,'',{texto:'Reintentar',alPulsar:()=>void cargar()}));
 }
}
alVolver(()=>{if(!vista.hidden&&datos&&!hayDialogo())return cargar();});
function avisar(t){$('paEstado').textContent=t;if(t)$('paEstado').scrollIntoView({block:'nearest'});}
const abrir=opciones=>ventana.abrir({alConflicto:()=>void cargar(),...opciones});
async function hacer(b,fn,mensaje){b.disabled=true;try{await fn();await cargar(mensaje);}catch(e){b.disabled=false;avisar(mensajeError(e));}}
function pintar(){$('paNombrar').hidden=seccion!=='directiva';$('paContenido').replaceChildren(...[{directiva,cuentas,estado,historial}[seccion]()].flat());}

const persona=(nombre,detalle,...chips)=>{
 const i=con('i','',nombre.split(/\s+/).filter(Boolean).map(p=>p[0]).slice(0,2).join('').toUpperCase());i.setAttribute('aria-hidden','true');
 return con('div','pa-persona',i,con('div','',con('strong','',nombre),...chips.filter(Boolean),detalle?con('small','',detalle):null));
};
const tu=id=>id===yo?marca('Tú','azul'):null;

// —— Directiva ——
function directiva(){
 const admins=datos.administradores,ids=new Set(admins.map(a=>a.id_usuario)),respaldo=admins.find(a=>!a.principal);
 $('paNombrar').onclick=nombrar;
 const filas=datos.directiva.map(d=>con('div','pa-fila',persona(d.nombre,d.cuenta||d.bloqueada?entro(d.entro,true):'Sin cuenta',tu(d.id_usuario),d.bloqueada?marca('Bloqueada','rojo'):null),ids.has(d.id_usuario)?null:boton('Quitar cargo',()=>quitar(d),'Quitar cargo a '+d.nombre)));
 const otros=admins.map(a=>con('div','pa-fila',persona(a.nombre,a.principal?'Principal':'Respaldo',tu(a.id_usuario)),!a.principal&&datos.principal?boton('Cambiar',elegirRespaldo,'Cambiar respaldo'):null));
 if(!respaldo){const p=persona('Sin respaldo','');p.classList.add('pa-nadie');p.firstChild.textContent='?';otros.push(con('div','pa-fila',p,datos.principal?boton('Elegir respaldo',elegirRespaldo):null));}
 return [con('section','te-caja te-oro',con('h2','','Directiva'),...filas),con('section','te-caja',con('h2','','Administradores de la página'),...otros)];
}
function nombrar(){
 const lista=datos.candidatos;
 if(!lista.length){avisar('No hay integrantes activos para nombrar.');return;}
 const elegir=campo('integrante','Integrante',{opciones:lista.map(c=>[c.id_usuario,`${c.nombre} · ${ROLES[c.rol]||c.rol}`]),valor:lista[0].id_usuario}),efecto=con('div','pa-efecto');
 const actual=()=>lista.find(c=>c.id_usuario===elegir.querySelector('select').value);
 const pinta=()=>{const c=actual(),deja=[c.unidad&&'la unidad '+c.unidad,c.clase&&'la clase '+c.clase].filter(Boolean).join(' y ');
  efecto.replaceChildren(con('p','',con('strong','','Podrá ver'),' fichas de salud, dinero y cuentas.'),...(deja?[con('p','',con('strong','','Dejará'),` ${deja}.`)]:[]));};
 elegir.querySelector('select').onchange=pinta;pinta();
 abrir({titulo:'Nombrar directivo',campos:[elegir,efecto],accion:'Nombrar',guardar:async()=>{const c=actual();await servicio.nombrar(c.id_usuario,c.version);void cargar(c.nombre+' ya es parte de la Directiva.');}});
}
function quitar(d){
 abrir({titulo:'Quitar cargo a '+d.nombre,campos:[campo('rol','Nuevo cargo',{opciones:[['consejero','Consejero'],['conquistador','Conquistador']],valor:'consejero'})],accion:'Quitar cargo',peligro:true,
  guardar:async f=>{await servicio.quitarCargo(d.id_usuario,d.version,f.elements.rol.value);void cargar(d.nombre+' ya no es parte de la Directiva.');}});
}
function elegirRespaldo(){
 const actual=datos.administradores.find(a=>!a.principal),lista=datos.directiva.filter(d=>d.id_usuario!==yo&&d.cuenta).map(d=>[d.id_usuario,d.nombre]);
 if(!lista.length){avisar('Nombra primero a otro directivo con cuenta.');return;}
 if(actual)lista.push(['','Sin respaldo']);
 abrir({titulo:actual?'Cambiar respaldo':'Elegir respaldo',campos:[campo('directivo','Directivo',{opciones:lista,valor:actual?.id_usuario||lista[0][0]}),con('p','','Tendrá la sección «Página» igual que tú.')],accion:actual?'Guardar':'Elegir',
  guardar:async f=>{await servicio.elegirRespaldo(f.elements.directivo.value||null);void cargar('Respaldo guardado.');}});
}

// —— Cuentas ——
const simple=t=>t.normalize('NFD').replace(/\p{M}/gu,'').toLocaleLowerCase('es');
function cuentas(){
 const pasa={'':()=>true,sesion:c=>c.dispositivos>0,bloqueadas:c=>c.bloqueada},lista=con('div','');
 const buscar=node('input');buscar.type='search';buscar.placeholder='Buscar integrante';buscar.setAttribute('aria-label','Buscar integrante');buscar.value=texto;
 const filtros=con('div','te-filtros',...[['','Todas'],['sesion','Con sesión'],['bloqueadas','Bloqueadas']].map(([id,t])=>{const b=boton(`${t} ${datos.filter(pasa[id]).length}`,()=>{filtro=id;for(const x of filtros.children)x.setAttribute('aria-pressed',String(x===b));llenar();},'','te-filtro');b.setAttribute('aria-pressed',String(filtro===id));return b;}));
 const llenar=()=>{
  const ver=datos.filter(c=>pasa[filtro](c)&&simple(c.nombre).includes(simple(texto.trim())));
  lista.replaceChildren(...(ver.length?ver.map(filaCuenta):[con('p','te-nadie','Nadie en esta lista.')]));
 };
 buscar.oninput=()=>{texto=buscar.value;llenar();};llenar();
 return con('section','te-caja te-oro',buscar,filtros,lista);
}
function filaCuenta(c){
 const detalle=[ROLES[c.rol]||c.rol,c.dispositivos?contar(c.dispositivos,'dispositivo','dispositivos'):'',entro(c.entro)].filter(Boolean).join(' · ');
 // A uno mismo y al administrador principal no se les cierra ni bloquea desde aquí.
 const acciones=c.id_usuario===yo||c.principal?[]:c.bloqueada?[boton('Desbloquear',e=>void hacer(e.currentTarget,()=>servicio.bloquear(c.id_usuario,false),`${c.nombre} ya puede entrar.`),'Desbloquear a '+c.nombre)]:
  [c.dispositivos?boton('Cerrar sesiones',e=>{if(confirm(`¿Cerrar las sesiones de ${c.nombre}? Podrá volver a entrar con su contraseña.`))void hacer(e.currentTarget,()=>servicio.cerrarSesiones(c.id_usuario),`Se cerraron las sesiones de ${c.nombre}.`);},'Cerrar sesiones de '+c.nombre):null,
   c.protegida?null:boton('Bloquear',()=>bloquear(c),'Bloquear a '+c.nombre)];
 const fila=con('div','pa-fila pa-cuenta',persona(c.nombre,detalle,tu(c.id_usuario)),c.bloqueada?marca('Bloqueada','rojo'):null,acciones.some(Boolean)?con('div','te-acciones',...acciones):null);
 fila.dataset.cuenta=c.id_usuario;return fila;
}
function bloquear(c){
 abrir({titulo:'Bloquear a '+c.nombre,campos:[con('p','','Se cierran sus sesiones y no podrá entrar. Sus datos se conservan.')],accion:'Bloquear',peligro:true,espera:'Bloqueando…',
  guardar:async()=>{await servicio.bloquear(c.id_usuario,true);void cargar(`La cuenta de ${c.nombre} quedó bloqueada.`);}});
}

// —— Estado ——
// Límites del plan gratuito de Supabase.
const MB=1048576,LIMITES={datos:500*MB,fotos:1024*MB};
const tarjeta=(titulo,chip,filas,...mas)=>con('section','te-caja',con('div','te-cabecera',con('div','',con('h2','',titulo)),chip),con('dl','pa-datos',...filas.flatMap(([t,v])=>[con('dt','',t),con('dd','',String(v))])),...mas);
const megas=b=>`${Math.max(b?1:0,Math.round(b/MB))} MB`;
function haceCuanto(v){if(!v)return 'Nunca';const m=Math.max(0,Math.floor((Date.now()-Date.parse(v))/6e4));return m<1?'Ahora':m<60?`Hace ${m} min`:cuando(v);}
function estado(){
 const {avisos:a,correos:c,espacio:e,version,instalada}=datos,p=c.pendientes;
 const ver=x=>{const l=con('a','boton-volver','Ver cuenta');l.href='#perfil/'+x.id_usuario;l.setAttribute('aria-label','Ver cuenta de '+x.nombre);return l;};
 const uso=Math.max(e.datos/LIMITES.datos,e.fotos/LIMITES.fotos),avance=Math.min(100,Math.round(uso*100)),barra=con('div','te-barra',node('i'));barra.firstChild.style.width=avance+'%';
 for(const [k,v] of Object.entries({role:'progressbar','aria-label':'Espacio usado','aria-valuemin':0,'aria-valuemax':100,'aria-valuenow':avance}))barra.setAttribute(k,v);
 const numero=v=>String(v||'').slice(0,3)||'—',alDia=!instalada?.base||numero(version)>=numero(instalada.base);
 return con('div','pa-estado',
  tarjeta('Notificaciones',a.al_dia?marca('✓ Funcionando','verde'):marca(a.visto?'Sin respuesta':'Sin configurar','rojo'),[['Última revisión',haceCuanto(a.visto)],['Enviadas hoy',a.enviados],['Con fallas hoy',a.fallas],['Dispositivos activos',a.dispositivos]]),
  tarjeta('Correos',p.length?marca(p.length+' sin enviar','rojo'):marca('✓ Enviados','verde'),[['Última invitación',c.ultimo?cuando(c.ultimo):'Ninguna'],['Enviadas este mes',c.mes],...(p.length===1?[['Sin enviar',p[0].nombre]]:[])],
   p.length===1?con('div','te-acciones',ver(p[0])):p.length?con('div','',...p.map(x=>con('div','pa-fila',con('strong','',x.nombre),ver(x)))):null),
  tarjeta('Espacio',uso<.8?marca('✓ Con espacio','verde'):marca(uso<1?'Casi lleno':'Lleno','rojo'),[['Datos',megas(e.datos)+' de 500 MB'],['Fotos',megas(e.fotos)+' de 1 GB']],barra),
  tarjeta('Versión',alDia?marca('✓ Al día','verde'):marca(`Falta la ${numero(instalada.base)}`,'rojo'),[['Página',instalada?.fecha?fechaTexto(instalada.fecha):'—'],['Base de datos',numero(version)]]));
}

// —— Historial ——
function historial(){
 const filtros=con('div','te-filtros',...GRUPOS.map(([id,t])=>{const b=boton(t,()=>{filtro=id;for(const x of filtros.children)x.setAttribute('aria-pressed',String(x===b));void cargar();},'','te-filtro');b.setAttribute('aria-pressed',String(filtro===id));return b;}));
 const filas=datos.hechos.map(h=>{const t=con('time','',cuando(h.fecha));t.dateTime=h.fecha;return con('div','pa-fila pa-hecho',t,con('strong','',h.texto),con('span','',h.autor||'Supabase'));});
 const mas=datos.mas?boton('Ver más',async e=>{
  const b=e.currentTarget,rev=revision;b.disabled=true;
  try{const otros=await servicio.leerHistorial(filtro,datos.hechos.at(-1).fecha);if(rev!==revision)return;datos={mas:otros.mas,hechos:[...datos.hechos,...otros.hechos]};pintar();}
  catch(x){b.disabled=false;avisar(mensajeError(x));}
 }):null;
 return con('section','te-caja te-oro',filtros,...(filas.length?filas:[con('p','te-nadie','Aún no hay movimientos.')]),mas?con('div','te-centro',mas):null);
}
