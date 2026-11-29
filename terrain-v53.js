/* v53 Living Terrain. Original procedural fallbacks; optional Poly Haven CC0 photography. */
(function(){
'use strict';
const clamp=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),smooth=x=>{x=clamp(x);return x*x*(3-2*x)};
const colors=['#70864c','#8d805e','#a6a18b','#625a43','#868978','#aa9b79','#8b8352','#6e6c52','#6b7b55','#8a7353','#635d4e','#a18d6a','#b19c77','#6e705b','#8b8b75','#a58c64','#534b42','#ac8c63','#776b50','#9f9e8d'];
const hash=(x,y,s=0)=>{let k=Math.imul(x+73856093,19349663)^Math.imul(y+83492791,73856093)^Math.imul(s+97531,83492791);k=Math.imul(k^(k>>>13),1274126177);return ((k^(k>>>16))>>>0)/4294967295};
const rgb=s=>[1,3,5].map(i=>parseInt(s.slice(i,i+2),16));
function fallbackTile(id,n){
 const c=rgb(colors[id]),a=new Uint8Array(n*n*4),b=new Uint8Array(n*n*4),heights=new Float32Array(n*n);
 const mod=(a,b)=>(a%b+b)%b;
 function noise(x,y,k,s){let u=x*k/n,v=y*k/n,i=Math.floor(u),j=Math.floor(v),f=smooth(u-i),g=smooth(v-j),h=(a,b)=>hash(mod(i+a,k),mod(j+b,k),s);return (h(0,0)*(1-f)+h(1,0)*f)*(1-g)+(h(0,1)*(1-f)+h(1,1)*f)*g}
 for(let y=0;y<n;y++)for(let x=0;x<n;x++){
  let broad=noise(x,y,7,id),fine=noise(x,y,48,id+31),grain=hash(x,y,id),h=.39+.23*broad+.19*fine+.12*grain,k=.78+.30*broad+.19*fine+.12*grain;
  if([2,4,10,14,19].includes(id)){
   let nx=id===2?6:14,ny=id===2?8:17,u=x*nx/n,v=y*ny/n,iy=Math.floor(v),ix=Math.floor(u+(iy%2)*.5),fx=u+(iy%2)*.5-ix,fy=v-iy;
   let dx=fx-.5+.13*(hash(ix,iy,id)-.5),dy=fy-.5,stone=smooth((.5-Math.max(Math.abs(dx),Math.abs(dy)))*12);
   if(id!==2)stone=smooth((.44-Math.hypot(dx,dy))*10);
   h=.22+.58*stone+.12*fine;k=.53+.47*stone+.20*hash(mod(ix,nx),mod(iy,ny),id)+.10*fine;
  }else if([0,6,8,13].includes(id)){let blade=Math.abs(Math.sin(x*.88+y*.16+fine*6));h+=blade*.12;k+=blade*.13}
  else if([3,9,17,18].includes(id)){let twig=Math.pow(Math.abs(Math.sin(x*.47+y*.83+broad*13)),13);h+=twig*.22;k+=twig*.20}
  else if([5,12,15].includes(id)){let ripple=.5+.5*Math.sin(y*.28+broad*2.7);h+=ripple*.08;k+=ripple*.05}
  let i=(y*n+x)*4;heights[i/4]=clamp(h);for(let j=0;j<3;j++)a[i+j]=Math.round(clamp(c[j]*k,0,255));a[i+3]=255;
 }
 for(let y=0;y<n;y++)for(let x=0;x<n;x++){let i=(y*n+x)*4,h=(x,y)=>heights[mod(y,n)*n+mod(x,n)],dx=(h(x-1,y)-h(x+1,y))*.62,dz=(h(x,y-1)-h(x,y+1))*.62;b[i]=Math.round(clamp(.5+dx)*255);b[i+1]=Math.round(clamp(.5+dz)*255);b[i+2]=Math.round((id===7?.65:id===2?.79:.91)*255);b[i+3]=Math.round(heights[i/4]*255)}
 return [a,b]
}
window.irlTerrainFallbackTile=fallbackTile;
window.irlTerrainFactory=function(o){
 const T=o.T,scene=o.scene,caps=o.renderer.capabilities;
 const desktop=caps.isWebGL2&&caps.maxTextureSize>=2560&&(typeof navigator==='undefined'||(navigator.deviceMemory??4)>=4)&&(typeof matchMedia==='undefined'||!matchMedia('(pointer:coarse)').matches);
 const N=desktop?512:256,P=8,K=N-2*P,cols=5,rows=4,W=cols*N,H=rows*N,albedo=new Uint8Array(W*H*4),relief=new Uint8Array(W*H*4);
 const loaded=[],errors=[],slots=20;
 function pack(id,a,b){let source=Math.sqrt(a.length/4);for(let y=0;y<N;y++)for(let x=0;x<N;x++){let u=Math.floor((x-P+K)%K*source/K),v=Math.floor((y-P+K)%K*source/K),i=(v*source+u)*4,j=(((id/cols|0)*N+y)*W+(id%cols)*N+x)*4;for(let k=0;k<4;k++){albedo[j+k]=a[i+k];relief[j+k]=b[i+k]}}}
 for(let i=0;i<slots;i++)pack(i,...fallbackTile(i,Math.min(K,240)));
 function tex(data,w,h,mipmap=false){let t=new T.DataTexture(data,w,h,T.RGBAFormat,T.UnsignedByteType);t.colorSpace=T.NoColorSpace;t.magFilter=T.LinearFilter;t.minFilter=mipmap&&caps.isWebGL2?T.LinearMipmapLinearFilter:T.LinearFilter;t.generateMipmaps=mipmap&&caps.isWebGL2;t.anisotropy=mipmap?Math.min(8,o.renderer.capabilities.getMaxAnisotropy()):1;t.needsUpdate=true;return t}
 const colorTex=tex(albedo,W,H,true),reliefTex=tex(relief,W,H,true);
 // Continuous masks use exactly the same world coordinates as collision and vegetation.
 const M=384,span=o.edge*2,biomes=new Uint8Array(M*M*4),routes=new Uint8Array(M*M*4),properties=new Uint8Array(M*M*4),localBiomes=new Uint8Array(M*M*4);
 const regionType=g=>/briar|amber|wood/.test(g)?0:/frost|crown|greywatch/.test(g)?1:/eastmere|tide/.test(g)?2:/barley|brickwright/.test(g)?3:/mossfen|verdant/.test(g)?4:-1;
 for(let j=0;j<M;j++)for(let i=0;i<M;i++){
  const x=(i+.5)/M*span-o.edge,z=(j+.5)/M*span-o.edge,k=(j*M+i)*4;
  let wet=0,weights=[0,0,0,0],local=[0,0,0,0];for(let dx of [-.7,.7])for(let dz of [-.7,.7]){let g=o.gateFor(x+dx,z+dz),r=regionType(g);if(r>=0&&r<4)weights[r]+=.25;else if(r===4)wet+=.25;if(g==='frostpine')local[0]+=.25;if(g==='amber')local[1]+=.25;if(g==='verdant')local[2]+=.25;if(g==='greywatch')local[3]+=.25}
  for(let m=0;m<4;m++){biomes[k+m]=Math.round(weights[m]*255);localBiomes[k+m]=Math.round(local[m]*255)}
  const road=o.roadInfo(x,z),bank=Math.abs(x-o.riverCenter(z))-o.riverWidth;
  routes[k]=Math.round((1-smooth((road.distance+.16)/.65))*255);
  routes[k+1]=Math.round(clamp(road.cobble||0)*255);
  routes[k+2]=Math.round((1-smooth((bank-.10)/1.9))*255);
  routes[k+3]=Math.round(wet*255);
 }
 // Rasterize local occupation-specific surfaces without scanning every room at each pixel.
 for(let r of o.rooms){
  let channel=/forge|laboratory|salvage/.test(r.type)?0:/workshop|brick/.test(r.type)?1:/herbal|glasshouse|infirmary/.test(r.type)?2:/inn|market|kitchen|library|museum/.test(r.type)?3:-1;
  if(channel<0)continue;
  let minX=Math.max(0,Math.floor((r.x-r.w/2-2+o.edge)/span*M)),maxX=Math.min(M-1,Math.ceil((r.x+r.w/2+2+o.edge)/span*M));
  let minZ=Math.max(0,Math.floor((r.z-r.d/2-2+o.edge)/span*M)),maxZ=Math.min(M-1,Math.ceil((r.z+r.d/2+2+o.edge)/span*M));
  for(let j=minZ;j<=maxZ;j++)for(let i=minX;i<=maxX;i++){let x=(i+.5)/M*span-o.edge,z=(j+.5)/M*span-o.edge,dx=Math.max(0,Math.abs(x-r.x)-r.w/2),dz=Math.max(0,Math.abs(z-r.z)-r.d/2),a=1-smooth(Math.hypot(dx,dz)/1.65),k=(j*M+i)*4+channel;properties[k]=Math.max(properties[k],Math.round(a*255))}
 }
 const biomeTex=tex(biomes,M,M),roadTex=tex(routes,M,M),propertyTex=tex(properties,M,M),localBiomeTex=tex(localBiomes,M,M);
 const uniforms={terrainColor:{value:colorTex},terrainRelief:{value:reliefTex},terrainBiome:{value:biomeTex},terrainRoad:{value:roadTex},terrainProperty:{value:propertyTex},terrainLocal:{value:localBiomeTex},terrainTile:{value:N},terrainEdge:{value:o.edge},terrainWet:{value:0},terrainFrost:{value:0},terrainSeason:{value:0},terrainQuality:{value:1},terrainDew:{value:0}};
 const mat=new T.MeshStandardMaterial({vertexColors:true,roughness:.88,metalness:0,side:T.DoubleSide});
 mat.onBeforeCompile=shader=>{
  Object.assign(shader.uniforms,uniforms);
  shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 terrainPos;').replace('#include <begin_vertex>','#include <begin_vertex>\nterrainPos=position;');
  shader.fragmentShader=shader.fragmentShader.replace('#include <common>',String.raw`#include <common>
varying vec3 terrainPos;
uniform sampler2D terrainColor,terrainRelief,terrainBiome,terrainRoad,terrainProperty,terrainLocal;
uniform float terrainEdge,terrainWet,terrainFrost,terrainSeason,terrainQuality,terrainDew,terrainTile;
float tHash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float tNoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(tHash(i),tHash(i+vec2(1.,0.)),f.x),mix(tHash(i+vec2(0.,1.)),tHash(i+1.),f.x),f.y);}
vec2 tUV(vec2 p,float id){vec2 tile=vec2(mod(id,5.),floor(id/5.));return (tile+(fract(p)*(terrainTile-16.)+8.)/terrainTile)/vec2(5.,4.);}
void tLayer(inout vec3 c,inout vec4 h,vec2 p,float id,float amount){
 vec2 du=dFdx(p)*(terrainTile-16.)/terrainTile/vec2(5.,4.),dv=dFdy(p)*(terrainTile-16.)/terrainTile/vec2(5.,4.);
 if(amount>.008){vec2 uv=tUV(p,id);
 #if __VERSION__ >= 300
 vec3 a=pow(max(textureGrad(terrainColor,uv,du,dv).rgb,vec3(.001)),vec3(2.2));vec4 b=textureGrad(terrainRelief,uv,du,dv);
 #else
 vec3 a=pow(max(texture2D(terrainColor,uv).rgb,vec3(.001)),vec3(2.2));vec4 b=texture2D(terrainRelief,uv);
 #endif
 c=mix(c,a,amount);h=mix(h,b,amount);}
}
`).replace('#include <color_fragment>',String.raw`#include <color_fragment>
vec2 tp=terrainPos.xz,mask=clamp((tp+terrainEdge)/(2.*terrainEdge),vec2(.001),vec2(.999));
vec4 bio=texture2D(terrainBiome,mask),road=texture2D(terrainRoad,mask),prop=texture2D(terrainProperty,mask),local=texture2D(terrainLocal,mask);
float broad=tNoise(tp*.23),groundPatch=tNoise(tp*.92),small=tNoise(tp*4.8);
vec2 p=tp*.65+vec2(tNoise(tp*.13),tNoise(tp*.13+25.))* .37;
vec3 tc=vec3(.18,.24,.085);vec4 th=vec4(.5,.5,.9,.5);
tLayer(tc,th,p,0.,1.);
tLayer(tc,th,p*.71+13.2,8.,smoothstep(.42,.77,groundPatch)*.65);
tLayer(tc,th,p*.84,6.,bio.a*.92);
tLayer(tc,th,p*.8,15.,bio.a*smoothstep(.35,.68,groundPatch)*.70);
tLayer(tc,th,p*.95,3.,bio.r*.94);
tLayer(tc,th,p*.79,9.,bio.r*smoothstep(.46,.79,broad)*.8);
tLayer(tc,th,p*.63,18.,bio.r*smoothstep(.52,.85,groundPatch)*terrainSeason*.65);
tLayer(tc,th,p*.72,4.,bio.g*.91);
tLayer(tc,th,p*.93,14.,bio.g*smoothstep(.4,.77,groundPatch)*.88);
tLayer(tc,th,p*.77,13.,bio.g*smoothstep(.65,.9,broad)*.68);
tLayer(tc,th,p*.82,5.,bio.b*.95);
tLayer(tc,th,p*.76,12.,bio.b*smoothstep(.35,.68,groundPatch)*.73);
tLayer(tc,th,p*.74,7.,road.a*.65);
tLayer(tc,th,p*.83,8.,road.a*smoothstep(.45,.75,groundPatch)*.65);
tLayer(tc,th,p*.68,18.,local.r*.68);
tLayer(tc,th,p*.95,9.,local.g*smoothstep(.15,.55,groundPatch)*.90);
tLayer(tc,th,p*1.10,0.,local.b*.78);
tLayer(tc,th,p*.81,19.,local.a*smoothstep(.55,.82,broad)*.68);
tLayer(tc,th,p*.78,12.,road.b*.97);
tLayer(tc,th,p*1.1,10.,road.b*smoothstep(.44,.8,groundPatch)*.88);
tLayer(tc,th,p*1.02,16.,prop.r*.90);
tLayer(tc,th,p*1.05,17.,prop.g*.85);
tLayer(tc,th,p*.86,11.,prop.b*.88);
tLayer(tc,th,p*.96,19.,prop.a*.82);
float roadAmount=clamp(road.r+(groundPatch-.5)*.24*4.*road.r*(1.-road.r),0.,1.);
float wheel=pow(.5+.5*cos(tp.y*4.9+sin(tp.x*.47)*.34),6.);
float farmTrack=bio.a*wheel;
tLayer(tc,th,p*1.04,1.,roadAmount*(1.-road.g)*mix(.95,.50+.50*farmTrack,bio.a));
tLayer(tc,th,p*.86,10.,roadAmount*(1.-road.g)*smoothstep(.55,.82,groundPatch)*.63);
tLayer(tc,th,p*.69,2.,roadAmount*road.g);
float distanceFade=1.-smoothstep(15.,60.,length(vViewPosition));
float slope=1.-abs(normalize(cross(dFdx(terrainPos),dFdy(terrainPos))).y);
tLayer(tc,th,p*.91,4.,smoothstep(.16,.55,slope)*(1.-roadAmount)*.82);
float grain=tNoise(tp*19.);float erosion=tNoise(tp*1.7+17.);float micro=1.+((small-.5)*.20+(grain-.5)*.11)*distanceFade;float verge=4.*roadAmount*(1.-roadAmount);float mossJoints=smoothstep(.57,.81,erosion)*road.g*roadAmount; tLayer(tc,th,p*1.6,8.,mossJoints*.24+verge*small*.14);
float puddle=terrainWet*smoothstep(.69,.88,tNoise(tp*.66))*smoothstep(.36,.8,roadAmount+road.b*.6)*(1.-smoothstep(.12,.34,slope));
float frost=terrainFrost*smoothstep(.43,.75,groundPatch)*(1.-roadAmount*.8);
vec3 tint=mix(vec3(.82,.85,.77),vec3(.94,.80,.62),terrainSeason*.20);
tc*=tint*(.82+.31*broad)*micro;tc*=mix(vec3(1.),vec3(.86,.95,1.08),local.r*.65);tc*=mix(vec3(1.),vec3(1.13,.91,.67),local.g*.50);
tc=mix(tc,tc*vec3(.58,.65,.67),terrainWet*.42+puddle*.35);
tc=mix(tc,vec3(.57,.64,.65),frost*.65);
float cavities=(1.-smoothstep(.18,.43,th.a));float ao=clamp(length(vColor.rgb)/.48,.57,1.08)*(1.-cavities*.16*distanceFade);
diffuseColor.rgb=tc*ao;
float tHeight=mix(th.a,.5,1.-distanceFade);
`).replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nroughnessFactor=clamp(mix(th.b,.16,puddle)+frost*.12-terrainWet*.20-terrainDew*.06,.15,1.);')
   .replace('#include <normal_fragment_maps>',String.raw`#include <normal_fragment_maps>
vec3 tsx=dFdx(-vViewPosition),tsy=dFdy(-vViewPosition),tr1=cross(tsy,normal),tr2=cross(normal,tsx);
float td=dot(tsx,tr1);vec3 tg=sign(td)*(dFdx(tHeight)*tr1+dFdy(tHeight)*tr2);
normal=normalize(max(abs(td),.0000001)*normal-tg*.045*terrainQuality*(1.-puddle*.85));
vec3 tNormal=mat3(viewMatrix)*vec3((th.r-.5)*2.,0.,(th.g-.5)*2.);
normal=normalize(normal+tNormal*.42*distanceFade*terrainQuality*(1.-puddle*.85));
`);
 };
 mat.customProgramCacheKey=()=> 'eld-terrain-v67-atlas-r3';
 // Only local, validated filenames from the build-time manifest are accepted.
 const valid=f=>typeof f==='string'&&/^[a-z0-9_]+\.(jpg|png)$/.test(f);
 async function pixels(f){if(!valid(f))throw Error('invalid map filename');let im=await new Promise((ok,no)=>{let a=new Image();a.onload=()=>ok(a);a.onerror=no;a.src='./assets/terrain/'+f});let c=document.createElement('canvas');c.width=c.height=K;let ctx=c.getContext('2d',{willReadFrequently:true});ctx.drawImage(im,0,0,K,K);return ctx.getImageData(0,0,K,K).data}
 async function load(){
  try{const response=await fetch('./assets/terrain/manifest.json');if(!response.ok)throw Error('manifest '+response.status);let list=(await response.json()).textures||[];
   for(let i=0;i<list.length;i+=3){await Promise.all(list.slice(i,i+3).map(async item=>{
    let id=item.tile;if(!Number.isInteger(id)||id<0||id>=slots)return;
    try{let a=await pixels(item.diff),b=fallbackTile(id,K)[1],maps=await Promise.allSettled(['normal','rough','disp'].map(k=>item[k]?pixels(item[k]):Promise.reject(Error('not supplied'))));
     let [norm,rough,height]=maps.map(x=>x.status==='fulfilled'?x.value:null);
     for(let k=0;k<b.length;k+=4){if(norm){b[k]=norm[k];b[k+1]=norm[k+1]}if(rough)b[k+2]=rough[k];if(height)b[k+3]=height[k]}
     pack(id,a,b);loaded.push({slot:id,asset:item.asset,normal:!!norm,roughness:!!rough,height:!!height});
    }catch(e){errors.push({slot:id,asset:item.asset,error:String(e)})}
   }));colorTex.needsUpdate=true;reliefTex.needsUpdate=true;o.invalidate()}
  }catch(e){errors.push({error:String(e)});console.warn('Living terrain photographs unavailable; original atlas retained',e)}
 }
 // Bounded, cosmetic foot-contact effects; no gameplay or XP state.
 const markGeometry=new T.PlaneGeometry(.14,.29),markMat=new T.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:.27,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-3,side:T.DoubleSide});
 const markCanvas=document.createElement('canvas');markCanvas.width=32;markCanvas.height=64;const mc=markCanvas.getContext('2d');mc.fillStyle='rgba(55,43,29,.92)';mc.beginPath();mc.ellipse(16,21,10,18,0,0,Math.PI*2);mc.ellipse(16,47,8,12,0,0,Math.PI*2);mc.fill();markMat.map=new T.CanvasTexture(markCanvas);
 // Small meadow fauna, local deterministic habitat cells. Entirely cosmetic, disabled indoors or in reduced-motion mode.
 const insects=[],wingGeometry=new T.PlaneGeometry(.062,.045),bodyGeometry=new T.SphereGeometry(.014,6,4),wingMaterials=[0xe4c36e,0xc0adce,0xe2d7b6].map(color=>new T.MeshStandardMaterial({color,side:T.DoubleSide,roughness:.83})),insectBody=new T.MeshStandardMaterial({color:0x514b35,roughness:.95});
 for(let i=0;i<8;i++){let group=new T.Group(),body=new T.Mesh(bodyGeometry,insectBody),left=new T.Mesh(wingGeometry,wingMaterials[i%3]),right=new T.Mesh(wingGeometry,wingMaterials[i%3]);left.position.x=-.031;right.position.x=.031;left.rotation.x=right.rotation.x=-Math.PI*.5;group.add(body,left,right);group.visible=false;scene.add(group);insects.push({group,left,right,x:0,z:0,active:false})}
 let habitatX=Infinity,habitatZ=Infinity;
 function updateFauna(v){
  let x=v.x,z=v.z,show=!v.reduce&&!v.inside&&v.mode!=='balanced'&&(v.rain||0)<.1&&(v.day||0)>.45&&(v.temp==null||v.temp>9);
  if(show&&(Math.abs(x-habitatX)>6||Math.abs(z-habitatZ)>6)){
   habitatX=Math.floor(x/6)*6;habitatZ=Math.floor(z/6)*6;
   for(let i=0;i<insects.length;i++){let a=insects[i],xx=habitatX+(hash(i,habitatX|0,77)-.5)*12,zz=habitatZ+(hash(i,habitatZ|0,79)-.5)*12,g=o.gateFor(xx,zz);a.x=xx;a.z=zz;a.active=/alderwick|verdant|barleyfield|briarwood|mossfen/.test(g)&&o.roadInfo(xx,zz).distance>.8&&Math.abs(xx-o.riverCenter(zz))>o.riverWidth+.8&&!o.overlaps?.(xx,zz,.5)}
  }
  for(let i=0;i<insects.length;i++){let a=insects[i];a.group.visible=show&&a.active&&Math.hypot(x-a.x,z-a.z)<11;if(!a.group.visible)continue;let p=now*.9+i*2.399,xx=a.x+.45*Math.sin(p),zz=a.z+.40*Math.cos(p*1.14),y=o.terrain(xx,zz)+.33+.13*Math.sin(p*1.75);a.group.position.set(xx,y,zz);a.group.rotation.y=p;let flap=.85*Math.sin(now*29+i);a.left.rotation.z=flap;a.right.rotation.z=-flap}
 }
 const marks=[],dust=[],dustGeo=new T.BufferGeometry(),dustPos=new Float32Array(96*3),dustCol=new Float32Array(96*3);
 dustGeo.setAttribute('position',new T.BufferAttribute(dustPos,3));dustGeo.setAttribute('color',new T.BufferAttribute(dustCol,3));dustGeo.setDrawRange(0,0);
 const dustMat=new T.PointsMaterial({size:.075,transparent:true,opacity:.45,depthWrite:false,vertexColors:true}),cloud=new T.Points(dustGeo,dustMat);cloud.frustumCulled=false;scene.add(cloud);
 let now=0,last=0,moisture=0,lastStep=-10,side=1;
 function step(x,z,head,kind,running){
  if(now-lastStep<.095||!Number.isFinite(x+z)||['grass','wood','bridge','interior','stone','cave'].includes(kind))return;
  lastStep=now;side=-side;
  if(['dirt','mud','sand','wet','leaves'].includes(kind)){
   let a=marks.find(m=>m.end<=now);
   if(!a&&marks.length<40){let m=new T.Mesh(markGeometry,markMat.clone());m.rotation.x=-Math.PI/2;scene.add(m);a={mesh:m,end:0};marks.push(a)}
   if(a){let xx=x+Math.cos(head)*side*.075,zz=z+Math.sin(head)*side*.075;a.mesh.position.set(xx,o.terrain(xx,zz)+.019,zz);a.mesh.rotation.set(-Math.PI/2,0,-head);a.mesh.visible=true;a.end=now+(kind==='wet'?5:kind==='mud'?12:7);a.start=now}
  }
  for(let i=0;i<(running?5:3)&&dust.length<96;i++){let a=hash(i,Math.floor(now*100),4)*Math.PI*2,s=.25+hash(i,Math.floor(now*100),9)*.35;dust.push({x,y:o.terrain(x,z)+.04,z,vx:Math.cos(a)*s,vz:Math.sin(a)*s,vy:kind==='wet'||kind==='mud'?.7:.35,life:.42,max:.42,wet:kind==='wet'||kind==='mud'})}
 }
 function tick(v){
  now=v.time;let dt=last?Math.min(.10,Math.max(0,now-last)):0;last=now;
  let target=clamp((v.rain||0)*.55),speed=target>moisture?.65:.075;moisture+=(target-moisture)*(1-Math.exp(-dt*speed));
  uniforms.terrainWet.value=moisture;uniforms.terrainFrost.value=Number.isFinite(v.temp)?clamp((3-v.temp)/5)*.8:0;
  let month=new Date().getMonth();uniforms.terrainSeason.value=month>=8&&month<=10?.9:month>=5&&month<=7?.45:.1;
  uniforms.terrainDew.value=clamp(v.gold||0)*(1-moisture)*.45;uniforms.terrainQuality.value=v.mode==='ultra'?1.2:v.mode==='high'?1:.68;
  for(let a of marks){a.mesh.visible=!v.inside&&!v.reduce&&a.end>now;if(a.mesh.visible)a.mesh.material.opacity=.29*clamp((a.end-now)/2)}
  let j=0;for(let i=dust.length-1;i>=0;i--){let p=dust[i];p.life-=dt;if(p.life<=0){dust.splice(i,1);continue}p.x+=p.vx*dt;p.z+=p.vz*dt;p.y+=p.vy*dt;p.vy-=1.1*dt;dustPos.set([p.x,p.y,p.z],j*3);let c=p.wet?[.50,.65,.71]:[.56,.43,.28];dustCol.set(c,j*3);j++}
  updateFauna(v);cloud.visible=!v.inside&&!v.reduce&&j>0;dustGeo.setDrawRange(0,j);dustGeo.attributes.position.needsUpdate=true;dustGeo.attributes.color.needsUpdate=true;
 }
 return {material:mat,load,tick,step,status:()=>({slots,photographicSlots:loaded.length,loaded:[...loaded],fallbackSlots:slots-loaded.length,errors:[...errors],maskResolution:M,atlasTilePixels:K,moisture,footprints:marks.filter(a=>a.end>now).length})}
};
})();
