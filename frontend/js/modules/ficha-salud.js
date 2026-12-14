// Ficha de salud del perfil. null = nadie lo ha registrado; '' = la familia confirmó que no hay.
import {crearNodo as node} from '../lib/dom.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {guardarSalud,leerPersonales} from '../services/personales.js';
const SANGRE=['A+','A-','B+','B-','AB+','AB-','O+','O-'];
const DATOS=[['alergias','Alergias','Ninguna'],['padecimientos','Padecimientos','Ninguno'],['medicamentos','Medicamentos','Ninguno']];
const fecha=valor=>new Date(valor).toLocaleDateString('es-MX',{day:'numeric',month:'short',year:'numeric'});
const completa=d=>DATOS.every(([campo])=>d[campo]!=null)&&Boolean(d.contacto_emergencia&&d.emergencia_telefono);

export function crearFicha(id,datos,admin,vigente){
 const caja=node('section');caja.className='ficha';
 function pintar(mensaje=''){
  const titulo=node('h2','Ficha de salud'),grid=node('dl');grid.className='ficha-grid';
  const dato=(nombre,valor,tipo='')=>{const fila=node('div');if(tipo)fila.dataset.tipo=tipo;fila.append(node('dt',nombre),node('dd',valor));grid.append(fila);return fila;};
  // El servidor no envía al capitán padecimientos ni medicamentos.
  for(const [campo,nombre,vacio] of DATOS)if(campo in datos)dato(nombre,datos[campo]==null?'Sin registrar':datos[campo]||vacio,datos[campo]==null?'falta':datos[campo]&&campo==='alergias'?'alerta':'');
  dato('Tipo de sangre',datos.tipo_sangre||'Sin registrar',datos.tipo_sangre?'':'falta');
  const contacto=dato('Contacto de emergencia',datos.contacto_emergencia?[datos.contacto_emergencia,datos.emergencia_parentesco].filter(Boolean).join(', '):'Sin registrar',datos.contacto_emergencia?'':'falta');
  if(datos.emergencia_telefono){const llamar=node('a','Llamar al '+datos.emergencia_telefono);llamar.href='tel:'+datos.emergencia_telefono.replace(/[^+0-9]/g,'');llamar.className='boton-volver';contacto.append(llamar);}
  const estado=node('p',mensaje);estado.setAttribute('role','status');
  caja.replaceChildren(titulo,grid,estado);
  if(!admin)return;
  if(datos.salud_actualizada_en){const nota=node('p','Actualizada el '+fecha(datos.salud_actualizada_en)+(datos.salud_actualizada_por?' por '+datos.salud_actualizada_por:''));nota.className='ficha-nota';caja.append(nota);}
  const abrir=node('button',completa(datos)?'Editar ficha':'Completar ficha');abrir.type='button';abrir.id='fichaEditar';abrir.className=completa(datos)?'boton-volver':'boton-principal';abrir.onclick=editar;caja.append(abrir);
 }
 function editar(){
  const form=node('form');form.id='fichaForm';const aviso=node('p','Confirma cada dato con la familia. Elige «No hay» solo si te lo dijeron.');aviso.className='ficha-nota';form.append(aviso);
  for(const [campo,nombre] of DATOS){const grupo=node('div');grupo.className='ficha-campo';const etiqueta=node('label',nombre),opcion=node('select');opcion.name=campo+'_estado';
   for(const [valor,texto] of [['','Sin registrar'],['no','No hay'],['si','Sí hay']]){const o=node('option',texto);o.value=valor;opcion.append(o);}
   opcion.value=datos[campo]==null?'':datos[campo]?'si':'no';etiqueta.append(opcion);
   const cual=node('label','¿Cuáles?'),texto=node('textarea');texto.name=campo;texto.rows=2;texto.maxLength=500;texto.value=datos[campo]||'';cual.append(texto);
   const mostrar=()=>{cual.hidden=opcion.value!=='si';texto.required=!cual.hidden;};opcion.onchange=()=>{mostrar();if(!cual.hidden)texto.focus();};mostrar();
   grupo.append(etiqueta,cual);form.append(grupo);}
  const grid=node('div');grid.className='personales-grid';
  const sangre=node('label','Tipo de sangre (opcional)'),lista=node('select');lista.name='tipo_sangre';for(const s of ['',...SANGRE]){const o=node('option',s||'Sin registrar');o.value=s;lista.append(o);}lista.value=datos.tipo_sangre||'';sangre.append(lista);grid.append(sangre);
  for(const [campo,nombre,tipo,max] of [['contacto_emergencia','Contacto de emergencia','text',150],['emergencia_parentesco','Parentesco (opcional)','text',60],['emergencia_telefono','Teléfono de emergencia','tel',20]]){const l=node('label',nombre),i=node('input');i.name=campo;i.type=tipo;i.maxLength=max;i.value=datos[campo]||'';l.append(i);grid.append(l);}
  const estado=node('p');estado.setAttribute('role','alert');const acciones=node('div');acciones.className='so-acciones';const cancelar=node('button','Cancelar'),guardar=node('button','Guardar ficha');cancelar.type='button';cancelar.className='boton-volver';cancelar.onclick=()=>pintar();guardar.className='boton-principal';acciones.append(cancelar,guardar);
  form.append(grid,estado,acciones);caja.replaceChildren(node('h2','Ficha de salud'),form);form.elements.alergias_estado.focus();
  let ocupado=false;
  form.onsubmit=async e=>{e.preventDefault();if(ocupado||!vigente())return;const f=form.elements,nuevos={};
   for(const [campo] of DATOS){const opcion=f[campo+'_estado'].value;nuevos[campo]=opcion===''?null:opcion==='no'?'':f[campo].value.trim();if(opcion==='si'&&!nuevos[campo]){estado.textContent='Escribe cuáles.';f[campo].focus();return;}}
   for(const campo of ['tipo_sangre','contacto_emergencia','emergencia_parentesco','emergencia_telefono'])nuevos[campo]=f[campo].value.trim()||null;
   if(Boolean(nuevos.contacto_emergencia)!==Boolean(nuevos.emergencia_telefono)){estado.textContent='Escribe el nombre y el teléfono del contacto de emergencia.';return;}
   ocupado=true;guardar.disabled=cancelar.disabled=true;estado.textContent='';
   try{await guardarSalud(id,datos.version_salud,nuevos);const leidos=await leerPersonales(id).catch(()=>null);if(!vigente())return;Object.assign(datos,leidos||{...nuevos,version_salud:datos.version_salud+1});pintar('Ficha guardada.');}
   catch(error){if(!vigente())return;
    if(esConflicto(error)){const leidos=await leerPersonales(id).catch(()=>null);if(!vigente())return;if(leidos){Object.assign(datos,leidos);pintar('Otra persona cambió esta ficha. Estos son los datos actuales.');return;}}
    estado.textContent=mensajeError(error);ocupado=false;guardar.disabled=cancelar.disabled=false;}
  };
 }
 pintar();return caja;
}
