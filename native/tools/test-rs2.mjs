// Structural QA of the isolated RS2 candidate. Does not certify visual or rigging quality.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'../..');
const dir=path.join(root,'art/rs2'), b=fs.readFileSync(path.join(dir,'candidate.glb')), manifest=JSON.parse(fs.readFileSync(path.join(dir,'manifest.json'),'utf8'));
assert.equal(b.readUInt32LE(0),0x46546c67);
assert.equal(b.readUInt32LE(4),2);
assert.equal(b.readUInt32LE(8),b.length);
const jl=b.readUInt32LE(12);assert.equal(b.readUInt32LE(16),0x4e4f534a);
const j=JSON.parse(b.subarray(20,20+jl).toString('utf8')),bin=b.subarray(28+jl);
assert.equal(b.readUInt32LE(20+jl),bin.length);assert.equal(b.readUInt32LE(24+jl),0x004e4942);
assert.equal(j.buffers.length,1);assert.equal(j.buffers[0].byteLength,bin.length);assert.equal(b.length,manifest.glbBytes);
assert.ok(!j.skins?.length&&!j.animations?.length,'RS2 must remain unrigged until RS3');
let tris=0,verts=0;
const surfaces=new Set(),mats=new Set();
function view(a,bytes){const v=j.bufferViews[a.bufferView];assert.equal(v.buffer,0);assert.equal(v.byteLength,bytes);assert.ok(v.byteOffset>=0&&v.byteOffset+v.byteLength<=bin.length);return bin.subarray(v.byteOffset,v.byteOffset+v.byteLength);}
for(const mesh of j.meshes){surfaces.add(mesh.name);for(const p of mesh.primitives){
  assert.equal(p.mode,4);assert.ok(j.materials[p.material]);mats.add(j.materials[p.material].name);
  const a=j.accessors[p.attributes.POSITION],n=j.accessors[p.attributes.NORMAL],uv=j.accessors[p.attributes.TEXCOORD_0],ix=j.accessors[p.indices];
  assert.equal(a.type,'VEC3');assert.equal(n.type,'VEC3');assert.equal(uv.type,'VEC2');assert.equal(ix.type,'SCALAR');assert.equal(ix.componentType,5123);
  assert.equal(a.count,n.count);assert.equal(a.count,uv.count);assert.equal(ix.count%3,0);
  for(const [ac,k] of [[a,3],[n,3],[uv,2]]){assert.equal(ac.componentType,5126);const v=view(ac,ac.count*k*4);for(let i=0;i<ac.count*k;i++)assert.ok(Number.isFinite(v.readFloatLE(i*4)));}
  const v=view(ix,ix.count*2),points=view(a,a.count*12);
  for(let i=0;i<ix.count;i+=3){const ids=[v.readUInt16LE(i*2),v.readUInt16LE(i*2+2),v.readUInt16LE(i*2+4)];assert.equal(new Set(ids).size,3);assert.ok(ids.every(id=>id<a.count));const p=ids.map(id=>[0,1,2].map(k=>points.readFloatLE(id*12+k*4)));const u=p[1].map((x,k)=>x-p[0][k]),w=p[2].map((x,k)=>x-p[0][k]);assert.ok(Math.hypot(u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0])>1e-12,'Degenerate exported triangle');}
  tris+=ix.count/3;verts+=a.count;
}}
assert.equal(tris,manifest.triangles);assert.equal(verts,manifest.exportVertices);
for(const s of ['body','eyes','linen_tunic','trousers','hair','brows'])assert.ok(surfaces.has('rs2_'+s));
assert.ok(mats.has('skin_olive')&&mats.has('eye_iris'));
for(const name of ['review.png','head-review.png']){const p=fs.readFileSync(path.join(dir,name));assert.equal(p.subarray(0,8).toString('hex'),'89504e470d0a1a0a');assert.equal(p.readUInt32BE(16),720);assert.equal(p.readUInt32BE(20),440);}
console.log(JSON.stringify({triangles:tris,vertices:verts,surfaces:[...surfaces],status:'PASS: structural checks; rig and engine QA not covered'},null,2));
