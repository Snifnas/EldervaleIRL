import assert from "node:assert/strict";
import {mkdtempSync,writeFileSync,readFileSync,existsSync,rmSync,mkdirSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {createHash} from "node:crypto";
import {execFileSync} from "node:child_process";
import {prepareRelease,readContext,readJSON,verifyOverlay,gitBlob,releaseManifestPath} from "./asset_promote.mjs";
import {createLocalCommit} from "./asset_release_git.mjs";
import sharp from "sharp";
import {register,authoredSkin} from "./asset_register.mjs";
import {rigBundle} from "./asset_rig.mjs";
import {purchaseSkin,localSelection,shopPrice} from "../../shared/skins/wardrobe.mjs";
import {encode,parse,geometry,optimize,profiles,validateOptimizationMethods,validateOptimizationPolicy} from "./asset_optimize.mjs";
const dir=mkdtempSync(join(tmpdir(),"ai3-test-"));
const hash=b=>createHash("sha256").update(b).digest("hex");
try{
 // A real indexed grid (12,800 triangles), UVs and embedded >2K normal texture.
 const side=81,count=side*side,positions=Buffer.alloc(count*12),uv=Buffer.alloc(count*8),indices=Buffer.alloc((side-1)**2*6*4);
 for(let y=0;y<side;y++)for(let x=0;x<side;x++){const i=y*side+x;positions.writeFloatLE(x/80,i*12);positions.writeFloatLE(y/80,i*12+4);positions.writeFloatLE(0,i*12+8);uv.writeFloatLE(x/80,i*8);uv.writeFloatLE(y/80,i*8+4)}
 let off=0;for(let y=0;y<side-1;y++)for(let x=0;x<side-1;x++){const i=y*side+x;for(const j of [i,i+1,i+side,i+1,i+side+1,i+side]){indices.writeUInt32LE(j,off);off+=4}}
 const png=await sharp({create:{width:2050,height:2050,channels:3,background:{r:128,g:128,b:255}}}).png().toBuffer();
 const normal=Buffer.alloc(count*12);for(let i=0;i<count;i++)normal.writeFloatLE(1,i*12+8);
 const chunks=[positions,uv,indices,normal,png],views=[];let n=0;for(const c of chunks){views.push({buffer:0,byteOffset:n,byteLength:c.length});n+=c.length}
 const d={asset:{version:"2.0"},buffers:[{byteLength:n}],bufferViews:views,accessors:[
 {bufferView:0,componentType:5126,count,type:"VEC3",min:[0,0,0],max:[1,1,0]},
 {bufferView:1,componentType:5126,count,type:"VEC2"},
 {bufferView:2,componentType:5125,count:indices.length/4,type:"SCALAR"},
 {bufferView:3,componentType:5126,count,type:"VEC3"}],
 images:[{bufferView:4,mimeType:"image/png"}],textures:[{source:0}],materials:[{name:"fixture",normalTexture:{index:0}}],
 meshes:[{name:"grid",primitives:[{attributes:{POSITION:0,TEXCOORD_0:1,NORMAL:3},indices:2,material:0}]}],nodes:[{name:"grid",mesh:0}],scenes:[{nodes:[0]}],scene:0};
 const bytes=encode(d,Buffer.concat(chunks)),p=parse(bytes);assert.equal(geometry(p.d,p.bin).triangles,12800);
 for(const mutate of [x=>x.buffers[0].uri="https://invalid",x=>x.images[0].uri="external.png",x=>x.extensionsRequired=["unknown"],x=>x.accessors[0].count=999999,x=>x.bufferViews[0].byteLength=1,x=>x.nodes[0].skin=0]){
  const copy=structuredClone(d);mutate(copy);assert.throws(()=>geometry(copy,p.bin));
 }
 assert.throws(()=>parse(bytes.subarray(0,-1)));
 const input=join(dir,"input.glb"),dest=join(dir,"candidate");writeFileSync(input,bytes);
 const receipt={version:1,assetId:"fixture-grid",kind:"skin",bytes:bytes.length,sha256:hash(bytes)};
 await assert.rejects(optimize(input,dest,{...receipt,sha256:"0".repeat(64)}));assert(!existsSync(dest));
 const m=await optimize(input,dest,receipt);assert.equal(m.approved,false);assert.equal(m.before.triangles,12800);assert.equal(m.outputs.length,4);
 for(const [i,o] of m.outputs.entries()){assert.equal(o.file,profiles[i][0]+".glb");assert(o.triangles<=profiles[i][2]);assert(o.bytes<=profiles[i][3]);assert(o.textures.every(t=>Math.max(t.width,t.height)<=2048));assert.equal(o.skinnedNodes,0);assert.equal(hash(readFileSync(join(dest,o.file))),o.sha256)}
 assert(m.outputs[3].triangles<12800);assert.equal(hash(readFileSync(input)),receipt.sha256);
 await assert.rejects(optimize(input,dest,receipt));
 const policy={schema:1,mode:"staged-static",sourceSha256:receipt.sha256};
 assert.throws(()=>validateOptimizationPolicy({...policy,sourceSha256:"0".repeat(64)},receipt));
 const staged=await optimize(input,join(dir,"staged"),receipt,policy);
 validateOptimizationMethods(staged,receipt,policy);
 assert.equal(staged.outputs[2].method.input,"mobile.glb");assert.equal(staged.outputs[2].method.inputSha256,staged.outputs[0].sha256);
 assert.equal(staged.outputs[3].method.inputSha256,staged.outputs[2].sha256);
 assert(staged.outputs.every((o,i)=>o.triangles<=profiles[i][2]));
 const wrongMethod=structuredClone(staged);wrongMethod.outputs[2].method.inputSha256="a".repeat(64);assert.throws(()=>validateOptimizationMethods(wrongMethod,receipt,policy));
 const wrongRig=structuredClone(staged);wrongRig.before.skinnedNodes=1;assert.throws(()=>validateOptimizationMethods(wrongRig,receipt,policy));
 console.log("AI8 source-bound staged static LOD and negative tests passed");
 // AI4 exercises actual generated candidates, not fake metadata.
 const originalCatalog=JSON.parse(readFileSync(new URL("../../shared/skins/catalog-v1.json",import.meta.url)));
 const nativeCatalog=JSON.parse(readFileSync(new URL("../data/skins-v1.json",import.meta.url)));
 assert.deepEqual(originalCatalog,nativeCatalog);
 const authoring={name:"Fixture Grid",rarity:"rare",priceGP:1500,boosts:{damage:.05},xpBoosts:{Agility:.12},yaw:0};
 for(const a of [{...authoring,priceGP:0},{...authoring,xpBoosts:{Agility:.51}},{...authoring,boosts:{damage:.5}},{...authoring,xpBoosts:{Unknown:.1}},{...authoring,approved:true}]){
  assert.throws(()=>authoredSkin(receipt.assetId,receipt,a));
 }
 const bundle=join(dir,"registration");
 await assert.rejects(register(dest,receipt,bundle));assert(!existsSync(bundle));
 await assert.rejects(register(dest,{...receipt,assetId:"../escape"},bundle));
 const r=await register(dest,receipt,bundle,{authoring});
 assert.equal(r.publishAllowed,false);assert.equal(r.approved,false);
 const rig=await rigBundle(bundle,join(dir,"rig"));assert.equal(rig.status,"blocked");assert.equal(rig.approved,false);assert.equal(rig.publishAllowed,false);assert.match(rig.reason,/Unrigged/);
 const shared=JSON.parse(readFileSync(join(bundle,"shared/skins/catalog-v1.json")));
 assert.deepEqual(shared,JSON.parse(readFileSync(join(bundle,"native/data/skins-v1.json"))));
 const row=shared.skins[receipt.assetId];assert.equal(row.status,"candidate");assert.equal(row.xpRewardEnabled,false);assert.equal(shopPrice(shared,row.id),1500);
 assert.equal(localSelection(shared,{skinsV1:{version:1,owned:[row.id],active:row.id}},row.id),null);
 assert.equal(purchaseSkin(shared,{coins:2000},row.id,null,1500),null);
 const models={schema:1,models:{[row.id]:r.binding.preview}};
 const purchased=purchaseSkin(shared,{coins:2000,xp:{Agility:123}},row.id,models,1500);
 assert.equal(purchased.coins,500);assert.deepEqual(purchased.xp,{Agility:123});
 assert.equal(purchaseSkin(shared,purchased,row.id,models,1500),null);
 assert.equal(hash(readFileSync(join(bundle,r.binding.sourcePath))),r.binding.preview.sha256);
 delete shared.skins[row.id];assert.deepEqual(shared,originalCatalog);
 const fakeRepo=join(dir,"fake-repo");
 for(const p of ["shared/skins","native/data"])mkdirSync(join(fakeRepo,p),{recursive:true});
 const existing=structuredClone(originalCatalog);
 existing.skins[receipt.assetId]={...row,companionSource:{...row.companionSource,parts:3},assetReview:{...row.assetReview,sourceSha256:receipt.sha256,bytes:receipt.bytes},xpBoosts:{Ranged:.2,Fletching:.1},unlock:{type:"shop",priceGP:2400,label:"Existing price"}};
 for(const p of ["shared/skins/catalog-v1.json","native/data/skins-v1.json"])writeFileSync(join(fakeRepo,p),JSON.stringify(existing));
 const existingBundle=join(dir,"existing-registration");
 await assert.rejects(register(dest,receipt,existingBundle,{repo:fakeRepo,authoring}));
 const rr=await register(dest,receipt,existingBundle,{repo:fakeRepo});
 const next=JSON.parse(readFileSync(join(existingBundle,"shared/skins/catalog-v1.json")));
 assert.equal(rr.binding.existing,true);assert.equal(next.skins[row.id].unlock.priceGP,2400);assert.deepEqual(next.skins[row.id].xpBoosts,{Ranged:.2,Fletching:.1});assert.equal(next.skins[row.id].companionSource.parts,undefined);
 const wrong=structuredClone(existing);wrong.skins[row.id].assetReview.sourceSha256="a".repeat(64);
 for(const p of ["shared/skins/catalog-v1.json","native/data/skins-v1.json"])writeFileSync(join(fakeRepo,p),JSON.stringify(wrong));
 await assert.rejects(register(dest,receipt,join(dir,"wrong"),{repo:fakeRepo}));
 const replay=await register(dest,receipt,join(dir,"replay"),{authoring});assert.deepEqual(replay,r);
 await assert.rejects(register(dest,receipt,bundle,{authoring}));
 const candidateFile=join(dest,"mobile.glb"),saved=readFileSync(candidateFile);const damaged=Buffer.from(saved);damaged[damaged.length-1]^=1;writeFileSync(candidateFile,damaged);
 await assert.rejects(register(dest,receipt,join(dir,"tampered"),{authoring}));writeFileSync(candidateFile,saved);
 // AI7: real optimized and registered GLB, committed approval, exact Git overlay.
 const publishRepo=join(dir,"publish-repo"),baseId=receipt.assetId,approvalPath="native/asset-intake/approvals/"+baseId+".json";
 const authorPath="native/asset-intake/authoring/"+baseId+".json",queuePath="native/asset-intake/queue/"+baseId+".json";
 for(const path of ["native/data","shared/skins","native/asset-intake/approvals","native/asset-intake/authoring","native/asset-intake/queue"])mkdirSync(join(publishRepo,path),{recursive:true});
 const baseCatalog=JSON.stringify(originalCatalog,null,2)+"\n";
 for(const path of ["shared/skins/catalog-v1.json","native/data/skins-v1.json"])writeFileSync(join(publishRepo,path),baseCatalog);
 writeFileSync(join(publishRepo,"native/source-audit.json"),JSON.stringify({files:[{path:"shared/skins/catalog-v1.json",sha:gitBlob(Buffer.from(baseCatalog)),bytes:Buffer.byteLength(baseCatalog),domain:"fixture"}]})+"\n");
 writeFileSync(join(publishRepo,authorPath),JSON.stringify(authoring));
 writeFileSync(join(publishRepo,queuePath),JSON.stringify(receipt));
 const approval={schema:1,assetId:baseId,sourceSha256:receipt.sha256,mobileSha256:r.binding.preview.sha256,nativeSha256:null,baseAvatarSha256:null,scope:"companion",publicProcessed:true,visualReviewed:true,nativeReviewed:false,license:"Synthetic generated test fixture, CC0",enableXp:true};
 const out=join(dir,"publish-overlay"),fakeBase="1".repeat(40);
 await assert.rejects(prepareRelease(bundle,join(dir,"rig"),out,{repo:publishRepo,base:fakeBase,id:baseId}),/ENOENT/);
 for(const wrong of [{...approval,publicProcessed:false},{...approval,visualReviewed:false},{...approval,mobileSha256:"0".repeat(64)},{...approval,sourceSha256:"0".repeat(64)},{...approval,scope:"companion-native-candidate",nativeReviewed:true,nativeSha256:{lod0:"a".repeat(64),lod1:"a".repeat(64),lod2:"a".repeat(64)},baseAvatarSha256:"a".repeat(64)}]){
  writeFileSync(join(publishRepo,approvalPath),JSON.stringify(wrong));
  await assert.rejects(prepareRelease(bundle,join(dir,"rig"),out,{repo:publishRepo,base:fakeBase,id:baseId}));
  assert(!existsSync(out));
 }
 writeFileSync(join(publishRepo,approvalPath),JSON.stringify(approval));
 const git=(...args)=>execFileSync("git",args,{cwd:publishRepo,encoding:"utf8",stdio:["ignore","pipe","pipe"]}).trim();
 git("init","-q");git("add",".");git("-c","user.name=AI7 Fixture","-c","user.email=fixture@example.invalid","commit","-qm","fixture base");
 const base=git("rev-parse","HEAD");
 const release=await prepareRelease(bundle,join(dir,"rig"),out,{repo:publishRepo,base,id:baseId});
 assert.equal(release.nativeStatus,"candidate");assert.equal(release.outputs.length,1);assert.equal(release.outputs[0].sha256,approval.mobileSha256);
 const ctx=readContext(publishRepo,baseId),actual=new Map(release.files.map(f=>[f.file,readFileSync(join(out,f.file))]));
 verifyOverlay(ctx,base,release,actual);
 assert.throws(()=>verifyOverlay(ctx,fakeBase,release,actual),/identity/);
 const extra=new Map(actual);extra.set("unexpected.txt",Buffer.from("x"));assert.throws(()=>verifyOverlay(ctx,base,release,extra));
 const corrupt=new Map(actual);const altered=Buffer.from(corrupt.get(ctx.p.mobile));altered[altered.length-1]^=1;corrupt.set(ctx.p.mobile,altered);assert.throws(()=>verifyOverlay(ctx,base,release,corrupt));
 const nextCat=readJSON(join(out,ctx.p.shared)),mirror=readJSON(join(out,ctx.p.mirror));
 assert.deepEqual(nextCat,mirror);assert.equal(nextCat.skins[baseId].xpRewardEnabled,true);assert.equal(nextCat.skins[baseId].status,"candidate");assert.equal(nextCat.skins[baseId].unlock.priceGP,authoring.priceGP);
 assert.equal(localSelection(nextCat,{skinsV1:{version:1,owned:[baseId],active:baseId}},baseId),null);
 const releaseRow=nextCat.skins[baseId];delete nextCat.skins[baseId];assert.deepEqual(nextCat,originalCatalog);
 assert.equal(releaseRow.companionSource.sha256,approval.mobileSha256);
 assert.equal(readJSON(join(out,ctx.p.audit)).files.find(x=>x.path===ctx.p.mobile).sha,gitBlob(actual.get(ctx.p.mobile)));
 // A stale/extra registration or release cannot overwrite existing files.
 await assert.rejects(prepareRelease(bundle,join(dir,"rig"),out,{repo:publishRepo,base,id:baseId}));
 mkdirSync(join(publishRepo,"assets/skins/source"),{recursive:true});writeFileSync(join(publishRepo,ctx.p.mobile),Buffer.from("existing"));
 await assert.rejects(prepareRelease(bundle,join(dir,"rig"),join(dir,"blocked-overwrite"),{repo:publishRepo,base,id:baseId}),/already exists/);
 rmSync(join(publishRepo,ctx.p.mobile));
 const commit=createLocalCommit(publishRepo,baseId,base,out);
 assert.equal(git("rev-parse","HEAD"),base);assert.equal(git("rev-list","--parents","-n","1",commit),commit+" "+base);
 assert.equal(git("show",commit+":"+releaseManifestPath(baseId)).includes(approval.mobileSha256),true);
 assert.equal(git("status","--porcelain"),"");
 console.log("AI7 actual optimized GLB, committed approval, tamper rejection, immutable local Git candidate and ownership gates passed");
 console.log("AI4 actual optimized candidate registration, ownership gates and replay passed");
 console.log("AI3 actual gltfpack/sharp textured grid, checksum, budgets, LOD and negative tests passed");
}finally{rmSync(dir,{recursive:true,force:true})}
