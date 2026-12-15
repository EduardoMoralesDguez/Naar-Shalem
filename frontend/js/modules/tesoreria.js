// Tesorería: cobros, pagos, becas, parches y gastos. Solo Directiva y con conexión; el servidor valida cada importe.
import {crearNodo as node} from '../lib/dom.js';
import {crearVentana,campo} from '../lib/ventana.js';
import {elegirIntegrantes} from '../lib/elegir-integrantes.js';
import {vacio} from '../lib/vacio.js';
import {fechaTexto} from '../lib/fechas.js';
import {telefonoLegible} from '../lib/campos.js';
import {mensajeError,esConflicto} from '../lib/errores.js';
import {alVolver,hayDialogo} from '../lib/recarga.js';
import {AREAS,deudas,dinero,nombre as nombreDe,nombreCobro,suma} from '../lib/tesoreria.js';
import {nuevoId} from '../services/fotos.js';
import {crearReporte} from './tesoreria-reporte.js';
import * as servicio from '../services/tesoreria.js';

const con=(tag,clase,...hijos)=>{const e=node(tag);if(clase)e.className=clase;e.append(...hijos.filter(h=>h!=null&&h!==''));return e;};
const boton=(texto,fn,rotulo='',clase='boton-volver')=>{const b=con('button',clase,texto);b.type='button';b.onclick=fn;if(rotulo)b.setAttribute('aria-label',rotulo);return b;};
const enlace=(texto,ruta,rotulo='',clase='boton-volver')=>{const a=con('a',clase,texto);a.href='#tesoreria/'+ruta;if(rotulo)a.setAttribute('aria-label',rotulo);return a;};
const marca=(texto,tono)=>con('span','te-marca te-'+tono,texto);
const nadie=texto=>con('p','te-nadie',texto);
const contar=(n,uno,varios)=>`${n} ${n===1?uno:varios}`;
const centavos=v=>Math.round(Number(v)*100)||0,pesos=c=>c?String(c/100):'';
const doble=(...c)=>con('div','te-doble',...c);
const monto=(nombre,titulo,valor,mas={})=>campo(nombre,titulo,{tipo:'number',step:'0.01',min:'0.01',max:100000,valor:pesos(valor),required:true,'data-dinero':'',...mas});
const dia=valor=>campo('fecha','Fecha',{tipo:'date',valor:valor||datos.hoy,min:`${datos.anio-1}-01-01`,max:datos.hoy,required:true});

const SECCIONES=[['cobros','Cobros'],['integrantes','Integrantes'],['parches','Parches'],['gastos','Gastos'],['reporte','Reporte']];
const vista=con('section','vista');vista.id='vistaTesoreria';vista.hidden=true;
vista.innerHTML=`<header class="vista-cabecera"><h1>Tesorería</h1><span id="teCiclo" class="cp-separador"></span><button id="teAccion" class="boton-principal" type="button" hidden></button></header><nav class="pestanas" aria-label="Tesorería">${SECCIONES.map(([id,t])=>`<a href="#tesoreria/${id}" data-te="${id}">${t}</a>`).join('')}</nav><p id="teEstado" role="status"></p><div id="teContenido"></div>`;
document.getElementById('aplicacion').append(vista);
const $=id=>document.getElementById(id),ventana=crearVentana(vista,'tesoreriaVentana');
let revision=0,datos=null,seccion='cobros',elegido=null,filtro='';

