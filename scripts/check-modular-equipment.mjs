// Offline intake gate; does not publish assets or access player data.
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {inspectGLB} from '../mobile-avatar-tripo-contract.mjs';
const root='assets/mobile-avatar/tripo/';
const reg=JSON.parse(await readFile(root+'equipment-candidates.json','utf8'));
const items=JSON.parse(await readFile('shared/appearance/catalog-v1.json','utf8')).items;
const sha=b=>createHash('sha256').update(b).digest('hex');
function parse(b){
 const j=inspectGLB(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength),{allowSkin:true});
 const start=28+b.readUInt32LE(12);
 function accessor(i,type,component){
  const a=j.accessors[i],v=j.bufferViews[a.bufferView],size={SCALAR:1,VEC3:3,VEC4:4,MAT4:16}[a.type],width={5121:1,5123:2,5125:4,5126:4}[a.componentType];
  if(!a||!v||a.sparse||!size||!width||a.type!==type||(component&&!component.includes(a.componentType)))throw Error('Unsupported accessor');
  const offset=start+(v.byteOffset||0)+(a.byteOffset||0),stride=v.byteStride||size*width;
  if(offset<start||offset+(a.count-1)*stride+size*width>b.length)throw Error('Accessor out of bounds');
  const method={5121:'readUInt8',5123:'readUInt16LE',5125:'readUInt32LE',5126:'readFloatLE'}[a.componentType];
  return Array.from({length:a.count},(_,i)=>Array.from({length:size},(_,k)=>b[method](offset+i*stride+k*width)));
 }
 const s=j.skins?.[0];if(!s||j.skins.length!==1)throw Error('Expected one skin');
 const joints=s.joints.map(i=>j.nodes[i].name),bind=accessor(s.inverseBindMatrices,'MAT4',[5126]);
 const parents=new Map();j.nodes.forEach((n,i)=>(n.children||[]).forEach(k=>parents.set(k,i)));
 const rig=s.joints.map(i=>({name:j.nodes[i].name,parent:j.nodes[parents.get(i)]?.name??null,matrix:j.nodes[i].matrix??null,translation:j.nodes[i].translation??null,rotation:j.nodes[i].rotation??null,scale:j.nodes[i].scale??null}));
 if(new Set(joints).size!==joints.length||bind.length!==joints.length)throw Error('Invalid joint palette');
 return {j,accessor,joints,bind,rig};
}
function verify(base,gear){
 if(JSON.stringify(base.rig)!==JSON.stringify(gear.rig)||JSON.stringify(base.bind)!==JSON.stringify(gear.bind))throw Error('Rest rig or inverse binds differ');
 const meshes=gear.j.nodes.filter(n=>n.mesh!==undefined);
 const baseMesh=base.j.nodes.filter(n=>n.mesh!==undefined);
 if(meshes.length!==1||baseMesh.length!==1||JSON.stringify(meshes[0].matrix)!==JSON.stringify(baseMesh[0].matrix))throw Error('Mesh bind transform mismatch');
 let triangles=0,maxEdge=0;
 for(const p of gear.j.meshes.flatMap(m=>m.primitives)){
  if(p.mode!==undefined&&p.mode!==4)throw Error('Non-triangle mesh');
  const pos=gear.accessor(p.attributes.POSITION,'VEC3',[5126]),weights=gear.accessor(p.attributes.WEIGHTS_0,'VEC4',[5126]),joints=gear.accessor(p.attributes.JOINTS_0,'VEC4',[5121,5123]),indices=gear.accessor(p.indices,'SCALAR',[5121,5123,5125]).flat();
  if(weights.length!==pos.length||joints.length!==pos.length||indices.length%3||indices.some(i=>i<0||i>=pos.length)||pos.some(v=>v.some(x=>!Number.isFinite(x))))throw Error('Invalid geometry arrays');
  for(let i=0;i<weights.length;i++)if(weights[i].some(x=>!Number.isFinite(x)||x<0||x>1)||Math.abs(weights[i].reduce((a,b)=>a+b,0)-1)>1e-4||joints[i].some(x=>x<0||x>=gear.joints.length))throw Error('Invalid skin weights');
  for(let i=0;i<indices.length;i+=3)for(let k=0;k<3;k++){
   const a=pos[indices[i+k]],b=pos[indices[i+(k+1)%3]];
   maxEdge=Math.max(maxEdge,Math.hypot(...a.map((x,j)=>x-b[j])));
  }
  triangles+=indices.length/3;
 }
 return {triangles,maxEdge};
}
const only=process.argv[2];
if(only&&!Object.hasOwn(reg.items,only))throw Error('Unknown candidate '+only);
for(const [id,a] of Object.entries(reg.items)){
 if(only&&id!==only)continue;
 if(items[id]?.slot!==a.slot)throw Error('Unknown item/slot '+id);
 const baseBytes=await readFile(root+'source/male-rigged.glb');if(sha(baseBytes)!==a.baseSha256)throw Error('Unexpected base version');
 const base=parse(baseBytes),metrics={};
 for(const variant of ['native','companion']){
  const entry=a[variant],bytes=await readFile(root+'candidates/'+entry.file);
  if(bytes.length!==entry.bytes||sha(bytes)!==entry.sha256)throw Error('Unexpected '+variant+' source');
  metrics[variant]=verify(base,parse(bytes));
  if(metrics[variant].triangles!==entry.triangles)throw Error('Unexpected triangle count');
 }
 console.log(id,metrics);
 if(metrics.companion.maxEdge>metrics.native.maxEdge*3)throw Error('Companion geometry has excessive edge lengths; visual repair required');
 if(a.status!=='approved'||!a.coverage||!a.icon)throw Error('Candidate still lacks approved masks/icon/visual tests');
}
