
/* RS2.1: original adaptation of CC0 MakeHuman / CharacterCreator art data.
   Static candidate authoring only; never edits the live avatar. */
function parseGLB(b){
 const d=new DataView(b.buffer,b.byteOffset,b.byteLength),n=d.getUint32(12,true);
 if(d.getUint32(0,true)!==0x46546c67||d.getUint32(8,true)!==b.length)throw Error("Bad GLB");
 let s="";for(let i=20;i<20+n;i+=16384)s+=String.fromCharCode(...b.subarray(i,Math.min(i+16384,20+n)));
 return {j:JSON.parse(s),b:b.subarray(28+n)};
}
function read(g,i){
 const a=g.j.accessors[i],v=g.j.bufferViews[a.bufferView],k={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[a.type],d=new DataView(g.b.buffer,g.b.byteOffset,g.b.byteLength),n=({5126:4,5125:4,5123:2,5122:2,5121:1,5120:1})[a.componentType],off=(v.byteOffset||0)+(a.byteOffset||0);
 if(a.sparse)throw Error("Sparse accessor not supported");
 return Array.from({length:a.count},(_,i)=>Array.from({length:k},(_,j)=>{let o=off+i*(v.byteStride||k*n)+j*n,x=a.componentType===5126?d.getFloat32(o,true):a.componentType===5125?d.getUint32(o,true):a.componentType===5123?d.getUint16(o,true):a.componentType===5122?d.getInt16(o,true):a.componentType===5120?d.getInt8(o):d.getUint8(o);return a.normalized?Math.max(-1,x/({5122:32767,5123:65535,5120:127,5121:255}[a.componentType])):x}));
}
function imageBytes(g,index){const im=g.j.images[index],v=g.j.bufferViews[im.bufferView];return {bytes:g.b.slice(v.byteOffset||0,(v.byteOffset||0)+v.byteLength),mime:im.mimeType,name:im.name};}
function pngDecode(b,inflate){
 const d=new DataView(b.buffer,b.byteOffset,b.byteLength),w=d.getUint32(16),h=d.getUint32(20),c=b[25]===6?4:b[25]===2?3:0;
 if(!c||b[24]!==8||b[28])throw Error("Unsupported PNG");
 let parts=[],size=0;for(let i=8;i<b.length;){const n=d.getUint32(i),t=String.fromCharCode(...b.subarray(i+4,i+8));if(t==="IDAT"){parts.push(b.subarray(i+8,i+8+n));size+=n;}i+=n+12;}
 let z=new Uint8Array(size),q=0;for(const p of parts){z.set(p,q);q+=p.length;}
 const raw=inflate(z),stride=w*c,px=new Uint8Array(w*h*c);
 const paeth=(a,b,c)=>{const p=a+b-c,pa=Math.abs(p-a),pb=Math.abs(p-b),pc=Math.abs(p-c);return pa<=pb&&pa<=pc?a:pb<=pc?b:c};
 for(let y=0;y<h;y++){const f=raw[y*(stride+1)],off=y*stride;for(let x=0;x<stride;x++){const a=x>=c?px[off+x-c]:0,b=y?px[off+x-stride]:0,z=y&&x>=c?px[off+x-stride-c]:0,r=raw[y*(stride+1)+x+1];px[off+x]=(r+(f===0?0:f===1?a:f===2?b:f===3?Math.floor((a+b)/2):f===4?paeth(a,b,z):0))&255;}}
 const data=new Uint8Array(w*h*4);for(let i=0;i<w*h;i++){data.set(px.subarray(i*c,i*c+3),4*i);data[4*i+3]=c===4?px[i*c+3]:255;}return {width:w,height:h,data};
}
function pngEncode(w,h,pixels,deflate){
 const c=pixels.length===w*h*4?4:3,stride=w*c,raw=new Uint8Array(h*(stride+1));
 for(let y=0;y<h;y++){raw[y*(stride+1)]=1;for(let x=0;x<stride;x++)raw[y*(stride+1)+x+1]=(pixels[y*stride+x]-(x>=c?pixels[y*stride+x-c]:0))&255;}
 const be=n=>[(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255],ct=Array.from({length:256},(_,i)=>{let v=i;for(let j=0;j<8;j++)v=v&1?0xedb88320^(v>>>1):v>>>1;return v>>>0;});
 function chunk(name,data){const chars=[...name].map(x=>x.charCodeAt(0));let crc=0xffffffff;for(const x of chars)crc=ct[(crc^x)&255]^(crc>>>8);for(const x of data)crc=ct[(crc^x)&255]^(crc>>>8);const out=new Uint8Array(data.length+12);out.set(be(data.length));out.set(chars,4);out.set(data,8);out.set(be((crc^0xffffffff)>>>0),data.length+8);return out;}
 const a=[new Uint8Array([137,80,78,71,13,10,26,10]),chunk("IHDR",new Uint8Array([...be(w),...be(h),8,c===4?6:2,0,0,0])),chunk("IDAT",deflate(raw,{level:6})),chunk("IEND",new Uint8Array())];let p=0;const out=new Uint8Array(a.reduce((s,x)=>s+x.length,0));for(const x of a){out.set(x,p);p+=x.length;}return out;
}
const clamp=(a,b,x)=>Math.max(a,Math.min(b,x));
const smooth=(a,b,x)=>{const t=clamp(0,1,(x-a)/(b-a));return t*t*(3-2*t)};
const sub=(a,b)=>a.map((p,i)=>p-b[i]),dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const unit=a=>{let l=Math.hypot(...a)||1;return a.map(x=>x/l)},dist=(a,b)=>dot(sub(a,b),sub(a,b));
const noise=(x,y)=>{const v=Math.sin(x*127.1+y*311.7)*43758.5453;return v-Math.floor(v)};
function sample(im,u,v,repeat=false){
 const wrap=t=>repeat?((t%1)+1)%1:clamp(0,.999999,t),x=wrap(u)*(im.width-1),y=wrap(v)*(im.height-1),i=Math.floor(x),j=Math.floor(y),a=x-i,b=y-j;
 const at=(x,y,k)=>im.data[(Math.min(im.height-1,y)*im.width+Math.min(im.width-1,x))*4+k];
 return [0,1,2,3].map(k=>(1-b)*((1-a)*at(i,j,k)+a*at(i+1,j,k))+b*((1-a)*at(i,j+1,k)+a*at(i+1,j+1,k)));
}
function texture(w,h,fn,deflate,repeat=false){
 const data=new Uint8Array(w*h*4);for(let y=0;y<h;y++)for(let x=0;x<w;x++){let q=fn(x,y,w,h);for(let k=0;k<4;k++)data[(y*w+x)*4+k]=clamp(0,255,Math.round(q[k]??255));}return {width:w,height:h,data,bytes:pngEncode(w,h,data,deflate),mime:"image/png",repeat};
}
function build(old,baseG,hairG,bootG,{inflate,deflate,jpeg,jpegEncode}){
 const pos=[],uv=[],originalNormals=[],faces=[],mats=old.j.materials.map(m=>({name:m.name,rgb:m.pbrMetallicRoughness.baseColorFactor.slice(0,3).map(x=>Math.pow(x,1/2.2)),rough:m.pbrMetallicRoughness.roughnessFactor,metal:0})),textures=[];
 const vertex=(p,u,n=[0,0,0])=>{const i=pos.push(p)-1;uv.push(u);originalNormals.push(n);return i;};
 const add=(cs,mat,surface)=>{for(let k=1;k+1<cs.length;k++)faces.push({v:[cs[0],cs[k],cs[k+1]],mat,surface});};
 const addTex=(tex,name)=>{tex.name=name;return textures.push(tex)-1;};
 const key=u=>u.map(x=>Math.round(x*1e5)).join(":");
 // Preserve source float32 UVs exactly. Weld equal position/UV pairs within a surface.
 for(const mesh of old.j.meshes){const s=mesh.name.replace("rs2_","");if(["hair","eyes","brows"].includes(s))continue;const lookup=new Map();
  for(const p of mesh.primitives){const a=read(old,p.attributes.POSITION),n=read(old,p.attributes.NORMAL),u=read(old,p.attributes.TEXCOORD_0),ix=read(old,p.indices).flat(),vv=a.map((v,i)=>{const k=[...v,...u[i]].map(x=>x.toPrecision(8)).join(":");let j=lookup.get(k);if(j===undefined){j=vertex(v,u[i],n[i]);lookup.set(k,j);}return j;});for(let i=0;i<ix.length;i+=3)add([vv[ix[i]],vv[ix[i+1]],vv[ix[i+2]]],s==="body"?0:p.material,s);}
 }
 const bodyIds=[...new Set(faces.filter(f=>f.surface==="body").flatMap(f=>f.v))];
 const base=baseG.j.meshes[0].primitives[0],bp=read(baseG,base.attributes.POSITION),bu=read(baseG,base.attributes.TEXCOORD_0),bm=read(baseG,base.targets[1].POSITION),ref=bp.map((p,i)=>p.map((x,k)=>x+bm[i][k]));
 const uvMap=new Map(bodyIds.map(i=>[key(uv[i]),pos[i]])),pairs=[];
 for(let i=0;i<bu.length;i++){const t=uvMap.get(key(bu[i]));if(t)pairs.push({a:ref[i],b:t,d:sub(t,ref[i])});}
 if(pairs.length<13800)throw Error("UV match "+pairs.length);
 function fit(v,pool){let close=[];for(const p of pool){const d=dist(v,p.a);if(close.length<6||d<close[5].d){close.push({p,d});close.sort((a,b)=>a.d-b.d);if(close.length>6)close.pop();}}const w=close.map(o=>1/(.000018+o.d)),t=w.reduce((a,b)=>a+b,0);return v.map((x,k)=>x+close.reduce((s,o,i)=>s+o.p.d[k]*w[i]/t,0));}
 function attach(g,pool,mat,surface,meshIndex=0,primitiveIndex=0){const p=g.j.meshes[meshIndex].primitives[primitiveIndex],a=read(g,p.attributes.POSITION),n=read(g,p.attributes.NORMAL),m=read(g,p.targets[1].POSITION),u=read(g,p.attributes.TEXCOORD_0),ix=read(g,p.indices).flat(),vv=a.map((x,i)=>vertex(fit(x.map((v,k)=>v+m[i][k]),pool),u[i],n[i]));for(let i=0;i<ix.length;i+=3)add([vv[ix[i]],vv[ix[i+1]],vv[ix[i+2]]],mat,surface);return ix.length/3;}
 function decode(g,i){const o=imageBytes(g,i);return o.mime==="image/png"?pngDecode(o.bytes,inflate):jpeg(o.bytes,{useTArray:true,formatAsRGBA:true});}
 // The CC0 UV skin is a detail source, not a copied character identity. Colour-grade
 // it and paint a mild lower-face pigment mask in world-space projected onto the UV atlas.
 const skin=decode(baseG,1);
 let st=texture(1024,1024,(x,y,w,h)=>{const s=sample(skin,(x+.5)/w,(y+.5)/h);return [s[0]*.88+3,s[1]*.70+2,s[2]*.58+2,255];},deflate);
 for(const f of faces.filter(f=>f.surface==="body")){const [A,B,C]=f.v.map(i=>[uv[i][0]*1023,uv[i][1]*1023,pos[i]]);if(Math.max(A[2][1],B[2][1],C[2][1])<1.53||Math.min(A[2][1],B[2][1],C[2][1])>1.65)continue;const den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1]);if(Math.abs(den)<1e-8)continue;
  for(let y=Math.max(0,Math.floor(Math.min(A[1],B[1],C[1])));y<=Math.min(1023,Math.ceil(Math.max(A[1],B[1],C[1])));y++)for(let x=Math.max(0,Math.floor(Math.min(A[0],B[0],C[0])));x<=Math.min(1023,Math.ceil(Math.max(A[0],B[0],C[0])));x++){let u=((B[1]-C[1])*(x-C[0])+(C[0]-B[0])*(y-C[1]))/den,v=((C[1]-A[1])*(x-C[0])+(A[0]-C[0])*(y-C[1]))/den,w=1-u-v;if(Math.min(u,v,w)<0)continue;let [px,py,pz]=[0,1,2].map(k=>u*A[2][k]+v*B[2][k]+w*C[2][k]);if(Math.abs(px)>.077||pz<.047)continue;let jaw=smooth(1.532,1.56,py)*(1-smooth(1.592+Math.abs(px)*.40,1.626+Math.abs(px)*.16,py))*smooth(.048,.080,pz),d=clamp(0,.17,jaw*(.055+.09*noise(x,y))),i=(y*1024+x)*4;st.data[i]*=(1-d);st.data[i+1]*=(1-d*.8);st.data[i+2]*=(1-d*.5);}}
 st.bytes=jpegEncode({width:1024,height:1024,data:st.data},90).data;st.mime="image/jpeg";
 mats[0]={name:"skin_olive",rgb:[1,1,1],rough:.72,tex:addTex(st,"skin_albedo_elden"),normal:addTex({...imageBytes(baseG,0),repeat:false},"skin_micro_normal_cc0")};
 const hair=decode(hairG,0);
 const ht=texture(512,512,(x,y,w,h)=>{const s=sample(hair,(x+.5)/w,(y+.5)/h),g=(s[0]+s[1]+s[2])/765;return [34+g*60,21+g*40,13+g*27,s[3]];},deflate);
 mats[4]={name:"hair_swept_chestnut",rgb:[1,1,1],rough:.65,tex:addTex(ht,"hair_strands"),alpha:true,doubleSided:true};
 const hairTriangles=attach(hairG,pairs.filter(p=>p.a[1]>1.48),4,"hair");
 // Authored eyelid-adjacent assets and genuine iris texture, fitted to the same face.
 const facePool=pairs.filter(p=>p.a[1]>1.48&&p.a[2]>.065);
 const ei=decode(baseG,4);
 const et=texture(512,512,(x,y,w,h)=>{const a=sample(ei,(x+.5)/w,(y+.5)/h);return [a[0],a[1],a[2],255];},deflate);et.bytes=jpegEncode({width:512,height:512,data:et.data},91).data;et.mime="image/jpeg";
 const etId=addTex(et,"eye_iris_and_sclera");
 mats[6]={name:"eye_sclera",rgb:[.95,.93,.91],rough:.27,tex:etId};
 mats[7]={name:"eye_hazel",rgb:[.62,.45,.29],rough:.29,tex:etId};
 attach(baseG,facePool,6,"eyes",3,0);
 attach(baseG,facePool,7,"eyes",3,1);
 const brow=decode(baseG,2),brt=texture(256,256,(x,y,w,h)=>{const a=sample(brow,(x+.5)/w,(y+.5)/h),g=(a[0]+a[1]+a[2])/765;return [38+g*35,24+g*24,15+g*16,a[3]];},deflate);
 mats[9]={name:"brow_chestnut",rgb:[1,1,1],rough:.76,tex:addTex(brt,"brow_strands"),alpha:true,doubleSided:true};attach(baseG,facePool,9,"brows",1,0);

 const boot=decode(bootG,0),bt=texture(256,256,(x,y,w,h)=>{const s=sample(boot,(x+.5)/w,(y+.5)/h),g=(s[0]+s[1]+s[2])/765;return [32+g*76,22+g*51,14+g*35,255];},deflate);
 bt.bytes=jpegEncode({width:256,height:256,data:bt.data},87).data;bt.mime="image/jpeg";mats[3]={name:"boots_leather",rgb:[1,1,1],rough:.78,tex:addTex(bt,"boots_leather")};
 const bootTriangles=attach(bootG,pairs.filter(p=>p.a[1]<.28),3,"boots");for(const i of new Set(faces.filter(f=>f.surface==="boots").flatMap(f=>f.v))){let p=pos[i],n=originalNormals[i],d=.003+.004*smooth(.08,.15,p[1]);pos[i]=p.map((x,k)=>x+n[k]*d); }
 const linen=texture(128,128,(x,y)=>{let n=noise(x,y)-.5,t=4*Math.sin(x*Math.PI/2)*Math.cos(y*Math.PI/2)+4*Math.sin(y*Math.PI/2);return [165+t+9*n,151+t+9*n,121+t+8*n,255];},deflate,true);
 const wool=texture(128,128,(x,y)=>{let n=noise(x+11,y)-.5,t=3*Math.sin((x+y)*Math.PI/2);return [57+t+7*n,66+t+7*n,65+t+7*n,255];},deflate,true);
 const weave=texture(128,128,(x,y)=>[128+13*Math.cos(x*Math.PI/2),128+13*Math.cos(y*Math.PI/2),252,255],deflate,true);
 const nm=addTex(weave,"woven_normal");
 mats[1]={name:"linen_undyed",rgb:[1,1,1],rough:.91,tex:addTex(linen,"linen_weave"),normal:nm};
 mats[2]={name:"charcoal_wool",rgb:[1,1,1],rough:.88,tex:addTex(wool,"wool_weave"),normal:nm};
 const trim=mats.push({name:"stitched_warm_trim",rgb:[.49,.42,.31],rough:.84})-1,leather=mats.push({name:"waist_belt_leather",rgb:[.25,.16,.095],rough:.75})-1,brass=mats.push({name:"antique_brass",rgb:[.61,.48,.25],rough:.44,metal:.75})-1;
 // Re-tailor the existing undershirt and trousers with nonuniform cloth slack.
 for(const s of ["linen_tunic","trousers"]){const ids=[...new Set(faces.filter(f=>f.surface===s).flatMap(f=>f.v))];for(const i of ids){const [x,y,z]=pos[i],n=originalNormals[i],d=s==="linen_tunic"?.007+.006*Math.sin(58*x+15*y+8*z)*smooth(.88,1.05,y)*(1-smooth(1.35,1.49,y)):(.005+.003*Math.sin(42*y+16*x+8*z))*smooth(.15,.26,y)-.004*(1-smooth(.16,.24,y));pos[i]=pos[i].map((p,k)=>p+n[k]*d);uv[i]=[Math.atan2(x,z)*1.6,y*6];}}
 const N=64,rows=10,sk=[];
 for(let j=0;j<=rows;j++){const t=j/rows,y=.99-.235*t,rx=.193+.061*t,rz=.160+.004*t,row=[];for(let k=0;k<N;k++){const a=k/N*Math.PI*2,f=(.003+.008*t)*Math.sin(7*a+.5*t)+.0025*Math.cos(13*a-t);const sp=x=>Math.sign(x)*Math.pow(Math.abs(x),.65);row.push(vertex([(rx+f)*sp(Math.sin(a)),y+.008*t*Math.cos(2*a),(rz+f)*sp(Math.cos(a))-.004],[k/N*9,t*3]));}sk.push(row);}
 for(let j=0;j<rows;j++)for(let k=0;k<N;k++){const n=(k+1)%N;add([sk[j][k],sk[j+1][k],sk[j+1][n],sk[j][n]],j===rows-1?trim:1,"tunic_skirt");}
 // Fit the belt to horizontal cross-sections of the actual tunic and skirt
 // rather than a fixed ellipse. Ray/segment intersections preserve clearances.
 function section(y){const segs=[];for(const f of faces){if(!["linen_tunic","tunic_skirt"].includes(f.surface))continue;const p=f.v.map(i=>pos[i]),out=[];for(let k=0;k<3;k++){const a=p[k],b=p[(k+1)%3];if((a[1]<y)===(b[1]<y))continue;const t=(y-a[1])/(b[1]-a[1]);out.push([a[0]+t*(b[0]-a[0]),a[2]+t*(b[2]-a[2])+.004]);}if(out.length===2)segs.push(out);}return segs;}
 function radii(y){const segs=section(y),r=[];for(let k=0;k<N;k++){const a=k/N*Math.PI*2,dx=Math.sin(a),dz=Math.cos(a);let best=0;for(const [A,B] of segs){const ex=B[0]-A[0],ez=B[1]-A[1],det=dx*ez-dz*ex;if(Math.abs(det)<1e-10)continue;const d=(A[0]*ez-A[1]*ex)/det,t=(A[0]*dz-A[1]*dx)/det;if(d>0&&t>=-1e-5&&t<=1.00001)best=Math.max(best,d);}if(!best)best=1/Math.sqrt((dx/.20)**2+(dz/.17)**2);r.push(best);}
 return r.map((v,k)=>Math.max(v,r[(k+N-1)%N]*.995,r[(k+1)%N]*.995)+.012);}
 const ys=Array.from({length:9},(_,i)=>1.011-.049*i/8),rad=ys.map(radii),band=[];
 // Use the full measured vertical envelope, preventing intermediate cloth peaks
 // from cutting through the belt. The belt is a continuous piece of leather.
 const envelope=Array.from({length:N},(_,k)=>Math.max(...rad.map(row=>row[k]))+.004);
 const bandTex=texture(256,64,(x,y)=>{const grain=(noise(x,y)-.5)*12,edge=y<4||y>59,thread=(y===6||y===57)&&x%8<4;return thread?[118,86,52,255]:edge?[53+grain,35+grain,20+grain,255]:[75+grain,48+grain,28+grain,255];},deflate,true);
 mats[leather]={name:"waist_belt_leather",rgb:[1,1,1],rough:.78,tex:addTex(bandTex,"belt_grain_stitch")};
 for(let j=0;j<4;j++){let row=[],y=j%2===0?ys[0]:ys[8];for(let k=0;k<N;k++){const a=k/N*Math.PI*2,r=envelope[k]-(j>=2?.005:0);row.push(vertex([r*Math.sin(a),y,r*Math.cos(a)-.004],[k/N*4,j%2]));}band.push(row);}
 for(let k=0;k<N;k++){const n=(k+1)%N;for(const [a,b] of [[0,1],[1,3],[3,2],[2,0]])add([band[a][k],band[b][k],band[b][n],band[a][n]],leather,"belt");}
 const buckleZ=envelope[0]+.001;
 function box(center,sz,mat,surface){const [a,b,c]=sz.map(v=>v/2),p=[[-a,-b,-c],[a,-b,-c],[a,b,-c],[-a,b,-c],[-a,-b,c],[a,-b,c],[a,b,c],[-a,b,c]].map(q=>vertex(q.map((v,k)=>v+center[k]),[0,0]));for(const f of [[0,3,2,1],[4,5,6,7],[0,1,5,4],[3,7,6,2],[0,4,7,3],[1,2,6,5]])add(f.map(i=>p[i]),mat,surface);}
 for(const [x,y,w,h] of [[-.028,.985,.008,.047],[.028,.985,.008,.047],[0,1.005,.064,.007],[0,.965,.064,.007],[0,.985,.008,.039]])box([x,y,buckleZ],[w,h,.009],brass,"buckle");
 // Neck and sleeve edge trim: detect actual open boundaries, excluding UV split seams.
 const bmap=new Map(),pk=i=>pos[i].map(x=>Math.round(x*1e5)).join(":");
 for(const f of faces.filter(f=>f.surface==="linen_tunic"))for(let k=0;k<3;k++){const a=f.v[k],b=f.v[(k+1)%3],id=[pk(a),pk(b)].sort().join("/");if(!bmap.has(id))bmap.set(id,[]);bmap.get(id).push({a,b,f});}
 for(const list of bmap.values()){if(list.length!==1)continue;const {a,b,f}=list[0],A=pos[a],B=pos[b];if(Math.max(A[1],B[1])<1.05||dist(A,B)<1e-9)continue;const C=pos[f.v.find(v=>v!==a&&v!==b)],normal=unit(cross(sub(B,A),sub(C,A))),edge=unit(sub(B,A)),inside=unit(cross(normal,edge)),w=.0035;const strip=[A,B,B.map((x,k)=>x+inside[k]*w),A.map((x,k)=>x+inside[k]*w)].map(p=>vertex(p.map((x,k)=>x+normal[k]*.0018),[0,0]));add(strip,trim,"tunic_stitching");}
 // A modest tailored placket and lacing, projected onto the actual cloth.
 // Keeps the base tunic functional rather than turning it into an armour set.
 const frontFaces=faces.filter(f=>f.surface==="linen_tunic"&&f.v.every(i=>pos[i][1]>1.24&&Math.abs(pos[i][0])<.11));
 function clothZ(x,y){let z=-Infinity;for(const f of frontFaces){const [A,B,C]=f.v.map(i=>pos[i]),den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1]);if(Math.abs(den)<1e-10)continue;const a=((B[1]-C[1])*(x-C[0])+(C[0]-B[0])*(y-C[1]))/den,b=((C[1]-A[1])*(x-C[0])+(A[0]-C[0])*(y-C[1]))/den,c=1-a-b;if(Math.min(a,b,c)>=-1e-5)z=Math.max(z,a*A[2]+b*B[2]+c*C[2]);}return z;}
 function projectedRibbon(x0,y0,x1,y1,w,mat,surface){const dx=x1-x0,dy=y1-y0,len=Math.hypot(dx,dy),nx=-dy/len,ny=dx/len;let last=null;for(let i=0;i<=12;i++){const t=i/12,xx=x0+dx*t,yy=y0+dy*t,row=[];for(const side of [-1,1]){const x=xx+side*w*nx/2,y=yy+side*w*ny/2,z=clothZ(x,y);if(!Number.isFinite(z))continue;row.push(vertex([x,y,z+.0032],[t,(side+1)/2]));}if(row.length===2&&last)add([last[0],row[0],row[1],last[1]],mat,surface);last=row.length===2?row:null;}}
 projectedRibbon(-.009,1.420,-.009,1.315,.006,trim,"tunic_placket");
 projectedRibbon(.009,1.420,.009,1.315,.006,trim,"tunic_placket");
 for(let i=0;i<3;i++){let y=1.402-i*.025;projectedRibbon(-.009,y,.009,y-.015,.003,leather,"tunic_lacing");projectedRibbon(.009,y,-.009,y-.015,.003,leather,"tunic_lacing");}
 // Conservative edge collapse on the actual body. Lock UV seams and boundaries,
 // head, hands, elbows and knees. Reject collapses with local orientation flips.
 let bf=faces.filter(f=>f.surface==="body"),before=bf.length;
 const target=24200;
 for(let round=0;round<14&&bf.length>target;round++){
  const adj=new Map(),edges=new Map(),ns=new Map();
  for(let i=0;i<bf.length;i++){let f=bf[i],v=f.v,n=unit(cross(sub(pos[v[1]],pos[v[0]]),sub(pos[v[2]],pos[v[0]])));
   for(let k=0;k<3;k++){const a=v[k],b=v[(k+1)%3];if(!adj.has(a))adj.set(a,new Set());adj.get(a).add(i);if(!ns.has(a))ns.set(a,[0,0,0]);ns.set(a,ns.get(a).map((x,j)=>x+n[j]));let id=[a,b].sort((a,b)=>a-b).join(":");if(!edges.has(id))edges.set(id,{a:Math.min(a,b),b:Math.max(a,b),fs:[]});edges.get(id).fs.push(i);}
  }
  const boundary=new Set();for(const e of edges.values())if(e.fs.length!==2){boundary.add(e.a);boundary.add(e.b);}
  const safe=v=>{let [x,y]=pos[v];return !boundary.has(v)&&y<1.47&&y>.20&&Math.abs(x)<.31&&Math.abs(y-.47)>.05&&Math.abs(y-1.26)>.06;};
  const cand=[];for(const e of edges.values()){if(e.fs.length!==2||!safe(e.a)||!safe(e.b))continue;let a=unit(ns.get(e.a)),b=unit(ns.get(e.b)),len=dist(pos[e.a],pos[e.b]);if(dot(a,b)<.94||len>.0012)continue;cand.push({...e,cost:len*(1+12*(1-dot(a,b)))});}cand.sort((a,b)=>a.cost-b.cost);
  const busy=new Set(),map=new Map();let count=0;
  for(const e of cand){if(bf.length-2*count<=target)break;const {a,b}=e;if(busy.has(a)||busy.has(b))continue;const af=adj.get(a),bfs=adj.get(b),na=new Set([...af].flatMap(i=>bf[i].v)),nb=new Set([...bfs].flatMap(i=>bf[i].v));if([...na].filter(v=>v!==a&&v!==b&&nb.has(v)).length!==2)continue;let ok=true;for(const i of bfs){const v=bf[i].v;if(v.includes(a))continue;const n=unit(cross(sub(pos[v[1]],pos[v[0]]),sub(pos[v[2]],pos[v[0]]))),q=v.map(v=>v===b?a:v),m=unit(cross(sub(pos[q[1]],pos[q[0]]),sub(pos[q[2]],pos[q[0]])));if(dot(n,m)<.78){ok=false;break;}}if(!ok)continue;map.set(b,a);for(const v of [...na,...nb])busy.add(v);count++;}
  if(!count)break;bf=bf.map(f=>({...f,v:f.v.map(v=>map.get(v)??v)})).filter(f=>new Set(f.v).size===3);
 }
 let all=faces.filter(f=>f.surface!=="body").concat(bf),ns=pos.map(()=>[0,0,0]),degenerate=0;
 all=all.filter(f=>{const [a,b,c]=f.v.map(i=>pos[i]),n=cross(sub(b,a),sub(c,a));if(Math.hypot(...n)<1e-10){degenerate++;return false;}for(const i of f.v)for(let k=0;k<3;k++)ns[i][k]+=n[k];return true;});
 // Preserve CC0 authored hair/boot normals and smooth original body UV seams.
 const normals=ns.map((n,i)=>Math.hypot(...n)>1e-10?unit(n):unit(originalNormals[i]));
 const sourceNormalSurfaces=new Set(["body","hair","boots","eyes","brows"]);
 for(const f of all)if(sourceNormalSurfaces.has(f.surface))for(const i of f.v)if(Math.hypot(...originalNormals[i])>.5)normals[i]=unit(originalNormals[i]);
 const stats={triangles:all.length,bodyTriangles:bf.length,bodyTrianglesBefore:before,removedBodyTriangles:before-bf.length,uvMatches:pairs.length,hairTriangles,bootTriangles,degenerateRemoved:degenerate,surfaces:Object.fromEntries([...new Set(all.map(f=>f.surface))].map(s=>[s,all.filter(f=>f.surface===s).length])),textureCount:textures.length,rigged:false};
 return {pos,uv,faces:all,mats,textures,normals,stats};
}
function writeGLB(m){
 const {pos,uv,normals,faces,mats,textures}=m,j={asset:{version:"2.0",generator:"Eldervale RS2.1 authored asset adaptation"},scene:0,scenes:[{nodes:[0]}],nodes:[{name:"RS21_unrigged_candidate",children:[]}],meshes:[],materials:[],images:[],textures:[],samplers:[{magFilter:9729,minFilter:9987,wrapS:33071,wrapT:33071},{magFilter:9729,minFilter:9987,wrapS:10497,wrapT:10497}],buffers:[],bufferViews:[],accessors:[]};
 const chunks=[];let offset=0;
 function view(u,target){const pad=(4-u.length%4)%4,v={buffer:0,byteOffset:offset,byteLength:u.length};if(target)v.target=target;const i=j.bufferViews.push(v)-1;chunks.push(u,new Uint8Array(pad));offset+=u.length+pad;return i;}
 function acc(arr,type,ct,target){const k={SCALAR:1,VEC2:2,VEC3:3}[type],a={bufferView:view(new Uint8Array(arr.buffer,arr.byteOffset,arr.byteLength),target),componentType:ct,count:arr.length/k,type};if(type==="VEC3"&&target===34962){a.min=[Infinity,Infinity,Infinity];a.max=[-Infinity,-Infinity,-Infinity];for(let i=0;i<arr.length;i++){const k=i%3;a.min[k]=Math.min(a.min[k],arr[i]);a.max[k]=Math.max(a.max[k],arr[i]);}}return j.accessors.push(a)-1;}
 for(const t of textures){const im=j.images.push({name:t.name,mimeType:t.mime,bufferView:view(t.bytes)})-1;j.textures.push({sampler:t.repeat?1:0,source:im});}
 for(const m of mats){const mat={name:m.name,pbrMetallicRoughness:{baseColorFactor:[...m.rgb.map(x=>Math.pow(x,2.2)),1],metallicFactor:m.metal??0,roughnessFactor:m.rough},doubleSided:!!m.doubleSided};if(m.tex!==undefined)mat.pbrMetallicRoughness.baseColorTexture={index:m.tex};if(m.normal!==undefined)mat.normalTexture={index:m.normal,scale:.32};if(m.alpha){mat.alphaMode="MASK";mat.alphaCutoff=.32;}j.materials.push(mat);}
 let vertices=0;
 for(const surface of [...new Set(faces.map(f=>f.surface))]){const prim=[];
  for(let mat=0;mat<mats.length;mat++){const fs=faces.filter(f=>f.surface===surface&&f.mat===mat);if(!fs.length)continue;const map=new Map(),p=[],n=[],u=[],ix=[];for(const f of fs)for(const v of f.v){let i=map.get(v);if(i===undefined){i=map.size;map.set(v,i);p.push(...pos[v]);n.push(...normals[v]);u.push(...uv[v]);}ix.push(i);}if(map.size>65535)throw Error("Index overflow");vertices+=map.size;prim.push({attributes:{POSITION:acc(new Float32Array(p),"VEC3",5126,34962),NORMAL:acc(new Float32Array(n),"VEC3",5126,34962),TEXCOORD_0:acc(new Float32Array(u),"VEC2",5126,34962)},indices:acc(new Uint16Array(ix),"SCALAR",5123,34963),material:mat,mode:4});}
  j.nodes[0].children.push(j.nodes.push({name:"rs21_"+surface,mesh:j.meshes.push({name:"rs21_"+surface,primitives:prim})-1})-1);
 }
 j.buffers=[{byteLength:offset}];const str=JSON.stringify(j),js=new Uint8Array(Math.ceil(str.length/4)*4).fill(32);for(let i=0;i<str.length;i++)js[i]=str.charCodeAt(i);const b=new Uint8Array(28+js.length+offset),d=new DataView(b.buffer);d.setUint32(0,0x46546c67,true);d.setUint32(4,2,true);d.setUint32(8,b.length,true);d.setUint32(12,js.length,true);d.setUint32(16,0x4e4f534a,true);b.set(js,20);d.setUint32(20+js.length,offset,true);d.setUint32(24+js.length,0x004e4942,true);let cursor=28+js.length;for(const a of chunks){b.set(a,cursor);cursor+=a.length;}if(cursor!==b.length)throw Error("GLB length");return {glb:b,json:j,vertices};
}
function render(model,deflate,detail=false){
 const W=960,H=600,rgb=new Uint8Array(W*H*3),zbuf=new Float32Array(W*H).fill(-Infinity),{pos,normals,faces,mats,uv,textures}=model,light=unit([-.45,.72,.72]),fill=unit([.72,.23,.55]),rim=unit([.4,.55,-.7]);
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){let k=(y*W+x)*3,v=36+Math.round(13*(1-Math.abs(y-H*.5)/(H*.5)));rgb[k]=v;rgb[k+1]=v+5;rgb[k+2]=v+8;if(x===319||x===639)rgb[k]=rgb[k+1]=rgb[k+2]=77;}
 for(const [panel,a] of (detail?[[0,0],[1,.70],[2,Math.PI/2]]:[[0,0],[1,.70],[2,Math.PI]])){const c=Math.cos(a),s=Math.sin(a),scale=detail?1110:253,cx=160+panel*320,cy=detail?Math.round(310+scale*1.665):557,pp=pos.map(([x,y,z])=>[cx+scale*(c*x-s*z),cy-scale*y,s*x+c*z]),nn=normals.map(([x,y,z])=>[c*x-s*z,y,s*x+c*z]);
  for(const f of faces){const ids=f.v,[A,B,C]=ids.map(i=>pp[i]),den=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1]);if(Math.abs(den)<1e-6)continue;const loX=Math.max(panel*320,Math.floor(Math.min(A[0],B[0],C[0]))),hiX=Math.min(panel*320+318,Math.ceil(Math.max(A[0],B[0],C[0]))),loY=Math.max(0,Math.floor(Math.min(A[1],B[1],C[1]))),hiY=Math.min(H-1,Math.ceil(Math.max(A[1],B[1],C[1]))),mat=mats[f.mat],tu=ids.map(i=>uv[i]),tex=mat.tex===undefined?null:textures[mat.tex];
   for(let y=loY;y<=hiY;y++)for(let x=loX;x<=hiX;x++){const px=x+.5,py=y+.5,u=((B[1]-C[1])*(px-C[0])+(C[0]-B[0])*(py-C[1]))/den,v=((C[1]-A[1])*(px-C[0])+(A[0]-C[0])*(py-C[1]))/den,w=1-u-v;if(Math.min(u,v,w)<-1e-6)continue;const z=u*A[2]+v*B[2]+w*C[2],i=y*W+x;if(z<=zbuf[i])continue;let color=mat.rgb.map(x=>x*255);if(tex){const sm=sample(tex,u*tu[0][0]+v*tu[1][0]+w*tu[2][0],u*tu[0][1]+v*tu[1][1]+w*tu[2][1],tex.repeat);if(mat.alpha&&sm[3]<82)continue;color=color.map((x,k)=>x*sm[k]/255);}zbuf[i]=z;let n=unit(nn[ids[0]].map((x,k)=>u*x+v*nn[ids[1]][k]+w*nn[ids[2]][k]));if(mat.doubleSided&&n[2]<0)n=n.map(x=>-x);const shade=.52+.54*Math.max(0,dot(n,light))+.20*Math.max(0,dot(n,fill))+.12*Math.max(0,dot(n,rim));for(let k=0;k<3;k++)rgb[i*3+k]=Math.min(255,Math.round(color[k]*shade));}
  }
 }
 return pngEncode(W,H,rgb,deflate);
}

