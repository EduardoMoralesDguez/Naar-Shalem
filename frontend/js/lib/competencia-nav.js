export function navegacionCompetencia(activa,interior=false){return `<nav class="pestanas cp-menu" aria-label="Competencia">${[['puntaje','Reuniones','#competencia/puntaje'],['resultados','Clasificación','#competencia/resultados'],['retos','Retos','#competencia/retos']].map(([id,nombre,ruta])=>{const contenido=nombre;return interior&&id!=='retos'?`<button class="cp-tarjeta" data-cp-tab="${id}" aria-pressed="${activa===id}">${contenido}</button>`:`<a class="cp-tarjeta" href="${ruta}" data-competencia-enlace="${id}" ${activa===id?'aria-current="page"':''}>${contenido}</a>`;}).join('')}</nav>`;}
export function permisosNavegacion(vista,perfil){vista.querySelectorAll('[data-competencia-enlace=admin],[data-competencia-enlace=cuotas],[data-cp-tab=admin]').forEach(e=>e.hidden=perfil?.rol!=='directiva');}

export function navegacionAdministracion(activa='criterios', botones=false) {
 const secciones=[['solicitudes','Solicitudes'],['asignaciones','Asignaciones'],['finanzas','Cuotas'],['criterios','Criterios'],['bitacora','Bitácora']];
 return secciones.map(([id,nombre])=>botones&&!['asignaciones','ciclos','solicitudes'].includes(id)?`<button data-cp-tab="${id}" aria-pressed="${activa===id}">${nombre}</button>`:`<a href="#administracion/${id}" data-admin-seccion="${id}" ${activa===id?'aria-current="page"':''}>${nombre}</a>`).join('');
}
