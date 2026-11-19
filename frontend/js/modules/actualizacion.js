// Un único aviso, independiente de la sesión y de la vista actual.
let iniciado=false;
export function iniciarActualizaciones(puedeActualizar=()=>true){
 if(iniciado||!('serviceWorker' in navigator))return;iniciado=true;
 let registro,esperando,version,aplicando=false,recargando=false,ultimaConsulta=0;
 const pospuestas=new Set(),editados=new WeakSet();
 const aviso=document.createElement('aside');aviso.id='avisoActualizacion';aviso.hidden=true;aviso.setAttribute('aria-live','polite');aviso.setAttribute('aria-labelledby','tituloActualizacion');
 aviso.innerHTML='<span class="actualizacion-ceja">NAAR-SHALEM</span><h2 id="tituloActualizacion">Nueva versión disponible</h2><ul id="resumenActualizacion"></ul><p id="estadoActualizacion" role="status"></p><div class="actualizacion-acciones"><button id="aplicarActualizacion" type="button">Actualizar ahora</button><button id="posponerActualizacion" type="button">Más tarde</button></div>';
 document.body.append(aviso);
 const aplicar=aviso.querySelector('#aplicarActualizacion'),posponer=aviso.querySelector('#posponerActualizacion'),estado=aviso.querySelector('#estadoActualizacion');
 const visible=e=>!!e.getClientRects().length;
 // Estos formularios no pertenecen a los módulos con su propia comprobación de salida.
 document.addEventListener('input',e=>{const f=e.target.closest('form');if(f?.matches('#lpSolicitud,#soAceptar,#perfilPersonales form,#activarCuenta form'))editados.add(f);},true);
 document.addEventListener('reset',e=>editados.delete(e.target),true);
 const mensaje=(worker,tipo)=>new Promise((resolve,reject)=>{
  const canal=new MessageChannel(),timer=setTimeout(()=>{canal.port1.close();reject(new Error('No se pudo preparar la actualización. Vuelve a intentarlo.'));},5000);
  canal.port1.onmessage=e=>{clearTimeout(timer);canal.port1.close();resolve(e.data);};
  worker.postMessage({tipo},[canal.port2]);
 });
 async function revisar(){
  const worker=registro?.waiting;if(!worker||!navigator.serviceWorker.controller||aplicando)return;
  try{const datos=await mensaje(worker,'VERSION');if(registro.waiting!==worker||pospuestas.has(datos.version))return;
   esperando=worker;version=datos.version;
   const lista=aviso.querySelector('ul');lista.replaceChildren();
   for(const texto of (datos.resumen||['Corrección de bugs.','Mejoras de interfaz.']).slice(0,4)){const li=document.createElement('li');li.textContent=texto;lista.append(li);}
   estado.textContent='';aviso.hidden=false;
  }catch{/* Una instalación incompleta se volverá a comprobar al abrir la página. */}
 }
 posponer.onclick=()=>{pospuestas.add(version);aviso.hidden=true;};
 aplicar.onclick=async()=>{
  if(aplicando||!esperando)return;
  if(!navigator.onLine){estado.textContent='Conéctate a internet para actualizar.';return;}
  if([...document.querySelectorAll('dialog[open],form button:disabled,#perfilPersonales button:disabled')].some(visible)){
   estado.textContent='Termina o cierra el formulario abierto antes de actualizar.';return;
  }
  if(!await puedeActualizar()){estado.textContent='Guarda o termina la operación actual antes de actualizar.';return;}
  if([...document.forms].some(f=>visible(f)&&editados.has(f))&&!confirm('Los cambios del formulario que no hayas guardado se perderán. ¿Actualizar ahora?'))return;
  aplicando=true;aplicar.disabled=posponer.disabled=true;estado.textContent='Actualizando…';
  try{const respuesta=await mensaje(esperando,'APLICAR_ACTUALIZACION');if(respuesta.error)throw new Error(respuesta.error);}
  catch(e){aplicando=false;aplicar.disabled=posponer.disabled=false;estado.textContent=e.message;}
 };
 // La salida ya fue autorizada; evita una segunda confirmación que deje código viejo bajo el worker nuevo.
 window.addEventListener('beforeunload',e=>{if(recargando)e.stopImmediatePropagation();},{capture:true});
 navigator.serviceWorker.addEventListener('controllerchange',()=>{
  if(aplicando&&!recargando){recargando=true;location.reload();}
 });
 async function comprobar(){
  if(!registro||!navigator.onLine||Date.now()-ultimaConsulta<60000)return;
  ultimaConsulta=Date.now();try{await registro.update();await revisar();}catch{/* Sin red se conserva la versión instalada. */}
 }
 navigator.serviceWorker.register(new URL('../../sw.js',import.meta.url),{updateViaCache:'none'}).then(r=>{
  registro=r;
  r.addEventListener('updatefound',()=>{const worker=r.installing;worker?.addEventListener('statechange',()=>{if(worker.state==='installed')void revisar();});});
  void revisar();void comprobar();
 }).catch(console.error);
 window.addEventListener('online',()=>{ultimaConsulta=0;void comprobar();});
 document.addEventListener('visibilitychange',()=>{if(document.visibilityState==='visible')void comprobar();});
}
