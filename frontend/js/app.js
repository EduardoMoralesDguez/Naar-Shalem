import {permiso,leerPermiso,olvidarPermiso} from './lib/permiso.js';
import {iniciarActualizaciones} from './modules/actualizacion.js';
import {mostrarPersonales,limpiarPersonales} from './modules/personales.js';
import {fichasPendientes,sinNacimiento} from './services/personales.js';
import {mostrarActivacion,esActivacion,abrirActivacion} from './modules/activar-cuenta.js';
import {mostrarSinAcceso,ocultarSinAcceso,impideEntrar} from './modules/sin-acceso.js';
import {cuentaSituacion} from './services/acceso.js';
import {mostrarAcceso} from './modules/recuperar.js';
import {mostrarPortada} from './modules/portada.js';
import {obtenerEstadoCiclo,invalidarCiclo} from './services/ciclo.js';
import {desvioPorCiclo} from './lib/ciclo.js';
import {actualizarResultados,limpiarResultados} from './modules/publicaciones.js';
import { cargarInicio, mostrarPendientes } from './modules/inicio.js';
import { reiniciarCuadernilloPerfil, cargarCuadernilloPerfil } from './modules/cuadernillo-perfil.js';
import * as modulos from './lib/carga-modulos.js';
import {actualizarPanel} from './lib/panel.js';
import {pendientesPuntajes,iniciarCompetenciaLocal,actualizarCompetenciaCompleta} from './services/competencia-local.js';
import {obtenerPuntajePerfil} from './services/competencia.js';
import {pendientesAsistencias} from './services/asistencias-offline.js';
import {configurarColores} from './lib/colores.js';
import {mensajeError} from './lib/errores.js';
import {alVolver,hayDialogo} from './lib/recarga.js';
// frontend/js/app.js
import { SUPABASE_URL } from './config.js';
import { soltarAvisos } from './lib/celular.js';
import { localCuotas, recordarCuenta, olvidarCuenta, cuentaRecordada } from './lib/cuotas-local.js';
import { obtenerSupabase } from './lib/supabase.js';

import {
  iniciarSesion,
  cerrarSesion,
  obtenerMiPerfil,
} from './services/auth.js';

import { ponerOjito } from './lib/ojito.js';
import { segundosDeEspera, registrarFallo, registrarBloqueo, olvidarIntentos } from './lib/intentos.js';
import { obtenerUsuarios, invalidarCatalogo } from './services/catalogo.js';

import {
  obtenerIntegranteEditable,
  cambiarEstado,
} from './services/integrantes-admin.js';

import {
  mostrarUsuarios,
  mostrarFiltroFichas,
  mostrarPerfil,
  mostrarFoto,
  limpiarUsuarios,
  nombreRol,
} from './modules/usuarios.js';



import {
  reiniciarProgreso,
  cargarProgreso,
} from './modules/progreso.js';

import {
  reiniciarEspecialidades,
  cargarEspecialidades,
} from './modules/especialidades.js';



const $ = id => document.getElementById(id);


const reiniciarCompetencia=()=>modulos.competencia.reiniciar();
const reiniciarOrganizacion=()=>modulos.organizacion.reiniciar();
const reiniciarCalendario=()=>modulos.calendario.reiniciar();
const reiniciarEditor=()=>modulos.editor.reiniciar();
const reiniciarCuotas=()=>modulos.cuotas.reiniciar();
const puedeSalirCompetencia=()=>modulos.competencia.puedeSalir();
const puedeSalirOrganizacion=()=>modulos.organizacion.puedeSalir();
const puedeSalirCalendario=()=>modulos.calendario.puedeSalir();
const puedeSalir=()=>modulos.editor.puedeSalir();
const puedeSalirCuotas=()=>modulos.cuotas.puedeSalir();
const pendientesCuotas=async id=>id?(await localCuotas(id)).cola.length:0;
async function abrirModulo(nombre,funcion,id,args){
 const rev=vistaRevision;
 const m=await modulos[nombre].cargar();
 if(rev!==vistaRevision)return;
 $(id).hidden=false;
 return m[funcion](...args);
}
const abrirCompetencia=(...args)=>abrirModulo('competencia','abrirCompetencia','vistaCompetencia',args);
const abrirOrganizacion=(...args)=>abrirModulo('organizacion','abrirOrganizacion','vistaOrganizacion',args);
const abrirCalendario=(...args)=>abrirModulo('calendario','abrirCalendario','vistaCalendario',args);
const abrirEditor=(...args)=>abrirModulo('editor','abrirEditor','editor',args);