export function reiniciarTesoreria(){revision++;datos=null;ventana.cerrar();accion('');$('teEstado').textContent='';$('teContenido').replaceChildren();}
export const puedeSalirTesoreria=()=>ventana.puedeSalir();
export async function abrirTesoreria(cual='cobros',id=null){
 seccion=cual||'cobros';elegido=id;filtro='';accion('');
 for(const a of vista.querySelectorAll('[data-te]')){if(a.dataset.te===seccion){a.setAttribute('aria-current','page');a.scrollIntoView({block:'nearest',inline:'nearest'});}else a.removeAttribute('aria-current');}
 $('teContenido').replaceChildren(con('p','cargando','Cargando…'));await cargar();
}
async function cargar(mensaje=''){
 const rev=++revision;
 try{const nuevos=await servicio.leerTesoreria();if(rev!==revision)return;datos=nuevos;pintar();avisar(mensaje);}
 catch(error){
  if(rev!==revision)return;
  const texto=mensajeError(error,'No se pudo abrir la tesorería.');
  if(datos){if($('teContenido').querySelector('.cargando'))pintar();avisar(texto);return;}
  $('teContenido').replaceChildren(vacio('sinconexion',texto,'',{texto:'Reintentar',alPulsar:()=>void cargar()}));
 }
}
alVolver(()=>{if(!vista.hidden&&datos&&!hayDialogo())return cargar();});
function avisar(texto){$('teEstado').textContent=texto;if(texto)$('teEstado').scrollIntoView({block:'nearest'});}
function accion(texto,fn=null,simbolo=true){const b=$('teAccion');b.hidden=!texto;b.textContent=texto;b.onclick=fn;b.classList.toggle('sin-mas',!simbolo);}
const abrir=opciones=>ventana.abrir({alConflicto:()=>void cargar(),...opciones});
// Botones que guardan sin ventana.
async function hacer(b,fn,mensaje){
 b.disabled=true;
 try{await fn();await cargar(mensaje);}
 catch(e){b.disabled=false;if(esConflicto(e))await cargar('Alguien más cambió estos datos. Ya ves lo más reciente.');else avisar(mensajeError(e));}
}
// Botón que borra o anula desde una ventana abierta.
const peligro=(texto,pregunta,fn,mensaje)=>boton(texto,async e=>{
 if(!confirm(pregunta))return;
 const b=e.currentTarget;b.disabled=true;
 try{await fn();ventana.cerrar();await cargar(mensaje);}
 catch(x){b.disabled=false;if(esConflicto(x)){ventana.cerrar();await cargar('Alguien más cambió estos datos. Ya ves lo más reciente.');}else b.closest('form').querySelector('[role=alert]').textContent=mensajeError(x);}
},'','boton-peligro');

const persona=id=>datos.integrantes.find(i=>i.id_usuario===id),nombre=id=>nombreDe(datos,id);
const unidad=i=>i?.unidad||(i?.rol==='consejero'?'Consejero':'Sin unidad');
const opcion=id=>[id,`${nombre(id)} · ${unidad(persona(id))}`];
const porNombre=(a,b)=>nombre(a.id_usuario).localeCompare(nombre(b.id_usuario),'es');
const falta=c=>c.importe-c.pagado,vencido=b=>b.limite<datos.hoy;
const debe=id=>suma(deudas(datos,id),d=>d.falta);
const piezas=e=>e.piezas.map(p=>`${p.cantidad} ${p.nombre}`).join(' · ');
const cifras=(...lista)=>con('div','te-cifras',...lista.map(([t,n,tono=''])=>con('div',tono,con('small','',t),con('b','',dinero(n)))));
const filtros=opciones=>con('div','te-filtros',...opciones.map(([id,t])=>{const b=boton(t,()=>{filtro=id;pintar();},'','te-filtro');b.setAttribute('aria-pressed',String(filtro===id));return b;}));
const titulo=(t,...mas)=>con('div','te-cabecera',con('div','',con('h2','',t)),...mas);
const renglon=(clase,t,detalle,...mas)=>con('div','te-renglon'+clase,con('div','',con('strong','',t),con('small','',detalle)),...mas);

function pintar(){
 $('teCiclo').textContent='Ciclo '+datos.anio;
 const pantallas={cobros:()=>elegido?detalle():cobros(),integrantes:()=>elegido?cuenta():integrantes(),parches,gastos,reporte:()=>crearReporte(datos,accion)};
 $('teContenido').replaceChildren(...[pantallas[seccion]()].flat().filter(Boolean));
}

