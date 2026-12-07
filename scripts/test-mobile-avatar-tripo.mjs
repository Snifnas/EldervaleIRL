import assert from 'node:assert/strict';
import {assetId,validateCatalog,outfit,inspectGLB,previewYaw,fitDistance} from '../mobile-avatar-tripo-contract.mjs';
const a={file:'iron-helm.glb',bytes:100,sha256:'a'.repeat(64),position:[0,0,0],rotation:[0,0,0],scale:[1,1,1],hide:['hair'],provenance:'User Tripo',slot:'head'};
const c=validateCatalog({schema:1,base:null,items:{[assetId('Iron full helm')]:a}});
assert.equal(outfit(c,{head:{name:'Iron full helm',dye:'red'}}).pieces.length,1);
assert.deepEqual(outfit(c,{weapon:{name:'Iron full helm'}}).missing,['Iron full helm']);
assert.throws(()=>validateCatalog({...c,base:{...a,file:'../foo.glb'}}));
assert.throws(()=>validateCatalog({...c,base:{...a,scale:[1,0,1]}}));
assert.throws(()=>inspectGLB(new ArrayBuffer(20)));
const json=Buffer.from(JSON.stringify({asset:{version:'2.0'},buffers:[{uri:'https://example.com/a.bin'}]}));const b=Buffer.alloc(20+json.length);b.writeUInt32LE(0x46546c67);b.writeUInt32LE(2,4);b.writeUInt32LE(b.length,8);b.writeUInt32LE(json.length,12);b.writeUInt32LE(0x4e4f534a,16);json.copy(b,20);assert.throws(()=>inspectGLB(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength)));
console.log('Tripo catalogue identity, transform and local GLB safety checks passed');

assert.equal(previewYaw('front',true),0);
assert.equal(previewYaw('back',true),Math.PI);
assert.equal(previewYaw('front',false),0);
assert.equal(previewYaw('back',false),Math.PI);
assert(Math.cos(previewYaw('front',true))>0 && Math.cos(previewYaw('back',true))<0);
for(const aspect of [.6,1,1.3,2]){const e=[.39,.875,.136],tan=Math.tan(33*Math.PI/360),d=fitDistance(e,tan,aspect);assert(e[0]/((d-e[2])*tan*aspect)<=.82000001);assert(e[1]/((d-e[2])*tan)<=.82000001);assert(d>e[2]);}