const vistas = [
  'inicio',
  'directorio',
  'vistaPerfil',
  'editor',
  'vistaCuotas',
  'vistaCalendario',
  'vistaOrganizacion',
  'vistaCompetencia',
  'vistaSolicitudes',
  'vistaEspecialidades',
  'vistaClases',
  'vistaSalud',
  'vistaFicha',
  'vistaRetos',
  'vistaTesoreria',
  'vistaPagina',
];

let perfil = null;
let usuarios = [];
let sesion = null;
let authRevision = 0;
let vistaRevision = 0;
let rutaActual = '';
let rutaPrevia = '';
// Rutas abiertas en esta sesión: la flecha de regresar vuelve por ellas sin salir del portal.
let recorrido = [];
let token;
let temporizador;
let cerrando = false;
let cambiandoEstado = false;

const admin = () => perfil?.rol === 'directiva';

function aviso(texto, accion = null) {
  $('avisoGlobal').textContent = texto;
  $('avisoGlobal').hidden = !texto;
  if (!accion) return;
  const boton = document.createElement('button');
  boton.type = 'button';
  boton.className = 'boton-volver';
  boton.textContent = accion.texto;
  boton.onclick = accion.alPulsar;
  $('avisoGlobal').append(boton);
}

function ocultarVistas() {
  vistas.forEach(id => { if($(id))$(id).hidden = true; });
  reiniciarProgreso();
  reiniciarEspecialidades();
  reiniciarCuadernilloPerfil();
}

function limpiar() {
  ocultarSinAcceso();
  limpiarPersonales();
  limpiarResultados();
  invalidarCatalogo();
  invalidarCiclo();
  olvidarPermiso();
  authRevision += 1;
  vistaRevision += 1;
  perfil = null;
  usuarios = [];
  rutaActual = '';
  rutaPrevia = '';
  recorrido = [];

  reiniciarCuotas();
  reiniciarCalendario();
  reiniciarOrganizacion();
  reiniciarCompetencia();
  modulos.solicitudes.reiniciar();
  modulos.especialidades.reiniciar();
  modulos.clases.reiniciar();
  modulos.hojaSalud.reiniciar();
  modulos.ficha.reiniciar();
  modulos.retos.reiniciar();
  modulos.tesoreria.reiniciar();
  modulos.pagina.reiniciar();
  reiniciarEditor();
  limpiarUsuarios();
  ocultarVistas();
  aviso('');

  actualizarPanel('inicio');
  $('aplicacion').hidden = true;
  $('barraSesion').hidden = true;
  $('sesionNombre').textContent = '';
  $('sesionRol').textContent = '';
  $('sesionAvatar').replaceChildren();
}

function estado(texto, reintentar = false) {
  ocultarSinAcceso();
  mostrarPortada(false);
  $('panelLogin').hidden = true;
  $('panelEstadoAcceso').hidden = false;
  $('estadoAcceso').textContent = texto;
  $('reintentarAcceso').hidden = !reintentar;
}

function cuenta() {
  configurarColores(usuarios);
  window.dispatchEvent(new Event('integrantes-actualizados'));
  if(navigator.onLine&&sesion?.user.id) void localCuotas(sesion.user.id,d=>{d.colores=usuarios.map(u=>({id_usuario:u.id_usuario,color_clase:u.color_clase,clase:u.clase,unidad:u.unidad,es_directiva:u.es_directiva,rol:u.rol}));});
  const usuario = usuarios.find(
    integrante => integrante.id_usuario === perfil.id_usuario
  ) || perfil;

  $('sesionNombre').textContent =
    `${usuario.nombres} ${usuario.apellido}`;

  $('panelPeriodos').hidden = !admin();
  $('panelPeriodos').dataset.restringido = String(!admin());
  $('panelTesoreria').hidden = !admin();
  $('panelTesoreria').dataset.restringido = String(!admin());
  $('panelAdministracion').hidden = !admin();
  $('panelAdministracion').dataset.restringido = String(!admin());
  $('panelPagina').hidden = !permiso.administrador;
  $('panelPagina').dataset.restringido = String(!permiso.administrador);
  $('sesionRol').textContent = nombreRol(perfil.rol);
  $('saludoNombre').textContent = usuario.nombres;
  $('miPerfil').href = `#perfil/${perfil.id_usuario}`;

  mostrarFoto($('sesionAvatar'), usuario);
}

const fechaCorta = valor => new Date(`${valor}T12:00:00`).toLocaleDateString('es-MX', { day: 'numeric', month: 'short' });
const contarPendientes = async (id = sesion?.user.id) => (await pendientesCuotas(id)) + (await pendientesAsistencias(id)) + (await pendientesPuntajes(id));

