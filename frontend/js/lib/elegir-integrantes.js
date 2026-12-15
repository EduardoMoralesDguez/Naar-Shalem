import {crearNodo as node} from './dom.js';
// Lista para marcar varios integrantes, con filtros por unidad y clase. Lo marcado se conserva al filtrar.
// detalles: texto propio de cada fila en lugar de unidad y clase.
export function elegirIntegrantes(usuarios,{marcados=[],bloqueados=new Map(),detalles=new Map(),alCambiar=()=>{}}={}){
 const elegidos=new Set(marcados),caja=node('div');caja.className='elegir';
 const opciones=clave=>[...new Set(usuarios.map(u=>u[clave]).filter(Boolean))].sort((a,b)=>a.localeCompare(b,'es'));
 const filtro=(titulo,clave)=>{const l=node('label',titulo),s=node('select');s.append(new Option('Todas',''),...opciones(clave).map(x=>new Option(x,x)));l.append(s);l.hidden=opciones(clave).length<2;return [l,s];};
 const [lu,unidad]=filtro('Unidad','unidad'),[lc,clase]=filtro('Clase','clase');
 const lb=node('label','Buscar'),buscar=node('input');buscar.type='search';lb.append(buscar);
 const filtros=node('div');filtros.className='elegir-filtros';filtros.append(lu,lc,lb);
 const barra=node('div'),todos=node('button','Marcar los que se ven'),cuenta=node('span');barra.className='elegir-barra';todos.type='button';todos.className='enlace';cuenta.setAttribute('role','status');barra.append(cuenta,todos);
 const lista=node('div');lista.className='elegir-lista';lista.setAttribute('role','group');lista.setAttribute('aria-label','Integrantes');
 const nombre=u=>`${u.nombres} ${u.apellido}`.trim();
 const visibles=()=>{const t=buscar.value.trim().toLocaleLowerCase('es');return usuarios.filter(u=>(!unidad.value||u.unidad===unidad.value)&&(!clase.value||u.clase===clase.value)&&nombre(u).toLocaleLowerCase('es').includes(t));};
 const contar=()=>{cuenta.textContent=elegidos.size===1?'1 elegido':`${elegidos.size} elegidos`;alCambiar(elegidos.size);};
 const pintar=()=>{const v=visibles();
  lista.replaceChildren(...v.map(u=>{const id=u.id_usuario,l=node('label'),c=node('input'),texto=node('span'),nota=bloqueados.get(id);
   l.className='elegir-fila';c.type='checkbox';c.value=id;c.checked=elegidos.has(id);c.disabled=Boolean(nota);c.onchange=()=>{c.checked?elegidos.add(id):elegidos.delete(id);contar();};
   texto.append(node('strong',nombre(u)),node('small',nota||detalles.get(id)||[u.unidad||'Sin unidad',u.clase||'Sin clase'].join(' · ')));l.append(c,texto);return l;}));
  if(!v.length)lista.append(node('p','Nadie coincide con ese filtro.'));
  todos.disabled=!v.some(u=>!bloqueados.has(u.id_usuario));};
 // Filtrar no es un cambio por guardar.
 filtros.addEventListener('input',e=>{e.stopPropagation();pintar();});
 todos.onclick=()=>{for(const u of visibles())if(!bloqueados.has(u.id_usuario))elegidos.add(u.id_usuario);pintar();contar();caja.dispatchEvent(new Event('input',{bubbles:true}));};
 caja.append(filtros,barra,lista);pintar();contar();
 return {caja,elegidos:()=>[...elegidos]};
}
