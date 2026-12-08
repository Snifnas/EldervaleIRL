// AI5: actual exact-rest animation transfer, never an automatic approval.
import {readFileSync,writeFileSync,lstatSync,existsSync,mkdirSync,mkdtempSync,renameSync,rmSync} from "node:fs";
import {resolve,dirname,join} from "node:path";
import {fileURLToPath,pathToFileURL} from "node:url";
import {createHash} from "node:crypto";
import {isDeepStrictEqual as same} from "node:util";
import {parse,encode,geometry,inspectImages,profiles} from "./asset_optimize.mjs";
import {exactBoneMap,transferClips} from "./skin-rig-transfer.mjs";
const root=fileURLToPath(new URL("../../",import.meta.url));
const sha=b=>createHash("sha256").update(b).digest("hex");
const req=(ok,msg)=>{if(!ok)throw Error(msg)};
const idx=(a,i)=>Number.isSafeInteger(i)&&i>=0&&i<a.length;
const finite=xs=>Array.isArray(xs)&&xs.every(Number.isFinite);
const object=x=>x!==null&&typeof x==="object"&&!Array.isArray(x);
const styles={unarmed:"Unarmed",sword:"Sword",bow:"Bow",staff:"Cast",dagger:"Dagger",axe:"Axe",greatsword:"Greatsword",hammer:"Hammer",polearm:"Polearm",crossbow:"Crossbow",scythe:"Scythe"};
const core=["root","pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"];
const json=(p,cap=4*1024*1024)=>{const s=lstatSync(p);req(s.isFile()&&!s.isSymbolicLink()&&s.size<=cap,"Invalid JSON input");return JSON.parse(readFileSync(p,"utf8"))};
export function requiredClips(style){
 req(Object.hasOwn(styles,style),"Unsupported combat animation archetype");
 const a=styles[style];return ["Idle","Walk","Run","Guard","Dodge","Hit",a,a+"_Special",style==="sword"?"Heavy":a+"_Heavy"];
}
function parents(d){
 const p=new Map(),nodes=d.nodes??[];
 for(const [i,n] of nodes.entries())for(const c of n.children??[]){
  req(idx(nodes,c)&&!p.has(c),"Invalid/multiple node parents");p.set(c,i);
 }
 for(let i=0;i<nodes.length;i++){
  const seen=new Set();for(let x=i;x!==undefined;x=p.get(x)){req(!seen.has(x),"Cyclic hierarchy");seen.add(x)}
 }
 return p;
}
function accessor(d,bin,i,type,allowed){
 const a=d.accessors?.[i],dims={SCALAR:1,VEC3:3,VEC4:4,MAT4:16},widths={5121:1,5123:2,5126:4};
 req(a&&a.type===type&&allowed.includes(a.componentType)&&!a.sparse&&Number.isSafeInteger(a.count)&&a.count>0&&a.count<=1000000,"Unsupported rig accessor");
 const v=d.bufferViews?.[a.bufferView],n=dims[type],w=widths[a.componentType],stride=v?.byteStride??n*w,start=(v?.byteOffset??0)+(a.byteOffset??0);
 req(v?.buffer===0&&!v.extensions&&Number.isSafeInteger(start)&&start>=0&&Number.isSafeInteger(stride)&&stride>=n*w&&Number.isSafeInteger(v.byteLength)&&start+(a.count-1)*stride+n*w<=(v.byteOffset??0)+v.byteLength&&start+(a.count-1)*stride+n*w<=bin.length,"Rig accessor range");
 const read=a.componentType===5121?"readUInt8":a.componentType===5123?"readUInt16LE":"readFloatLE";
 const divisor=a.normalized?(a.componentType===5121?255:a.componentType===5123?65535:1):1;
 return {a,count:a.count,at:k=>Array.from({length:n},(_,c)=>bin[read](start+k*stride+c*w)/divisor)};
}
function determinant(m){
 // Affine inverse bind matrices are column-major.
 return m[0]*(m[5]*m[10]-m[9]*m[6])-m[4]*(m[1]*m[10]-m[9]*m[2])+m[8]*(m[1]*m[6]-m[5]*m[2]);
}
export function checkWeights(d,bin,required=core){
 req(d.skins?.length===1,"Exactly one skin required");
 const skin=d.skins[0],nodes=d.nodes??[],joints=skin.joints;
 req(Array.isArray(joints)&&joints.length>0&&joints.length<=256&&new Set(joints).size===joints.length&&joints.every(i=>idx(nodes,i)),"Invalid joint list");
 const names=joints.map(i=>nodes[i].name);
 req(names.every(n=>typeof n==="string"&&n.length>0)&&new Set(names).size===names.length&&required.every(n=>names.includes(n)),"Missing or ambiguous required joints");
 const ibm=accessor(d,bin,skin.inverseBindMatrices,"MAT4",[5126]);
 req(ibm.count===joints.length&&!ibm.a.normalized,"Inverse bind count");
 const binds=new Map();
 for(let i=0;i<joints.length;i++){
  const m=ibm.at(i);req(finite(m)&&Math.abs(determinant(m))>1e-10&&Math.abs(m[3])+Math.abs(m[7])+Math.abs(m[11])<1e-5&&Math.abs(m[15]-1)<1e-5,"Invalid inverse bind matrix");binds.set(names[i],m);
 }
 parents(d);let vertices=0,bodies=0;
 for(const n of nodes){
  if(n.skin===undefined)continue;
  req(n.skin===0&&idx(d.meshes??[],n.mesh),"Invalid skinned mesh");
  bodies++;
  for(const p of d.meshes[n.mesh].primitives){
   req(p.attributes.JOINTS_1===undefined&&p.attributes.WEIGHTS_1===undefined,"More than four influences require review");
   const j=accessor(d,bin,p.attributes.JOINTS_0,"VEC4",[5121,5123]),w=accessor(d,bin,p.attributes.WEIGHTS_0,"VEC4",[5121,5123,5126]),pos=d.accessors[p.attributes.POSITION];
   req(!j.a.normalized&&(w.a.componentType===5126?!w.a.normalized:w.a.normalized===true)&&j.count===w.count&&j.count===pos.count,"Invalid weight format/count");
   vertices+=j.count;req(vertices<=1000000,"Rig vertex budget");
   for(let i=0;i<j.count;i++){const js=j.at(i),ws=w.at(i);req(js.every(x=>Number.isInteger(x)&&x>=0&&x<joints.length)&&ws.every(x=>Number.isFinite(x)&&x>=0&&x<=1)&&Math.abs(ws.reduce((a,b)=>a+b,0)-1)<=0.02,"Invalid joint index or weight sum")}
  }
 }
 req(bodies>0&&vertices>0,"No weighted body");
 return {names,binds,vertices,bodies};
}
export function applyAliases(d,aliases,required){
 const out=structuredClone(d);req(object(aliases)&&Object.keys(aliases).length<=256,"Invalid joint aliases");
 const names=new Set((out.skins??[]).flatMap(s=>s.joints.map(i=>out.nodes[i].name)));
 const values=Object.values(aliases);
 req(new Set(values).size===values.length&&Object.entries(aliases).every(([k,v])=>names.has(k)&&required.includes(v)),"Invalid or duplicate joint alias");
 for(const i of out.skins[0]?.joints??[]){const n=out.nodes[i];if(Object.hasOwn(aliases,n.name))n.name=aliases[n.name]}
 return out;
}
export function checkKit(d,combat){
 req(object(combat)&&Object.hasOwn(combat,"weapon")&&Object.hasOwn(combat,"shield")&&Object.hasOwn(styles,combat.style),"Unsupported combat kit");
 req((combat.style==="unarmed")===(combat.weapon===null),"Weapon/style mismatch");
 const p=parents(d),nodes=d.nodes??[],joints=new Set(d.skins[0]?.joints??[]);
 function check(name,declared,allowed){
  const found=nodes.map((n,i)=>n.name===name?i:-1).filter(i=>i>=0);
  req(found.length===(declared===null?0:1),"Missing or undeclared "+name);
  if(declared===null)return;
  req(typeof declared==="string"&&declared.length>0,"Invalid declared kit");
  const i=found[0],n=nodes[i];req(n.skin===undefined&&idx(d.meshes??[],n.mesh),"Kit must be separate rigid mesh");
  for(let x=p.get(i);x!==undefined;x=p.get(x)){if(joints.has(x)){req(allowed.includes(nodes[x].name),"Wrong attachment bone");return}}
  throw Error("Kit missing joint ancestry");
 }
 check("SkinWeapon",combat.weapon,combat.style==="bow"?["hand_l"]:["hand_r"]);
 check("SkinShield",combat.shield,["lowerarm_l","hand_l"]);
}
export function verifyClips(d,bin,roles){
 const clips=d.animations??[],names=new Set(),joints=new Set(d.skins[0]?.joints??[]);
 for(const c of clips){
  req(typeof c.name==="string"&&c.name&&!names.has(c.name)&&Array.isArray(c.channels)&&c.channels.length>0&&Array.isArray(c.samplers),"Invalid animation");
  names.add(c.name);let duration=0;const targets=new Set();
  for(const ch of c.channels){
   const t=ch.target,s=c.samplers[ch.sampler];
   req(t&&joints.has(t.node)&&["translation","rotation","scale"].includes(t.path)&&s&&!targets.has(t.node+":"+t.path),"Invalid animation target");
   targets.add(t.node+":"+t.path);
   const times=accessor(d,bin,s.input,"SCALAR",[5126]),values=accessor(d,bin,s.output,t.path==="rotation"?"VEC4":"VEC3",[5126]),mode=s.interpolation??"LINEAR";
   req(["LINEAR","STEP","CUBICSPLINE"].includes(mode)&&values.count===times.count*(mode==="CUBICSPLINE"?3:1),"Invalid animation sampler");
   let prior=-1;
   for(let i=0;i<times.count;i++){const time=times.at(i)[0];req(Number.isFinite(time)&&time>=0&&time>prior,"Invalid animation time");prior=time}
   for(let i=0;i<values.count;i++)req(finite(values.at(i)),"Invalid animation value");
   duration=Math.max(duration,prior);
  }req(duration>0,"Empty animation duration");
 }
 req(roles.every(n=>names.has(n)),"Missing combat/locomotion clips");return [...names].sort();
}
export function transferExact(base,donor,{required,aliases={},combat}){
 const d=applyAliases(donor.d,aliases,required),roles=requiredClips(combat.style);
 const a=checkWeights(base.d,base.bin,required),b=checkWeights(d,donor.bin,required);
 req(a.names.length===b.names.length&&a.names.every(n=>b.names.includes(n)),"Rig joint set mismatch");
 exactBoneMap(base.d,d);
 // Conservative: equal bind matrices are needed for direct local-space clip reuse.
 for(const n of a.names)req(a.binds.get(n).every((v,i)=>Math.abs(v-b.binds.get(n)[i])<=1e-4),"Inverse bind mismatch");
 checkKit(d,combat);verifyClips(base.d,base.bin,roles);
 const result=transferClips(base.d,base.bin,d,donor.bin);
 checkWeights(result.doc,result.bin,required);checkKit(result.doc,combat);
 const clips=verifyClips(result.doc,result.bin,roles);
 return {bytes:encode(result.doc,result.bin),clips,vertices:b.vertices};
}
export function loadBase(repo=root){
 const manifest=json(join(repo,"native/assets/generated/avatar_manifest.json"));
 const path=join(repo,"native/assets/generated/avatar.glb"),s=lstatSync(path);req(s.isFile()&&s.size<=64*1024*1024,"Invalid base avatar file");
 const bytes=readFileSync(path);req(sha(bytes)===manifest.outputSha256&&Array.isArray(manifest.bones)&&manifest.bones.length===65&&core.every(n=>manifest.bones.includes(n)),"Base avatar identity mismatch");
 const b=parse(bytes);req(Object.values(styles).every((_,i)=>requiredClips(Object.keys(styles)[i]).every(n=>b.d.animations?.some(c=>c.name===n))),"Base animation roles missing");
 return {...b,sha256:manifest.outputSha256,required:manifest.bones};
}
export async function rigBundle(bundle,dest,{repo=root,aliases={},kit=null}={}){
 req(!existsSync(dest),"Rig output already exists");
 const reg=json(join(bundle,"registration.json")),source=reg.source;
 req(reg.schema===1&&reg.status==="candidate"&&reg.approved===false&&reg.publishAllowed===false&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(source?.assetId??"")&&["skin","equipment","enemy","environment","prop"].includes(source.kind),"Invalid registration");
 const report={schema:1,source,status:"blocked",approved:false,publishAllowed:false,reason:null,outputs:[]};
 mkdirSync(dirname(dest),{recursive:true});const scratch=mkdtempSync(join(dirname(dest),".ai5-"));
 try{
  if(source.kind!=="skin")report.reason="Type-specific rig/attachment adapter required";
  else{
   const catalogue=json(join(bundle,"native/data/skins-v1.json")),row=catalogue.skins?.[source.assetId];
   req(row?.id===source.assetId&&row.status==="candidate"&&row.assetReview?.sourceSha256===source.sha256,"Skin draft mismatch");
   const lods=[];
   for(const [i,[name,,cap,byteCap]] of profiles.entries()){
    if(i===0)continue;
    const path=join(bundle,"native/assets/intake-candidates/skin",source.assetId,name+".glb"),m=reg.outputs?.[i],s=lstatSync(path);
    req(m?.file===name+".glb"&&s.isFile()&&!s.isSymbolicLink()&&s.size===m.bytes&&s.size<=byteCap,"Invalid registered LOD");
    const bytes=readFileSync(path);req(sha(bytes)===m.sha256,"Registered LOD checksum mismatch");
    const p=parse(bytes),g=geometry(p.d,p.bin,{packed:true});req(g.triangles<=cap&&g.triangles===m.triangles,"Registered LOD geometry mismatch");lods.push({name,cap,byteCap,p,g});
   }
   let combat=row.combat;
   if(kit!==null){
    req(object(kit)&&Object.keys(kit).length===2&&kit.sourceSha256===source.sha256&&object(kit.combat),"Invalid source-bound kit descriptor");
    req(Object.keys(kit.combat).length===3&&Object.hasOwn(kit.combat,"weapon")&&Object.hasOwn(kit.combat,"shield")&&Object.hasOwn(styles,kit.combat.style),"Unsupported descriptor combat kit");
    combat=kit.combat;
   }
   if(lods.some(x=>x.g.skinnedNodes===0))report.reason="Unrigged source: skinning, weight transfer and separate kit authoring required";
   else if(row.assetReview?.combatProvisional!==false&&kit===null)report.reason="Combat kit is provisional; explicit supported archetype and separate weapon review required";
   else{
    const base=loadBase(repo);report.baseSha256=base.sha256;report.combat=combat;
    try{
     for(const l of lods){
      const t=transferExact(base,l.p,{required:base.required,aliases,combat});
      const p=parse(t.bytes),g=geometry(p.d,p.bin,{packed:true}),textures=await inspectImages(p.d,p.bin);
      req(g.triangles===l.g.triangles&&g.triangles<=l.cap&&t.bytes.length<=l.byteCap&&textures.every(t=>Math.max(t.width,t.height)<=2048),"Retargeted LOD budget");
      const file=l.name+".glb";writeFileSync(join(scratch,file),t.bytes);report.outputs.push({file,sha256:sha(t.bytes),bytes:t.bytes.length,triangles:g.triangles,vertices:t.vertices,clips:t.clips});
     }
     report.status="exact-rig-candidate";report.reason="Godot import, deformation, contact, scale, visual and performance acceptance still required";
    }catch(e){
     for(const o of report.outputs)rmSync(join(scratch,o.file));report.outputs=[];report.reason=String(e.message).slice(0,200);
    }
   }
  }
  writeFileSync(join(scratch,"rig.json"),JSON.stringify(report,null,2)+"\n");renameSync(scratch,dest);return report;
 }finally{if(existsSync(scratch))rmSync(scratch,{recursive:true,force:true})}
}
if(process.argv[1]&&pathToFileURL(resolve(process.argv[1])).href===import.meta.url){
 try{
  const [bundle,dest]=process.argv.slice(2);req(bundle&&dest,"Usage: asset_rig.mjs registration NEW-output");
  const r=json(join(bundle,"registration.json")),id=r.source?.assetId;
  req(typeof id==="string"&&/^[a-z0-9][a-z0-9-]{0,79}$/.test(id),"Invalid asset ID");
  const p=join(root,"native/asset-intake/rig-aliases",id+".json");
  const k=join(root,"native/asset-intake/rig-kits",id+".json");
  const report=await rigBundle(bundle,dest,{aliases:existsSync(p)?json(p,4096):{},kit:existsSync(k)?json(k,4096):null});
  console.log("AI5",id,report.status,"publishAllowed=false");
 }catch(e){console.error("AI5 rejected:",String(e.message).slice(0,200));process.exitCode=1}
}
