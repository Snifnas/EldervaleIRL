import {readFile,writeFile,mkdir,cp} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {loadTripoMale} from './tripo-male-source.mjs';
import {validateCatalog,inspectGLB} from '../mobile-avatar-tripo-contract.mjs';
export async function publishTripo(output){
 const source='assets/mobile-avatar/tripo/',target=output+'/ma/';
 const c=JSON.parse(await readFile(source+'catalog.json','utf8'));
 const uploaded=await loadTripoMale(source+'source/');const master=uploaded?.entry.file==='male-rigged.glb'?uploaded:c.base?null:uploaded;if(master)c.base=master.entry;validateCatalog(c);
 const shared=JSON.parse(await readFile('shared/appearance/catalog-v1.json','utf8'));
 const candidates=JSON.parse(await readFile(source+'equipment-candidates.json','utf8')).items;
 for(const [id,a] of Object.entries(c.items)){
  if(shared.items[id]?.slot!==a.slot)throw Error('Unknown or mismatched Tripo item '+id);
  if(a.skin==='shared'){
   const r=candidates[id];
   if(r?.status!=='approved'||r.slot!==a.slot||r.baseSha256!==a.baseSha256||r.companion.sha256!==a.sha256||r.companion.bytes!==a.bytes||!r.icon||JSON.stringify(r.coverage?.companion)!==JSON.stringify(a.coverage))throw Error('Unapproved shared equipment '+id);
  }
 }
 await mkdir(target,{recursive:true});
 const files=['./ma/catalog.json','./ma/three.module.js','./ma/GLTFLoader-r160.js','./ma/BufferGeometryUtils-r160.js','./ma/meshopt-decoder-r160.js','./ma/THREE-LICENSE.txt','./ma/MESHOPT-LICENSE.txt','./mobile-avatar-tripo.mjs','./mobile-avatar-tripo-contract.mjs','./mobile-avatar-shared-skin.mjs'];
 await writeFile(target+'catalog.json',JSON.stringify(c));
 await cp('vendor/three-module-r160.js',target+'three.module.js');
 for(const name of ['GLTFLoader-r160.js','BufferGeometryUtils-r160.js','meshopt-decoder-r160.js','THREE-LICENSE.txt','MESHOPT-LICENSE.txt']){
  const text=await readFile('vendor/'+name,'utf8');
  await writeFile(target+name,text.replaceAll('https://cdn.jsdelivr.net/npm/three@0.160.1/build/three.module.js','./three.module.js'));
 }
 for(const name of ['mobile-avatar-tripo.mjs','mobile-avatar-tripo-contract.mjs','mobile-avatar-shared-skin.mjs'])await cp(name,output+'/'+name);
 const seen=new Set();for(const a of [c.base,...Object.values(c.items)].filter(Boolean)){
  if(seen.has(a.file))throw Error('Duplicate Tripo filename '+a.file);seen.add(a.file);
  const original=master&&a===c.base;
  const bytes=original?master.bytes:await readFile(source+'runtime/'+a.file);
  if(bytes.length!==a.bytes||createHash('sha256').update(bytes).digest('hex')!==a.sha256)throw Error('Tripo asset hash mismatch '+a.file);
  const j=inspectGLB(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength),{allowSkin:a===c.base||a.skin==='shared'});
  if(a.skin==='shared'&&!j.skins?.length)throw Error('Shared equipment must contain skin weights');
  const triangles=(j.meshes||[]).flatMap(m=>m.primitives).reduce((n,p)=>n+(j.accessors[p.indices??p.attributes.POSITION]?.count||0)/3,0);
  if((!original||a.file==='male-rigged.glb')&&triangles>250000)throw Error('Runtime triangle budget exceeded; preserve source separately: '+a.file);
  if(original)await writeFile(target+a.file,bytes);else await cp(source+'runtime/'+a.file,target+a.file);files.push('./ma/'+a.file);
 }
 return files;
}
