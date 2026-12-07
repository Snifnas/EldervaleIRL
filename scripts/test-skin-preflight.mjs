import assert from "node:assert/strict";
import {auditDocument,parseGlb} from "../native/tools/skin-preflight.mjs";
const valid={"asset":{"version":"2.0"},"buffers":[{"byteLength":36}],"bufferViews":[{"buffer":0,"byteLength":36}],"accessors":[{"bufferView":0,"count":3,"type":"VEC3","min":[0,0,0],"max":[1,1,1]}],"meshes":[{"primitives":[{"attributes":{"POSITION":0}}]}],"nodes":[{"mesh":0}]};
function glb(doc){const json=Buffer.from(JSON.stringify(doc));const pad=Buffer.alloc(Math.ceil(json.length/4)*4,32);json.copy(pad);const b=Buffer.alloc(28+pad.length+36);b.writeUInt32LE(0x46546c67,0);b.writeUInt32LE(2,4);b.writeUInt32LE(b.length,8);b.writeUInt32LE(pad.length,12);b.writeUInt32LE(0x4e4f534a,16);pad.copy(b,20);b.writeUInt32LE(36,20+pad.length);b.writeUInt32LE(0x004e4942,24+pad.length);return b;}
const b=glb(valid), parsed=parseGlb(b);assert.deepEqual(parsed.doc,valid);
const r=auditDocument(parsed.doc,parsed.binLength,["root"]);assert.equal(r.status,"candidate");assert.equal(r.approved,false);assert.equal(r.triangles,1);assert.equal(r.skinnedNodes,0);
for(const d of [{...valid,buffers:[{byteLength:36,uri:"external.bin"}]},{...valid,bufferViews:[{buffer:0,byteLength:37}]},{...valid,extensionsRequired:["KHR_draco_mesh_compression"]},{...valid,nodes:[{mesh:0,skin:0}]}])assert.equal(auditDocument(d,36,[]).status,"rejected");
assert.throws(()=>parseGlb(b.subarray(0,b.length-1)));
console.log("SK2 preflight fixture passed");
