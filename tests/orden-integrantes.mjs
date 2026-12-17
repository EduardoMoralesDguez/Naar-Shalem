import assert from 'node:assert/strict';
import {ordenarIntegrantes} from '../frontend/js/lib/colores.js';
// Integrantes: cargo (conquistadores y capitanes, consejeros, Directiva), clase de Amigo a Guía y nombre.
const p=(nombre,rol,clase,extra={})=>({id_usuario:nombre,nombres:nombre,apellido:'',rol,clase,...extra});
const filas=[p('Zoe','directiva','Amigo'),p('Beto','consejero','Guía'),p('Ana','consejero','Amigo'),p('Iker','capitan','Compañero'),
 p('Lia','conquistador','Guía'),p('Cris','conquistador',null),p('Abi','conquistador','Compañero'),p('Eva','conquistador','Amigo'),
 p('Rui','conquistador','Viajero'),p('Ofe','conquistador','Orientador'),p('Xavi','conquistador','Explorador'),p('Dan','consejero',null,{es_directiva:true})];
assert.deepEqual([...filas].sort(ordenarIntegrantes).map(u=>u.nombres),
 ['Eva','Abi','Iker','Xavi','Ofe','Rui','Lia','Cris','Ana','Beto','Zoe','Dan']);
console.log('Orden de integrantes OK: cargo, clase de Amigo a Guía y nombre.');
