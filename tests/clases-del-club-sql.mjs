import assert from 'node:assert/strict';
import {historical,sql} from '../scripts/lib/database.mjs';
// 058: crea las seis clases o colorea las que ya existen con ese nombre, sin duplicar ni tocar otras.
const db=await historical(57),q=(s,a=[])=>db.query(s,a);
const lista=async()=>(await q("select id_clase::text id,nombre,color_distintivo color,es_activa activa,version from clases order by nombre")).rows;
try{
 await q("update clases set color_distintivo='#000000',es_activa=false where nombre='Amigo'");
 await q("insert into clases(id_clase,nombre,color_distintivo,es_activa) values('a0000000-0000-4000-8000-000000000009',' guia ','#123456',false),('a0000000-0000-4000-8000-000000000010','Otra','#654321',true)");
 await db.exec(sql('migrations/058_clases_del_club.sql'));
 const despues=await lista(),por=n=>despues.filter(c=>c.nombre.trim().toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'')===n);
 const esperado={amigo:'#1E6FD9',companero:'#D7261E',explorador:'#2E7D1E',orientador:'#6B6B6B',viajero:'#7B1FA2',guia:'#9C7F00'};
 for(const [n,color] of Object.entries(esperado)){const c=por(n);assert.equal(c.length,1,n);assert.equal(c[0].color,color,n);assert.equal(c[0].activa,true,n);}
 assert.equal(por('guia')[0].id,'a0000000-0000-4000-8000-000000000009','Guía existente conserva su id');
 assert.deepEqual(despues.find(c=>c.nombre==='Otra'),{id:'a0000000-0000-4000-8000-000000000010',nombre:'Otra',color:'#654321',activa:true,version:1});
 await db.exec(sql('migrations/058_clases_del_club.sql'));
 assert.deepEqual(await lista(),despues,'repetirla no cambia nada');
 assert.ok((await q("select 1 from privado.migraciones where version='058_clases_del_club'")).rowCount);
 console.log('Clases del club OK: seis clases con color, existentes reutilizadas, otras intactas y repetible.');
}finally{await db.close();}
