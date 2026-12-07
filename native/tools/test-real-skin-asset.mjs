import assert from "node:assert/strict";
import {readFileSync,mkdtempSync,rmSync} from "node:fs";
import {join} from "node:path";
import {tmpdir} from "node:os";
import {execFileSync} from "node:child_process";
import {parseGlb} from "./skin-preflight.mjs";
import {splitGlb,transferClips,packGlb} from "./skin-rig-transfer.mjs";
const path="native/assets/generated/avatar.glb";
const source=readFileSync(path),{doc,bin}=splitGlb(source);
const clone=structuredClone(doc);clone.animations=[];
const result=transferClips(doc,bin,clone,bin);
const roundtrip=parseGlb(packGlb(result.doc,result.bin));
assert.deepEqual(roundtrip.doc.animations.map(a=>a.name),doc.animations.map(a=>a.name));
assert.deepEqual(roundtrip.doc.skins,doc.skins);
assert.deepEqual(roundtrip.doc.meshes,doc.meshes);
console.log("SK2 real base clip transfer passed");
const scratch=mkdtempSync(join(tmpdir(),"eldervale-skin-"));
try {
 const output=join(scratch,"candidate");
 execFileSync(process.execPath,["native/tools/process-skin.mjs",path,output,"Repository base avatar fixture","Recorded CC0"],{stdio:"inherit",timeout:360000});
 const r=JSON.parse(readFileSync(join(output,"candidate.json")));
 assert.equal(r.approved,false);assert.equal(r.lods.length,3);
 for(const l of r.lods){assert.equal(l.approved,false);assert(l.triangles>0);assert(l.skinnedNodes>0);assert.equal(l.missingBaseBones.length,0);}
 console.log("SK2 real base candidate processor passed");
} finally {rmSync(scratch,{recursive:true,force:true});}
