// Solicitud del correo para crear una contraseña nueva. El enlace abre ?activar=1 (activar-cuenta.js).
import {obtenerSupabase} from '../lib/supabase.js';
import {mensajeError} from '../lib/errores.js';

const $=id=>document.getElementById(id);
let enviando=false;

export function mostrarAcceso(recuperar){
 const cambia=$('formRecuperar').hidden===recuperar;
 $('formLogin').hidden=recuperar;
 $('loginAyuda').hidden=recuperar;
 $('formRecuperar').hidden=!recuperar;
 $('recuperarVolver').hidden=!recuperar;
 $('tituloLogin').textContent=recuperar?'Recupera tu contraseña':'Inicia sesión';
 if(!recuperar||!cambia)return;
 $('recuperarCampos').hidden=false;
 $('recuperarEstado').textContent='';
 $('recuperarCorreo').value=$('loginCorreo').value.trim();
}

$('formRecuperar').addEventListener('submit',async e=>{
 e.preventDefault();
 if(enviando)return;
 const estado=$('recuperarEstado');
 enviando=true;$('botonRecuperar').disabled=true;estado.textContent='';
 try{
  const {error}=await obtenerSupabase().auth.resetPasswordForEmail($('recuperarCorreo').value.trim(),{redirectTo:location.origin+location.pathname+'?activar=1'});
  if(error)throw error;
  $('recuperarCampos').hidden=true;
  // No se confirma si el correo existe: el directorio de cuentas no es público.
  estado.textContent='Revisa tu correo. Si tiene una cuenta, te llegará un enlace para crear otra contraseña. Busca también en spam.';
 }catch(error){
  estado.textContent=error.status===429?'Espera un momento antes de pedir otro enlace.':mensajeError(error,'No se pudo enviar el correo. Inténtalo más tarde.');
 }finally{enviando=false;$('botonRecuperar').disabled=false;}
});
