// AI7: approval-bound, deterministic release overlay. No GitHub/Drive credentials or save writes.
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,renameSync,rmSync,lstatSync,existsSync,readdirSync} from "node:fs";
import {resolve,dirname,join} from "node:path";
import {fileURLToPath,pathToFileURL} from "node:url";
import {createHash} from "node:crypto";
import {isDeepStrictEqual as same} from "node:util";
import {parse,geometry,inspectImages,profiles} from "./asset_optimize.mjs";
import {authoredSkin} from "./asset_register.mjs";
import {loadBase,checkWeights,checkKit,verifyClips,requiredClips} from "./asset_rig.mjs";
import {exactBoneMap} from "./skin-rig-transfer.mjs";
import {validPreviewModel} from "../../shared/skins/wardrobe.mjs";
const root=fileURLToPath(new URL("../../",import.meta.url));
export const req=(ok,msg)=>{if(!ok)throw Error(msg)};
export const digest=x=>typeof x==="string"&&/^[0-9a-f]{64}$/.test(x);
export const slug=x=>typeof x==="string"&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(x)&&!["base-male","constructor","prototype","__proto__"].includes(x);
export const revision=x=>typeof x==="string"&&/^[0-9a-f]{40}$/.test(x);
export const sha=b=>createHash("sha256").update(b).digest("hex");
export const gitBlob=b=>createHash("sha1").update("blob "+b.length+"\0").update(b).digest("hex");
export const jsonBytes=x=>Buffer.from(JSON.stringify(x,null,2)+"\n");
const object=x=>x!==null&&typeof x==="object"&&!Array.isArray(x);
const fields=(x,keys)=>object(x)&&same(Object.keys(x).sort(),[...keys].sort());
export const sourceOK=r=>fields(r,["version","assetId","kind","sha256","bytes"])&&r.version===1&&slug(r.assetId)&&r.kind==="skin"&&digest(r.sha256)&&Number.isSafeInteger(r.bytes)&&r.bytes>=20&&r.bytes<=200*1024*1024;
export const readRegular=(p,cap=4*1024*1024)=>{const s=lstatSync(p);req(s.isFile()&&!s.isSymbolicLink()&&s.size>0&&s.size<=cap,"Invalid input file");return readFileSync(p)};
export const readJSON=p=>JSON.parse(readRegular(p).toString("utf8"));
const paths=id=>({mobile:"assets/skins/source/"+id+".glb",native:["lod0","lod1","lod2"].map(n=>"native/assets/skin-candidates/ai7/"+id+"/"+n+".glb"),shared:"shared/skins/catalog-v1.json",mirror:"native/data/skins-v1.json",audit:"native/source-audit.json",manifest:"native/asset-intake/releases/"+id+".json"});
export function validateApproval(a,source){
 req(sourceOK(source)&&fields(a,["schema","assetId","sourceSha256","mobileSha256","nativeSha256","baseAvatarSha256","scope","publicProcessed","visualReviewed","nativeReviewed","license","enableXp"]),"Invalid committed approval");
 req(a.schema===1&&a.assetId===source.assetId&&a.sourceSha256===source.sha256&&digest(a.mobileSha256)&&a.publicProcessed===true&&a.visualReviewed===true&&typeof a.enableXp==="boolean","Approval identity or explicit review missing");
 req(typeof a.license==="string"&&a.license.trim()===a.license&&a.license.length>=8&&a.license.length<=240&&!/[\x00-\x1f\x7f<>]/.test(a.license),"Invalid public license/provenance statement");
 req(["companion","companion-native-candidate"].includes(a.scope),"Unknown release scope");
 if(a.scope==="companion"){
  req(a.nativeSha256===null&&a.baseAvatarSha256===null&&a.nativeReviewed===false,"Unexpected native approval");
 }else req(a.nativeReviewed===true&&digest(a.baseAvatarSha256)&&fields(a.nativeSha256,["lod0","lod1","lod2"])&&Object.values(a.nativeSha256).every(digest),"Missing exact native review hashes");
 return a;
}
export function readContext(repo,id){
 req(slug(id),"Invalid asset ID");
 const source=readJSON(join(repo,"native/asset-intake/queue",id+".json")),approval=readJSON(join(repo,"native/asset-intake/approvals",id+".json"));
 req(source.assetId===id,"Queue identity mismatch");validateApproval(approval,source);
 const p=paths(id),c=readJSON(join(repo,p.shared)),mirror=readJSON(join(repo,p.mirror));
 req(c.schema===1&&c.base==="base-male"&&object(c.skins)&&same(c,mirror),"Catalogue mirror mismatch");
 const old=Object.hasOwn(c.skins,id)?c.skins[id]:null;
 const authorPath=join(repo,"native/asset-intake/authoring",id+".json");
 let row;
 if(old){
  req(old.id===id&&old.status==="candidate"&&old.assetReview?.sourceSha256===source.sha256&&old.assetReview?.bytes===source.bytes&&!old.assetReview?.ai7Release,"Existing skin not eligible or already released");
  req(!existsSync(authorPath),"Existing skin metadata override");row=structuredClone(old);
 }else row=authoredSkin(id,source,readJSON(authorPath));
 req(row.unlock?.type==="shop"&&row.companionShop===true&&row.previewListed===true&&Number.isSafeInteger(row.unlock.priceGP)&&row.unlock.priceGP>0,"Only authored shop candidates supported");
 req(!existsSync(join(repo,p.mobile))&&!existsSync(join(repo,p.mobile+".parts"))&&!existsSync(join(repo,p.manifest))&&p.native.every(x=>!existsSync(join(repo,x))),"Published model/release already exists; replacement requires separate review");
 return {source,approval,c,row,old,p,audit:readJSON(join(repo,p.audit))};
}
async function inspect(bytes,profile){
 const parsed=parse(bytes),g=geometry(parsed.d,parsed.bin,{packed:true}),textures=await inspectImages(parsed.d,parsed.bin);
 req(bytes.length<=profile[3]&&g.triangles<=profile[2]&&textures.every(t=>Math.max(t.width,t.height)<=2048),"Release geometry/texture budget");
 return {...parsed,g,textures};
}
function outputInfo(file,bytes,triangles){return {file,sha256:sha(bytes),bytes:bytes.length,triangles}}
function outputOK(o,profile,file,hash){return fields(o,["file","sha256","bytes","triangles"])&&o.file===file&&o.sha256===hash&&Number.isSafeInteger(o.bytes)&&o.bytes>20&&o.bytes<=profile[3]&&Number.isSafeInteger(o.triangles)&&o.triangles>0&&o.triangles<=profile[2]}
function fileInfo(file,b){return {file,sha256:sha(b),bytes:b.length}}
function updateAudit(audit,files){
 const a=structuredClone(audit);
 req(Array.isArray(a.files)&&new Set(a.files.map(x=>x.path)).size===a.files.length,"Invalid source audit");
 for(const [path,b] of files){
  if(path.startsWith("native/"))continue;
  const entry={path,sha:gitBlob(b),bytes:b.length,domain:"AI7 reviewed optimized skin and catalogue publication"};
  const i=a.files.findIndex(x=>x.path===path);
  if(i>=0)a.files[i]=entry;else a.files.push(entry);
 }
 return a;
}
// Reconstruct the complete expected overlay from current trusted main and measured binary metadata.
// No draft catalogue, release branch script or arbitrary manifest path is trusted.
export function deriveOverlay(ctx,base,release,models){
 const {source,approval,c,row,p}=ctx,id=source.assetId;
 req(revision(base)&&release.schema===1&&release.base===base&&same(release.source,source)&&release.approvalSha256===sha(jsonBytes(approval))&&release.scope===approval.scope&&release.nativeStatus==="candidate"&&Array.isArray(release.outputs),"Release identity mismatch");
 const count=approval.scope==="companion"?1:4;
 req(release.outputs.length===count&&models.size===count,"Unexpected release output count");
 const files=new Map(),entries=[];
 for(let i=0;i<count;i++){
  const path=i===0?p.mobile:p.native[i-1],o=release.outputs[i],hash=i===0?approval.mobileSha256:approval.nativeSha256[profiles[i][0]],b=models.get(path);
  req(Buffer.isBuffer(b)&&outputOK(o,profiles[i],path,hash)&&b.length===o.bytes&&sha(b)===hash,"Release output identity mismatch");
  files.set(path,b);entries.push(o);
 }
 if(count===4)req(entries[1].triangles>=entries[2].triangles&&entries[2].triangles>=entries[3].triangles,"Native LOD order");
 const next=structuredClone(c),r=structuredClone(row),mobile=entries[0],yaw=r.companionSource?.yaw;
 req(validPreviewModel(id,{file:"skin-"+id+".glb",sha256:mobile.sha256,bytes:mobile.bytes,triangles:mobile.triangles,yaw}),"Invalid companion preview");
 r.companionSource={sha256:mobile.sha256,bytes:mobile.bytes,yaw};
 r.xpRewardEnabled=approval.enableXp;
 r.assetReview={...r.assetReview,sourcePath:p.mobile,combatProvisional:true,ai7Release:{schema:1,sourceSha256:source.sha256,approvalSha256:release.approvalSha256,license:approval.license,scope:approval.scope,outputs:entries,baseAvatarSha256:approval.baseAvatarSha256,nativeStatus:"candidate"}};
 // Native ownership, combat, rig and LOD runtime cutover are intentionally unchanged.
 next.skins[id]=r;
 const catalog=jsonBytes(next);files.set(p.shared,catalog);files.set(p.mirror,catalog);
 files.set(p.audit,jsonBytes(updateAudit(ctx.audit,files)));
 return files;
}
export function verifyOverlay(ctx,base,manifest,actual){
 req(fields(manifest,["schema","base","source","approvalSha256","scope","nativeStatus","outputs","files"]),"Unexpected release manifest fields");
 const p=ctx.p,modelPaths=ctx.approval.scope==="companion"?[p.mobile]:[p.mobile,...p.native],models=new Map(modelPaths.map(x=>[x,actual.get(x)]));
 const expected=deriveOverlay(ctx,base,manifest,models);
 req(actual.size===expected.size&&Array.isArray(manifest.files)&&same(manifest.files,[...expected].map(([f,b])=>fileInfo(f,b))),"Release manifest file set mismatch");
 for(const [f,b] of expected)req(Buffer.isBuffer(actual.get(f))&&actual.get(f).equals(b),"Unreviewed release change");
 return expected;
}
export async function prepareRelease(bundle,rigDir,dest,{repo=root,base,id}={}){
 req(!existsSync(dest)&&revision(base),"Release output exists or invalid base");
 const ctx=readContext(repo,id),{source,approval,p,old}=ctx,reg=readJSON(join(bundle,"registration.json"));
 req(reg.schema===1&&reg.status==="candidate"&&reg.approved===false&&reg.publishAllowed===false&&same(reg.source,source)&&reg.binding?.kind==="skin"&&reg.binding.state==="draft"&&reg.binding.sourcePath===p.mobile&&reg.binding.priorRowSha256===(old?sha(Buffer.from(JSON.stringify(old))):null),"Stale or invalid registration");
 const mobile=readRegular(join(bundle,p.mobile),profiles[0][3]),m=await inspect(mobile,profiles[0]);
 req(sha(mobile)===approval.mobileSha256&&reg.binding.preview?.sha256===approval.mobileSha256&&reg.outputs?.[0]?.sha256===approval.mobileSha256&&reg.outputs[0].bytes===mobile.length&&reg.outputs[0].triangles===m.g.triangles,"Mobile review checksum/geometry mismatch");
 const models=new Map([[p.mobile,mobile]]),outputs=[outputInfo(p.mobile,mobile,m.g.triangles)];
 if(approval.scope==="companion-native-candidate"){
  const report=readJSON(join(rigDir,"rig.json")),baseRig=loadBase(repo);
  req(report.schema===1&&same(report.source,source)&&report.status==="exact-rig-candidate"&&report.approved===false&&report.publishAllowed===false&&report.baseSha256===approval.baseAvatarSha256&&baseRig.sha256===approval.baseAvatarSha256&&Array.isArray(report.outputs)&&report.outputs.length===3,"Native rig review missing or stale");
  const kitPath=join(repo,"native/asset-intake/rig-kits",id+".json"),kit=readJSON(kitPath);
  req(kit.sourceSha256===source.sha256&&same(kit.combat,report.combat),"Native kit descriptor mismatch");
  const baseWeights=checkWeights(baseRig.d,baseRig.bin,baseRig.required);
  for(let i=1;i<4;i++){
   const name=profiles[i][0],b=readRegular(join(rigDir,name+".glb"),profiles[i][3]),parsed=await inspect(b,profiles[i]),o=report.outputs[i-1];
   req(o.file===name+".glb"&&o.sha256===approval.nativeSha256[name]&&sha(b)===o.sha256&&b.length===o.bytes&&parsed.g.triangles===o.triangles,"Native reviewed LOD identity mismatch");
   const weights=checkWeights(parsed.d,parsed.bin,baseRig.required);exactBoneMap(baseRig.d,parsed.d);
   req(weights.names.length===baseWeights.names.length&&weights.names.every(n=>baseWeights.binds.has(n)&&weights.binds.get(n).every((v,k)=>Math.abs(v-baseWeights.binds.get(n)[k])<=1e-4)),"Native bind mismatch");
   checkKit(parsed.d,kit.combat);req(same(verifyClips(parsed.d,parsed.bin,requiredClips(kit.combat.style)),o.clips),"Native clip report mismatch");
   models.set(p.native[i-1],b);outputs.push(outputInfo(p.native[i-1],b,parsed.g.triangles));
  }
 }
 const release={schema:1,base,source,approvalSha256:sha(jsonBytes(approval)),scope:approval.scope,nativeStatus:"candidate",outputs};
 const files=deriveOverlay(ctx,base,release,models);release.files=[...files].map(([f,b])=>fileInfo(f,b));
 verifyOverlay(ctx,base,release,files);
 mkdirSync(dirname(dest),{recursive:true});const scratch=mkdtempSync(join(dirname(dest),".ai7-"));
 try{
  for(const [f,b] of [...files,[p.manifest,jsonBytes(release)]]){const path=join(scratch,f);mkdirSync(dirname(path),{recursive:true});writeFileSync(path,b,{flag:"wx"})}
  renameSync(scratch,dest);return release;
 }finally{if(existsSync(scratch))rmSync(scratch,{recursive:true,force:true})}
}
// Read-only acceptance of already staged/released files. No private sources required.
export async function verifyPublishedReleases(repo=root){
 const dir=join(repo,"native/asset-intake/releases");
 if(!existsSync(dir))return 0;
 const c=readJSON(join(repo,"shared/skins/catalog-v1.json"));
 req(same(c,readJSON(join(repo,"native/data/skins-v1.json"))),"Published catalogue mirror mismatch");
 let count=0;
 for(const name of readdirSync(dir).sort()){
  req(name.endsWith(".json")&&slug(name.slice(0,-5)),"Unexpected release receipt");
  const id=name.slice(0,-5),p=paths(id),r=readJSON(join(dir,name)),source=r.source;
  req(sourceOK(source)&&source.assetId===id&&revision(r.base)&&r.schema===1&&r.nativeStatus==="candidate","Invalid release receipt");
  const approval=validateApproval(readJSON(join(repo,"native/asset-intake/approvals",name)),source);
  req(r.scope===approval.scope&&r.approvalSha256===sha(jsonBytes(approval)),"Published approval mismatch");
  const row=c.skins[id],review=row?.assetReview?.ai7Release;
  req(row?.id===id&&row.status==="candidate"&&review?.approvalSha256===r.approvalSha256&&same(review.outputs,r.outputs)&&row.companionSource?.sha256===approval.mobileSha256&&row.companionSource?.bytes===r.outputs[0]?.bytes,"Published catalogue does not identify reviewed model");
  const n=approval.scope==="companion"?1:4;
  req(r.outputs.length===n,"Incomplete reviewed model set");
  for(let i=0;i<n;i++){
   const path=i===0?p.mobile:p.native[i-1],o=r.outputs[i],hash=i===0?approval.mobileSha256:approval.nativeSha256[profiles[i][0]],b=readRegular(join(repo,path),profiles[i][3]),g=await inspect(b,profiles[i]);
   req(outputOK(o,profiles[i],path,hash)&&sha(b)===hash&&b.length===o.bytes&&g.g.triangles===o.triangles,"Published GLB does not match review");
   if(i>0){
    const kit=readJSON(join(repo,"native/asset-intake/rig-kits",name));
    req(kit.sourceSha256===source.sha256,"Published kit source mismatch");
    checkWeights(g.d,g.bin);checkKit(g.d,kit.combat);verifyClips(g.d,g.bin,requiredClips(kit.combat.style));
   }
  }
  count++;
 }
 return count;
}
export const releaseManifestPath=id=>{req(slug(id),"Invalid asset ID");return paths(id).manifest};
if(process.argv[1]&&pathToFileURL(resolve(process.argv[1])).href===import.meta.url){
 try{
  if(process.argv[2]==="--verify-published"){console.log("AI7 reviewed published asset sets verified:",await verifyPublishedReleases());}
  else {
  const [bundle,rig,dest,id,base]=process.argv.slice(2);
  req(bundle&&rig&&dest&&slug(id)&&revision(base),"Usage: asset_promote.mjs registration rig NEW-overlay id base");
  const r=await prepareRelease(bundle,rig,dest,{id,base});console.log("AI7 reviewed overlay ready",id,r.scope,"nativeStatus=candidate");
  }
 }catch(e){console.error("AI7 blocked:",String(e.message).split("\n")[0].slice(0,200));process.exitCode=1}
}