// —— Cobros ——
function cobros(){
 accion('Nuevo cobro',()=>editarCobro());
 if(!datos.cobros.length)return vacio('dinero','Aún no hay cobros','');
 const todos=datos.cobros.flatMap(b=>b.cargos.map(c=>({...c,vencido:vencido(b)})));
 return [cifras(['Cobrado',suma(todos,c=>c.pagado),'te-bien'],['Falta',suma(todos,falta)],['Atrasado',suma(todos.filter(c=>c.vencido),falta),'te-mal']),...datos.cobros.map(tarjetaCobro)];
}
function tarjetaCobro(b){
 const total=suma(b.cargos,c=>c.importe),va=suma(b.cargos,c=>c.pagado),deben=b.cargos.filter(c=>falta(c)>0),abonos=deben.filter(c=>c.pagado>0).length,sin=deben.length-abonos;
 const dias=Math.round((Date.parse(b.limite)-Date.parse(datos.hoy))/864e5),avance=total?Math.round(va/total*100):100;
 const barra=con('div','te-barra',node('i'));barra.firstChild.style.width=avance+'%';
 for(const [k,v] of Object.entries({role:'progressbar','aria-label':b.nombre,'aria-valuemin':0,'aria-valuemax':100,'aria-valuenow':avance}))barra.setAttribute(k,v);
 const estado=!deben.length?marca('✓ Completo','verde'):vencido(b)?marca(contar(deben.length,'atrasado','atrasados'),'rojo'):marca(dias===0?'Vence hoy':dias===1?'Falta 1 día':`Faltan ${dias} días`,'azul');
 const caja=con('article','te-caja te-oro',
  con('div','te-cabecera',con('div','',con('h2','',b.nombre),con('p','',`${dinero(b.importe)} · Límite: ${fechaTexto(b.limite)}`)),estado),barra,
  con('div','te-pie',con('span','te-va',con('b','',dinero(va)),` de ${dinero(total)}`),con('span','',contar(b.cargos.length-deben.length,'pagado','pagados')),abonos?con('span','',`${abonos} con abonos`):null,sin?con('span','',`${sin} sin pagar`):null,
   enlace(deben.length?'Ver quién falta':'Ver integrantes','cobros/'+b.id,`${deben.length?'Ver quién falta':'Ver integrantes'}: ${b.nombre}`)));
 caja.dataset.cobro=b.id;return caja;
}
function detalle(){
 const b=datos.cobros.find(x=>x.id===elegido);
 if(!b){accion('');return vacio('dinero','Este cobro ya no está','',{texto:'Ver cobros',href:'#tesoreria/cobros'});}
 const orden=[...b.cargos].sort((x,y)=>(falta(y)>0)-(falta(x)>0)||porNombre(x,y)),deben=orden.filter(c=>falta(c)>0),pagados=orden.filter(c=>falta(c)<=0);
 accion(deben.length?'Registrar pago':'',()=>registrar({cobro:b.id}));
 const ver=filtro==='deben'?deben:filtro==='pagados'?pagados:orden;
 const fila=c=>{
  const n=nombre(c.id_usuario),f=falta(c),beca=c.motivo?marca(c.importe?`Beca ${Math.round(100-c.importe/b.importe*100)}%`:'Beca completa','oro'):null;if(beca)beca.title=c.motivo;
  return con('div','te-fila',con('div','',enlace(n,'integrantes/'+c.id_usuario,'','te-nombre'),beca,con('small','',unidad(persona(c.id_usuario)),con('span','te-movil',` · Pagó ${dinero(c.pagado)} de ${dinero(c.importe)}`))),
   con('span','te-monto te-ancha',dinero(c.importe)),con('span','te-monto te-ancha',dinero(c.pagado)),con('b','te-monto'+(f>0?' te-debe':''),dinero(f)),
   f>0?boton('Registrar',()=>registrar({usuario:c.id_usuario,cobro:b.id}),`Registrar pago de ${n}`):marca('✓ Pagado','verde'));
 };
 return [enlace('← Cobros','cobros','','enlace'),con('article','te-caja te-oro',
  con('div','te-cabecera',con('div','',con('h2','',b.nombre),con('p','',`${dinero(b.importe)} · Límite: ${fechaTexto(b.limite)} · ${contar(b.cargos.length,'integrante','integrantes')}`)),boton('Editar',()=>editarCobro(b)),boton('Dar beca',()=>darBeca(b))),
  filtros([['',`Todos ${orden.length}`],['deben',`Deben ${deben.length}`],['pagados',`Pagados ${pagados.length}`]]),
  ver.length?con('div','te-tabla',con('div','te-fila te-titulos',...['Integrante','Le toca','Pagó','Falta',''].map(t=>con('span','',t))),...ver.map(fila)):nadie('Nadie en esta lista.'))];
}
function editarCobro(b=null){
 const id=b?.id||nuevoId(),cargos=b?.cargos||[],antes=new Set(cargos.map(c=>c.id_usuario)),pagaron=new Map(cargos.filter(c=>c.pagado>0).map(c=>[c.id_usuario,'Ya pagó '+dinero(c.pagado)])),becas=new Map(cargos.filter(c=>c.motivo).map(c=>[c.id_usuario,c.importe]));
 const gente=datos.integrantes.filter(i=>i.inscrito||antes.has(i.id_usuario)),todos=gente.filter(i=>i.rol!=='consejero').map(i=>i.id_usuario);
 const resumen=con('div','te-resumen',node('span'),node('span'));let form=null;
 const lista=elegirIntegrantes(gente,{marcados:[...antes],bloqueados:pagaron,alCambiar:()=>resumir()});
 const quienes=campo('quienes','A quiénes',{opciones:[['todos','Conquistadores y capitanes'],['elegir','Elegir integrantes']],valor:b?'elegir':'todos'});quienes.hidden=Boolean(b);
 const ids=()=>form.elements.quienes.value==='todos'?todos:lista.elegidos();
 function resumir(){
  if(!form)return;const n=ids(),m=centavos(form.elements.importe.value);
  lista.caja.hidden=form.elements.quienes.value==='todos';resumen.firstChild.textContent=contar(n.length,'integrante','integrantes');resumen.lastChild.textContent='Total '+dinero(suma(n,x=>becas.get(x)??m));
 }
 const campos=[campo('nombre','Nombre',{valor:b?.nombre||'',maxlength:80,required:true}),
  doble(monto('importe','Cuánto paga cada quien',b?.importe),campo('limite','Fecha límite',{tipo:'date',valor:b?.limite||'',min:`${datos.anio-1}-01-01`,max:`${datos.anio+1}-12-31`,required:true})),quienes,lista.caja,resumen];
 if(b)campos.push(peligro('Eliminar cobro',`¿Eliminar «${b.nombre}»?`,async()=>{await servicio.eliminarCobro(b.id,b.version);elegido=null;history.replaceState(null,'','#tesoreria/cobros');},'Cobro eliminado.'));
 ({form}=abrir({titulo:b?'Editar cobro':'Nuevo cobro',accion:b?'Guardar':'Crear cobro',campos,guardar:async f=>{
  const integrantes=ids();if(!integrantes.length)throw new Error('Elige al menos a un integrante.');
  await servicio.guardarCobro(id,b?.version??null,{nombre:f.elements.nombre.value.trim(),importe:centavos(f.elements.importe.value),limite:f.elements.limite.value,integrantes});
  void cargar(b?'Cobro guardado.':'Cobro creado.');
 }}));
 form.addEventListener('input',resumir);form.addEventListener('change',resumir);resumir();
}
function darBeca(b){
 const orden=[...b.cargos].sort(porNombre);
 const {form}=abrir({titulo:'Dar beca',accion:'Guardar beca',campos:[
  campo('usuario','Integrante',{opciones:orden.map(c=>opcion(c.id_usuario)),valor:orden[0].id_usuario}),
  doble(monto('importe','Cuánto va a pagar',0,{min:0,max:b.importe/100}),monto('normal','Monto normal',b.importe,{disabled:true})),
  campo('motivo','Motivo',{maxlength:200,required:true}),
  boton('Quitar beca',()=>{form.elements.importe.value=pesos(b.importe);form.elements.motivo.required=false;form.requestSubmit();}),
 ],guardar:async f=>{
  const importe=centavos(f.elements.importe.value);
  await servicio.guardarBeca(b.id,b.version,f.elements.usuario.value,importe,f.elements.motivo.value.trim());
  void cargar(importe===b.importe?'Beca quitada.':'Beca guardada.');
 }});
 const quitar=form.querySelector('.te-doble ~ button');
 const llenar=()=>{const c=b.cargos.find(x=>x.id_usuario===form.elements.usuario.value);form.elements.importe.value=c.motivo?String(c.importe/100):'';form.elements.motivo.value=c.motivo||'';quitar.hidden=!c.motivo;};
 form.elements.usuario.onchange=llenar;llenar();
}

