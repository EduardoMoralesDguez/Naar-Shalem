import {crearNodo as node} from '../lib/dom.js';
import {telefonoLegible} from '../lib/campos.js';
import {mensajeError} from '../lib/errores.js';
import {icono} from '../lib/iconos.js';
import {PARENTESCOS,ESTADOS,pildoras,sangreLegible} from '../lib/ficha.js';
import {leerPersonales,guardarPersonales,decidirCuenta,invitarCuenta} from '../services/personales.js';
export function limpiarPersonales(){for(const id of ['perfilPersonales','perfilSaludResumen'])document.getElementById(id)?.remove();}
// Mayoría de edad en el club: la fecha de hoy es la de México.
const esAdulto=fecha=>{if(!fecha)return false;const hoy=new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());return `${Number(fecha.slice(0,4))+18}${fecha.slice(4)}`<=hoy;};
const dia=valor=>new Date(valor).toLocaleDateString('es-MX',{day:'numeric',month:'long',year:'numeric'});
const llamar=(telefono,texto)=>{const a=node('a',texto);a.href='tel:'+String(telefono).replace(/[^+0-9]/g,'');return a;};

// Consejero y capitán: solo lo urgente (el servidor no envía nada más).
function saludUrgente(datos){
 const caja=node('section');caja.id='perfilSaludResumen';caja.className='tarjeta-panel salud-resumen';
 const marca=node('span');marca.className='salud-icono';marca.append(icono('salud'));
 const grid=node('dl');grid.className='ficha-grid';
 const dato=(titulo,valor,alerta)=>{const f=node('div');if(valor==null)f.dataset.tipo='falta';else if(alerta&&valor)f.dataset.tipo='alerta';f.append(node('dt',titulo));const dd=node('dd');if(valor instanceof Node)dd.append(valor);else dd.textContent=valor==null?'Sin registrar':valor||'No';f.append(dd);grid.append(f);};
 dato('Alergias',datos.alergias,true);dato('Alergia a medicamentos',datos.alergia_medicamentos,true);dato('Tipo de sangre',sangreLegible(datos.tipo_sangre)??null);
 if(datos.emergencia_telefono){const t=node('span');t.append(llamar(datos.emergencia_telefono,telefonoLegible(datos.emergencia_telefono)));if(datos.parentesco)t.append(' · '+datos.parentesco);dato('Teléfono de emergencia',t);}
 else dato('Teléfono de emergencia',null);
 caja.append(marca,node('h2','Salud'),grid);return caja;
}
// Directiva: estado de la ficha y lo urgente; la ficha completa está en su propia pantalla.
function saludResumen(id,datos){
 const caja=node('section');caja.id='perfilSaludResumen';caja.className='tarjeta-panel salud-resumen';
 const marca=node('span');marca.className='salud-icono';marca.append(icono('salud'));
 const texto=node('div'),linea=node('p'),estado=node('span');
 const registrada=datos.version_salud>0&&datos.salud_actualizada_en;
 estado.className='insignia';estado.dataset.estado=datos.ficha_completa?'completa':registrada?'incompleta':'falta';estado.textContent=datos.ficha_completa?'Completa':registrada?'Incompleta':'Sin registrar';
 linea.append(estado);if(registrada)linea.append(node('span',(datos.salud_origen==='solicitud'?'Llenada en la solicitud el ':'Actualizada el ')+dia(datos.salud_actualizada_en)));
 texto.append(node('h2','Ficha de salud'),linea);
 const ir=node('a',datos.ficha_completa?'Ver ficha de salud':'Completar ficha de salud');ir.className='boton-principal';ir.href='#ficha/'+id;ir.id='perfilVerFicha';
 const alertas=node('div');alertas.className='alertas';
 if(datos.alergias)alertas.append(node('span','Alergia: '+datos.alergias));
 if(datos.alergia_medicamentos)alertas.append(node('span','Alergia a medicamento: '+datos.alergia_medicamentos));
 for(const n of alertas.children)n.className='alerta';
 if(datos.tipo_sangre){const s=node('span','Sangre '+sangreLegible(datos.tipo_sangre));s.className='dato';alertas.append(s);}
 caja.append(marca,texto,ir);if(alertas.children.length)caja.append(alertas);return caja;
}

