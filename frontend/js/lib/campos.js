// Reglas de captura de todos los formularios: qué acepta cada campo, cómo se ve y qué error muestra.
// Se aplican solas según el tipo y el nombre del campo, también en los que se agregan después.
const PERSONAS=new Set(['nombres','apellido','nombre_tutor','nombre_menor','contacto_emergencia','emergencia_parentesco','instructor']);
const BANDERA='<svg class="campo-bandera" viewBox="0 0 30 20" aria-hidden="true"><path fill="#006847" d="M0 0h10v20H0z"/><path fill="#fff" d="M10 0h10v20H10z"/><path fill="#CE1126" d="M20 0h10v20H20z"/><path fill="none" stroke="#5B8C2A" stroke-width="1.1" stroke-linecap="round" d="M12.200 11.200a3 3 0 0 0 5.600 0"/><path fill="#8A5A2B" d="M13.300 10.600c-.500-1.900.300-3.700 2-4.100.900-.200 1.500.300 1.400.900l-.800.300c.900.900 1 2.200.200 3.100-.800.800-2 .800-2.800-.200Z"/></svg>';
export function digitosTelefono(texto){let d=String(texto||'').replace(/\D/g,'');if(/^(52|521)\d{10}$/.test(d))d=d.slice(-10);return d;}
const separar=d=>[d.slice(0,3),d.slice(3,6),d.slice(6,8),d.slice(8,10)].filter(Boolean).join(' ');
// Un número guardado que no sea de 10 dígitos se muestra como está: no se pierde ni se recorta.
export const telefonoLegible=texto=>{const d=digitosTelefono(texto);return d.length===10?separar(d):String(texto||'');};
const esNombre=e=>PERSONAS.has(e.name)&&e.type!=='hidden'&&e.tagName==='INPUT';
const esDinero=e=>e.id==='cuMonto'||'dinero' in e.dataset;
const hoy=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/Mexico_City'}).format(new Date());
const fechaLarga=f=>new Date(f+'T12:00:00').toLocaleDateString('es-MX',{day:'numeric',month:'long',year:'numeric'});

