// frontend/js/services/catalogo.js

import { firmarFotos } from './fotos.js';
import { obtenerSupabase } from '../lib/supabase.js';
import { consultarTodasLasFilas } from '../lib/consultas.js';

let enCurso=null,memoria=null,vence=0,revision=0;
export function invalidarCatalogo(){revision++;enCurso=null;memoria=null;vence=0;}
export function obtenerUsuarios(forzar=false) {
  if(forzar)invalidarCatalogo();
  if(memoria&&Date.now()<vence)return Promise.resolve(memoria);
  if(enCurso)return enCurso;
  const actual=revision;
  const solicitud=cargarUsuarios().then(filas=>{if(actual===revision){memoria=filas;vence=Date.now()+30000;}return filas;}).finally(()=>{if(enCurso===solicitud)enCurso=null;});
  enCurso=solicitud;return solicitud;
}
async function cargarUsuarios() {
  const filas = await consultarTodasLasFilas(() =>
    obtenerSupabase()
      .rpc('directorio_completo')
      .order('nombres')
      .order('apellido')
      .order('id_usuario')
  );

  return firmarFotos(filas);
}

export async function obtenerProgreso(idUsuario, cobraCuotas = true) {
  const supabase = obtenerSupabase();

  const [asistencias, cuotas] = await Promise.all([
    supabase.rpc('asistencia_resumen', { p_usuario: idUsuario }).then(({ data, error }) => { if (error) throw error; return data; }),
    cobraCuotas ? supabase.rpc('cuotas_resumen', { p_usuario: idUsuario }).then(({ data, error }) => { if (error) throw error; return data; }) : Promise.resolve(null),
  ]);

  const progreso = {cuotas: {total_pagado: 0, semanas_pagadas: 0, semanas_registradas: 0, porcentaje: 0}};
  progreso.asistencia = asistencias;
  if (cuotas) progreso.cuotas = cuotas;
  return progreso;
}

export async function obtenerEspecialidades(idUsuario) {
  const especialidades = await consultarTodasLasFilas(() =>
    obtenerSupabase()
      .rpc('especialidades_visibles', {
        p_id_usuario: idUsuario,
      })
      .order('id_especialidad')
  );

  return especialidades.sort((a, b) =>
    a.nombre.localeCompare(b.nombre, 'es')
  );
}