// Desde Inicio también se envía lo guardado en el teléfono; cada captura conserva su identificador y no se duplica.
async function enviarDesdeInicio() {
  const id = sesion?.user.id, actual = vistaRevision;
  if (!perfil || !id || rutaActual !== 'inicio') return;
  let total = await contarPendientes(id);
  if (total && navigator.onLine && actual === vistaRevision) {
    iniciarCompetenciaLocal(id);
    try { await actualizarCompetenciaCompleta(); } catch { /* Se reintenta mientras la aplicación esté abierta. */ }
    total = await contarPendientes(id);
  }
  if (actual === vistaRevision && perfil) mostrarPendientes(total);
}
setInterval(() => { if (navigator.onLine && !hayDialogo()) void enviarDesdeInicio().catch(() => {}); }, 30000);

async function renderRuta(forzar = false) {
  if (!perfil || cerrando) return;

  let ruta = location.hash.slice(1) || 'inicio';

  if (
    !forzar &&
    (
      cambiandoEstado ||
      !puedeSalir() ||

      !puedeSalirCuotas() || !puedeSalirCalendario() || !puedeSalirOrganizacion() || !puedeSalirCompetencia() || !modulos.solicitudes.puedeSalir() || !modulos.especialidades.puedeSalir() || !modulos.clases.puedeSalir() || !modulos.hojaSalud.puedeSalir() || !modulos.ficha.puedeSalir() || !modulos.retos.puedeSalir() || !modulos.tesoreria.puedeSalir() || !modulos.pagina.puedeSalir()
    )
  ) {
    history.replaceState(null, '', `#${rutaActual || 'inicio'}`);
    return;
  }

  // Una sección que la cuenta no puede abrir termina en Inicio con una explicación.
  let motivo = '';
  if (ruta === 'integrantes') ruta = 'consultar';
  if (!admin() && /^(registrar$|editar\/|ficha\/|consultar\/salud$)/.test(ruta)) ruta = 'consultar';

  if (
    !/^(inicio|periodos(?:\/(?:ciclo|\d{4}-\d{2}-\d{2}))?|competencia(?:\/(?:puntaje(?:\/[0-9a-f-]{36})?|resultados(?:\/[0-9a-f-]{36})?|retos|admin|criterios|cortes|bitacora|finanzas))?|administracion(?:\/(?:criterios|cortes|bitacora|finanzas|asignaciones(?:\/(?:sin-unidad|sin-inscripcion|[0-9a-f-]{36}))?|ciclos|solicitudes))?|tesoreria(?:\/(?:cobros(?:\/[0-9a-f-]{36})?|integrantes(?:\/[0-9a-f-]{36})?|parches|gastos|reporte))?|pagina(?:\/(?:directiva|cuentas|estado|historial))?|organizacion|especialidades(?:\/(?:cursos|biblioteca|[0-9a-f-]{36}))?|clases(?:\/[0-9a-f-]{36}(?:\/(?:alumnos|tareas))?)?|calendario(?:\/(?:nueva|turnos|\d{4}-\d{2}-\d{2}))?|cuotas|asistencias(?:\/[0-9a-f-]{36})?|consultar(?:\/(?:sin-ficha|sin-fecha|salud))?|registrar|perfil\/[0-9a-f-]{36}|ficha\/[0-9a-f-]{36}|editar\/[0-9a-f-]{36})$/.test(ruta)
  ) {
    ruta = 'inicio';
  }

  if(ruta.startsWith('asistencias'))ruta='competencia/puntaje'+(ruta.split('/')[1]?'/'+ruta.split('/')[1]:'');
  // Cada cuenta tiene sus cuotas en un lugar: Directiva en el historial, el capitán al cobrar. Los demás no ven dinero.
  if(ruta==='cuotas')ruta=admin()?'administracion/finanzas':['capitan','subcapitan'].includes(perfil.rol)?'competencia/puntaje':'inicio';
  if (/^competencia\/(admin|criterios|cortes|bitacora|finanzas)$/.test(ruta)) ruta='administracion/'+(ruta.split('/')[1]==='admin'?'criterios':ruta.split('/')[1]);
  if(ruta==='administracion')ruta='administracion/solicitudes';
  if(ruta==='administracion/cortes'||ruta==='administracion/ciclos')ruta='periodos';
  if(/^(administracion|periodos|tesoreria)/.test(ruta) && !admin()){ruta='inicio';motivo='Esa sección es solo para la Directiva.';}
  // Estas pantallas muestran acciones que dependen de ser administrador de la página.
  if (admin() && navigator.onLine && /^(pagina|periodos|registrar|editar|perfil|administracion\/asignaciones)/.test(ruta)) {
    const rev = authRevision, direccion = location.hash;
    await leerPermiso();
    if (rev !== authRevision || !perfil || location.hash !== direccion) return;
  }
  if(ruta.startsWith('pagina') && navigator.onLine && !permiso.administrador){ruta='inicio';motivo='Esa sección es solo para el administrador de la página.';}
  if (!navigator.onLine && (ruta === 'competencia/retos' || !/^(inicio|competencia|administracion|periodos)/.test(ruta))){ruta='inicio';motivo='Necesitas conexión para abrir esa sección.';}
  // El aviso de Inicio abre el directorio ya filtrado.
  const sinFicha = ruta === 'consultar/sin-ficha' && admin(), sinFecha = ruta === 'consultar/sin-fecha' && admin();
  if (ruta === 'consultar/sin-ficha' || ruta === 'consultar/sin-fecha') ruta = 'consultar';
  history.replaceState(null, '', `#${ruta}`);
  if (rutaActual !== ruta) rutaPrevia = rutaActual;
  rutaActual = ruta;
  if (recorrido.at(-2) === ruta) recorrido.pop(); else if (recorrido.at(-1) !== ruta) recorrido.push(ruta);
  $('botonRegresar').hidden = ruta === 'inicio';
  actualizarPanel(ruta);

  const actual = ++vistaRevision;
  // «hashchange» llega después de cambiar la dirección: no se reescribe un destino que aún no se atiende.
  const mismaDireccion = () => location.hash === `#${ruta}`;

  reiniciarCuotas();
  reiniciarCalendario();
  reiniciarOrganizacion();
  reiniciarCompetencia();
  modulos.solicitudes.reiniciar();
  modulos.especialidades.reiniciar();
  modulos.clases.reiniciar();
  modulos.hojaSalud.reiniciar();
  modulos.ficha.reiniciar();
  modulos.retos.reiniciar();
  modulos.tesoreria.reiniciar();
  modulos.pagina.reiniciar();
  reiniciarEditor();
  ocultarVistas();
  aviso(motivo);

  actualizarResultados(perfil.id_usuario,ruta==='inicio');
  try {
    if (navigator.onLine && /^(calendario|organizacion|competencia|administracion)/.test(ruta)) {
      // Sin respuesta no se bloquea la navegación: el servidor valida cada operación.
      const desvio = desvioPorCiclo(ruta, await obtenerEstadoCiclo().catch(() => null), admin());
      if (actual !== vistaRevision || !perfil) return;
      if (desvio) {
        if (!mismaDireccion()) return;
        history.replaceState(null, '', `#${desvio.ruta}`);
        await renderRuta(true);
        if (rutaActual === desvio.ruta && perfil) aviso(desvio.texto);
        return;
      }
    }
    if (ruta === 'inicio') {

      const vigente = () => actual === vistaRevision && !!perfil;
      void cargarInicio(perfil, vigente);
      void enviarDesdeInicio().catch(() => {});
      $('inicio').hidden = false;
    } else if(ruta==='administracion/solicitudes'){
      await abrirModulo('solicitudes','abrirSolicitudes','vistaSolicitudes',[perfil]);
    } else if (ruta.startsWith('ficha/')) {
      const id = ruta.split('/')[1];
      if (!usuarios.length) { const lista = await obtenerUsuarios(); if (actual !== vistaRevision || !perfil) return; usuarios = lista; }
      const u = usuarios.find(x => x.id_usuario === id);
      await abrirModulo('ficha','abrirFicha','vistaFicha',[id,u ? `${u.nombres} ${u.apellido}` : '']);
    } else if (ruta === 'consultar/salud') {
      await abrirModulo('hojaSalud','abrirHojaSalud','vistaSalud',[perfil,rutaPrevia.startsWith('perfil/')]);
    } else if (ruta.startsWith('especialidades')) {
      await abrirModulo('especialidades','abrirEspecialidades','vistaEspecialidades',[perfil,ruta.split('/')[1]||null]);
    } else if (ruta.startsWith('clases')) {
      await abrirModulo('clases','abrirClases','vistaClases',[perfil,...ruta.split('/').slice(1)]);
    } else if (ruta.startsWith('periodos')) {
      await abrirCompetencia(perfil,'cortes',sesion.user.id,ruta.split('/')[1]||null);
      // El formulario ya se abrió: volver a esta pantalla no debe ofrecerlo otra vez.
      if (actual === vistaRevision) { rutaActual = 'periodos'; if (mismaDireccion()) history.replaceState(null, '', '#periodos'); }
    } else if (ruta.startsWith('administracion') && !ruta.startsWith('administracion/asignaciones')) {
      await abrirCompetencia(perfil, ruta.split('/')[1] || 'criterios', sesion.user.id);
    } else if (ruta.startsWith('tesoreria')) {
      await abrirModulo('tesoreria','abrirTesoreria','vistaTesoreria',ruta.split('/').slice(1));
    } else if (ruta.startsWith('pagina')) {
      await abrirModulo('pagina','abrirPagina','vistaPagina',[perfil,ruta.split('/')[1]]);
    } else if (ruta === 'competencia/retos') {
      await abrirModulo('retos','abrirRetos','vistaRetos',[]);
    } else if (ruta.startsWith('competencia')) {

      await abrirCompetencia(perfil,ruta.split('/')[1],sesion.user.id,ruta.split('/')[2]||null);
    } else if (ruta === 'organizacion' || ruta.startsWith('administracion/asignaciones')) {

      const [, seccion = 'unidades', filtro = null] = ruta.split('/');
      await abrirOrganizacion(perfil, async () => { const rev = authRevision; const lista = await obtenerUsuarios(true); if (rev !== authRevision) return; usuarios = lista; cuenta(); }, seccion, filtro, rutaPrevia.startsWith('perfil/'));

    } else if (ruta.startsWith('calendario')) {

      await abrirCalendario(perfil, ruta.split('/')[1] || null);

    } else if (ruta === 'registrar' || ruta.startsWith('editar/')) {
      $('editor').hidden = false;

      await abrirEditor(ruta.split('/')[1] || null, async id => {
        const revision = authRevision;
        const lista = await obtenerUsuarios(true);

        if (revision !== authRevision) return;

        usuarios = lista;
        cuenta();
        location.hash = `perfil/${id}`;
      });
    } else {
      const lista = await obtenerUsuarios();

      if (actual !== vistaRevision || !perfil) return;

      usuarios = lista;
      cuenta();

      if (ruta === 'consultar') {
        mostrarUsuarios(usuarios, admin());
        $('directorio').hidden = false;
        if (admin()) void fichasPendientes().then(ids => { if (actual === vistaRevision && perfil) mostrarFiltroFichas(ids, sinFicha); })
          .catch(error => { if (actual === vistaRevision && sinFicha) aviso(mensajeError(error, 'No se pudieron consultar las fichas.')); });
        if (admin()) void sinNacimiento().then(ids => { if (actual === vistaRevision && perfil) mostrarFiltroFichas(ids, sinFecha, 'sin-fecha'); })
          .catch(error => { if (actual === vistaRevision && sinFecha) aviso(mensajeError(error, 'No se pudieron consultar las fechas de nacimiento.')); });
        $('directorioRegistrar').hidden = $('directorioSalud').hidden = !admin();
      } else {
        const id = ruta.split('/')[1];

        const usuario = usuarios.find(
          integrante => integrante.id_usuario === id
        );

        if (!usuario) {
          throw new Error(
            'Este perfil no está disponible.'
          );
        }

        const directivo = usuario.es_directiva || usuario.rol === 'directiva';
        mostrarPerfil(usuario);
        void mostrarPersonales(id,perfil.rol,()=>actual===vistaRevision&&Boolean(perfil),directivo);

        $('perfilPuntaje').hidden=true;
        $('perfilPuntaje').replaceChildren();
        $('vistaPerfil').hidden = false;

        // Vuelve a la sección de la que se abrió el perfil.
        $('volverPerfil').href = /^(organizacion|administracion|competencia|especialidades|clases|consultar\/salud)/.test(rutaPrevia) ? `#${rutaPrevia}` : '#consultar';
        $('asignarCicloPerfil').hidden = !admin() || !usuario.es_activo || directivo;
        $('asignarCicloPerfil').href = `#administracion/asignaciones/${id}`;
        $('editarPerfil').hidden = !admin() || !usuario.es_activo;
        $('editarPerfil').href = `#editar/${id}`;

        $('perfilSalir').hidden = id !== perfil.id_usuario;

        $('estadoPerfil').hidden =
          !admin() || id === perfil.id_usuario || (directivo && !permiso.cargos);

        $('estadoPerfil').textContent = usuario.es_activo
          ? 'Desactivar'
          : 'Reactivar';

        const vigente = () =>
          actual === vistaRevision && Boolean(perfil);

        // Las cuotas solo las ve Directiva: las cuentas son de menores.
        // Al abrir el perfil consulta nuevamente los registros guardados.
        if(!usuario.es_directiva&&usuario.rol!=='directiva'){
          void obtenerPuntajePerfil(id).then(p=>{if(!vigente()||!p)return;const titulo=document.createElement('h3');titulo.textContent=p.nombre;const valor=document.createElement('strong');valor.textContent=`${p.puntos} puntos`;const fechas=document.createElement('small');fechas.textContent=`${fechaCorta(p.desde)} – ${fechaCorta(p.hasta)}`;$('perfilPuntaje').replaceChildren(titulo,valor,fechas);$('perfilPuntaje').hidden=false;}).catch(error=>console.error('Puntaje:',error));
          if(admin()||id===perfil.id_usuario)void cargarProgreso(id, vigente, admin() && ['conquistador', 'capitan', 'subcapitan'].includes(usuario.rol));
        }

        void cargarCuadernilloPerfil(id, vigente);
        void cargarEspecialidades(id, vigente);
      }
    }

    if (actual !== vistaRevision) return;

    window.scrollTo({ top: 0, behavior: 'instant' });
  } catch (error) {
    if (actual !== vistaRevision) return;

    aviso(
      mensajeError(error, 'No se pudo abrir esta pantalla.'),
      { texto: 'Reintentar', alPulsar: () => void renderRuta(true) }
    );
  }
}

