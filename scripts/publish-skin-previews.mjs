import {readFile,writeFile,mkdir,mkdtemp,rm} from "node:fs/promises";
import {createHash} from "node:crypto";
import {execFileSync} from "node:child_process";
import {join,resolve} from "node:path";
import {tmpdir} from "node:os";
import {inspectGLB} from "../mobile-avatar-tripo-contract.mjs";
import {validPreviewModel} from "../shared/skins/wardrobe.mjs";
const sha=b=>createHash("sha256").update(b).digest("hex");
// Source identity is explicitly pinned in each shared catalogue record.
export function previewTriangles(bytes){
 const j=inspectGLB(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength));
 let count=0;
 for(const mesh of j.meshes??[])for(const p of mesh.primitives??[]){
  if((p.mode??4)!==4)throw Error("Only triangle meshes supported");
  const n=j.accessors?.[p.indices??p.attributes?.POSITION]?.count;
  if(!Number.isSafeInteger(n)||n<=0||n%3!==0)throw Error("Invalid preview geometry");
  count+=n/3;
 }
 if(!Number.isSafeInteger(count)||count<=0)throw Error("Empty preview");
 return count;
}
export async function publishSkinPreviews(output,catalogue){
 const target=join(output,"ma"),models={},files=["./ma/skin-previews.json"];await mkdir(target,{recursive:true});
 for(const [id,row] of Object.entries(catalogue?.skins??{})){
  if(id===catalogue.base||!row||row.id!==id||!(row.status==="approved"||row.status==="candidate"&&row.previewListed===true)||!row.companionSource)continue;
  const expected=row.companionSource;
  if(!/^[a-z0-9][a-z0-9-]*$/.test(id)||!Number.isSafeInteger(expected.bytes)||expected.bytes<=20||expected.bytes>40*1024*1024||!/^([0-9a-f]{64})$/.test(expected.sha256||"")||![0,90,180,270].includes(expected.yaw))throw Error("Invalid skin source metadata: "+id);
  const source=resolve("assets/skins/source",id+".glb");
  let bytes;try{bytes=await readFile(source)}catch(e){if(e.code!=="ENOENT")throw e;console.log("SK4E source not uploaded: "+id);continue}
  if(bytes.length!==expected.bytes||sha(bytes)!==expected.sha256)throw Error("SK4E source checksum mismatch: "+id);
  let triangles=previewTriangles(bytes);
  if(triangles>250000){
   const dir=await mkdtemp(join(tmpdir(),"eldervale-skin-"));
   try{
    const dest=join(dir,"preview.glb"),cli=resolve("node_modules/gltfpack/cli.js");
    for(const ratio of [.10,.045]){
     execFileSync(process.execPath,[cli,"-i",source,"-o",dest,"-noq","-kn","-ke","-km","-si",String(ratio),"-se","0.1"],{timeout:120000,stdio:"pipe"});
     bytes=await readFile(dest);triangles=previewTriangles(bytes);
     if(triangles<=250000)break;
    }
   }finally{await rm(dir,{recursive:true,force:true})}
  }
  const entry={file:"skin-"+id+".glb",bytes:bytes.length,sha256:sha(bytes),triangles,yaw:expected.yaw};
  if(!validPreviewModel(id,entry))throw Error("SK4E preview exceeds mobile budget: "+id);
  await writeFile(join(target,entry.file),bytes);models[id]=entry;files.push("./ma/"+entry.file);
  console.log("SK4E published "+id+": "+triangles+" triangles, "+bytes.length+" bytes");
 }
 await writeFile(join(target,"skin-previews.json"),JSON.stringify({schema:1,models}));
 return files;
}
