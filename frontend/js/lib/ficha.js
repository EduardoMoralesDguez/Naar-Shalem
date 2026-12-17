// Preguntas de la ficha de salud: las usan la solicitud del padre y la pantalla de la ficha.
// En los textos, null es «sin registrar» y '' es «no». La lista del historial es la de privado.historial_opciones().
import {crearNodo as node} from './dom.js';

export const HISTORIAL=['Infecciones de oído recurrentes','Dolores de cabeza','Mareos o desmayos','Parálisis, adormecimiento u hormigueo','Epilepsia o convulsiones',
 'Enfermedad ocular (glaucoma, etc.)','Usa lentes','Cirugía para corregir la visión','Falta de visión en un ojo','Dolores en el pecho','Problemas del corazón',
 'Presión alta','Presión baja','Fiebre reumática','Atención psiquiátrica u hospitalización','Enfermedad mental','Falta de aire (ahogo)',
 'Sangrado excesivo tras operación o dentista','Asma','Neumonía','Tos crónica','Enfermedad pulmonar','Indigestión frecuente','Estómago, hígado o intestinos',
 'Hepatitis o ictericia','Enfermedad de los riñones','Enfermedad de la vejiga','Hernia o ruptura','Tuberculosis o prueba positiva','Discapacidad física o motriz',
 'Resfriados frecuentes','Problemas de la piel','Diabetes','Colesterol alto','Anemia o problemas de la sangre','Ataque cerebral','Cáncer','Tumor benigno'];
export const SANGRE=['A+','A-','B+','B-','AB+','AB-','O+','O-','No sé'];
export const SEGUROS=['No tiene','IMSS','ISSSTE','PEMEX'];
export const CLASES=['Amigo','Compañero','Explorador','Orientador','Viajero','Guía'];
export const PARENTESCOS=['Madre','Padre','Abuela','Abuelo','Tía','Tío','Hermana','Hermano','Tutor legal','Otro'];
export const ESTADOS=['Aguascalientes','Baja California','Baja California Sur','Campeche','Chiapas','Chihuahua','Ciudad de México','Coahuila','Colima','Durango',
 'Estado de México','Guanajuato','Guerrero','Hidalgo','Jalisco','Michoacán','Morelos','Nayarit','Nuevo León','Oaxaca','Puebla','Querétaro','Quintana Roo',
 'San Luis Potosí','Sinaloa','Sonora','Tabasco','Tamaulipas','Tlaxcala','Veracruz','Yucatán','Zacatecas'];
// Preguntas de sí o no con «¿Cuál?» cuando la respuesta es sí.
export const PREGUNTAS=[
 ['padecimientos','¿Tiene o ha tenido alguna lesión o enfermedad que limite su participación en las actividades?','¿Cuál?'],
 ['alergias','¿Padece alguna alergia?','¿A qué?'],
 ['alergia_medicamentos','¿Es alérgico a algún medicamento?','¿A cuál?'],
 ['medicamentos','¿Toma algún medicamento actualmente?','¿Cuál y cada cuándo?']];
export const sangreLegible=v=>v?String(v).replace('-','−'):v;

let serie=0;
// Botones redondos para elegir una opción. Los radios conservan teclado y lector de pantalla.
export function pildoras(nombre,opciones,valor,clase='pildoras'){
 const caja=node('div');caja.className=clase;
 for(const [v,texto] of opciones){const l=node('label'),r=node('input');r.type='radio';r.name=nombre;r.value=v;r.checked=valor===v;l.append(r,node('span',texto));caja.append(l);}
 return caja;
}
export function preguntaSiNo(nombre,titulo,valor,detalle='¿Cuál?'){
 const caja=node('fieldset');caja.className='sino';caja.dataset.pregunta=nombre;
 const opciones=pildoras(nombre+'_si',[['si','Sí'],['no','No']],valor==null?null:valor?'si':'no','sino-opciones');
 const texto=node('input');texto.name=nombre;texto.maxLength=500;texto.placeholder=detalle;texto.value=valor||'';texto.setAttribute('aria-label',titulo+' '+detalle);
 const mostrar=()=>{texto.hidden=caja.querySelector('input:checked')?.value!=='si';};
 opciones.addEventListener('change',()=>{mostrar();if(!texto.hidden)texto.focus();});mostrar();
 caja.append(node('legend',titulo),opciones,texto);return caja;
}
const elegido=(raiz,nombre)=>raiz.querySelector(`input[name="${nombre}"]:checked`)?.value??null;