// Load the previous real mesh for a controlled review with the same renderer.
function reviewOriginal(g){const pos=[],uv=[],normals=[],faces=[],mats=g.j.materials.map(m=>({name:m.name,rgb:m.pbrMetallicRoughness.baseColorFactor.slice(0,3).map(x=>Math.pow(x,1/2.2)),rough:m.pbrMetallicRoughness.roughnessFactor,metal:0}));for(const mesh of g.j.meshes)for(const p of mesh.primitives){const a=read(g,p.attributes.POSITION),n=read(g,p.attributes.NORMAL),u=read(g,p.attributes.TEXCOORD_0),ix=read(g,p.indices).flat(),off=pos.length;pos.push(...a);normals.push(...n);uv.push(...u);for(let i=0;i<ix.length;i+=3)faces.push({v:ix.slice(i,i+3).map(k=>k+off),mat:p.material,surface:mesh.name});}return {pos,uv,normals,faces,mats,textures:[]};}
function comparison(oldImage,newImage,inflate,deflate){
 const a=pngDecode(oldImage,inflate),b=pngDecode(newImage,inflate),w=a.width+b.width,h=a.height,out=new Uint8Array(w*h*3);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const src=x<a.width?a:b,i=(y*src.width+(x<a.width?x:x-a.width))*4,j=(y*w+x)*3;out.set(src.data.subarray(i,i+3),j);}return pngEncode(w,h,out,deflate);
}
function thumbnail(img,inflate,deflate){const a=pngDecode(img,inflate),w=240,h=150,data=new Uint8Array(w*h*3);for(let y=0;y<h;y++)for(let x=0;x<w;x++){let q=[0,0,0];for(let j=0;j<4;j++)for(let i=0;i<4;i++){const k=((y*4+j)*a.width+x*4+i)*4;for(let c=0;c<3;c++)q[c]+=a.data[k+c];}for(let c=0;c<3;c++)data[(y*w+x)*3+c]=Math.round(q[c]/16);}return pngEncode(w,h,data,deflate);}
export {parseGLB,read,build,writeGLB,render,reviewOriginal,comparison,thumbnail};
