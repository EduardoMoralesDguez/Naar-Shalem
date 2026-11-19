export function generarWorker({version,assets,resumen}){
 return `// Generado automáticamente. Solo archivos estáticos; nunca datos de Supabase.
const CACHE=${JSON.stringify('naar-static-'+version)};
const ASSETS=${JSON.stringify(assets)};
const VERSION=${JSON.stringify({version,resumen})};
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
self.addEventListener('fetch',event=>{
 if(event.request.method!=='GET')return;
 const url=new URL(event.request.url);if(url.origin!==self.location.origin)return;
 if(event.request.mode==='navigate'&&url.pathname.startsWith(new URL(self.registration.scope).pathname)){
  event.respondWith(caches.open(CACHE).then(async c=>(await c.match(new URL('index.html',self.registration.scope).href))||fetch(event.request)));return;
 }
 if(!urls.includes(url.href))return;
 event.respondWith(caches.open(CACHE).then(async cache=>(await cache.match(event.request))||fetch(event.request)));
});
`;
}
