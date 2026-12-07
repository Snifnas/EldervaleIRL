import {readFile,writeFile,mkdir,mkdtemp,rm} from "node:fs/promises";
import {createHash} from "node:crypto";
import {execFileSync} from "node:child_process";
import {join,resolve} from "node:path";
import {tmpdir} from "node:os";
import {inspectGLB} from "../mobile-avatar-tripo-contract.mjs";
import {validPreviewModel} from "../shared/skins/wardrobe.mjs";
const sha=b=>createHash("sha256").update(b).digest("hex");
// Pinned source identities: exact 2K derivatives of the two user-uploaded models.
const inputs={"ice-wolf":{sha:"b31b53e7170139ce82a82760d287e54e39e397db468793b52813279a1deb02bf",bytes:10548848,yaw:0},"ice-warrior":{sha:"242257530a90932cafffa696c63dd1a360de8e053d623baca796117312ede11a",bytes:15059780,yaw:0}};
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
 for(const [id,expected] of Object.entries(inputs)){
  const row=catalogue?.skins?.[id];if(!row||row.id!==id||!(row.status==="approved"||row.status==="candidate"&&row.previewListed===true))continue;
  const source=resolve("assets/skins/source",id+".glb");
  let bytes;try{bytes=await readFile(source)}catch(e){if(e.code!=="ENOENT")throw e;console.log("SK4E source not uploaded: "+id);continue}
  if(bytes.length!==expected.bytes||sha(bytes)!==expected.sha)throw Error("SK4E source checksum mismatch: "+id);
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
