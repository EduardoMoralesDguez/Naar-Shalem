import {iniciarActualizaciones} from './modules/actualizacion.js';
import {mostrarPersonales,limpiarPersonales} from './modules/personales.js';
import {mostrarActivacion,esActivacion} from './modules/activar-cuenta.js';
import {mostrarPortada} from './modules/portada.js';
import {obtenerEstadoCiclo,invalidarCiclo} from './services/ciclo.js';
import {desvioPorCiclo} from './lib/ciclo.js';
import {actualizarResultados,limpiarResultados} from './modules/publicaciones.js';
import { cargarInicio } from './modules/inicio.js';
import * as modulos from './lib/carga-modulos.js';
import {actualizarPanel} from './lib/panel.js';
import {pendientesPuntajes} from './services/competencia-local.js';
import {obtenerPuntajePerfil} from './services/competencia.js';
import {pendientesAsistencias} from './services/asistencias-offline.js';
import {configurarColores} from './lib/colores.js';
// frontend/js/app.js
import { SUPABASE_URL } from './config.js';
import { localCuotas, recordarCuenta, olvidarCuenta, cuentaRecordada } from './lib/cuotas-local.js';
import { obtenerSupabase } from './lib/supabase.js';

import {
  iniciarSesion,
  cerrarSesion,
  obtenerMiPerfil,
} from './services/auth.js';

import { obtenerUsuarios, invalidarCatalogo } from './services/catalogo.js';

import {
  obtenerIntegranteEditable,
  cambiarEstado,
} from './services/integrantes-admin.js';

import {
  mostrarUsuarios,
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
  'menuIntegrantes',
  'directorio',
  'vistaPerfil',
  'editor',
  'vistaCuotas',
  'vistaCalendario',
  'vistaOrganizacion',
  'vistaCompetencia',
  'vistaSolicitudes',
];

let perfil = null;
let usuarios = [];
let sesion = null;
let authRevision = 0;
let vistaRevision = 0;
let rutaActual = '';
let token;
let temporizador;
let cerrando = false;
let cambiandoEstado = false;

const admin = () => perfil?.rol === 'directiva';

function aviso(texto) {
  $('avisoGlobal').textContent = texto;
  $('avisoGlobal').hidden = !texto;
}

function ocultarVistas() {
  vistas.forEach(id => { if($(id))$(id).hidden = true; });
  reiniciarProgreso();
  reiniciarEspecialidades();
}

function limpiar() {
  limpiarPersonales();
  limpiarResultados();
  invalidarCatalogo();
  invalidarCiclo();
  authRevision += 1;
  vistaRevision += 1;
  perfil = null;
  usuarios = [];
  rutaActual = '';

  reiniciarCuotas();
  reiniciarCalendario();
  reiniciarOrganizacion();
  reiniciarCompetencia();
  modulos.solicitudes.reiniciar();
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
  $('panelAdministracion').hidden = !admin();
  $('panelAdministracion').dataset.restringido = String(!admin());
  $('sesionRol').textContent = nombreRol(perfil.rol);
  $('saludoNombre').textContent = usuario.nombres;
  $('miPerfil').href = `#perfil/${perfil.id_usuario}`;

  mostrarFoto($('sesionAvatar'), usuario);
}

