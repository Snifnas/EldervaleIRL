import fs from 'node:fs/promises';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {MeshoptDecoder} from 'meshoptimizer';
import sharp from 'sharp';
const [source,out]=process.argv.slice(2);
const cfg=JSON.parse(await fs.readFile(path.join(source,'manifest.json'),'utf8'));
await fs.mkdir(out,{recursive:true});
await MeshoptDecoder.ready;
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const result=[],rejected=[...cfg.rejected];
for(const row of cfg.models){
 try{
  if(!['fence','rail','well','fountain','stall','clock','orrery','cat','fox','book','sword','bell','door','postbox','vane','kite','stage','chest','aviary','scrap','mosaic','lantern','garden','architecture'].includes(row.name))throw Error('Unknown architecture category');
  if(!/^[a-f0-9]{32}$/.test(row.uid))throw Error("Invalid source identity");
  const bytes=await fs.readFile(path.join(source,row.uid+'.glb'));
  const doc=await io.readBinary(bytes);
  const root=doc.getRoot();
  if(root.listSkins().length||root.listAnimations().length)throw Error('Rigged asset not suitable for static architecture');
  let triangles=0;
  for(const mesh of root.listMeshes())for(const p of mesh.listPrimitives()){
   if(p.getMode()!==4)throw Error('Nontriangle primitive');
   const a=p.getIndices()||p.getAttribute('POSITION');
   if(!a||a.getCount()%3)throw Error('Invalid mesh');
   triangles+=a.getCount()/3;
  }
  if(triangles<1||triangles>2000000||!root.listMaterials().length||(!row.allow_color_materials&&!root.listMaterials().some(m=>m.getBaseColorTexture())))throw Error('Original geometry or material requirements');
  const textureDimensions=[];
  for(const t of root.listTextures()){
   const data=t.getImage();
   if(!data)throw Error('Missing texture');
   const meta=await sharp(data).metadata();
   if(!meta.width||!meta.height||meta.width>8192||meta.height>8192)throw Error('Invalid texture');
   textureDimensions.push({name:t.getName(),width:meta.width,height:meta.height});
   if(t.getMimeType()==='image/webp'||meta.width>4096||meta.height>4096){
    t.setImage(new Uint8Array(await sharp(data).resize({width:4096,height:4096,fit:'inside',withoutEnlargement:true}).png().toBuffer()));
    t.setMimeType('image/png');
   }
   if(!['image/png','image/jpeg'].includes(t.getMimeType()))throw Error('Unsupported texture type');
  }
  for(const ext of root.listExtensionsUsed()){
   if(['EXT_meshopt_compression','EXT_texture_webp'].includes(ext.extensionName))ext.dispose();
   if(ext.extensionName==='KHR_mesh_quantization')throw Error('Quantization requires separate review');
  }
  const glb=Buffer.from(await io.writeBinary(doc));
  if(glb.length>90*1024*1024)throw Error('Git blob size limit');
  const json=JSON.parse(glb.subarray(20,20+glb.readUInt32LE(12)).toString('utf8'));
  if((json.images||[]).some(i=>i.uri||i.bufferView===undefined))throw Error('External texture');
  const candidate_file=row.name+'_'+row.uid;
  await fs.writeFile(path.join(out,candidate_file+'.glb'),glb);
  result.push({...row,candidate_file,quality:'artist-original',textureDimensions,triangles,bytes:glb.length,sha256:createHash('sha256').update(glb).digest('hex'),source_sha256:createHash('sha256').update(bytes).digest('hex')});
 }catch(e){rejected.push({name:row.name,reason:e.message});console.warn('SPECIES_REJECT',row.name,e.message)}
}
await fs.writeFile(path.join(out,'manifest.json'),JSON.stringify({schema:1,license:'CC-BY-4.0',models:result,rejected},null,2)+'\n');
if(!result.length)throw Error('No approved architecture imports');
