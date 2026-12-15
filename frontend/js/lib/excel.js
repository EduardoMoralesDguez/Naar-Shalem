// Libro .xlsx mínimo, sin bibliotecas: hojas de texto y números. El texto nunca se interpreta como fórmula.
const ESCAPES={'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'};
const xml=t=>[...String(t)].filter(c=>c>=' '||c==='\n'||c==='\t').join('').replace(/[&<>"]/g,c=>ESCAPES[c]);
const columna=n=>String.fromCharCode(65+n); // Hasta 26 columnas.
const TABLA=Array.from({length:256},(_,n)=>{for(let k=0;k<8;k++)n=n&1?0xEDB88320^(n>>>1):n>>>1;return n>>>0;});
const crc=b=>{let c=0xFFFFFFFF;for(const x of b)c=TABLA[(c^x)&255]^(c>>>8);return (c^0xFFFFFFFF)>>>0;};
// Cada campo es [bytes, valor].
function bytes(campos){
 const v=new DataView(new ArrayBuffer(campos.reduce((s,[n])=>s+n,0)));let p=0;
 for(const [n,x] of campos){if(n===2)v.setUint16(p,x,true);else v.setUint32(p,x,true);p+=n;}
 return new Uint8Array(v.buffer);
}
function zip(archivos){
 const partes=[],indice=[];let lugar=0;
 for(const [nombre,texto] of archivos){
  const n=new TextEncoder().encode(nombre),d=new TextEncoder().encode(texto);
  const comun=[[2,20],[2,0x800],[2,0],[2,0],[2,0x21],[4,crc(d)],[4,d.length],[4,d.length],[2,n.length],[2,0]];
  partes.push(bytes([[4,0x04034b50],...comun]),n,d);
  indice.push(bytes([[4,0x02014b50],[2,20],...comun,[2,0],[2,0],[2,0],[4,0],[4,lugar]]),n);
  lugar+=30+n.length+d.length;
 }
 const largo=indice.reduce((s,b)=>s+b.length,0);
 const fin=bytes([[4,0x06054b50],[2,0],[2,0],[2,archivos.length],[2,archivos.length],[4,largo],[4,lugar],[2,0]]);
 return new Blob([...partes,...indice,fin],{type:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'});
}
const CAB='<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',NS='http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const REL='http://schemas.openxmlformats.org/officeDocument/2006/relationships',PAQ='http://schemas.openxmlformats.org/package/2006';
const TIPO='application/vnd.openxmlformats-officedocument.spreadsheetml.';
function hoja({filas,enteros=[]}){
 const anchos=filas[0].map((_,i)=>Math.min(45,Math.max(10,...filas.map(f=>String(f[i]??'').length+2))));
 const celda=(v,r,c)=>{
  if(v==null||v==='')return '';
  const ref=`r="${columna(c)}${r+1}"`;
  return typeof v==='number'?`<c ${ref} s="${enteros.includes(c)?0:1}"><v>${v}</v></c>`:`<c ${ref} s="${r?0:2}" t="inlineStr"><is><t xml:space="preserve">${xml(v)}</t></is></c>`;
 };
 return `${CAB}<worksheet xmlns="${NS}"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols>${anchos.map((a,i)=>`<col min="${i+1}" max="${i+1}" width="${a}" customWidth="1"/>`).join('')}</cols><sheetData>${filas.map((f,r)=>`<row r="${r+1}">${f.map((v,c)=>celda(v,r,c)).join('')}</row>`).join('')}</sheetData></worksheet>`;
}
// hojas: [{nombre, filas, enteros}] con los títulos en la primera fila. Los números llevan formato de dinero salvo en las columnas de `enteros`.
export function crearExcel(hojas){
 return zip([
  ['[Content_Types].xml',`${CAB}<Types xmlns="${PAQ}/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="${TIPO}sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="${TIPO}styles+xml"/>${hojas.map((_,i)=>`<Override PartName="/xl/worksheets/sheet${i+1}.xml" ContentType="${TIPO}worksheet+xml"/>`).join('')}</Types>`],
  ['_rels/.rels',`${CAB}<Relationships xmlns="${PAQ}/relationships"><Relationship Id="rId1" Type="${REL}/officeDocument" Target="xl/workbook.xml"/></Relationships>`],
  ['xl/workbook.xml',`${CAB}<workbook xmlns="${NS}" xmlns:r="${REL}"><sheets>${hojas.map((h,i)=>`<sheet name="${xml(h.nombre)}" sheetId="${i+1}" r:id="rId${i+1}"/>`).join('')}</sheets></workbook>`],
  ['xl/_rels/workbook.xml.rels',`${CAB}<Relationships xmlns="${PAQ}/relationships">${hojas.map((_,i)=>`<Relationship Id="rId${i+1}" Type="${REL}/worksheet" Target="worksheets/sheet${i+1}.xml"/>`).join('')}<Relationship Id="rId${hojas.length+1}" Type="${REL}/styles" Target="styles.xml"/></Relationships>`],
  ['xl/styles.xml',`${CAB}<styleSheet xmlns="${NS}"><numFmts count="1"><numFmt numFmtId="164" formatCode="&quot;$&quot;#,##0.00"/></numFmts><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="3"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs></styleSheet>`],
  ...hojas.map((h,i)=>[`xl/worksheets/sheet${i+1}.xml`,hoja(h)]),
 ]);
}
export function descargar(blob,nombre){
 const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download=nombre;document.body.append(a);a.click();a.remove();
 setTimeout(()=>URL.revokeObjectURL(a.href),10000);
}
