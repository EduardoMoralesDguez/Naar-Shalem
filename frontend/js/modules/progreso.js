// frontend/js/modules/progreso.js

import { META_CUOTAS, FORMATO_MONEDA } from '../config.js';
import { obtenerProgreso } from '../services/catalogo.js';

const dashboard = document.getElementById('dashboard');
const dashboardError = document.getElementById('dashboardError');
const dashboardMetricas = document.getElementById('dashboardMetricas');

const asistenciaPorcentaje = document.getElementById('asistenciaPorcentaje');
const asistenciaBarra = document.getElementById('asistenciaBarra');
const asistenciaDetalle = document.getElementById('asistenciaDetalle');

const cuotasPorcentaje = document.getElementById('cuotasPorcentaje');
const cuotasBarra = document.getElementById('cuotasBarra');
const cuotasDetalle = document.getElementById('cuotasDetalle');
const totalPagado = document.getElementById('totalPagado');

const formatoMoneda = new Intl.NumberFormat(FORMATO_MONEDA.locale, {
  style: 'currency',
  currency: FORMATO_MONEDA.currency,
  maximumFractionDigits: 2,
});

export function reiniciarProgreso() {
  dashboard.hidden = true;
  dashboardError.hidden = true;
  dashboardError.textContent = '';
}

function pintarProgreso({ asistencia, cuotas }, cobraCuotas,admin) {
  dashboardMetricas.classList.toggle('solo-asistencia', !cobraCuotas);
  cuotasPorcentaje.closest('.metrica').hidden = !cobraCuotas;
  totalPagado.closest('.total-pagado').hidden = !cobraCuotas||!admin;
  const hayAsistencia = asistencia.total_registros > 0;
  asistenciaPorcentaje.textContent = hayAsistencia ? `${asistencia.porcentaje}%` : '';
  asistenciaBarra.style.width = `${asistencia.porcentaje}%`;

  asistenciaDetalle.textContent = !hayAsistencia
    ? 'Aún no hay reuniones registradas.'
    : `${asistencia.asistencias} de ${asistencia.total_registros} reuniones` +
      (asistencia.justificados ? ` y ${asistencia.justificados} justificadas` : '');

  if (!cobraCuotas) return;

  const hayCuotas = cuotas.semanas_registradas !== 0;
  cuotasPorcentaje.textContent = hayCuotas ? `${cuotas.porcentaje}%` : '';
  cuotasBarra.style.width = `${cuotas.porcentaje}%`;

  cuotasBarra.classList.toggle(
    'bajo-meta',
    hayCuotas && cuotas.porcentaje < META_CUOTAS
  );

  cuotasDetalle.hidden = !admin && hayCuotas;
  cuotasDetalle.textContent = !hayCuotas ? 'Aún no hay cuotas.' : !admin ? '' :
    `${cuotas.semanas_pagadas} de ${cuotas.semanas_registradas} cuotas pagadas`;

  totalPagado.textContent = admin?formatoMoneda.format(cuotas.total_pagado):'';
}

export async function cargarProgreso(idUsuario, sigueVigente, cobraCuotas = true,admin=false) {
  try {
    const progreso = await obtenerProgreso(idUsuario, cobraCuotas);

    if (!sigueVigente()) return;

    pintarProgreso(progreso, cobraCuotas,admin);
    dashboardError.hidden = true;
    dashboardMetricas.hidden = false;
    dashboard.hidden = false;
  } catch (error) {
    if (!sigueVigente()) return;

    console.error('Error al cargar progreso desde Supabase:', error);

    dashboardError.textContent =
      'No se pudo cargar el progreso.';
    dashboardError.hidden = false;
    dashboardMetricas.hidden = true;
    dashboard.hidden = false;
  }
}