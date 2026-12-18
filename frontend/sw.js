// Generado automáticamente. Solo archivos estáticos; nunca datos de Supabase.
const CACHE="naar-static-efb7c7a031e8d9c1";
const ASSETS=["css/actualizacion.css","css/base.css","css/campos.css","css/identidad.css","css/portal.css","css/publica.css","img/icon-192.png","img/icon-512.png","img/logo-390.webp","img/notificacion.png","img/publica/conquistadores.webp","img/publica/galeria-02.webp","img/publica/galeria-03.webp","img/publica/galeria-04.webp","img/publica/galeria-05.webp","img/publica/galeria-06.webp","img/publica/galeria-07.webp","img/publica/galeria-08.webp","img/publica/hero-club.webp","img/publica/iglesia.webp","index.html","js/app.js","js/config.js","js/lib/avance.js","js/lib/campos.js","js/lib/captura-reunion.js","js/lib/carga-modulos.js","js/lib/celular.js","js/lib/ciclo.js","js/lib/colores.js","js/lib/competencia-nav.js","js/lib/consultas.js","js/lib/cuotas-local.js","js/lib/dom.js","js/lib/elegir-integrantes.js","js/lib/errores.js","js/lib/excel.js","js/lib/fechas.js","js/lib/ficha.js","js/lib/foto-estatica.js","js/lib/iconos.js","js/lib/insignia.js","js/lib/intentos.js","js/lib/lista-orden.js","js/lib/ojito.js","js/lib/panel.js","js/lib/permiso.js","js/lib/recarga.js","js/lib/rpc.js","js/lib/supabase.js","js/lib/tesoreria.js","js/lib/vacio.js","js/lib/ventana.js","js/modules/activar-cuenta.js","js/modules/actualizacion.js","js/modules/avisos.js","js/modules/calendario.js","js/modules/clases-cierre.js","js/modules/clases-tareas.js","js/modules/clases.js","js/modules/competencia.js","js/modules/cuadernillo-perfil.js","js/modules/cuotas.js","js/modules/especialidades-biblioteca.js","js/modules/especialidades-club.js","js/modules/especialidades-cursos.js","js/modules/especialidades.js","js/modules/ficha-salud.js","js/modules/hoja-salud.js","js/modules/inicio.js","js/modules/integrantes-admin.js","js/modules/organizacion.js","js/modules/pagina.js","js/modules/periodos.js","js/modules/personales.js","js/modules/portada.js","js/modules/progreso.js","js/modules/publicaciones.js","js/modules/recuperar.js","js/modules/retos.js","js/modules/sin-acceso.js","js/modules/solicitudes.js","js/modules/tesoreria-reporte.js","js/modules/tesoreria.js","js/modules/turnos.js","js/modules/usuarios.js","js/services/acceso.js","js/services/asistencias-offline.js","js/services/asistencias.js","js/services/auth.js","js/services/avisos.js","js/services/biblioteca.js","js/services/calendario.js","js/services/catalogo.js","js/services/ciclo.js","js/services/clases.js","js/services/competencia-local.js","js/services/competencia.js","js/services/cuotas.js","js/services/especialidades.js","js/services/fotos.js","js/services/hoja-salud.js","js/services/integrantes-admin.js","js/services/organizacion.js","js/services/pagina.js","js/services/periodos.js","js/services/personales.js","js/services/publica.js","js/services/retos.js","js/services/tesoreria.js","js/services/turnos.js","manifest.webmanifest","vendor/supabase-2.49.8.js"];
const VERSION={"version":"efb7c7a031e8d9c1","resumen":["Todos los directivos aparecen en el directorio.","Nueva confirmación al enviar una solicitud de ingreso.","Pantalla más clara cuando una cuenta está bloqueada.","Los errores salen junto a su campo al iniciar sesión."],"fecha":"2026-12-18","base":"060_directiva_y_cuentas"};
const urls=ASSETS.map(p=>new URL(p,self.registration.scope).href);
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE).then(cache=>cache.addAll(urls.map(url=>new Request(url,{cache:'reload'}))))));
self.addEventListener('activate',event=>event.waitUntil((async()=>{
 for(const key of await caches.keys())if(key.startsWith('naar-static-')&&key!==CACHE)await caches.delete(key);
 await self.clients.claim();
})()));
self.addEventListener('message',event=>{
 const responder=data=>event.ports[0]?.postMessage(data);
 if(event.data?.tipo==='VERSION')responder(VERSION);
 if(event.data?.tipo==='APLICAR_ACTUALIZACION')event.waitUntil((async()=>{
  const ventanas=await self.clients.matchAll({type:'window',includeUncontrolled:true});
  if(ventanas.some(c=>c.id!==event.source?.id)){responder({error:'Cierra las otras pestañas del club y vuelve a intentar.'});return;}
  responder({ok:true});await self.skipWaiting();
 })());
});
// Cada notificación lleva a donde se atiende. El mismo aviso no se repite en pantalla.
self.addEventListener('push',event=>event.waitUntil((async()=>{
 let a;try{a=event.data.json();}catch{a={titulo:'Naar-Shalem',texto:'Tienes un aviso nuevo',ruta:'inicio'};}
 await self.registration.showNotification(a.titulo,{body:a.texto,icon:'img/icon-192.png',badge:'img/notificacion.png',lang:'es-MX',tag:a.id||'aviso',data:{ruta:a.ruta}});
 for(const c of await self.clients.matchAll({type:'window',includeUncontrolled:true}))c.postMessage({tipo:'AVISO'});
})()));
self.addEventListener('notificationclick',event=>{
 event.notification.close();const ruta=event.notification.data?.ruta||'inicio';
 event.waitUntil((async()=>{
  const [ventana]=await self.clients.matchAll({type:'window',includeUncontrolled:true});
  if(!ventana)return self.clients.openWindow(new URL('index.html#'+ruta,self.registration.scope).href);
  ventana.postMessage({tipo:'ABRIR',ruta});await ventana.focus();
 })());
});
self.addEventListener('fetch',event=>{
 if(event.request.method!=='GET')return;
 const url=new URL(event.request.url);if(url.origin!==self.location.origin)return;
 if(event.request.mode==='navigate'&&url.pathname.startsWith(new URL(self.registration.scope).pathname)){
  event.respondWith(caches.open(CACHE).then(async c=>(await c.match(new URL('index.html',self.registration.scope).href))||fetch(event.request)));return;
 }
 if(!urls.includes(url.href))return;
 event.respondWith(caches.open(CACHE).then(async cache=>(await cache.match(event.request))||fetch(event.request)));
});
