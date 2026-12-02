// Native import pipeline. No network or third-party installation required.
// Rebuilds the authored CC0 avatar from the original web GLBs.
import fs from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
import vm from 'node:vm';
import {refineHead} from './refine-head.mjs';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../..');
const decoderSource=await fs.readFile(path.join(root,'vendor/meshopt-decoder-r160.js'),'utf8');
const {MeshoptDecoder}=await import('data:text/javascript;base64,'+Buffer.from(decoderSource).toString('base64'));
await MeshoptDecoder.ready;
const input=path.join(root,'models/v38');
const output=path.join(root,'native/assets/generated');
const provenance={schema:2,source:'Quaternius original browser assets',license:'CC0 (as recorded by original asset compiler)',inputs:{},head:[],hair:[],clips:[],appearanceRevision:5};
const sha=b=>createHash('sha256').update(b).digest('hex');
const align=n=>(n+3)&~3;
const cp=x=>structuredClone(x);
function parse(buf){
 if(buf.readUInt32LE(0)!==0x46546c67||buf.readUInt32LE(4)!==2)throw Error('Invalid GLB');
 const n=buf.readUInt32LE(12);const j=JSON.parse(buf.subarray(20,20+n).toString('utf8'));const bin=buf.subarray(28+n,28+n+buf.readUInt32LE(20+n));return {j,bin};
}
async function source(id){
 const original=await fs.readFile(path.join(input,id+'.glb'));provenance.inputs[id]=sha(original);
 const {j,bin}=parse(original);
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
function appendDocAccessor(doc,values,type,componentType,target){
 const n={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[type],width=componentType===5123?2:4;
 if(!n||!values.length)throw Error('Invalid refined accessor');
 const b=Buffer.alloc(values.length*n*width);
 values.forEach((v,i)=>v.forEach((x,j)=>{const off=(i*n+j)*width;if(componentType===5123)b.writeUInt16LE(x,off);else if(componentType===5125)b.writeUInt32LE(x,off);else b.writeFloatLE(x,off)}));
 const off=align(doc.bin.length);doc.bin=Buffer.concat([doc.bin,Buffer.alloc(off-doc.bin.length),b]);doc.j.buffers[0].byteLength=doc.bin.length;
 const view=doc.j.bufferViews.push({buffer:0,byteOffset:off,byteLength:b.length,target})-1;
 const min=Array(n).fill(Infinity),max=Array(n).fill(-Infinity);
 for(const v of values)for(let i=0;i<n;i++){min[i]=Math.min(min[i],v[i]);max[i]=Math.max(max[i],v[i])}
 return doc.j.accessors.push({bufferView:view,componentType,count:values.length,type,min,max})-1;
}
function decoded(doc,index){
 const a=doc.j.accessors[index],values=read(doc,index);
 if(!a.normalized)return values;
 const scale={5120:127,5121:255,5122:32767,5123:65535,5125:4294967295}[a.componentType];
 if(!scale)throw Error('Unexpected normalized component');
 return values.map(v=>v.map(x=>Math.max(-1,x/scale)));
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
  if(p.targets?.length)throw Error('Head morph targets need explicit retargeting');
  const attrs=Object.fromEntries(Object.entries(p.attributes).map(([key,index])=>[key,decoded(doc,index)]));
  const refined=refineHead(attrs,kept);
  for(const [key,values] of Object.entries(refined.attributes)){
   const original=doc.j.accessors[p.attributes[key]];
   p.attributes[key]=appendDocAccessor(doc,values,original.type,key.startsWith('JOINTS')?5123:5126,34962);
  }
  p.indices=appendDocAccessor(doc,refined.indices.map(i=>[i]),'SCALAR',5125,34963);
  provenance.head.push({before:refined.before,after:refined.after,vertices:refined.attributes.POSITION.length});
 }
}
function refineHair(doc){
 for(const node of doc.j.nodes.filter(n=>n.mesh!==undefined)){
  for(const p of doc.j.meshes[node.mesh].primitives){
   if(p.targets?.length)throw Error('Hair morph targets need retargeting');
   const attrs=Object.fromEntries(Object.entries(p.attributes).map(([key,index])=>[key,decoded(doc,index)]));
   const indices=read(doc,p.indices).flat();
   const refined=refineHead(attrs,indices);
   if(refined.after>12000)throw Error('AAA5 hair triangle budget');
   for(const [key,values] of Object.entries(refined.attributes)){
    const original=doc.j.accessors[p.attributes[key]];
    p.attributes[key]=appendDocAccessor(doc,values,original.type,key.startsWith('JOINTS')?5123:5126,34962);
   }
   p.indices=appendDocAccessor(doc,refined.indices.map(i=>[i]),'SCALAR',5125,34963);
   provenance.hair.push({before:refined.before,after:refined.after,vertices:refined.attributes.POSITION.length});
  }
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
for(const [prefix,name] of Object.entries(parts)){const d=await source(name);if(prefix==='face')cropHead(d);if(prefix==='hair')refineHair(d);merge(d,prefix)}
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
 Ward:{upperarm_r:[-.68,.18,-.52],lowerarm_r:[-.6,.18,.18],upperarm_l:[-.55,-.15,.42],lowerarm_l:[-.5,0,-.2],spine_03:[-.1,.04,0]},
 Axe:{upperarm_r:[-1.08,.38,-.78],lowerarm_r:[-.55,.16,.66],spine_03:[-.17,.35,.08],upperarm_l:[-.48,-.22,.31],thigh_l:[-.13,0,0],calf_l:[.18,0,0]},
 Axe_Heavy:{upperarm_r:[-1.53,.56,-.88],lowerarm_r:[-.68,.18,.81],spine_03:[-.24,.54,.07],spine_01:[-.15,0,0],upperarm_l:[-.58,-.26,.36],thigh_l:[-.20,0,0],calf_l:[.25,0,0]},
 Axe_Special:{upperarm_r:[-1.2,.82,-.86],lowerarm_r:[-.47,.29,.86],spine_03:[-.17,.65,-.13],upperarm_l:[-.45,-.20,.31],thigh_r:[-.14,0,0],calf_r:[.19,0,0]},
 Dagger:{upperarm_r:[-.58,.37,-.40],lowerarm_r:[-.85,.08,.23],spine_03:[-.14,.22,0],upperarm_l:[-.18,-.12,.14],thigh_r:[-.12,0,0]},
 Dagger_Heavy:{upperarm_r:[-.83,.47,-.61],lowerarm_r:[-1.02,.16,.31],spine_03:[-.23,.33,.08],upperarm_l:[-.26,-.12,.14],thigh_r:[-.21,0,0],calf_r:[.27,0,0]},
 Dagger_Special:{upperarm_r:[-.71,.65,-.49],lowerarm_r:[-.98,.22,.33],spine_03:[-.15,.47,-.10],upperarm_l:[-.34,-.14,.20],thigh_l:[-.15,0,0]},
 Sword_Special:{upperarm_r:[-1.24,.90,-.68],lowerarm_r:[-.47,.29,.77],spine_03:[-.16,.66,-.09],upperarm_l:[-.29,-.20,.26],thigh_l:[-.14,0,0],calf_l:[.17,0,0]},
 Cast_Heavy:{upperarm_r:[-1.03,.30,-.47],lowerarm_r:[-.80,.25,.49],spine_03:[-.15,.31,0],upperarm_l:[-.40,-.12,.36],lowerarm_l:[-.37,0,-.17]},
 Cast_Special:{upperarm_r:[-1.16,.41,-.54],lowerarm_r:[-.78,.28,.59],spine_03:[-.13,.40,0],upperarm_l:[-.50,-.16,.44],lowerarm_l:[-.43,0,-.20]},
 Bow_Heavy:{upperarm_l:[-.85,.22,.39],lowerarm_l:[-.19,0,-.19],upperarm_r:[-.83,-.43,-.65],lowerarm_r:[-.90,.19,.68],spine_03:[-.13,.47,0],thigh_l:[-.12,0,0]},
 Bow_Special:{upperarm_l:[-.79,.27,.39],lowerarm_l:[-.17,0,-.18],upperarm_r:[-.80,-.48,-.61],lowerarm_r:[-.86,.26,.73],spine_03:[-.08,.49,-.05],thigh_l:[-.10,0,0]}
};
for(const [name,pose] of Object.entries(poses)){
 const out={name,samplers:[],channels:[]},frames=[0,.12,.28,.45,.60,.80,1],shape=name==='Guard'?[0,.65,1,1,1,.6,0]:name.startsWith('Bow')?[0,.36,.78,1,.37,.09,0]:name.startsWith('Dagger')?[0,-.12,-.38,1,.50,.13,0]:/^(Sword|Heavy|Axe)/.test(name)?[0,-.22,-.64,1,.72,.24,0]:[0,.35,.76,1,.68,.26,0];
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
// PC3/PC5: authored non-root-motion action clips; source adaptations are explicitly labelled.
const pcDir=process.env.ELDERVALE_PC_ANIMATIONS;
if(pcDir){
 const specification=JSON.parse(await fs.readFile(path.join(root,'native/tools/pc-animation-sources.json'),'utf8'));
 const docs=new Map();
 for(const pack of specification.packs){
  const bytes=await fs.readFile(path.join(pcDir,pack.id+'.glb'));
  if(bytes.length!==pack.size||createHash('sha1').update('blob '+bytes.length+'\0').update(bytes).digest('hex')!==pack.gitBlob)throw Error('PC3 source provenance mismatch '+pack.id);
  docs.set(pack.id,parse(bytes));
 }
 const key=name=>String(name||'').split(/[|:]/).pop().toLowerCase().replace(/[^a-z0-9]/g,'');
 const targetByName=new Map([...bones].map(([n,i])=>[key(n),i]));
 const essential=['pelvis','spine_01','spine_03','upperarm_l','upperarm_r','lowerarm_l','lowerarm_r','hand_l','hand_r','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r'];
 provenance.authoredCombat={revision:specification.revision,license:specification.license,clips:[]};
 for(const [role,candidates] of Object.entries(specification.roles)){
  let chosen=null;
  for(const [pack,clip,marker] of candidates){
   const doc=docs.get(pack);
   const anim=doc.j.animations.find(a=>key(a.name)===key(clip));
   if(anim){chosen={pack,clip,marker,doc,anim};break;}
  }
  if(!chosen){if(specification.optionalRoles?.includes(role)){console.warn('PC5 source clip unavailable, retain legacy/family fallback: '+role);continue;}throw Error('PC3 missing authored clip: '+role+'; available: '+[...docs.values()].flatMap(d=>d.j.animations.map(a=>a.name)).join(', '));}
  const {pack,clip,marker,doc,anim}=chosen;
  const out={name:role,samplers:[],channels:[]},seen=new Set();
  let end=0;
  for(const c of anim.channels){
   const times=read(doc,anim.samplers[c.sampler].input).flat();
   if(times.length)end=Math.max(end,times.at(-1));
  }
  if(!(end>0.1&&end<15))throw Error('PC3 clip duration '+role);
  const warp=t=>{const x=Math.max(0,Math.min(1,t/end));return end*(x<=marker?0.45*x/marker:0.45+0.55*(x-marker)/(1-marker));};
  for(const ch of anim.channels){
   const n=doc.j.nodes[ch.target.node],id=targetByName.get(key(n.name)),kind=ch.target.path;
   if(id===undefined||key(n.name)==='root'||kind!=='rotation'||seen.has(id))continue;
   const sm=anim.samplers[ch.sampler];
   if(sm.interpolation&&sm.interpolation!=='LINEAR')throw Error('PC3 unsupported interpolation '+role);
   const times=read(doc,sm.input),sourceValues=read(doc,sm.output),rest=j.nodes[id];
   if(times.length!==sourceValues.length||times.length===0)throw Error('PC3 invalid track '+role);
   if(sourceValues.some(q=>q.some(x=>!Number.isFinite(x))||Math.hypot(...q)<0.5))throw Error('PC3 invalid quaternion '+role);
   const relative=qmul(norm(rest.rotation||ident),qinv(norm(n.rotation||ident)));
   const values=sourceValues.map(q=>norm(qmul(relative,norm(q))));
   for(let i=1;i<values.length;i++)if(values[i].reduce((sum,x,k)=>sum+x*values[i-1][k],0)<0)values[i]=values[i].map(x=>-x);
   const input=accessor(times.map(t=>[warp(t[0])]),'SCALAR',5126);
   j.accessors[input].min=[warp(times[0][0])];j.accessors[input].max=[warp(times.at(-1)[0])];
   const output=accessor(values,'VEC4',5126);
   out.channels.push({sampler:out.samplers.push({input,output,interpolation:'LINEAR'})-1,target:{node:id,path:'rotation'}});
   seen.add(id);
  }
  if(essential.some(n=>!seen.has(bones.get(n)))||seen.size<35)throw Error('PC3 incompatible skeleton '+role+' ('+seen.size+' tracks)');
  // Prevent a previous action's pelvis position from leaking into this clip.
  const pelvis=bones.get('pelvis'),p=j.nodes[pelvis].translation||[0,0,0];
  let pelvisTimes=[[0],[end]],pelvisValues=[p,p];
  // Social poses require the authored pelvis height (especially sitting).
  // Retarget bounded relative translation; never import a root track.
  if(role.startsWith('Npc_')){
   const channel=anim.channels.find(ch=>key(doc.j.nodes[ch.target.node].name)==='pelvis'&&ch.target.path==='translation');
   if(channel){
    const sm=anim.samplers[channel.sampler],sourceRest=doc.j.nodes[channel.target.node].translation||[0,0,0];
    const raw=read(doc,sm.output);
    pelvisTimes=read(doc,sm.input).map(t=>[warp(t[0])]);
    pelvisValues=raw.map(v=>p.map((x,i)=>x+Math.max(-0.9,Math.min(0.9,v[i]-sourceRest[i]))));
   }
  }
  const input=accessor(pelvisTimes,'SCALAR',5126);j.accessors[input].min=[pelvisTimes[0][0]];j.accessors[input].max=[pelvisTimes.at(-1)[0]];
  const output=accessor(pelvisValues,'VEC3',5126);
  out.channels.push({sampler:out.samplers.push({input,output,interpolation:'LINEAR'})-1,target:{node:pelvis,path:'translation'}});
  j.animations=j.animations.filter(a=>a.name!==role);j.animations.push(out);
  provenance.authoredCombat.clips.push({role,pack,clip,channels:out.channels.length,seconds:end,releaseFraction:0.45,contactReviewed:false,kind:specification.roleKinds?.[role]||'authored'});
 }
 provenance.authoredCombat.requestedRoles=Object.keys(specification.roles);
 provenance.authoredCombat.missingRoles=Object.keys(specification.roles).filter(role=>!provenance.authoredCombat.clips.some(c=>c.role===role));
 console.log('PC3/PC5 authored combat',provenance.authoredCombat.clips.map(c=>c.role+':'+c.clip).join(', '));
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
if(!provenance.head.length||provenance.head.some(m=>m.after!==4*m.before))throw Error('Missing refined head geometry');
if(!provenance.hair.length||provenance.hair.some(m=>m.after!==4*m.before||m.after>12000))throw Error('Missing AAA5 hair refinement');
provenance.clips=j.animations.map(a=>({name:a.name,channels:a.channels.length}));
provenance.bones=[...bones.keys()];
provenance.outputSha256=sha(result);
await fs.writeFile(path.join(output,'avatar_manifest.json'),JSON.stringify(provenance,null,2)+'\n');
// The original browser maintains a hand-authored wardrobe for its named NPCs.
// Read only the two literal tables; do not execute the browser application.
const sourceRoot=process.argv[2]||root;
const browser=await fs.readFile(path.join(sourceRoot,'world-v8.js'),'utf8');
const start=browser.indexOf('const NPC_STYLE='),end=browser.indexOf('const npcAppearanceCache=',start);
if(start<0||end<=start||end-start>40000)throw Error('NPC wardrobe source anchors changed');
const styles=vm.runInNewContext(browser.slice(start,end)+';JSON.stringify({styles:NPC_STYLE,merchants:MERCHANT_STYLE})',Object.create(null),{timeout:1000,contextCodeGeneration:{strings:false,wasm:false}});
const wardrobe=JSON.parse(styles);
if(Object.keys(wardrobe.styles).length<25||wardrobe.merchants.length!==13)throw Error('Incomplete NPC wardrobe');
await fs.writeFile(path.join(output,'npc_wardrobe.json'),JSON.stringify({schema:1,sourceSha256:sha(Buffer.from(browser)),...wardrobe},null,2)+'\n');
console.log('Compiled',result.length,'bytes,',j.nodes.length,'nodes,',j.animations.map(a=>[a.name,a.channels.length]));
