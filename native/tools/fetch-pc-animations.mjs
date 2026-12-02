// Download immutable CC0 inputs only at build time; never from the game.
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
const here=path.dirname(fileURLToPath(import.meta.url));
const m=JSON.parse(await fs.readFile(path.join(here,'pc-animation-sources.json'),'utf8'));
const dest=process.argv[2]||'/tmp/eldervale-pc-animations';
await fs.mkdir(dest,{recursive:true});
function valid(b,p){return b.length===p.size&&createHash('sha1').update('blob '+b.length+'\0').update(b).digest('hex')===p.gitBlob&&b.readUInt32LE(0)===0x46546c67}
for(const p of m.packs){
 const file=path.join(dest,p.id+'.glb');
 let bytes=await fs.readFile(file).catch(()=>null);
 if(bytes&&valid(bytes,p))continue;
 const url='https://raw.githubusercontent.com/tilakpatell/tilakverse-assets/'+m.revision+'/'+p.path.split('/').map(encodeURIComponent).join('/');
 const response=await fetch(url,{signal:AbortSignal.timeout(120000)});
 if(!response.ok)throw Error(p.id+' HTTP '+response.status);
 bytes=Buffer.from(await response.arrayBuffer());
 if(!valid(bytes,p))throw Error(p.id+' provenance mismatch');
 await fs.writeFile(file+'.tmp',bytes);await fs.rename(file+'.tmp',file);
 console.log('Verified',p.id,bytes.length,p.gitBlob);
}
