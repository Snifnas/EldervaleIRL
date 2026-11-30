// Build only from original browser importers and pinned source metadata.
import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {execFileSync} from 'node:child_process';
const source=path.resolve(process.argv[2]||'/tmp/eldervale-web');
const out=path.resolve('native/assets/combat');
await fs.mkdir(out,{recursive:true});
const src=path.join(source,'assets/combat'),manifest=JSON.parse(await fs.readFile(path.join(src,'manifest.json'),'utf8'));
const decoderSource=await fs.readFile(path.join(source,'vendor/meshopt-decoder-r160.js'),'utf8');
const {MeshoptDecoder}=await import('data:text/javascript;base64,'+Buffer.from(decoderSource).toString('base64'));await MeshoptDecoder.ready;
const w={};
new Function('window',await fs.readFile(path.join(source,'enemy-catalog-v56.js'),'utf8'))(w);
new Function('window',await fs.readFile(path.join(source,'creature-library-v61.js'),'utf8'))(w);
const L=w.irlCreature61,models={},coverage={};
const align=n=>(n+3)&~3;
function glb(bytes){
 if(bytes.readUInt32LE(0)!==0x46546c67||bytes.readUInt32LE(4)!==2||bytes.readUInt32LE(8)!==bytes.length)throw Error('Invalid GLB');
 const n=bytes.readUInt32LE(12),j=JSON.parse(bytes.subarray(20,20+n).toString()),bin=bytes.subarray(28+n,28+n+bytes.readUInt32LE(20+n));
 const chunks=[];let offset=0;
 for(const v of j.bufferViews||[]){
  const ext=v.extensions?.EXT_meshopt_compression;let b;
  if(ext){
   if(ext.buffer!==0||ext.byteStride*ext.count!==v.byteLength)throw Error('Invalid meshopt view');
   b=Buffer.alloc(v.byteLength);
   MeshoptDecoder.decodeGltfBuffer(b,ext.count,ext.byteStride,bin.subarray(ext.byteOffset||0,(ext.byteOffset||0)+ext.byteLength),ext.mode,ext.filter||'NONE');
   delete v.extensions.EXT_meshopt_compression;if(!Object.keys(v.extensions).length)delete v.extensions;
  }else{
   if(v.buffer!==0)throw Error('External buffer');
   b=bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength);
  }
  if(b.length!==v.byteLength)throw Error('Invalid view size');
  v.buffer=0;v.byteOffset=offset;chunks.push(b,Buffer.alloc(align(b.length)-b.length));offset+=align(b.length);
 }
 j.buffers=[{byteLength:offset}];
 for(const k of ['extensionsUsed','extensionsRequired'])if(j[k]){j[k]=j[k].filter(x=>x!=='EXT_meshopt_compression');if(!j[k].length)delete j[k]}
 if(j.extensionsRequired?.some(e=>['KHR_draco_mesh_compression','KHR_mesh_quantization'].includes(e)))throw Error('Unsupported required mesh compression/quantization');
 const raw=Buffer.from(JSON.stringify(j)),pad=align(raw.length)-raw.length,head=Buffer.alloc(20),end=Buffer.alloc(8);
 head.write('glTF');head.writeUInt32LE(2,4);head.writeUInt32LE(20+raw.length+pad+8+offset,8);head.writeUInt32LE(raw.length+pad,12);head.writeUInt32LE(0x4e4f534a,16);end.writeUInt32LE(offset,0);end.writeUInt32LE(0x004e4942,4);
 return {bytes:Buffer.concat([head,raw,Buffer.alloc(pad,32),end,...chunks]),j};
}
for(const m of manifest.models||[]){
 if(!/^[-a-z0-9]+\.glb$/.test(m.file)||m.id.startsWith('player-'))continue;
 try{
  const input=await fs.readFile(path.join(src,m.file));
  if(input.length!==m.bytes)throw Error('Source manifest size mismatch');
  const {bytes,j}=glb(input);
  const names=(j.animations||[]).map(a=>a.name||'unnamed');
  if(!names.length||!j.meshes?.length||(!j.skins?.length&&!['field-mimic','field-crab'].includes(m.id)))throw Error('Missing original animated rig');
  const roles=L.clipRoles((m.ranges?.map(r=>r.name)||names).map(name=>({name})));
  await fs.writeFile(path.join(out,m.file),bytes);
  models[m.id]={...m,nativeBytes:bytes.length,nativeSha256:createHash('sha256').update(bytes).digest('hex'),roles:Object.fromEntries(Object.entries(roles).filter(([,v])=>v).map(([k,v])=>[k,v.name]))};
 }catch(e){console.warn('Native model unavailable',m.id,String(e))}
}
const available=new Set(Object.keys(models));
for(const d of w.irlEnemyCatalog.all){
 const chosen=L.choose(d,available);
 coverage[d.id]=chosen||null;
}
const count=Object.values(coverage).filter(Boolean).length;
const missing=Object.entries(coverage).filter(([,v])=>!v).map(([k])=>k);
console.log('Native imported creature coverage',count,'/52; missing',missing.join(', ')||'none');
console.log('Preferred wild boar and cursed merchant',coverage['alderwick-0'],coverage['market-2']);
await fs.copyFile(path.join(src,'credits.html'),path.join(out,'credits.html'));
await fs.writeFile(path.join(out,'manifest.json'),JSON.stringify({version:2,sourceRevision:execFileSync('git',['-C',source,'rev-parse','HEAD'],{encoding:'utf8'}).trim(),models,coverage,credits:manifest.credits},null,2));
if(count!==52||coverage['alderwick-0']?.id!=='field-wild-boar'||coverage['market-2']?.id!=='field-merchant')throw Error('Incomplete source creature coverage; no procedural fallback permitted');
