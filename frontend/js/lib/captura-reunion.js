// Controles de captura por reunión. Los importes siempre se envían en centavos.
export function controlesReunion(panel,captura,alCambiar){
 const controles=new Map();
 const pagos=new Map(),estados=new Map(captura.integrantes.map(u=>[u.id_usuario,u.asistencia||'falta']));
 const periodo=panel.finanzas?.periodos.find(p=>p.id===panel.periodo_cuota);
 return {
 estados,pagos,periodo,
 actualizarCuota(u){const input=controles.get(u.id_usuario);if(!input)return;input.disabled=u.asistencia!=='asistencia'||(input.dataset.pagado==='true'||captura.cerrada&&!panel.capitan_captura);if(input.disabled){input.checked=input.dataset.pagado==='true';pagos.delete(u.id_usuario);}},
 asistencia(u){const select=document.createElement('select');select.setAttribute('aria-label','Asistencia: '+u.nombre);for(const [valor,texto] of [...(u.asistencia?[]:[['','Pendiente']]),['asistencia','Asistió'],['justificado','Justificó'],['falta','Faltó']])select.add(new Option(texto,valor));select.value=u.asistencia||'';select.disabled=captura.cerrada;select.onchange=()=>{estados.set(u.id_usuario,select.value);u.asistencia=select.value||null;alCambiar(u);};return select;},
 cuota(u){const span=document.createElement('div');const cargo=panel.finanzas?.cargos.find(c=>c.id_usuario===u.id_usuario&&c.periodo===periodo?.id);if(!cargo){span.textContent='—';return span;}const label=document.createElement('label'),input=document.createElement('input'),revision=panel.cobros_en_revision?.includes(u.id_usuario);input.type='checkbox';input.dataset.pagado=String(cargo.pagado>=1000);input.checked=cargo.pagado>=1000||Boolean(cargo.por_enviar||revision);
  // El capitán cobra aunque no haya lista; los abonos parciales los completa Directiva.
  input.disabled=panel.admin?u.asistencia!=='asistencia'||cargo.pagado>=1000||captura.cerrada:!panel.capitan_captura||cargo.pagado>0||Boolean(cargo.por_enviar||revision);controles.set(u.id_usuario,input);input.setAttribute('aria-label','Dinero recibido: '+u.nombre);input.onchange=()=>{pagos.set(u.id_usuario,input.checked?1000:0);alCambiar();};label.append(input,' Recibí $10');const detalle=document.createElement('small');const pagada=cargo.pagado>=1000;detalle.textContent=pagada?'':cargo.por_enviar?'Por enviar':revision?'En revisión':cargo.pagado?`Abonó $${(cargo.pagado/100).toFixed(2)}`:'';detalle.hidden=!detalle.textContent;span.append(label,detalle);return span;}
 };
}
