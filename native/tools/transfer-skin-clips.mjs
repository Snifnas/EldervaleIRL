import {readFileSync,writeFileSync,statSync} from "node:fs";
import {parseGlb,auditDocument} from "./skin-preflight.mjs";
import {splitGlb,packGlb,transferClips} from "./skin-rig-transfer.mjs";
const [input,output]=process.argv.slice(2);
if(!input||!output){console.error("Usage: node native/tools/transfer-skin-clips.mjs compatible-rig.glb NEW-output.glb");process.exit(2);}
try{
 const manifest=JSON.parse(readFileSync(new URL("../assets/generated/avatar_manifest.json",import.meta.url)));
 const load=f=>{if(statSync(f).size>256*1024*1024)throw Error("File too large");const b=readFileSync(f);const p=parseGlb(b);const r=auditDocument(p.doc,p.binLength,manifest.bones);if(r.issues.length)throw Error(r.issues.join("; "));return splitGlb(b);};
 const a=load(new URL("../assets/generated/avatar.glb",import.meta.url)),b=load(input);
 const {doc,bin}=transferClips(a.doc,a.bin,b.doc,b.bin);
 const out=packGlb(doc,bin),parsed=parseGlb(out),report=auditDocument(parsed.doc,parsed.binLength,manifest.bones);
 if(report.issues.length)throw Error(report.issues.join("; "));
 writeFileSync(output,out,{flag:"wx"});
 console.log("Candidate only: "+report.clips.length+" clips copied; bind weights, weapon contact and visual review still required.");
}catch(e){console.error("Transfer rejected:",e.message);process.exitCode=1;}