function problema(e){
 const v=e.value,s=e.validity;
 if(e.type==='checkbox')return s.valueMissing?'Marca esta casilla':'';
 if(s.valueMissing)return s.badInput?'Fecha incompleta':e.tagName==='SELECT'?'Elige una opción':'Falta este dato';
 if(s.badInput)return e.type==='date'?'Fecha incompleta':e.type==='time'?'Hora incompleta':'Escribe un número';
 if(!v)return '';
 if(e.type==='tel'){const n=digitosTelefono(v).length;return n===10||v===e.dataset.guardado?'':n<10?(n===9?'Falta 1 dígito':`Faltan ${10-n} dígitos`):'Deben ser 10 dígitos';}
 if(e.type==='email')return !v.includes('@')?'Falta la @':/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v)?'':'El correo está incompleto';
 if(e.type==='url')return /^https?:\/\/[^\s/]+\.[^\s/]{2,}/i.test(v)?'':'El enlace está incompleto';
 if(e.type==='date'){if(s.rangeOverflow)return e.max===hoy()?'No puede ser una fecha futura':'Máximo '+fechaLarga(e.max);if(s.rangeUnderflow)return 'Mínimo '+fechaLarga(e.min);}
 if(e.type==='number'){if(s.rangeOverflow)return 'Máximo '+Number(e.max).toLocaleString('es-MX');if(s.rangeUnderflow)return 'Mínimo '+Number(e.min).toLocaleString('es-MX');if(s.stepMismatch)return 'Revisa la cantidad';}
 if(s.tooShort||(e.minLength>0&&v.length<e.minLength))return `Mínimo ${e.minLength} caracteres`;
 if(e.name==='color'&&!/^#[0-9a-f]{6}$/i.test(v))return 'Faltan caracteres del color';
 return '';
}
function avisar(e,texto){
 // Sin etiqueta que lo envuelva, el error va justo después del campo y no al final del formulario.
 const etiqueta=e.closest('label'),caja=e.closest('.campo-caja,.password-campo')||e;
 let aviso=etiqueta?etiqueta.querySelector(':scope > .campo-error'):caja.nextElementSibling?.matches('.campo-error')?caja.nextElementSibling:null;
 if(!texto){aviso?.remove();e.removeAttribute('aria-invalid');e.removeAttribute('aria-describedby');return;}
 if(!aviso){aviso=document.createElement('span');aviso.className='campo-error';aviso.id='e'+crypto.randomUUID();aviso.setAttribute('role','alert');if(etiqueta)etiqueta.append(aviso);else caja.after(aviso);}
 if(aviso.textContent!==texto)aviso.textContent=texto;e.setAttribute('aria-invalid','true');e.setAttribute('aria-describedby',aviso.id);
}
const validar=e=>{if(['tel','email','url'].includes(e.type)||e.name==='color'){e.setCustomValidity('');if(e.value)e.setCustomValidity(problema(e));}};
function edad(e){
 const etiqueta=e.closest('label');if(!etiqueta)return;let marca=etiqueta.querySelector('.campo-edad');
 const h=hoy(),años=e.value?Number(h.slice(0,4))-Number(e.value.slice(0,4))-(h.slice(5)<e.value.slice(5)?1:0):-1;
 if(años<0||e.value>h||años>120){marca?.remove();return;}
 if(!marca){marca=document.createElement('span');marca.className='campo-edad';e.parentElement.append(marca);}marca.textContent=años===1?'1 año':años+' años';
}
function envolver(e,clase,antes){const foco=document.activeElement===e,caja=document.createElement('span');caja.className='campo-caja '+clase;e.replaceWith(caja);caja.innerHTML=antes;caja.append(e);if(foco)e.focus();}

function preparar(e){
 if(e.dataset.listo||e.type==='hidden')return;e.dataset.listo='1';
 const etiqueta=e.closest('label');
 if(etiqueta)for(const n of [...etiqueta.childNodes])if(n.nodeType===3&&n.data.includes('(opcional)')){const s=document.createElement('small');s.className='campo-opcional';s.textContent='(opcional)';n.data=n.data.replace('(opcional)','');n.after(s);}
 if(e.type==='tel'){
  const d=digitosTelefono(e.value);if(d.length===10)e.value=separar(d);else if(e.value)e.dataset.guardado=e.value;
  e.inputMode='numeric';e.maxLength=24;e.removeAttribute('minlength');e.placeholder='921 123 45 67';envolver(e,'campo-tel',BANDERA);
 }else if(e.type==='email'){e.autocapitalize='none';e.spellcheck=false;e.classList.add('campo-correo');}
 else if(e.type==='url'){e.autocapitalize='none';e.spellcheck=false;e.classList.add('campo-enlace');}
 else if(esNombre(e)){e.autocapitalize='words';e.classList.add('campo-persona');}
 else if(esDinero(e)){e.inputMode='decimal';envolver(e,'campo-dinero','<span aria-hidden="true">$</span>');}
 else if(e.type==='number')e.inputMode='numeric';
 else if(e.name==='fecha_nacimiento'&&e.type==='date'){envolver(e,'campo-nacimiento','');edad(e);}
 validar(e);
}
const CAMPOS='input,select,textarea';
const revisar=n=>{if(n.nodeType!==1)return;if(n.matches(CAMPOS))preparar(n);n.querySelectorAll(CAMPOS).forEach(preparar);};

