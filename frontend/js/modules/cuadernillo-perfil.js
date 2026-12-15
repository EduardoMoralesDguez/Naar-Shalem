// Clase en el perfil: avance del cuadernillo y clases terminadas. El servidor responde vacío a quien no debe verlo.
import {crearNodo as node} from '../lib/dom.js';
import {crearAvance} from '../lib/avance.js';
import {fechaInsignia as fechaLarga} from '../lib/insignia.js';
import {obtenerCuadernilloPerfil,clasesTerminadas} from '../services/clases.js';
const seccion=document.getElementById('perfilClase');
const fallo=(que,vacio)=>error=>{console.error(que,error);return vacio;};
export function reiniciarCuadernilloPerfil(){seccion.hidden=true;seccion.replaceChildren();}
export async function cargarCuadernilloPerfil(id,vigente){
 const [c,terminadas]=await Promise.all([obtenerCuadernilloPerfil(id).catch(fallo('Cuadernillo:',null)),clasesTerminadas(id).catch(fallo('Clases terminadas:',[]))]);
 if(!vigente()||(!c&&!terminadas.length))return;
 const partes=[];
 if(c){const cabeza=node('div'),a=node('a','Ver cuadernillo');cabeza.className='cabeza-avance';a.className='enlace';a.href='#clases/'+c.id_clase;cabeza.append(node('h3','Clase '+c.nombre),a);partes.push(cabeza,crearAvance(c.cumplidos,c.total));}
 if(terminadas.length){
  const ul=node('ul');ul.className='perfil-terminadas';
  ul.append(...terminadas.map(t=>{const li=node('li'),punto=node('span'),texto=node('span');punto.className='cla-punto';if(/^#[0-9a-f]{6}$/i.test(t.color||''))punto.style.background=t.color;
   texto.append(node('strong',t.nombre),node('small','Investidura: '+fechaLarga(t.fecha)));li.append(punto,texto);return li;}));
  partes.push(node('h3','Clases terminadas'),ul);
 }
 seccion.replaceChildren(...partes);seccion.hidden=false;
}
