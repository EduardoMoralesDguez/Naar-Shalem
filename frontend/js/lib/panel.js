const menu=document.getElementById('panelMenu');
const lateral=document.getElementById('panelLateral');
function abrir(valor){document.body.classList.toggle('panel-abierto',valor);menu.setAttribute('aria-expanded',String(valor));menu.setAttribute('aria-label',valor?'Cerrar menú':'Abrir menú');if(valor)lateral.querySelector('nav a').focus();}
menu.onclick=()=>abrir(menu.getAttribute('aria-expanded')!=='true');
document.getElementById('panelSombra').onclick=()=>abrir(false);
lateral.addEventListener('click',e=>{if(e.target.closest('a'))abrir(false);});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&menu.getAttribute('aria-expanded')==='true'){abrir(false);menu.focus();}});
export function actualizarPanel(ruta){const actual=/^(perfil|editar|registrar|consultar)/.test(ruta)?'comunidad':ruta.split('/')[0];lateral.querySelectorAll('[data-panel-ruta]').forEach(a=>{if(a.dataset.panelRuta===actual)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');});document.querySelector('.portal-inicio span').textContent=({inicio:'Inicio',comunidad:'Integrantes',organizacion:'Organización',calendario:'Calendario',competencia:'Competencia',administracion:'Administración',periodos:'Periodos',especialidades:'Especialidades',clases:'Clases'})[actual]||'Inicio';abrir(false);}
