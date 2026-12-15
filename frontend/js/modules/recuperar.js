// Solicitud del correo para crear una contraseña nueva. El enlace abre ?activar=1 (activar-cuenta.js).
import {obtenerSupabase} from '../lib/supabase.js';
import {mensajeError} from '../lib/errores.js';

const $=id=>document.getElementById(id);
let enviando=false;
// La usan «Olvidé mi contraseña» y la pantalla de enlace vencido. Devuelve el texto que se muestra.
export async function pedirEnlace(correo){
 const {error}=await obtenerSupabase().auth.resetPasswordForEmail(correo.trim(),{redirectTo:location.origin+location.pathname+'?activar=1'});
 if(error)throw error;
 // No se confirma si el correo existe: el directorio de cuentas no es público.
 return 'Si ese correo tiene cuenta, recibirá un enlace. Revisa también el correo no deseado.';
}
export const errorEnlace=error=>error.status===429?'Espera un momento antes de pedir otro enlace.':mensajeError(error,'No se pudo enviar el correo. Inténtalo más tarde.');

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
  const texto=await pedirEnlace($('recuperarCorreo').value);
  $('recuperarCampos').hidden=true;
  estado.textContent=texto;
 }catch(error){
  estado.textContent=errorEnlace(error);
 }finally{enviando=false;$('botonRecuperar').disabled=false;}
});
