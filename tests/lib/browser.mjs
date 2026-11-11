import {existsSync,mkdtempSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
export const temporary=prefix=>mkdtempSync(join(tmpdir(),prefix));
export function chromium(){
 const candidates=[process.env.CHROMIUM_PATH,'C:/Program Files/Google/Chrome/Application/chrome.exe','C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','/usr/bin/chromium','/usr/bin/chromium-browser'];
 const found=candidates.find(p=>p&&existsSync(p));
 if(!found)throw new Error('Instala Chromium/Chrome/Edge o define CHROMIUM_PATH.');
 return found;
}
