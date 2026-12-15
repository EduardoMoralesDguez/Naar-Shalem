// Fechas AAAA-MM-DD escritas como se dicen: «18 al 20 de diciembre».
const dia=f=>new Date(f+'T12:00:00');
export const fechaTexto=(f,conAnio=false)=>dia(f).toLocaleDateString('es-MX',{day:'numeric',month:'long',...(conAnio?{year:'numeric'}:{})});
export const rangoFechas=(desde,hasta)=>!hasta||hasta===desde?fechaTexto(desde):desde.slice(0,7)===hasta.slice(0,7)?`${dia(desde).getDate()} al ${fechaTexto(hasta)}`:`${fechaTexto(desde)} al ${fechaTexto(hasta)}`;
