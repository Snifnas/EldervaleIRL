// Deterministic source-to-candidate pipeline. Never activates the result.
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {MeshoptDecoder,MeshoptSimplifier} from 'meshoptimizer';
import sharp from 'sharp';
const source='assets/mobile-avatar/tripo/source/iron-full-helm.glb';
const out='assets/mobile-avatar/tripo/candidates/iron-helm-review';
const hash='5bc1791400ca66f17ae56fc017f89487cecc43029f7ecd5da92242902f425ce2';
const sha=b=>createHash('sha256').update(b).digest('hex');
const check=(x,m)=>{if(!x)throw Error(m)};
await mkdir(out,{recursive:true});
let bytes;
try{bytes=await readFile(source)}catch(e){if(e.code!=='ENOENT')throw e;bytes=Buffer.concat([await readFile(source+'.part1'),await readFile(source+'.part2')])}
check(bytes.length===32634700&&sha(bytes)===hash,'Wrong source checksum');
const length=bytes.readUInt32LE(12),j=JSON.parse(bytes.toString('utf8',20,20+length)),bin=bytes.subarray(28+length);
check(bytes.toString('ascii',0,4)==='glTF'&&bytes.readUInt32LE(8)===bytes.length,'Wrong GLB header');
await MeshoptDecoder.ready; await MeshoptSimplifier.ready;
function view(i){
 const v=j.bufferViews[i],e=v.extensions?.EXT_meshopt_compression;
 if(!e)return bin.subarray(v.byteOffset||0,(v.byteOffset||0)+v.byteLength);
 const dest=new Uint8Array(e.count*e.byteStride);
 MeshoptDecoder.decodeGltfBuffer(dest,e.count,e.byteStride,bin.subarray(e.byteOffset,e.byteOffset+e.byteLength),e.mode,e.filter||'NONE');
 return dest;
}
const p=j.meshes[0].primitives[0],N=j.accessors[p.attributes.POSITION].count;
check(N===2536847&&j.accessors[p.indices].count===14873622,'Unexpected geometry');
const pos=new Float32Array(view(j.accessors[p.attributes.POSITION].bufferView).buffer);
const uv=new Float32Array(view(j.accessors[p.attributes.TEXCOORD_0].bufferView).buffer);
const nb=view(j.accessors[p.attributes.NORMAL].bufferView),norm8=new Int8Array(nb.buffer,nb.byteOffset,nb.byteLength);
const ib=view(j.accessors[p.indices].bufferView),indices=new Uint32Array(ib.buffer,ib.byteOffset,ib.byteLength/4);
check(pos.length===N*3&&uv.length===N*2&&norm8.length===N*4,'Unexpected decoded layout');
const attrs=new Float32Array(N*5);
for(let i=0;i<N;i++){for(let k=0;k<3;k++)attrs[i*5+k]=Math.max(-1,norm8[i*4+k]/127);attrs[i*5+3]=uv[i*2];attrs[i*5+4]=uv[i*2+1]}
console.log('DECODED',N,indices.length/3);
let best=indices,error=0;
for(const tolerance of [.008,.025,.06,.12]){
 const [candidate,err]=MeshoptSimplifier.simplifyWithAttributes(best,pos,3,attrs,5,[.08,.08,.08,.3,.3],null,84000,tolerance,['Prune','Permissive']);
 if(candidate.length<best.length){best=candidate;error+=err}
 console.log('SIMPLIFY',tolerance,best.length/3,error);
 if(best.length<=90000)break;
}
check(best.length>0&&best.length<=90000,'Triangle budget not met; no low-quality sloppy fallback');
const remap=new Map(),vertices=[],normals=[],tex=[],idx=new Uint32Array(best.length);
for(let i=0;i<best.length;i++){
 const v=best[i];check(v<N,'Invalid simplifier index');
 let n=remap.get(v);
 if(n===undefined){n=remap.size;remap.set(v,n);vertices.push(...pos.subarray(v*3,v*3+3));const x=attrs[v*5],y=attrs[v*5+1],z=attrs[v*5+2],len=Math.hypot(x,y,z)||1;normals.push(x/len,y/len,z/len);tex.push(uv[v*2],uv[v*2+1])}
 idx[i]=n;
}
const min=[Infinity,Infinity,Infinity],max=[-Infinity,-Infinity,-Infinity];
for(let i=0;i<vertices.length;i++){check(Number.isFinite(vertices[i]),'Nonfinite geometry');min[i%3]=Math.min(min[i%3],vertices[i]);max[i%3]=Math.max(max[i%3],vertices[i])}
let maxEdge=0;
for(let i=0;i<idx.length;i+=3)for(let k=0;k<3;k++){const a=idx[i+k]*3,b=idx[i+(k+1)%3]*3;maxEdge=Math.max(maxEdge,Math.hypot(vertices[a]-vertices[b],vertices[a+1]-vertices[b+1],vertices[a+2]-vertices[b+2]))}
const images=[];
for(let i=0;i<3;i++){
 const input=view(j.images[i].bufferView);
 const pipeline=sharp(input).resize({width:1024,height:1024,fit:'inside',withoutEnlargement:true});
 images.push(await (i===2?pipeline.png({compressionLevel:9}):pipeline.jpeg({quality:90,chromaSubsampling:'4:4:4'})).toBuffer());
}
check(images.reduce((n,b)=>n+b.length,0)<=4*1024*1024,'Texture budget');
function glb(parts){
 const buffers=[],views=[],accessors=[];let offset=0;
 function add(b,target){b=Buffer.from(b.buffer,b.byteOffset,b.byteLength);const i=views.length;views.push({buffer:0,byteOffset:offset,byteLength:b.length,...(target?{target}:{})});buffers.push(b);offset+=b.length;const pad=(4-offset%4)%4;if(pad){buffers.push(Buffer.alloc(pad));offset+=pad}return i}
 function accessor(a,type,components,target,bounds){const i=accessors.length;accessors.push({bufferView:add(a,target),componentType:components,count:a.length/(type==='VEC3'?3:type==='VEC2'?2:1),type,...bounds});return i}
 const a=accessor(new Float32Array(parts.pos),'VEC3',5126,34962,{min:parts.min,max:parts.max}),b=accessor(new Float32Array(normals),'VEC3',5126,34962),c=accessor(new Float32Array(tex),'VEC2',5126,34962),d=accessor(idx,'SCALAR',5125,34963);
 const imgs=images.map((x,i)=>({bufferView:add(x),mimeType:i===2?'image/png':'image/jpeg'}));
 const doc={asset:{version:'2.0',generator:'Eldervale source-preserving helmet candidate'},scene:0,scenes:[{nodes:[0]}],nodes:[{name:'IronFullHelm',mesh:0}],meshes:[{primitives:[{attributes:{POSITION:a,NORMAL:b,TEXCOORD_0:c},indices:d,material:0}]}],materials:[{name:'OriginalIronPBR',pbrMetallicRoughness:{baseColorTexture:{index:0},metallicRoughnessTexture:{index:1}},normalTexture:{index:2},occlusionTexture:{index:1}}],images:imgs,textures:imgs.map((_,source)=>({source})),buffers:[{byteLength:offset}],bufferViews:views,accessors};
 const raw=Buffer.from(JSON.stringify(doc)),padding=Buffer.alloc((4-raw.length%4)%4,32),json=Buffer.concat([raw,padding]);
 const h=Buffer.alloc(20);h.write('glTF');h.writeUInt32LE(2,4);h.writeUInt32LE(28+json.length+offset,8);h.writeUInt32LE(json.length,12);h.write('JSON',16);
 const bh=Buffer.alloc(8);bh.writeUInt32LE(offset);bh.writeUInt32LE(0x004e4942,4);
 return Buffer.concat([h,json,bh,...buffers]);
}
const candidate=glb({pos:vertices,min,max});
await writeFile(out+'/iron-full-helm-candidate.glb',candidate);
const info={schema:1,status:'candidate',sourceSha256:hash,sha256:sha(candidate),bytes:candidate.length,triangles:idx.length/3,vertices:remap.size,min,max,maxEdge,error,textureBytes:images.map(x=>x.length)};
await writeFile(out+'/metrics.json',JSON.stringify(info,null,2)+'\n');
console.log('HELM_CANDIDATE',JSON.stringify(info));
// Small, actual textured, depth-tested orthographic review; alpha background for icon candidate.
const {data:rgb,info:ti}=await sharp(images[0]).removeAlpha().raw().toBuffer({resolveWithObject:true});
const W=384,H=384;
async function render(angle,file){
 const cos=Math.cos(angle),sin=Math.sin(angle),size=Math.max(...max.map((v,i)=>v-min[i])),scale=H*.82/size;
 const center=min.map((v,i)=>(v+max[i])/2),v=[];
 for(let i=0;i<vertices.length;i+=3){const x=vertices[i]-center[0],y=vertices[i+1]-center[1],z=vertices[i+2]-center[2];v.push([W/2+(x*cos-z*sin)*scale,H/2-y*scale,x*sin+z*cos])}
 const pix=Buffer.alloc(W*H*4),depth=new Float32Array(W*H);depth.fill(-Infinity);
 for(let i=0;i<idx.length;i+=3){
  const ia=idx[i],ib=idx[i+1],ic=idx[i+2],a=v[ia],b=v[ib],c=v[ic],area=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);
  if(Math.abs(area)<1e-8)continue;
  const x0=Math.max(0,Math.floor(Math.min(a[0],b[0],c[0]))),x1=Math.min(W-1,Math.ceil(Math.max(a[0],b[0],c[0]))),y0=Math.max(0,Math.floor(Math.min(a[1],b[1],c[1]))),y1=Math.min(H-1,Math.ceil(Math.max(a[1],b[1],c[1])));
  for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
   const px=x+.5-a[0],py=y+.5-a[1],wb=(px*(c[1]-a[1])-py*(c[0]-a[0]))/area,wc=((b[0]-a[0])*py-(b[1]-a[1])*px)/area,wa=1-wb-wc;if(Math.min(wa,wb,wc)<0)continue;
   const d=a[2]*wa+b[2]*wb+c[2]*wc,o=y*W+x;if(d<=depth[o])continue;depth[o]=d;
   const u=tex[ia*2]*wa+tex[ib*2]*wb+tex[ic*2]*wc,t=tex[ia*2+1]*wa+tex[ib*2+1]*wb+tex[ic*2+1]*wc;
   const tx=Math.min(ti.width-1,Math.max(0,Math.floor(u*ti.width))),ty=Math.min(ti.height-1,Math.max(0,Math.floor(t*ti.height))),s=(ty*ti.width+tx)*ti.channels;
   const nx=normals[ia*3]*wa+normals[ib*3]*wb+normals[ic*3]*wc,ny=normals[ia*3+1]*wa+normals[ib*3+1]*wb+normals[ic*3+1]*wc,nz=normals[ia*3+2]*wa+normals[ib*3+2]*wb+normals[ic*3+2]*wc;
   const shade=.57+.43*Math.max(0,(-.35*(nx*cos-nz*sin)+.5*ny+.78*(nx*sin+nz*cos)));
   for(let k=0;k<3;k++)pix[o*4+k]=Math.min(255,rgb[s+k]*shade);pix[o*4+3]=255;
  }
 }
 await sharp(pix,{raw:{width:W,height:H,channels:4}}).png().toFile(out+'/'+file+'.png');
}
for(const [angle,name] of [[0,'positive-z'],[Math.PI/2,'positive-x'],[Math.PI,'negative-z'],[-Math.PI/2,'negative-x']])await render(angle,name);
console.log('HELM_REVIEW_READY');