// Con sesión, pero sin permiso para usar el portal.
function sinEntrada(situacion) {
  $('panelEstadoAcceso').hidden = true;
  // Tampoco se abre sin internet con lo que quedó guardado en el dispositivo.
  olvidarCuenta();
  mostrarSinAcceso(impideEntrar(situacion) ? situacion : 'desconocida', {
    salir: () => cerrarPortal(),
    reintentar: () => aplicarSesion(sesion, true),
  });
}

// Si se bloquea a alguien con el portal abierto, el siguiente rechazo del servidor le muestra por qué.
let comprobando = false;
window.addEventListener('acceso-negado', async () => {
  if (comprobando || !perfil || !navigator.onLine) return;
  comprobando = true;
  const actual = authRevision;
  try {
    const situacion = await cuentaSituacion();
    if (actual === authRevision && perfil && impideEntrar(situacion)) { limpiar(); sinEntrada(situacion); }
  } finally { comprobando = false; }
});

async function aplicarSesion(nueva, forzar = false) {
  if (cerrando && nueva) return;

  if (!forzar && token === (nueva?.access_token || null)) {
    return;
  }

  token = nueva?.access_token || null;
  sesion = nueva;
  limpiar();

  const actual = authRevision;

  if(esActivacion()){mostrarPortada(false);$('panelLogin').hidden=true;$('panelEstadoAcceso').hidden=true;mostrarActivacion(sesion);return;}
  if (!sesion) {
    if (navigator.onLine) void soltarAvisos(false);
    $('panelEstadoAcceso').hidden = true;
    mostrarAccesoPublico();
    return;
  }

  mostrarPortada(false);
  estado('Entrando…');

  try {
    const cache = !navigator.onLine ? await localCuotas(sesion.user.id) : null;
    if (cache && !cache.perfil) throw new Error('Abre la app con conexión antes de usar este dispositivo sin internet.');
    // La situación va a la par del perfil para no alargar la entrada.
    const [propio, situacion] = cache ? [cache.perfil, null] : await Promise.all([obtenerMiPerfil().catch(async error => {
      if (error.code !== 'SIN_EXPEDIENTE') throw error;
      return null;
    }), cuentaSituacion()]);
    if (actual !== authRevision) return;
    if (!propio) { sinEntrada(situacion); return; }
    // Entró con el enlace de la invitación y cerró sin crear su contraseña.
    if (situacion === 'sin_clave') { abrirActivacion(); $('panelEstadoAcceso').hidden = true; mostrarActivacion(sesion); return; }
    const lista = [{...propio,color_clase:cache?.colores?.find(u=>u.id_usuario===propio.id_usuario)?.color_clase}];
    if (actual !== authRevision) return;

    perfil = propio;
    if (navigator.onLine) {
      await localCuotas(sesion.user.id, d => { d.perfil = propio; d.colores=lista.map(u=>({id_usuario:u.id_usuario,color_clase:u.color_clase,clase:u.clase,unidad:u.unidad,es_directiva:u.es_directiva,rol:u.rol})); });
      if (actual !== authRevision) return;
      recordarCuenta(sesion.user.id);
    }
    usuarios = lista;
    cuenta();
    if(admin()&&!cache)void leerPermiso().then(()=>{if(actual===authRevision&&perfil)cuenta();});
    if(cache?.colores) configurarColores(cache.colores);

    $('panelEstadoAcceso').hidden = true;
    $('panelLogin').hidden = true;
    $('barraSesion').hidden = false;
    $('aplicacion').hidden = false;

    // La sesión no depende del directorio ni de la firma de todas sus fotos.
    // Compartimos la consulta en curso si la ruta también necesita integrantes.
    if(!cache)void obtenerUsuarios().then(lista=>{
      if(actual!==authRevision)return;
      usuarios=lista;cuenta();
    }).catch(error=>{if(actual===authRevision)console.error('Directorio:',error);});
    await renderRuta(true);
  } catch (error) {
    if (actual !== authRevision) return;

    console.error(error);
    limpiar();

    $('barraSesion').hidden = false;
    $('botonRegresar').hidden = true;
    $('miPerfil').removeAttribute('href');

    estado(
      'No pudimos abrir tu cuenta. Revisa tu conexión.',
      true
    );
  }
}

