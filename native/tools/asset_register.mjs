// AI4: private registration bundles. Never modifies the checkout or account state.
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,renameSync,rmSync,lstatSync,existsSync,copyFileSync,readdirSync} from "node:fs";
import {resolve,dirname,join} from "node:path";
import {fileURLToPath,pathToFileURL} from "node:url";
import {createHash} from "node:crypto";
import {isDeepStrictEqual as same} from "node:util";
import {parse,geometry,inspectImages,profiles,loadOptimizationPolicy,validateOptimizationMethods} from "./asset_optimize.mjs";
import {skinBoostDetails,validPreviewModel} from "../../shared/skins/wardrobe.mjs";
const root=fileURLToPath(new URL("../../",import.meta.url));
const req=(ok,msg)=>{if(!ok)throw Error(msg)};
const object=x=>x!==null&&typeof x==="object"&&!Array.isArray(x);
const slug=x=>typeof x==="string"&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(x)&&!["constructor","prototype","base-male"].includes(x);
const digest=x=>typeof x==="string"&&/^[0-9a-f]{64}$/.test(x);
const sha=b=>createHash("sha256").update(b).digest("hex");
const kinds=["skin","equipment","enemy","environment","prop"];
const json=(p,cap=4*1024*1024)=>{const s=lstatSync(p);req(s.isFile()&&!s.isSymbolicLink()&&s.size<=cap,"Invalid JSON input");return JSON.parse(readFileSync(p,"utf8"))};
const put=(dir,p,data)=>{const f=join(dir,p);mkdirSync(dirname(f),{recursive:true});writeFileSync(f,JSON.stringify(data,null,2)+"\n")};
const receiptOK=r=>object(r)&&Object.keys(r).length===5&&r.version===1&&slug(r.assetId)&&kinds.includes(r.kind)&&digest(r.sha256)&&Number.isSafeInteger(r.bytes)&&r.bytes>=20&&r.bytes<=200*1024*1024;
const gates={
 skin:["license/provenance","orientation and visual fidelity","native rig, weights, weapon and animation approval","authoritative equipped-skin effects","companion/native final tests"],
 equipment:["license/provenance","exact existing item ID or approved new item","slot, fitting, mask, attachment, icon and both-client acceptance"],
 enemy:["license/provenance","NPC identity, rig and combat profile","spawn rules and performance"],
 environment:["license/provenance","world placement, scale, collision and streaming","visual and performance approval"],
 prop:["license/provenance","semantic identity, attachment/placement and collision","visual and performance approval"]
};
export function authoredSkin(id,source,a){
 req(object(a)&&Object.keys(a).every(k=>["name","rarity","priceGP","boosts","xpBoosts","yaw"].includes(k)),"Unknown authoring field");
 req(typeof a.name==="string"&&a.name.trim()===a.name&&a.name.length>=2&&a.name.length<=64&&!/[\x00-\x1f\x7f<>]/.test(a.name),"Invalid name");
 req(["common","uncommon","rare","epic","legendary","mythic"].includes(a.rarity),"Invalid rarity");
 req(Number.isSafeInteger(a.priceGP)&&a.priceGP>=1&&a.priceGP<=100000000,"Invalid price");
 req([0,90,180,270].includes(a.yaw),"Invalid preview orientation");
 req(object(a.boosts)&&object(a.xpBoosts)&&Object.keys(a.xpBoosts).length<=3,"Invalid modifiers");
 // Use the canonical display allowlist and caps. Reject rather than silently clamp.
 const v=skinBoostDetails({boosts:a.boosts,xpBoosts:a.xpBoosts});
 for(const [input,rows] of [[a.boosts,v.boosts],[a.xpBoosts,v.xpBoosts]]){
  req(Object.keys(input).length===rows.length,"Unknown/zero modifier");
  for(const [key,n] of Object.entries(input))req(typeof n==="number"&&Number.isFinite(n)&&n>0&&Math.abs((rows.find(x=>x.key===key)?.percent??-1)/100-n)<1e-8,"Modifier exceeds cap or precision");
 }
 return {id,name:a.name,rarity:a.rarity,status:"candidate",previewListed:true,nativeModel:"res://assets/generated/skins/"+id+".glb",companionModel:null,combat:{style:"unarmed",weapon:null,shield:null},boosts:structuredClone(a.boosts),xpBoosts:structuredClone(a.xpBoosts),xpRewardEnabled:false,perk:null,unlock:{type:"shop",priceGP:a.priceGP,label:"Purchase in the Skin Shop for "+a.priceGP.toLocaleString("en-US")+" gp"},companionShop:true,assetReview:{sourceSha256:source.sha256,bytes:source.bytes,combatProvisional:true},companionSource:{yaw:a.yaw}};
}
export async function register(candidate,receipt,dest,{repo=root,authoring=null}={}){
 req(receiptOK(receipt),"Invalid queue receipt");
 req(!existsSync(dest),"Registration output already exists");
 const dir=lstatSync(candidate);req(dir.isDirectory()&&!dir.isSymbolicLink(),"Invalid candidate directory");
 const expected=["candidate.json",...profiles.map(p=>p[0]+".glb")].sort();
 req(same(readdirSync(candidate).sort(),expected),"Unexpected candidate files");
 const manifest=json(join(candidate,"candidate.json"));
 req(manifest.schema===1&&manifest.status==="candidate"&&manifest.approved===false&&same(manifest.source,receipt)&&Array.isArray(manifest.outputs)&&manifest.outputs.length===4,"Invalid candidate receipt/status");
 validateOptimizationMethods(manifest,receipt,loadOptimizationPolicy(repo,receipt));
 const verified=[];
 for(const [i,[name,target,cap,byteCap]] of profiles.entries()){
  const m=manifest.outputs[i],file=name+".glb",p=join(candidate,file),s=lstatSync(p);
  req(m?.file===file&&m.target===target&&m.cap===cap&&s.isFile()&&!s.isSymbolicLink()&&s.size===m.bytes&&s.size<=byteCap&&digest(m.sha256),"Invalid candidate file");
  const bytes=readFileSync(p);req(sha(bytes)===m.sha256,"Candidate checksum mismatch");
  const parsed=parse(bytes),g=geometry(parsed.d,parsed.bin,{packed:true}),textures=await inspectImages(parsed.d,parsed.bin);
  req(g.triangles<=cap&&Object.entries(g).every(([k,v])=>same(v,m[k]))&&same(textures,m.textures)&&textures.every(t=>Math.max(t.width,t.height)<=2048),"Candidate geometry or texture mismatch");
  verified.push({file,sha256:m.sha256,bytes:s.size,...g,textures,...(m.method?{method:m.method}:{})});
 }
 req(verified[1].triangles>=verified[2].triangles&&verified[2].triangles>=verified[3].triangles,"LOD order");
 const id=receipt.assetId,kind=receipt.kind;
 const identity={schema:1,source:receipt,outputs:verified,status:"candidate",approved:false,publishAllowed:false,requirements:gates[kind]};
 mkdirSync(dirname(dest),{recursive:true});const scratch=mkdtempSync(join(dirname(dest),".ai4-"));
 try{
  const pathMap=[];
  for(const v of verified){
   const path="native/assets/intake-candidates/"+kind+"/"+id+"/"+v.file;
   const destFile=join(scratch,path);mkdirSync(dirname(destFile),{recursive:true});copyFileSync(join(candidate,v.file),destFile);pathMap.push({file:v.file,path,sha256:v.sha256});
  }
  if(kind==="skin"){
   const sharedPath="shared/skins/catalog-v1.json",nativePath="native/data/skins-v1.json";
   const shared=json(join(repo,sharedPath)),native=json(join(repo,nativePath));
   req(shared.schema===1&&same(shared,native)&&object(shared.skins)&&shared.base==="base-male","Catalogue mirror mismatch");
   const old=Object.hasOwn(shared.skins,id)?shared.skins[id]:null;
   let row;
   if(old){
    req(!authoring&&old.id===id&&old.status==="candidate"&&old.assetReview?.sourceSha256===receipt.sha256&&old.assetReview?.bytes===receipt.bytes,"Existing skin source/status mismatch or metadata override");
    row=structuredClone(old);
   }else{
    req(authoring,"Missing authoring descriptor");
    row=authoredSkin(id,receipt,authoring);
   }
   const v=verified[0],sourcePath="assets/skins/source/"+id+".glb",yaw=row.companionSource?.yaw;
   const preview={file:"skin-"+id+".glb",sha256:v.sha256,bytes:v.bytes,triangles:v.triangles,yaw};
   req(validPreviewModel(id,preview),"Preview budget or orientation mismatch");
   const targetFile=join(scratch,sourcePath);mkdirSync(dirname(targetFile),{recursive:true});copyFileSync(join(candidate,v.file),targetFile);
   // Proposed copies only. Never change current status, entitlement or reward controls.
   row.companionSource={sha256:v.sha256,bytes:v.bytes,yaw};
   row.assetReview={...row.assetReview,sourcePath,combatProvisional:true,automatedCandidate:{sourceSha256:receipt.sha256,outputs:verified.map(({file,sha256,bytes,triangles,method})=>({file,sha256,bytes,triangles,...(method?{method}:{})})),approved:false,registration:"AI4"}};
   shared.skins[id]=row;put(scratch,sharedPath,shared);put(scratch,nativePath,shared);
   identity.binding={kind:"skin",state:"draft",catalogues:[sharedPath,nativePath],sourcePath,preview,existing:!!old,priorRowSha256:old?sha(Buffer.from(JSON.stringify(old))):null,nativeApprovalRequired:true,companionPublicationRequired:true};
  }else{
   req(authoring===null,"Type-specific authoring adapter required");
   identity.binding={kind,state:"unbound",reason:"Type-specific binding not implemented; no runtime paths or catalogue changes"};
  }
  identity.candidatePaths=pathMap;put(scratch,"registration.json",identity);renameSync(scratch,dest);
  return identity;
 }finally{if(existsSync(scratch))rmSync(scratch,{recursive:true,force:true})}
}
if(process.argv[1]&&pathToFileURL(resolve(process.argv[1])).href===import.meta.url){
 try{
  const [candidate,receiptPath,dest]=process.argv.slice(2);req(candidate&&receiptPath&&dest,"Usage: asset_register.mjs candidate receipt.json NEW-output");
  const receipt=json(receiptPath,4096);req(receiptOK(receipt),"Invalid receipt");
  const p=join(root,"native/asset-intake/authoring",receipt.assetId+".json");
  const result=await register(candidate,receipt,dest,{authoring:existsSync(p)?json(p,4096):null});
  console.log("AI4 private registration",receipt.assetId,result.binding.state,"publishAllowed=false");
 }catch(e){console.error("AI4 rejected:",e.message?.split("\n")[0]?.slice(0,200));process.exitCode=1}
}
