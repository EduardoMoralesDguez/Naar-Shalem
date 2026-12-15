import {crearNodo as node} from '../lib/dom.js';
import {crearFicha} from './ficha-salud.js';
import {telefonoLegible} from '../lib/campos.js';
import {mensajeError} from '../lib/errores.js';
import {leerPersonales,guardarPersonales,decidirCuenta,invitarCuenta} from '../services/personales.js';
export function limpiarPersonales(){document.getElementById('perfilPersonales')?.remove();}
// Mayoría de edad en el club: la fecha de hoy es la de México.
const esAdulto=fecha=>{if(!fecha)return false;const hoy=new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());return `${Number(fecha.slice(0,4))+18}${fecha.slice(4)}`<=hoy;};
export async function mostrarPersonales(id,rol,vigente,esDirectivo=false,aviso=''){
 limpiarPersonales();
 if(!['directiva','consejero','capitan'].includes(rol))return;
 const admin=rol==='directiva',bloque=node('section');bloque.id='perfilPersonales';bloque.className='tarjeta-panel personales';
 try{
 const datos=await leerPersonales(id);if(!vigente()||!datos)return;
 const conFicha=datos.version_salud!==undefined;
 if(conFicha)bloque.append(crearFicha(id,datos,admin,vigente));
 const titulo=node('h2','Datos personales');bloque.append(titulo);
 const form=node('form');form.id='personalesForm';const grid=node('div');grid.className='personales-grid';
 const tutor=[],campos=[['fecha_nacimiento','Fecha de nacimiento','date'],['correo_personal','Correo personal','email'],['telefono_personal','Teléfono personal (opcional)','tel'],['nombre_tutor','Padre, madre o tutor','text'],['telefono_tutor','Teléfono del tutor','tel']];
 for(const [nombre,titulo,tipo] of campos){const label=node('label',titulo);if(nombre.endsWith('_tutor'))tutor.push(label);
 if(admin){const input=node('input');input.name=nombre;
 input.type=tipo;input.maxLength=tipo==='tel'?20:tipo==='email'?254:150;if(tipo==='date'){input.min='1900-01-01';input.max=new Date().toLocaleDateString('en-CA');}
 input.value=datos[nombre]||'';label.append(input);
 }else label.append(node('strong',(tipo==='tel'?telefonoLegible(datos[nombre]):datos[nombre])||'Sin registrar'));grid.append(label);}
 // Los adultos no llevan tutor. El campo oculto conserva lo que ya estuviera guardado.
 const verTutor=fecha=>{for(const l of tutor)l.hidden=esDirectivo||esAdulto(fecha);};verTutor(datos.fecha_nacimiento);
 if(admin)grid.querySelector('[name=fecha_nacimiento]').onchange=e=>verTutor(e.target.value);
 form.append(grid);const estado=node('p');estado.setAttribute('role','status');form.append(estado);
 if(admin){const save=node('button','Guardar datos');save.className='boton-principal';form.append(save);let ocupado=false;
 form.onsubmit=async e=>{e.preventDefault();if(ocupado||!vigente())return;ocupado=true;save.disabled=true;
 // Antes de la migración 041 omitir el tipo de sangre lo borraría.
 try{await guardarPersonales(id,{...Object.fromEntries(new FormData(form)),...(conFicha?{}:{tipo_sangre:datos.tipo_sangre})});if(vigente()){estado.textContent='Datos guardados.';Object.assign(datos,Object.fromEntries(new FormData(form)));}}
 catch(err){if(vigente())estado.textContent=mensajeError(err);}finally{ocupado=false;save.disabled=false;}};}
 bloque.append(form);
 if(admin){const cuenta=node('section');cuenta.className='personales-cuenta';cuenta.append(node('h3','Cuenta de acceso'));const status=node('p',datos.cuenta_estado||'Sin cuenta');cuenta.append(status);if(aviso){const a=node('p',aviso);a.setAttribute('role','alert');cuenta.append(a);}const acciones=node('div');acciones.className='so-acciones';cuenta.append(acciones);bloque.append(cuenta);
 const accion=(texto,fn)=>{const b=node('button',texto);b.type='button';b.className='boton-volver';b.onclick=async()=>{if(!vigente())return;acciones.querySelectorAll('button').forEach(x=>x.disabled=true);try{if(await fn()!==true&&vigente())await mostrarPersonales(id,rol,vigente,esDirectivo);}catch(e){if(vigente())status.textContent=mensajeError(e,'No se pudo completar. Inténtalo de nuevo.');acciones.querySelectorAll('button').forEach(x=>x.disabled=false);}};acciones.append(b);};
 if(datos.cuenta_estado!=='Cuenta vinculada'){
 if(datos.cuenta_estado==='Invitación enviada'||datos.cuenta_estado==='Aprobada')accion(datos.cuenta_estado==='Aprobada'?'Enviar invitación':'Reenviar invitación',async()=>{await invitarCuenta(id);if(vigente())await mostrarPersonales(id,rol,vigente,esDirectivo,'Correo enviado a '+datos.correo_personal+'.');return true;});
 else{accion('Invitar a crear cuenta',async()=>{if(!datos.correo_personal)throw new Error('Guarda primero el correo personal.');if(!confirm('¿Enviar la invitación a '+datos.correo_personal+'?'))return;await decidirCuenta(id,true);
 // Ya quedó aprobada: si el envío falla, se repinta para ofrecer «Enviar invitación».
 try{await invitarCuenta(id);}catch(e){if(vigente())await mostrarPersonales(id,rol,vigente,esDirectivo,mensajeError(e,'No se pudo enviar la invitación. Inténtalo de nuevo.'));return true;}});accion('Rechazar cuenta',async()=>{if(confirm('¿Rechazar la cuenta? Su perfil se conserva.'))await decidirCuenta(id,false);});}
 }}
 if(vigente())document.getElementById('perfilPuntaje').before(bloque);
 }catch(e){if(vigente()&&e.code!=='42501'){bloque.append(node('p',mensajeError(e,'No se pudieron cargar estos datos.')));document.getElementById('perfilPuntaje').before(bloque);}}
}