// —— Pagos ——
// cobro o encargo: lo que se abona primero. corrige: el pago que se reemplaza.
function registrar({usuario=null,cobro=null,encargo=null,corrige=null}={}){
 const id=nuevoId(),primero=cobro||encargo,opciones=datos.integrantes.filter(i=>i.id_usuario===corrige?.id_usuario||debe(i.id_usuario)>0).sort(porNombre);
 const caja=con('div','te-reparto'),grupo=con('div','te-grupo',con('span','te-rotulo','Se reparte en'),caja),resumen=con('div','te-resumen',node('span'),node('span'));
 const total=corrige?suma(corrige.aplica,a=>a.importe):0;let filas=[],form,enviar,listo=false;
 const campos=[campo('usuario','Integrante',{opciones:[['','Elegir'],...opciones.map(i=>opcion(i.id_usuario))],valor:usuario||corrige?.id_usuario||'',required:true}),
  doble(monto('importe','Cuánto pagó',total),dia(corrige?.fecha)),
  doble(campo('forma','Cómo pagó',{opciones:[['transferencia','Transferencia'],['efectivo','Efectivo']],valor:corrige?.forma||'transferencia'}),campo('referencia','Referencia (opcional)',{valor:corrige?.referencia||'',maxlength:40})),grupo,resumen];
 if(corrige)campos.push(peligro('Anular pago',`¿Anular el pago de ${dinero(total)} de ${nombre(corrige.id_usuario)}?`,()=>servicio.anularPago(corrige.id),'Pago anulado.'));
 const recibido=()=>centavos(form.elements.importe.value),repartido=()=>suma(filas,f=>centavos(f.entrada.value)),deuda=()=>suma(filas,f=>f.falta);
 const resumir=()=>{
  const r=recibido(),d=deuda(),difiere=r-repartido();grupo.hidden=resumen.hidden=!filas.length;resumen.classList.toggle('te-aviso',difiere!==0);
  resumen.firstChild.textContent=r>d?'Es más de lo que debe':difiere>0?'Falta repartir':difiere<0?'Repartiste de más':'Después de este pago debe';
  resumen.lastChild.textContent=dinero(r>d?r-d:difiere?Math.abs(difiere):d-r);enviar.textContent=r?'Guardar '+dinero(r):'Guardar';
 };
 const repartir=()=>{let queda=recibido();for(const f of filas){const n=Math.min(queda,f.falta);f.entrada.value=pesos(n);queda-=n;}resumir();};
 const llenar=()=>{
  const u=form.elements.usuario.value,suyo=corrige&&u===corrige.id_usuario;
  filas=(u?deudas(datos,u,suyo?corrige:null):[]).sort((a,b)=>(b.id===primero)-(a.id===primero));
  caja.replaceChildren(...filas.map(f=>{
   f.entrada=node('input');Object.assign(f.entrada,{type:'number',step:'0.01',min:'0',max:String(f.falta/100),placeholder:'0'});f.entrada.dataset.dinero='';f.entrada.oninput=resumir;
   return con('label','te-deuda',con('span','',con('strong','',f.titulo),con('small','',`Falta ${dinero(f.falta)}`)),f.entrada);
  }));
  if(suyo&&!listo){for(const f of filas)f.entrada.value=pesos(corrige.aplica.find(a=>(a.cobro||a.encargo)===f.id)?.importe);resumir();}else repartir();
  listo=true;
 };
 ({form,enviar}=abrir({titulo:corrige?'Corregir pago':'Registrar pago',campos,guardar:async f=>{
  const r=recibido(),u=f.elements.usuario.value,ref=f.elements.referencia.value.trim();
  if(r>deuda())throw new Error(`${nombre(u)} solo debe ${dinero(deuda())}.`);
  if(r!==repartido())throw new Error(`Reparte los ${dinero(r)} completos.`);
  const igual=ref&&datos.pagos.find(p=>!p.anulado&&p.id!==corrige?.id&&p.referencia===ref);
  if(igual&&!confirm(`La referencia ${ref} ya está en un pago de ${nombre(igual.id_usuario)} del ${fechaTexto(igual.fecha)}. ¿Guardar este también?`))throw new Error('El pago no se guardó.');
  await servicio.guardarPago(id,{id_usuario:u,fecha:f.elements.fecha.value,forma:f.elements.forma.value,referencia:ref,aplica:filas.map(x=>({[x.tipo]:x.id,importe:centavos(x.entrada.value)})).filter(x=>x.importe)},corrige?.id||null);
  void cargar(corrige?'Pago corregido.':'Pago guardado.');
 }}));
 form.elements.importe.addEventListener('input',repartir);form.elements.usuario.addEventListener('change',llenar);llenar();
 if(form.elements.usuario.value)form.elements.importe.focus();
}