function alEscribir(ev){
 const e=ev.target;if(!e.matches?.(CAMPOS)||ev.isComposing)return;let aviso='';
 if(e.type==='tel'){
  let antes=e.value.slice(0,e.selectionStart).replace(/\D/g,'').length,crudo=e.value;
  // Borrar sobre un espacio quita el dígito anterior; si no, parecería que la tecla no responde.
  if(ev.inputType==='deleteContentBackward'&&antes&&crudo.replace(/\D/g,'')===e.dataset.digitos){const x=crudo.replace(/\D/g,'');antes--;crudo=x.slice(0,antes)+x.slice(antes+1);}
  const todos=crudo.replace(/\D/g,''),d=digitosTelefono(crudo),quitados=todos.length-d.length,limpio=separar(d.slice(0,10));e.dataset.digitos=d.slice(0,10);
  if(/[^\d\s+().-]/.test(crudo))aviso='Solo números';
  if(limpio!==e.value){const n=Math.max(0,Math.min(10,antes-quitados));e.value=limpio;let p=0,k=0;while(k<n&&p<limpio.length)if(/\d/.test(limpio[p++]))k++;e.setSelectionRange(p,p);}
 }else if(esNombre(e)){
  const limpio=e.value.replace(/[^\p{L}\p{M}\s'’.-]/gu,'');if(limpio!==e.value){const p=Math.max(0,e.selectionStart-(e.value.length-limpio.length));e.value=limpio;e.setSelectionRange(p,p);aviso='Solo letras';}
 }else if(e.type==='email'){const limpio=e.value.replace(/\s/g,'').toLowerCase();if(limpio!==e.value)e.value=limpio;}
 else if(e.name==='color'){const limpio='#'+e.value.replace(/[^0-9a-f]/gi,'').slice(0,6).toUpperCase();if(limpio!==e.value)e.value=limpio;}
 else if(esDinero(e)&&/\.\d{3,}$/.test(e.value))e.value=e.value.replace(/(\.\d\d)\d+$/,'$1');
 if(e.name==='fecha_nacimiento')edad(e);
 validar(e);
 if(aviso)avisar(e,aviso);else if(e.getAttribute('aria-invalid'))avisar(e,e.dataset.tocado?problema(e):'');
}
function alSalir(ev){
 const e=ev.target;if(!e.matches?.(CAMPOS)||e.type==='search'||e.type==='checkbox'||e.type==='radio')return;
 if(e.type==='url'&&e.value.trim()&&!/^[a-z]+:/i.test(e.value.trim()))e.value='https://'+e.value.trim();
 if(esNombre(e))e.value=e.value.replace(/\s+/g,' ').trim();
 validar(e);if(!e.value&&!e.validity.badInput){avisar(e,'');return;}e.dataset.tocado='1';avisar(e,problema(e));
}
// Números: sin signos ni la «e» que el navegador permite; los puntos y el año tampoco llevan decimales.
function antesDeEscribir(ev){const e=ev.target;if(e.type==='number'&&ev.data&&(esDinero(e)?/[^\d.]/:/\D/).test(ev.data))ev.preventDefault();}
let enfocado=false;
function alRechazar(ev){const e=ev.target;if(!e.matches?.(CAMPOS))return;ev.preventDefault();e.dataset.tocado='1';avisar(e,problema(e)||e.validationMessage);if(!enfocado){enfocado=true;e.focus();e.scrollIntoView({block:'center'});setTimeout(()=>{enfocado=false;},0);}}

document.addEventListener('beforeinput',antesDeEscribir,true);document.addEventListener('input',alEscribir,true);document.addEventListener('focusout',alSalir,true);document.addEventListener('invalid',alRechazar,true);
document.addEventListener('reset',ev=>setTimeout(()=>ev.target.querySelectorAll(CAMPOS).forEach(e=>{avisar(e,'');delete e.dataset.tocado;validar(e);if(e.name==='fecha_nacimiento')edad(e);}),0),true);
new MutationObserver(lista=>{for(const m of lista)m.addedNodes.forEach(revisar);}).observe(document.documentElement,{childList:true,subtree:true});
revisar(document.documentElement);
