// Offline, read-only gate for the supplied Iron full helm asset.
// node scripts/check-user-iron-helm.mjs source | runtime
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
const dir='assets/mobile-avatar/tripo/source/';
const source=dir+'iron-full-helm.glb';
const asset='native/assets/generated/equipment/iron-full-helm.glb';
const manifest='native/data/user-iron-helm.json';
const sourceSha='5bc1791400ca66f17ae56fc017f89487cecc43029f7ecd5da92242902f425ce2';
const sha=b=>createHash('sha256').update(b).digest('hex');
function check(ok,msg){if(!ok)throw Error(msg)}
function glb(b){
 check(b.length>=28&&b.toString('ascii',0,4)==='glTF'&&b.readUInt32LE(4)===2&&b.readUInt32LE(8)===b.length,'Bad GLB header');
 const n=b.readUInt32LE(12);check(n>0&&20+n+8<=b.length&&b.toString('ascii',16,20)==='JSON','Bad JSON chunk');
 const j=JSON.parse(b.toString('utf8',20,20+n));
 const start=20+n;check(b.toString('ascii',start+4,start+8)==='BIN\0'&&start+8+b.readUInt32LE(start)===b.length,'Bad BIN chunk');
 check(!j.images?.some(x=>x.uri!==undefined)&&!j.buffers?.some(x=>x.uri!==undefined),'External resources prohibited');
 return j;
}
function triangles(j){
 let total=0;
 for(const p of j.meshes.flatMap(m=>m.primitives)){
  check((p.mode??4)===4,'Not triangles');
  const a=j.accessors[p.indices??p.attributes.POSITION];
  check(Number.isSafeInteger(a.count)&&a.count>0&&a.count%3===0,'Bad triangle count');
  total+=a.count/3;
 }
 return total;
}
const mode=process.argv[2];
if(mode==='source'){
 let bytes;
 try{bytes=await readFile(source)}catch(e){if(e.code!=='ENOENT')throw e;bytes=Buffer.concat([await readFile(source+'.part1'),await readFile(source+'.part2')])}
 check(bytes.length===32634700&&sha(bytes)===sourceSha,'Source checksum or length mismatch');
 const j=glb(bytes);
 check(triangles(j)===4957874,'Unexpected source mesh');
 console.log('Verified exact source',bytes.length,sha(bytes));
}else if(mode==='runtime'){
 const m=JSON.parse(await readFile(manifest,'utf8'));
 check(m.schema===1&&m.status==='approved'&&m.item==='Iron full helm'&&m.rig==='legacy-modular'&&m.source_sha256===sourceSha,'Fit not approved');
 const b=await readFile(asset);check(sha(b)===m.asset_sha256,'Derivative hash mismatch');
 const j=glb(b);
 check(j.meshes.length===1&&j.nodes.filter(x=>x.mesh!==undefined).length===1&&!j.skins?.length&&!j.animations?.length,'Expected one rigid mesh');
 check(!j.extensionsRequired?.length,'Derivative must use standard GLB');
 const t=triangles(j);check(t===m.triangles&&t<=30000,'Triangle budget or manifest mismatch');
 const imageBytes=(j.images??[]).reduce((s,x)=>s+j.bufferViews[x.bufferView].byteLength,0);
 check(imageBytes>0&&imageBytes<=4*1024*1024,'Embedded texture budget');
 check(j.materials?.some(x=>x.pbrMetallicRoughness?.baseColorTexture&&x.pbrMetallicRoughness?.metallicRoughnessTexture&&x.normalTexture),'PBR texture channels missing');
 console.log('Verified derivative metadata and budget',t,imageBytes,sha(b));
}else throw Error('Specify source or runtime');
