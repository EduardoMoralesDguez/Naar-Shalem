import {crearNodo as node} from './dom.js';
// Barra «12 de 30». Sin requisitos no hay porcentaje que mostrar.
export function crearAvance(cumplidos,total){
 const caja=node('div'),texto=node('span',total?`${cumplidos} de ${total}`:'Aún no hay requisitos');caja.className='avance';texto.className='avance-texto';caja.append(texto);
 if(total){const barra=node('div'),relleno=node('div');barra.className='barra';relleno.className='barra-relleno';relleno.style.width=Math.round(cumplidos/total*100)+'%';barra.setAttribute('aria-hidden','true');barra.append(relleno);caja.prepend(barra);}
 return caja;
}
