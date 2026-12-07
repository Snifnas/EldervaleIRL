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

import {verifySharedSkin,maskBaseTriangles} from '../mobile-avatar-shared-skin.mjs';
const m={elements:[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]};
const makeSkin=(name='Spine')=>({isSkinnedMesh:true,bindMatrix:m,matrixWorld:m,skeleton:{bones:[{name,matrixWorld:m}],boneInverses:[m]}});
const base=makeSkin(),piece=makeSkin();
assert.equal(verifySharedSkin(base,piece),base.skeleton);
assert.throws(()=>verifySharedSkin(base,makeSkin('Head')));
assert.throws(()=>verifySharedSkin(base,{...piece,bindMatrix:{elements:m.elements.map((x,i)=>i===12?1:x)}}));
const rigBase={...a,file:'male-rigged.glb',hide:[]};
const custom={...a,file:'eldervale-cuirass-companion.glb',slot:'body',hide:[],skin:'shared',baseSha256:rigBase.sha256,coverage:{node:'body',indexCount:12,triangles:[0,2]}};
const bronze=assetId('Bronze platebody');
const registered=validateCatalog({schema:1,base:rigBase,items:{[bronze]:custom}});
assert.equal(outfit(registered,{body:{name:'Bronze platebody'},head:{name:'Iron full helm'}}).pieces[0].slot,'body');
assert.deepEqual(outfit(registered,{head:{name:'Iron full helm'}}).missing,['Iron full helm']);
assert.equal(outfit(registered,{}).pieces.length,0);
for(const invalid of [{...custom,hide:['body']},{...custom,baseSha256:'b'.repeat(64)},{...custom,coverage:null},{...custom,coverage:{node:'body',indexCount:3,triangles:[0]}}])assert.throws(()=>validateCatalog({...registered,items:{[bronze]:invalid}}));
let geometry={index:{count:12,getX:i=>i},groups:[],clone(){return {...this,clearGroups(){},setIndex(i){this.kept=i}}},dispose(){}};
const body={isSkinnedMesh:true,geometry};const root={getObjectByName:()=>body};
assert.throws(()=>maskBaseTriangles(root,[{node:'body',indexCount:12,triangles:[4]}]));
assert.equal(body.geometry,geometry);
maskBaseTriangles(root,[custom.coverage,{node:'body',indexCount:12,triangles:[2]}]);
assert.deepEqual(body.geometry.kept,[3,4,5,9,10,11]);
console.log('Shared-skin and exact-slot coverage contract checks passed');

const rigid={...custom,slot:'head',file:'iron-full-helm.glb',skin:'rigid',bone:'mixamorig:Head'};
const iron=assetId('Iron full helm');const rigidCatalog=validateCatalog({schema:1,base:rigBase,dyes:{red:'#ff0000'},items:{[iron]:rigid}});
assert.equal(outfit(rigidCatalog,{head:{name:'Iron full helm',dye:'red'}}).pieces[0].dye,'#ff0000');assert.deepEqual(outfit(rigidCatalog,{}).pieces,[]);assert.throws(()=>validateCatalog({...rigidCatalog,items:{[iron]:{...rigid,bone:'mixamorig:Neck'}}}));assert.throws(()=>validateCatalog({...rigidCatalog,items:{[iron]:{...rigid,coverage:null}}}));console.log('Rigid head fitting and dye contract checks passed');

// Keep the wearer-specific Iron helm fit synchronized with its published catalogue.
import {readFileSync} from 'node:fs';
const liveHelm=JSON.parse(readFileSync(new URL('../assets/mobile-avatar/tripo/catalog.json',import.meta.url),'utf8')).items[iron];
const fittedHelm=JSON.parse(readFileSync(new URL('../assets/mobile-avatar/tripo/equipment-candidates.json',import.meta.url),'utf8')).items[iron];
assert.deepEqual(fittedHelm.companion.fit,{position:liveHelm.position,rotation:liveHelm.rotation,scale:liveHelm.scale,bone:liveHelm.bone});
assert.deepEqual(liveHelm.scale,[0.3361058005307925,0.30893128899851563,0.31465223879478443]);
assert.deepEqual(liveHelm.position,[-0.005322257300802008,1.6094353976705984,0.017877925013625527]);
assert.equal(liveHelm.bone,'mixamorig:Head');
assert.deepEqual(liveHelm.coverage,fittedHelm.coverage.companion);
console.log('Iron full helm tightened fit and matching publication metadata verified');