async function renderRuta(forzar = false) {
  if (!perfil || cerrando) return;

  let ruta = location.hash.slice(1) || 'inicio';

  if (
    !forzar &&
    (
      cambiandoEstado ||
      !puedeSalir() ||

      !puedeSalirCuotas() || !puedeSalirCalendario() || !puedeSalirOrganizacion() || !puedeSalirCompetencia() || !modulos.solicitudes.puedeSalir()
    )
  ) {
    history.replaceState(null, '', `#${rutaActual || 'inicio'}`);
    return;
  }

  if (
    !admin() &&
    (/^(registrar|editar\/)/.test(ruta) || ruta === 'integrantes')
  ) {
    ruta = 'consultar';
  }

  if (
    !/^(inicio|periodos|competencia(?:\/(?:puntaje(?:\/[0-9a-f-]{36})?|resultados(?:\/[0-9a-f-]{36})?|admin|criterios|cortes|bitacora|finanzas))?|administracion(?:\/(?:criterios|cortes|bitacora|finanzas|asignaciones|ciclos|solicitudes))?|organizacion|calendario(?:\/nueva)?|cuotas|asistencias(?:\/[0-9a-f-]{36})?|integrantes|consultar|registrar|perfil\/[0-9a-f-]{36}|editar\/[0-9a-f-]{36})$/.test(ruta)
  ) {
    ruta = 'inicio';
  }

  if(ruta.startsWith('asistencias'))ruta='competencia/puntaje'+(ruta.split('/')[1]?'/'+ruta.split('/')[1]:'');
  if(ruta==='cuotas')ruta='administracion/finanzas';
  if (/^competencia\/(admin|criterios|cortes|bitacora|finanzas)$/.test(ruta)) ruta='administracion/'+(ruta.split('/')[1]==='admin'?'criterios':ruta.split('/')[1]);
  if(ruta==='administracion/cortes'||ruta==='administracion/ciclos')ruta='periodos';
  if((ruta.startsWith('administracion')||ruta==='periodos') && !admin()) ruta='competencia';
  if (!navigator.onLine && ruta !== 'cuotas' && !ruta.startsWith('competencia') && !ruta.startsWith('administracion') && ruta!=='periodos' && !ruta.startsWith('asistencias') && ruta !== 'inicio') ruta = 'inicio';
  history.replaceState(null, '', `#${ruta}`);
  rutaActual = ruta;
  actualizarPanel(ruta);

  const actual = ++vistaRevision;

  reiniciarCuotas();
  reiniciarCalendario();
  reiniciarOrganizacion();
  reiniciarCompetencia();
  modulos.solicitudes.reiniciar();
  reiniciarEditor();
  ocultarVistas();
  aviso('');

  $('subtituloPagina').textContent = '';

  const enlaceModulo = document.querySelector(
    '.ruta a:nth-of-type(2)'
  );

  enlaceModulo.href =
    ruta==='periodos' ? '#periodos' : ruta.startsWith('administracion') ? '#administracion' :
    (ruta.startsWith('competencia')||ruta==='cuotas'||ruta.startsWith('asistencias')) ? '#competencia' : ruta === 'organizacion' ? '#organizacion' : ruta.startsWith('calendario') ? '#calendario' : ruta === 'cuotas' ? '#cuotas' : ruta.startsWith('asistencias') ? '#asistencias' : '#integrantes';

  enlaceModulo.textContent =
    ruta==='periodos' ? 'Periodos y ciclos' : ruta.startsWith('administracion') ? 'Administración' :
    (ruta.startsWith('competencia')||ruta==='cuotas'||ruta.startsWith('asistencias')) ? 'Competencia' : ruta === 'organizacion' ? 'Organización' : ruta.startsWith('calendario') ? 'Calendario' : ruta === 'cuotas' ? 'Cuotas' : ruta.startsWith('asistencias') ? 'Asistencias' : 'Integrantes';

  actualizarResultados(perfil.id_usuario,ruta==='inicio');
  try {
    if (navigator.onLine && /^(calendario|organizacion|competencia|administracion)/.test(ruta)) {
      // Sin respuesta no se bloquea la navegación: el servidor valida cada operación.
      const desvio = desvioPorCiclo(ruta, await obtenerEstadoCiclo().catch(() => null), admin());
      if (actual !== vistaRevision || !perfil) return;
      if (desvio) {
        history.replaceState(null, '', `#${desvio.ruta}`);
        await renderRuta(true);
        if (rutaActual === desvio.ruta && perfil) aviso(desvio.texto);
        return;
      }
    }
    if (ruta === 'inicio') {

      void cargarInicio(perfil, () => actual === vistaRevision && !!perfil);
      $('inicio').hidden = false;
    } else if(ruta==='administracion/solicitudes'){
      await abrirModulo('solicitudes','abrirSolicitudes','vistaSolicitudes',[perfil]);
    } else if (ruta==='periodos') {
      await abrirCompetencia(perfil,'cortes',sesion.user.id);
    } else if (ruta.startsWith('administracion') && !/^administracion\/(asignaciones|ciclos)$/.test(ruta)) {
      await abrirCompetencia(perfil, ruta.split('/')[1] || 'criterios', sesion.user.id);
    } else if (ruta.startsWith('competencia')) {

      await abrirCompetencia(perfil,ruta.split('/')[1],sesion.user.id,ruta.split('/')[2]||null);
    } else if (ruta === 'organizacion' || /^administracion\/(asignaciones|ciclos)$/.test(ruta)) {

      await abrirOrganizacion(perfil, async () => { const rev = authRevision; const lista = await obtenerUsuarios(true); if (rev !== authRevision) return; usuarios = lista; cuenta(); }, async () => {
        if ((await pendientesCuotas(sesion.user.id))+(await pendientesAsistencias(sesion.user.id))+(await pendientesPuntajes(sesion.user.id))) throw new Error('Sincroniza o resuelve tus cuotas, asistencias y puntajes pendientes antes de iniciar otro ciclo.');
      }, ruta.split('/')[1] || 'unidades');

    } else if (ruta.startsWith('calendario')) {

      await abrirCalendario(perfil, ruta === 'calendario/nueva');

    } else if (ruta === 'integrantes') {
      $('menuIntegrantes').hidden = false;
    } else if (ruta === 'registrar' || ruta.startsWith('editar/')) {
      $('editor').hidden = false;

      $('subtituloPagina').textContent =
        ruta === 'registrar' ? ' / Registrar' : ' / Editar';

      await abrirEditor(ruta.split('/')[1] || null, async id => {
        const revision = authRevision;
        const lista = await obtenerUsuarios(true);

        if (revision !== authRevision) return;

        usuarios = lista;
        cuenta();
        location.hash = `perfil/${id}`;
      });
    } else {
      aviso('Cargando integrantes…');

      const lista = await obtenerUsuarios();

      if (actual !== vistaRevision || !perfil) return;

      usuarios = lista;
      cuenta();
      aviso('');

      if (ruta === 'consultar') {
        mostrarUsuarios(usuarios, admin());
        $('directorio').hidden = false;
        $('subtituloPagina').textContent = ' / Consultar';
      } else {
        const id = ruta.split('/')[1];

        const usuario = usuarios.find(
          integrante => integrante.id_usuario === id
        );

        if (!usuario) {
          throw new Error(
            'Este perfil no está disponible para tu cuenta.'
          );
        }

        mostrarPerfil(usuario);
        void mostrarPersonales(id,perfil.rol,()=>actual===vistaRevision&&Boolean(perfil));

        $('perfilPuntaje').hidden=true;
        $('perfilPuntaje').replaceChildren();
        $('vistaPerfil').hidden = false;

        $('asignarCicloPerfil').hidden = !admin() || !usuario.es_activo;
        $('editarPerfil').hidden = !admin() || !usuario.es_activo;
        $('editarPerfil').href = `#editar/${id}`;

        $('estadoPerfil').hidden =
          !admin() || id === perfil.id_usuario;

        $('estadoPerfil').textContent = usuario.es_activo
          ? 'Desactivar integrante'
          : 'Reactivar integrante';

        $('subtituloPagina').textContent =
          id === perfil.id_usuario ? ' / Mi perfil' : ' / Perfil';

        const vigente = () =>
          actual === vistaRevision && Boolean(perfil);

        // El dashboard incluye cuotas y conserva sus permisos.
        // Al abrir el perfil consulta nuevamente los registros guardados.
        if(!usuario.es_directiva&&usuario.rol!=='directiva'){
          void obtenerPuntajePerfil(id).then(p=>{if(!vigente()||!p)return;const titulo=document.createElement('h3');titulo.textContent=p.nombre;const valor=document.createElement('strong');valor.textContent=`${p.puntos} puntos`;const fechas=document.createElement('small');fechas.textContent=`${p.desde} · ${p.hasta}`;$('perfilPuntaje').replaceChildren(titulo,valor,fechas);$('perfilPuntaje').hidden=false;}).catch(()=>{if(vigente()){$('perfilPuntaje').textContent='No se pudo consultar el puntaje.';$('perfilPuntaje').hidden=false;}});
          if(admin()||id===perfil.id_usuario)void cargarProgreso(id, vigente, ['conquistador', 'capitan', 'subcapitan'].includes(usuario.rol),admin());
        }

        void cargarEspecialidades(id, vigente);
      }
    }

    if (actual !== vistaRevision) return;

    window.scrollTo({ top: 0, behavior: 'instant' });
  } catch (error) {
    if (actual !== vistaRevision) return;

    console.error(error);

    aviso(
      error.message ||
      'No se pudo cargar la pantalla. Vuelve a intentarlo desde Inicio.'
    );
  }
}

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
    $('panelEstadoAcceso').hidden = true;
    mostrarAccesoPublico();
    return;
  }

  mostrarPortada(false);
  estado('Comprobando acceso…');

  try {
    const cache = !navigator.onLine ? await localCuotas(sesion.user.id) : null;
    if (cache && !cache.perfil) throw new Error('Abre la app con conexión antes de usar este dispositivo sin internet.');
    const propio = cache ? cache.perfil : await obtenerMiPerfil();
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
    $('miPerfil').removeAttribute('href');

    estado(
      error.code === 'SIN_EXPEDIENTE'
        ? error.message
        : 'No se pudo comprobar el acceso. Revisa la conexión.',
      true
    );
  }
}

