import assert from "node:assert/strict";
import {checkWeights,checkKit,transferExact,requiredClips,loadBase} from "./asset_rig.mjs";
import {parse} from "./asset_optimize.mjs";
const chunks=[],views=[],accessors=[];let size=0;
function add(values,type,componentType=5126){
 const dims={SCALAR:1,VEC3:3,VEC4:4,MAT4:16}[type],width=componentType===5123?2:4,b=Buffer.alloc(values.length*dims*width);
 values.forEach((v,i)=>v.forEach((x,j)=>componentType===5123?b.writeUInt16LE(x,(i*dims+j)*width):b.writeFloatLE(x,(i*dims+j)*width)));
 const padding=(4-size%4)%4;chunks.push(Buffer.alloc(padding),b);size+=padding;const bufferView=views.push({buffer:0,byteOffset:size,byteLength:b.length})-1;size+=b.length;
 return accessors.push({bufferView,type,componentType,count:values.length})-1;
}
const ibm=add(Array.from({length:3},()=>[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]),"MAT4"),pos=add([[0,0,0],[1,0,0],[0,1,0]],"VEC3"),j=add([[0,1,0,0],[1,0,0,0],[2,0,0,0]],"VEC4",5123),w=add([[.5,.5,0,0],[1,0,0,0],[1,0,0,0]],"VEC4"),time=add([[0],[1]],"SCALAR"),motion=add([[0,0,0],[0,.1,0]],"VEC3");
const required=["root","hand_r","hand_l"],combat={style:"unarmed",weapon:null,shield:null};
const d={asset:{version:"2.0"},buffers:[{byteLength:size}],bufferViews:views,accessors,nodes:[{name:"root",children:[1,2]},{name:"hand_r"},{name:"hand_l"},{name:"body",skin:0,mesh:0}],meshes:[{primitives:[{attributes:{POSITION:pos,JOINTS_0:j,WEIGHTS_0:w}}]}],skins:[{joints:[0,1,2],inverseBindMatrices:ibm}],scenes:[{nodes:[0,3]}],scene:0,animations:requiredClips("unarmed").map(name=>({name,channels:[{sampler:0,target:{node:0,path:"translation"}}],samplers:[{input:time,output:motion}]}))};
const bin=Buffer.concat(chunks,size),base={d,bin};const donor={d:structuredClone(d),bin};donor.d.animations=[];donor.d.nodes[1].name="RightHand";
assert.equal(checkWeights(d,bin,required).vertices,3);
const t=transferExact(base,donor,{required,aliases:{RightHand:"hand_r"},combat});assert.equal(t.clips.length,9);assert.equal(parse(t.bytes).d.animations.length,9);assert.equal(donor.d.nodes[1].name,"RightHand");
assert.throws(()=>transferExact(base,donor,{required,combat}));
const bad=structuredClone(donor.d);bad.nodes[1].translation=[1,0,0];assert.throws(()=>transferExact(base,{d:bad,bin},{required,aliases:{RightHand:"hand_r"},combat}),/Rest hierarchy mismatch/);
const weightBad=Buffer.from(bin);weightBad.writeFloatLE(.1,views[accessors[w].bufferView].byteOffset);assert.throws(()=>checkWeights(d,weightBad,required),/weight sum/);
const bindBad=Buffer.from(bin);bindBad.writeFloatLE(0,views[accessors[ibm].bufferView].byteOffset);assert.throws(()=>checkWeights(d,bindBad,required),/bind matrix/);
const jointBad=Buffer.from(bin);jointBad.writeUInt16LE(99,views[accessors[j].bufferView].byteOffset);assert.throws(()=>checkWeights(d,jointBad,required),/joint index/);
const kit=structuredClone(d);kit.nodes.push({name:"SkinWeapon",mesh:0});kit.nodes[1].children=[4];checkKit(kit,{style:"sword",weapon:"Fixture",shield:null});
assert.throws(()=>checkKit(kit,{style:"bow",weapon:"Fixture",shield:null}),/Wrong attachment/);assert.throws(()=>checkKit(kit,combat),/undeclared/);assert.throws(()=>requiredClips("revolver"));
assert.equal(loadBase().required.length,65);
console.log("AI5 exact rig transfer, weights, bind, kit and real base animation identity passed");
