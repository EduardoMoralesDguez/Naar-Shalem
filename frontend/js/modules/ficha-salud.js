// Ficha de salud de un integrante, en su propia pantalla (#ficha/<id>). Solo Directiva.
// null = nadie lo ha registrado; '' = la familia respondió que no.
import {crearNodo as node} from '../lib/dom.js';
import {telefonoLegible} from '../lib/campos.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {crearCamposFicha,sangreLegible} from '../lib/ficha.js';
import {guardarSalud,leerPersonales} from '../services/personales.js';
let vista,revision=0,editando=false,sucio=false,ocupado=false;
const dia=valor=>new Date(valor).toLocaleDateString('es-MX',{day:'numeric',month:'long',year:'numeric'});
const clase=(e,nombre)=>{e.className=nombre;return e;};

export function reiniciarFicha(){revision++;editando=sucio=ocupado=false;vista?.replaceChildren();}
export function puedeSalirFicha(){return !ocupado&&(!editando||!sucio||confirm('¿Salir sin guardar la ficha?'));}

function cabecera(nombre,datos,accion){
 const h=clase(node('header'),'vista-cabecera'),t=node('div'),h1=node('h1','Ficha de salud');h1.id='fichaTitulo';h1.tabIndex=-1;
 const partes=[nombre];
 if(datos.version_salud>0&&datos.salud_actualizada_en)partes.push(datos.salud_origen==='solicitud'?'Llenada en la solicitud el '+dia(datos.salud_actualizada_en):'Actualizada el '+dia(datos.salud_actualizada_en)+(datos.salud_actualizada_por?' por '+datos.salud_actualizada_por:''));
 t.append(h1,clase(node('p',partes.join(' · ')),'fecha'));h.append(t);if(accion)h.append(accion);return h;
}
function seccion(titulo,...hijos){const s=clase(node('section'),'tarjeta-panel');s.append(node('h2',titulo),...hijos);return s;}
function lista(){return clase(node('dl'),'ficha-grid');}
function dato(grid,titulo,valor,{alerta=false,si='Sí',no='No'}={}){
 const f=node('div'),dd=node('dd');
 if(valor==null){f.dataset.tipo='falta';dd.textContent='Sin registrar';}
 else if(valor instanceof Node)dd.append(valor);
 else{dd.textContent=valor===''?no:valor===true?si:valor===false?no:valor;if(alerta&&valor)f.dataset.tipo='alerta';}
 f.append(node('dt',titulo),dd);grid.append(f);
}

function pintar(id,nombre,datos,mensaje=''){
 editando=sucio=false;
 const editar=clase(node('button',datos.ficha_completa?'Editar ficha':'Completar ficha'),'boton-principal sin-mas');editar.type='button';editar.id='fichaEditar';editar.onclick=()=>formulario(id,nombre,datos);
 const barra=clase(node('nav'),'acciones'),volver=clase(node('a','← Perfil'),'boton-volver');volver.href='#perfil/'+id;barra.append(volver);
 const estado=node('p',mensaje);estado.setAttribute('role','status');estado.className='ficha-estado';
 const urgente=lista();
 dato(urgente,'Alergias',datos.alergias,{alerta:true});dato(urgente,'Alergia a medicamentos',datos.alergia_medicamentos,{alerta:true});dato(urgente,'Tipo de sangre',sangreLegible(datos.tipo_sangre));
 if(datos.telefono_tutor){const t=node('span'),a=node('a',telefonoLegible(datos.telefono_tutor));a.href='tel:'+datos.telefono_tutor.replace(/[^+0-9]/g,'');t.append(a);const quien=[datos.nombre_tutor,datos.parentesco?.toLowerCase()].filter(Boolean).join(', ');if(quien)t.append(' · '+quien);dato(urgente,'Teléfono de emergencia',t);}
 else dato(urgente,'Teléfono de emergencia',null);
 const salud=lista();
 dato(salud,'Seguro médico',datos.seguro);dato(salud,'Lesión o enfermedad que limite su participación',datos.padecimientos);dato(salud,'Medicamento actual',datos.medicamentos);
 const historia=[];
 if(datos.historial==null&&!datos.historial_otro)historia.push(clase(node('p','Sin registrar'),'ficha-falta'));
 else{const ul=clase(node('ul'),'marcadas');for(const h of [...(datos.historial||[]),...(datos.historial_otro?[datos.historial_otro]:[])])ul.append(node('li',h));if(!ul.children.length)historia.push(node('p','Nada marcado'));else historia.push(ul);}
 const iglesia=lista();
 dato(iglesia,'Bautizado',datos.bautizado==null?null:datos.bautizado==='si'?'Sí':'No');dato(iglesia,'Iglesia de membresía',datos.iglesia||null);
 const pagina=clase(node('div'),'ficha-pagina');
 pagina.append(estado,seccion('Lo urgente',urgente),seccion('Salud',salud,node('h3','Historia médica'),...historia),seccion('Iglesia',iglesia));
 if(datos.salud_aceptada_en)pagina.append(clase(node('p','Aviso de privacidad aceptado el '+dia(datos.salud_aceptada_en)+'.'),'ficha-pie'));
 vista.replaceChildren(barra,cabecera(nombre,datos,editar),pagina);
}

