// Original RS2 candidate, from MakeHuman CC0 source at 1f508f6083b2f823dab15de924b3bde72e08d77c.
// Node 22: node build-rs2.mjs /path/to/makehuman/data /path/to/output
import fs from 'node:fs/promises';
import path from 'node:path';
function buildCandidate(obj,male,muscle){
 const raw=[],uvs=[],groups={};let group="";
 for(const line of obj.split(/\r?\n/)){
   if(line.startsWith("v "))raw.push(line.slice(2).trim().split(/\s+/).map(Number));
   else if(line.startsWith("vt "))uvs.push(line.slice(3).trim().split(/\s+/).map(Number));
   else if(line.startsWith("g "))group=line.slice(2).trim();
   else if(line.startsWith("f "))(groups[group]??=[]).push(line.slice(2).trim().split(/\s+/).map(t=>t.split("/").map(n=>Number(n)-1)));
 }
 if(raw.length!==19158||groups.body.length!==13378)throw Error("Unexpected upstream topology");
 for(const [src,weight] of [[male,1],[muscle,.18]])for(const line of src.split(/\r?\n/)){
   if(!/^\d+\s/.test(line))continue;
   const [i,x,y,z]=line.trim().split(/\s+/).map(Number);
   if(!raw[i]||![x,y,z].every(Number.isFinite))throw Error("Bad morph");
   raw[i]=raw[i].map((p,j)=>p+[x,y,z][j]*weight);
 }
 const minY=Math.min(...raw.slice(0,13380).map(p=>p[1])),maxY=Math.max(...raw.slice(0,13380).map(p=>p[1]));
 const s=1.78/(maxY-minY), smooth=(a,b,x)=>{const t=Math.max(0,Math.min(1,(x-a)/(b-a)));return t*t*(3-2*t)};
 const pos=raw.map(([x,y,z])=>{
   // Independent, restrained stylisation: slightly broaden upper chest, sharpen jaw and compact cranial width.
   const chest=smooth(2,4.7,y)*(1-smooth(5.3,6.6,y))*(1-smooth(1.7,3.0,Math.abs(x)));
   const jaw=smooth(6.6,7.25,y)*(1-smooth(7.7,8.15,y))*(1-smooth(.9,1.35,Math.abs(x)));
   const cranial=smooth(8.35,9.3,y);
   return [s*x*(1+.055*chest+.045*jaw-.035*cranial),s*(y-minY),s*(z-.25)];
 });
 const mats=[
  {name:"skin_olive",rgb:[.72,.49,.35],rough:.72},{name:"linen_undyed",rgb:[.54,.48,.36],rough:.91},
  {name:"charcoal_trousers",rgb:[.12,.145,.15],rough:.87},{name:"leather_footwear",rgb:[.15,.095,.065],rough:.77},
  {name:"hair_chestnut",rgb:[.15,.087,.052],rough:.68},{name:"hair_highlights",rgb:[.20,.12,.074],rough:.68},
  {name:"eye_sclera",rgb:[.72,.69,.61],rough:.42},{name:"eye_iris",rgb:[.17,.102,.051],rough:.4},{name:"eye_pupil",rgb:[.023,.019,.016],rough:.35}
 ];
 const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],sub=(a,b)=>a.map((v,i)=>v-b[i]),norm=a=>{const d=Math.hypot(...a)||1;return a.map(v=>v/d)};
 const faces=[];const add=(corners,mat,surface="body")=>{for(let k=1;k+1<corners.length;k++)faces.push({corners:[corners[0],corners[k],corners[k+1]],mat,surface})};
 const center=f=>[0,1,2].map(j=>f.reduce((a,t)=>a+raw[t[0]][j],0)/f.length);
 for(const f of groups.body){
   const [x,y,z]=center(f),ax=Math.abs(x);
   // Modesty / fit-review material zones on the anatomical surface, not finished cloth.
   const mat=y<.10&&y>-6.90?2:0;
   add(f,mat);
 }
 for(const g of ["helper-l-eye","helper-r-eye"]){
   const fs=groups[g];const ii=[...new Set(fs.flatMap(f=>f.map(t=>t[0])))];
   const ec=[0,1,2].map(j=>ii.reduce((a,i)=>a+raw[i][j],0)/ii.length);
   for(const f of fs){const [x,y,z]=center(f);const radius=Math.hypot(x-ec[0],y-ec[1]);
    add(f,z>ec[2]+.095&&radius<.066?8:z>ec[2]+.065&&radius<.105?7:6,"eyes");
   }
 }
 // Original hair cap from the cranial surface, with coherent directional relief and a closed rim.
 const scalp=groups.body.filter(f=>{const [x,y,z]=center(f);return Math.abs(x)<1.02&&y>7.72+.88*smooth(.30,1.28,z)+.075*Math.sin(3*x)&&y>7.68;});
 const hairMap=new Map(),edges=new Map();
 function hairIndex(i){if(hairMap.has(i))return hairMap.get(i);
   const p=pos[i], [x,y,z]=raw[i],n=norm([x,(y-8.28)*.95,(z-.46)*1.05]);
   const wave=.5+.5*Math.sin(21*(x+.48*z)+3.5*(y-8.4));
   const lift=.006+.010*smooth(8.2,9.15,y)+.0035*wave;
   const h=p.map((q,j)=>q+n[j]*lift);
   h[0]+=.009*smooth(8.5,9.3,y);const idx=pos.push(h)-1;hairMap.set(i,idx);return idx;
 }
 for(const f of scalp){
   const [x,y,z]=center(f);const band=Math.sin(21*(x+.48*z)+3.5*(y-8.4));
   add(f.map(([i,u])=>[hairIndex(i),u]),band>.67?5:4,"hair");
   for(let j=0;j<f.length;j++){const a=f[j],b=f[(j+1)%f.length],key=[a[0],b[0]].sort((a,b)=>a-b).join(":");if(edges.has(key))edges.delete(key);else edges.set(key,[a,b]);}
 }
 for(const [a,b] of edges.values())add([b,a,[hairIndex(a[0]),a[1]],[hairIndex(b[0]),b[1]]],4,"hair");
 // Construct distinct garment meshes by clipping the anatomical surface continuously,
 // rather than assigning whole body faces a jagged shirt boundary. Fit review only:
 // open hems, no cloth deformation or tailoring approval yet.
 const bodyN=Array.from({length:raw.length},()=>[0,0,0]);
 for(const f of faces.filter(f=>f.surface==="body")){
   const [a,b,c]=f.corners.map(t=>pos[t[0]]),n=cross(sub(b,a),sub(c,a));
   for(const [i] of f.corners)for(let k=0;k<3;k++)bodyN[i][k]+=n[k];
 }
 const bn=bodyN.map(norm);
 function garment(surface,mat,field,loft){
   const vmap=new Map(),tmap=new Map();
   const bodyFaces=faces.filter(f=>f.surface==="body");
   function create(v1,v2,t,key){
     if(vmap.has(key))return vmap.get(key);
     const rp=raw[v1].map((p,k)=>p+(raw[v2][k]-p)*t);
     const pp=pos[v1].map((p,k)=>p+(pos[v2][k]-p)*t);
     const n=norm(bn[v1].map((p,k)=>p+(bn[v2][k]-p)*t));
     const d=loft(rp,Math.max(0,field(rp)));
     const i=pos.push(pp.map((p,k)=>p+d*n[k]))-1;
     vmap.set(key,i);return i;
   }
   function original(c){return [create(c.v,c.v,0,"v"+c.v),c.t];}
   function boundary(a,b){
     const t=a.f/(a.f-b.f),key="e"+Math.min(a.v,b.v)+":"+Math.max(a.v,b.v);
     const v=create(a.v,b.v,t,key),ukey=key+":"+Math.min(a.t,b.t)+":"+Math.max(a.t,b.t);
     let u=tmap.get(ukey);if(u===undefined){u=uvs.push(uvs[a.t].map((p,k)=>p+(uvs[b.t][k]-p)*t))-1;tmap.set(ukey,u);}
     return [v,u];
   }
   for(const f of bodyFaces){
     const p=f.corners.map(([v,t])=>({v,t,f:field(raw[v])})),out=[];
     for(let k=0;k<p.length;k++){const a=p[k],b=p[(k+1)%p.length];if(a.f>=0)out.push(original(a));if((a.f>=0)!==(b.f>=0))out.push(boundary(a,b));}
     if(out.length>=3)add(out,mat,surface);
   }
 }
 garment("linen_tunic",1,([x,y,z])=>Math.min(y-.03,5.67+.55*smooth(.35,1.25,Math.abs(x))+.18*(1-smooth(.2,1.1,z))-y,Math.max(2.0,2.45+.22*(y-4.5))-Math.abs(x)),([x,y,z],edge)=>.004+.009*smooth(0,.35,edge)+.003*smooth(.4,1.8,y));
 garment("trousers",2,([x,y,z])=>Math.min(.55-y,y+7.12),([x,y,z],edge)=>.003+.006*smooth(0,.30,edge));
 const normalByVertex=Array.from({length:pos.length},()=>[0,0,0]);let degenerate=0;
 for(const f of faces){
   const [a,b,c]=f.corners.map(t=>pos[t[0]]);let n=cross(sub(b,a),sub(c,a));if(Math.hypot(...n)<1e-10){degenerate++;continue;}
   for(const [i] of f.corners)for(let k=0;k<3;k++)normalByVertex[i][k]+=n[k];
 }
 const normals=normalByVertex.map(norm);
 const good=faces.filter(f=>{const [a,b,c]=f.corners.map(t=>pos[t[0]]);return Math.hypot(...cross(sub(b,a),sub(c,a)))>=1e-10;});
 const used=new Set(good.flatMap(f=>f.corners.map(t=>t[0])));
 if(![...used].every(i=>pos[i].every(Number.isFinite)))throw Error("Nonfinite geometry");
 const bounds=[0,1,2].map(j=>[Math.min(...[...used].map(i=>pos[i][j])),Math.max(...[...used].map(i=>pos[i][j]))]);
 const stats={sourceBodyQuads:groups.body.length,triangles:good.length,bodyTriangles:good.filter(f=>f.surface==="body").length,hairTriangles:good.filter(f=>f.surface==="hair").length,garmentTriangles:good.filter(f=>["linen_tunic","trousers"].includes(f.surface)).length,eyeTriangles:good.filter(f=>f.surface==="eyes").length,sourceVertices:used.size,degenerateRemoved:degenerate,heightMetres:bounds[1][1]-bounds[1][0],bounds,materials:mats.map(m=>m.name),rigged:false,uvs:true};
 return {pos,uvs,normals,faces:good,mats,stats};
}
function makeGLB(model){
 const {pos,uvs,normals,faces,mats}=model, j={asset:{version:"2.0",generator:"Eldervale RS2 candidate builder"},scene:0,scenes:[{nodes:[0]}],nodes:[{name:"RS2_candidate_unrigged",children:[]}],meshes:[],materials:mats.map(m=>({name:m.name,pbrMetallicRoughness:{baseColorFactor:[...m.rgb.map(x=>Math.pow(x,2.2)),1],metallicFactor:0,roughnessFactor:m.rough},doubleSided:false})),buffers:[],bufferViews:[],accessors:[]};
 const chunks=[];let offset=0;
 function accessor(arr,type,componentType,target){
  const u=new Uint8Array(arr.buffer,arr.byteOffset,arr.byteLength);let pad=(4-u.length%4)%4;
  const v=j.bufferViews.push({buffer:0,byteOffset:offset,byteLength:u.length,target})-1;chunks.push(u,new Uint8Array(pad));offset+=u.length+pad;
  const width={SCALAR:1,VEC2:2,VEC3:3}[type],a={bufferView:v,componentType,count:arr.length/width,type};
  if(type==="VEC3"&&target===34962){a.min=[Infinity,Infinity,Infinity];a.max=[-Infinity,-Infinity,-Infinity];for(let i=0;i<arr.length;i++) {let k=i%3;a.min[k]=Math.min(a.min[k],arr[i]);a.max[k]=Math.max(a.max[k],arr[i]);}}
  return j.accessors.push(a)-1;
 }
 const keys=[...new Set(faces.map(f=>f.surface))];
 for(const surface of keys){const primitives=[];
  for(let m=0;m<mats.length;m++){const subset=faces.filter(f=>f.surface===surface&&f.mat===m);if(!subset.length)continue;
   const lookup=new Map(),p=[],n=[],u=[],ix=[];
   for(const f of subset)for(const [v,t] of f.corners){let key=v+"/"+t, id=lookup.get(key);if(id===undefined){id=lookup.size;lookup.set(key,id);p.push(...pos[v]);n.push(...normals[v]);let uv=uvs[t]||[0,0];u.push(uv[0],1-uv[1]);}ix.push(id);}
   if(lookup.size>65535)throw Error("index overflow");
   primitives.push({attributes:{POSITION:accessor(new Float32Array(p),"VEC3",5126,34962),NORMAL:accessor(new Float32Array(n),"VEC3",5126,34962),TEXCOORD_0:accessor(new Float32Array(u),"VEC2",5126,34962)},indices:accessor(new Uint16Array(ix),"SCALAR",5123,34963),material:m,mode:4});
  }
  j.nodes[0].children.push(j.nodes.push({name:"rs2_"+surface,mesh:j.meshes.push({name:"rs2_"+surface,primitives})-1})-1);
 }
 j.buffers=[{byteLength:offset}];
 const str=JSON.stringify(j), json=new Uint8Array(Math.ceil(str.length/4)*4).fill(32);for(let i=0;i<str.length;i++)json[i]=str.charCodeAt(i);
 const glb=new Uint8Array(12+8+json.length+8+offset),d=new DataView(glb.buffer);
 d.setUint32(0,0x46546c67,true);d.setUint32(4,2,true);d.setUint32(8,glb.length,true);d.setUint32(12,json.length,true);d.setUint32(16,0x4e4f534a,true);glb.set(json,20);
 d.setUint32(20+json.length,offset,true);d.setUint32(24+json.length,0x004e4942,true);let cursor=28+json.length;for(const c of chunks){glb.set(c,cursor);cursor+=c.length;}
 if(cursor!==glb.length)throw Error("GLB length mismatch");
 return {glb,json:j};
}
function pngEncode(width,height,rgb){
 const raw=new Uint8Array(height*(width*3+1));for(let y=0;y<height;y++)raw.set(rgb.subarray(y*width*3,(y+1)*width*3),y*(width*3+1)+1);
 let a=1,b=0;for(const x of raw){a=(a+x)%65521;b=(b+a)%65521;}
 const z=[0x78,0x01];for(let i=0;i<raw.length;i+=65535){const len=Math.min(65535,raw.length-i),inv=(~len)&65535;z.push(i+len===raw.length?1:0,len&255,len>>8,inv&255,inv>>8);for(let n=0;n<len;n++)z.push(raw[i+n]);}z.push((b>>8)&255,b&255,(a>>8)&255,a&255);
 const be=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255], crcTable=Array.from({length:256},(_,i)=>{let c=i;for(let j=0;j<8;j++)c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0;});
 function chunk(name,data){const chars=[...name].map(x=>x.charCodeAt(0));let crc=0xffffffff;for(const x of chars)crc=crcTable[(crc^x)&255]^(crc>>>8);for(const x of data)crc=crcTable[(crc^x)&255]^(crc>>>8);const out=new Uint8Array(data.length+12);out.set(be(data.length),0);out.set(chars,4);out.set(data,8);out.set(be((crc^0xffffffff)>>>0),8+data.length);return out;}
 const pieces=[new Uint8Array([137,80,78,71,13,10,26,10]),chunk("IHDR",new Uint8Array([...be(width),...be(height),8,2,0,0,0])),chunk("IDAT",new Uint8Array(z)),chunk("IEND",new Uint8Array())];let p=0;const out=new Uint8Array(pieces.reduce((a,x)=>a+x.length,0));for(const c of pieces){out.set(c,p);p+=c.length;}return out;
}
function render(model,detail=false){
 const W=720,H=440, rgb=new Uint8Array(W*H*3), zbuf=new Float32Array(W*H).fill(-Infinity);
 const {pos,normals,faces,mats}=model;
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){let k=(y*W+x)*3, v=31+Math.round(11*(1-Math.abs(y-H*.5)/(H*.5)));rgb[k]=v;rgb[k+1]=v+5;rgb[k+2]=v+7;if(x===239||x===479){rgb[k]=62;rgb[k+1]=68;rgb[k+2]=70;}}
 const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0), norm=a=>{const d=Math.hypot(...a)||1;return a.map(v=>v/d)};
 const light=norm([-.48,.78,.62]),fill=norm([.75,.28,.45]);
 for(const [panel,angle] of (detail?[[0,0],[1,.75],[2,Math.PI/2]]:[[0,0],[1,.70],[2,Math.PI]])){const c=Math.cos(angle),s=Math.sin(angle),scale=detail?820:182,cx=120+240*panel,cy=detail?Math.round(230+820*1.66):397;
  const pp=pos.map(([x,y,z])=>[cx+scale*(c*x-s*z),cy-scale*y,s*x+c*z]);
  const nn=normals.map(([x,y,z])=>[c*x-s*z,y,s*x+c*z]);
  for(const f of faces){const ids=f.corners.map(t=>t[0]),[A,B,C]=ids.map(i=>pp[i]);const den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1]);if(Math.abs(den)<1e-6)continue;
   const lowX=Math.max(panel*240,Math.floor(Math.min(A[0],B[0],C[0]))),highX=Math.min(panel*240+238,Math.ceil(Math.max(A[0],B[0],C[0]))),lowY=Math.max(0,Math.floor(Math.min(A[1],B[1],C[1]))),highY=Math.min(H-1,Math.ceil(Math.max(A[1],B[1],C[1])));
   const color=mats[f.mat].rgb;
   for(let y=lowY;y<=highY;y++)for(let x=lowX;x<=highX;x++){
     const px=x+.5,py=y+.5,u=((B[1]-C[1])*(px-C[0])+(C[0]-B[0])*(py-C[1]))/den,v=((C[1]-A[1])*(px-C[0])+(A[0]-C[0])*(py-C[1]))/den,w=1-u-v;
     if(u<-.00001||v<-.00001||w<-.00001)continue;const z=u*A[2]+v*B[2]+w*C[2],i=y*W+x;if(z<=zbuf[i])continue;zbuf[i]=z;
     const n=norm(nn[ids[0]].map((a,k)=>u*a+v*nn[ids[1]][k]+w*nn[ids[2]][k]));const shade=.52+.62*Math.max(0,dot(n,light))+.18*Math.max(0,dot(n,fill));for(let k=0;k<3;k++)rgb[i*3+k]=Math.min(255,Math.round(255*color[k]*shade));
   }
  }
 }
 return pngEncode(W,H,rgb);
}
const [sourceDir,out]=process.argv.slice(2);if(!sourceDir||!out)throw Error('Usage: node build-rs2.mjs MAKEHUMAN_DATA OUT');
const paths=["3dobjs/base.obj","targets/macrodetails/caucasian-male-young.target","targets/macrodetails/universal-male-young-maxmuscle-averageweight.target"];
const inputs=await Promise.all(paths.map(p=>fs.readFile(path.join(sourceDir,p),'utf8')));
const model=buildCandidate(...inputs),{glb}=makeGLB(model);await fs.mkdir(out,{recursive:true});await fs.writeFile(path.join(out,'candidate.glb'),glb);await fs.writeFile(path.join(out,'review.png'),render(model));await fs.writeFile(path.join(out,'head-review.png'),render(model,true));await fs.writeFile(path.join(out,'manifest.json'),JSON.stringify(model.stats,null,2)+'\n');