// Campos de la ficha. obligatorio: la familia responde todo; Directiva puede dejar lo que aún no sabe.
export function crearCamposFicha(datos={},obligatorio=false){
 const id=++serie,caja=node('div');caja.className='ficha-campos';
 const seguroValor=datos.seguro==null?null:SEGUROS.includes(datos.seguro)?datos.seguro:'Otro';
 const seguro=node('fieldset');seguro.className='ficha-seguro';
 const otro=node('input');otro.name='seguro_otro';otro.maxLength=60;otro.placeholder='¿Cuál?';otro.setAttribute('aria-label','Otro seguro médico');otro.value=seguroValor==='Otro'&&datos.seguro!=='Otro'?datos.seguro:'';
 const opcionesSeguro=pildoras('seguro'+id,[...SEGUROS,'Otro'].map(s=>[s,s]),seguroValor);
 const verOtro=()=>{otro.hidden=elegido(seguro,'seguro'+id)!=='Otro';};opcionesSeguro.addEventListener('change',()=>{verOtro();if(!otro.hidden)otro.focus();});verOtro();
 seguro.append(node('legend','Seguro médico'),opcionesSeguro,otro);caja.append(seguro);
 const [lesion,...resto]=PREGUNTAS;
 caja.append(preguntaSiNo(lesion[0],lesion[1],datos[lesion[0]],lesion[2]));
 for(const [campo,titulo,detalle] of resto.slice(0,2))caja.append(preguntaSiNo(campo,titulo,datos[campo],detalle));
 const sangre=node('fieldset');sangre.className='ficha-sangre';sangre.append(node('legend','Tipo de sangre'),pildoras('sangre'+id,SANGRE.map(s=>[s,sangreLegible(s)]),datos.tipo_sangre??null));caja.append(sangre);
 const historial=node('fieldset');historial.className='historial';historial.append(node('legend','Historia médica pasada o actual'));
 const casillas=node('div');casillas.className='casillas';const marcados=new Set(datos.historial||[]);
 for(const h of HISTORIAL){const l=node('label'),c=node('input');c.type='checkbox';c.name='historial';c.value=h;c.checked=marcados.has(h);l.append(c,node('span',h));casillas.append(l);}
 const lOtro=node('label'),cOtro=node('input'),tOtro=node('input');lOtro.className='otro';cOtro.type='checkbox';cOtro.name='historial_otro_si';cOtro.checked=Boolean(datos.historial_otro);lOtro.append(cOtro,node('span','Otro'));
 tOtro.name='historial_otro';tOtro.maxLength=200;tOtro.placeholder='¿Cuál?';tOtro.setAttribute('aria-label','Otra enfermedad');tOtro.value=datos.historial_otro||'';
 const verHistorial=()=>{tOtro.hidden=!cOtro.checked;};cOtro.onchange=()=>{verHistorial();if(cOtro.checked)tOtro.focus();};verHistorial();
 casillas.append(lOtro);historial.append(casillas,tOtro);caja.append(historial);
 const [,,,meds]=PREGUNTAS;caja.append(preguntaSiNo(meds[0],meds[1],datos[meds[0]],meds[2]));
 // Devuelve la ficha o {error,foco} con lo que falta.
 function leer(){
  const ficha={},falta=(texto,foco)=>({error:texto,foco});
  const s=elegido(seguro,'seguro'+id);
  if(!s&&obligatorio)return falta('Elige el seguro médico.',seguro.querySelector('input'));
  ficha.seguro=s==='Otro'?(otro.value.trim()||'Otro'):s;
  for(const [campo] of PREGUNTAS){const grupo=caja.querySelector(`[data-pregunta="${campo}"]`),r=elegido(grupo,campo+'_si'),texto=grupo.querySelector(`input[name="${campo}"]`);
   if(!r){if(obligatorio)return falta('Responde «Sí» o «No» en todas las preguntas.',grupo.querySelector('input'));ficha[campo]=null;continue;}
   if(r==='si'&&!texto.value.trim())return falta('Escribe los detalles de la respuesta «Sí».',texto);
   ficha[campo]=r==='si'?texto.value.trim():'';}
  ficha.tipo_sangre=elegido(sangre,'sangre'+id);
  if(!ficha.tipo_sangre&&obligatorio)return falta('Elige el tipo de sangre. Si no lo sabes, elige «No sé».',sangre.querySelector('input'));
  ficha.historial=[...casillas.querySelectorAll('input[name=historial]:checked')].map(c=>c.value);
  if(cOtro.checked&&!tOtro.value.trim())return falta('Escribe cuál otra enfermedad.',tOtro);
  ficha.historial_otro=cOtro.checked?tOtro.value.trim():null;
  return {ficha};
 }
 return {nodo:caja,leer};
}
