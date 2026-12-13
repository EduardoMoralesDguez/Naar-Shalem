import {crearRpc} from '../lib/rpc.js';
import { obtenerSupabase } from '../lib/supabase.js';
const rpc = crearRpc(15000);
export const obtenerCuotas = () => rpc('cuotas_panel');
export const enviarCuota = o => rpc('cuotas_operar', { p_operacion: o.id, p_accion: o.accion, p_datos: o.datos });
// Cobros del capitán que llegaron tarde o chocaron con un cierre.
export const obtenerCobrosPorRevisar = () => rpc('cobros_por_revisar');
export const resolverCobro = (id, accion) => rpc('cobro_resolver', { p_id: id, p_accion: accion });
export async function verificarCuenta(id) {
  const { data, error } = await obtenerSupabase().auth.getSession();
  if (error || data.session?.user.id !== id) throw new Error('Inicia sesión con la cuenta que guardó estos movimientos.');
  const perfiles = await rpc('mi_perfil');
  if (!perfiles?.length) throw new Error('La cuenta ya no tiene un perfil activo.');
}