function formulario(id,nombre,datos){
 editando=true;sucio=false;
 const rev=revision,campos=crearCamposFicha(datos);
 const form=clase(node('form'),'tarjeta-panel ficha-editar');form.id='fichaForm';form.noValidate=true;
 const estado=node('p');estado.setAttribute('role','alert');
 const acciones=clase(node('div'),'acciones-pasos'),cancelar=clase(node('button','Cancelar'),'boton-volver'),guardar=clase(node('button','Guardar ficha'),'boton-principal');cancelar.type='button';
 cancelar.onclick=()=>{if(!ocupado&&(!sucio||confirm('¿Descartar los cambios?')))pintar(id,nombre,datos);};acciones.append(cancelar,guardar);
 form.append(campos.nodo,estado,acciones);form.addEventListener('input',()=>{sucio=true;});form.addEventListener('change',()=>{sucio=true;});
 vista.replaceChildren(cabecera(nombre,datos),form);form.querySelector('input')?.focus();
 form.onsubmit=async e=>{e.preventDefault();if(ocupado||rev!==revision)return;estado.textContent='';
  const {ficha,error,foco}=campos.leer();if(error){estado.textContent=error;foco?.focus();return;}
  ocupado=true;guardar.disabled=cancelar.disabled=true;
  try{await guardarSalud(id,datos.version_salud,ficha);const leidos=await leerPersonales(id).catch(()=>null);if(rev!==revision)return;ocupado=false;
   Object.assign(datos,leidos||{...ficha,version_salud:datos.version_salud+1});pintar(id,nombre,datos,'Ficha guardada.');}
  catch(error){if(rev!==revision)return;ocupado=false;
   if(esConflicto(error)){const leidos=await leerPersonales(id).catch(()=>null);if(rev!==revision)return;if(leidos){Object.assign(datos,leidos);pintar(id,nombre,datos,'Otra persona cambió esta ficha. Estos son los datos actuales.');return;}}
   estado.textContent=mensajeError(error);guardar.disabled=cancelar.disabled=false;}
 };
}

export async function abrirFicha(id,nombre){
 vista=document.getElementById('vistaFicha');const rev=++revision;editando=sucio=false;
 vista.replaceChildren(clase(node('p','Cargando…'),'ficha-estado'));
 try{const datos=await leerPersonales(id);if(rev!==revision)return;pintar(id,nombre,datos);vista.querySelector('h1')?.focus();}
 catch(error){if(rev!==revision)return;const volver=clase(node('a','← Perfil'),'boton-volver');volver.href='#perfil/'+id;vista.replaceChildren(volver,node('p',mensajeError(error,'No se pudo abrir la ficha.')));}
}
