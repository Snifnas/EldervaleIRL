import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {inspectGLB} from '../mobile-avatar-tripo-contract.mjs';
export const MASTER_HASH='95db352f1ce72394379f7f0a2a3c541cc8b956a84f12d0eec0c77b8dc9aa9d5a';
export const MASTER_BYTES=31774492;
export async function loadTripoMale(dir='assets/mobile-avatar/tripo/source/'){
 const read=async n=>{try{return await readFile(dir+n)}catch(e){if(e.code==='ENOENT')return null;throw e}};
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
