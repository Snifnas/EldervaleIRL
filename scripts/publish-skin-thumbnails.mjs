// SS4: offline, bounded CPU rendering of the exact published GLB bytes.
// No browser, GPU, external services, or synthetic character art in the build.
import {readFile,writeFile} from "node:fs/promises";
import {createHash} from "node:crypto";
import {join} from "node:path";
import {validPreviewModel} from "../shared/skins/wardrobe.mjs";
const hash=b=>createHash("sha256").update(b).digest("hex");
const clamp=(v,lo=0,hi=1)=>Math.min(hi,Math.max(lo,v));
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const norm=v=>{const n=Math.hypot(...v)||1;return v.map(x=>x/n)};
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const mul=(a,b)=>Array.from({length:16},(_,i)=>{const c=i>>2,r=i%4;return a[r]*b[c*4]+a[r+4]*b[c*4+1]+a[r+8]*b[c*4+2]+a[r+12]*b[c*4+3]});
const point=(m,v,w=1)=>[m[0]*v[0]+m[4]*v[1]+m[8]*v[2]+m[12]*w,m[1]*v[0]+m[5]*v[1]+m[9]*v[2]+m[13]*w,m[2]*v[0]+m[6]*v[1]+m[10]*v[2]+m[14]*w];
const normal=(m,v)=>{const a=m.slice(0,3),b=m.slice(4,7),c=m.slice(8,11),x=cross(b,c),y=cross(c,a),z=cross(a,b),sign=dot(a,x)<0?-1:1;return norm(x.map((t,i)=>sign*(v[0]*t+v[1]*y[i]+v[2]*z[i])))};
const linear=Array.from({length:256},(_,i)=>{const x=i/255;return x<=.04045?x/12.92:((x+.055)/1.055)**2.4});
const srgb=x=>Math.round(255*clamp(x<=.0031308?12.92*x:1.055*Math.max(0,x)**(1/2.4)-.055));
const wrap=(x,mode)=>mode===33071?clamp(x,0,1-1e-8):mode===33648?1-Math.abs(((x%2)+2)%2-1):((x%1)+1)%1;
function sample(tex,u,v){
 if(!tex)return [1,1,1,1];
 const x=Math.min(tex.width-1,Math.floor(wrap(u,tex.wrapS)*tex.width)),y=Math.min(tex.height-1,Math.floor(wrap(v,tex.wrapT)*tex.height)),i=(y*tex.width+x)*4;
 return [linear[tex.data[i]],linear[tex.data[i+1]],linear[tex.data[i+2]],tex.data[i+3]/255];
}
// Orthographic three-quarter studio framing, depth-tested triangles, interpolated
// normals, base-colour texture, vertex colour, and material alpha. 2x supersampling
// is downsampled by sharp; one still image, never a new WebGL context per card.
export function rasterizePortrait(parts,{yaw=0,size=768}={}){
 if(!Number.isInteger(size)||size<32||size>1024||!Number.isFinite(yaw))throw Error("Invalid portrait camera");
 const angle=yaw-12*Math.PI/180,cy=Math.cos(angle),sy=Math.sin(angle),pitch=5*Math.PI/180,cp=Math.cos(pitch),sp=Math.sin(pitch);
 const rotate=v=>{const x=cy*v[0]+sy*v[2],z=-sy*v[0]+cy*v[2];return [x,cp*v[1]-sp*z,sp*v[1]+cp*z]};
 let minX=Infinity,minY=Infinity,maxX=-Infinity,maxY=-Infinity,triangles=0,vertices=0;
 const projected=parts.map(part=>{
  vertices+=part.positions.length/3;triangles+=part.indices.length/3;
  if(vertices>1000000||triangles>500000||part.positions.length%3||part.indices.length%3)throw Error("Portrait geometry budget");
  const p=new Float32Array(part.positions.length),n=part.normals?new Float32Array(part.normals.length):null;
  for(let i=0;i<part.positions.length;i+=3){const v=rotate(part.positions.subarray(i,i+3));if(!v.every(Number.isFinite))throw Error("Nonfinite portrait position");p.set(v,i);minX=Math.min(minX,v[0]);maxX=Math.max(maxX,v[0]);minY=Math.min(minY,v[1]);maxY=Math.max(maxY,v[1]);if(n)n.set(rotate(part.normals.subarray(i,i+3)),i)}
  return {...part,p,n};
 });
 const span=Math.max(maxX-minX,maxY-minY);if(!Number.isFinite(span)||span<=1e-8||!triangles)throw Error("Empty portrait bounds");
 const scale=size*.84/span,cx=(minX+maxX)/2,centerY=(minY+maxY)/2;
 const rgba=new Uint8Array(size*size*4),depth=new Float32Array(size*size);depth.fill(-Infinity);
 const key=norm([-.55,.8,1]),rim=norm([.8,.3,-.6]);
 for(const part of projected){
  const {p,n,indices,uv,colors,texture}=part,factor=part.factor??[1,1,1,1],mode=part.alphaMode??"OPAQUE";
  const xy=new Float32Array(p.length);for(let i=0;i<p.length;i+=3){xy[i]=size/2+(p[i]-cx)*scale;xy[i+1]=size/2-(p[i+1]-centerY)*scale;xy[i+2]=p[i+2]}
  for(let t=0;t<indices.length;t+=3){
   const ia=indices[t],ib=indices[t+1],ic=indices[t+2],a=ia*3,b=ib*3,c=ic*3;
   if(!Number.isInteger(ia)||!Number.isInteger(ib)||!Number.isInteger(ic)||Math.min(ia,ib,ic)<0||Math.max(a,b,c)+2>=p.length)throw Error("Portrait index out of bounds");
   const ax=xy[a],ay=xy[a+1],bx=xy[b],by=xy[b+1],cx0=xy[c],cy0=xy[c+1],den=(by-cy0)*(ax-cx0)+(cx0-bx)*(ay-cy0);
   if(Math.abs(den)<1e-8)continue;
   // Screen coordinates are Y-down, so a front-facing CCW triangle has negative area.
   if(den>0&&!part.doubleSided)continue;
   const face=norm(cross(sub(p.subarray(b,b+3),p.subarray(a,a+3)),sub(p.subarray(c,c+3),p.subarray(a,a+3))));
   const flip=den>0?-1:1;
   const x0=Math.max(0,Math.floor(Math.min(ax,bx,cx0))),x1=Math.min(size-1,Math.ceil(Math.max(ax,bx,cx0))),y0=Math.max(0,Math.floor(Math.min(ay,by,cy0))),y1=Math.min(size-1,Math.ceil(Math.max(ay,by,cy0)));
   for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
    const u=((by-cy0)*(x+.5-cx0)+(cx0-bx)*(y+.5-cy0))/den,v=((cy0-ay)*(x+.5-cx0)+(ax-cx0)*(y+.5-cy0))/den,w=1-u-v;
    if(Math.min(u,v,w)<-1e-6)continue;
    const z=u*p[a+2]+v*p[b+2]+w*p[c+2],index=y*size+x;if(z<=depth[index])continue;
    const interp=(array,stride,k)=>u*array[ia*stride+k]+v*array[ib*stride+k]+w*array[ic*stride+k];
    const tex=uv&&texture?sample(texture,interp(uv,2,0),interp(uv,2,1)):[1,1,1,1];
    const alpha=mode==="OPAQUE"?1:clamp(tex[3]*factor[3]*(colors?interp(colors,4,3):1));
    if(mode==="MASK"&&alpha<(part.alphaCutoff??.5)||mode==="BLEND"&&alpha<.15)continue;
    const nn=n?norm([interp(n,3,0),interp(n,3,1),interp(n,3,2)]):face;const oriented=nn.map(v=>v*flip);
    const lighting=.58+.58*Math.max(0,dot(oriented,key))+.18*Math.max(0,dot(oriented,rim))+.07*Math.max(0,oriented[1]);
    const q=index*4;for(let k=0;k<3;k++)rgba[q+k]=srgb(tex[k]*factor[k]*(colors?interp(colors,4,k):1)*lighting);
    rgba[q+3]=mode==="BLEND"?Math.round(alpha*255):255;depth[index]=z;
   }
  }
 }
 let visible=0;for(let i=3;i<rgba.length;i+=4)if(rgba[i])visible++;
 if(visible<size*size*.012||visible>size*size*.9)throw Error("Portrait is blank or unframed");
 return {rgba,size,visible,triangles};
}
async function extractParts(bytes,io,sharp){
 const doc=await io.readBinary(new Uint8Array(bytes)),root=doc.getRoot(),scene=root.getDefaultScene()??root.listScenes()[0],parts=[],textures=new Map();
 if(!scene)throw Error("No GLB scene");
 const textureFor=async material=>{
  const tex=material?.getBaseColorTexture();if(!tex)return null;
  let decoded=textures.get(tex);
  if(!decoded){const img=tex.getImage();if(!img)throw Error("Missing embedded colour texture");
   const {data,info}=await sharp(img,{limitInputPixels:16777216}).ensureAlpha().resize({width:1024,height:1024,fit:"inside",withoutEnlargement:true}).raw().toBuffer({resolveWithObject:true});
   decoded={data,width:info.width,height:info.height};textures.set(tex,decoded);
  }
  const info=material.getBaseColorTextureInfo();return {...decoded,wrapS:info?.getWrapS()??10497,wrapT:info?.getWrapT()??10497};
 };
 let count=0;
 async function visit(node){
  const mesh=node.getMesh(),world=node.getWorldMatrix(),skin=node.getSkin();let joints=null;
  if(skin){const ib=skin.getInverseBindMatrices(),identity=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1];joints=skin.listJoints().map((j,i)=>mul(j.getWorldMatrix(),ib?ib.getElement(i,[]):identity))}
  if(mesh)for(const primitive of mesh.listPrimitives()){
   if(primitive.getMode()!==4)throw Error("Portrait requires triangle geometry");
   const pos=primitive.getAttribute("POSITION"),nor=primitive.getAttribute("NORMAL"),material=primitive.getMaterial(),texture=await textureFor(material),texcoord=primitive.getAttribute("TEXCOORD_"+(material?.getBaseColorTextureInfo()?.getTexCoord()??0)),color=primitive.getAttribute("COLOR_0"),ja=primitive.getAttribute("JOINTS_0"),wa=primitive.getAttribute("WEIGHTS_0"),num=pos.getCount();
   count+=num;if(count>1000000)throw Error("Portrait vertex budget");
   const positions=new Float32Array(num*3),normals=nor?new Float32Array(num*3):null,uv=texcoord?new Float32Array(num*2):null,colors=color?new Float32Array(num*4):null;
   for(let i=0;i<num;i++){
    const p=pos.getElement(i,[]),n=nor?.getElement(i,[]);let pp,nn;
    if(joints&&ja&&wa){pp=[0,0,0];nn=[0,0,0];const ids=ja.getElement(i,[]),weights=wa.getElement(i,[]);let total=0;
     for(let k=0;k<4;k++){const w=weights[k];if(!(w>0))continue;const m=joints[ids[k]];if(!m)throw Error("Invalid portrait joint");const pv=point(m,p),nv=n?normal(m,n):[0,0,0];for(let j=0;j<3;j++){pp[j]+=pv[j]*w;nn[j]+=nv[j]*w}total+=w}
     if(total>0){pp=pp.map(x=>x/total);nn=norm(nn)}else{pp=point(world,p);nn=n?normal(world,n):null}
    }else{pp=point(world,p);nn=n?normal(world,n):null}
    positions.set(pp,i*3);if(normals)normals.set(nn,i*3);
    if(uv)uv.set(texcoord.getElement(i,[]),i*2);
    if(colors){const v=color.getElement(i,[]);colors.set([v[0],v[1],v[2],v[3]??1],i*4)}
   }
   const index=primitive.getIndices(),indices=index?Uint32Array.from(index.getArray()):Uint32Array.from({length:num},(_,i)=>i);
   parts.push({positions,normals,uv,colors,indices,texture,factor:material?.getBaseColorFactor()??[1,1,1,1],alphaMode:material?.getAlphaMode()??"OPAQUE",alphaCutoff:material?.getAlphaCutoff()??.5,doubleSided:material?.getDoubleSided()??false});
  }
  for(const child of node.listChildren())await visit(child);
 }
 for(const node of scene.listChildren())await visit(node);
 return parts;
}
export async function publishSkinThumbnails(output,catalogue){
 const target=join(output,"ma"),preview=JSON.parse(await readFile(join(target,"skin-previews.json"),"utf8")),tripo=JSON.parse(await readFile(join(target,"catalog.json"),"utf8")),sources=[];
 for(const [id,m] of Object.entries(preview.models)){if(!validPreviewModel(id,m))throw Error("Invalid published preview "+id);sources.push({id,...m,angle:m.yaw*Math.PI/180})}
 if(tripo.base){const b=tripo.base;if(!/^[a-z0-9][a-z0-9-]*\.glb$/.test(b.file)||!/^[a-f0-9]{64}$/.test(b.sha256)||!Number.isSafeInteger(b.bytes)||!Number.isFinite(b.rotation?.[1]))throw Error("Invalid base portrait source");sources.push({id:catalogue.base,file:b.file,bytes:b.bytes,sha256:b.sha256,angle:b.rotation[1]})}
 const thumbnails={},files=["./ma/skin-thumbnails.json"];
 if(sources.length){
  const {NodeIO}=await import("@gltf-transform/core"),{default:sharp}=await import("sharp"),io=new NodeIO();
  for(const source of sources){
   if(!/^[a-z0-9][a-z0-9-]*$/.test(source.id)||!Object.hasOwn(catalogue.skins,source.id))throw Error("Invalid portrait identity");
   const bytes=await readFile(join(target,source.file));if(bytes.length!==source.bytes||hash(bytes)!==source.sha256)throw Error("Portrait source hash mismatch: "+source.id);
   const parts=await extractParts(bytes,io,sharp),render=rasterizePortrait(parts,{yaw:source.angle});
   const webp=await sharp(render.rgba,{raw:{width:render.size,height:render.size,channels:4}}).resize(384,384).webp({quality:86,alphaQuality:95,effort:4}).toBuffer();
   if(webp.length<100||webp.length>180000)throw Error("Portrait image budget: "+source.id);
   const sha256=hash(webp),file="skin-"+source.id+"-"+sha256.slice(0,12)+".webp";
   await writeFile(join(target,file),webp);thumbnails[source.id]={file,sha256,sourceSha256:source.sha256,bytes:webp.length,width:384,height:384};files.push("./ma/"+file);
   console.log("SS4 model-derived portrait "+source.id+": "+webp.length+" bytes");
  }
 }
 await writeFile(join(target,"skin-thumbnails.json"),JSON.stringify({schema:1,thumbnails}));
 return files;
}
