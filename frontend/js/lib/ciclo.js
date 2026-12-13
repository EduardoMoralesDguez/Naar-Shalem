// Reglas de navegación y avisos según la situación del ciclo. El servidor valida cada operación.
export const periodoDe=(periodos,fecha)=>(periodos||[]).find(p=>p.desde<=fecha&&p.hasta>=fecha)||null;

// Devuelve el destino obligatorio, o null si la ruta puede abrirse.
export function desvioPorCiclo(ruta,estado,admin){
 if(!estado||!['sin_ciclo','vencido'].includes(estado.situacion))return null;
 const seccion=ruta.split('/')[0];
 if(estado.situacion==='vencido'){
  // Competencia y Administración siguen disponibles para terminar y cerrar el año anterior.
  if(!admin||!(['calendario','organizacion'].includes(seccion)||ruta==='administracion/asignaciones'))return null;
  return {ruta:'periodos',texto:`El ciclo ${estado.anio} terminó. Ciérralo y crea el ciclo ${estado.anio_actual} para continuar.`};
 }
 if(!['calendario','organizacion','competencia','administracion'].includes(seccion)||ruta==='administracion/solicitudes')return null;
 // Las solicitudes de ingreso no dependen del ciclo.
 if(admin&&ruta==='administracion')return {ruta:'administracion/solicitudes',texto:''};
 return admin?{ruta:'periodos',texto:`Primero crea el ciclo ${estado.anio_actual}.`}:{ruta:'inicio',texto:`La Directiva aún no ha abierto el ciclo ${estado.anio_actual}.`};
}

export function avisoCiclo(estado,admin){
 if(!estado)return null;
 const {situacion,anio,anio_actual:actual,finalizado}=estado;
 if(situacion==='sin_ciclo')return admin
  ?{titulo:`No se ha abierto el ciclo ${actual}`,texto:'Créalo para usar Calendario, Competencia y Organización. Los perfiles de los integrantes se conservan.',enlace:'Crear ciclo'}
  :{titulo:`La Directiva aún no ha abierto el ciclo ${actual}`,texto:'Mientras tanto puedes consultar tu perfil y el directorio.'};
 if(situacion==='vencido')return admin
  ?{titulo:`Falta abrir el ciclo ${actual}`,texto:finalizado?`El ciclo ${anio} ya está cerrado. Crea el ciclo ${actual} para comenzar el año.`:`El ciclo ${anio} terminó. Cierra sus periodos, finaliza el ciclo y crea el de ${actual}.`,enlace:finalizado?'Crear ciclo':'Cerrar ciclo'}
  :{titulo:`La Directiva aún no ha abierto el ciclo ${actual}`,texto:`Por ahora se muestra la información del ciclo ${anio}.`};
 if(!admin)return null;
 if(finalizado)return {titulo:`El ciclo ${anio} está cerrado`,texto:`Cuando el club esté listo, crea el ciclo ${anio+1}.`,enlace:'Periodos y ciclos'};
 if(anio===actual&&!periodoDe(estado.periodos,estado.hoy))return {titulo:'No hay un periodo para hoy',texto:'Crea el periodo del mes para registrar los puntos de las unidades.',enlace:'Crear periodo'};
 return null;
}
