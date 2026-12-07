// Offline candidates only. Never changes the live catalogue or original model.
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,rmSync,statSync,renameSync,existsSync} from "node:fs";
import {resolve,join,dirname} from "node:path";
import {fileURLToPath} from "node:url";
import {execFileSync} from "node:child_process";
import {createHash} from "node:crypto";
import {parseGlb,auditDocument} from "./skin-preflight.mjs";
const root=fileURLToPath(new URL("../../",import.meta.url));
const sha=b=>createHash("sha256").update(b).digest("hex");
const [input,out,source,license]=process.argv.slice(2);
if(!input||!out||!source?.trim()||!license?.trim()){
 console.error('Usage: node native/tools/process-skin.mjs input.glb NEW-output-folder "source" "usage rights"');process.exit(2);
}
const dest=resolve(out),file=resolve(input);let scratch;
try{
 if(existsSync(dest))throw Error("Output folder must not already exist");
 if(statSync(file).size>256*1024*1024)throw Error("Input exceeds 256 MiB");
 const base=JSON.parse(readFileSync(join(root,"native/assets/generated/avatar_manifest.json")));
 const audit=b=>{const x=parseGlb(b);const r=auditDocument(x.doc,x.binLength,base.bones);if(r.issues.length)throw Error(r.issues.join("; "));return r};
 const original=readFileSync(file),before=audit(original);
 mkdirSync(dirname(dest),{recursive:true});scratch=mkdtempSync(join(dirname(dest),".skin-candidate-"));
 const cli=join(root,"node_modules/gltfpack/cli.js"),lods=[];
 for(const [name,target] of [["lod0",50000],["lod1",22000],["lod2",9000]]){
  const output=join(scratch,name+".glb");
  if(before.triangles<=target)writeFileSync(output,original);
  else execFileSync(process.execPath,[cli,"-i",file,"-o",output,"-noq","-kn","-ke","-km","-si",String(target/before.triangles),"-se","0.035","-sp","-af","24"],{timeout:120000,stdio:"pipe"});
  const bytes=readFileSync(output),after=audit(bytes);
  if(after.skinnedNodes===0&&before.skinnedNodes>0)throw Error("Packing lost all skinned meshes");
  if(after.missingBaseBones.some(b=>!before.missingBaseBones.includes(b)))throw Error("Packing lost a base bone");
  if(before.clips.some(c=>!after.clips.includes(c)))throw Error("Packing lost an animation");
  lods.push({file:name+".glb",sha256:sha(bytes),bytes:bytes.length,target,withinTarget:after.triangles<=target,...after});
 }
 writeFileSync(join(scratch,"candidate.json"),JSON.stringify({schema:1,status:"candidate",approved:false,source,license,provenanceVerified:false,inputSha256:sha(original),before,lods,remaining:["texture budget","vertex weights and bind poses","weapon/shield alignment","animation review","render and performance review"]},null,2)+"\n");
 renameSync(scratch,dest);scratch=undefined;console.log("Candidate written: "+dest);
}catch(e){console.error("Skin processing failed: "+e.message);process.exitCode=1;}
finally{if(scratch)rmSync(scratch,{recursive:true,force:true});}