// La cuenta regresiva va en el botón; el aviso queda fijo para no repetirse en lectores de pantalla.
let relojEspera;
function pintarEspera() {
  clearTimeout(relojEspera);
  const segundos = segundosDeEspera();
  $('botonLogin').disabled = segundos > 0;
  $('botonLogin').textContent = segundos ? `Espera ${Math.floor(segundos / 60)}:${String(segundos % 60).padStart(2, '0')}` : 'Iniciar sesión';
  if (segundos) relojEspera = setTimeout(pintarEspera, 1000);
}

$('formLogin').addEventListener('submit', async evento => {
  evento.preventDefault();
  if ($('botonLogin').disabled || segundosDeEspera()) return;
  $('botonLogin').disabled = true;
  $('errorLogin').hidden = true;

  try {
    await iniciarSesion(
      $('loginCorreo').value.trim(),
      $('loginPassword').value
    );
    olvidarIntentos();
  } catch (error) {
    const incorrecta = error.code === 'invalid_credentials', bloqueada = error.status === 429;
    if (incorrecta) registrarFallo();
    if (bloqueada) registrarBloqueo();
    $('errorLogin').textContent = bloqueada
      ? 'Demasiados intentos. Espera unos minutos.'
      : incorrecta
        ? segundosDeEspera() ? 'Correo o contraseña incorrectos. Si no la recuerdas, usa «Olvidé mi contraseña».' : 'Correo o contraseña incorrectos.'
        : 'No se pudo iniciar sesión. Revisa tu conexión.';

    $('errorLogin').hidden = false;
  } finally {
    $('loginPassword').value = '';
    pintarEspera();
  }
});

