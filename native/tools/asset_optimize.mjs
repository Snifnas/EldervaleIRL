// AI3: private, structural candidates only. No catalogue or release writes.
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,renameSync,rmSync,statSync,existsSync} from "node:fs";
import {resolve,dirname,join} from "node:path";
import {fileURLToPath,pathToFileURL} from "node:url";
import {createHash} from "node:crypto";
import {execFileSync} from "node:child_process";
import sharp from "sharp";
const root=fileURLToPath(new URL("../../",import.meta.url));
const cli=join(root,"node_modules/gltfpack/cli.js");
const MAX=200*1024*1024, DECODE=512*1024*1024, TEX=2048, PIXELS=4096*4096*4;
const sha=b=>createHash("sha256").update(b).digest("hex");
const req=(ok,msg)=>{if(!ok)throw Error(msg)};
const u=n=>Number.isSafeInteger(n)&&n>=0;
const idx=(a,i)=>u(i)&&i<a.length;
const range=(o,n,max)=>u(o)&&u(n)&&n>0&&o+n<=max;
const arr=(d,k)=>{req(d[k]===undefined||Array.isArray(d[k]),"Invalid "+k);return d[k]??[]};
const known=new Set(["KHR_mesh_quantization","EXT_meshopt_compression","KHR_materials_unlit","KHR_texture_transform","KHR_materials_clearcoat","KHR_materials_transmission","KHR_materials_ior","KHR_materials_specular","KHR_materials_emissive_strength","KHR_materials_sheen","KHR_materials_volume","KHR_materials_iridescence","KHR_materials_anisotropy"]);
export const profiles=[["mobile",110000,250000,20*1024*1024],["lod0",50000,50000,32*1024*1024],["lod1",22000,22000,24*1024*1024],["lod2",9000,9000,20*1024*1024]];
export function parse(b){
 req(Buffer.isBuffer(b)&&b.length>=28&&b.length<=MAX,"GLB byte budget");
 req(b.readUInt32LE(0)===0x46546c67&&b.readUInt32LE(4)===2&&b.readUInt32LE(8)===b.length,"GLB header");
 let at=12,d,bin;
 while(at<b.length){
  req(at+8<=b.length,"Truncated GLB chunk");
  const n=b.readUInt32LE(at),t=b.readUInt32LE(at+4);at+=8;
  req(n>0&&n%4===0&&at+n<=b.length,"GLB chunk range");
  if(t===0x4e4f534a&&d===undefined&&at===20){req(n<=16*1024*1024,"Metadata budget");d=JSON.parse(new TextDecoder("utf-8",{fatal:true}).decode(b.subarray(at,at+n)))}
  else if(t===0x004e4942&&d!==undefined&&bin===undefined)bin=b.subarray(at,at+n);
  else throw Error("Unexpected GLB chunk");
  at+=n;
 }
 req(d&&typeof d==="object"&&!Array.isArray(d)&&bin,"Missing JSON/BIN");
 return {d,bin};
}
const pad=(b,n=0)=>Buffer.concat([b,Buffer.alloc((4-b.length%4)%4,n)]);
export function encode(d,bin){
 const j=pad(Buffer.from(JSON.stringify(d)),32),v=pad(bin),h=Buffer.alloc(20),c=Buffer.alloc(8);
 h.writeUInt32LE(0x46546c67,0);h.writeUInt32LE(2,4);h.writeUInt32LE(28+j.length+v.length,8);h.writeUInt32LE(j.length,12);h.writeUInt32LE(0x4e4f534a,16);
 c.writeUInt32LE(v.length,0);c.writeUInt32LE(0x004e4942,4);
 return Buffer.concat([h,j,c,v]);
}
export function geometry(d,bin,{packed=false}={}){
 req(d.asset?.version==="2.0","Not glTF 2.0");
 const buffers=arr(d,"buffers"),views=arr(d,"bufferViews"),a=arr(d,"accessors"),meshes=arr(d,"meshes"),nodes=arr(d,"nodes"),skins=arr(d,"skins"),images=arr(d,"images"),materials=arr(d,"materials"),animations=arr(d,"animations");
 req(buffers.length>=1&&buffers.length<=2&&buffers[0].uri===undefined&&u(buffers[0].byteLength)&&buffers[0].byteLength>0&&bin.length-buffers[0].byteLength>=0&&bin.length-buffers[0].byteLength<=3,"Embedded BIN required");
 if(buffers.length===2)req(!packed&&buffers[1].uri===undefined&&buffers[1].extensions?.EXT_meshopt_compression?.fallback===true&&u(buffers[1].byteLength)&&buffers[1].byteLength<=DECODE,"Invalid meshopt fallback");
 req(arr(d,"extensionsRequired").every(x=>known.has(x)&&(!packed||!["EXT_meshopt_compression","KHR_mesh_quantization"].includes(x))),"Unsupported required extension");
 req(views.length<=20000&&a.length<=20000&&nodes.length<=20000&&meshes.length<=2000&&images.length<=64&&materials.length<=256&&animations.length<=256,"Document resource budget");
 let decoded=0;
 for(const v of views){
  req(idx(buffers,v.buffer)&&range(v.byteOffset??0,v.byteLength,buffers[v.buffer].byteLength),"Invalid bufferView");
  const e=v.extensions?.EXT_meshopt_compression;
  if(e){
   req(!packed&&e.buffer===0&&range(e.byteOffset??0,e.byteLength,buffers[0].byteLength)&&u(e.count)&&e.count>0&&u(e.byteStride)&&e.byteStride>0&&e.byteStride<=256&&e.count*e.byteStride===v.byteLength&&["ATTRIBUTES","TRIANGLES","INDICES"].includes(e.mode)&&[undefined,"NONE","OCTAHEDRAL","QUATERNION","EXPONENTIAL"].includes(e.filter),"Invalid meshopt view");
  } else req(v.buffer===0,"Unbacked bufferView");
  decoded+=v.byteLength;
 }
 req(decoded<=DECODE,"Decoded buffer budget");
 const widths={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4},dims={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT2:4,MAT3:9,MAT4:16};
 for(const x of a){
  req(idx(views,x.bufferView)&&!x.sparse&&u(x.count)&&x.count>0&&x.count<=60000000&&widths[x.componentType]&&dims[x.type],"Unsupported accessor");
  const v=views[x.bufferView],width=widths[x.componentType]*dims[x.type],stride=v.byteStride??width;
  req(u(stride)&&stride>=width&&range(x.byteOffset??0,(x.count-1)*stride+width,v.byteLength),"Accessor out of range");
 }
 for(const i of images)req(i.uri===undefined&&idx(views,i.bufferView)&&views[i.bufferView].buffer===0&&!views[i.bufferView].extensions?.EXT_meshopt_compression&&["image/png","image/jpeg"].includes(i.mimeType),"Image must be embedded PNG/JPEG");
 let triangles=0;
 const perMesh=meshes.map(m=>{
  req(Array.isArray(m.primitives)&&m.primitives.length>0,"Empty mesh");let n=0;
  for(const p of m.primitives){
   req((p.mode??4)===4&&idx(a,p.attributes?.POSITION)&&a[p.attributes.POSITION].type==="VEC3","Nontriangle primitive");
   for(const v of Object.values(p.attributes))req(idx(a,v),"Invalid attribute");
   req(p.indices===undefined||idx(a,p.indices)&&a[p.indices].type==="SCALAR"&&[5121,5123,5125].includes(a[p.indices].componentType),"Invalid indices");
   req(p.material===undefined||idx(materials,p.material),"Invalid material");
   const count=a[p.indices??p.attributes.POSITION].count;
   req(count%3===0,"Triangle count");n+=count/3;
  }return n;
 });
 let skinnedNodes=0;
 for(const n of nodes){
  if(n.mesh!==undefined){req(idx(meshes,n.mesh),"Invalid node mesh");triangles+=perMesh[n.mesh]}
  if(n.skin!==undefined){req(idx(skins,n.skin)&&idx(meshes,n.mesh),"Invalid node skin");skinnedNodes++;for(const p of meshes[n.mesh].primitives)req(idx(a,p.attributes.JOINTS_0)&&idx(a,p.attributes.WEIGHTS_0),"Missing skin weights")}
 }
 req(triangles>0&&triangles<=20000000,"Triangle budget");
 for(const s of skins)req(Array.isArray(s.joints)&&s.joints.length>0&&s.joints.every(j=>idx(nodes,j)),"Invalid skin joints");
 const joints=[...new Set(skins.flatMap(s=>s.joints.map(i=>nodes[i].name??"")))].sort();
 return {triangles,materials:materials.length,skinnedNodes,joints,clips:animations.map(x=>x.name??"(unnamed)").sort(),images:images.length};
}
export async function inspectImages(d,bin){
 const result=[];let total=0;
 for(const i of arr(d,"images")){
  const v=d.bufferViews[i.bufferView],b=bin.subarray(v.byteOffset??0,(v.byteOffset??0)+v.byteLength);
  const m=await sharp(b,{limitInputPixels:PIXELS,failOn:"error"}).metadata();
  req(m.width>0&&m.height>0&&m.width*m.height<=PIXELS&&m.format===(i.mimeType==="image/png"?"png":"jpeg")&&(m.pages??1)===1,"Invalid embedded image");
  total+=m.width*m.height;req(total<=PIXELS*4,"Aggregate image pixel budget");
  result.push({width:m.width,height:m.height});
 }return result;
}
async function resize(d,bin,meta){
 const buffers=[bin.subarray(0,d.buffers[0].byteLength)];let n=buffers[0].length;
 const normal=new Set();
 for(const m of d.materials??[])for(const ti of [m.normalTexture?.index,m.extensions?.KHR_materials_clearcoat?.clearcoatNormalTexture?.index]){
  if(ti!==undefined){req(idx(d.textures??[],ti)&&idx(d.images??[],d.textures[ti].source),"Invalid normal texture");normal.add(d.textures[ti].source)}
 }
 for(const [k,i] of (d.images??[]).entries()){
  if(Math.max(meta[k].width,meta[k].height)<=TEX)continue;
  const v=d.bufferViews[i.bufferView],b=bin.subarray(v.byteOffset??0,(v.byteOffset??0)+v.byteLength);
  let img=sharp(b,{limitInputPixels:PIXELS,failOn:"error"}).resize({width:TEX,height:TEX,fit:"inside",withoutEnlargement:true});
  if(normal.has(k)){
   const {data,info}=await img.toColourspace("srgb").ensureAlpha().raw().toBuffer({resolveWithObject:true});
   for(let j=0;j<data.length;j+=4){let x=data[j]/127.5-1,y=data[j+1]/127.5-1,z=data[j+2]/127.5-1,l=Math.hypot(x,y,z);if(l<1e-6){x=0;y=0;z=1;l=1}data[j]=Math.round((x/l+1)*127.5);data[j+1]=Math.round((y/l+1)*127.5);data[j+2]=Math.round((z/l+1)*127.5)}
   img=sharp(data,{raw:{width:info.width,height:info.height,channels:4}});
  }
  const bytes=await (i.mimeType==="image/png"?img.png({compressionLevel:9}):img.jpeg({quality:90,chromaSubsampling:"4:4:4"})).toBuffer();
  const alignment=(4-n%4)%4;buffers.push(Buffer.alloc(alignment),bytes);n+=alignment;
  i.bufferView=d.bufferViews.length;d.bufferViews.push({buffer:0,byteOffset:n,byteLength:bytes.length});n+=bytes.length;
  req(n<=MAX-16*1024*1024,"Resized GLB budget");
 }
 d.buffers[0].byteLength=n;
 return encode(d,Buffer.concat(buffers,n));
}
const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
// Optional, explicitly source-bound strategy for static high-density meshes.
// Never use gltfpack -sa: its geometry-only fallback can destroy textured seams.
export function validateOptimizationPolicy(policy,receipt){
 if(policy===null)return null;
 req(policy&&typeof policy==="object"&&!Array.isArray(policy)&&same(Object.keys(policy).sort(),["mode","schema","sourceSha256"])&&policy.schema===1&&policy.mode==="staged-static"&&policy.sourceSha256===receipt.sha256,"Invalid source-bound optimization policy");
 return policy;
}
export function loadOptimizationPolicy(repo,receipt){
 req(typeof receipt.assetId==="string"&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(receipt.assetId),"Invalid policy asset ID");
 const p=join(repo,"native/asset-intake/optimization",receipt.assetId+".json");
 if(!existsSync(p))return null;
 const st=statSync(p);req(st.isFile()&&st.size<=4096,"Invalid optimization policy file");
 return validateOptimizationPolicy(JSON.parse(readFileSync(p,"utf8")),receipt);
}
export function validateOptimizationMethods(manifest,receipt,policy){
 validateOptimizationPolicy(policy,receipt);
 req(Array.isArray(manifest.outputs)&&manifest.outputs.length===4,"Missing optimization methods");
 if(policy===null){
  req(manifest.outputs.every(o=>o.method===undefined),"Unexpected optimization method");return;
 }
 req(manifest.before?.skinnedNodes===0&&Array.isArray(manifest.before?.clips)&&manifest.before.clips.length===0,"Staged optimization requires static geometry");
 for(const [i,o] of manifest.outputs.entries()){
  const m=o.method,prior=i===2?manifest.outputs[0]:i===3?manifest.outputs[2]:null;
  req(m&&same(Object.keys(m).sort(),["error","input","inputSha256","mode","scale","vertexOptimization"])&&m.mode==="staged-static"&&m.input===(prior?.file??"source")&&m.inputSha256===(prior?.sha256??receipt.sha256)&&m.scale===(prior ? .94 : .98)&&m.vertexOptimization===!!prior&&(!prior?[.035,.07,.1].includes(m.error):m.error===.1),"Invalid staged optimization method");
 }
}
export async function optimize(input,dest,receipt,policy=null){
 validateOptimizationPolicy(policy,receipt);
 req(!existsSync(dest),"Candidate output already exists");
 req(statSync(input).size===receipt.bytes&&receipt.bytes<=MAX,"Receipt size mismatch");
 const original=readFileSync(input);req(sha(original)===receipt.sha256,"Receipt SHA mismatch");
 const {d,bin}=parse(original),before=geometry(d,bin),imageMeta=await inspectImages(d,bin);
 if(policy)req(before.skinnedNodes===0&&before.clips.length===0,"Staged optimization requires static geometry");
 mkdirSync(dirname(dest),{recursive:true});const scratch=mkdtempSync(join(dirname(dest),".ai3-"));
 try{
  const prepared=join(scratch,"prepared.glb");writeFileSync(prepared,await resize(d,bin,imageMeta));
  const results=[];
  for(const [name,target,cap,byteCap] of profiles){
   const output=join(scratch,name+".glb");let result;
   // Conservative simplification first. Retry with increased error tolerance, not unlimited degradation.
   const prior=policy?(name==="lod1"?results[0]:name==="lod2"?results[2]:null):null;
   const sourcePath=prior?join(scratch,prior.file):prepared,scale=policy?(prior?.file ? .94 : .98):1;
   for(const error of (prior?[.1]:[.035,.07,.1])){
    const ratio=Math.min(1,target*scale/(prior?.triangles??before.triangles));
    execFileSync(process.execPath,[cli,"-i",sourcePath,"-o",output,"-noq","-kn","-ke","-km","-si",String(ratio),"-se",String(error),"-sp",...(prior?["-sv"]:[])],{timeout:180000,stdio:"pipe",maxBuffer:2*1024*1024});
    req(statSync(output).size<=MAX,"Packed output exceeds source ceiling");
    const bytes=readFileSync(output),p=parse(bytes),after=geometry(p.d,p.bin,{packed:true}),textures=await inspectImages(p.d,p.bin);
    req(after.skinnedNodes===before.skinnedNodes&&same(after.joints,before.joints)&&same(after.clips,before.clips),"Pack lost rig/animation data");
    req(after.materials===before.materials&&after.images===before.images,"Pack changed material/image count");
    req(textures.every(t=>Math.max(t.width,t.height)<=TEX),"Texture target exceeded");
    if(after.triangles<=cap&&bytes.length<=byteCap){result={file:name+".glb",target,cap,bytes:bytes.length,sha256:sha(bytes),...after,textures};if(policy)result.method={mode:"staged-static",input:prior?.file??"source",inputSha256:prior?.sha256??receipt.sha256,scale,error,vertexOptimization:!!prior};break}
   }
   req(result,"Could not meet geometry/byte target for "+name);results.push(result);
  }
  req(results[1].triangles>=results[2].triangles&&results[2].triangles>=results[3].triangles,"LOD ordering failed");
  rmSync(prepared);
  const manifest={schema:1,status:"candidate",approved:false,source:receipt,before:{...before,textures:imageMeta},outputs:results,remaining:["provenance and license","visual fidelity and scale","rig/weights and combat kit review","runtime and GPU acceptance"]};
  validateOptimizationMethods(manifest,receipt,policy);
  writeFileSync(join(scratch,"candidate.json"),JSON.stringify(manifest,null,2)+"\n");renameSync(scratch,dest);
  return manifest;
 }finally{if(existsSync(scratch))rmSync(scratch,{recursive:true,force:true})}
}
if(process.argv[1]&&pathToFileURL(resolve(process.argv[1])).href===import.meta.url){
 try{
  const [input,dest,receiptPath]=process.argv.slice(2);req(input&&dest&&receiptPath,"Usage: asset_optimize.mjs input.glb NEW-output-folder receipt.json");
  const receipt=JSON.parse(readFileSync(receiptPath,"utf8"));
  req(receipt.version===1&&typeof receipt.assetId==="string"&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(receipt.assetId)&&/^[0-9a-f]{64}$/.test(receipt.sha256)&&u(receipt.bytes),"Invalid receipt");
  const m=await optimize(input,dest,receipt,loadOptimizationPolicy(root,receipt));
  console.log("AI3 candidate",receipt.assetId,JSON.stringify(m.outputs.map(({file,triangles,bytes})=>({file,triangles,bytes}))));
 }catch(e){console.error("AI3 rejected:",e.message?.split("\n")[0]?.slice(0,200));process.exitCode=1}
}