// —— Integrantes ——
function integrantes(){
 const lista=datos.integrantes.map(i=>({...i,debe:debe(i.id_usuario),atrasado:deudas(datos,i.id_usuario).some(d=>d.limite&&vencido(d))})).sort((a,b)=>b.debe-a.debe||porNombre(a,b)),deben=lista.filter(i=>i.debe);
 accion(deben.length?'Registrar pago':'',()=>registrar());
 if(!lista.length)return vacio('personas','Nadie está inscrito este año','',{texto:'Asignar integrantes',href:'#administracion/asignaciones'});
 const ver=filtro==='deben'?deben:lista;
 return con('section','te-caja te-oro',titulo('Integrantes',con('div','te-saldo',con('small','','Deben'),con('b','',dinero(suma(deben,i=>i.debe))))),filtros([['',`Todos ${lista.length}`],['deben',`Deben ${deben.length}`]]),
  ...ver.map(i=>{
   const a=con('a','te-renglon te-enlace',con('div','',con('strong','',nombre(i.id_usuario)),con('small','',unidad(i))),i.debe?con('b','te-monto',dinero(i.debe)):null,i.atrasado?marca('Atrasado','rojo'):i.debe?marca('Debe','oro'):marca('✓ Al corriente','verde'));
   a.href='#tesoreria/integrantes/'+i.id_usuario;return a;
  }),ver.length?null:nadie('Nadie en esta lista.'));
}
function cuenta(){
 const i=persona(elegido);
 if(!i){accion('');return vacio('persona','Este integrante no tiene cuenta este año','',{texto:'Ver integrantes',href:'#tesoreria/integrantes'});}
 const total=debe(elegido),suyo=x=>x.id_usuario===elegido,pagos=datos.pagos.filter(suyo),encargos=datos.encargos.filter(suyo),cargos=datos.cobros.flatMap(b=>b.cargos.filter(suyo).map(c=>({...c,b})));
 accion(total?'Registrar pago':'',()=>registrar({usuario:elegido}));
 const estado=(x,limite)=>falta(x)<=0?marca('✓ Pagado','verde'):limite&&limite<datos.hoy?marca('Atrasado','rojo'):marca('Debe','oro');
 const pagado=x=>`Pagó ${dinero(x.pagado)} de ${dinero(x.importe)}`,de=p=>p.aplica.map(a=>`${a.cobro?nombreCobro(datos,a.cobro):'Parches'} ${dinero(a.importe)}`).join(', ');
 return [enlace('← Integrantes','integrantes','','enlace'),
  con('article','te-caja te-oro',con('div','te-cabecera',con('div','',con('h2','',nombre(elegido)),con('p','',[unidad(i),i.tutor&&'Tutor: '+i.tutor,i.telefono&&telefonoLegible(i.telefono)].filter(Boolean).join(' · '))),con('div','te-saldo',con('small','','Debe'),con('b',total?'te-debe':'',dinero(total))))),
  con('div','te-pares',
   con('section','te-caja',con('h3','','Lo que le toca'),
    ...cargos.map(c=>renglon('',c.b.nombre,[pagado(c),c.motivo&&'Beca: '+c.motivo,falta(c)>0&&'Límite: '+fechaTexto(c.b.limite)].filter(Boolean).join(' · '),con('b','te-monto',dinero(falta(c))),estado(c,c.b.limite))),
    ...encargos.map(e=>renglon('','Parches',`${piezas(e)} · ${pagado(e)}`,con('b','te-monto',dinero(falta(e))),estado(e))),cargos.length||encargos.length?null:nadie('Sin cobros.')),
   con('section','te-caja',con('h3','','Pagos'),...pagos.map(p=>renglon(p.anulado?' te-anulado':'',fechaTexto(p.fecha),[de(p),(p.forma==='efectivo'?'Efectivo':'Transferencia')+(p.referencia?' '+p.referencia:''),p.anulado?`Anuló ${p.anulo||'Directiva'}`:`Anotó ${p.autor||'Directiva'}`].join(' · '),
    con('b','te-monto',dinero(suma(p.aplica,a=>a.importe))),p.anulado?marca('Anulado','azul'):boton('Corregir',()=>registrar({corrige:p}),`Corregir pago del ${fechaTexto(p.fecha)}`))),pagos.length?null:nadie('Sin pagos.')))];
}

