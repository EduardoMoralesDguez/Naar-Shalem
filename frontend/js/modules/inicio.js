import { listarActividades } from '../services/calendario.js';
import { obtenerOrganizacion } from '../services/organizacion.js';
import { obtenerEstadoCiclo } from '../services/ciclo.js';
import { avisoCiclo } from '../lib/ciclo.js';
const $ = id => document.getElementById(id);
const fecha = valor => new Date(`${valor}T12:00:00`);
const nodo = (tag, texto, clase) => { const el = document.createElement(tag); el.textContent = texto; if (clase) el.className = clase; return el; };
const tipos = {regular:'Reunión', practica:'Práctica', parcial:'Reunión parcial', evento:'Evento'};
function pintarCiclo(estado, admin) {
  const aviso = avisoCiclo(estado, admin);
  $('inicioCiclo').hidden = !aviso;
  if (!aviso) return;
  $('inicioCicloTitulo').textContent = aviso.titulo;
  $('inicioCicloTexto').textContent = aviso.texto;
  $('inicioCicloEnlace').textContent = aviso.enlace || '';
  $('inicioCicloEnlace').hidden = !aviso.enlace;
}
export async function cargarInicio(perfil, vigente) {
  const partes = new Intl.DateTimeFormat('en', {timeZone:'America/Mexico_City',year:'numeric',month:'2-digit',day:'2-digit'}).formatToParts(new Date());
  const hoy = ['year','month','day'].map(t => partes.find(p => p.type === t).value).join('-');
  $('inicioFecha').textContent = fecha(hoy).toLocaleDateString('es-MX', {weekday:'long',day:'numeric',month:'long'});
  const admin = perfil.rol === 'directiva';
  const captura = ['directiva','consejero','capitan'].includes(perfil.rol);
  $('inicioNueva').hidden = !admin;
  $('inicioRegistrar').hidden = !admin;
  $('inicioConsultar').hidden = admin;
  $('inicioPuntosTexto').textContent = admin ? 'Asignar puntos' : 'Consultar puntos';
  $('inicioPuntos').hidden = !captura;
  for (const id of ['inicioIntegrantes','inicioAsistencia','inicioUnidades','inicioProxima']) $(id).textContent = '—';
  $('inicioEstado').textContent = navigator.onLine ? 'Portal del club' : 'Sin conexión';
  $('inicioEstado').parentElement.dataset.alerta = 'false';
  $('inicioCiclo').hidden = true;
  $('inicioDescripcion').textContent = 'Este es el estado general del club.';
  $('inicioAgenda').textContent = 'Cargando actividades…';
  $('inicioAvisoTitulo').textContent = 'Información del club';
  $('inicioAvisoTexto').textContent = 'Consulta el calendario para conocer las actividades programadas.';
  $('inicioAvisoEnlace').href = '#calendario';
  $('inicioAvisoEnlace').textContent = 'Ver calendario →';
  if (!navigator.onLine) { $('inicioAgenda').textContent = 'Conéctate para consultar las próximas actividades.'; return; }
  const hasta = `${Number(hoy.slice(0,4)) + 1}${hoy.slice(4)}`;
  const consultaCiclo = obtenerEstadoCiclo().catch(() => null);
  await Promise.allSettled([
    consultaCiclo.then(estado => {
      if (!vigente() || !estado) return;
      pintarCiclo(estado, admin);
      if (estado.situacion === 'vigente') return;
      $('inicioNueva').hidden = true;
      if (estado.situacion === 'sin_ciclo') $('inicioPuntos').hidden = true;
    }),
    Promise.all([obtenerOrganizacion(), consultaCiclo]).then(([panel, estadoCiclo]) => {
      if (!vigente()) return;
      const activos = panel.integrantes.filter(u => u.activo);
      $('inicioIntegrantes').textContent = activos.length;
      $('inicioUnidades').textContent = panel.unidades.filter(u => u.es_activa).length;
      const registros = panel.unidades.reduce((sum,u) => sum + Number(u.asistencia?.total || 0),0);
      const asistencias = panel.unidades.reduce((sum,u) => sum + Number(u.asistencia?.asistencias || 0) + Number(u.asistencia?.justificados || 0),0);
      $('inicioAsistencia').textContent = registros ? `${Math.round(asistencias * 100 / registros)}%` : '—';
      $('inicioAsistencia').title = 'Asistencias y justificados de las unidades en reuniones cerradas del ciclo.';
      const ciclo = panel.ciclos.find(c => c.id_ciclo === panel.id_ciclo);
      if (ciclo) $('inicioDescripcion').textContent = `Este es el estado general del club para el ciclo ${ciclo.anio}.`;
      const vencido = estadoCiclo?.situacion === 'vencido';
      $('inicioEstado').textContent = !panel.id_ciclo ? 'Sin ciclo abierto' : vencido ? `Ciclo ${estadoCiclo.anio} terminado` : panel.vigente ? 'Club en actividad' : 'Ciclo finalizado';
      $('inicioEstado').parentElement.dataset.alerta = String(!panel.id_ciclo || vencido);
      if (!panel.id_ciclo) return;
      const pendientes = activos.filter(u => !u.id_unidad && u.rol !== 'directiva').length;
      if (admin && pendientes) {
        $('inicioAvisoTitulo').textContent = 'Asignación de unidades';
        $('inicioAvisoTexto').textContent = `${pendientes} ${pendientes === 1 ? 'integrante activo está pendiente' : 'integrantes activos están pendientes'} de asignación a una unidad.`;
        $('inicioAvisoEnlace').href = '#organizacion';
        $('inicioAvisoEnlace').textContent = 'Revisar organización →';
      }
    }).catch(() => { if (vigente()) $('inicioAvisoTexto').textContent = 'No se pudo actualizar el resumen del club. Vuelve a Inicio para reintentar.'; }),
    listarActividades(hoy,hasta).then(lista => {
      if (!vigente()) return;
      const actividades = lista.filter(a => a.estado !== 'anulada' && (a.fecha_fin || a.fecha) >= hoy)
        .sort((a,b) => `${a.fecha} ${a.hora}`.localeCompare(`${b.fecha} ${b.hora}`));
      $('inicioAgenda').replaceChildren();
      if (!actividades.length) { $('inicioProxima').textContent = 'Sin programar'; $('inicioAgenda').append(nodo('p','No hay actividades programadas para los próximos doce meses.','inicio-vacio')); return; }
      const siguiente = actividades[0];
      $('inicioProxima').textContent = `${siguiente.fecha === hoy ? 'Hoy' : fecha(siguiente.fecha).toLocaleDateString('es-MX',{day:'numeric',month:'short'})} · ${(siguiente.hora || '').slice(0,5)}`;
      for (const a of actividades.slice(0,5)) {
        const enlace = nodo('a','','inicio-actividad'); enlace.href = a.tipo === 'regular' ? `#competencia/puntaje/${a.id}` : '#calendario';
        const dia = nodo('span','','inicio-dia'); dia.append(nodo('strong',fecha(a.fecha).getDate()),nodo('span',fecha(a.fecha).toLocaleDateString('es-MX',{month:'short'})));
        const detalle = nodo('span','','inicio-detalle'); detalle.append(nodo('strong',a.nombre),nodo('span',`${fecha(a.fecha).toLocaleDateString('es-MX',{weekday:'long'})} · ${(a.hora || '').slice(0,5)}${a.fecha_fin && a.fecha_fin !== a.fecha ? ` · Hasta ${fecha(a.fecha_fin).toLocaleDateString('es-MX',{day:'numeric',month:'short'})}` : ''}`));
        enlace.append(dia,detalle,nodo('span',tipos[a.tipo] || 'Actividad','inicio-tipo'),nodo('span','›','inicio-flecha'));
        $('inicioAgenda').append(enlace);
      }
    }).catch(() => { if (vigente()) $('inicioAgenda').textContent = 'No se pudieron cargar las actividades. Abre el calendario para reintentar.'; })
  ]);
}
