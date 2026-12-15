// Cuentas que comparten las pantallas y el reporte de Tesorería. Importes en centavos.
const entero=new Intl.NumberFormat('es-MX',{style:'currency',currency:'MXN',maximumFractionDigits:0}),exacto=new Intl.NumberFormat('es-MX',{style:'currency',currency:'MXN'});
export const dinero=c=>(c%100?exacto:entero).format(c/100);
export const suma=(lista,fn=x=>x)=>lista.reduce((s,x)=>s+fn(x),0);
export const nombre=(datos,id)=>{const i=datos.integrantes.find(x=>x.id_usuario===id);return i?`${i.nombres} ${i.apellido}`.trim():'Integrante';};
export const nombreCobro=(datos,id)=>datos.cobros.find(b=>b.id===id)?.nombre||'Cobro eliminado';
export const AREAS={reuniones:'Reuniones',general:'General'};
// Lo que debe alguien, primero lo que vence antes. Al corregir un pago se cuenta como si no existiera.
export function deudas(datos,id,sinPago=null){
 const devuelto=x=>sinPago?.aplica.find(a=>(a.cobro||a.encargo)===x)?.importe||0;
 return [
  ...datos.cobros.flatMap(b=>b.cargos.filter(c=>c.id_usuario===id).map(c=>({tipo:'cobro',id:b.id,titulo:b.nombre,limite:b.limite,falta:c.importe-c.pagado+devuelto(b.id)}))).sort((a,b)=>a.limite.localeCompare(b.limite)),
  ...datos.encargos.filter(e=>e.id_usuario===id).map(e=>({tipo:'encargo',id:e.id,titulo:'Parches: '+e.piezas.map(p=>`${p.cantidad} ${p.nombre}`).join(', '),limite:null,falta:e.importe-e.pagado+devuelto(e.id)})),
 ].filter(d=>d.falta>0);
}
// Movimientos de un mes (AAAA-MM) o de todo el año. Los parches van aparte: no son dinero del club.
export function resumen(datos,mes=null){
 const en=f=>!mes||f.startsWith(mes),sumar=(mapa,k,n)=>mapa.set(k,(mapa.get(k)||0)+n),entro=new Map(),gasto=new Map();let recibido=0;
 for(const p of datos.pagos)if(!p.anulado&&en(p.fecha))for(const a of p.aplica){if(a.cobro)sumar(entro,nombreCobro(datos,a.cobro),a.importe);else recibido+=a.importe;}
 for(const c of datos.cuotas)if((!mes||c.mes===mes)&&c.importe)sumar(entro,'Cuotas de reunión',c.importe);
 for(const g of datos.gastos)if(en(g.fecha))sumar(gasto,g.cobro?nombreCobro(datos,g.cobro):AREAS[g.area],g.importe);
 const lista=m=>[...m].sort((a,b)=>b[1]-a[1]),total=m=>suma([...m.values()]);
 return {entro:lista(entro),gasto:lista(gasto),totalEntro:total(entro),totalGasto:total(gasto),recibido,comprado:suma(datos.compras.filter(k=>en(k.fecha)),k=>k.importe)};
}
