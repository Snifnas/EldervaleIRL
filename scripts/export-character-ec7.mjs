// EC7: export a static idle pose from the actual committed native GLB.
// No browser world, engine runtime, CDN, or account data enters the output.
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {publishAuthored} from './export-authored-ec9.mjs';
const I=()=>[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1];
const mul=(a,b)=>Array.from({length:16},(_,i)=>{const c=i>>2,r=i%4;return a[r]*b[c*4]+a[r+4]*b[c*4+1]+a[r+8]*b[c*4+2]+a[r+12]*b[c*4+3]});
const point=(m,v,w=1)=>[m[0]*v[0]+m[4]*v[1]+m[8]*v[2]+m[12]*w,m[1]*v[0]+m[5]*v[1]+m[9]*v[2]+m[13]*w,m[2]*v[0]+m[6]*v[1]+m[10]*v[2]+m[14]*w];
const norm=v=>{const n=Math.hypot(...v)||1;return v.map(x=>x/n)};
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
function trs(n){
 if(n.matrix)return n.matrix;
 const [x,y,z,w]=norm(n.rotation||[0,0,0,1]),[sx,sy,sz]=n.scale||[1,1,1],t=n.translation||[0,0,0];
 return [(1-2*(y*y+z*z))*sx,2*(x*y+z*w)*sx,2*(x*z-y*w)*sx,0,2*(x*y-z*w)*sy,(1-2*(x*x+z*z))*sy,2*(y*z+x*w)*sy,0,2*(x*z+y*w)*sz,2*(y*z-x*w)*sz,(1-2*(x*x+y*y))*sz,0,...t,1];
}
function glb(buf){
 assert.equal(buf.readUInt32LE(0),0x46546c67);assert.equal(buf.readUInt32LE(4),2);
 const len=buf.readUInt32LE(12),j=JSON.parse(buf.subarray(20,20+len).toString());const bin=buf.subarray(28+len);
 const methods={5120:['readInt8',1,127],5121:['readUInt8',1,255],5122:['readInt16LE',2,32767],5123:['readUInt16LE',2,65535],5125:['readUInt32LE',4,4294967295],5126:['readFloatLE',4,1]},dims={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16};
 function read(i){
  const a=j.accessors[i],v=j.bufferViews[a.bufferView],[method,width,scale]=methods[a.componentType],n=dims[a.type],stride=v.byteStride||n*width,start=(v.byteOffset||0)+(a.byteOffset||0);assert(!a.sparse);
  return Array.from({length:a.count},(_,k)=>Array.from({length:n},(_,c)=>{const x=bin[method](start+k*stride+c*width);return a.normalized?Math.max(-1,x/scale):x}));
 }
 return {j,read};
}
function writeMesh(verts,indices){
 // Packed little-endian float32 position/normal and uint32 indices.
 const b=Buffer.alloc(8+verts.length*4+indices.length*4);
 b.writeUInt32LE(verts.length/6,0);b.writeUInt32LE(indices.length,4);
 verts.forEach((v,i)=>{assert(Number.isFinite(v));b.writeFloatLE(v,8+i*4)});
 indices.forEach((v,i)=>{assert(Number.isInteger(v)&&v>=0&&v<verts.length/6);b.writeUInt32LE(v,8+verts.length*4+i*4)});
 return b;
}
export async function publishCharacter(output='dist'){
 const root=output+'/ec7',data=JSON.parse(await readFile('native/data/catalog.json','utf8')),src=await readFile('native/assets/generated/avatar.glb'),{j,read}=glb(src);
 await mkdir(root,{recursive:true});
 const files=[],put=async(name,bytes)=>{await writeFile(root+'/'+name,bytes);files.push('./ec7/'+name);return name};
 const pose=j.nodes.map(n=>({...n})),idle=j.animations.find(a=>a.name==='Idle');assert(idle);
 // Frame zero is deterministic and is the same imported Idle clip used in Godot.
 for(const ch of idle.channels){const s=idle.samplers[ch.sampler];assert(!s.interpolation||s.interpolation==='LINEAR'||s.interpolation==='STEP');if(['translation','rotation','scale'].includes(ch.target.path))pose[ch.target.node][ch.target.path]=read(s.output)[0]}
 const matrices=nodes=>{const out=[],walk=(i,parent)=>{out[i]=mul(parent,trs(nodes[i]));for(const child of j.nodes[i].children||[])walk(child,out[i])};for(const i of j.scenes[j.scene||0].nodes)walk(i,I());return out};
 const world=matrices(pose),rest=matrices(j.nodes);
 const bones={};for(const [i,n] of j.nodes.entries())if(world[i]&&n.mesh===undefined&&n.name)bones[n.name]=point(world[i],[0,0,0]);
 const groups=[];let total=0,lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];
 for(const [i,node] of j.nodes.entries()){
  if(node.mesh===undefined||!node.name?.startsWith('ev_'))continue;
  const skin=j.skins[node.skin];assert(skin&&world[i]);const ib=read(skin.inverseBindMatrices),joint=skin.joints.map((k,x)=>mul(world[k],ib[x]));
  for(const [p,primitive] of j.meshes[node.mesh].primitives.entries()){
   assert((primitive.mode??4)===4);const a=primitive.attributes,pos=read(a.POSITION),normal=read(a.NORMAL),js=read(a.JOINTS_0),ws=read(a.WEIGHTS_0),verts=[],indices=read(primitive.indices).flat();
   for(let v=0;v<pos.length;v++){
    const pp=[0,0,0],nn=[0,0,0];
    for(let k=0;k<4;k++){const weight=ws[v][k];if(!weight)continue;const m=joint[js[v][k]],pv=point(m,pos[v]),nv=point(m,normal[v],0);for(let d=0;d<3;d++){pp[d]+=pv[d]*weight;nn[d]+=nv[d]*weight}}
    for(let d=0;d<3;d++){lo[d]=Math.min(lo[d],pp[d]);hi[d]=Math.max(hi[d],pp[d])}
    verts.push(...pp,...norm(nn));
   }
   total+=pos.length;assert(total<150000,'EC7 vertex budget');
   const file=await put('base-'+groups.length+'.bin',writeMesh(verts,indices)),material=j.materials[primitive.material];
   groups.push({name:node.name,material:material?.name||'',color:material?.pbrMetallicRoughness?.baseColorFactor?.slice(0,3)||null,file,vertices:pos.length});
  }
 }
 assert(groups.length>=16&&hi[1]-lo[1]>1.2&&hi[1]-lo[1]<2.5,'EC7 avatar must be meter-scale');
 // These are exact native legacy mesh packets, decoded offline into compact
 // 9-byte/vertex triangle soup (XYZ signed int16 and RGB). No runtime gzip API.
 const gear={},packs={},allowed=['weapon','shield','head','neck','ring','tool','ammo'];
 for(const [name,e] of Object.entries(data.sourceGear)){
  assert(allowed.includes(e.slot));if(!packs[e.slot])packs[e.slot]=await readFile('native/data/gear-'+e.slot+'.bin');
  assert(e.count>=3&&e.count%3===0&&e.count<=300000);
  const bytes=gunzipSync(packs[e.slot].subarray(e.offset,e.offset+e.length));assert.equal(bytes.length,e.count*9);
  // Same ranges share one static file; original mesh winding and colors kept.
  const key=e.slot+'-'+e.offset+'-'+e.length+'.bin';
  if(!files.includes('./ec7/'+key))await put(key,bytes);
  gear[name]={file:key,design:e.design,slot:e.slot,count:e.count};
 }
 const items=Object.fromEntries(Object.entries(data.items).map(([name,i])=>[name,{slot:i.slot,design:i.design,color:i.color||'#999999'}]));
 // Raw native mesh-local vertices and actual rest/idle transforms feed Godot's authored generators.
 const bonesFor=m=>Object.fromEntries(j.nodes.flatMap((n,i)=>m[i]&&n.mesh===undefined&&n.name?[[n.name,m[i]]]:[]));
 const fitMesh=predicate=>{const i=j.nodes.findIndex(n=>n.mesh!==undefined&&predicate(n.name?.toLowerCase()||''));assert(i>=0,'EC9 native fit mesh missing');const n=j.nodes[i];return {matrix:rest[i],vertices:j.meshes[n.mesh].primitives.flatMap(p=>read(p.attributes.POSITION))}};
 const authored=await publishAuthored(root,{items,rest:bonesFor(rest),pose:bonesFor(world),meshes:{face:fitMesh(n=>n.startsWith('ev_face_superhero_male')),cloth:fitMesh(n=>n.startsWith('ev_body_')&&!n.includes('ranger')),ranger:fitMesh(n=>n.startsWith('ev_body_')&&n.includes('ranger'))}});
 files.push(...authored.published);
 const manifest={schema:1,authored:authored.manifest,source:'native/assets/generated/avatar.glb + native/data/gear slot packets',sha256:createHash('sha256').update(src).digest('hex'),pose:'Idle frame 0',groups,bones,gear,items,dyes:data.relics?.dyes||{},bounds:[lo,hi],vertices:total};
 await put('manifest.json',JSON.stringify(manifest));console.log('EC7 native preview:',groups.length,'body surfaces,',total,'vertices,',Object.keys(gear).length,'source item records,',files.length,'lazy assets');
 return files;
}