function campoTexto(nombre,titulo,valor,{tipo='text',max=150,opcional=false,ayuda}={}){
 const l=node('label'),t=node('span',titulo);if(opcional)t.append(' ',node('small','(opcional)'));
 const i=node('input');i.name=nombre;i.type=tipo;i.value=valor||'';
 if(tipo==='tel')i.maxLength=20;else if(tipo==='email')i.maxLength=254;else if(tipo!=='date')i.maxLength=max;
 if(tipo==='date'){i.min='1900-01-01';i.max=new Date().toLocaleDateString('en-CA');}
 if(ayuda)Object.assign(i,ayuda);l.append(t,i);return l;
}
function campoLista(nombre,titulo,valor,opciones,vacio='Elige'){
 const l=node('label'),s=node('select');s.name=nombre;s.append(new Option(vacio,''));
 for(const o of (valor&&!opciones.includes(valor)?[valor,...opciones]:opciones))s.append(new Option(o,o));s.value=valor||'';l.append(node('span',titulo),s);return l;
}
const grupo=(...hijos)=>{const g=node('div');g.className='personales-grid';g.append(...hijos);return g;};

export async function mostrarPersonales(id,rol,vigente,esDirectivo=false,aviso=''){
 limpiarPersonales();
 if(!['directiva','consejero','capitan'].includes(rol))return;
 const admin=rol==='directiva';
 const destino=()=>document.getElementById('perfilPuntaje');
 try{
 const datos=await leerPersonales(id);if(!vigente()||!datos)return;
 if(!admin){destino().before(saludUrgente(datos));return;}
 const bloque=node('section');bloque.id='perfilPersonales';bloque.className='tarjeta-panel personales';
 bloque.append(node('h2','Datos personales'));
 const form=node('form');form.id='personalesForm';
 const adulto=()=>esDirectivo||esAdulto(form.elements.fecha_nacimiento?.value);
 const tituloTutor=node('h3');
 const nombreTutor=campoTexto('nombre_tutor','',datos.nombre_tutor);
 const ponerTutor=()=>{tituloTutor.textContent=adulto()?'Contacto de emergencia':'Tutor y emergencia';nombreTutor.querySelector('span').textContent=adulto()?'Nombre':'Padre, madre o tutor';};
 const bautizo=node('fieldset');bautizo.className='sino';bautizo.append(node('legend','¿Está bautizado?'),pildoras('bautizado',[['si','Sí'],['no','No']],datos.bautizado??null,'sino-opciones'));
 form.append(
  grupo(campoTexto('fecha_nacimiento','Fecha de nacimiento',datos.fecha_nacimiento,{tipo:'date'}),campoTexto('correo_personal','Correo personal',datos.correo_personal,{tipo:'email',opcional:true}),
   campoTexto('telefono_personal','Teléfono personal',datos.telefono_personal,{tipo:'tel',opcional:true}),campoTexto('telefono_casa','Teléfono de casa',datos.telefono_casa,{tipo:'tel',opcional:true})),
  tituloTutor,grupo(nombreTutor,campoLista('parentesco','Parentesco',datos.parentesco,PARENTESCOS),campoTexto('telefono_tutor','Teléfono del tutor o de emergencia',datos.telefono_tutor,{tipo:'tel'})),
  node('h3','Domicilio'),grupo(campoTexto('domicilio_calle','Calle y número',datos.domicilio_calle,{max:200}),campoTexto('domicilio_ciudad','Ciudad',datos.domicilio_ciudad,{max:100}),
   campoLista('domicilio_estado','Estado',datos.domicilio_estado,ESTADOS),campoTexto('domicilio_cp','Código postal',datos.domicilio_cp,{ayuda:{maxLength:5,inputMode:'numeric',pattern:'[0-9]{5}'}})),
  node('h3','Iglesia'),grupo(bautizo,campoTexto('iglesia','Iglesia de membresía',datos.iglesia,{opcional:true})));
 ponerTutor();form.elements.fecha_nacimiento.addEventListener('change',ponerTutor);
 const estado=node('p');estado.setAttribute('role','status');const save=node('button','Guardar datos');save.className='boton-principal';form.append(estado,save);
 let ocupado=false;
 form.onsubmit=async e=>{e.preventDefault();if(ocupado||!vigente())return;if(!form.reportValidity())return;ocupado=true;save.disabled=true;estado.textContent='';
  const nuevos=Object.fromEntries(new FormData(form));
  try{await guardarPersonales(id,nuevos);if(vigente()){estado.textContent='Datos guardados.';Object.assign(datos,nuevos);}}
  catch(err){if(vigente())estado.textContent=mensajeError(err);}finally{ocupado=false;save.disabled=false;}};
 bloque.append(form);
 const cuenta=node('section');cuenta.className='personales-cuenta';cuenta.append(node('h3','Cuenta de acceso'));const status=node('p',datos.cuenta_estado||'Sin cuenta');cuenta.append(status);if(aviso){const a=node('p',aviso);a.setAttribute('role','alert');cuenta.append(a);}const acciones=node('div');acciones.className='so-acciones';cuenta.append(acciones);bloque.append(cuenta);
 const accion=(texto,fn)=>{const b=node('button',texto);b.type='button';b.className='boton-volver';b.onclick=async()=>{if(!vigente())return;acciones.querySelectorAll('button').forEach(x=>x.disabled=true);try{if(await fn()!==true&&vigente())await mostrarPersonales(id,rol,vigente,esDirectivo);}catch(e){if(vigente())status.textContent=mensajeError(e,'No se pudo completar. Inténtalo de nuevo.');acciones.querySelectorAll('button').forEach(x=>x.disabled=false);}};acciones.append(b);};
 if(!['Cuenta vinculada','Bloqueada'].includes(datos.cuenta_estado)){
  if(datos.cuenta_estado==='Invitación enviada'||datos.cuenta_estado==='Falta crear su contraseña'||datos.cuenta_estado==='Aprobada')accion(datos.cuenta_estado==='Aprobada'?'Enviar invitación':'Reenviar invitación',async()=>{await invitarCuenta(id);if(vigente())await mostrarPersonales(id,rol,vigente,esDirectivo,'Correo enviado a '+datos.correo_personal+'.');return true;});
  else if(!datos.correo_personal)status.textContent=(datos.cuenta_estado||'Sin cuenta')+' · Sin correo para invitarlo';
  else{accion('Invitar a crear cuenta',async()=>{if(!confirm('¿Enviar la invitación a '+datos.correo_personal+'?'))return;await decidirCuenta(id,true);
  // Ya quedó aprobada: si el envío falla, se repinta para ofrecer «Enviar invitación».
  try{await invitarCuenta(id);}catch(e){if(vigente())await mostrarPersonales(id,rol,vigente,esDirectivo,mensajeError(e,'No se pudo enviar la invitación. Inténtalo de nuevo.'));return true;}});accion('Rechazar cuenta',async()=>{if(confirm('¿Rechazar la cuenta? Su perfil se conserva.'))await decidirCuenta(id,false);});}
 }
 if(vigente()){destino().before(saludResumen(id,datos));destino().before(bloque);}
 }catch(e){if(vigente()&&e.code!=='42501'){const bloque=node('section');bloque.id='perfilPersonales';bloque.className='tarjeta-panel personales';bloque.append(node('p',mensajeError(e,'No se pudieron cargar estos datos.')));destino().before(bloque);}}
}
