// Native import pipeline. No network or third-party installation required.
// Rebuilds the authored CC0 avatar from the original web GLBs.
import fs from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../..');
const decoderSource=await fs.readFile(path.join(root,'vendor/meshopt-decoder-r160.js'),'utf8');
const {MeshoptDecoder}=await import('data:text/javascript;base64,'+Buffer.from(decoderSource).toString('base64'));
await MeshoptDecoder.ready;
const input=path.join(root,'models/v38');
const output=path.join(root,'native/assets/generated');
const align=n=>(n+3)&~3;
const cp=x=>structuredClone(x);
function parse(buf){
 if(buf.readUInt32LE(0)!==0x46546c67||buf.readUInt32LE(4)!==2)throw Error('Invalid GLB');
 const n=buf.readUInt32LE(12);const j=JSON.parse(buf.subarray(20,20+n).toString('utf8'));const bin=buf.subarray(28+n,28+n+buf.readUInt32LE(20+n));return {j,bin};
}
async function source(id){
 const {j,bin}=parse(await fs.readFile(path.join(input,id+'.glb')));
 const pieces=[];let offset=0;
 for(const v of j.bufferViews||[]){
  const ext=v.extensions?.EXT_meshopt_compression;
  let bytes;
  if(ext){
   if(ext.buffer!==0||ext.byteStride*ext.count!==v.byteLength)throw Error(id+': invalid compressed view');
   bytes=Buffer.alloc(v.byteLength);
   MeshoptDecoder.decodeGltfBuffer(bytes,ext.count,ext.byteStride,bin.subarray(ext.byteOffset||0,(ext.byteOffset||0)+ext.byteLength),ext.mode,ext.filter||'NONE');
   delete v.extensions.EXT_meshopt_compression;if(!Object.keys(v.extensions).length)delete v.extensions;
  }else{
   if(v.buffer!==0)throw Error(id+': unexpected external buffer');
   bytes=bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength);
  }
  if(bytes.length!==v.byteLength)throw Error(id+': truncated buffer view');
  v.buffer=0;v.byteOffset=offset;pieces.push(bytes,Buffer.alloc(align(bytes.length)-bytes.length));offset+=align(bytes.length);
 }
 j.buffers=[{byteLength:offset}];
 for(const k of ['extensionsUsed','extensionsRequired']){if(j[k]){j[k]=j[k].filter(x=>x!=='EXT_meshopt_compression');if(!j[k].length)delete j[k]}}
 return {j,bin:Buffer.concat(pieces)};
}
function read(doc,i){
 const a=doc.j.accessors[i],v=doc.j.bufferViews[a.bufferView];
 const count={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16}[a.type];
 const width={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}[a.componentType];
 const method={5120:'readInt8',5121:'readUInt8',5122:'readInt16LE',5123:'readUInt16LE',5125:'readUInt32LE',5126:'readFloatLE'}[a.componentType];
 if(!count||!method||a.sparse)throw Error('Unsupported accessor '+i);
 const stride=v.byteStride||count*width, start=(v.byteOffset||0)+(a.byteOffset||0);
 return Array.from({length:a.count},(_,n)=>Array.from({length:count},(_,c)=>doc.bin[method](start+n*stride+c*width)));
}
const base=await source('male-peasant-torso');
const j=base.j;
const bins=[base.bin];let offset=base.bin.length;
const rootNode=j.scenes[j.scene||0].nodes[0];
const baseSkin=j.skins[0];
const bones=new Map(baseSkin.joints.map(i=>[j.nodes[i].name,i]));
const ids=['body_peasant','arms_peasant','legs_peasant','feet_peasant','body_ranger','arms_ranger','legs_ranger','feet_ranger','hood','pauldron','hair','face'];
// Original torso already lives in this scene.
for(const n of j.nodes)if(n.mesh!==undefined)n.name='ev_body_peasant_0';
function addBytes(bytes,target){
 const off=offset;bins.push(bytes,Buffer.alloc(align(bytes.length)-bytes.length));offset+=align(bytes.length);
 const view={buffer:0,byteOffset:off,byteLength:bytes.length};if(target)view.target=target;
 return j.bufferViews.push(view)-1;
}
function accessor(values,type,componentType,target){
 const n={SCALAR:1,VEC3:3,VEC4:4}[type],width=4;
 const b=Buffer.alloc(values.length*n*width);
 values.forEach((v,i)=>v.forEach((x,k)=>componentType===5125?b.writeUInt32LE(x,(i*n+k)*4):b.writeFloatLE(x,(i*n+k)*4)));
 const bufferView=addBytes(b,target);
 return j.accessors.push({bufferView,componentType,count:values.length,type})-1;
}
function cropHead(doc){
 const node=doc.j.nodes.find(n=>n.name==='SuperHero_Male');
 if(!node)throw Error('Base face mesh not found');
 const mesh=doc.j.meshes[node.mesh];
 for(const p of mesh.primitives){
  const pos=read(doc,p.attributes.POSITION);
  const ix=read(doc,p.indices).flat();
  const kept=[];
  for(let i=0;i<ix.length;i+=3){const t=ix.slice(i,i+3);if(t.length===3&&t.every(v=>pos[v][1]>=1.515))kept.push(...t)}
  if(kept.length<30)throw Error('Head crop empty');
  const bytes=Buffer.alloc(kept.length*4);kept.forEach((v,i)=>bytes.writeUInt32LE(v,i*4));
  const bOff=align(doc.bin.length);doc.bin=Buffer.concat([doc.bin,Buffer.alloc(bOff-doc.bin.length),bytes]);doc.j.buffers[0].byteLength=doc.bin.length;
  const view=doc.j.bufferViews.push({buffer:0,byteOffset:bOff,byteLength:bytes.length,target:34963})-1;
  p.indices=doc.j.accessors.push({bufferView:view,componentType:5125,count:kept.length,type:'SCALAR',min:[Math.min(...kept)],max:[Math.max(...kept)]})-1;
 }
}
function merge(doc,prefix,withMeshes=true){
 const s=doc.j;const off=offset;bins.push(doc.bin,Buffer.alloc(align(doc.bin.length)-doc.bin.length));offset+=align(doc.bin.length);
 for(const k of ['bufferViews','accessors','samplers','images','textures','materials','meshes','skins'])j[k]??=[];
 const o=Object.fromEntries(['bufferViews','accessors','samplers','images','textures','materials','meshes','skins'].map(k=>[k,j[k].length]));
 const textureInfo=t=>{if(t&&Number.isInteger(t.index))t.index+=o.textures};
 for(const v of s.bufferViews||[]){const x=cp(v);x.buffer=0;x.byteOffset=(x.byteOffset||0)+off;j.bufferViews.push(x)}
 for(const a of s.accessors||[]){const x=cp(a);if(x.bufferView!==undefined)x.bufferView+=o.bufferViews;if(x.sparse){x.sparse.indices.bufferView+=o.bufferViews;x.sparse.values.bufferView+=o.bufferViews}j.accessors.push(x)}
 if(!withMeshes)return o;
 for(const v of s.samplers||[])j.samplers.push(cp(v));
 for(const v of s.images||[]){const x=cp(v);if(x.bufferView!==undefined)x.bufferView+=o.bufferViews;if(x.uri)throw Error('External image not supported');j.images.push(x)}
 for(const v of s.textures||[]){const x=cp(v);if(x.sampler!==undefined)x.sampler+=o.samplers;if(x.source!==undefined)x.source+=o.images;for(const e of Object.values(x.extensions||{}))if(Number.isInteger(e.source))e.source+=o.images;j.textures.push(x)}
 for(const v of s.materials||[]){const x=cp(v);textureInfo(x.pbrMetallicRoughness?.baseColorTexture);textureInfo(x.pbrMetallicRoughness?.metallicRoughnessTexture);textureInfo(x.normalTexture);textureInfo(x.occlusionTexture);textureInfo(x.emissiveTexture);for(const ext of Object.values(x.extensions||{}))for(const [k,val] of Object.entries(ext))if(k.toLowerCase().includes('texture'))textureInfo(val);j.materials.push(x)}
 for(const v of s.meshes||[]){const x=cp(v);for(const p of x.primitives){for(const k of Object.keys(p.attributes))p.attributes[k]+=o.accessors;if(p.indices!==undefined)p.indices+=o.accessors;if(p.material!==undefined)p.material+=o.materials;for(const t of p.targets||[])for(const k of Object.keys(t))t[k]+=o.accessors;}j.meshes.push(x)}
 for(const v of s.skins||[]){const x=cp(v);x.joints=x.joints.map(i=>{const n=bones.get(s.nodes[i].name);if(n===undefined)throw Error('Unmatched bone '+s.nodes[i].name);return n});if(x.inverseBindMatrices!==undefined)x.inverseBindMatrices+=o.accessors;if(x.skeleton!==undefined){const mapped=bones.get(s.nodes[x.skeleton].name);if(mapped===undefined)delete x.skeleton;else x.skeleton=mapped}j.skins.push(x)}
 let n=0;
 for(const v of s.nodes.filter(x=>x.mesh!==undefined)){
  const x={name:'ev_'+prefix+'_'+(prefix==='face'?String(v.name||'').toLowerCase().replace(/[^a-z0-9]+/g,'_')+'_':'')+n++,mesh:v.mesh+o.meshes};
  if(v.skin!==undefined)x.skin=v.skin+o.skins;
  for(const key of ['translation','rotation','scale','matrix','weights'])if(v[key]!==undefined)x[key]=cp(v[key]);
  j.nodes[rootNode].children.push(j.nodes.push(x)-1);
 }
 for(const k of ['extensionsUsed','extensionsRequired'])if(s[k])j[k]=[...new Set([...(j[k]||[]),...s[k]])];
 return o;
}
const parts={
 arms_peasant:'male-peasant-arms',legs_peasant:'male-peasant-legs',feet_peasant:'male-peasant-feet',
 body_ranger:'male-ranger-torso',arms_ranger:'male-ranger-arms',legs_ranger:'male-ranger-legs',feet_ranger:'male-ranger-boots',
 hood:'male-ranger-hood',pauldron:'male-ranger-pauldron',hair:'hair',face:'head'
};
for(const [prefix,name] of Object.entries(parts)){const d=await source(name);if(prefix==='face')cropHead(d);merge(d,prefix)}
function qmul(a,b){return [a[3]*b[0]+a[0]*b[3]+a[1]*b[2]-a[2]*b[1],a[3]*b[1]-a[0]*b[2]+a[1]*b[3]+a[2]*b[0],a[3]*b[2]+a[0]*b[1]-a[1]*b[0]+a[2]*b[3],a[3]*b[3]-a[0]*b[0]-a[1]*b[1]-a[2]*b[2]]}
const ident=[0,0,0,1],qinv=q=>[-q[0],-q[1],-q[2],q[3]],norm=q=>{const l=Math.hypot(...q)||1;return q.map(x=>x/l)};
j.animations=[];
for(const [mode,file] of Object.entries({Idle:'idle',Walk:'walk',Run:'jog'})){
 const doc=await source(file),sourceAnim=doc.j.animations[0],o=merge(doc,'animation',false),out={name:mode,samplers:[],channels:[]};
 for(const ch of sourceAnim.channels){
  const n=doc.j.nodes[ch.target.node],target=bones.get(n.name),kind=ch.target.path;
  if(target===undefined||n.name==='root'||!(kind==='rotation'||(kind==='translation'&&n.name==='pelvis')))continue;
  const sm=sourceAnim.samplers[ch.sampler];if(sm.interpolation&&sm.interpolation!=='LINEAR')throw Error('Unexpected interpolation');
  const v=read(doc,sm.output),rest=j.nodes[target];
  let values;
  if(kind==='rotation'){
   const relative=qmul(norm(rest.rotation||ident),qinv(norm(n.rotation||ident)));
   values=v.map(q=>norm(qmul(relative,norm(q))));
  }else{
   const a=rest.translation||[0,0,0],b=n.translation||[0,0,0];
   values=v.map(p=>[a[0],a[1],a[2]+Math.max(-0.15,Math.min(0.15,p[2]-b[2]))]);
  }
  const output=accessor(values,kind==='rotation'?'VEC4':'VEC3',5126);
  out.channels.push({sampler:out.samplers.push({input:sm.input+o.accessors,output,interpolation:'LINEAR'})-1,target:{node:target,path:kind}});
 }
 if(out.channels.length<40)throw Error('Missing animation tracks for '+mode);
 j.animations.push(out);
}
// Add the original browser's additive combat poses to the fitted skeleton.
// Each clip is baked from the retargeted idle pose, with bounded local rotations
// (no root motion). The contact frame is 0.45 of the clip for attack/cast/bow.
const euler=(x,y,z)=>{let a=Math.cos(x/2),b=Math.sin(x/2),c=Math.cos(y/2),d=Math.sin(y/2),e=Math.cos(z/2),f=Math.sin(z/2);return [b*c*e+a*d*f,a*d*e-b*c*f,a*c*f+b*d*e,a*c*e-b*d*f]};
const idle=j.animations.find(a=>a.name==='Idle');
const outBin=()=>Buffer.concat(bins);
const trackValue=(a)=>{const v=j.bufferViews[a.bufferView];let p=(v.byteOffset||0)+(a.byteOffset||0);const b=outBin();return Array.from({length:4},(_,i)=>b.readFloatLE(p+i*4))};
const poses={
 Sword:{upperarm_r:[-.95,.64,-.56],lowerarm_r:[-.48,.12,.65],spine_03:[-.12,.38,0],upperarm_l:[-.15,-.12,.15]},
 Heavy:{upperarm_r:[-1.42,.70,-.82],lowerarm_r:[-.62,.24,.8],spine_03:[-.20,.50,0],upperarm_l:[-.45,-.18,.24]},
 Cast:{upperarm_r:[-.76,.25,-.36],lowerarm_r:[-.65,.24,.43],spine_03:[-.09,.21,0],upperarm_l:[-.24,0,.24]},
 Bow:{upperarm_l:[-.75,.18,.35],lowerarm_l:[-.18,0,-.16],upperarm_r:[-.70,-.35,-.55],lowerarm_r:[-.70,.15,.60],spine_03:[-.08,.38,0]},
 Guard:{upperarm_l:[-.65,.12,.40],lowerarm_l:[-.55,0,-.25],upperarm_r:[-.5,0,-.30],lowerarm_r:[-.24,.12,.30],spine_01:[-.12,0,.06]},
 Dodge:{spine_01:[.36,0,-.12],spine_03:[.24,0,.15],thigh_l:[-.4,0,0],thigh_r:[-.4,0,0],calf_l:[.54,0,0],calf_r:[.54,0,0],upperarm_r:[-.25,0,-.13],upperarm_l:[-.25,0,.13]},
 Hit:{spine_03:[.24,-.22,.13],Head:[-.13,0,.08],upperarm_r:[.18,.1,-.12],upperarm_l:[.18,-.1,.12]},
 Ward:{upperarm_r:[-.68,.18,-.52],lowerarm_r:[-.6,.18,.18],upperarm_l:[-.55,-.15,.42],lowerarm_l:[-.5,0,-.2],spine_03:[-.1,.04,0]}
};
for(const [name,pose] of Object.entries(poses)){
 const out={name,samplers:[],channels:[]},frames=[0,.12,.28,.45,.60,.80,1],shape=name==='Guard'?[0,.65,1,1,1,.6,0]:name==='Bow'?[0,.36,.78,1,.37,.09,0]:name==='Sword'||name==='Heavy'?[0,-.22,-.64,1,.72,.24,0]:[0,.35,.76,1,.68,.26,0];
 const input=accessor(frames.map(t=>[t]),'SCALAR',5126);
 let matched=0;
 for(const ch of idle.channels){
  if(ch.target.path!=='rotation')continue;
  const n=j.nodes[ch.target.node].name,base=trackValue(j.accessors[idle.samplers[ch.sampler].output]),angles=pose[n]||[0,0,0];
  if(pose[n])matched++;
  const values=shape.map(f=>norm(qmul(base,euler(...angles.map(x=>x*f)))));
  const output=accessor(values,'VEC4',5126);
  out.channels.push({sampler:out.samplers.push({input,output,interpolation:'LINEAR'})-1,target:{node:ch.target.node,path:'rotation'}});
 }
 if(matched<2)throw Error('Missing combat pose joints for '+name);
 j.animations.push(out);
}
j.buffers=[{byteLength:offset}];
j.asset.generator='Eldervale native asset compiler (Quaternius source, CC0)';
const jsonRaw=Buffer.from(JSON.stringify(j),'utf8'),json=Buffer.concat([jsonRaw,Buffer.alloc(align(jsonRaw.length)-jsonRaw.length,32)]),bin=Buffer.concat(bins);
const header=Buffer.alloc(20),chunk=Buffer.alloc(8);
header.writeUInt32LE(0x46546c67,0);header.writeUInt32LE(2,4);header.writeUInt32LE(20+json.length+8+bin.length,8);header.writeUInt32LE(json.length,12);header.writeUInt32LE(0x4e4f534a,16);
chunk.writeUInt32LE(bin.length,0);chunk.writeUInt32LE(0x004e4942,4);
const result=Buffer.concat([header,json,chunk,bin]);
if(bin.length!==offset)throw Error('Misaligned output');
if(JSON.stringify(j).includes('EXT_meshopt_compression'))throw Error('Compression extension leaked');
for(const id of ids)if(!j.nodes.some(n=>n.name?.startsWith('ev_'+id+'_')))throw Error('Missing mesh '+id);
await fs.mkdir(output,{recursive:true});
await fs.writeFile(path.join(output,'avatar.glb'),result);
console.log('Compiled',result.length,'bytes,',j.nodes.length,'nodes,',j.animations.map(a=>[a.name,a.channels.length]));