$('formLogin').addEventListener('invalid', () => { $('errorLogin').hidden = true; }, true);

ponerOjito($('loginPassword'));
pintarEspera();

$('botonRegresar').addEventListener('click', () => {
  if (recorrido.length > 1) history.back();
  else location.hash = 'inicio';
});
$('perfilSalir').addEventListener('click', () => $('botonSalir').click());

const cerrarPortal = async () => {
  if (
    cerrando ||
    cambiandoEstado ||
    !puedeSalir() ||

    !puedeSalirCuotas() || !puedeSalirCalendario() || !puedeSalirOrganizacion() || !puedeSalirCompetencia() || !modulos.solicitudes.puedeSalir() || !modulos.especialidades.puedeSalir() || !modulos.clases.puedeSalir() || !modulos.hojaSalud.puedeSalir() || !modulos.ficha.puedeSalir() || !modulos.retos.puedeSalir() || !modulos.tesoreria.puedeSalir() || !modulos.pagina.puedeSalir()
  ) {
    return;
  }

  const pendientes = await contarPendientes();
  if (pendientes && !confirm(`Tienes ${pendientes} ${pendientes === 1 ? 'registro' : 'registros'} por enviar. Se enviarán cuando vuelvas a entrar con esta cuenta. ¿Cerrar sesión?`)) return;
  olvidarCuenta();
  cerrando = true;
  clearTimeout(temporizador);
  limpiar();
  estado('Cerrando sesión…');
  $('botonSalir').disabled = $('perfilSalir').disabled = true;
  await soltarAvisos(navigator.onLine);

  try {
    if (navigator.onLine) await cerrarSesion();
    else {
      // Elimina la sesión local de Auth incluso cuando no hay servidor disponible.
      obtenerSupabase().auth.stopAutoRefresh();
      localStorage.removeItem(`sb-${new URL(SUPABASE_URL).hostname.split('.')[0]}-auth-token`);
      location.reload();
      return;
    }
    history.replaceState(null, '', '#inicio');
    await aplicarSesion(null, true);
  } catch {
    $('barraSesion').hidden = false;
    estado('No se pudo cerrar la sesión. Inténtalo de nuevo.');
  } finally {
    cerrando = false;
    $('botonSalir').disabled = $('perfilSalir').disabled = false;
  }
};
$('botonSalir').addEventListener('click', cerrarPortal);

