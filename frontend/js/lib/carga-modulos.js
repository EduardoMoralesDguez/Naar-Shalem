// El menú vive en HTML; cada vista crea su DOM/CSS al abrirse por primera vez.
function modulo(importar,reiniciar,puedeSalir){
 let cargado,promesa;
 return {
  cargar(){
   if(!promesa)promesa=importar().then(m=>(cargado=m)).catch(error=>{promesa=null;throw error;});
   return promesa;
  },
  reiniciar(){cargado?.[reiniciar]();},
  puedeSalir(){return cargado?.[puedeSalir]()??true;},
 };
}
export const calendario=modulo(()=>import('../modules/calendario.js'),'reiniciarCalendario','puedeSalirCalendario');
export const organizacion=modulo(()=>import('../modules/organizacion.js'),'reiniciarOrganizacion','puedeSalirOrganizacion');
export const editor=modulo(()=>import('../modules/integrantes-admin.js'),'reiniciarEditor','puedeSalir');
export const cuotas=modulo(()=>import('../modules/cuotas.js'),'reiniciarCuotas','puedeSalirCuotas');
export const competencia=modulo(async()=>{const [m]=await Promise.all([import('../modules/competencia.js'),cuotas.cargar()]);return m;},'reiniciarCompetencia','puedeSalirCompetencia');

export const clases=modulo(()=>import('../modules/clases.js'),'reiniciarClases','puedeSalirClases');
export const especialidades=modulo(()=>import('../modules/especialidades-club.js'),'reiniciarEspecialidadesClub','puedeSalirEspecialidades');
export const ficha=modulo(()=>import('../modules/ficha-salud.js'),'reiniciarFicha','puedeSalirFicha');
export const hojaSalud=modulo(()=>import('../modules/hoja-salud.js'),'reiniciarHojaSalud','puedeSalirHojaSalud');
export const retos=modulo(()=>import('../modules/retos.js'),'reiniciarRetos','puedeSalirRetos');
export const tesoreria=modulo(()=>import('../modules/tesoreria.js'),'reiniciarTesoreria','puedeSalirTesoreria');
export const pagina=modulo(()=>import('../modules/pagina.js'),'reiniciarPagina','puedeSalirPagina');
export const solicitudes=modulo(()=>import('../modules/solicitudes.js'),'reiniciarSolicitudes','puedeSalirSolicitudes');
