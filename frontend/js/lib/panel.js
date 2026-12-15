const menu=document.getElementById('panelMenu');
const lateral=document.getElementById('panelLateral');
// Barra inferior del celular: cuatro destinos frecuentes y «Más», que abre el menú completo.
const barra=document.getElementById('barraMovil'),mas=document.createElement('button');
for(const ruta of ['inicio','calendario','competencia','clases'])barra.append(lateral.querySelector(`[data-panel-ruta=${ruta}]`).cloneNode(true));
mas.type='button';mas.innerHTML='<span aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><path d="M4 6h16M4 12h16M4 18h16"/></svg></span>Más';
mas.setAttribute('aria-controls','panelLateral');mas.onclick=()=>abrir(true);barra.append(mas);
function abrir(valor){document.body.classList.toggle('panel-abierto',valor);for(const b of [menu,mas])b.setAttribute('aria-expanded',String(valor));menu.setAttribute('aria-label',valor?'Cerrar menú':'Abrir menú');if(valor)lateral.querySelector('nav a').focus();}
menu.onclick=()=>abrir(menu.getAttribute('aria-expanded')!=='true');
document.getElementById('panelSombra').onclick=()=>abrir(false);
lateral.addEventListener('click',e=>{if(e.target.closest('a'))abrir(false);});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&menu.getAttribute('aria-expanded')==='true'){abrir(false);(menu.offsetParent?menu:mas).focus();}});
export function actualizarPanel(ruta){const actual=/^(perfil|editar|registrar|consultar)/.test(ruta)?'comunidad':ruta.split('/')[0];document.querySelectorAll('[data-panel-ruta]').forEach(a=>{if(a.dataset.panelRuta===actual)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.querySelector('.portal-inicio span').textContent=({inicio:'Inicio',pagina:'Página',comunidad:'Integrantes',organizacion:'Organización',calendario:'Calendario',competencia:'Competencia',administracion:'Administración',periodos:'Periodos',tesoreria:'Tesorería',especialidades:'Especialidades',clases:'Clases'})[actual]||'Inicio';abrir(false);}
