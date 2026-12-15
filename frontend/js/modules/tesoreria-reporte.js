// Reporte de Tesorería por año, mes o cobro, y su descarga para Excel.
import {crearNodo as node} from '../lib/dom.js';
import {campo} from '../lib/ventana.js';
import {crearExcel,descargar} from '../lib/excel.js';
import {AREAS,dinero,nombre,nombreCobro,resumen,suma} from '../lib/tesoreria.js';
const con=(tag,clase,...hijos)=>{const e=node(tag);if(clase)e.className=clase;e.append(...hijos.filter(h=>h!=null));return e;};
const mesTexto=m=>{const t=new Date(m+'-15T12:00:00').toLocaleDateString('es-MX',{month:'long',year:'numeric'}).replace(' de ',' ');return t[0].toUpperCase()+t.slice(1);};
let modo='anio',mes='',cual='';

export function crearReporte(datos,accion){
 accion('Descargar para Excel',()=>descargar(libro(datos),`Tesoreria ${datos.anio}.xlsx`),false);
 const caja=con('div','te-reporte'),delMes=f=>f.slice(0,7);
 const meses=[...new Set([delMes(datos.hoy),...datos.pagos.filter(p=>!p.anulado).map(p=>delMes(p.fecha)),...datos.gastos.map(g=>delMes(g.fecha)),...datos.compras.map(k=>delMes(k.fecha)),...datos.cuotas.map(c=>c.mes)])].sort().reverse();
 if(!meses.includes(mes))mes=meses[0];
 if(!datos.cobros.some(b=>b.id===cual))cual=datos.cobros[0]?.id||'';
 if(modo==='cobro'&&!cual)modo='anio';
 const cifra=(t,n,tono='')=>con('div',tono,con('small','',t),con('b','',dinero(n)));
 const renglon=(t,n,tipo='span')=>con('div','te-renglon',con(tipo,'',t),con('b','te-monto',dinero(n)));
 const tabla=(t,filas,total,nada)=>{const s=con('section','te-caja',con('h3','',t),...filas.map(([k,n])=>renglon(k,n)));
  if(filas.length){const r=renglon('Total',total,'strong');r.classList.add('te-suma');s.append(r);}else s.append(con('p','te-nadie',nada));return s;};
 const pintar=()=>{
  const modos=[['anio','Todo el año'],['mes','Por mes'],...(cual?[['cobro','Por cobro']]:[])].map(([id,t])=>{const b=con('button','te-filtro',t);b.type='button';b.setAttribute('aria-pressed',String(modo===id));b.onclick=()=>{modo=id;pintar();};return b;});
  const barra=con('div','te-filtros',...modos);
  if(modo!=='anio'){
   const l=campo('cual',modo==='mes'?'Mes':'Cobro',{opciones:modo==='mes'?meses.map(m=>[m,mesTexto(m)]):datos.cobros.map(b=>[b.id,b.nombre]),valor:modo==='mes'?mes:cual});
   l.className='te-elegir';l.querySelector('select').onchange=e=>{if(modo==='mes')mes=e.target.value;else cual=e.target.value;pintar();};barra.append(l);
  }
  const r=modo==='cobro'?deCobro(datos,cual):resumen(datos,modo==='mes'?mes:null);
  caja.replaceChildren(barra,
   con('div','te-cifras',cifra('Entró',r.totalEntro,'te-bien'),cifra('Se gastó',r.totalGasto),cifra('Queda',r.totalEntro-r.totalGasto,r.totalEntro<r.totalGasto?'te-mal':'')),
   con('div','te-pares',tabla('Entró',r.entro,r.totalEntro,'Sin ingresos.'),tabla('Se gastó',r.gasto,r.totalGasto,'Sin gastos.')));
  if(r.recibido||r.comprado)caja.append(con('section','te-caja',con('div','te-cabecera',con('div','',con('h3','','Dinero de parches'),con('p','',`Recibido ${dinero(r.recibido)} · Comprado ${dinero(r.comprado)}`)),con('b','te-total',dinero(r.recibido-r.comprado)))));
 };
 pintar();return caja;
}
// Un cobro: lo pagado por integrante y sus gastos por concepto.
function deCobro(datos,id){
 const b=datos.cobros.find(x=>x.id===id),entro=b.cargos.filter(c=>c.pagado).map(c=>[nombre(datos,c.id_usuario),c.pagado]).sort((x,y)=>x[0].localeCompare(y[0],'es'));
 const gasto=datos.gastos.filter(g=>g.cobro===id).map(g=>[g.concepto,g.importe]);
 return {entro,gasto,totalEntro:suma(entro,x=>x[1]),totalGasto:suma(gasto,x=>x[1])};
}
const ESTADOS={encargado:'Por comprar',comprado:'Por entregar',entregado:'Entregado'};
export function libro(datos){
 const p=c=>c/100,n=id=>nombre(datos,id),r=resumen(datos),u=id=>datos.integrantes.find(i=>i.id_usuario===id)?.unidad||'';
 const busca=(lista,k)=>lista.find(x=>x[0]===k)?.[1]||0,conceptos=[...new Set([...r.entro,...r.gasto].map(x=>x[0]))];
 return crearExcel([
  {nombre:'Resumen',filas:[['Concepto','Entró','Se gastó','Queda'],...conceptos.map(k=>[k,p(busca(r.entro,k)),p(busca(r.gasto,k)),p(busca(r.entro,k)-busca(r.gasto,k))]),
   ['Total',p(r.totalEntro),p(r.totalGasto),p(r.totalEntro-r.totalGasto)],['Dinero de parches (aparte)',p(r.recibido),p(r.comprado),p(r.recibido-r.comprado)]]},
  {nombre:'Cobros',filas:[['Cobro','Fecha límite','Integrante','Unidad','Le toca','Pagó','Falta','Beca'],...datos.cobros.flatMap(b=>b.cargos.map(c=>[b.nombre,b.limite,n(c.id_usuario),u(c.id_usuario),p(c.importe),p(c.pagado),p(c.importe-c.pagado),c.motivo||'']).sort((x,y)=>x[2].localeCompare(y[2],'es')))]},
  {nombre:'Pagos',filas:[['Fecha','Integrante','Unidad','Concepto','Importe','Forma','Referencia','Anotó'],...datos.pagos.filter(x=>!x.anulado).flatMap(x=>x.aplica.map(a=>[x.fecha,n(x.id_usuario),u(x.id_usuario),a.cobro?nombreCobro(datos,a.cobro):'Parches',p(a.importe),x.forma==='efectivo'?'Efectivo':'Transferencia',x.referencia||'',x.autor||''])),
   ...datos.cuotas.filter(c=>c.importe).map(c=>[c.mes,'','','Cuotas de reunión',p(c.importe),'','',''])]},
  {nombre:'Gastos',filas:[['Fecha','Concepto','Es de','Importe','Anotó'],...datos.gastos.map(g=>[g.fecha,g.concepto,g.cobro?nombreCobro(datos,g.cobro):AREAS[g.area],p(g.importe),g.autor||''])]},
  {nombre:'Parches',enteros:[4],filas:[['Fecha','Integrante','Estado','Parche','Cantidad','Precio','Total'],...datos.encargos.flatMap(e=>e.piezas.map(z=>[e.fecha,n(e.id_usuario),ESTADOS[e.estado],z.nombre,z.cantidad,p(z.precio),p(z.precio*z.cantidad)]))]},
 ]);
}
