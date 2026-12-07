import {readFileSync,statSync} from "node:fs";
import {createHash} from "node:crypto";
import {parseGlb,auditDocument} from "./skin-preflight.mjs";
const [file,source,license]=process.argv.slice(2);
if(!file||!source?.trim()||!license?.trim()){console.error("Usage: node native/tools/inspect-skin.mjs model.glb 'source/provenance' 'license/usage rights'");process.exit(2);}
try{
 if(statSync(file).size>256*1024*1024)throw Error("GLB exceeds 256 MiB preflight cap");
 const bytes=readFileSync(file);
 const {doc,binLength}=parseGlb(bytes);
 const rig=JSON.parse(readFileSync(new URL("../assets/generated/avatar_manifest.json",import.meta.url)));
 const report=auditDocument(doc,binLength,rig.bones);
 console.log(JSON.stringify({...report,sha256:createHash("sha256").update(bytes).digest("hex"),source,license,provenanceVerified:false},null,2));
 if(report.issues.length)process.exitCode=1;
}catch(e){console.error("Rejected:",e.message);process.exitCode=1;}