// —— Parches ——
const ESTADOS=[['encargado','Por comprar'],['comprado','Por entregar'],['entregado','Entregados']];
function parches(){
 accion('Nuevo encargo',()=>editarEncargo());
 const de=s=>datos.encargos.filter(e=>e.estado===s);
 if(!datos.encargos.length)return [vacio('lista','Aún no hay encargos',''),con('div','te-centro',boton('Precios',precios))];
 filtro||=ESTADOS.find(([s])=>de(s).length)[0];
 const ver=de(filtro),compra=new Map(),costo=suma(de('encargado'),e=>e.importe);
 for(const e of de('encargado'))for(const p of e.piezas)compra.set(p.nombre,(compra.get(p.nombre)||0)+p.cantidad);
 const lista=con('section','te-caja',con('h3','','Lista de compras'),...[...compra].sort((a,b)=>a[0].localeCompare(b[0],'es')).map(([n,c])=>con('div','te-renglon',con('span','',n),con('b','',String(c)))),
  ...(compra.size?[con('div','te-renglon te-suma',con('strong','','Costo'),con('b','',dinero(costo))),boton('Ya los compré',()=>comprar(costo),'','boton-principal sin-mas')]:[nadie('Nada por comprar.')]));
 return con('div','te-lado',
  con('section','te-caja te-oro',titulo('Encargos',boton('Precios',precios)),filtros(ESTADOS.map(([s,t])=>[s,`${t} ${de(s).length}`])),...ver.map(tarjetaEncargo),ver.length?null:nadie('Nadie en esta lista.')),
  con('div','te-columna',lista,datos.compras.length?con('section','te-caja',con('h3','','Compras'),...datos.compras.map(k=>renglon('',fechaTexto(k.fecha),'Anotó '+(k.autor||'Directiva'),con('b','te-monto',dinero(k.importe)),
   k.entregados?null:boton('Deshacer',x=>{if(confirm(`¿Deshacer la compra de ${dinero(k.importe)}? Sus encargos regresan a «Por comprar».`))void hacer(x.currentTarget,()=>servicio.deshacerCompra(k.id),'Compra deshecha.');},`Deshacer compra del ${fechaTexto(k.fecha)}`)))):null));
}
function tarjetaEncargo(e){
 const n=nombre(e.id_usuario),f=falta(e),entregar=(si,mensaje)=>x=>void hacer(x.currentTarget,()=>servicio.entregarEncargo(e.id,e.version,si),mensaje);
 const paso=e.estado==='encargado'?boton('Editar',()=>editarEncargo(e),`Editar encargo de ${n}`):e.estado==='comprado'?boton('Entregar',entregar(true,'Parches entregados.'),`Entregar a ${n}`):boton('Deshacer entrega',entregar(false,'Entrega deshecha.'),`Deshacer entrega de ${n}`);
 return con('div','te-encargo',con('div','',enlace(n,'integrantes/'+e.id_usuario,'','te-nombre'),con('small','',piezas(e))),con('b','te-monto',dinero(e.importe)),f>0?marca(e.pagado?`Debe ${dinero(f)}`:'Debe','oro'):marca('✓ Pagado','verde'),
  con('div','te-acciones',f>0?boton('Registrar pago',()=>registrar({usuario:e.id_usuario,encargo:e.id}),`Registrar pago de ${n}`):null,paso));
}
function comprar(costo){
 const id=nuevoId(),vistos=Object.fromEntries(datos.encargos.filter(e=>e.estado==='encargado').map(e=>[e.id,e.version]));
 abrir({titulo:'Compra de parches',accion:'Guardar compra',campos:[doble(monto('importe','Cuánto costó',costo),dia())],guardar:async f=>{
  await servicio.comprarParches(id,f.elements.fecha.value,centavos(f.elements.importe.value),vistos);filtro='comprado';void cargar('Compra guardada.');
 }});
}
function filaParche(p=null){const c=con('div','te-parche',campo('parche','Parche',{valor:p?.nombre||'',maxlength:60,required:true}),monto('precio','Precio',p?.precio));c.dataset.parche=p?.id||nuevoId();return c;}
const valorParche=c=>({nombre:c.querySelector('[name=parche]').value.trim(),precio:centavos(c.querySelector('[name=precio]').value)});
function editarEncargo(e=null){
 const id=e?.id||nuevoId(),antes=new Map((e?.piezas||[]).map(p=>[p.parche,p])),quitados=[...antes.values()].filter(p=>!datos.parches.some(x=>x.id===p.parche)).map(p=>({id:p.parche,nombre:p.nombre}));
 const catalogo=[...datos.parches,...quitados].map(p=>({...p,precio:antes.get(p.id)?.precio??p.precio}));
 const caja=con('div','te-reparto'),resumen=con('div','te-resumen',node('span'),node('span'));let form=null;
 for(const p of catalogo){
  const x=node('input');Object.assign(x,{type:'number',min:'0',max:'100',step:'1',placeholder:'0',value:antes.get(p.id)?.cantidad||''});x.dataset.cantidad=p.id;
  caja.append(con('label','te-deuda',con('span','',con('strong','',p.nombre),con('small','',dinero(p.precio))),x));
 }
 const agregar=()=>{const n=filaParche(),l=campo('cantidad','Cuántos',{tipo:'number',min:1,max:100,valor:1,required:true});l.querySelector('input').dataset.cantidad=n.dataset.parche;n.append(l);caja.append(n);resumir();return n;};
 const leer=()=>[...caja.querySelectorAll('[data-cantidad]')].map(x=>({parche:x.dataset.cantidad,cantidad:Number(x.value)||0,...(x.closest('.te-parche')?valorParche(x.closest('.te-parche')):{})})).filter(p=>p.cantidad);
 function resumir(){if(!form)return;const p=leer();resumen.firstChild.textContent=contar(suma(p,x=>x.cantidad),'parche','parches');resumen.lastChild.textContent='Total '+dinero(suma(p,x=>x.cantidad*(x.precio??catalogo.find(c=>c.id===x.parche).precio)));}
 const gente=datos.integrantes.filter(i=>i.inscrito||i.id_usuario===e?.id_usuario).sort(porNombre);
 if(!catalogo.length)agregar();
 const campos=[campo('usuario','Integrante',{opciones:[['','Elegir'],...gente.map(i=>opcion(i.id_usuario))],valor:e?.id_usuario||'',required:true,disabled:Boolean(e)}),caja,boton('Agregar otro parche',()=>agregar().querySelector('input').focus()),resumen];
 if(e)campos.push(peligro('Eliminar encargo',`¿Eliminar el encargo de ${nombre(e.id_usuario)}?`,()=>servicio.eliminarEncargo(e.id,e.version),'Encargo eliminado.'));
 ({form}=abrir({titulo:e?'Editar encargo':'Nuevo encargo',accion:'Guardar encargo',campos,guardar:async f=>{
  const p=leer();if(!p.length)throw new Error('Escribe cuántos parches encarga.');
  await servicio.guardarEncargo(id,e?.version??null,{id_usuario:f.elements.usuario.value,piezas:p});filtro='encargado';void cargar('Encargo guardado.');
 }}));
 form.addEventListener('input',resumir);resumir();
}
function precios(){
 const caja=con('div','te-reparto'),agregar=p=>{const f=filaParche(p);f.append(boton('Quitar',()=>{f.remove();form.dispatchEvent(new Event('input',{bubbles:true}));},p?`Quitar ${p.nombre}`:'Quitar parche'));caja.append(f);return f;};
 datos.parches.forEach(agregar);if(!datos.parches.length)agregar();
 const {form}=abrir({titulo:'Precios de parches',campos:[caja,boton('Agregar parche',()=>agregar().querySelector('input').focus())],guardar:async()=>{
  await servicio.guardarParches([...caja.children].map(f=>({id:f.dataset.parche,...valorParche(f)})));void cargar('Precios guardados.');
 }});
}

