// Structural candidate preflight only. Never marks a skin approved.
export function auditDocument(d,binLength,requiredBones){
 const issues=[],warnings=[];const need=(ok,msg)=>{if(!ok)issues.push(msg)};
 need(d?.asset?.version==="2.0","Not glTF 2.0");
 const arr=k=>Array.isArray(d?.[k])?d[k]:[];
 const buffers=arr("buffers"),views=arr("bufferViews"),accessors=arr("accessors"),nodes=arr("nodes"),skins=arr("skins"),meshes=arr("meshes"),images=arr("images");
 const index=(a,n)=>Number.isInteger(n)&&n>=0&&n<a.length;
 const uint=n=>Number.isSafeInteger(n)&&n>=0;
 need(buffers.length===1&&buffers[0]?.uri===undefined&&uint(buffers[0]?.byteLength)&&buffers[0].byteLength>0&&buffers[0].byteLength<=binLength&&binLength-buffers[0].byteLength<=3,"Expected a single embedded BIN buffer");
 for(const [i,v] of views.entries())need(v?.buffer===0&&uint(v.byteOffset??0)&&uint(v.byteLength)&&v.byteLength>0&&(v.byteOffset??0)+v.byteLength<=(buffers[0]?.byteLength??0),"Invalid bufferView "+i);
 for(const [i,a] of accessors.entries())need(a&&uint(a.count)&&a.count>0&&index(views,a.bufferView)&&!a.sparse,"Unsupported or invalid accessor "+i);
 for(const [i,img] of images.entries())need(img?.uri===undefined&&index(views,img.bufferView)&&["image/png","image/jpeg"].includes(img.mimeType),"Image must be embedded PNG/JPEG: "+i);
 need(!arr("extensionsRequired").length,"Required GLTF extensions need separate compatibility review");
 const jointNames=new Set();
 let skinnedNodes=0,triangles=0,hasBounds=false;
 for(const [i,n] of nodes.entries()){
   if(n?.mesh!==undefined)need(index(meshes,n.mesh),"Invalid mesh reference "+i);
   if(n?.skin!==undefined){
     need(index(skins,n.skin)&&index(meshes,n.mesh),"Invalid skin reference "+i);
     if(index(skins,n.skin)&&index(meshes,n.mesh)){
       skinnedNodes++;
       for(const prim of meshes[n.mesh]?.primitives??[])need(index(accessors,prim?.attributes?.JOINTS_0)&&index(accessors,prim?.attributes?.WEIGHTS_0),"Skinned mesh lacks weights/joints "+i);
     }
   }
 }
 for(const [i,skin] of skins.entries()){
   const joints=Array.isArray(skin?.joints)?skin.joints:[];
   need(joints.length>0&&new Set(joints).size===joints.length&&joints.every(j=>index(nodes,j)),"Invalid joint list "+i);
   need(index(accessors,skin?.inverseBindMatrices)&&accessors[skin.inverseBindMatrices]?.type==="MAT4"&&accessors[skin.inverseBindMatrices]?.count===joints.length,"Missing or invalid inverse bind matrices "+i);
   for(const j of joints)if(index(nodes,j)&&typeof nodes[j]?.name==="string")jointNames.add(nodes[j].name);
 }
 for(const [i,m] of meshes.entries()){
   need(Array.isArray(m?.primitives)&&m.primitives.length>0,"Mesh has no primitives "+i);
   for(const p of m?.primitives??[]){
     const pos=accessors[p?.attributes?.POSITION];
     need(pos?.type==="VEC3"&&uint(pos?.count),"Missing position accessor "+i);
     const count=p?.indices===undefined?pos?.count:accessors[p.indices]?.count;
     if((p?.mode??4)===4&&uint(count)&&count%3===0)triangles+=count/3;else issues.push("Non-triangle or invalid primitive "+i);
     if(pos?.min?.length===3&&pos?.max?.length===3&&[...pos.min,...pos.max].every(Number.isFinite)&&pos.max.every((x,j)=>x>=pos.min[j])){
       hasBounds=true;const span=Math.max(...pos.max.map((x,j)=>x-pos.min[j]));if(span>4||span<0.005)warnings.push("Primitive local bounds outside expected range; check unit scale");
     }
   }
 }
 need(meshes.length>0&&triangles>0,"No triangle geometry");
 if(!hasBounds)warnings.push("No usable POSITION bounds; measure world-space height in Godot");
 const missing=requiredBones.filter(b=>!jointNames.has(b));
 if(!skinnedNodes)warnings.push("Unrigged: needs skinning and weight transfer");
 if(missing.length)warnings.push("Rig retargeting required; missing "+missing.length+" base bone names");
 if(triangles>50000)warnings.push("Above 50k triangle target; optimise before review");
 if(arr("materials").length>3)warnings.push("Above 3 material target");
 return {status:issues.length?"rejected":"candidate",issues,warnings,triangles,materials:arr("materials").length,skinnedNodes,missingBaseBones:missing,clips:arr("animations").map(a=>a?.name??"(unnamed)"),approved:false};
}

export function parseGlb(bytes) {
 if(bytes.length<20||bytes.length>256*1024*1024)throw Error("GLB size outside preflight limits");
 const v=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
 if(v.getUint32(0,true)!==0x46546c67||v.getUint32(4,true)!==2||v.getUint32(8,true)!==bytes.length)throw Error("Invalid GLB header");
 let at=12,doc=null,bin=-1;
 while(at<bytes.length){
  if(at+8>bytes.length)throw Error("Truncated chunk header");
  const size=v.getUint32(at,true),type=v.getUint32(at+4,true);at+=8;
  if(size%4||at+size>bytes.length)throw Error("Invalid chunk size");
  if(type===0x4e4f534a&&doc===null&&at===20)doc=JSON.parse(new TextDecoder("utf-8",{fatal:true}).decode(bytes.subarray(at,at+size)));
  else if(type===0x004e4942&&doc!==null&&bin===-1)bin=size;
  else throw Error("Unexpected or duplicate GLB chunk");
  at+=size;
 }
 if(doc===null||bin<0)throw Error("Missing JSON/BIN chunk");
 return {doc,binLength:bin};
}
