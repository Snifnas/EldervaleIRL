// Exact-rig animation transfer only, never guess at different rest poses.
const clone=v=>JSON.parse(JSON.stringify(v));
const defaults={translation:[0,0,0],rotation:[0,0,0,1],scale:[1,1,1]};
const equal=(a,b)=>a.length===b.length&&a.every((v,i)=>Number.isFinite(v)&&Number.isFinite(b[i])&&Math.abs(v-b[i])<=1e-5);
function rig(doc){
 const nodes=doc.nodes??[],parents=new Map(),byName=new Map(),jointIds=new Set();
 for(const [i,n] of nodes.entries())for(const c of n.children??[]){
  if(!Number.isInteger(c)||!nodes[c]||parents.has(c))throw Error("Invalid/multiple node parents");parents.set(c,i);
 }
 for(const s of doc.skins??[])for(const id of s.joints??[])jointIds.add(id);
 if(!jointIds.size)throw Error("Missing rig");
 for(const id of jointIds){const n=nodes[id];if(!n?.name||byName.has(n.name)||n.matrix)throw Error("Ambiguous joint or matrix rest pose");byName.set(n.name,id);}
 function lineage(id){
  const seen=new Set(),out=[];
  for(let n=id;n!==undefined;n=parents.get(n)){
   if(seen.has(n))throw Error("Cyclic rig");seen.add(n);
   const v=nodes[n];if(v.matrix)throw Error("Matrix rest transform requires explicit conversion");
   out.push({name:jointIds.has(n)?v.name:null,...Object.fromEntries(Object.entries(defaults).map(([k,d])=>[k,v[k]??d]))});
  }
  return out;
 }
 return {byName,lineage};
}
export function exactBoneMap(source,donor){
 const a=rig(source),b=rig(donor),map=new Map();
 for(const [name,id] of a.byName){
  const target=b.byName.get(name);if(target===undefined)throw Error("Missing base joint: "+name);
  const x=a.lineage(id),y=b.lineage(target);
  if(x.length!==y.length||x.some((v,i)=>v.name!==y[i].name||Object.keys(defaults).some(k=>!equal(v[k],y[i][k]))))throw Error("Rest hierarchy mismatch: "+name);
  map.set(id,target);
 }
 return map;
}
export function transferClips(source,sourceBin,donor,donorBin){
 const map=exactBoneMap(source,donor),d=clone(donor);
 d.animations=[];d.accessors??=[];d.bufferViews??=[];
 const chunks=[donorBin],accessors=new Map(),views=new Map();let size=donorBin.length;
 function copyAccessor(i){
  if(accessors.has(i))return accessors.get(i);
  const a=clone(source.accessors[i]);if(a.sparse||a.bufferView===undefined||a.extensions)throw Error("Unsupported animation accessor");
  const old=a.bufferView;
  if(!views.has(old)){
   const v=clone(source.bufferViews[old]);if(v.buffer!==0||v.extensions)throw Error("Unsupported animation buffer");
   const start=v.byteOffset??0,end=start+v.byteLength;if(!Number.isSafeInteger(start)||start<0||!Number.isSafeInteger(end)||end>sourceBin.length)throw Error("Invalid animation view");
   const padding=(4-size%4)%4;chunks.push(Buffer.alloc(padding));size+=padding;
   v.byteOffset=size;chunks.push(sourceBin.subarray(start,end));size+=v.byteLength;
   views.set(old,d.bufferViews.push(v)-1);
  }
  a.bufferView=views.get(old);const idx=d.accessors.push(a)-1;accessors.set(i,idx);return idx;
 }
 const names=new Set();
 for(const raw of source.animations??[]){
  if(!raw.name||names.has(raw.name)||raw.extensions)throw Error("Ambiguous or unsupported animation");
  names.add(raw.name);const clip=clone(raw);
  for(const c of clip.channels){
   if(!map.has(c.target.node)||!["translation","rotation","scale"].includes(c.target.path)||c.target.extensions||c.extensions)throw Error("Non-joint animation channel needs explicit retargeting");
   if(!Number.isInteger(c.sampler)||!clip.samplers[c.sampler])throw Error("Invalid sampler");
   c.target.node=map.get(c.target.node);
  }
  for(const s of clip.samplers){if(s.extensions)throw Error("Unsupported sampler");s.input=copyAccessor(s.input);s.output=copyAccessor(s.output);}
  d.animations.push(clip);
 }
 for(const name of ["Idle","Walk","Run"])if(!names.has(name))throw Error("Missing required clip "+name);
 d.buffers=[{byteLength:size}];
 return {doc:d,bin:Buffer.concat(chunks,size)};
}
export function splitGlb(bytes){
 const n=bytes.readUInt32LE(12);return {doc:JSON.parse(bytes.subarray(20,20+n).toString()),bin:bytes.subarray(28+n,28+n+bytes.readUInt32LE(20+n))};
}
export function packGlb(doc,bin){
 const raw=Buffer.from(JSON.stringify(doc)),j=Buffer.alloc(Math.ceil(raw.length/4)*4,32),b=Buffer.alloc(Math.ceil(bin.length/4)*4);
 raw.copy(j);bin.copy(b);const h=Buffer.alloc(20),bh=Buffer.alloc(8);
 h.writeUInt32LE(0x46546c67,0);h.writeUInt32LE(2,4);h.writeUInt32LE(28+j.length+b.length,8);h.writeUInt32LE(j.length,12);h.writeUInt32LE(0x4e4f534a,16);bh.writeUInt32LE(b.length,0);bh.writeUInt32LE(0x004e4942,4);
 return Buffer.concat([h,j,bh,b]);
}
