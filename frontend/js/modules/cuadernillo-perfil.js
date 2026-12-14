// Avance del cuadernillo en el perfil. El servidor responde vacío a quien no debe verlo.
import {crearNodo as node} from '../lib/dom.js';
import {crearAvance} from '../lib/avance.js';
import {obtenerCuadernilloPerfil} from '../services/clases.js';
const seccion=document.getElementById('perfilClase');
export function reiniciarCuadernilloPerfil(){seccion.hidden=true;seccion.replaceChildren();}
export async function cargarCuadernilloPerfil(id,vigente){
 try{
  const c=await obtenerCuadernilloPerfil(id);if(!vigente()||!c)return;
  const cabeza=node('div'),a=node('a','Ver cuadernillo');cabeza.className='cabeza-avance';a.className='enlace';a.href='#clases/'+c.id_clase;
  cabeza.append(node('h3','Clase '+c.nombre),a);seccion.replaceChildren(cabeza,crearAvance(c.cumplidos,c.total));seccion.hidden=false;
 }catch(error){console.error('Cuadernillo:',error);}
}
