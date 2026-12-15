import {obtenerSupabase} from '../lib/supabase.js';
import {ponerOjito} from '../lib/ojito.js';
import {mensajeError} from '../lib/errores.js';
import {pedirEnlace,errorEnlace} from './recuperar.js';
// Un enlace vencido vuelve con el error en el hash; se lee antes de que la biblioteca lo procese.
const enlaceVencido=/(^|[#&])error(_code)?=/.test(location.hash);
export function abrirActivacion(){history.replaceState(null,'',location.pathname+'?activar=1');}
if(enlaceVencido)abrirActivacion();
export const esActivacion=()=>new URLSearchParams(location.search).get('activar')==='1';
let guardando=false,claveGuardada=false;
export function mostrarActivacion(sesion){
 let panel=document.getElementById('activarCuenta');
 if(!panel){panel=document.createElement('section');panel.id='activarCuenta';panel.className='activacion-cuenta';document.body.append(panel);}
 const sirve=sesion&&!enlaceVencido;
 // Los avisos de sesión repiten esta llamada: no se borra lo que ya se escribió.
 if(guardando||(!sirve&&panel.querySelector('[name=correo]')))return;
 panel.innerHTML='<img src="img/logo-390.webp" alt="Naar-Shalem" width="72" height="72"><h1>Crea tu contraseña</h1>';
 // Con un enlace vencido no se usa la sesión que ya hubiera en el dispositivo: podría ser de otra persona.
 if(!sirve){
  panel.querySelector('h1').textContent='Este enlace ya no sirve';
  panel.innerHTML+='<form><div><label for="enlaceCorreo">Correo electrónico</label><input id="enlaceCorreo" name="correo" type="email" autocomplete="username" required></div><button class="boton-principal">Enviarme otro enlace</button></form><p role="status"></p><a class="enlace" href="./#login">Iniciar sesión</a>';
  const form=panel.querySelector('form'),estado=panel.querySelector('[role=status]'),boton=form.querySelector('button');
  form.onsubmit=async e=>{e.preventDefault();if(boton.disabled)return;boton.disabled=true;estado.textContent='';
   try{const texto=await pedirEnlace(form.correo.value);form.hidden=true;panel.querySelector('h1').textContent='Revisa tu correo';estado.className='enviado';estado.textContent=texto;}
   catch(error){estado.textContent=errorEnlace(error);}finally{boton.disabled=false;}};
  return;
 }
 panel.innerHTML+='<form><div><label for="activarClave">Contraseña (mínimo 8 caracteres)</label><div class="password-campo"><input id="activarClave" name="clave" type="password" autocomplete="new-password" minlength="8" required></div></div><div><label for="activarConfirmacion">Confirmar contraseña</label><div class="password-campo"><input id="activarConfirmacion" name="confirmacion" type="password" autocomplete="new-password" minlength="8" required></div></div><p role="status"></p><button class="boton-principal">Guardar y entrar</button></form>';
 panel.querySelectorAll('input').forEach(ponerOjito);
 panel.querySelector('form').onsubmit=async e=>{e.preventDefault();if(guardando)return;const form=e.target,status=form.querySelector('[role=status]');if(form.clave.value!==form.confirmacion.value){status.textContent='Las contraseñas no coinciden.';return;}
 guardando=true;form.querySelector('.boton-principal').disabled=true;
 try{const cliente=obtenerSupabase();
 // Si solo falló el segundo paso, reintentar no vuelve a cambiar la contraseña.
 if(!claveGuardada){const {error}=await cliente.auth.updateUser({password:form.clave.value});if(error)throw error;claveGuardada=true;form.clave.readOnly=form.confirmacion.readOnly=true;}
 const r=await cliente.rpc('cuenta_activada');if(r.error)throw r.error;location.replace(location.pathname+'#inicio');}
 catch(err){status.textContent=/password|contraseña/i.test(err.message||'')?'Usa una contraseña más segura y distinta a la anterior.':mensajeError(err);guardando=false;form.querySelector('.boton-principal').disabled=false;}};
}