// —— Gastos ——
function gastos(){
 accion('Nuevo gasto',()=>editarGasto());
 if(!datos.gastos.length)return vacio('documento','Aún no hay gastos','');
 return con('section','te-caja te-oro',titulo('Gastos de '+datos.anio,con('b','te-total',dinero(suma(datos.gastos,g=>g.importe)))),
  ...datos.gastos.map(g=>renglon('',g.concepto,`${fechaTexto(g.fecha)} · ${g.cobro?nombreCobro(datos,g.cobro):AREAS[g.area]} · Anotó ${g.autor||'Directiva'}`,con('b','te-monto',dinero(g.importe)),boton('Editar',()=>editarGasto(g),`Editar ${g.concepto}`))));
}
function editarGasto(g=null){
 const id=g?.id||nuevoId(),campos=[campo('concepto','En qué se gastó',{valor:g?.concepto||'',maxlength:100,required:true}),doble(monto('importe','Cuánto',g?.importe),dia(g?.fecha)),
  campo('de','Es de',{opciones:[...datos.cobros.map(b=>[b.id,b.nombre]),...Object.entries(AREAS)],valor:g?.cobro||g?.area||'general'})];
 if(g)campos.push(peligro('Eliminar gasto',`¿Eliminar «${g.concepto}» de ${dinero(g.importe)}?`,()=>servicio.eliminarGasto(g.id,g.version),'Gasto eliminado.'));
 abrir({titulo:g?'Editar gasto':'Nuevo gasto',accion:'Guardar gasto',campos,guardar:async f=>{
  const de=f.elements.de.value,area=Object.hasOwn(AREAS,de);
  await servicio.guardarGasto(id,g?.version??null,{concepto:f.elements.concepto.value.trim(),importe:centavos(f.elements.importe.value),fecha:f.elements.fecha.value,cobro:area?null:de,area:area?de:null});
  void cargar('Gasto guardado.');
 }});
}
