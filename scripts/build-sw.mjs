import {generarWorker} from './lib/service-worker.mjs';
// Ejecutar tras cambiar archivos del frontend: node scripts/build-sw.mjs
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
const root = new URL('../frontend/', import.meta.url);
function files(dir) { return readdirSync(new URL(dir, root), { withFileTypes: true }).flatMap(e => e.isDirectory() ? files(dir + e.name + '/') : [dir + e.name]); }
const assets = files('').filter(p => /\.(js|css)$/.test(p) && p !== 'sw.js' || p.startsWith('img/publica/')).concat(['index.html', 'img/logo-390.webp', 'img/icon-192.png', 'img/icon-512.png', 'img/notificacion.png', 'manifest.webmanifest']).sort();
// Incluye rutas; normaliza saltos de texto para un hash estable en Windows/Linux.
const version = createHash('sha256'); for (const f of assets) { const bytes=readFileSync(new URL(f, root)); version.update(f);version.update(/\.(js|css|html|webmanifest)$/.test(f)?bytes.toString('utf8').replaceAll('\r\n','\n'):bytes); }
const {resumen}=JSON.parse(readFileSync(new URL('novedades.json',root),'utf8'));
if(!Array.isArray(resumen)||!resumen.length||resumen.length>4||resumen.some(t=>typeof t!=='string'||!t.trim()||t.length>160))throw new Error('Revisa novedades.json: usa de 1 a 4 textos breves.');
version.update(JSON.stringify(resumen));
version.update(readFileSync(new URL('./lib/service-worker.mjs',import.meta.url),'utf8').replaceAll('\r\n','\n'));
// Última migración que esta versión necesita: «Página → Estado» avisa si falta en Supabase.
const base=readdirSync(new URL('../database/migrations/',import.meta.url)).filter(f=>f.endsWith('.sql')).sort().at(-1).replace('.sql','');
version.update(base);
// La fecha solo avanza cuando cambia el contenido: repetir el build no genera otra versión.
const id=version.digest('hex').slice(0,16);let anterior='';try{anterior=readFileSync(new URL('sw.js',root),'utf8');}catch{/* Primera vez. */}
const fecha=anterior.includes('naar-static-'+id)&&anterior.match(/"fecha":"([\d-]+)"/)?.[1]||new Date().toLocaleDateString('en-CA',{timeZone:'America/Mexico_City'});
writeFileSync(new URL('sw.js',root),generarWorker({version:id,assets,resumen,fecha,base}));