$('formLogin').addEventListener('submit', async evento => {
  evento.preventDefault();
  $('botonLogin').disabled = true;
  $('errorLogin').hidden = true;

  try {
    await iniciarSesion(
      $('loginCorreo').value.trim(),
      $('loginPassword').value
    );
  } catch (error) {
    $('errorLogin').textContent =
      error.code === 'invalid_credentials'
        ? 'Correo o contraseña incorrectos.'
        : 'No se pudo iniciar sesión. Revisa tus datos y la conexión.';

    $('errorLogin').hidden = false;
  } finally {
    $('loginPassword').value = '';
    $('botonLogin').disabled = false;
  }
});

$('verPassword').addEventListener('click', () => {
  const visible = $('loginPassword').type === 'password';

  $('loginPassword').type = visible ? 'text' : 'password';
  $('verPassword').textContent = visible ? 'Ocultar' : 'Mostrar';
  $('verPassword').setAttribute('aria-pressed', String(visible));
});

$('botonSalir').addEventListener('click', async () => {
  if (
    cerrando ||
    cambiandoEstado ||
    !puedeSalir() ||

    !puedeSalirCuotas() || !puedeSalirCalendario() || !puedeSalirOrganizacion() || !puedeSalirCompetencia() || !modulos.solicitudes.puedeSalir()
  ) {
    return;
  }

  const pendientes = (await pendientesCuotas(sesion?.user.id))+(await pendientesAsistencias(sesion?.user.id))+(await pendientesPuntajes(sesion?.user.id));
  if (pendientes && !confirm(`Hay ${pendientes} movimientos sin sincronizar. Quedarán guardados para esta cuenta; tendrás que volver a iniciar sesión para enviarlos. ¿Cerrar sesión?`)) return;
  olvidarCuenta();
  cerrando = true;
  clearTimeout(temporizador);
  limpiar();
  estado('Cerrando sesión…');
  $('botonSalir').disabled = true;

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
    estado('No se pudo cerrar la sesión. Pulsa Salir para reintentar.');
  } finally {
    cerrando = false;
    $('botonSalir').disabled = false;
  }
});