$('reintentarAcceso').addEventListener('click', async () => {
  try {
    const { data, error } = await obtenerSupabase().auth.getSession();

    if (error) throw error;

    await aplicarSesion(data.session, true);
  } catch {
    estado('No pudimos abrir tu cuenta. Revisa tu conexión.', true);
  }
});

$('estadoPerfil').addEventListener('click', async () => {
  if (!admin() || cambiandoEstado) return;

  const id = rutaActual.split('/')[1];

  const usuario = usuarios.find(
    integrante => integrante.id_usuario === id
  );

  if (!usuario) return;

  const texto = usuario.es_activo
    ? `¿Desactivar a ${usuario.nombres} ${usuario.apellido}? Su historial se conserva, pero ya no podrá entrar.`
    : `¿Reactivar a ${usuario.nombres} ${usuario.apellido}?`;

  if (!confirm(texto)) return;

  const actual = authRevision;
  cambiandoEstado = true;
  $('estadoPerfil').disabled = true;

  try {
    const vigente = await obtenerIntegranteEditable(id);

    if (actual !== authRevision) return;

    await cambiarEstado(vigente, !usuario.es_activo);
    invalidarCatalogo();

    if (actual !== authRevision) return;

    cambiandoEstado = false;
    await renderRuta(true);

    aviso(
      usuario.es_activo
        ? 'Integrante desactivado.'
        : 'Integrante reactivado.'
    );
  } catch (error) {
    if (actual === authRevision) {
      aviso(mensajeError(error, 'No se pudo cambiar el estado.'));
    }
  } finally {
    cambiandoEstado = false;
    $('estadoPerfil').disabled = false;
  }
});

