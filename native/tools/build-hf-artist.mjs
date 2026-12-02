// Build only real Poly Haven authored assets. The pinned low-detail source
// binaries are retained for audit/rollback but never silently substituted.
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {MeshoptDecoder,MeshoptSimplifier} from 'meshoptimizer';
import sharp from 'sharp';
const [sourceDir,outDir]=process.argv.slice(2);
if(!sourceDir||!outDir)throw Error('Usage: build-hf-artist.mjs SOURCE_DIR OUT_DIR');
const cfg=JSON.parse(await fs.readFile(path.join(sourceDir,'manifest.json'),'utf8'));
if(cfg.schema!==1||cfg.license!=='CC0-1.0'||!Array.isArray(cfg.models)||cfg.models.length<1||cfg.models.length>32)throw Error('Unexpected artist catalog');
const originalOnly=cfg.mode==='original-only';
const hash=(algorithm,bytes)=>createHash(algorithm).update(bytes).digest('hex');
const hosts=new Set(['api.polyhaven.com','dl.polyhaven.org','cdn.polyhaven.com']);
function safeUrl(input){
 const u=new URL(input);
 if(u.protocol!=='https:'||!hosts.has(u.hostname)||u.username||u.password||u.port)throw Error('Unapproved provider URL');
 return u;
}
async function download(input,maxBytes){
 let u=safeUrl(input);
 for(let redirect=0;redirect<5;redirect++){
  const response=await fetch(u,{redirect:'manual',headers:{'User-Agent':'EldervaleNative-OfflineAssetBuilder/1.0 (Poly Haven CC0 models)'},signal:AbortSignal.timeout(90000)});
  if(response.status>=300&&response.status<400&&response.headers.has('location')){
   await response.body?.cancel();
   u=safeUrl(new URL(response.headers.get('location'),u));
   continue;
  }
  if(!response.ok||!response.body)throw Error('Provider HTTP '+response.status);
  const chunks=[];let total=0;
  for await(const part of response.body){
   total+=part.length;
   if(total>maxBytes)throw Error('Provider size limit');
   chunks.push(Buffer.from(part));
  }
  return Buffer.concat(chunks,total);
 }
 throw Error('Too many provider redirects');
}
function safeFile(root,name){
 const cleaned=decodeURIComponent(name).replace(/^\.\//,'');
 if(!/^[a-zA-Z0-9_.\/-]+$/.test(cleaned)||cleaned.split('/').some(s=>!s||s==='..'||s==='.')||cleaned.startsWith('/'))throw Error('Unsafe glTF path '+name);
 return path.join(root,cleaned);
}
async function checkedRecord(record){
 if(!record||!Number.isInteger(record.size)||record.size<=0||record.size>40*1024*1024||!/^([a-f0-9]{32})$/i.test(record.md5||''))throw Error('Missing provider checksums');
 const bytes=await download(record.url,record.size);
 if(bytes.length!==record.size||hash('md5',bytes)!==record.md5.toLowerCase())throw Error('Provider integrity mismatch');
 return bytes;
}
await MeshoptDecoder.ready;
await MeshoptSimplifier.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const result=[],rejected=[];
await fs.mkdir(outDir,{recursive:true});
for(const m of cfg.models){
 if(!/^[a-z0-9_]+$/.test(m.name)||!(/^[a-zA-Z0-9_]+$/.test(m.slug)))throw Error('Unsafe identity');
 if(!originalOnly){
  if(!/^([a-f0-9]{40})$/.test(m.git_blob))throw Error('Missing derivative hash');
  const audit=await fs.readFile(path.join(sourceDir,m.name+'.glb.source'));
  const blob=createHash('sha1').update('blob '+audit.length+'\0').update(audit).digest('hex');
  if(blob!==m.git_blob)throw Error('Pinned derivative hash mismatch '+m.name);
 }
 const temp=await fs.mkdtemp(path.join(os.tmpdir(),'hf-model-'));
 try{
  const meta=JSON.parse((await download('https://api.polyhaven.com/files/'+m.slug,4*1024*1024)).toString('utf8'));
  const record=meta.gltf?.['1k']?.gltf;
  if(!record)throw Error('Original 1K glTF unavailable');
  const sourceBytes=await checkedRecord(record);
  const inputPath=safeFile(temp,path.basename(new URL(record.url).pathname));
  if(!inputPath.endsWith('.gltf'))throw Error('Unexpected model format');
  await fs.writeFile(inputPath,sourceBytes);
  const j=JSON.parse(sourceBytes.toString('utf8'));
  if(j.asset?.version!=='2.0')throw Error('Unsupported glTF version');
  const included=record.include||{};
  const deps=[];
  const files=new Map(Object.entries(included).map(([name,value])=>[safeFile(temp,name),value]));
  const needed=new Set([...(j.buffers||[]),...(j.images||[])].map(o=>o.uri).filter(Boolean).filter(uri=>!uri.startsWith('data:')));
  for(const name of needed){
   const dest=safeFile(temp,name),dep=files.get(dest);
   if(!dep)throw Error('Undeclared glTF dependency '+name);
   const bytes=await checkedRecord(dep);
   await fs.mkdir(path.dirname(dest),{recursive:true});
   await fs.writeFile(dest,bytes);
   deps.push({path:name,url:dep.url,md5:dep.md5,sha256:hash('sha256',bytes),bytes:bytes.length});
  }
  const doc=await io.read(inputPath);
  const root=doc.getRoot();
  function countTriangles(){
  let triangles=0;
  for(const mesh of root.listMeshes())for(const p of mesh.listPrimitives()){
   if(p.getMode()!==4)throw Error('Nontriangle primitive');
   const a=p.getIndices()||p.getAttribute('POSITION');
   if(!a||a.getCount()%3)throw Error('Malformed geometry');
   triangles+=a.getCount()/3;
  }
  return triangles;
  }
  let triangles=countTriangles();
  const sourceTriangles=triangles;
  if(originalOnly&&triangles>0){
   const cap=Number(m.target_triangles||6000);
   if(!Number.isInteger(cap)||cap<128||cap>18000||triangles>2000000)throw Error('Original geometry budget');
   if(triangles>cap){
    const {weld,simplify}=await import('@gltf-transform/functions');
    await doc.transform(weld(),simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,cap/triangles),error:0.10}));
    triangles=countTriangles();
    if(triangles>cap*1.25){
     await doc.transform(simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,cap/triangles),error:0.25}));
     triangles=countTriangles();
    }
    if(triangles>cap*1.25)throw Error('Optimized geometry budget '+triangles+' / '+cap);
   }
  }
  if(triangles<1||triangles>100000||!root.listMaterials().some(mat=>mat.getBaseColorTexture())||!root.listTextures().length)throw Error('Asset geometry/texture budget');
  for(const t of root.listTextures()){
   const data=t.getImage();
   if(!data)throw Error('Missing texture');
   const metadata=await sharp(data).metadata();
   if(!metadata.width||!metadata.height||metadata.width>2048||metadata.height>2048)throw Error('Texture budget');
   if(t.getMimeType()==='image/webp'){
    t.setImage(new Uint8Array(await sharp(data).png().toBuffer()));
    t.setMimeType('image/png');
   }
   if(!['image/png','image/jpeg'].includes(t.getMimeType()))throw Error('Unsupported texture '+t.getMimeType());
  }
  for(const ext of root.listExtensionsUsed()){
   if(['EXT_meshopt_compression','EXT_texture_webp','KHR_mesh_quantization'].includes(ext.extensionName)){
    if(ext.extensionName==='KHR_mesh_quantization')throw Error('Quantized source requires separately reviewed dequantization');
    ext.dispose();
   }
  }
  const glb=Buffer.from(await io.writeBinary(doc));
  if(glb.length>20*1024*1024||glb.readUInt32LE(0)!==0x46546c67)throw Error('Output budget');
  const output=JSON.parse(glb.subarray(20,20+glb.readUInt32LE(12)).toString('utf8'));
  if((output.extensionsUsed||[]).some(e=>['EXT_meshopt_compression','EXT_texture_webp','KHR_mesh_quantization'].includes(e)))throw Error('Unsupported output extension');
  if((output.images||[]).some(i=>i.uri||i.bufferView===undefined))throw Error('External texture');
  await fs.writeFile(path.join(outDir,m.name+'.glb'),glb);
  result.push({...m,quality:'original-1k',triangles,sourceTriangles,bytes:glb.length,sha256:hash('sha256',glb),original:{url:record.url,md5:record.md5,sha256:hash('sha256',sourceBytes),dependencies:deps}});
  console.log(m.name,triangles,glb.length);
 }catch(e){
  rejected.push({name:m.name,reason:String(e.message||e)});
  console.warn('HF_ARTIST_REJECT',m.name,e.message);
 }finally{await fs.rm(temp,{recursive:true,force:true});}
}
await fs.writeFile(path.join(outDir,'manifest.json'),JSON.stringify({...cfg,models:result,rejected},null,2)+'\n');
if(result.length<(originalOnly?cfg.models.length:3))throw Error('Required original artist model coverage failed; bank not publishable');
