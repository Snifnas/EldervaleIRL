import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {clearGeneratedWorld,pruneOrphanImports} from './world-export-cleanup.mjs';
const dir=await fs.mkdtemp(path.join(os.tmpdir(),'eldervale-export-'));
const importSettings='[params]\nmipmaps/generate=true\ndetect_3d/compress_to=0\n';
try {
 for(const [name,value] of Object.entries({
  'nature_texture_0.png':'old',
  'nature_texture_0.png.import':importSettings,
  'nature_texture_1.png':'old',
  'nature_texture_1.png.import':importSettings,
  'atlas.png':'old',
  'atlas.png.import':'atlas settings',
  'chunk_0_0_ground.bin.gz':'old',
  'world.json':'old',
  'surface_materials.png':'untouched',
 }))await fs.writeFile(path.join(dir,name),value);
 await clearGeneratedWorld(dir);
 assert.deepEqual((await fs.readdir(dir)).sort(),['atlas.png.import','nature_texture_0.png.import','nature_texture_1.png.import','surface_materials.png'].sort());
 await fs.writeFile(path.join(dir,'nature_texture_0.png'),'new');
 await fs.writeFile(path.join(dir,'atlas.png'),'new');
 await pruneOrphanImports(dir);
 assert.equal(await fs.readFile(path.join(dir,'nature_texture_0.png.import'),'utf8'),importSettings);
 assert.equal(await fs.readFile(path.join(dir,'atlas.png.import'),'utf8'),'atlas settings');
 assert.equal(await fs.readFile(path.join(dir,'surface_materials.png'),'utf8'),'untouched');
 assert.ok(!(await fs.readdir(dir)).includes('nature_texture_1.png.import'));
 console.log('World regeneration preserves Godot import metadata and prunes only orphaned sidecars.');
}finally{await fs.rm(dir,{recursive:true,force:true})}