function mostrarAccesoPublico(){const recuperar=location.hash==='#recuperar',login=recuperar||location.hash==='#login';mostrarAcceso(recuperar);$('panelLogin').hidden=!login;mostrarPortada(!login);}
window.addEventListener('hashchange', () => {
  if(esActivacion())return;
  if(!sesion){mostrarAccesoPublico();return;}
  void renderRuta();
});

try {
  obtenerSupabase().auth.onAuthStateChange((evento, nueva) => {
    clearTimeout(temporizador);

    // Si Supabase devuelve el enlace a la página principal, también se pide la contraseña nueva.
    if (evento === 'PASSWORD_RECOVERY' && !esActivacion()) {
      abrirActivacion();
      token = undefined;
    }

    temporizador = setTimeout(() => {
      // Renovar el token no borra un formulario en edición.
      if (
        evento === 'TOKEN_REFRESHED' &&
        !sesion?.access_token?.startsWith('offline-') &&
        perfil &&
        sesion?.user.id === nueva?.user.id
      ) {
        sesion = nueva;
        token = nueva.access_token;
        return;
      }

      if (!navigator.onLine) {
        const id = cuentaRecordada();
        if (!id) { void aplicarSesion(null, true); return; }
        void aplicarSesion({ user: { id }, access_token: 'offline-' + id });
      } else void aplicarSesion(nueva);
    }, 0);
  });
} catch (error) {
  limpiar();
  estado(mensajeError(error, 'No se pudo abrir el portal.'));
}
// Recuperación offline no depende de renovar el token contra la red.
if (!navigator.onLine && cuentaRecordada()) {
  const id = cuentaRecordada();
  void aplicarSesion({ user: { id }, access_token: 'offline-' + id });
}
iniciarActualizaciones(()=>!cerrando&&!cambiandoEstado&&puedeSalir()&&puedeSalirCuotas()&&puedeSalirCalendario()&&puedeSalirOrganizacion()&&puedeSalirCompetencia()&&modulos.solicitudes.puedeSalir()&&modulos.especialidades.puedeSalir()&&modulos.clases.puedeSalir()&&modulos.hojaSalud.puedeSalir()&&modulos.ficha.puedeSalir()&&modulos.retos.puedeSalir()&&modulos.tesoreria.puedeSalir()&&modulos.pagina.puedeSalir());
window.addEventListener('online', async () => {
  if (!sesion?.access_token?.startsWith('offline-')) return;
  const { data } = await obtenerSupabase().auth.getSession();
  await aplicarSesion(data.session, true);
});

// Inicio se consulta de nuevo al regresar a la aplicación; cada módulo hace lo mismo con su vista.
alVolver(() => {
  if (!perfil || rutaActual !== 'inicio' || hayDialogo()) return;
  const actual = vistaRevision, vigente = () => actual === vistaRevision && !!perfil;
  invalidarCiclo();
  void cargarInicio(perfil, vigente, true);
  void enviarDesdeInicio().catch(() => {});
});

window.addEventListener('ciclo-creado',async()=>{invalidarCiclo();aviso('');const rev=authRevision;try{const lista=await obtenerUsuarios(true);if(rev!==authRevision||!perfil)return;usuarios=lista;cuenta();}catch{/* El ciclo ya se creó; el directorio se puede actualizar al volver a entrar. */}});

window.addEventListener('solicitud-aceptada',()=>{invalidarCatalogo();const rev=authRevision;void obtenerUsuarios(true).then(lista=>{if(rev===authRevision&&perfil){usuarios=lista;cuenta();}}).catch(()=>{});});
