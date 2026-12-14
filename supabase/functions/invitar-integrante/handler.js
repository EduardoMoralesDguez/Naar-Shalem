// Solo se ejecuta en el servidor. La clave administrativa nunca llega al navegador.
const ERRORES={
 email_address_not_authorized:'El correo del club todavía no está configurado. Por ahora no se puede enviar a esta dirección.',
 over_email_send_rate_limit:'Se alcanzó el límite de correos. Espera una hora y vuelve a intentarlo.',
 email_exists:'Ese correo ya tiene una cuenta. Usa otro o revisa la vinculación.',
 user_already_exists:'Ese correo ya tiene una cuenta. Usa otro o revisa la vinculación.',
 email_address_invalid:'El correo no es válido. Corrígelo en sus datos personales.'
};
// Auth responde en inglés: se traduce lo conocido y el resto queda en los registros de la función.
function mensaje(e){
 if(ERRORES[e?.code])return ERRORES[e.code];
 console.error('Invitación:',e?.code,e?.message);
 return e?.__isAuthError||!e?.message?'No se pudo enviar la invitación. Inténtalo más tarde.':e.message;
}
export function crearManejador({createClient,env}){
 return async request=>{
 const app=env('APP_URL');
 if(!app)return Response.json({error:'Falta configurar APP_URL en el servidor.'},{status:503});
 const origin=new URL(app).origin;
 const headers={'Access-Control-Allow-Origin':origin,'Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin'};
 const respuesta=(body,status=200)=>Response.json(body,{status,headers});
 if(request.headers.get('origin')&&request.headers.get('origin')!==origin)return respuesta({error:'Origen no permitido.'},403);
 if(request.method==='OPTIONS')return new Response(null,{status:204,headers});
 if(request.method!=='POST')return respuesta({error:'Método no permitido.'},405);
 try{
 const authorization=request.headers.get('authorization');
 if(!authorization?.startsWith('Bearer '))return respuesta({error:'Inicia sesión.'},401);
 const opciones={auth:{persistSession:false,autoRefreshToken:false,detectSessionInUrl:false}};
 const caller=createClient(env('SUPABASE_URL'),env('SUPABASE_ANON_KEY'),{...opciones,global:{headers:{Authorization:authorization}}});
 const {data:auth,error:authError}=await caller.auth.getUser(authorization.slice(7));
 if(authError||!auth?.user)return respuesta({error:'Sesión inválida.'},401);
 const {data:perfil,error:perfilError}=await caller.rpc('mi_perfil');
 if(perfilError||perfil?.length!==1||perfil[0].rol!=='directiva')return respuesta({error:'Solo Directiva puede invitar.'},403);
 const {id_usuario}=await request.json();
 if(!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(id_usuario||''))return respuesta({error:'Perfil inválido.'},400);
 const admin=createClient(env('SUPABASE_URL'),env('SUPABASE_SERVICE_ROLE_KEY'),opciones);
 const {data:invitacion,error:preError}=await admin.rpc('cuenta_invitacion_preparar',{p_usuario:id_usuario});
 if(preError)throw preError;
 if(!invitacion)return respuesta({error:'Directiva debe aprobar primero esta cuenta.'},409);
 const redirectTo=new URL('?activar=1',app).href;
 let authId=invitacion.auth_id;
 if(authId){
 const {data,error}=await admin.auth.admin.getUserById(authId);if(error)throw error;
 if(data?.user?.email?.toLowerCase()!==invitacion.correo)return respuesta({error:'El correo de la cuenta cambió. Revisa la vinculación.'},409);
 const {error:envio}=await admin.auth.resetPasswordForEmail(invitacion.correo,{redirectTo});if(envio)throw envio;
 }else{
 const {data,error}=await admin.auth.admin.inviteUserByEmail(invitacion.correo,{redirectTo});if(error)throw error;authId=data.user.id;
 const {error:vinculo}=await admin.rpc('cuenta_invitacion_vincular',{p_usuario:id_usuario,p_auth:authId});
 if(vinculo)return respuesta({error:'Se envió la invitación, pero no se pudo vincular el perfil. Directiva debe revisar la cuenta en Supabase antes de reintentar.'},409);
 }
 return respuesta({ok:true});
 }catch(e){return respuesta({error:mensaje(e)},400);}
 };
}
