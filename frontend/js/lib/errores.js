// Los mensajes del servidor en español explican una regla del club y se muestran tal cual.
// Los de red, PostgreSQL o la biblioteca se quedan en la consola.
const tecnico=/fetch|network|abort|signal|timed? ?out|timeout|violates|permission denied|does not exist|could not|schema cache|syntax|invalid|relation |column |function |jwt|token|row-level|unexpected|undefined|null value|non-2xx|\.sql|supabase|is not |cannot /i;
const red=/fetch|network|abort|signal|timed? ?out|timeout/i;
export const SIN_CONEXION='No hay conexión. Inténtalo de nuevo en un momento.';
export function mensajeError(error,alternativa='No se pudo completar. Inténtalo de nuevo.'){
 const texto=String(error?.message||'').trim();
 if(!navigator.onLine||red.test(texto)||/Abort|Timeout/.test(error?.name||''))return SIN_CONEXION;
 if(!texto||tecnico.test(texto)){console.error(error);return alternativa;}
 // El servidor pide «actualizar» ante un cambio simultáneo; las pantallas ya se recargan solas.
 return /Actualiza/i.test(texto)?texto.replace(/\s*(y )?\bactualiza\b[^.]*\.?$/i,'').replace(/\.?$/,'. Revisa y vuelve a intentarlo.'):texto;
}
export const esConflicto=error=>error?.code==='40001';
