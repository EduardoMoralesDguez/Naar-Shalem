// Avisos web: firma VAPID (RFC 8292) y contenido cifrado aes128gcm (RFC 8291), solo con WebCrypto.
const codificar=t=>new TextEncoder().encode(t);
export const aBase64=b=>btoa(String.fromCharCode(...new Uint8Array(b))).replaceAll('+','-').replaceAll('/','_').replace(/=+$/,'');
export const deBase64=t=>Uint8Array.from(atob(t.replaceAll('-','+').replaceAll('_','/')),c=>c.charCodeAt(0));
const unir=(...partes)=>{const r=new Uint8Array(partes.reduce((s,p)=>s+p.length,0));let n=0;for(const p of partes){r.set(p,n);n+=p.length;}return r;};
const CURVA={name:'ECDSA',namedCurve:'P-256'},ACUERDO={name:'ECDH',namedCurve:'P-256'};

export async function crearLlaves(){
 const par=await crypto.subtle.generateKey(CURVA,true,['sign','verify']);
 return {publica:aBase64(await crypto.subtle.exportKey('raw',par.publicKey)),privada:await crypto.subtle.exportKey('jwk',par.privateKey)};
}
// Identifica al club ante Google, Apple, Microsoft o Mozilla. Dura 12 horas como máximo.
export async function firmar(direccion,{publica,privada},contacto,ahora=Date.now()){
 const {kty,crv,x,y,d}=privada,llave=await crypto.subtle.importKey('jwk',{kty,crv,x,y,d},CURVA,false,['sign']);
 const cuerpo=[{typ:'JWT',alg:'ES256'},{aud:new URL(direccion).origin,exp:Math.floor(ahora/1000)+43200,sub:contacto}].map(p=>aBase64(codificar(JSON.stringify(p)))).join('.');
 return `vapid t=${cuerpo}.${aBase64(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},llave,codificar(cuerpo)))}, k=${publica}`;
}
async function derivar(secreto,sal,info,bytes){
 const llave=await crypto.subtle.importKey('raw',secreto,'HKDF',false,['deriveBits']);
 return new Uint8Array(await crypto.subtle.deriveBits({name:'HKDF',hash:'SHA-256',salt:sal,info},llave,bytes*8));
}
// Solo el celular que se registró puede leer el contenido. sal y par se fijan únicamente en la prueba con el ejemplo oficial.
export async function cifrar(texto,{p256dh,auth},{sal=crypto.getRandomValues(new Uint8Array(16)),par=null}={}){
 par??=await crypto.subtle.generateKey(ACUERDO,true,['deriveBits']);
 const suya=deBase64(p256dh),mia=new Uint8Array(await crypto.subtle.exportKey('raw',par.publicKey));
 const comun=new Uint8Array(await crypto.subtle.deriveBits({name:'ECDH',public:await crypto.subtle.importKey('raw',suya,ACUERDO,false,[])},par.privateKey,256));
 const base=await derivar(comun,deBase64(auth),unir(codificar('WebPush: info\0'),suya,mia),32);
 const llave=await crypto.subtle.importKey('raw',await derivar(base,sal,codificar('Content-Encoding: aes128gcm\0'),16),'AES-GCM',false,['encrypt']);
 const cifrado=new Uint8Array(await crypto.subtle.encrypt({name:'AES-GCM',iv:await derivar(base,sal,codificar('Content-Encoding: nonce\0'),12)},llave,unir(codificar(texto),new Uint8Array([2]))));
 return unir(sal,new Uint8Array([0,0,16,0,mia.length]),mia,cifrado);
}
