import {crearRpc} from '../lib/rpc.js';
const rpc=crearRpc();
let copia=null,hora=0,consulta=null,revision=0;
export function invalidarCiclo(){copia=null;consulta=null;revision++;}
// Se consulta al navegar: una copia breve evita repetir la lectura en cada pantalla.
export async function obtenerEstadoCiclo(){
 if(copia&&Date.now()-hora<60000)return copia;
 if(!consulta){
  const rev=revision,actual=rpc('estado_ciclo').then(estado=>{if(rev===revision){copia=estado;hora=Date.now();}return estado;}).finally(()=>{if(consulta===actual)consulta=null;});
  consulta=actual;
 }
 return consulta;
}
