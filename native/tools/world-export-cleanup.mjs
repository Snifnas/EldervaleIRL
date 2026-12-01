import fs from 'node:fs/promises';
import path from 'node:path';

const generated=/^(chunk_|atlas\.|world\.|interior_|nature_)/;

// A Godot .import file is source metadata, not an expendable cache.
// Preserve texture UIDs, mipmaps, compression and alpha settings across
// repeated full exports. Only the generated payload should be replaced.
export async function clearGeneratedWorld(dir){
 for(const entry of await fs.readdir(dir,{withFileTypes:true})){
  if(entry.isFile()&&generated.test(entry.name)&&!entry.name.endsWith('.import'))
   await fs.unlink(path.join(dir,entry.name));
 }
}

// After a successful export, remove sidecars only for assets that really
// disappeared. Do not run this before the browser finishes exporting.
export async function pruneOrphanImports(dir){
 const entries=await fs.readdir(dir,{withFileTypes:true});
 const files=new Set(entries.filter(e=>e.isFile()).map(e=>e.name));
 for(const name of files){
  if(generated.test(name)&&name.endsWith('.import')&&!files.has(name.slice(0,-7)))
   await fs.unlink(path.join(dir,name));
 }
}
