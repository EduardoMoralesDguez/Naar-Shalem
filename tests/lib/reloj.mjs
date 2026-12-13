// Fija la fecha a mitad de un ciclo para pruebas que necesitan semanas pasadas y futuras del mismo año.
// Importar antes que la base: PGlite toma la hora de Date.
const Real=Date,diferencia=Real.parse('2026-06-17T18:00:00Z')-Real.now();
globalThis.Date=class extends Real{
 constructor(...args){if(args.length)super(...args);else super(Real.now()+diferencia);}
 static now(){return Real.now()+diferencia;}
};
