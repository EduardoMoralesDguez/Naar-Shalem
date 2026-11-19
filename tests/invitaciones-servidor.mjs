import assert from 'node:assert/strict';
import {crearManejador} from '../supabase/functions/invitar-integrante/handler.js';
const id='d0000000-0000-4000-8000-000000000009';let rol='directiva',aprobada=true,enviada=false,acciones=[];
const handler=crearManejador({env:n=>({APP_URL:'https://club.example/',SUPABASE_URL:'https://db.example',SUPABASE_ANON_KEY:'anon',SUPABASE_SERVICE_ROLE_KEY:'server'})[n],createClient:(url,key)=>({
 auth:{getUser:async()=>({data:{user:{id:'director'}}}),resetPasswordForEmail:async(email,o)=>{acciones.push(['reenviar',email,o]);return {};},admin:{getUserById:async()=>({data:{user:{email:'prueba@example.com'}}}),inviteUserByEmail:async(email,o)=>{acciones.push(['invitar',email,o]);return {data:{user:{id:'auth-prueba'}}};}}},
 rpc:async(name,args)=>{acciones.push([name,args]);if(key==='anon')return {data:[{rol}]};if(name==='cuenta_invitacion_preparar')return {data:aprobada?{correo:'prueba@example.com',auth_id:enviada?'auth-prueba':null}:null};return {};}
})});
const req=(token=true)=>new Request('https://db.example/functions/v1/invitar-integrante',{method:'POST',headers:{'Content-Type':'application/json',...(token?{Authorization:'Bearer real'}:{})},body:JSON.stringify({id_usuario:id})});
assert.equal((await handler(req(false))).status,401);rol='capitan';assert.equal((await handler(req())).status,403);assert.ok(!acciones.some(a=>a[0]==='invitar'));rol='directiva';aprobada=false;assert.equal((await handler(req())).status,409);aprobada=true;assert.equal((await handler(req())).status,200);assert.equal(acciones.find(a=>a[0]==='invitar')[2].redirectTo,'https://club.example/?activar=1');assert.ok(acciones.some(a=>a[0]==='cuenta_invitacion_vincular'));enviada=true;assert.equal((await handler(req())).status,200);assert.ok(acciones.some(a=>a[0]==='reenviar'));
console.log('Servidor invitaciones OK: autenticación, Directiva, aprobación, enlace fijo, vínculo y reenvío.');
