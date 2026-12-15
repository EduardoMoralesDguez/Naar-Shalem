// La llama el programador de Supabase cada 5 minutos, nunca el navegador. Toma lo pendiente, lo envía y anota el resultado.
import {cifrar,crearLlaves,firmar} from './cifrado.js';
const GRUPO=20;
export function crearManejador({createClient,env,enviar=fetch}){
 return async request=>{
  if(request.method!=='POST')return Response.json({error:'Método no permitido.'},{status:405});
  const llave=request.headers.get('x-avisos-llave')||'';
  if(!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(llave))return Response.json({error:'No autorizado.'},{status:401});
  const contacto=env('APP_URL')||'https://naar-shalem.vercel.app/';
  const base=createClient(env('SUPABASE_URL'),env('SUPABASE_SERVICE_ROLE_KEY'),{auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false}});
  const rpc=async(nombre,datos)=>{const {data,error}=await base.rpc(nombre,{p_llave:llave,...datos});if(error)throw error;return data;};
  const mandar=async e=>{
   const de={aviso:e.aviso,dispositivo:e.dispositivo};
   try{
    const r=await enviar(e.direccion,{method:'POST',redirect:'manual',signal:AbortSignal.timeout(10000),body:await cifrar(JSON.stringify(e.mensaje),e),
     headers:{Authorization:await firmar(e.direccion,e.llaves,contacto),'Content-Encoding':'aes128gcm','Content-Type':'application/octet-stream',TTL:String(e.vence),Urgency:'normal'}});
    await r.body?.cancel();
    if(r.ok)return {...de,estado:'enviado'};
    if(r.status===404||r.status===410)return {...de,estado:'baja'};
    console.error('Aviso rechazado:',new URL(e.direccion).host,r.status);
   }catch(error){console.error('Aviso sin enviar:',error?.name);}
   return {...de,estado:'falla'}; // Se reintenta hasta tres veces.
  };
  try{
   let total=0;
   // Hasta 600 por vuelta; lo demás sale en la siguiente.
   for(let vuelta=0;vuelta<3;vuelta++){
    const {llaves,envios,pausa}=await rpc('avisos_tomar');
    if(!llaves){
     if(pausa||vuelta)break;
     const nuevas=await crearLlaves();await rpc('avisos_llaves',{p_publica:nuevas.publica,p_privada:nuevas.privada});continue;
    }
    if(!envios.length)break;
    for(let i=0;i<envios.length;i+=GRUPO){
     const resultados=await Promise.all(envios.slice(i,i+GRUPO).map(e=>mandar({...e,llaves})));
     await rpc('avisos_resultado',{p_resultados:resultados});total+=resultados.filter(r=>r.estado==='enviado').length;
    }
   }
   return Response.json({enviados:total});
  }catch(e){
   if(e?.code==='42501')return Response.json({error:'No autorizado.'},{status:401});
   console.error('Avisos:',e?.code,e?.message);return Response.json({error:'No se pudieron enviar los avisos.'},{status:500});
  }
 };
}
