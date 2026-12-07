import {readFile,writeFile,mkdir,cp} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {loadTripoMale} from './tripo-male-source.mjs';
import {validateCatalog,inspectGLB} from '../mobile-avatar-tripo-contract.mjs';
export async function publishTripo(output){
 const source='assets/mobile-avatar/tripo/',target=output+'/ma/';
 const c=JSON.parse(await readFile(source+'catalog.json','utf8'));
 const uploaded=await loadTripoMale(source+'source/');const master=uploaded?.entry.file==='male-rigged.glb'?uploaded:c.base?null:uploaded;if(master)c.base=master.entry;
 const shared=JSON.parse(await readFile('shared/appearance/catalog-v1.json','utf8'));
 c.dyes=JSON.parse(await readFile('native/data/catalog.json','utf8')).relics?.dyes||{};
 const candidates=JSON.parse(await readFile(source+'equipment-candidates.json','utf8')).items;
 const previews=new Map();
 // Explicit fixed-pose preview is independent of native animation approval.
 for(const [id,r] of Object.entries(candidates)){
  const p=r.companionPreview;if(p?.enabled!==true)continue;
  if(c.items[id]||shared.items[id]?.slot!==r.slot||r.status!=='blocked'||!master||master.entry.sha256!==r.baseSha256||r.skin!=='shared')throw Error('Invalid preview registration '+id);
  if(!/^[a-z0-9][a-z0-9-]*\.glb$/.test(p.file)||!/^[-a-zA-Z0-9_]+\.glb$/.test(r.companion.file)||!/^[-a-zA-Z0-9_]+\.json$/.test(p.coverageFile))throw Error('Invalid candidate path');
  const bytes=await readFile(source+'candidates/'+r.companion.file),maskBytes=await readFile(source+'candidates/'+p.coverageFile);
  const sha=b=>createHash('sha256').update(b).digest('hex');
  if(bytes.length!==r.companion.bytes||sha(bytes)!==r.companion.sha256||sha(maskBytes)!==p.coverageSha256)throw Error('Preview checksum mismatch '+id);
  const mask=JSON.parse(maskBytes.toString('utf8')).companion;
  if(!Array.isArray(mask)||mask.length!==1)throw Error('Unsupported preview coverage');
  const parse=b=>inspectGLB(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength),{allowSkin:true});
  const base=parse(master.bytes),gear=parse(bytes);
  const skin=j=>j.skins[0].joints.map(i=>{const n=j.nodes[i];return [n.name,n.matrix,n.translation,n.rotation,n.scale,(n.children||[]).map(k=>j.nodes[k].name)]});
  const view=(b,j,i)=>{const a=j.accessors[i],v=j.bufferViews[a.bufferView];const start=28+b.readUInt32LE(12)+(v.byteOffset||0)+(a.byteOffset||0);if(a.type!=='MAT4'||a.componentType!==5126||v.byteStride&&v.byteStride!==64)throw Error('Unexpected inverse bind layout');return b.subarray(start,start+a.count*64)};
  const bm=base.nodes.find(n=>n.mesh!==undefined),gm=gear.nodes.find(n=>n.mesh!==undefined);
  const bp=base.meshes[bm.mesh].primitives[0],gp=gear.meshes[gm.mesh].primitives[0];
  if(JSON.stringify(skin(base))!==JSON.stringify(skin(gear))||!view(master.bytes,base,base.skins[0].inverseBindMatrices).equals(view(bytes,gear,gear.skins[0].inverseBindMatrices))||JSON.stringify(bm.matrix)!==JSON.stringify(gm.matrix)||mask[0].node!==bm.name||mask[0].indexCount!==base.accessors[bp.indices].count||gear.accessors[gp.indices].count!==r.companion.triangles*3)throw Error('Preview rig or topology mismatch '+id);
  c.items[id]={file:p.file,bytes:r.companion.bytes,sha256:r.companion.sha256,position:c.base.position,rotation:c.base.rotation,scale:c.base.scale,hide:[],slot:r.slot,skin:'shared',baseSha256:r.baseSha256,coverage:mask[0],provenance:p.provenance,preview:true};
  previews.set(id,bytes);
 }
 validateCatalog(c);
 for(const [id,a] of Object.entries(c.items)){
  if(shared.items[id]?.slot!==a.slot)throw Error('Unknown or mismatched Tripo item '+id);
  if(a.skin==='rigid'){
   const r=candidates[id];
   if(r?.status!=='fitted'||r.skin!=='rigid'||r.slot!==a.slot||r.baseSha256!==a.baseSha256||r.companion.sha256!==a.sha256||r.companion.bytes!==a.bytes||JSON.stringify(r.coverage?.companion)!==JSON.stringify(a.coverage)||JSON.stringify(r.companion.fit)!==JSON.stringify({position:a.position,rotation:a.rotation,scale:a.scale,bone:a.bone})||!r.icon)throw Error('Unapproved rigid fit '+id);
   const j=inspectGLB(master.bytes.buffer.slice(master.bytes.byteOffset,master.bytes.byteOffset+master.bytes.byteLength),{allowSkin:true}),bm=j.nodes.find(n=>n.mesh!==undefined),p=j.meshes[bm.mesh].primitives[0];
   if(bm.name!==a.coverage.node||j.accessors[p.indices].count!==a.coverage.indexCount||!j.skins[0].joints.some(i=>j.nodes[i].name===a.bone))throw Error('Rigid coverage topology mismatch '+id);
  }
  if(a.skin==='shared'&&!previews.has(id)){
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
  const preview=Object.entries(c.items).find(([,entry])=>entry===a)?.[0];
  const previewBytes=previews.get(preview);
  const bytes=original?master.bytes:previewBytes??await readFile(source+'runtime/'+a.file);
  if(bytes.length!==a.bytes||createHash('sha256').update(bytes).digest('hex')!==a.sha256)throw Error('Tripo asset hash mismatch '+a.file);
  const j=inspectGLB(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength),{allowSkin:a===c.base||a.skin==='shared'});
  if(a.skin==='shared'&&!j.skins?.length)throw Error('Shared equipment must contain skin weights');
  const triangles=(j.meshes||[]).flatMap(m=>m.primitives).reduce((n,p)=>n+(j.accessors[p.indices??p.attributes.POSITION]?.count||0)/3,0);
  if(a.skin==='rigid'&&(triangles!==candidates[Object.keys(c.items).find(id=>c.items[id]===a)].companion.triangles||triangles>30000))throw Error('Rigid triangle budget mismatch');
  if((!original||a.file==='male-rigged.glb')&&triangles>250000)throw Error('Runtime triangle budget exceeded; preserve source separately: '+a.file);
  if(original||previewBytes)await writeFile(target+a.file,bytes);else await cp(source+'runtime/'+a.file,target+a.file);files.push('./ma/'+a.file);
 }
 return files;
}
