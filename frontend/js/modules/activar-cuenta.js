import {obtenerSupabase} from '../lib/supabase.js';
import {mensajeError} from '../lib/errores.js';
export const esActivacion=()=>new URLSearchParams(location.search).get('activar')==='1';
let guardando=false;
export function mostrarActivacion(sesion){
 let panel=document.getElementById('activarCuenta');
 if(!panel){panel=document.createElement('section');panel.id='activarCuenta';panel.className='activacion-cuenta';document.body.append(panel);}
 if(guardando)return;
 panel.innerHTML='<img src="img/logo-390.webp" alt="Naar-Shalem" width="72" height="72"><h1>Crea tu contraseña</h1>';
 if(!sesion){panel.innerHTML+='<p>Abre el enlace de tu invitación. Si ya venció, pide otro a la Directiva.</p><a href="./#login">Iniciar sesión</a>';return;}
 panel.innerHTML+='<form><label>Contraseña<input name="clave" type="password" autocomplete="new-password" minlength="8" required></label><label>Confirmar contraseña<input name="confirmacion" type="password" autocomplete="new-password" minlength="8" required></label><p role="status"></p><button class="boton-principal">Guardar y entrar</button></form>';
 panel.querySelector('form').onsubmit=async e=>{e.preventDefault();if(guardando)return;const form=e.target,status=form.querySelector('[role=status]');if(form.clave.value!==form.confirmacion.value){status.textContent='Las contraseñas no coinciden.';return;}
 guardando=true;form.querySelector('button').disabled=true;
 try{const cliente=obtenerSupabase(),{error}=await cliente.auth.updateUser({password:form.clave.value});if(error)throw error;const r=await cliente.rpc('cuenta_activada');if(r.error)throw r.error;location.replace(location.pathname+'#inicio');}
 catch(err){status.textContent=/password|contraseña/i.test(err.message||'')?'Usa una contraseña más segura y distinta a la anterior.':mensajeError(err);guardando=false;form.querySelector('button').disabled=false;}};
}
