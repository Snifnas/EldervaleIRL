import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {inspectGLB} from '../mobile-avatar-tripo-contract.mjs';
export const MASTER_HASH='95db352f1ce72394379f7f0a2a3c541cc8b956a84f12d0eec0c77b8dc9aa9d5a';
export const MASTER_BYTES=31774492;
export const RIGGED_HASH='358d89a0bc90cd4c2a97976cd7022c64fd44c8a40bda6a7c4b9d1ab5cb830ae2';
export const RIGGED_BYTES=8780932;
export async function loadTripoMale(dir='assets/mobile-avatar/tripo/source/'){
 const read=async n=>{try{return await readFile(dir+n)}catch(e){if(e.code==='ENOENT')return null;throw e}};
 const rigged=await read('male-rigged.glb');
 if(rigged){
  if(rigged.length!==RIGGED_BYTES||createHash('sha256').update(rigged).digest('hex')!==RIGGED_HASH)throw Error('Tripo rigged source checksum mismatch');
  const j=inspectGLB(rigged.buffer.slice(rigged.byteOffset,rigged.byteOffset+rigged.byteLength),{allowSkin:true});
  if(j.skins?.[0]?.joints.length!==65||j.accessors[j.meshes[0].primitives[0].indices].count!==54780)throw Error('Unexpected Tripo rigged source topology');
  const s=1.75/0.9788584412421009;
  return {bytes:rigged,entry:{file:'male-rigged.glb',bytes:RIGGED_BYTES,sha256:RIGGED_HASH,rotation:[0,0,0],position:[0.0000411331332,-0.000122129145*s,-0.0000000430997145],scale:[s,s,s],hide:[],provenance:'User-supplied Tripo Pro retopologized Mixamo base, checksum verified, rest pose +Z forward'}};
 }
 const single=await read('male.glb'),a=await read('male.glb.part01'),b=await read('male.glb.part02');
 if(!single&&!a&&!b)return null;
 if(!single&&(!a||!b)){console.warn('Tripo male upload incomplete; legacy remains until both parts are present');return null}
 const bytes=single||Buffer.concat([a,b]);
 if(bytes.length!==MASTER_BYTES||createHash('sha256').update(bytes).digest('hex')!==MASTER_HASH)throw Error('Tripo male source checksum mismatch');
 const j=inspectGLB(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength));
 const pos=j.accessors[j.meshes[0].primitives[0].attributes.POSITION];
 const s=1.75/(pos.max[1]-pos.min[1]),mid=pos.min.map((x,i)=>(x+pos.max[i])/2);
 return {bytes,entry:{file:'male-original.glb',bytes:MASTER_BYTES,sha256:MASTER_HASH,rotation:[0,Math.PI/2,0],position:[-mid[2]*s,-pos.min[1]*s,mid[0]*s],scale:[s,s,s],hide:[],provenance:'User-supplied Tripo Pro original, source SHA256 verified; front direction provisional'}};
}
