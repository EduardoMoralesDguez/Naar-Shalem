export function navegacionCompetencia(activa,interior=false){return `<nav class="cp-menu" aria-label="Competencia">${[['puntaje','Reuniones','✓','#competencia/puntaje'],['resultados','Clasificación','♜','#competencia/resultados']].map(([id,nombre,icono,ruta])=>{const contenido=`<span aria-hidden="true">${icono}</span><strong>${nombre}</strong>`;return interior&&!['asistencias','cuotas'].includes(id)?`<button class="cp-tarjeta" data-cp-tab="${id}" aria-pressed="${activa===id}">${contenido}</button>`:`<a class="cp-tarjeta" href="${ruta}" data-competencia-enlace="${id}" ${activa===id?'aria-current="page"':''}>${contenido}</a>`;}).join('')}</nav>`;}
export function permisosNavegacion(vista,perfil){vista.querySelectorAll('[data-competencia-enlace=admin],[data-competencia-enlace=cuotas],[data-cp-tab=admin]').forEach(e=>e.hidden=perfil?.rol!=='directiva');}

export function navegacionAdministracion(activa='criterios', botones=false) {
 const secciones=[['criterios','Criterios'],['bitacora','Bitácora'],['finanzas','Historial financiero'],['asignaciones','Asignaciones']];
 return secciones.map(([id,nombre])=>botones&&!['asignaciones','ciclos'].includes(id)?`<button data-cp-tab="${id}" aria-pressed="${activa===id}">${nombre}</button>`:`<a href="#administracion/${id}" data-admin-seccion="${id}" ${activa===id?'aria-current="page"':''}>${nombre}</a>`).join('');
}
