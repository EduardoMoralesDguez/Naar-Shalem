// Lo que depende del aparato: instalar la app y recibir notificaciones con ella cerrada.
import {registrarCelular,quitarCelular} from '../services/avisos.js';
const agente=navigator.userAgent;
export const esIphone=/iPhone|iPad|iPod/.test(agente)||navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1;
export const esCelular=esIphone||/Android/.test(agente);
// Desde iOS 26, Safari guarda Compartir dentro del botón de los tres puntos.
export const compartirEnMenu=esIphone&&Number(agente.match(/Version\/(\d+)/)?.[1])>=26;
export const instalada=()=>matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
const avisarCambio=()=>window.dispatchEvent(new Event('celular-cambio'));

let propuesta=null;
window.addEventListener('beforeinstallprompt',e=>{if(!esCelular||esIphone)return;e.preventDefault();propuesta=e;avisarCambio();});
window.addEventListener('appinstalled',()=>{propuesta=null;avisarCambio();});
export const sePuedeInstalar=()=>!instalada()&&(esIphone||Boolean(propuesta));
// Android muestra su propia ventana. En iPhone no existe: devuelve false y se enseñan los pasos.
export async function instalar(){
 if(!propuesta)return false;
 const p=propuesta;propuesta=null;await p.prompt();await p.userChoice;avisarCambio();return true;
}

export const recibeAvisos=()=>'serviceWorker' in navigator&&'PushManager' in window&&'Notification' in window;
export const avisosBloqueados=()=>recibeAvisos()&&Notification.permission==='denied';
const marca=id=>`naar-avisos-${id}`;
const recordar=(id,si)=>{try{if(si)localStorage.setItem(marca(id),'1');else localStorage.removeItem(marca(id));}catch{/* Sin almacenamiento se activa otra vez a mano. */}};
const queria=id=>{try{return localStorage.getItem(marca(id))==='1';}catch{return false;}};
const espera=(promesa,ms)=>Promise.race([promesa,new Promise((_,no)=>setTimeout(()=>no(new Error('No se pudieron activar las notificaciones. Inténtalo de nuevo.')),ms))]);
const suscripcion=async()=>recibeAvisos()?(await navigator.serviceWorker.getRegistration())?.pushManager.getSubscription()??null:null;
const aTexto=b=>btoa(String.fromCharCode(...new Uint8Array(b))).replaceAll('+','-').replaceAll('/','_').replace(/=+$/,'');
// En orden: salir de una cuenta y entrar a otra no se cruzan.
let cola=Promise.resolve();
const enOrden=tarea=>{const r=cola.then(tarea);cola=r.catch(()=>{});return r;};
async function suscribir(id,llave){
 const registro=await espera(navigator.serviceWorker.ready,10000);let s=await registro.pushManager.getSubscription();
 if(s&&aTexto(s.options.applicationServerKey)!==llave){await s.unsubscribe();s=null;}
 s??=await espera(registro.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:llave}),20000);
 const {endpoint,keys}=s.toJSON();await registrarCelular({direccion:endpoint,p256dh:keys.p256dh,auth:keys.auth});recordar(id,true);
}
// Primero el permiso: el navegador solo lo pide justo después de tocar el botón.
export async function activarAvisos(id,llave){
 const permiso=await Notification.requestPermission();
 if(permiso==='granted')await enOrden(()=>suscribir(id,llave));
 avisarCambio();return permiso==='granted';
}
export async function apagarAvisos(id){
 await enOrden(async()=>{const s=await suscripcion();if(s){await quitarCelular(s.endpoint);await s.unsubscribe();}recordar(id,false);});avisarCambio();
}
export const avisosActivos=async id=>recibeAvisos()&&Notification.permission==='granted'&&queria(id)&&Boolean(await suscripcion());
// Al entrar se renueva el registro de quien ya los tenía activos.
export async function renovarAvisos(id,llave){if(recibeAvisos()&&Notification.permission==='granted'&&queria(id))await enOrden(()=>suscribir(id,llave));}
// Al salir, este aparato deja de recibir lo de la cuenta aunque el servidor no responda.
export const soltarAvisos=conSesion=>espera(enOrden(async()=>{const s=await suscripcion();if(!s)return;if(conSesion)await espera(quitarCelular(s.endpoint),4000).catch(()=>{});await s.unsubscribe();}),6000).catch(()=>{});