$('reintentarAcceso').addEventListener('click', async () => {
  try {
    const { data, error } = await obtenerSupabase().auth.getSession();

    if (error) throw error;

    await aplicarSesion(data.session, true);
  } catch {
    estado('No se pudo recuperar la sesión. Revisa tu conexión.', true);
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
    ? `¿Desactivar a ${usuario.nombres} ${usuario.apellido}? Conservará su historial, pero perderá el acceso al portal.`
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
        ? 'Integrante desactivado. Su historial se conserva.'
        : 'Integrante reactivado.'
    );
  } catch (error) {
    if (actual === authRevision) {
      aviso(error.message || 'No se pudo cambiar el estado.');
    }
  } finally {
    cambiandoEstado = false;
    $('estadoPerfil').disabled = false;
  }
});

function mostrarAccesoPublico(){const login=location.hash==='#login';$('panelLogin').hidden=!login;mostrarPortada(!login);}
window.addEventListener('hashchange', () => {
  if(esActivacion())return;
  if(!sesion){mostrarAccesoPublico();return;}
  void renderRuta();
});

try {
  obtenerSupabase().auth.onAuthStateChange((evento, nueva) => {
    clearTimeout(temporizador);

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
  estado(error.message);
}
// Recuperación offline no depende de renovar el token contra la red.
if (!navigator.onLine && cuentaRecordada()) {
  const id = cuentaRecordada();
  void aplicarSesion({ user: { id }, access_token: 'offline-' + id });
}
iniciarActualizaciones(()=>!cerrando&&!cambiandoEstado&&puedeSalir()&&puedeSalirCuotas()&&puedeSalirCalendario()&&puedeSalirOrganizacion()&&puedeSalirCompetencia()&&modulos.solicitudes.puedeSalir());
window.addEventListener('online', async () => {
  if (!sesion?.access_token?.startsWith('offline-')) return;
  const { data } = await obtenerSupabase().auth.getSession();
  await aplicarSesion(data.session, true);
});

window.addEventListener('ciclo-creado',async()=>{invalidarCiclo();aviso('');const rev=authRevision;try{const lista=await obtenerUsuarios(true);if(rev!==authRevision||!perfil)return;usuarios=lista;cuenta();}catch{/* El ciclo ya se creó; el directorio se puede actualizar al volver a entrar. */}});

window.addEventListener('solicitud-aceptada',()=>{invalidarCatalogo();const rev=authRevision;void obtenerUsuarios(true).then(lista=>{if(rev===authRevision&&perfil){usuarios=lista;cuenta();}}).catch(()=>{});});
