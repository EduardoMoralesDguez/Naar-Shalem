let integrantes=new Map();
export function colorHex(valor){return /^#[0-9a-f]{6}$/i.test(valor||'')?valor:null;}
const normalizar=v=>String(v||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const clases=['amigo','companero','explorador','orientador','viajero','guia'];
export function claseIntegrante(id){return integrantes.get(id)?.clase||'Sin clase';}
export function ordenarPorClase(a,b){const ua={...integrantes.get(a.id_usuario),...a},ub={...integrantes.get(b.id_usuario),...b};const orden=u=>{const i=clases.indexOf(normalizar(u.clase));return i<0?99:i;};return orden(ua)-orden(ub)||String(ua.clase||'').localeCompare(ub.clase||'','es');}
// Primero el cargo (conquistadores y capitanes, consejeros, Directiva), luego la clase de Amigo a Guía y al final el nombre.
const CARGOS=['conquistador','capitan','subcapitan','consejero','directiva'];
export const ordenClase=nombre=>{const i=clases.indexOf(normalizar(nombre));return i<0?99:i;};
export function rangoCargo(u){if(u.es_directiva||u.rol==='directiva')return 2;return u.rol==='consejero'?1:CARGOS.includes(u.rol)?0:1;}
export function ordenarIntegrantes(a,b){const ua={...integrantes.get(a.id_usuario),...a},ub={...integrantes.get(b.id_usuario),...b};return rangoCargo(ua)-rangoCargo(ub)||ordenarPorClase(a,b)||String(ua.nombre||`${ua.nombres||''} ${ua.apellido||''}`).localeCompare(ub.nombre||`${ub.nombres||''} ${ub.apellido||''}`,'es');}
export function configurarColores(filas){integrantes=new Map(filas.map(u=>[u.id_usuario,u]));document.querySelectorAll('[data-color-integrante]').forEach(n=>colorearNombre(n,n.dataset.colorIntegrante));document.querySelectorAll('[data-avatar-integrante]').forEach(n=>colorearAvatar(n,n.dataset.avatarIntegrante));}
export function colorearNombre(nodo,id){nodo.dataset.colorIntegrante=id;nodo.style.color=(integrantes.get(id)?.es_directiva||integrantes.get(id)?.rol==='directiva')?'#111111':colorHex(integrantes.get(id)?.color_clase)||'';return nodo;}
export function colorearAvatar(nodo,id,datos=null){const u={...datos,...integrantes.get(id)};const sinUnidad=('unidad' in u)?!u.unidad||u.unidad==='Sin unidad':('id_unidad' in u&&!u.id_unidad);const color=u.rol==='directiva'||u.es_directiva||sinUnidad?'#111111':colorHex(u.color_clase)||'#302c9c';nodo.dataset.avatarIntegrante=id;nodo.style.backgroundColor=color;nodo.style.color='#ffffff';return nodo;}
