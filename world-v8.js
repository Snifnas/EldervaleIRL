(()=>{
'use strict';
const old=document.getElementById('scene'),world=document.getElementById('world');
const canvas=document.createElement('canvas');canvas.id='scene';canvas.setAttribute('aria-label','A walkable 3D medieval world with your adventurer');
const gl=canvas.getContext('webgl',{antialias:true,alpha:false,depth:true,preserveDrawingBuffer:false});
if(!gl){let hint=document.createElement('div');hint.className='worldhint';hint.textContent='3D acceleration unavailable on this device. Classic view retained.';world.append(hint);return}
old.replaceWith(canvas);world.classList.add('walkable-world');
const oldCam=world.querySelector('.camera');if(oldCam)oldCam.remove();
const nameTag=document.createElement('div');nameTag.className='worldname';world.append(nameTag);
const label=document.createElement('div');label.className='loclabel';world.append(label);
const hint=document.createElement('div');hint.className='worldhint';hint.textContent='WASD / arrows to walk · Shift to run · Drag to rotate · Scroll to zoom';world.append(hint);
const maplegend=document.createElement('div');maplegend.className='maplegend';maplegend.textContent='N • Quest markers';world.append(maplegend);
const controls=document.createElement('div');controls.className='camera';controls.innerHTML='<button title="Rotate left (Q)">◀</button><button title="Rotate right (E)">▶</button><button title="Zoom out">−</button><button title="Zoom in">+</button><button title="Return to village">⌂</button>';world.querySelector('.worldfoot').append(controls);
const dpad=document.createElement('div');dpad.className='dpad';dpad.innerHTML='<span></span><button data-key="w" aria-label="Walk forward">▲</button><span></span><button data-key="a" aria-label="Walk left">◀</button><button data-key="s" aria-label="Walk backward">▼</button><button data-key="d" aria-label="Walk right">▶</button>';world.append(dpad);
const runbtn=document.createElement('button');runbtn.className='runbtn';runbtn.textContent='Run';world.append(runbtn);
let yaw=.04,targetYaw=.04,zoom=12.8,targetZoom=12.8,pitch=.77,targetPitch=.77,interior=null,entryReturn=null;
let pos={x:0,z:0},camera={x:0,z:0},heading=0,phase=0,walking=false,run=false,runToggle=false,combatWorld=null,combatMotion=null;
function readWorldPosition(){try{let p=JSON.parse(localStorage.getItem(window.irlPositionKey()));if(p&&Number.isFinite(p.x)&&Number.isFinite(p.z)){let factor=p.layout===WORLD_LAYOUT?1:WORLD_EXPANSION,x=p.x*factor,z=p.z*factor;if(Math.abs(x)<WORLD_PLAY_EDGE&&Math.abs(z)<WORLD_PLAY_EDGE)return {x,z}}}catch(e){}return {x:0,z:0}}
function persistWorldPosition(){try{let p=interior&&entryReturn?entryReturn:pos;localStorage.setItem(window.irlPositionKey(),JSON.stringify({x:p.x,z:p.z,layout:WORLD_LAYOUT}))}catch(e){}}
pos=readWorldPosition();camera={...pos};
const vsub=(a,b)=>a.map((v,i)=>v-b[i]),vadd=(a,b)=>a.map((v,i)=>v+b[i]),vmul=(a,k)=>a.map(v=>v*k),dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],unit=a=>vmul(a,1/(Math.hypot(...a)||1)),clamp=(n,a,b)=>Math.max(a,Math.min(b,n));
const hex=s=>typeof s==='string'?[1,3,5].map(i=>parseInt(s.slice(i,i+2),16)/255):s;const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
// Shared analytic height field: original broad shape plus restrained hills, ruts and bank slope.
const terrain=(x,z)=>{x/=worldScale;z/=worldScale;let e=.095*Math.sin(x*.48)*Math.cos(z*.39)+.045*Math.sin(x*1.05+z*.7);if(z<-19)e+=Math.min(.7,(-z-19)*.045);let edge=clamp((Math.hypot(x,z)-20)/19,0,1),bank=clamp((Math.abs(x-(15+1.25*Math.sin(z*.105)))-4)/7,0,1);edge=edge*edge*(3-2*edge);bank=bank*bank*(3-2*bank);e+=edge*bank*(.48+.38*Math.sin(x*.15+z*.10)+.24*Math.cos(z*.18-x*.08));let road=trailDistance(x,z),off=clamp((road+.15)/1.4,0,1),ripple=.055*Math.sin(x*.87+z*.31)*Math.cos(z*.71-x*.41);e+=off*(.07*Math.sin(x*.39-z*.21)+ripple+edge*(.23*Math.sin(x*.24+z*.17)+.14*Math.cos(x*.47-z*.22)));e-=.028*(1-off);
 const hill=(cx,cz,sx,sz)=>Math.exp(-((x-cx)*(x-cx)/(sx*sx)+(z-cz)*(z-cz)/(sz*sz)));
 e+=edge*bank*(2.10*hill(-4,-43,13,10)+1.55*hill(-43,-14,12,16)+.85*hill(-28,3,10,13)+.84*hill(10,43,14,12)-.36*hill(-1,28,12,8));
 let rim=clamp((Math.abs(x-(15+1.25*Math.sin(z*.105)))-3)*1.6,0,1);return -.16+(e+.16)*rim};
const riverCenter=z=>worldScale*(15+1.25*Math.sin(z/worldScale*.105));
let riverWidth=3.0;
let bridgeZ=-1.5;
const onBridge=(x,z)=>Math.abs(z-bridgeZ)<1.5*worldScale&&Math.abs(x-riverCenter(bridgeZ))<4.2*worldScale;
function h(x,z){if(interior?.plan&&Math.abs(x-interior.x)<interior.w/2+.1&&Math.abs(z-interior.z)<interior.d/2+.1)return interior.floor+window.irlInteriorPlan.height(interior.plan,x-interior.x,z-interior.z);if(interior&&Math.abs(x-interior.x)<interior.w/2&&Math.abs(z-interior.z)<interior.d/2)return interior.floor||terrain(x,z);return onBridge(x,z)?.34:terrain(x,z)}
const verts=[],solid=[],mapObjects=[],shadowMeshes=[],chimneys=[],lanterns=[],rooms=[],frontierLandmarks=[];
let dest=verts,seed=1337,collisionIndex=null;
const natureRecords=[];
function recordNature(kind,start,x,y,z,sx,sy=sx,sz=sx,variant=0){if(dest===verts&&verts.length>start)natureRecords.push({kind,start,end:verts.length,x,y,z,sx,sy,sz,variant,scale:worldScale})}
// Explicit surface semantics, stored only on architecture triangles.
const ARCH={stone:9,plaster:10,timber:11,slate:12,clay:13,glass:14,iron:15,floor:16,soil:17,leaf:18,naturalStone:19,petal:20,inlay:21,jet:22,oakX:23,oakY:24,oakZ:25};let archMaterial=0;
function arch(id,fn){let previous=archMaterial;archMaterial=id;try{return fn()}finally{archMaterial=previous}}
function archCub(id,...a){return arch(id,()=>cub(...a))}function archBeam(id,...a){return arch(id,()=>beam(...a))}function archQuad(id,...a){return arch(id,()=>quad(...a))}function archTri(id,...a){return arch(id,()=>tri(...a))}
function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const sun=unit([-.58,.85,.39]);
function tri(a,b,c,col,bright=1,shade=true){let n=unit(cross(vsub(b,a),vsub(c,a))),k=shade?(.80+.20*Math.max(0,dot(n,sun))):1;let q=hex(col).map(x=>clamp(x*k*bright,0,1));if(archMaterial){if(!dest.architecture)dest.architecture=new Map();dest.architecture.set(dest.length,archMaterial)}for(let p of [a,b,c])dest.push(...p,...q)}
function quad(a,b,c,d,col,bright=1,shade=true){tri(a,b,c,col,bright,shade);tri(a,c,d,col,bright,shade)}
function cub(x,y,z,w,hh,d,col,ang=0){if(Math.min(w,hh,d)>=.27&&Math.max(w,hh,d)<=2.8){bevelBox(x,y,z,w,hh,d,col,ang);return}let s=Math.sin(ang),c=Math.cos(ang);let v=[[-w/2,0,-d/2],[w/2,0,-d/2],[w/2,0,d/2],[-w/2,0,d/2],[-w/2,hh,-d/2],[w/2,hh,-d/2],[w/2,hh,d/2],[-w/2,hh,d/2]].map(p=>[x+p[0]*c-p[2]*s,y+p[1],z+p[0]*s+p[2]*c]);for(let a of [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])quad(...a.map(i=>v[i]),col)}
function bevelBox(x,y,z,w,hh,d,col,ang=0){let e=Math.min(.075,w*.12,d*.12,hh*.12),cs=Math.cos(ang),sn=Math.sin(ang),rings=[];for(let [h,inset] of [[0,e],[e*.293,e*.293],[e,0],[hh-e,0],[hh-e*.293,e*.293],[hh,e]]){let a=w/2-inset,b=d/2-inset,c=Math.min(e*.75,a*.4,b*.4),ring=[[-a+c,-b],[a-c,-b],[a,-b+c],[a,b-c],[a-c,b],[-a+c,b],[-a,b-c],[-a,-b+c]];rings.push(ring.map(([u,v])=>[x+u*cs-v*sn,y+h,z+u*sn+v*cs]))}for(let j=0;j<rings.length-1;j++)for(let i=0;i<8;i++){let k=(i+1)%8;quad(rings[j][i],rings[j+1][i],rings[j+1][k],rings[j][k],col)}for(let i=1;i<7;i++){tri(rings[0][0],rings[0][i],rings[0][i+1],col);tri(rings.at(-1)[0],rings.at(-1)[i+1],rings.at(-1)[i],col)}}
function tapered(x,y,z,w1,d1,w2,d2,hh,col,ang=0,off=[0,0]){let s=Math.sin(ang),c=Math.cos(ang),v=[[-w1/2,0,-d1/2],[w1/2,0,-d1/2],[w1/2,0,d1/2],[-w1/2,0,d1/2],[-w2/2+off[0],hh,-d2/2+off[1]],[w2/2+off[0],hh,-d2/2+off[1]],[w2/2+off[0],hh,d2/2+off[1]],[-w2/2+off[0],hh,d2/2+off[1]]].map(p=>[x+p[0]*c-p[2]*s,y+p[1],z+p[0]*s+p[2]*c]);for(let a of [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])quad(...a.map(i=>v[i]),col)}
function beam(a,b,w,d,col){let u=unit(vsub(b,a)),ref=Math.abs(u[1])>.9?[1,0,0]:[0,1,0],side=unit(cross(u,ref)),dep=unit(cross(side,u)),p=(o,s,t)=>vadd(o,vadd(vmul(side,s*w/2),vmul(dep,t*d/2))),v=[p(a,-1,-1),p(a,1,-1),p(a,1,1),p(a,-1,1),p(b,-1,-1),p(b,1,-1),p(b,1,1),p(b,-1,1)];for(let q of [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])quad(...q.map(i=>v[i]),col)}
function gem(x,y,z,rx,ry,rz,col,n=6){let v=[];for(let i=0;i<n;i++){let a=i*2*Math.PI/n;v.push([x+rx*Math.cos(a),y,z+rz*Math.sin(a)])}for(let i=0;i<n;i++){tri(v[(i+1)%n],v[i],[x,y+ry,z],col,.9+rand()*.16);tri(v[i],v[(i+1)%n],[x,y-ry*.63,z],col,.88+rand()*.12)}}

function roundMesh(x,y,z,rx,ry,rz,col,n=10,rings=5,ang=0){
  let baseCol=hex(col),cs=Math.cos(ang),sn=Math.sin(ang);
  function point(lat,lon){let u=Math.cos(lat)*Math.cos(lon),v=Math.sin(lat),w=Math.cos(lat)*Math.sin(lon),large=rx>.26&&rz>.25,leaf=large&&baseCol[1]>baseCol[0]*1.12&&baseCol[1]>baseCol[2]*1.2,ir=leaf?1+Math.cos(lat)*(.16*Math.sin(lon*3+lat*2+x)+.12*Math.cos(lon*5-lat*3+z)+.065*Math.sin(lon*9+lat*6)):1,p=[x+(rx*u*cs-rz*w*sn)*ir,y+ry*v*ir,z+(rx*u*sn+rz*w*cs)*ir],nn=unit([u/rx*cs-w/rz*sn,v/ry,u/rx*sn+w/rz*cs]);let lit=.77+.23*Math.max(0,dot(nn,sun)),varn=leaf?1+.045*Math.sin(lon*4+lat*3+x):1;return {p,q:baseCol.map(a=>clamp(a*lit*varn,0,1))}}
  function push(a,b,c){if(archMaterial){if(!dest.architecture)dest.architecture=new Map();dest.architecture.set(dest.length,archMaterial)}for(let v of [a,b,c])dest.push(...v.p,...v.q)}
  for(let j=0;j<rings;j++){let a=-Math.PI/2+j*Math.PI/rings,b=-Math.PI/2+(j+1)*Math.PI/rings;for(let i=0;i<n;i++){let c=i*2*Math.PI/n,d=(i+1)*2*Math.PI/n,A=point(a,c),B=point(a,d),C=point(b,d),D=point(b,c);if(j>0)push(A,B,C);if(j<rings-1)push(A,C,D)}}
}
function roundedTaper(x,y,z,w1,d1,w2,d2,hh,col,ang=0,off=[0,0]){
 let n=16,cs=Math.cos(ang),sn=Math.sin(ang),baseCol=hex(col),p=[];
 for(let j=0;j<2;j++){let w=j?w2:w1,d=j?d2:d1;for(let i=0;i<n;i++){let a=i*2*Math.PI/n,u=Math.cos(a),v=Math.sin(a),xx=u*w/2+(j?off[0]:0),zz=v*d/2+(j?off[1]:0),nn=unit([u*cs-v*sn,(w1-w2+d1-d2)/(4*hh),u*sn+v*cs]),lit=.76+.24*Math.max(0,dot(nn,sun));p.push({p:[x+xx*cs-zz*sn,y+j*hh,z+xx*sn+zz*cs],q:baseCol.map(a=>clamp(a*lit,0,1))})}}
 function push(a,b,c){if(archMaterial){if(!dest.architecture)dest.architecture=new Map();dest.architecture.set(dest.length,archMaterial)}for(let v of [a,b,c])dest.push(...v.p,...v.q)}
 for(let i=0;i<n;i++){let j=(i+1)%n;push(p[i],p[j],p[n+j]);push(p[i],p[n+j],p[n+i]);tri([x,y,z],p[j].p,p[i].p,col,.75);tri([x+off[0]*cs-off[1]*sn,y+hh,z+off[0]*sn+off[1]*cs],p[n+i].p,p[n+j].p,col,1)}
}
function roundLimb(a,b,w,d,col){
 let u=unit(vsub(b,a)),ref=Math.abs(u[1])>.9?[1,0,0]:[0,1,0],side=unit(cross(u,ref)),dep=unit(cross(side,u)),n=14,baseCol=hex(col),p=[];
 for(let j=0;j<2;j++)for(let i=0;i<n;i++){let q=i*Math.PI*2/n,nn=unit(vadd(vmul(side,Math.cos(q)),vmul(dep,Math.sin(q)))),pt=vadd(j?b:a,vadd(vmul(side,w*.5*Math.cos(q)),vmul(dep,d*.5*Math.sin(q)))),lit=.76+.24*Math.max(0,dot(nn,sun));p.push({p:pt,q:baseCol.map(x=>clamp(x*lit,0,1))})}
 function push(a,b,c){if(archMaterial){if(!dest.architecture)dest.architecture=new Map();dest.architecture.set(dest.length,archMaterial)}for(let v of [a,b,c])dest.push(...v.p,...v.q)}
 for(let i=0;i<n;i++){let j=(i+1)%n;push(p[i],p[j],p[n+j]);push(p[i],p[n+j],p[n+i]);tri(a,p[j].p,p[i].p,col,.75);tri(b,p[n+i].p,p[n+j].p,col)}
}
const originalGem=gem;
gem=function(x,y,z,rx,ry,rz,col,n=6){if(Math.max(rx,ry,rz)<.23)return originalGem(x,y,z,rx,ry,rz,col,n);let big=Math.max(rx,ry,rz)>.7;roundMesh(x,y,z,rx,ry*.94,rz,col,big?20:14,big?9:6)};
const originalTaper=tapered;
tapered=function(x,y,z,w1,d1,w2,d2,hh,col,ang=0,off=[0,0]){if(w1>.14&&w2>.08)roundedTaper(x,y,z,w1,d1,w2,d2,hh,col,ang,off);else originalTaper(x,y,z,w1,d1,w2,d2,hh,col,ang,off)};

function boxCollider(x,z,w,d){solid.push({x,z,w:w/2,d:d/2})}
function circCollider(x,z,r){solid.push({x,z,r})}
function shadow(x,z,rx,rz){let start=dest.length,cx=x+.4*rx,cz=z-.3*rz,inner=hex('#42582a'),mid=hex('#506b30'),outer=hex('#658335');let p=(a,r)=>{let xx=cx+rx*Math.cos(a)*r,zz=cz+rz*Math.sin(a)*r;return [xx,terrain(xx,zz)+.019,zz]};let push=(a,b,c,ac,bc,cc)=>dest.push(...a,...ac,...b,...bc,...c,...cc);for(let i=0;i<20;i++){let a=i*Math.PI/10,b=(i+1)*Math.PI/10;push(p(a,0),p(a,.53),p(b,.53),inner,mid,mid);push(p(a,.53),p(a,1),p(b,1),mid,outer,outer);push(p(a,.53),p(b,1),p(b,.53),mid,outer,mid)}if(dest===verts)shadowMeshes.push({start,end:dest.length})}
const groundLinks=[];
function roadInfo(x,z){let u=x/worldScale,v=z/worldScale,d=trailDistance(u,v)*worldScale,cobble=gateFor(x,z)==='alderwick'&&(Math.abs(u)<2.05||Math.abs(v+1.5)<1.55)?1:0;
 for(const p of groundLinks){if(x<p.minX||x>p.maxX||z<p.minZ||z>p.maxZ)continue;let dx=p.bx-p.ax,dz=p.bz-p.az,t=clamp(((x-p.ax)*dx+(z-p.az)*dz)/(dx*dx+dz*dz||1),0,1),dd=Math.hypot(x-p.ax-dx*t,z-p.az-dz*t)-p.width;if(dd<d){d=dd;cobble=p.cobble}}
 return {distance:d,cobble};
}
function path(x,z){return roadInfo(x,z).distance<0}
const biomeGround={alderwick:['#718b48','#6a8742','#738c4b','#79934e'],barleyfield:['#9b9558','#a09b64','#8b8b4d'],market:['#88906a','#929573','#858d62'],briarwood:['#4b7138','#54783c','#58753d'],eastmere:['#8e9771','#9d9f75','#89926b'],mossfen:['#667d5a','#70845e','#647c59'],frostpine:['#7d9392','#829c99','#94a6a0'],greywatch:['#8b8e82','#98998a','#848c84'],brickwright:['#8b8862','#97916e','#85845b'],amber:['#8a864d','#929151','#84804b'],crown:['#9ba9a5','#aeb9b5','#8f9e9c'],tide:['#a4a48a','#b2ae91','#a1a486'],verdant:['#638d57','#73975c','#6b9355']};
const grasses=['#648234','#668437','#658335','#688638','#638133','#678536'],roads=['#ae9970','#af9a71','#b09b72','#ad986f','#ae9970'],riverColors=['#416c78','#487782','#497480','#527d84'];
const layoutRanges=[],layoutAnchors=new WeakMap();let layoutDepth=0;
function preserveObject(fn){return function(x,z,...args){if(worldScale!==1||layoutDepth)return fn(x,z,...args);let begin=verts.length,lists=[solid,mapObjects,chimneys,lanterns,rooms],starts=lists.map(a=>a.length),anchor={x,z};layoutDepth++;try{return fn(x,z,...args)}finally{layoutDepth--;if(verts.length>begin)layoutRanges.push({begin,end:verts.length,...anchor});lists.forEach((list,j)=>{for(let i=starts[j];i<list.length;i++)layoutAnchors.set(list[i],anchor)})}}}
tree=preserveObject(tree);stone=preserveObject(stone);flower=preserveObject(flower);cottage=preserveObject(cottage);stall=preserveObject(stall);well=preserveObject(well);pine=preserveObject(pine);shrub=preserveObject(shrub);barrel=preserveObject(barrel);lantern=preserveObject(lantern);bench=preserveObject(bench);regionMonument=preserveObject(regionMonument);
// Render continuous paths and riverbanks across tile boundaries in both graphics modes.
function trailDistance(x,z){
 const band=(along,across,lo,hi,width)=>Math.max(Math.abs(across)-width,lo-along,along-hi);
 const outer=Math.max(Math.abs(x),Math.abs(z))>35;
 let d=Math.min(Math.abs(x)-(outer?1.9:1.8),Math.abs(z+1.5)-(outer?1.6:1.4));
 if(outer)return Math.min(d,Math.abs(Math.abs(x)-47)-1.1,Math.abs(Math.abs(z)-47)-1.1);
 return Math.min(d,band(x,z+9,-15,8,1.15),band(z,x+11,-56,-8,1.2),band(x,z-12,-13,12,1),band(z,x+15.2,-18.7,17.5,.60),band(x,z+16.8,-15.2,10.8,.65),band(x,z-16.5,-15.2,8.5,.65),band(z,x-10.7,-16.8,3,.52),band(z,x+20.1,5.5,19,.55),band(x,z-9.2,-24.5,-15.2,.55),band(x,z+12.6,-24.5,-15.2,.55),band(z,x+16.9,16.5,23.7,.55),band(x,z-22.9,-17,-9.7,.55),band(z,x-5.8,-24.6,-16.8,.55));
}
function groundTile(x,z,step=1){
  const grass=biomeGround[gateFor(x+step*.5,z+step*.5)]||grasses;
  function vertex(u,v){
    const bank=Math.abs(u-riverCenter(v))-riverWidth;
    const edge=trailDistance(u,v)+.16*Math.sin(v*1.37+u*.81)+.09*Math.cos(u*3.1-v*.8);
    const shade=.5+.25*Math.sin(u*.63+v*.31)+.24*Math.cos(v*.81-u*.34);
    const turf=mix(hex(grass[0]),hex(grass[grass.length-1]),shade);let worn=Math.max(0,1-Math.abs(u)/1.4)*Math.max(0,1-Math.abs(v-14)/2.8);for(let i=0;i<3;i++)turf[i]=turf[i]*(1-worn*.38)+hex('#96866c')[i]*worn*.38;
    const gravel=mix(hex('#88775a'),hex('#b1a080'),shade);
    let color=mix(gravel,turf,clamp(edge*1.8+.5,0,1));
    color=mix(hex('#ab9e7c'),color,clamp(bank*1.9,0,1));
    return {u,v,bank,color};
  }
  function emit(poly,wet){
    for(let i=1;i<poly.length-1;i++)for(const v of [poly[0],poly[i],poly[i+1]]){
      const height=wet?-.16:terrain(v.u,v.v);
      const color=wet?mix(hex('#507d80'),hex('#406e7b'),clamp(-v.bank*.66,0,1)):v.color;
      dest.push(v.u,height,v.v,...color);
    }
  }
  const corners=[vertex(x,z),vertex(x,z+step),vertex(x+step,z+step),vertex(x+step,z)];
  if(corners.every(v=>v.bank>=0)){emit(corners,false);return}
  if(corners.every(v=>v.bank<0)){emit(corners,true);return}
  const land=[],water=[];
  for(let i=0;i<4;i++){
    const a=corners[i],b=corners[(i+1)%4];(a.bank>=0?land:water).push(a);
    if((a.bank>=0)===(b.bank>=0))continue;
    const t=a.bank/(a.bank-b.bank),v=vertex(a.u+(b.u-a.u)*t,a.v+(b.v-a.v)*t);
    v.bank=0;land.push(v);water.push(v);
  }
  emit(land,false);emit(water,true);
}
for(let z=-38;z<38;z++)for(let x=-38;x<38;x++){let cx=x+.5,cz=z+.5,d=Math.abs(cx-riverCenter(cz)),wat=d<riverWidth,road=path(cx,cz),pal=wat?riverColors:road?roads:biomeGround[gateFor(cx,cz)]||grasses,col=pal[Math.floor(rand()*pal.length)];let Y=(a,b)=>wat?-.16:terrain(a,b);for(let a=0;a<2;a++)for(let b=0;b<2;b++)groundTile(x+a*.5,z+b*.5,.5);
if(!wat&&!road&&rand()>.36){for(let j=0;j<3;j++){rand();rand();rand()}}if(wat&&rand()>.83){rand();rand();}}

let outerSeed=seed;seed=74731;
for(let z=-56;z<56;z++)for(let x=-56;x<56;x++){if(x>=-38&&x<38&&z>=-38&&z<38)continue;let cx=x+.5,cz=z+.5,wat=Math.abs(cx-riverCenter(cz))<riverWidth,road=path(cx,cz),r=gateFor(cx,cz),p=wat?riverColors:road?roads:biomeGround[r]||grasses,col=p[Math.floor(rand()*p.length)],Y=(a,b)=>wat?-.16:terrain(a,b);for(let a=0;a<2;a++)for(let b=0;b<2;b++)groundTile(x+a*.5,z+b*.5,.5);if(!road&&!wat&&rand()<.36){rand();rand()}}
seed=outerSeed;const groundVertexEnd=verts.length;
function tree(x,z,s=1,type=0){let y=terrain(x,z);shadow(x,z,1.3*s,.9*s);let natureStart=verts.length;tapered(x,y,z,.44*s,.39*s,.27*s,.25*s,.65*s,'#795638',.2);tapered(x,y+.61*s,z,.28*s,.25*s,.14*s,.14*s,1.82*s,'#795638',.2);beam([x,y+1.6*s,z],[x+.72*s,y+2.6*s,z-.15*s],.19*s,.19*s,'#765033');beam([x,y+1.5*s,z],[x-.55*s,y+2.4*s,z+.2*s],.16*s,.16*s,'#68482b');let pal=type?['#40592a','#4d692f','#5b7833','#49632b']:['#3c6128','#4b7631','#5d873b','#4a7030'];for(let i=0;i<5;i++){let a=i*1.86,r=i?.65*s:0;let xx=x+Math.cos(a)*r,yy=y+(2.6+(i===0?.6:rand()*.28))*s,zz=z+Math.sin(a)*r,rx=(.86+rand()*.38)*s,ry=(.75+rand()*.23)*s,rz=(.86+rand()*.3)*s;if(Math.max(rx,ry,rz)<.23)for(let k=0;k<12;k++)rand();roundMesh(xx,yy,zz,rx,ry*.94,rz,pal[i%4],20,9,a)}// Smaller irregular crown lobes break the sphere-like silhouette without changing the layout seed.
for(let j=0;j<7;j++){let a=j*2.399+x,rr=(.78+.12*Math.sin(j+z))*s;roundMesh(x+Math.cos(a)*rr,y+(2.52+.25*Math.sin(a*1.7))*s,z+Math.sin(a)*rr,.43*s,.44*s,.48*s,pal[(j+1)%4],10,5)}
recordNature('oak',natureStart,x,y,z,s,s,s,type);circCollider(x,z,.29*s);mapObjects.push({x,z,r:.45*s,c:'#2e5120'})}
function sculptRock(x,y,z,rx,ry,rz,col,phase=0){let natureStart=verts.length;let rows=[],n=12;for(let j=0;j<=5;j++){let t=-Math.PI/2+j*Math.PI/5;rows.push(Array.from({length:n},(_,i)=>{let a=i*2*Math.PI/n,k=1+.14*Math.sin(a*3+phase)+.10*Math.cos(a*5+t*2+phase);return [x+rx*Math.cos(t)*Math.cos(a)*k,y+ry*Math.sin(t)*(1+.09*Math.sin(a*4+phase)),z+rz*Math.cos(t)*Math.sin(a)*k]}))}for(let j=0;j<5;j++)for(let i=0;i<n;i++){let k=(i+1)%n;if(j>0)tri(rows[j][i],rows[j+1][i],rows[j][k],col,1,false);if(j<4)tri(rows[j][k],rows[j+1][i],rows[j+1][k],col,1,false)}recordNature('rock',natureStart,x,y,z,rx,ry,rz,phase)}
function stone(x,z,s=.65){let y=terrain(x,z);shadow(x,z,s,.5*s);if(.6*s<.23)for(let i=0;i<10;i++)rand();sculptRock(x,y+.16*s,z,.60*s,.48*s,.48*s,'#87877b',x+z);circCollider(x,z,.39*s);mapObjects.push({x,z,r:.22,c:'#85867b'})}
function wildBloom(x,z,col,phase=0){let y=terrain(x,z),h=.14+.09*(.5+.5*Math.sin(phase*3.7)),xx=x+.025*Math.sin(phase),zz=z+.025*Math.cos(phase);
 archBeam(ARCH.leaf,[x,y,z],[xx,y+h,zz],.009,.009,'#6d8b49');
 for(let j=0;j<2;j++)cropLeaf(x,y+.055+j*.04,z,phase+j*2.7,.073,.018,.025,'#78964e','#a6b27a',.018);
 for(let j=0;j<7;j++){let a=j*6.283185/7+phase,dx=Math.cos(a),dz=Math.sin(a),w=.018,rx=.052,base=[xx+dx*.009,y+h,zz+dz*.009],mid=[xx+dx*.031,y+h+.009,zz+dz*.031],end=[xx+dx*rx,y+h+.004,zz+dz*rx];archQuad(ARCH.petal,base,[mid[0]-dz*w,mid[1],mid[2]+dx*w],end,[mid[0]+dz*w,mid[1]-.004,mid[2]-dx*w],col,1,false)}
 arch(ARCH.petal,()=>roundMesh(xx,y+h+.009,zz,.021,.013,.021,'#c9a449',7,3))
}
function flower(x,z){let c=rand()>.5?'#e1c66c':'#f0e2c6';for(let j=0;j<10;j++)rand();wildBloom(x,z,c,x*19+z*13)}

function registerRoom(r){if(r.w<1.6||r.d<1.4)return;rooms.push({...r,door:r.door||1,obstacles:[]})}

function homeRoomMesh(r){let keep=dest;dest=[];let {x,z,w,d}=r,y=terrain(x,z)+.08,h=homeState();r.floor=y;r.obstacles=[];
const put=(u,v,a,hh,b,c,base=0)=>cub(x+u,y+base,z+v,a,hh,b,c);
const block=(u,v,a,b)=>r.obstacles.push({u,v,a:a/2,b:b/2});
const style=id=>HOME_FURNITURE.find(f=>f[0]===id)[2][h.equipped[id]||0][3];
const tier=id=>h.equipped[id]||0;
arch(ARCH.floor,()=>put(0,0,w,.09,d,'#9b7955',-.08));for(let i=0;i<Math.floor(w/.25);i++)put(-w/2+.12+i*.25,0,.013,.012,d,'#6d543b',.012);
arch(ARCH.plaster,()=>{put(0,-d/2,w,1.42,.12,'#b3a68e');put(-w/2,0,.12,1.42,d,'#b3a68e');put(w/2,0,.12,1.42,d,'#b3a68e')});for(let side of [-1,1])put(side*w*.34,d/2,w*.24,.45,.12,'#b3a68e');
put(0,.35,w*.36,.02,d*.38,style('rug'),.02);for(let side of [-1,1])put(0,.35+side*d*.18,w*.36,.018,.065,tier('rug')>1?'#dac696':'#7f785d',.045);if(tier('rug')>=1){for(let a of [-1,1])put(a*w*.16,.35,.045,.014,d*.34,'#c1ad79',.048);for(let i=0;i<5;i++){let v=.35+(i-2)*d*.055;put(0,v,w*.23,.012,.035,tier('rug')>=2?'#c9b57d':'#899b81',.05)}}if(tier('rug')>=3)for(let i=0;i<4;i++){let a=i*Math.PI/2;gem(x+Math.cos(a)*.35,y+.08,z+.35+Math.sin(a)*.35,.12,.015,.12,'#d4b768',4)}
let bu=-w*.32,bv=-d*.26,bc=style('bed');put(bu,bv,.98,.30,1.48,'#846544');put(bu,bv,.92,.16,1.39,bc,.30);put(bu,bv-.48,.70,.12,.32,'#ded4b6',.46);put(bu,bv-.75,1.03,.82,.10,'#78563e');if(tier('bed')>=2){for(let a of [-1,1])for(let b of [-1,1])put(bu+a*.48,bv+b*.70,.09,1.45,.09,'#795b40');put(bu,bv,1.08,.08,1.56,bc,1.45);if(tier('bed')===3)for(let a of [-1,1])put(bu+a*.48,bv,.06,.65,1.40,bc,.80)}block(bu,bv,1.02,1.53);
let fu=w*.24,fv=-d*.5+.35,fc=style('hearth');put(fu,fv,1.25,1.12,.54,fc);put(fu,fv+.30,.76,.58,.07,'#34302c',.09);put(fu,fv+.32,1.35,.10,.55,fc,1.02);for(let i=0;i<3;i++){let xx=fu-.22+i*.22;gem(x+xx,y+.28,z+fv+.36,.10,.20+(i%2)*.08,.09,i%2?'#f0c16a':'#d48243',7)}if(tier('hearth')>=2)for(let a of [-1,1])put(fu+a*.53,fv+.28,.14,.95,.12,'#d7c6a4');block(fu,fv,1.30,.64);
let tu=w*.30,tv=d*.18,tc=style('table');for(let a of [-1,1])for(let b of [-1,1])put(tu+a*.43,tv+b*.28,.10,.51,.10,tc);put(tu,tv,1.06,.11,.73,tc,.51);put(tu,tv,.26,.045,.22,'#d6c6a4',.63);if(tier('table')>=1){put(tu,tv,.48,.025,.66,tier('table')>=3?'#b8a05f':'#a2b09a',.63);for(let a of [-1,1]){roundMesh(x+tu,y+.67,z+tv+a*.22,.12,.028,.12,'#c7c2ae',10,4);gem(x+tu+.15,y+.72,z+tv+a*.22,.065,.09,.065,'#ba9b69',6)}}if(tier('table')>=2)for(let a of [-1,1])put(tu+a*.42,tv,.09,.15,.68,'#b19b6b',.40);if(tier('table')===3){gem(x+tu,y+.80,z+tv,.13,.12,.13,'#c4a66a',8);for(let a of [-1,1])gem(x+tu+a*.13,y+.89,z+tv,.025,.075,.025,'#e3cf90',5)}for(let a of [-1,1]){put(tu,tv+a*.61,.41,.42,.40,tc);put(tu,tv+a*.79,.42,.38,.07,tc,.42)}block(tu,tv,1.12,1.62);
let su=w*.42,sv=-d*.16,sc=style('shelf');put(su,sv,.38,1.27,1.12,sc);for(let j=0;j<3;j++){put(su-.18,sv,.08,.045,1.05,'#b7a078',.25+j*.34);for(let i=0;i<5;i++)put(su-.21,sv-.42+i*.19,.12,.19,.12,['#977166','#73938f','#b4a16f','#786d8b'][i%4],.29+j*.34)}if(tier('shelf')>=1){for(let a of [-1,1])put(su-.18,sv+a*.57,.10,1.32,.08,'#b2966d');put(su,sv,.43,.09,1.24,sc,1.27)}if(tier('shelf')>=2){put(su-.22,sv,.045,.33,1.06,sc,.08);for(let a of [-1,1])gem(x+su-.255,y+.26,z+sv+a*.22,.035,.035,.035,'#c7a969',6)}if(tier('shelf')===3){for(let a of [-1,1])gem(x+su,y+1.47,z+sv+a*.42,.10,.15,.10,'#c4a363',8)}block(su,sv,.49,1.16);
let lc=style('lamp');for(let a of [-1,1]){let u=a*w*.42,v=-d*.40;put(u,v,.10,1.1,.10,'#826444');gem(x+u,y+1.23,z+v,.10,.18,.10,lc,8);if(tier('lamp')>0)for(let b of [-1,1])put(u+b*.12,v,.035,.28,.035,'#866a45',1.08)}if(tier('lamp')>=3){for(let j=0;j<6;j++){let a=j*Math.PI/3,u=Math.cos(a)*.42,v=Math.sin(a)*.42;beam([x,y+1.85,z],[x+u,y+1.65,z+v],.045,.045,'#c7ab69');gem(x+u,y+1.70,z+v,.075,.10,.075,lc,6)}}
let trophies=homeTrophies(),count=homeQuestCount();HOME_MOUNTS.forEach(([id,label,req],i)=>{let u=-w*.42,v=-d*.02+i*.47,unlocked=count>=req,t=unlocked?trophies.find(a=>a.id===h.displays[id]):null;put(u,v,.39,.45,.39,'#8a806b');put(u,v,.43,.075,.43,unlocked?'#b4a17c':'#777c73',.45);if(t){let col=/^#[0-9a-f]{6}$/i.test(t.color)?t.color:'#d0b272';if(t.kind==='item'&&t.item?.s==='weapon'){beam([x+u-.08,y+.54,z+v-.08],[x+u+.11,y+.95,z+v+.08],.06,.045,col);beam([x+u-.13,y+.63,z+v],[x+u+.08,y+.58,z+v],.06,.04,'#ba9b62')}else if(t.kind==='item'&&t.item?.s==='shield'){gem(x+u,y+.73,z+v,.16,.22,.07,col,5);gem(x+u,y+.76,z+v+.07,.05,.05,.03,'#d6b77c',6)}else if(t.kind==='item'&&t.item?.s==='head'){roundMesh(x+u,y+.69,z+v,.16,.16,.14,col,10,5);put(u,v+.09,.23,.07,.07,'#8e8067',.61)}else if(t.kind==='item'&&t.item?.s==='tool'){beam([x+u-.10,y+.52,z+v],[x+u+.08,y+.95,z+v],.045,.045,'#87663f');beam([x+u-.09,y+.90,z+v],[x+u+.19,y+.92,z+v],.065,.065,col)}else if(t.kind==='quest'){put(u,v,.21,.27,.12,'#d6c4a0',.53);put(u,v+.07,.11,.12,.02,col,.59);gem(x+u,y+.70,z+v+.09,.045,.05,.03,'#a16c53',6)}else if(t.kind==='habit'){gem(x+u,y+.74,z+v,.15,.22,.07,col,5);beam([x+u-.10,y+.73,z+v+.08],[x+u+.10,y+.73,z+v+.08],.045,.04,'#c7c2ac');for(let s of [-1,1])put(u+s*.10,v+.08,.06,.12,.065,'#655e4d',.68)}else if(t.kind==='diary'){gem(x+u,y+.74,z+v,.14,.20,.10,col,8);put(u,v,.22,.07,.17,'#b5a16b',.53)}else{gem(x+u,y+.74,z+v,.14,.19,.12,col,8);put(u,v,.22,.06,.22,'#7c715d',.53)}}block(u,v,.43,.43)});
let arr=dest;dest=keep;return arr}

function roomMesh(r){if(r.type==='player-home')return homeRoomMesh(r);let keep=dest;dest=[];let {x,z,w,d,type,col}=r,y=terrain(x,z)+.08,wall='#9f9982',wood='#806245',gold='#bda574';r.floor=y;r.obstacles=[];
const put=(u,v,a,h,b,c,base=0)=>cub(x+u,y+base,z+v,a,h,b,c);
const table=(u,v,a,b)=>{for(let sx of [-1,1])for(let sz of [-1,1])put(u+sx*a*.39,v+sz*b*.39,.07,.45,.07,wood);put(u,v,a,.075,b,'#9b7950',.45);r.obstacles.push({u,v,a:a/2,b:b/2})};
const shelf=(u,v,books=true)=>{put(u,v,.65,.95,.20,wood);for(let j=0;j<3;j++){put(u,v,.68,.045,.24,'#c2a376',.12+j*.29);for(let i=0;i<5;i++){if(books)put(u-.25+i*.115,v,.075,.19+(i%2)*.025,.12,['#88665b','#688a89','#a69a67','#78728c'][i%4],.17+j*.29);else put(u-.22+i*.11,v,.085,.12,.12,['#b89d75','#718e80','#9d786a'][i%3],.17+j*.29)}}};
arch(['forge','workshop','brick','keep'].includes(type)?ARCH.stone:ARCH.floor,()=>put(0,0,w,.09,d,['forge','workshop','brick','keep'].includes(type)?'#777d73':'#a38762',-.08));
for(let i=0;i<Math.floor(w/.23);i++)put(-w/2+.12+i*.23,0,.012,.008,d,'#725b43',.012);
arch(ARCH.plaster,()=>{put(0,-d/2,w,1.55,.12,col||wall);put(-w/2,0,.12,1.55,d,col||wall);put(w/2,0,.12,1.55,d,col||wall)});arch(ARCH.timber,()=>{for(let side of [-1,1]){put(side*(w*.5-.06),0,.085,.10,d,'#69513a',.10);put(side*(w*.5-.06),0,.085,.09,d,'#69513a',1.13);for(let v of [-d*.42,0,d*.42])put(side*(w*.5-.06),v,.10,1.25,.10,'#806246')}put(0,-d/2+.07,w,.10,.10,'#69513a',.10);put(0,-d/2+.07,w,.09,.10,'#69513a',1.13)});
for(let s of [-1,1])put(s*w*.34,r.door*d/2,w*.24,.48,.12,col||wall);
put(0,0,Math.max(.5,w*.46),.018,Math.max(.5,d*.45),r.accent||'#66817b',.025);
for(let s of [-1,1]){put(s*w*.42,-d*.41,.11,1.34,.11,wood);gem(x+s*w*.42,y+1.35,z-d*.41,.09,.13,.09,'#e0b66f',8)}
let u=-w*.26,v=-d*.26,a=Math.min(.65,w*.37),b=Math.min(.42,d*.28);
if(['library','tower','arcane','observatory'].includes(type)){shelf(-w*.24,-d*.40);shelf(w*.24,-d*.40);table(w*.24,0,a,b);put(w*.24,0,.33,.045,.23,'#d7c8a4',.53);for(let j=0;j<3;j++)put(w*.24-.11+j*.09,0,.05,.02,.17,'#817464',.58);gem(x-w*.29,y+.44,z+.03,.17,.22,.17,'#90b8ba',8);put(-w*.29,.03,.35,.30,.35,'#8e8067')}
else if(type==='music'){table(u,v,a,b);for(let j=0;j<7;j++)put(u-.25+j*.075,v,.060,.04,b*.75,j%3===0?'#423e3e':'#d7c6a7',.54);for(let j=0;j<8;j++){let t=j/7;beam([x+w*.26,y+.24,z-d*.32+t*.29],[x+w*.26,y+.86-t*.25,z-d*.32+t*.29],.018,.018,'#d8bd79')}beam([x+w*.26,y+.24,z-d*.32],[x+w*.26,y+.86,z-d*.32],.07,.06,wood);beam([x+w*.26,y+.86,z-d*.32],[x+w*.26,y+.24,z-d*.02],.06,.06,wood)}
else if(['kitchen','herbal','glasshouse','infirmary'].includes(type)){table(u,v,a,b);for(let j=0;j<3;j++){let xx=x+u-.19+j*.19;roundMesh(xx,y+.65,z+v,.07,.12,.07,['#b29160','#79986f','#bdc6aa'][j],8,5);if(type==='glasshouse'||type==='herbal')gem(xx,y+.81,z+v,.08,.13,.08,'#7fa05e',6)}shelf(w*.25,-d*.39,false);if(type==='infirmary'){put(w*.26,.10,.46,.23,.70,'#8a8066');put(w*.26,.10,.44,.10,.68,'#d3d4c3',.24)}}
else if(['workshop','forge','brick','keep'].includes(type)){table(u,v,a,b);for(let j=0;j<4;j++){let xx=u-.19+j*.12;put(xx,v,.095,.07,.14,type==='brick'?['#b95d47','#c9aa57','#669bba','#7b9b70'][j]:'#afb2a4',.53);if(type==='brick')put(xx,v,.04,.025,.04,'#d7c080',.60)}put(w*.25,-d*.28,.46,.31,.40,'#777f78');put(w*.25,-d*.28,.36,.065,.30,'#a4a8a0',.31);shelf(w*.24,d*.30,false)}

else if(type==='detective'||type==='salvage'||type==='laboratory'||type==='aviary'||type==='kite'){table(u,v,a,b);shelf(w*.25,-d*.39,false);for(let j=0;j<3;j++){let xx=u-.18+j*.18;if(type==='laboratory'){roundMesh(x+xx,y+.63,z+v,.07,.12,.07,['#b88050','#8d986e','#c6bd92'][j],8,5)}else if(type==='kite'){put(xx,v,.13,.025,.17,['#c98c5b','#a6b0bd','#d3c298'][j],.54)}else{put(xx,v,.12,.07,.11,['#a88a60','#83969c','#b2b5a2'][j],.53)}}}else if(type==='museum'){shelf(-w*.26,-d*.40,false);shelf(w*.26,-d*.40,false);for(let i=0;i<2;i++){let uu=(i?1:-1)*w*.29;put(uu,.12,.32,.38,.32,'#968c78');gem(x+uu,y+.52,z+.12,.13,.16,.13,i?'#c99b56':'#99b3ae',8)}}
else if(type==='post'){table(u,v,a,b);for(let j=0;j<3;j++)for(let k=0;k<2;k++){put(w*.25+(k-.5)*.24,-d*.39,.23,.22,.21,'#876b51',.12+j*.23);put(w*.25+(k-.5)*.24,-d*.39+.12,.17,.10,.03,'#e1cdae',.17+j*.23)}put(u,v,.28,.035,.20,'#d7c6a6',.53);gem(x+u,y+.59,z+v,.07,.025,.07,'#b65c4b',7)}
else if(type==='musicroom'){table(u,v,a,b);for(let j=0;j<7;j++)put(u-.24+j*.075,v,.061,.04,b*.75,j%3===0?'#423e3e':'#d7c6a7',.54);roundMesh(x+w*.23,y+.31,z-d*.27,.20,.23,.20,'#ab8655',10,5);gem(x+w*.23,y+.53,z-d*.27,.20,.035,.20,'#d8c6a2',10);for(let j=0;j<5;j++)beam([x+w*.31,y+.25,z+.02+j*.045],[x+w*.31,y+.80-j*.06,z+.02+j*.045],.018,.018,'#d8bd79')}
else if(type==='maproom'){table(u,v,a,b);put(u,v,.40,.025,.25,'#d9c99d',.54);for(let j=0;j<3;j++)put(u-.14+j*.12,v,.018,.012,.20,'#6e988e',.57);shelf(w*.25,-d*.39);roundMesh(x+w*.24,y+.55,z+.12,.18,.18,.18,'#789a9f',10,6);put(w*.24,.12,.24,.34,.24,'#92754e')}
else if(type==='inn'&&r.id==='fox-fig'&&w>=4.5){let wood='#8b6445';table(-w*.26,-d*.20,1.0,.62);table(w*.26,.17*d,1.0,.62);put(0,-d*.40,w*.48,.86,.54,wood);r.obstacles.push({u:0,v:-d*.40,a:w*.24,b:.27});for(let i=0;i<5;i++){put(-.7+i*.35,-d*.40,.12,.19,.12,['#a88a53','#8d6a4e','#708a73'][i%3],.86)}put(-w*.36,d*.22,.95,.27,.39,'#9b7952');put(w*.36,-d*.22,.85,.27,.39,'#9b7952');put(0,0,w*.25,.022,d*.52,'#9e6d4e',.05);put(-w*.38,-d*.39,.56,.81,.45,'#9e9885');gem(x-w*.38,y+.38,z-d*.32,.13,.22,.11,'#e5ad5b',8);for(let side of [-1,1])gem(x+side*w*.43,y+1.23,z+d*.33,.08,.14,.08,'#e1ba72',8)}else if(type==='inn'){table(u,v,a,b);put(u,v,.20,.06,.17,'#d5bb84',.54);roundMesh(x+u+.14,y+.60,z+v,.07,.10,.07,'#a7835a',8,5);put(w*.25,-d*.37,.59,.65,.25,'#835e43');for(let j=0;j<3;j++)put(w*.25,-d*.37,.55,.045,.30,'#b28a60',.16+j*.20);put(w*.25,.16,.47,.23,.65,'#8a6c4a');put(w*.25,.16,.43,.08,.61,'#b38b55',.24)}
else if(type==='clothier'){table(u,v,a,b);for(let j=0;j<3;j++)put(u-.18+j*.18,v,.14,.12,.21,['#876f91','#6e918c','#a89268'][j],.53);shelf(w*.23,-d*.39,false)}
else if(type==='shrine'){put(0,-d*.28,w*.48,.52,.30,'#a9a28d');gem(x,y+.76,z-d*.28,.18,.27,.15,'#a3c4b0',9);for(let s of [-1,1])put(s*w*.30,0,.13,.42,.13,gold)}
else {table(u,v,a,b);shelf(w*.22,-d*.39,false);put(w*.24,.1,.42,.22,.61,'#8c7358');put(w*.24,.1,.40,.08,.57,'#879790',.23)}
livingRoomDetails(r,x,y,z,w,d,put);let arr=dest;dest=keep;return arr}
function roomAt(x,z){return rooms.find(r=>Math.abs(x-r.x)<r.w/2-.16&&Math.abs(z-r.z)<r.d/2-.16)}
function indoorAllowed(r,x,z){let u=x-r.x,v=z-r.z;if(r.plan)return window.irlInteriorPlan.allowed(r.plan,u,v);return Math.abs(u)<r.w/2-.17&&Math.abs(v)<r.d/2-.17&&!r.obstacles.some(o=>Math.abs(u-o.u)<o.a+.12&&Math.abs(v-o.v)<o.b+.12)}

function cottage(x,z,w,d,kind=0){let start=verts.length,y=terrain(x,z),hh=2.55;shadow(x,z,w*.65,d*.6);archCub(kind?ARCH.plaster:ARCH.stone,x,y,z,w,hh,d,kind?'#c0b198':'#999582');for(let j=0;j<6;j++){let yy=y+j*.42;for(let i=0;i<Math.floor(w/.47);i++){let xx=x-w/2+.24+i*.47+(j%2)*.10;if(xx>x+w/2-.2)continue;archCub(kind?ARCH.plaster:ARCH.stone,xx,yy,z+d/2+.014,.42,.365,.035,['#b1ad97','#a7a28e','#9f9b87','#b5ad94'][Math.floor(rand()*4)])}for(let i=0;i<Math.floor(d/.47);i++){let zz=z-d/2+.24+i*.47+(j%2)*.10;if(zz>z+d/2-.2)continue;archCub(ARCH.stone,x+w/2+.014,yy,zz,.035,.365,.42,'#a49d88')}}for(let s of [-1,1])cub(x+s*(w/2-.03),y,z+d/2+.025,.14,hh,.13,'#6b5135');cub(x,y+hh-.16,z+d/2+.03,w,.13,.12,'#74583c');cub(x,y,z+d/2+.05,.82,1.65,.15,'#4c3924');for(let i=0;i<5;i++)cub(x-.32+i*.16,y+.03,z+d/2+.145,.135,1.57,.045,'#765332');cub(x+.24,y+.86,z+d/2+.175,.065,.065,.045,'#b5a06a');for(let dx of [-w*.30,w*.30]){cub(x+dx,y+1.19,z+d/2+.07,.66,.68,.12,'#5c4c33');archCub(ARCH.glass,x+dx,y+1.26,z+d/2+.14,.51,.51,.04,'#b1ac7c');cub(x+dx,y+1.20,z+d/2+.17,.055,.65,.045,'#654c30');cub(x+dx,y+1.46,z+d/2+.17,.64,.055,.045,'#654c30')}const ident=buildingIdentity(x,z,'cottage'),style=['gable','hip','saltbox','gambrel'][ident%4],roofCol=['#866442','#59686b','#8b5e43','#6e6c52'][ident%4];let rh=1.02+(ident%5)*.11;
// Keep the original PRNG draw budget for subsequent village placement.
for(let side of [-1,1])for(let i=0;i<10;i++)for(let zz=z-d/2-.24;zz<z+d/2+.24;zz+=.52)rand();
const upper=kind&&ident%3===0?.82:0;if(upper){upperStorey(x,y+hh,z,w+.06,d+.04,upper,roofCol,'inn');craftedRoof(x,y+hh+upper,z,w+.06,d+.04,rh,roofCol,style)}else craftedRoof(x,y+hh,z,w,d,rh,roofCol,style);
archCub(ARCH.stone,x+w*.29,y+hh+.5,z-d*.27,.49,1.5+upper,.46,'#8e8272');archCub(ARCH.stone,x+w*.29,y+hh+2+upper,z-d*.27,.60,.13,.55,'#756859');chimneys.push({x:x+w*.29,y:y+hh+2.13+upper,z:z-d*.27});architecturalTrim(x,y,z,w,d,hh,'#8f876b','cottage');boxCollider(x,z,w+.2,d+.2);mapObjects.push({x,z,w,d,c:'#ab9b78'});registerRoom({id:'cottage:'+x+':'+z,name:kind?'Timber residence':'Stone cottage',type:'home',x,z,w,d,start,end:verts.length,gate:gateFor(x,z),col:kind?'#b1aa8e':'#999582'})}
function fence(x,z,n,vertical=false){
 const dx=vertical?0:.8,dz=vertical?.8:0,rail=vertical?ARCH.oakZ:ARCH.oakX;
 for(let i=0;i<=n;i++){
  const xx=x+i*dx,zz=z+i*dz,y=terrain(xx,zz),top=.86+.028*Math.sin(i*3.6+x);
  arch(ARCH.oakY,()=>tapered(xx,y,zz,.135,.135,.114,.114,top,'#84735d'));
  arch(ARCH.oakY,()=>tapered(xx,y+top,zz,.114,.114,.076,.068,.055,'#a39177'));
  circCollider(xx,zz,.09);
  for(const h of [.29,.63]){
   archCub(ARCH.inlay,xx+(vertical?.072:0),y+h-.014,zz+(vertical?0:.072),vertical?.012:.032,.028,vertical?.032:.012,'#504c42');
   if(i<n)archBeam(rail,[xx,y+h,zz],[xx+dx,terrain(xx+dx,zz+dz)+h,zz+dz],.076,.093,h<.4?'#897864':'#97846a');
  }
  if(i<n)boxCollider(xx+dx/2,zz+dz/2,vertical?.15:.85,vertical?.85:.15)
 }
}
function wall(x,z,w,d,hh=2.5){let y=terrain(x,z);archCub(ARCH.stone,x,y,z,w,hh,d,'#929184');for(let i=0;i<Math.floor(Math.max(w,d)/.58);i++){let xx=x+(w>d?(-w/2+.29+i*.58):0),zz=z+(d>w?(-d/2+.29+i*.58):0);archCub(ARCH.stone,xx,y+hh,zz,w>d?.35:w,.45,d>w?.35:d,'#aaa79a')}boxCollider(x,z,w,d);mapObjects.push({x,z,w,d,c:'#9b9986'})}
function tower(x,z){let y=terrain(x,z);cub(x,y,z,2.7,5.1,2.7,'#959488');for(let j=0;j<8;j++){let yy=y+.15+j*.56;for(let i=0;i<4;i++){let xx=x-1+.64*i,zz=z-1+.64*i;cub(xx,yy,z+1.36,.53,.45,.04,'#a7a397');cub(x+1.36,yy,zz,.04,.45,.53,'#9b998d')}}for(let s of [-1,1])for(let i=-1;i<=1;i++){cub(x+i*.91,y+5.1,z+s*1.16,.5,.5,.46,'#b1aea2');cub(x+s*1.16,y+5.1,z+i*.91,.46,.5,.5,'#b1aea2')}cub(x,y+3,z+1.39,.24,.64,.045,'#494c45');boxCollider(x,z,2.8,2.8);mapObjects.push({x,z,w:2.7,d:2.7,c:'#a09f92'})}
// v57 Artisan Edition: local-space crafted props. Preserve legacy placement and PRNG.
const artisanSites=[],artisanPreview=new Map(),artisanModels=[],artisanKinds=new Set(),artisanStats={stalls:0,merchants:0,curiosities:0,props:0};
function artisanDiscard(start){verts.length=start;if(verts.architecture)for(let k of verts.architecture.keys())if(k>=start)verts.architecture.delete(k)}
function artisanKit(x,y,z,s=1,rot=0){
 const co=Math.cos(rot),si=Math.sin(rot),P=(a,b,c)=>[x+s*(a*co-c*si),y+s*b,z+s*(a*si+c*co)],B=(a,b,c,w,h,d,m,mat=ARCH.timber,r=0)=>archCub(mat,...P(a,b,c),w*s,h*s,d*s,m,rot+r),E=(a,b,c,w,h,d,m,mat=ARCH.inlay,n=10)=>arch(mat,()=>roundMesh(...P(a,b,c),w*s,h*s,d*s,m,n,5,rot)),L=(a,b,w,d,m,mat=ARCH.timber)=>archBeam(mat,P(...a),P(...b),w*s,d*s,m),Q=(a,b,c,d,m,mat=ARCH.inlay)=>{archQuad(mat,P(...a),P(...b),P(...c),P(...d),m,1,false);archQuad(mat,P(...d),P(...c),P(...b),P(...a),m,.91,false)},T=(a,b,c,m,mat=ARCH.inlay)=>{archTri(mat,P(...a),P(...b),P(...c),m,1,false);archTri(mat,P(...c),P(...b),P(...a),m,.91,false)};
 const ring=(a,b,c,r,w,m,plane='xz',n=20)=>{let pt=t=>plane==='xy'?[a+r*Math.cos(t),b+r*Math.sin(t),c]:[a+r*Math.cos(t),b,c+r*Math.sin(t)];for(let i=0;i<n;i++)L(pt(i*6.2831853/n),pt((i+1)*6.2831853/n),w,w,m,ARCH.iron)};
 const vessel=(a,b,c,r,h,m,mat=ARCH.clay)=>{let pp=[[0,r*.59],[h*.13,r*.83],[h*.47,r],[h*.79,r*.89],[h,r*.65],[h+.014,r*.69],[h+.014,r*.50],[h-.035,r*.49],[h*.48,r*.73],[h*.13,r*.5]];arch(mat,()=>{for(let j=0;j<pp.length-1;j++)for(let i=0;i<14;i++){let p=(k,t)=>[a+pp[k][1]*Math.cos(t),b+pp[k][0],c+pp[k][1]*Math.sin(t)];archQuad(mat,P(...p(j,i*Math.PI/7)),P(...p(j+1,i*Math.PI/7)),P(...p(j+1,(i+1)*Math.PI/7)),P(...p(j,(i+1)*Math.PI/7)),m)}})};
 return {P,B,E,L,Q,T,ring,vessel,s}
}
function artisanCrate(k,x,y,z,w=.45,d=.34,h=.20){let {B}=k;B(x,y,z,w,.035,d,'#9b7952');for(let i=0;i<3;i++){let a=y+.035+i*h/3;for(let side of [-1,1]){B(x,a,z+side*d*.47,w,h/3-.008,.025,i%2?'#b18c60':'#92724f');B(x+side*w*.47,a,z,.025,h/3-.008,d,'#9b7a56')}}for(let a of [-1,1])for(let b of [-1,1]){B(x+a*w*.43,y,z+b*d*.42,.035,h+.035,.035,'#725637');B(x+a*w*.43,y+h-.024,z+b*d*.5,.014,.014,.009,'#494c44',ARCH.iron)}}
function artisanBasket(k,x,y,z,r=.20,h=.14){let a=verts.length;artisanBasketGeometry(k,x,y,z,r,h);if(artisanCapture&&y<.4&&artisanModels.filter(m=>m.kind==='basket').length<5&&verts.length>a)artisanModels.push({kind:'basket',start:a,end:verts.length})}
function artisanBasketGeometry(k,x,y,z,r=.20,h=.14){let {B,L,E,ring}=k;E(x,y+.04,z,r*.80,.045,r*.77,'#a98c53');for(let i=0;i<18;i++){let a=i*Math.PI/9;L([x+Math.cos(a)*r*.69,y+.035,z+Math.sin(a)*r*.69],[x+Math.cos(a)*r,y+h,z+Math.sin(a)*r],.018,.018,'#806238')}for(let j=0;j<5;j++)ring(x,y+.04+j*h*.23,z,r*(.73+j*.067),.022,j%2?'#c3a36a':'#a78954','xz',18);ring(x,y+h+.015,z,r,.034,'#c9ac73','xz',18)}
let artisanCapture=false;
function artisanFood(k,type,x,y,z,s=1,variant=0){let a=verts.length;artisanFoodGeometry(k,type,x,y,z,s,variant);if(artisanCapture&&['apple','pear','roll','jug','pot'].includes(type)&&artisanModels.filter(m=>m.kind===type).length<4&&verts.length>a){artisanModels.push({kind:type,start:a,end:verts.length})}}
function artisanFoodGeometry(k,type,x,y,z,s=1,variant=0){artisanKinds.add(type);let {B,E,L,T,ring,vessel}=k,green='#567b43',stem='#695136',a=variant*1.7;const e=(u,v,w,rx,ry,rz,c,mat=ARCH.inlay,n=10)=>E(x+u*s,y+v*s,z+w*s,rx*s,ry*s,rz*s,c,mat,n),l=(p,q,w,d,c,m)=>L(p.map((v,i)=>[x,y,z][i]+v*s),q.map((v,i)=>[x,y,z][i]+v*s),w*s,d*s,c,m),t=(p,q,r,c)=>T(...[p,q,r].map(p=>p.map((v,i)=>[x,y,z][i]+v*s)),c);
 if(['apple','pear','plum','peach','orange','lemon','beet','onion','garlic','tomato','pumpkin','turnip','potato','mushroom','fig','cherry','berry','grape'].includes(type)){let colors={apple:['#b34532','#b16c36','#91a34c'],pear:['#b9b75e','#a6a353','#c6bd72'],plum:['#765572','#66486a'],peach:['#d4a36a','#bd765b'],orange:['#d7a148','#c58136'],lemon:['#d1bf52','#e0cc68'],beet:['#8c4054','#9d5262'],onion:['#c9ad72','#d0bd8d'],garlic:['#d5c9ad'],tomato:['#b94c36','#ca6346'],pumpkin:['#c18a37','#b87332'],turnip:['#d9cdb1','#ac7790'],potato:['#a68c65','#b39b74'],mushroom:['#99816a','#b79b7c'],fig:['#76525c','#9e8160'],cherry:['#9e302f'],berry:['#565e7b'],grape:['#775977','#9da967']}[type],c=colors[variant%colors.length];let r=type==='pumpkin'?.13:type==='cherry'||type==='berry'||type==='grape'?.037:.075,hy=type==='pear'?r*1.35:r*.88;
  if(type==='mushroom'){e(0,.045,0,.026,.045,.026,'#d7c7a6');e(0,.088,0,.076,.031,.072,c);for(let i=0;i<6;i++)l([0,.076,0],[.06*Math.cos(i),.076,.06*Math.sin(i)],.006,.005,'#7f6d54');return}
  if(type==='pumpkin'||type==='garlic'||type==='onion'){for(let i=0;i<6;i++)e(r*.31*Math.cos(i*Math.PI/3),hy,r*.31*Math.sin(i*Math.PI/3),r*.70,hy,r*.70,c)}else if(type==='pear'){e(0,.063,0,r,.067,r,c);e(0,.137,0,r*.55,.061,r*.57,c)}else e(0,hy,0,r,hy,r*.93,c);
  if(!['potato','berry'].includes(type)){l([0,hy*1.9,0],[.018,hy*2.35,.007],.012,.012,stem);if(type!=='garlic'&&type!=='onion')t([0,hy*2.10,0],[.058*Math.cos(a),hy*2.28,.058*Math.sin(a)],[.043*Math.cos(a+.6),hy*2.05,.043*Math.sin(a+.6)],green)}else for(let j=0;j<3;j++)e(.042*Math.cos(j*2.1),hy*1.65,.042*Math.sin(j*2.1),.012,.009,.012,'#8d775c');return}
 if(['bread','roll','baguette','rye','pretzel','pie','tart','biscuit','cheese','cheese-wheel','flatbread','cake'].includes(type)){let c=['#b67b40','#c49254','#9d6139'][variant%3];if(type==='pretzel'){for(let i=0;i<2;i++)ring(x+(i-.5)*.085*s,y+.025*s,z,.06*s,.031*s,c,'xz',12);l([-.09,.03,.045],[.09,.03,-.05],.036,.036,c);return}if(type==='cheese'||type==='cheese-wheel'){e(0,.044,0,.13,.044,.12,'#d2b563');if(type==='cheese'){B(x+.045*s,y+.047*s,z,.09*s,.024*s,.12*s,'#edce7d',ARCH.inlay);for(let i=0;i<3;i++)e(.025+i*.028,.074,.025*Math.sin(i),.014,.005,.012,'#ba9348')}return}let rx=type==='baguette'?.055:type==='roll'||type==='biscuit'?.069:.12,rz=type==='baguette'?.19:type==='rye'?.145:.095,ry=['pie','tart','flatbread','biscuit'].includes(type)?.027:.065;e(0,ry,0,rx,ry,rz,c);if(['pie','tart','cake'].includes(type)){for(let i=-2;i<=2;i++){l([-.08,.055,i*.035],[.08,.055,i*.035],.015,.009,'#dfb578');l([i*.035,.059,-.075],[i*.035,.059,.075],.014,.009,'#dfb578')}}else for(let i=0;i<3;i++){let zz=(i-1)*rz*.60;l([-rx*.60,ry*1.77,zz-.025],[rx*.55,ry*1.79,zz+.025],.013,.009,'#e1b77a')}return}
 if(['carrot','radish','parsnip','leek','celery','cabbage','lettuce','herb','wheat','asparagus'].includes(type)){let c=type==='carrot'?'#d18b3e':type==='radish'?'#ad505b':type==='parsnip'?'#cdbb83':type==='wheat'?'#bf9c59':green;if(type==='cabbage'||type==='lettuce'){e(0,.07,0,.09,.07,.085,'#668b4c');for(let i=0;i<8;i++){let a=i*Math.PI/4;e(Math.cos(a)*.047,.052,Math.sin(a)*.047,.047,.045,.041,i%2?'#90aa69':'#789650');l([0,.13,0],[Math.cos(a)*.07,.075,Math.sin(a)*.07],.005,.005,'#b3c18c')}return}if(['carrot','radish','parsnip'].includes(type)){e(0,.035,0,.035,.034,.105,c);e(0,.032,-.08,.022,.021,.065,c)}for(let i=0;i<5;i++){let a=i*2.4;l([0,.035,.065],[Math.cos(a)*.038,.07,.15+Math.sin(a)*.035],.013,.012,i%2?'#87a365':c);if(type==='wheat')e(Math.cos(a)*.035,.08,.15+Math.sin(a)*.03,.024,.015,.04,'#d3b575')}return}
 if(['fish','trout','herring','salmon','eel','crab','shell','shrimp'].includes(type)){let c=type==='salmon'?'#a88776':type==='crab'||type==='shrimp'?'#b57251':'#7e9c9b';if(type==='crab'){e(0,.045,0,.09,.04,.075,c);for(let a of [-1,1])for(let j=0;j<3;j++)l([a*.04,.04,(j-1)*.04],[a*.12,.02,(j-1)*.055],.014,.014,c);for(let a of [-1,1])e(a*.10,.044,.085,.037,.026,.04,c);return}if(type==='shell'){e(0,.03,0,.075,.033,.08,'#c5b194');for(let i=0;i<7;i++)l([0,.048,-.045],[Math.cos(i*.45)*.065,.047,Math.sin(i*.45)*.068],.008,.006,'#e2ccaa');return}e(0,.034,0,.047,.038,type==='eel'?.19:.115,c);t([0,.03,-.09],[-.06,.02,-.16],[.06,.02,-.16],c);t([0,.055,-.03],[0,.099,-.064],[0,.06,.045],'#5f7777');e(0,.057,.086,.013,.012,.013,'#d9d2b4');e(0,.064,.091,.006,.007,.006,'#333b38');for(let j=0;j<4;j++)l([-.03,.061,-.045+j*.027],[.026,.061,-.033+j*.027],.006,.004,'#b5b9a7');return}
 if(['pot','jug','bottle','vial','mug','bowl','jar','pitcher','spice','seed','flour','salt','ink','honey'].includes(type)){let c=type==='vial'||type==='bottle'?'#789d95':type==='ink'?'#52616a':type==='honey'?'#b98d45':variant%2?'#a67557':'#9d9681',r=(type==='vial'?.045:type==='bottle'?.062:.087)*s,h=(type==='bottle'?.20:type==='vial'?.15:type==='bowl'?.055:.115)*s;vessel(x,y,z,r,h,c,type==='bottle'||type==='vial'?ARCH.glass:ARCH.clay);if(['jar','honey','ink','vial','bottle'].includes(type))B(x,y+h,z,r*1.05,.023*s,r*1.05,'#a18a62');if(['jug','mug','pitcher'].includes(type))ring(x+r*.96,y+h*.55,z,h*.32,.019*s,c,'xy',12);if(['spice','seed','flour','salt','bowl'].includes(type))e(0,h/s*.70,0,r/s*.72,.018,r/s*.70,type==='spice'?'#b76d42':type==='seed'?'#9c8b54':'#dacbab');return}
 // Trade objects: actual silhouettes rather than coloured blocks.
 if(['book','ledger','scroll','cloth','hide','rope','net','map','sack','brick','crystal','gem','shield','helmet','sword','bow','arrow','hammer','chisel','compass','anchor','lantern','tool','mini-house','wood','flower','seedling','relic','key','gear'].includes(type)){
  if(type==='book'||type==='ledger'){B(x,y,z,.17*s,.047*s,.13*s,variant%2?'#795044':'#526b64');B(x+.008*s,y+.01*s,z,.15*s,.029*s,.112*s,'#d3c4a4',ARCH.inlay);B(x-.079*s,y,z,.026*s,.05*s,.13*s,'#57463a');return}
  if(['scroll','cloth','hide','map'].includes(type)){B(x,y,z,.18*s,.018*s,.14*s,type==='cloth'?'#916f81':type==='hide'?'#987552':'#d7c5a1',ARCH.inlay);l([-.08,.024,-.07],[-.08,.024,.07],.035,.035,'#b59c76');for(let i=0;i<3;i++)l([-.04,.022,-.035+i*.035],[.05,.022,-.035+i*.035],.008,.005,'#807765');return}
  if(type==='rope'||type==='net'){for(let i=0;i<3;i++)ring(x,y+.015*s+i*.014*s,z,(.095-i*.018)*s,.017*s,'#a6936f','xz',16);if(type==='net')for(let i=-2;i<=2;i++)l([i*.03,.036,-.08],[i*.03,.036,.08],.008,.008,'#a6936f');return}
  if(type==='sack'){e(0,.065,0,.09,.068,.075,'#b29d76');l([-.045,.12,0],[.045,.12,0],.016,.016,'#69573b');return}
  if(type==='brick'||type==='wood'){for(let i=0;i<3;i++)B(x+(i-1)*.065*s,y,z,.059*s,.055*s,.15*s,type==='brick'?'#b17f61':'#987652',type==='brick'?ARCH.clay:ARCH.timber);return}
  if(type==='crystal'||type==='gem'||type==='relic'){for(let j=0;j<3;j++){let a=j*2.1,xx=.04*Math.cos(a),zz=.04*Math.sin(a);t([xx-.035,0,zz],[xx+.035,0,zz],[xx,.16+j*.016,zz],'#86b7b7');t([xx,0,zz-.035],[xx,0,zz+.035],[xx,.16+j*.016,zz],'#b4d2c8')}return}
  if(type==='shield'||type==='helmet'){e(0,.045,0,.10,.043,.095,'#777e7a',ARCH.iron);e(0,.09,0,.035,.017,.035,'#b9a16c',ARCH.iron);ring(x,y+.036*s,z,.091*s,.012*s,'#ac986f');return}
  if(type==='bow'){for(let i=0;i<8;i++){let a=-1.2+i*.3,b=a+.3;l([Math.cos(a)*.12,.025,Math.sin(a)*.12],[Math.cos(b)*.12,.025,Math.sin(b)*.12],.017,.017,'#9e794e')}l([.043,.025,-.112],[.043,.025,.112],.006,.006,'#d3c5a5');return}
  if(type==='sword'||type==='arrow'||type==='chisel'||type==='tool'||type==='hammer'||type==='anchor'||type==='key'){l([0,.03,-.09],[0,.03,.08],.023,.018,'#a8aaa0',ARCH.iron);l([-.048,.033,-.055],[.048,.033,-.055],.019,.019,'#a28b60');l([0,.034,-.14],[0,.034,-.057],.027,.023,'#745539');if(type==='hammer')B(x,y+.025*s,z+.07*s,.10*s,.043*s,.055*s,'#858983',ARCH.iron);return}
  if(type==='compass'||type==='gear'){e(0,.019,0,.075,.019,.075,'#b29a66',ARCH.iron);ring(x,y+.038*s,z,.068*s,.013*s,'#665c48');for(let i=0;i<8;i++)l([.05*Math.cos(i*Math.PI/4),.04,.05*Math.sin(i*Math.PI/4)],[.085*Math.cos(i*Math.PI/4),.04,.085*Math.sin(i*Math.PI/4)],.015,.015,'#a38b61');return}
  if(type==='lantern'){B(x,y,z,.07*s,.025*s,.07*s,'#685c45',ARCH.iron);B(x,y+.025*s,z,.052*s,.09*s,.052*s,'#cbb878',ARCH.glass);for(let a of [-1,1])for(let b of [-1,1])l([a*.035,.025,b*.035],[a*.035,.12,b*.035],.012,.012,'#665b48');B(x,y+.12*s,z,.08*s,.02*s,.08*s,'#665b48',ARCH.iron);return}
  if(type==='mini-house'){B(x,y,z,.14*s,.10*s,.12*s,'#b7a38a',ARCH.plaster);t([-.08,.10,-.07],[0,.17,-.07],[.08,.10,-.07],'#a96f51');B(x,y+.10*s,z,.16*s,.026*s,.14*s,'#a96f51',ARCH.clay);return}
  if(type==='flower'||type==='seedling'){vessel(x,y,z,.063*s,.07*s,'#aa7856');for(let i=0;i<4;i++){let a=i*1.57;l([0,.06,0],[.07*Math.cos(a),.18,.07*Math.sin(a)],.009,.009,green);e(.07*Math.cos(a),.18,.07*Math.sin(a),.035,.012,.023,type==='flower'?'#caa4a0':'#7da067')}return}
 }
}
// Geometric hand-lettered signs (visible in both Classic and HD).
const artisanLetters={A:['010','101','111','101','101'],B:['110','101','110','101','110'],C:['011','100','100','100','011'],D:['110','101','101','101','110'],E:['111','100','110','100','111'],F:['111','100','110','100','100'],G:['011','100','101','101','011'],H:['101','101','111','101','101'],I:['111','010','010','010','111'],J:['001','001','001','101','010'],K:['101','101','110','101','101'],L:['100','100','100','100','111'],M:['101','111','111','101','101'],N:['101','111','111','111','101'],O:['010','101','101','101','010'],P:['110','101','110','100','100'],Q:['010','101','101','111','011'],R:['110','101','110','101','101'],S:['011','100','010','001','110'],T:['111','010','010','010','010'],U:['101','101','101','101','111'],V:['101','101','101','101','010'],W:['101','101','111','111','101'],X:['101','101','010','101','101'],Y:['101','101','010','010','010'],Z:['111','001','010','100','111'],' ':['000','000','000','000','000']};
function artisanLettering(k,word,x,y,z,width,height,col='#ece0bb'){let n=word.length,step=Math.min(width/(n*4-1),height/5),ox=x-(n*4-1)*step/2;for(let i=0;i<n;i++){let glyph=artisanLetters[word[i]]||artisanLetters[' '];for(let r=0;r<5;r++)for(let c=0;c<3;c++)if(glyph[r][c]==='1'){let a=ox+(i*4+c)*step,b=y+(4-r)*step;k.Q([a,b,z],[a+step*.89,b,z],[a+step*.89,b+step*.89,z],[a,b+step*.89,z],col,ARCH.inlay)}}}
const artisanTradeSigns={bakery:'BAKERY',produce:'GROWERS',fish:'FISH',spice:'SPICES',alderwick:'GOODS',market:'CRAFTS',barleyfield:'SEEDS',briarwood:'RANGER',eastmere:'CHANDLER',mossfen:'HERBS',frostpine:'ARCANA',greywatch:'ARMOURY',brickwright:'MODELS',amber:'ARTISAN',crown:'RELICS',tide:'HARBOUR',verdant:'BOTANY'};

const artisanTrade={bakery:['bread','roll','baguette','rye','pretzel','pie','tart','biscuit','cheese','cheese-wheel','flatbread','cake','flour'],produce:['apple','pear','plum','peach','orange','lemon','carrot','cabbage','lettuce','beet','onion','garlic','tomato','pumpkin','turnip','potato','mushroom','fig','cherry','berry','grape','radish','parsnip','leek','celery','herb','wheat','asparagus'],fish:['fish','trout','herring','salmon','eel','crab','shell','shrimp','net','rope'],spice:['spice','seed','salt','honey','bowl','jar','pitcher','vial','bottle','herb','sack'],alderwick:['bread','pot','mug','sack','rope','ledger','cheese'],market:['cloth','hide','pitcher','bowl','tool','jar','scroll'],barleyfield:['seedling','seed','carrot','pumpkin','wheat','sack','herb'],briarwood:['bow','arrow','hide','rope','wood','lantern','tool'],eastmere:['fish','net','anchor','rope','lantern','compass','map'],mossfen:['vial','bottle','herb','mushroom','jar','sack','lantern'],frostpine:['book','scroll','crystal','vial','ink','relic','ledger'],greywatch:['sword','shield','helmet','hammer','chisel','arrow','gear'],brickwright:['mini-house','brick','map','tool','chisel','hammer','wood'],amber:['wood','chisel','hammer','pot','relic','gear','mini-house'],crown:['compass','crystal','gem','book','map','relic','ink'],tide:['map','compass','anchor','net','rope','shell','lantern'],verdant:['flower','seedling','herb','vial','bowl','seed','book']};
function artisanStall(x,y,z,w,d,col,kind,index=0,register=true){let prev=artisanCapture;artisanCapture=true;try{return artisanStallGeometry(x,y,z,w,d,col,kind,index,register)}finally{artisanCapture=prev}}
function artisanStallGeometry(x,y,z,w,d,col,kind,index=0,register=true){let k=artisanKit(x,y,z),{B,E,L,Q,T}=k,wood='#795b40',trim='#ad895f',W=w*.49,D=d*.48,H=w>1.4?.83:.70,roof=H+1.23,style=index%4;artisanStats.stalls++;if(register)artisanSites.push({kind:'awning',x,z,y,w,d,col,H,roof,style,pre:worldScale===1});
 for(let side of [-1,1])for(let end of [-1,1]){let xx=side*(W-.07),zz=end*(D-.06);B(xx,0,zz,.085,roof-.045,.085,wood);B(xx,.035,zz,.12,.105,.12,'#8f8e80',ARCH.naturalStone);L([xx,roof-.39,zz],[xx-side*.20,roof-.095,zz],.05,.05,trim);L([xx,roof-.37,zz],[xx,roof-.13,zz-end*.18],.05,.05,trim)}
 for(let j=0;j<Math.ceil(w/.15);j++){let xx=-W+(j+.5)*w/Math.ceil(w/.15);B(xx,H-.055,0,w/Math.ceil(w/.15)-.008,.055,d*.95,j%2?'#b09067':'#a28058');if(j%2===0)B(xx,.12,0,w/Math.ceil(w/.15)-.012,.048,d*.80,'#8f704f');B(xx,.20,D-.035,w/Math.ceil(w/.15)-.009,H-.29,.028,j%2?'#92704d':'#a38159')}
 for(let a of [-1,1]){B(0,.19,a*(D-.03),w,.068,.075,wood);B(0,H-.10,a*(D-.025),w+.025,.07,.055,trim);B(0,roof-.04,a*(D+.02),w+.04,.07,.07,wood)}
 for(let i=0;i<8;i++){let xx=-W+i*w/8,X=xx+w/8,cc=i%2?col:'#d6c6a2';let top=t=>style===2?roof+.21*(1-Math.abs(2*t-1))-.06*t:style===3?roof+.19*Math.sin(Math.PI*t)-.19*t:roof+.12*Math.sin(Math.PI*t)*(style===1?2:1)-.13*t;for(let j=0;j<8;j++){let t=j/8,u=(j+1)/8,zz=-D-.075+t*(2*D+.15),ZZ=-D-.075+u*(2*D+.15);Q([xx,top(t),zz],[X,top(t),zz],[X,top(u),ZZ],[xx,top(u),ZZ],cc,ARCH.inlay);if(i%2===0)L([xx,top(t)+.008,zz],[xx,top(u)+.008,ZZ],.012,.012,'#b7a88b',ARCH.inlay)}}
 let list=artisanTrade[kind]||artisanTrade.alderwick,cols=w>1.4?4:3;for(let i=0;i<cols;i++){let xx=-W+(i+.5)*w/cols,r=Math.min(.18,w/cols*.38),zz=D*.23,container=(i+style)%3;if(container===0)artisanBasket(k,xx,H,zz,r,.095);else if(container===1)artisanCrate(k,xx,H,zz,r*2,r*1.65,.075);else B(xx,H,zz,r*2,.022,r*1.65,'#b08e62');for(let j=0;j<(w>1.4?5:3);j++){let type=list[(index*3+i*5+j)%list.length],sz=w>1.4?.68:.55;artisanFood(k,type,xx+(j%3-1)*r*.58,H+(container===2?.025:.085),zz+(Math.floor(j/3)-.45)*r*.8,sz,j+i)}}
 // Rear shelf and a named trade emblem.
 for(let i=0;i<3;i++){let xx=(i-1)*w*.29;artisanFood(k,list[(i+7+index)%list.length],xx,H,-D*.60,.80,i)}
 B(0,roof-.31,D+.035,w*.44,.21,.045,wood);B(0,roof-.285,D+.063,w*.39,.15,.009,'#c3a779',ARCH.inlay);artisanLettering(k,artisanTradeSigns[kind]||'GOODS',0,roof-.265,D+.075,w*.34,.10,'#4e493a');
 if(style===1){for(let side of [-1,1]){B(side*(W-.07),.13,0,.052,H-.23,d*.88,wood);B(side*(W-.07),H+.19,-D+.07,.05,.06,d*.64,trim)}B(0,H+.22,-D+.055,w*.86,.045,.17,trim);for(let j=0;j<3;j++)artisanFood(k,list[(j+3)%list.length],(j-1)*w*.25,H+.27,-D+.06,.57,j)}else if(style===3){for(let j=0;j<5;j++)B(-W+(j+.5)*w/5,H+.05,-D+.035,w/5-.012,.36,.027,j%2?'#9c7d57':'#836747');B(0,H+.43,-D+.04,w,.065,.060,wood)}else if(style===2){for(let side of [-1,1])L([side*W,roof-.09,-D],[side*W,roof-.09,D],.07,.07,wood)}artisanCrate(k,-W*.61,.18,-D*.38,w*.29,d*.41,.21);artisanBasket(k,W*.58,.18,-D*.34,Math.min(.17,w*.19),.17);if(style===2){for(let i=0;i<2;i++)L([W-.09,roof-.12,-D+i*d*.72],[W-.09,H+.22,-D+i*d*.72],.018,.018,'#a49370')}if(register){let p=k.P(W-.09,roof-.27,D-.035);lanterns.push({x:p[0],y:p[1],z:p[2]});artisanFood(k,'lantern',W-.15,roof-.48,D-.04,.8,0)}
}
function artisanWell(x,y,z){let k=artisanKit(x,y,z),{B,E,L,Q,ring}=k;for(let row=0;row<4;row++)for(let j=0;j<16;j++){let a=(j+row*.5)*Math.PI/8,xx=.72*Math.cos(a),zz=.72*Math.sin(a);B(xx,row*.145,zz,.275,.135,.21,['#969386','#a29d8e','#8b8b7f'][j%3],ARCH.naturalStone,-a+Math.PI/2)}ring(0,.61,0,.70,.16,'#b3aa96','xz',24);for(let j=0;j<24;j++){let a=j*Math.PI/12;Q([0,.18,0],[.56*Math.cos(a),.18,.56*Math.sin(a)],[.56*Math.cos(a+Math.PI/12),.18,.56*Math.sin(a+Math.PI/12)],[0,.181,0],'#537f86',ARCH.glass)}
 for(let a of [-1,1]){B(a*.72,.13,0,.12,1.87,.15,'#806247');L([a*.72,1.55,0],[a*.35,1.94,0],.075,.075,'#8f7151');for(let j=0;j<7;j++){let zz=-.63+j*.18;Q([a*.81,1.89,zz],[a*.81,1.89,zz+.18],[0,2.38,zz+.18],[0,2.38,zz],j%2?'#7b6250':'#8c725a',ARCH.slate)}}L([-.72,1.6,0],[.72,1.6,0],.08,.08,'#7b6e53',ARCH.iron);for(let j=0;j<9;j++)ring(-.12+j*.026,1.60,0,.07,.018,'#ac956a','xy',12);L([0,1.55,0],[0,.45,0],.019,.019,'#b6a27d');k.vessel(0,.32,0,.14,.22,'#97774f',ARCH.timber);ring(0,.55,0,.14,.022,'#6f756a');artisanStats.props++}
function artisanAnimals(k,kind,x,y,z,rot=0){let a=artisanKit(...k.P(x,y,z),k.s,rot),{E,L,T}=a,stone=kind==='fox'?'#a17a5b':kind==='bird'?'#a28e62':'#9d9e91';if(kind==='bird'){E(0,.12,0,.076,.088,.12,stone);E(0,.22,.07,.054,.054,.054,stone);T([-.029,.22,.11],[.029,.22,.11],[0,.20,.18],'#bba46f');for(let s of [-1,1]){E(s*.055,.13,-.025,.032,.06,.10,'#8e7c56');E(s*.038,.23,.106,.009,.009,.006,'#4e4b40');L([s*.029,.065,0],[s*.035,.005,.025],.016,.015,stone);L([s*.035,.005,.025],[s*.035,.005,.067],.018,.012,stone)}T([-.045,.13,-.09],[.045,.13,-.09],[0,.10,-.23],stone);return}
 E(0,.24,-.05,.18,.24,.21,stone);E(0,.40,.04,.115,.17,.13,stone);E(0,.57,.10,.15,.13,.15,stone);E(0,.52,.225,kind==='fox'?.085:.10,.07,kind==='fox'?.11:.06,stone);for(let s of [-1,1]){E(s*.085,.15,.14,.062,.15,.065,stone);E(s*.088,.045,.19,.078,.045,.10,stone);T([s*.03,.63,.05],[s*.15,.64,.06],[s*.12,.81,.09],stone,ARCH.naturalStone);T([s*.059,.65,.13],[s*.125,.66,.13],[s*.108,.754,.125],'#827f70');E(s*.063,.585,.227,.018,.012,.012,'#52554c');}E(0,.548,kind==='fox'?.32:.266,.032,.022,.024,'#514c43');let pts=[[0,.08,-.13],[-.19,.08,-.18],[-.30,.10,-.06],[-.28,.13,.13],[-.15,.10,.25]];for(let j=1;j<pts.length;j++)L(pts[j-1],pts[j],kind==='fox'?.105:.065,kind==='fox'?.11:.065,stone,ARCH.naturalStone)
}
function artisanCuriosity(a,x,y,z,s){let k=artisanKit(x,y,z,s),{B,E,L,Q,T,ring,vessel}=k,stone='#9f9e91',wood='#80634b',brass='#b09a68',iron='#666e69',paper='#d8c6a2',kind=a.kind;let pedestal=(w=.8,d=.65,h=.16)=>{B(0,0,0,w,h,d,stone,ARCH.naturalStone);B(0,h-.03,0,w+.03,.045,d+.03,'#b5ad99',ARCH.naturalStone);B(0,.035,d/2+.009,w*.49,.071,.016,brass,ARCH.iron);for(let j=0;j<4;j++)B((j-1.5)*w*.08,.064,d/2+.02,w*.06,.011,.007,'#6e624d',ARCH.inlay)};
 if(kind==='cat'){pedestal(1.34,1.34,.13);for(let j=0;j<4;j++){let t=j*Math.PI/2,xx=.43*Math.cos(t),zz=.43*Math.sin(t);B(xx,.13,zz,.32,.13,.32,stone,ARCH.naturalStone);if(j<3)artisanAnimals(k,'cat',xx,.26,zz,t+.65)}}
 else if(kind==='fox'){pedestal(.76,.70);artisanAnimals(k,'fox',0,.17,0,.22);E(.22,.19,.23,.065,.016,.047,brass,ARCH.iron);L([.18,.21,.22],[.25,.21,.25],.012,.012,'#745a3a')}
 else if(kind==='aviary'){pedestal(1.23,1.23,.10);ring(0,.17,0,.45,.10,stone);for(let j=0;j<8;j++){let t=j*Math.PI/4,xx=.49*Math.cos(t),zz=.49*Math.sin(t);E(xx,.20,zz,.075,.035,.075,stone,ARCH.naturalStone);if(j<7)artisanAnimals(k,'bird',xx,.23,zz,t+Math.PI/2)}}
 else if(kind==='clock'){pedestal(.82,.72,.16);B(0,.16,0,.56,1.41,.38,wood);for(let side of [-1,1]){B(side*.265,.20,.21,.06,1.37,.055,'#a07e57');B(side*.28,1.57,0,.12,.12,.49,wood)}B(0,.34,.207,.35,.92,.035,'#433c32');B(0,.33,.23,.36,.91,.012,'#8fa39a',ARCH.glass);B(0,1.56,0,.85,.82,.39,wood);B(0,2.34,0,.91,.075,.45,'#a3835f');E(0,1.98,.215,.32,.32,.045,paper);ring(0,1.98,.27,.325,.043,brass,'xy',24);for(let i=0;i<12;i++){let a=i*Math.PI/6;L([.25*Math.sin(a),1.98+.25*Math.cos(a),.267],[.285*Math.sin(a),1.98+.285*Math.cos(a),.267],.018,.011,'#5f594b')}for(let i=0;i<3;i++)ring((i-1)*.105,1.30,.25,.066,.016,brass,'xy',12)}
 else if(kind==='orrery'){pedestal(.72,.72,.18);B(0,.18,0,.24,.64,.24,wood);B(0,.73,0,.50,.10,.50,brass,ARCH.iron);E(0,1.13,0,.145,.145,.145,'#dcb66c',ARCH.glass);for(let j=0;j<3;j++){let r=.27+j*.105,a=j*.55-.55;for(let i=0;i<24;i++){let p=t=>[r*Math.cos(t),1.13+r*Math.sin(t)*Math.sin(a),r*Math.sin(t)*Math.cos(a)];L(p(i*Math.PI/12),p((i+1)*Math.PI/12),.018,.018,brass,ARCH.iron)}L([0,.80,0],[r*.75,.90,0],.018,.018,brass,ARCH.iron)}}
 else if(kind==='door'){pedestal(.94,.49,.12);for(let side of [-1,1])for(let j=0;j<7;j++)B(side*.36,.12+j*.235,0,.19,.223,.32,stone,ARCH.naturalStone);for(let i=0;i<9;i++){let t=i*Math.PI/8;L([.36*Math.cos(t),1.77+.22*Math.sin(t),-.03],[.36*Math.cos(t+Math.PI/8),1.77+.22*Math.sin(t+Math.PI/8),-.03],.15,.30,stone,ARCH.naturalStone)}for(let i=0;i<5;i++)B((i-2)*.116,.13,0,.108,1.61,.14,i%2?'#907154':'#745940');for(let h of [.30,1.43])B(0,h,.084,.59,.049,.028,iron,ARCH.iron);for(let j=0;j<3;j++){let yy=.62+j*.28;B(.18,yy,.092,.13,.115,.035,brass,ARCH.iron);ring(.18,yy+.115,.118,.043,.015,iron,'xy',12);B(.18,yy+.038,.132,.017,.036,.01,'#413d33',ARCH.inlay)}}
 else if(kind==='sword'){pedestal(.91,.82,.10);E(0,.33,0,.43,.27,.36,stone,ARCH.naturalStone);for(let i=0;i<3;i++)L([-.29+i*.15,.42,.24],[-.20+i*.15,.54,.15],.012,.012,'#686d62',ARCH.inlay);L([0,.42,0],[.13,.97,0],.085,.024,'#b8c0bb',ARCH.iron);L([-.07,.94,0],[.31,.84,0],.065,.063,brass,ARCH.iron);L([.13,.95,0],[.19,1.16,0],.062,.062,'#75533c');for(let j=0;j<5;j++)E(.14+j*.011,.98+j*.033,0,.039,.014,.039,'#a38158');E(.19,1.19,0,.062,.065,.057,brass,ARCH.iron)}
 else if(kind==='chest'){pedestal(.82,.70,.08);artisanCrate(k,0,.08,0,.77,.53,.30);B(0,.38,-.24,.82,.36,.065,wood);for(let side of [-1,1]){B(side*.28,.39,-.20,.067,.34,.019,iron,ARCH.iron);B(side*.28,.12,.277,.075,.25,.025,brass,ARCH.iron)}B(0,.29,.28,.13,.09,.035,brass,ARCH.iron);if(a.id==='archive-chest'){for(let j=0;j<3;j++){artisanFood(k,['key','relic','gear'][j],(j-1)*.22,.13,0,.90,j);B((j-1)*.22,.16,.17,.12,.015,.08,paper,ARCH.inlay)}}else{B(0,.13,0,.55,.014,.35,'#9b795b',ARCH.inlay);B(0,.15,.12,.16,.013,.09,paper,ARCH.inlay)}}
 else if(kind==='book'){pedestal(.76,.59,.39);B(0,.42,0,.68,.045,.49,'#775345');for(let side of [-1,1])for(let j=0;j<6;j++){let xx=side*(.04+j*.046);B(xx,.48-j*.003,0,.045,.046,.42,paper,ARCH.inlay);for(let i=0;i<4;i++)B(xx,.529-j*.003,-.12+i*.07,.027,.003,.022,'#8e8067',ARCH.inlay)}for(let j=0;j<7;j++)T([-.27+j*.084,.45,.25],[-.23+j*.084,.45,.25],[-.25+j*.084,.52,.27],'#d2c9b3')}
 else if(kind==='postbox'){pedestal(.45,.40,.18);B(0,.18,0,.19,.71,.19,wood);B(0,.87,0,.62,.40,.43,'#a34f40',ARCH.timber);for(let j=0;j<5;j++)B((j-2)*.115,.88,.22,.108,.37,.025,'#ac5948');for(let side of [-1,1])Q([0,1.51,-.26],[0,1.51,.26],[side*.36,1.28,.26],[side*.36,1.28,-.26],'#714238',ARCH.clay);B(0,1.15,.241,.37,.055,.012,'#3f3b30',ARCH.inlay);B(0,.96,.242,.16,.09,.012,brass,ARCH.iron);artisanAnimals(k,'bird',0,1.51,0,.1)}
 else if(kind==='vane'){pedestal(.48,.48,.15);L([0,.15,0],[0,1.67,0],.075,.075,wood);for(let i=0;i<4;i++){let a=i*Math.PI/2;L([0,1.36,0],[.34*Math.cos(a),1.36,.34*Math.sin(a)],.038,.038,brass,ARCH.iron);T([.34*Math.cos(a),1.39,.34*Math.sin(a)],[.25*Math.cos(a),1.45,.25*Math.sin(a)],[.25*Math.cos(a),1.32,.25*Math.sin(a)],brass,ARCH.iron)}}
 else if(kind==='kite'){pedestal(.70,.64,.16);L([0,.16,0],[0,1.56,0],.07,.07,wood);for(let j=0;j<4;j++){let corners=[[0,2.0,0],[.41,1.57,0],[0,1.11,0],[-.41,1.57,0]];T([0,1.57,.025],corners[j],corners[(j+1)%4],j%2?'#a8755a':'#d6b478');L(corners[j],corners[(j+1)%4],.016,.016,'#e0cda0')}L([0,2,0],[0,1.11,0],.028,.028,wood);L([-.41,1.57,0],[.41,1.57,0],.028,.028,wood)}
 else if(kind==='scrap'){pedestal(.83,.73,.18);for(let j=0;j<3;j++){let xx=(j-1)*.25,yy=.57+j*.17;L([xx,.18,0],[xx,yy,0],.045,.045,iron,ARCH.iron);ring(xx,yy,0,.16,.075,brass,'xy',16);E(xx,yy,0,.055,.055,.04,iron,ARCH.iron);for(let i=0;i<10;i++){let a=i*Math.PI/5;L([xx+.14*Math.cos(a),yy+.14*Math.sin(a),0],[xx+.21*Math.cos(a),yy+.21*Math.sin(a),0],.055,.052,brass,ARCH.iron)}}}
 else if(kind==='stage'){pedestal(1.08,.78,.16);for(let i=0;i<9;i++)B((i-4)*.109,.17,0,.105,.04,.68,i%2?'#ae8b63':'#977653');for(let side of [-1,1]){B(side*.43,.21,-.29,.11,1.06,.13,wood);for(let j=0;j<5;j++)B(side*(.21+j*.038),.24,-.25,.041,.86-.024*j,.065,j%2?'#8f5f6b':'#aa7b83',ARCH.inlay);artisanFood(k,'lantern',side*.35,1.04,-.22,.65,0)}B(0,1.23,-.27,.99,.14,.17,wood);for(let j=0;j<8;j++)E((j-3.5)*.115,1.24,-.16,.038,.045,.024,brass,ARCH.iron)}
 else if(kind==='bell'){pedestal(.84,.72,.16);for(let side of [-1,1]){B(side*.32,.16,0,.10,1.32,.12,wood);L([side*.32,1.17,0],[side*.10,1.46,0],.063,.063,wood)}B(0,1.47,0,.81,.12,.18,wood);vessel(0,.78,0,.23,.49,brass,ARCH.iron);L([0,1.26,0],[0,1.48,0],.045,.045,iron,ARCH.iron);E(0,.75,0,.047,.055,.047,iron,ARCH.iron)}
}
function artisanMotion(t){if(interior)return;if(audioPrefs().reduce)t=0;let old=seed;try{for(let a of artisanSites){let x=a.pre?a.x*worldScale:a.x,z=a.pre?a.z*worldScale:a.z;if(Math.hypot(pos.x-x,pos.z-z)>13||!regionUnlocked(gateFor(x,z)))continue;let k=artisanKit(x,a.y,z,a.s||1),{L,Q,E,T,ring}=k,wind=audioPrefs().reduce?0:Math.min(1.6,.25+climate.wind/24);if(a.kind==='awning'){let D=a.d*.48,W=a.w*.49;for(let i=0;i<8;i++){let u=-W+i*a.w/8,v=u+a.w/8,dy=.035*Math.sin(t*2.5+i*.6)*wind,dz=.045*Math.sin(t*2.2+i*.6)*wind;Q([u,a.roof-.13,D+.075],[v,a.roof-.13,D+.075],[v,a.roof-.27+dy,D+.075+dz],[u,a.roof-.27+dy,D+.075+dz],i%2?a.col:'#d6c6a2')}}else if(a.kind==='orrery'){for(let j=0;j<3;j++){let r=.27+j*.105,u=t*(.65-j*.14)+j*2.1,tilt=j*.55-.55;E(r*Math.cos(u),1.13+r*Math.sin(u)*Math.sin(tilt),r*Math.sin(u)*Math.cos(tilt),.054,.054,.054,['#86a9af','#b97c5b','#9ca66f'][j],ARCH.inlay)}}else if(a.kind==='clock'){let ct=window.irlLoreUI&&!window.irlLoreUI.restored().has('alderwick')?0:t,u=ct*.13;L([0,1.98,.30],[Math.sin(u)*.21,1.98+Math.cos(u)*.21,.30],.022,.012,'#4f4a3c',ARCH.iron);L([0,1.98,.302],[Math.sin(u/12)*.15,1.98+Math.cos(u/12)*.15,.302],.033,.013,'#5a5141',ARCH.iron);let d=Math.sin(ct*1.65)*.09;L([0,1.24,.26],[d,.52,.26],.015,.015,'#b6a06b',ARCH.iron);E(d,.52,.26,.067,.067,.024,'#baa06a',ARCH.iron)}else if(a.kind==='vane'){artisanAnimals(k,'bird',0,1.68,0,t*.32+Math.sin(t*.8)*.25)}else if(a.kind==='kite'){let p=[0,1.11,0];for(let i=1;i<=5;i++){let q=[Math.sin(i*.62+t*2)*i*.052*wind,1.11-i*.105,.035*i];L(p,q,.012,.012,'#a58c64');T([q[0]-.06,q[1]+.025,q[2]],q,[q[0]+.06,q[1]-.025,q[2]],i%2?'#a67257':'#6d8b8a');p=q}}}}finally{seed=old}}

function legacyStall(x,z,col){let y=terrain(x,z);cub(x,y,z,1.75,.72,1.1,'#88673d');for(let a of [-.8,.8])for(let b of [-.52,.52])cub(x+a,y,z+b,.11,2.15,.11,'#765836');for(let i=0;i<6;i++){let xx=x-.94+i*.32,cc=i%2?col:'#d6c6a0';for(let j=0;j<6;j++){let t=j/6,u=(j+1)/6,H=a=>y+2.25-.25*a-.105*Math.sin(Math.PI*a),Z=a=>z-.65+1.35*a;quad([xx,H(t),Z(t)],[xx,H(u),Z(u)],[xx+.32,H(u),Z(u)],[xx+.32,H(t),Z(t)],cc)}quad([xx,y+2.0,z+.7],[xx,y+1.83,z+.7],[xx+.32,y+1.83,z+.7],[xx+.32,y+2.0,z+.7],cc)}for(let i=0;i<4;i++)gem(x-.58+i*.36,y+.8,z+.13,.13,.16,.13,i%2?'#9b5631':'#aab24c',5);boxCollider(x,z,1.8,1.15);mapObjects.push({x,z,w:1.9,d:1.2,c:col})}
function stall(x,z,col){let start=verts.length;legacyStall(x,z,col);let old=seed;artisanDiscard(start);try{let i=['#923d32','#74864b','#456a87','#a18742'].indexOf(col);artisanStall(x,terrain(x,z),z,1.75,1.10,col,['bakery','produce','fish','spice'][Math.max(0,i)],Math.max(0,i))}finally{seed=old}}
function legacyWell(x,z){let y=terrain(x,z),n=10;for(let i=0;i<n;i++){let a=i*Math.PI*2/n,b=(i+1)*Math.PI*2/n,pt=(r,h,t)=>[x+r*Math.cos(t),y+h,z+r*Math.sin(t)];quad(pt(.82,0,a),pt(.82,.65,a),pt(.82,.65,b),pt(.82,0,b),'#8e8d7e');quad(pt(.82,.65,a),pt(.58,.65,a),pt(.58,.65,b),pt(.82,.65,b),'#b2ad96');quad(pt(.58,.65,a),pt(.58,.1,a),pt(.58,.1,b),pt(.58,.65,b),'#64665b');tri([x,y+.12,z],pt(.58,.12,b),pt(.58,.12,a),'#4a7881')}for(let s of [-1,1])cub(x+s*.73,y,z,.12,1.98,.12,'#7c5c37');beam([x-.8,y+1.91,z],[x+.8,y+1.91,z],.15,.15,'#947048');circCollider(x,z,.83);mapObjects.push({x,z,r:.8,c:'#9a9a87'})}
function well(x,z){let start=verts.length;legacyWell(x,z);let old=seed;artisanDiscard(start);try{artisanWell(x,terrain(x,z),z)}finally{seed=old}}
// Cultivated beds: terrain-following furrows and recognizable botanical silhouettes.
function cropLeaf(x,y,z,angle,length,width,rise,col,vein,curve=.12){
 let ca=Math.cos(angle),sa=Math.sin(angle),rows=[];
 const segments=width>.04?6:4;for(let i=0;i<=segments;i++){let t=i/segments,r=length*t,w=width*Math.pow(Math.sin(Math.PI*t),.78)*(.92+.08*Math.sin(i*2.7+angle)),yy=y+rise*t+curve*Math.sin(Math.PI*t),cx=x+ca*r,cz=z+sa*r;rows.push([[cx-sa*w,yy-.026*Math.sin(Math.PI*t),cz+ca*w],[cx,yy,cz],[cx+sa*w,yy-.026*Math.sin(Math.PI*t),cz-ca*w]])}
 for(let i=0;i<segments;i++){let A=rows[i],B=rows[i+1];if(i===0){archTri(ARCH.leaf,A[1],B[0],B[1],col,1,false);archTri(ARCH.leaf,A[1],B[1],B[2],col,.91,false)}else if(i===segments-1){archTri(ARCH.leaf,A[0],B[1],A[1],col,1,false);archTri(ARCH.leaf,A[1],B[1],A[2],col,.91,false)}else{archQuad(ARCH.leaf,A[0],B[0],B[1],A[1],col,1,false);archQuad(ARCH.leaf,A[1],B[1],B[2],A[2],col,.91,false);if(width>.025){let a=A[1],b=B[1],w=.0018;archQuad(ARCH.leaf,[a[0]-sa*w,a[1]+.002,a[2]+ca*w],[b[0]-sa*w,b[1]+.002,b[2]+ca*w],[b[0]+sa*w,b[1]+.002,b[2]-ca*w],[a[0]+sa*w,a[1]+.002,a[2]-ca*w],vein,.94,false)}}}
}
function farm(){
 let local=9173;const R=()=>((local=(Math.imul(local,1664525)+1013904223)>>>0)/4294967296);
 // Preserve the original farm's exact global PRNG consumption so later world placement is unchanged.
 for(let x=3.8;x<10.5;x+=.8)for(let z=5;z<11;z+=.8)for(let i=0;i<30;i++)rand();
 for(let row=0;row<9;row++){
  let cx=4.04+row*.76,kind=row<2?'cabbage':row<4?'carrot':row<6?'wheat':row<8?'beet':'herb';
  // A continuous mound, not a series of flat floating squares. Its edges meet the terrain.
  const profile=[[-.31,.012],[-.23,.038],[-.13,.080],[0,.105],[.13,.080],[.23,.038],[.31,.012]];
  for(let z=4.95;z<10.97;z+=.19){let zz=Math.min(11.02,z+.19);for(let j=0;j<profile.length-1;j++){
   let [u,h]=profile[j],[v,k]=profile[j+1];
   const edge=t=>.026*Math.sin(t*4+row)+.014*Math.sin(t*8.1+row*3);
   const bed=(u,h,t)=>{let xx=cx+u+edge(t),fade=Math.min(1,(t-4.95)*4,(11.02-t)*4);return [xx,terrain(xx,t)+.007+(h-.007)*Math.max(0,fade),t]};
   let A=bed(u,h,z),B=bed(v,k,z),C=bed(v,k,zz),D=bed(u,h,zz),col=['#806b53','#816c54','#826d55'][Math.floor(R()*3)];archQuad(ARCH.soil,A,D,C,B,col,1,false)
  }}
  let spacing=kind==='wheat'?.22:kind==='carrot'?.34:.38;
  for(let z=5.16;z<10.84;z+=spacing){
   let x=cx+(R()-.5)*.11,zz=z+(R()-.5)*.075,y=terrain(x,zz)+.095,scale=.84+R()*.28,rotation=R()*Math.PI*2;
   if(kind==='cabbage'){arch(ARCH.leaf,()=>roundMesh(x,y+.064*scale,zz,.071*scale,.067*scale,.071*scale,'#9aab79',9,5,rotation));for(let i=0;i<10;i++){let outer=i<6,L=(outer?.17:.105)*scale,W=(outer?.075:.05)*scale;cropLeaf(x,y+.012,zz,rotation+i*2.399,L,W,(outer?.045:.125)*scale,['#64804c','#80995b','#a1b677'][i%3],'#b3c18d',.045*scale)}}
   else if(kind==='wheat'){for(let i=0;i<3;i++){let a=rotation+i*2.399,xx=x+Math.cos(a)*.045,bb=zz+Math.sin(a)*.045,hh=(.37+R()*.16)*scale,tip=[xx+Math.cos(a)*.035,y+hh,bb+Math.sin(a)*.035];archBeam(ARCH.leaf,[xx,y,bb],tip,.011,.011,'#9b9551');for(let j=0;j<2;j++)cropLeaf(xx,y+.11+j*.09,bb,a+j*2.1,.13*scale,.014,.09,'#87974d','#aab46d',.04);arch(ARCH.leaf,()=>roundMesh(tip[0],tip[1]+.045,tip[2],.020,.070,.020,'#c6a363',6,4));for(let j=0;j<3;j++){let dy=.025*j,tx=tip[0]+Math.cos(a+j*2)*.027,tz=tip[2]+Math.sin(a+j*2)*.027;archTri(ARCH.leaf,[tip[0]-.003,tip[1]+dy,tip[2]],[tip[0]+.003,tip[1]+dy,tip[2]],[tx,tip[1]+dy+.055,tz],'#d7bd77',1,false)}}}
   else if(kind==='carrot'){for(let i=0;i<4;i++){let a=rotation+i*2.399;cropLeaf(x,y,zz,a,.13*scale,.014,.16*scale,'#668b4c','#a0aa66',.035);for(let j=1;j<=2;j++)for(let side of [-1,1]){let t=j/3;cropLeaf(x+Math.cos(a)*.13*t*scale,y+.16*t*scale,zz+Math.sin(a)*.13*t*scale,a+side*.85,.045*scale,.012,.02,'#7c9a50','#98ab68',.014)}}}
   else if(kind==='beet'){for(let i=0;i<7;i++){let a=rotation+i*2.399;archBeam(ARCH.leaf,[x,y,zz],[x+Math.cos(a)*.035,y+.07,zz+Math.sin(a)*.035],.012,.012,'#8e4f54');cropLeaf(x+Math.cos(a)*.035,y+.07,zz+Math.sin(a)*.035,a,.13*scale,.045,.10*scale,['#4b764f','#6e9257'][i%2],'#a56b6b',.05)}}
   else{for(let i=0;i<7;i++){let a=rotation+i*2.399;cropLeaf(x,y,zz,a,.13*scale,.028,.12*scale,'#768f63','#b4c194',.05);if(i%3===0)arch(ARCH.leaf,()=>roundMesh(x+Math.cos(a)*.09,y+.20*scale,zz+Math.sin(a)*.09,.025,.02,.025,'#b5a2c3',6,4))}}
  }
 }
 fence(3.0,4.2,10);fence(3,4.2,9,true);fence(11,4.2,9,true);fence(3,11.4,4);fence(7.8,11.4,4)
}
// Hand-placed village, market, farm and fortified keep.
cottage(-5.3,-6.2,4.3,3.8);cottage(5.5,-8.6,4.3,4.1,1);cottage(-10.0,-11.8,4.2,3.9);cottage(-7.3,6.7,3.7,3.5,1);cottage(7.5,-17.5,4.4,3.8);cottage(24,-7,4.4,3.9);cottage(28,4.5,4.7,4.4,1);
well(-4.3,2.9);stall(-4.4,-12.1,'#923d32');stall(-1.6,-12.1,'#74864b');stall(1.3,-12.1,'#456a87');stall(4.1,-12.1,'#a18742');
farm();fence(-9.8,3.0,6);fence(3.2,-4.8,7);fence(23,1.3,6);
tower(-16,-23);tower(-6,-23);tower(-16,-32);tower(-6,-32);wall(-16,-27.5,.78,7);wall(-6,-27.5,.78,7);wall(-11,-32,8,.78);wall(-13.7,-23,2.8,.78);wall(-8.3,-23,2.8,.78);cottage(-11,-28,3.5,3.1,1);
// Raised wooden bridge, crossing the river.
let bx=riverCenter(bridgeZ);for(let i=0;i<16;i++){let x=bx-3.85+i*.5;cub(x,.19,bridgeZ,.49,.15,2.6,i%2?'#96774c':'#a08253');for(let s of [-1,1]){if(i%3===0)cub(x,.34,bridgeZ+s*1.25,.13,.86,.13,'#735536');if(i<15)beam([x,.92,bridgeZ+s*1.25],[x+.50,.92,bridgeZ+s*1.25],.09,.1,'#917246')}}for(let s of [-1,1])boxCollider(bx,bridgeZ+s*1.29,8,.10);for(let i=0;i<16;i++){let x=bx-3.85+i*.5;for(let side of [-1,1]){archCub(ARCH.iron,x,.341,bridgeZ+side*1.09,.047,.013,.047,'#62635b');if(i%3===0){archCub(ARCH.iron,x,.99,bridgeZ+side*1.25,.16,.045,.16,'#7f8175');archBeam(ARCH.timber,[x,.42,bridgeZ+side*1.25],[x+.33,.85,bridgeZ+side*1.25],.047,.055,'#97764f')}}}
// Forest and scattered oaks, clear all roads and buildings.
for(let [x,z,s] of [[-11,-4,1.1],[-9,-1,1],[-6,4,.9],[-11,7,1.2],[11,4,1],[9,14,1.1],[12,-9,1],[-1,-17,1.1],[-6,-15,1.1],[9,-14,1.2],[-14,-9,1.1],[-14,3,1.1],[1,-10,.9],[-3,13,1.1],[4,16,1.3],[-13,14,1.1],[23,7,1],[28,-11,1.2],[32,5,1.2]])tree(x,z,s);
function overlaps(x,z,r){let candidates=collisionIndex&&r<=.6?collisionIndex.get(Math.floor(x/4)+','+Math.floor(z/4))||[]:solid;return candidates.some(o=>o.r!==undefined?Math.hypot(x-o.x,z-o.z)<r+o.r:Math.abs(x-o.x)<o.w+r&&Math.abs(z-o.z)<o.d+r)}
for(let i=0;i<215;i++){let x=rand()*70-35,z=rand()*70-35;if(Math.abs(x-riverCenter(z))<4.1||path(x,z)||Math.abs(x)<12&&Math.abs(z)<18||x>-19&&x<-3&&z<-20||overlaps(x,z,1.1))continue;tree(x,z,.82+rand()*.52,i%3===0)}
for(let i=0;i<67;i++){let x=rand()*68-34,z=rand()*68-34;if(path(x,z)||Math.abs(x-riverCenter(z))<3.8||overlaps(x,z,.6))continue;stone(x,z,.28+rand()*.68)}
for(let i=0;i<130;i++){let x=rand()*68-34,z=rand()*68-34;if(!path(x,z)&&Math.abs(x-riverCenter(z))>3.7&&!overlaps(x,z,.15))flower(x,z)}
// Landmark signs, hay bales, crates and logs.
for(let [x,z] of [[-2.7,-.5],[3.1,-9],[11.3,-.4],[-11.7,-20]]){let y=terrain(x,z);cub(x,y,z,.1,1.25,.1,'#80603d');cub(x,y+.91,z,.72,.28,.10,'#a17a4b');circCollider(x,z,.10)}
for(let [x,z] of [[-7,1],[-7.6,1.2],[5,-5.7],[5.8,-5.7],[9.9,12.8],[10.7,12.8],[25,-4]]){let y=terrain(x,z);cub(x,y,z,.62,.62,.65,'#987446');for(let s of [-1,1]){cub(x+s*.23,y+.02,z+.34,.06,.58,.04,'#755633');cub(x,y+s*.23+.31,z+.34,.58,.06,.04,'#755633')}boxCollider(x,z,.63,.66)}

// Handmade, free original environment props. All meshes and procedural materials are generated in this application.
const detailSeed=seed;seed=60219;
function cobble(x,z,sx,sz){
  const palette=['#978d7b','#928a77','#9e9482','#918878','#a09785'];
  const color=palette[Math.floor(rand()*palette.length)], angle=Math.sin(x*17+z*11)*1.6, ring=[],crown=[];
  const count=6;
  for(let i=0;i<count;i++){
    const a=angle+i*Math.PI*2/count,r=.76+rand()*.26,u=sx*Math.cos(a)*r,v=sz*Math.sin(a)*r;
    ring.push([x+u,terrain(x+u,z+v)+.004,z+v]);
    crown.push([x+u*.79,terrain(x+u*.79,z+v*.79)+.015,z+v*.79]);
  }
  for(let i=0;i<count;i++){
    const j=(i+1)%count,b=.96+rand()*.05;
    archQuad(ARCH.naturalStone,ring[i],crown[i],crown[j],ring[j],color,.97);
    archTri(ARCH.naturalStone,[x,terrain(x,z)+.018,z],crown[j],crown[i],color,.99,false);
  }
}
for(let z=-14;z<4;z+=.55)for(let x=-1.52;x<1.6;x+=.52){if(rand()>.36)cobble(x+(rand()-.5)*.1,z+(rand()-.5)*.12,.24,.21)}
for(let x=-12;x<12;x+=.56)for(let z=-2.64;z<-.44;z+=.53){if(Math.abs(x)>1.8&&rand()>.42)cobble(x,z+(rand()-.5)*.12,.23,.22)}
function shrub(x,z,s){if(overlaps(x,z,.22)||Math.abs(x-riverCenter(z))<3.6)return;let y=terrain(x,z),natureStart=verts.length;for(let i=0;i<5;i++){let a=i*1.72,rr=i?.26*s:0;let xx=x+Math.cos(a)*rr,yy=y+(.28+rand()*.12)*s,zz=z+Math.sin(a)*rr,rx=(.34+rand()*.14)*s;if(Math.max(rx,.3*s,.33*s)<.23)for(let k=0;k<16;k++)rand();roundMesh(xx,yy,zz,rx,.3*s,.33*s,['#4b7434','#577b38','#668642','#5a7b36'][i%4],10,5,a)}for(let i=0;i<3;i++){let a=rand()*6.28;gem(x+Math.cos(a)*.35*s,y+.43*s,z+Math.sin(a)*.35*s,.052*s,.04*s,.052*s,'#c7b78a',5)}recordNature('bush',natureStart,x,y,z,s,s,s)}
for(let p of [[-2.8,-8.1],[-2.8,-5.7],[2.65,-7.2],[2.6,-4.1],[-6.3,1.8],[-4.7,5.6],[3.1,3.8],[11.3,5.3],[11.6,10.4],[7,13.7],[-13,-19],[-5,-18.5],[21,1.8],[24,4.7],[26,-4.8],[8,-13.7],[-3.4,8.4],[-10,9.5]])shrub(p[0],p[1],.72+rand()*.45)
function legacyBarrel(x,z,s=.75){if(overlaps(x,z,.25*s))return;let y=terrain(x,z),pal=['#8b653d','#9c7445','#a37d4e','#86613a'];let n=12,profile=[[0,.31],[.13,.37],[.43,.39],[.7,.34],[.78,.30]];function p(j,i){let a=i*2*Math.PI/n;return [x+profile[j][1]*s*Math.cos(a),y+profile[j][0]*s,z+profile[j][1]*s*Math.sin(a)]}for(let j=0;j<profile.length-1;j++)for(let i=0;i<n;i++)quad(p(j,i),p(j,i+1),p(j+1,i+1),p(j+1,i),pal[i%4]);for(let i=0;i<n;i++)tri([x,y+.78*s,z],p(4,i),p(4,i+1),'#ad8b59',.98);for(let hh of [.13,.6])for(let i=0;i<n;i++){let a=i*2*Math.PI/n,b=(i+1)*2*Math.PI/n,r=.386*s,A=[x+r*Math.cos(a),y+hh*s,z+r*Math.sin(a)],B=[x+r*Math.cos(b),y+hh*s,z+r*Math.sin(b)];quad(A,B,[B[0],B[1]+.065*s,B[2]],[A[0],A[1]+.065*s,A[2]],'#53574d')}circCollider(x,z,.32*s)}
for(let p of [[-3.1,-7.8],[-3.2,-8.5],[7.9,-6.2],[7.5,-5.7],[-2.9,-12.1],[5.3,-12.2],[22.2,-4.7],[23.1,-4.6],[-8.2,4.3]])barrel(...p,.77+rand()*.22)
function legacyLantern(x,z){if(overlaps(x,z,.13))return;let y=terrain(x,z);tapered(x,y,z,.17,.17,.10,.10,2.4,'#64492f');beam([x,y+2.17,z],[x+.42,y+2.17,z],.085,.085,'#695137');let xx=x+.4;for(let a of [-1,1])for(let b of [-1,1])beam([xx+a*.12,y+1.77,z+b*.12],[xx+a*.12,y+2.11,z+b*.12],.036,.036,'#65563f');cub(xx,y+1.8,z,.185,.27,.185,'#d7bd75');cub(xx,y+1.74,z,.27,.07,.27,'#65513a');tapered(xx,y+2.1,z,.30,.30,.06,.06,.15,'#68543c');circCollider(x,z,.12);lanterns.push({x:xx,y:y+1.94,z})}
for(let p of [[-2.1,-.9],[2.25,1.5],[-2.1,-9.6],[2.15,-9.6],[10.9,.45],[19.9,.45],[-11.9,-20.3],[-10.1,-20.3]])lantern(...p)
function barrel(x,z,s=.75){let start=verts.length;legacyBarrel(x,z,s);if(verts.length===start)return;let k=artisanKit(x,terrain(x,z),z,s);for(let i=0;i<12;i++){let a=i*Math.PI/6;k.L([.32*Math.cos(a),.06,.32*Math.sin(a)],[.38*Math.cos(a),.41,.38*Math.sin(a)],.010,.010,'#725b3f');k.L([.38*Math.cos(a),.41,.38*Math.sin(a)],[.31*Math.cos(a),.74,.31*Math.sin(a)],.009,.009,'#725b3f')}for(let i=-2;i<=2;i++){let xx=i*.106,r=Math.sqrt(Math.max(.001,.29*.29-xx*xx));k.L([xx,.784,-r],[xx,.784,r],.010,.009,'#755b41')}k.E(.09,.79,.05,.038,.016,.038,'#746147');artisanStats.props++}
function bench(x,z,rot=0){if(overlaps(x,z,.5))return;let y=terrain(x,z),style=Math.abs(Math.round(x*13+z*19))%3,ca=Math.cos(rot),sa=Math.sin(rot),P=(u,v,h)=>[x+u*ca-v*sa,y+h,z+u*sa+v*ca],wood=['#98734e','#aa8256','#8c6947'];
 function plank(u,v,h,w,hh,d,c){let p=P(u,v,h);arch(ARCH.timber,()=>bevelBox(p[0],p[1],p[2],w,hh,d,c,rot))}
 shadow(x,z,.82,.39);
 for(let side of [-1,1]){
  for(let front of [-1,1])archBeam(ARCH.timber,P(side*.58,front*.20,0),P(side*.50,front*.13,.43),.075,.082,'#72543b');
  archBeam(ARCH.timber,P(side*.52,-.22,.34),P(side*.52,.22,.34),.075,.065,'#846245');
  if(style!==0)archBeam(ARCH.timber,P(side*.51,-.14,.36),P(side*.54,-.27,.91),.075,.08,'#755538');
 }
 archBeam(ARCH.timber,P(-.54,0,.15),P(.54,0,.15),.085,.09,'#826044');
 for(let j=0;j<4;j++){plank(0,-.165+j*.11,.43,1.43-(j%2)*.025,.062,.105,wood[(j+style)%3]);for(let side of [-1,1]){let p=P(side*.52,-.165+j*.11,.493);archCub(ARCH.iron,p[0],p[1],p[2],.021,.009,.021,'#57504a')}}
 if(style!==0){for(let j=0;j<2;j++)plank(0,-.242-j*.024,.67+j*.14,1.38,.095,.052,wood[(style+j)%3])}
 // Small iron fasteners and discreet worn dirt at the legs.
 for(let side of [-1,1]){let p=P(side*.54,.18,.025);arch(ARCH.soil,()=>roundMesh(p[0],p[1],p[2],.14,.026,.13,'#87745c',9,3))}
 boxCollider(x,z,1.4,.48)
}
bench(-3.7,3.8);bench(4.1,-3.9);bench(22.7,3.4);
for(let z=-20;z<-16;z+=.6)for(let x=-12;x<-10;x+=.56){if(rand()>.25)cobble(x,z,.25,.23)}
// Castle entrance: sculpted stone voussoirs rather than a square lintel.
for(let s of [-1,1]){let x=-11+s*1.05,z=-23;for(let j=0;j<5;j++)cub(x,terrain(x,z)+j*.34,z,.38,.32,.82,['#9c9989','#a4a192','#999688'][j%3])}
let ax=-11,az=-23,ay=terrain(ax,az)+1.62;for(let i=0;i<11;i++){let a=i*Math.PI/11,b=(i+1)*Math.PI/11,ir=.99,or=1.36;let P=(r,t,d)=>[ax+r*Math.cos(t),ay+r*Math.sin(t),az+d];for(let d of [-.42,.42])quad(P(ir,a,d),P(or,a,d),P(or,b,d),P(ir,b,d),'#a6a396',.96+rand()*.08);quad(P(or,a,-.42),P(or,b,-.42),P(or,b,.42),P(or,a,.42),'#a6a396');quad(P(ir,a,-.42),P(ir,b,-.42),P(ir,b,.42),P(ir,a,.42),'#8f8b7f')}
seed=detailSeed;


function brickwrightBuilding(){let start=verts.length,x=-11.5,z=10.7,y=terrain(x,z),W=2.8,D=2.25,H=2.45;
shadow(x,z,1.9,1.6);cub(x,y,z,W,H,D,'#b3a78a');cub(x,y,z,W+.08,.40,D+.08,'#8b887c');
for(let j=0;j<4;j++)for(let i=0;i<6;i++){let xx=x-1.16+i*.46+(j%2)*.08;for(let side of [-1,1])cub(xx,y+.05+j*.10,z+side*(D/2+.025),.42,.09,.04,['#a29d8f','#989487','#b0aa97'][(i+j)%3])}
for(let xx of [-1.34,0,1.34])for(let s of [-1,1])cub(x+xx,y+.38,z+s*(D/2+.025),.13,H-.38,.14,'#745437');
for(let s of [-1,1]){cub(x,y+1.62,z+s*(D/2+.04),W,.12,.15,'#745437');cub(x,y+2.25,z+s*(D/2+.04),W,.13,.15,'#725137');for(let dx of [-1.0,1.0])beam([x+dx,y+.45,z+s*(D/2+.085)],[x+dx*.32,y+1.53,z+s*(D/2+.085)],.10,.075,'#8a633e')}
let front=z-D/2-.06;
cub(x,y+.08,front,.82,1.55,.11,'#4e3827');for(let i=0;i<5;i++)cub(x-.34+i*.17,y+.12,front-.065,.15,1.46,.045,'#8e6239');cub(x+.24,y+.86,front-.10,.055,.055,.045,'#d7bc75');
for(let s of [-1,1]){let xx=x+s*.9;for(let side of [-1,1]){let zz=z+side*(D/2+.08);cub(xx,y+1.08,zz,.54,.60,.065,'#493f2d');cub(xx,y+1.13,zz+side*.04,.44,.49,.035,'#c7ab67');cub(xx,y+1.11,zz+side*.07,.055,.55,.035,'#745437');cub(xx,y+1.36,zz+side*.07,.49,.055,.035,'#745437')}}
const ridge=y+H+1.15,z0=z-D/2-.22,z1=z+D/2+.22,edge=W/2+.23;
tri([x-edge,y+H,z0],[x,ridge,z0],[x+edge,y+H,z0],'#a79c80');tri([x-edge,y+H,z1],[x+edge,y+H,z1],[x,ridge,z1],'#a79c80');
for(let side of [-1,1])for(let j=0;j<9;j++){let t=j/9,u=(j+1)/9,xa=x+side*edge*t,xb=x+side*edge*u,ya=ridge-1.15*t,yb=ridge-1.15*u;for(let zz=z0;zz<z1;zz+=.33){let b=Math.min(z1,zz+.33),col=['#4f756b','#557e72','#5f8575','#486d64'][(j+Math.floor((zz-z0)*3))%4];quad([xa,ya,zz],[xa,ya,b],[xb,yb,b],[xb,yb,zz],col)}}beam([x,ridge+.025,z0],[x,ridge+.025,z1],.12,.13,'#485c4d');
cub(x+.80,y+H+.15,z+.52,.35,1.27,.35,'#9b9587');cub(x+.80,y+H+1.42,z+.52,.45,.12,.45,'#777a70');;chimneys.push({x:x+.80,y:y+H+1.54,z:z+.52});
for(let side of [-1,1]){let zz=z+side*(D/2+.14);cub(x,y+1.87,zz,1.25,.44,.09,'#64492f');cub(x,y+1.91,zz+side*.06,1.12,.32,.045,'#d2bd85');for(let i=0;i<3;i++){let col=['#9d4c37','#497b8a','#c5a14f'][i],xx=x-.31+i*.31;cub(xx,y+2.00,zz+side*.09,.24,.14,.08,col);for(let dx of [-.055,.055])cub(xx+dx,y+2.14,zz+side*.09,.065,.028,.065,col)}}
boxCollider(x,z,W+.15,D+.15);mapObjects.push({x,z,w:W,d:D,c:'#658579'});registerRoom({id:'original-13',name:'Brickwright Workshop',type:'brick',x,z,w:W,d:D,start,end:verts.length,gate:gateFor(x,z),col:'#b3a78a',door:-1});
// Outdoor workbench and an original interlocking-brick model castle.
let tx=-13.15,tz=8.05,ty=terrain(tx,tz);for(let xx of [-.47,.47])for(let zz of [-.25,.25])cub(tx+xx,ty,tz+zz,.12,.68,.12,'#765233');cub(tx,ty+.65,tz,1.16,.11,.73,'#9d7747');
const palette=['#a94e3d','#c7a651','#4e8090','#678851','#b4a58c'];
function brick(xx,yy,zz,ww,dd,col){cub(xx,yy,zz,ww,.105,dd,col);for(let xx2=-ww/2+.07;xx2<ww/2-.02;xx2+=.14)cub(xx+xx2,yy+.105,zz,.066,.028,.066,col)}
for(let j=0;j<4;j++){brick(tx-.24,ty+.76+j*.105,tz-.07,.42,.26,palette[j]);brick(tx+.24,ty+.76+j*.105,tz-.07,.42,.26,palette[(j+2)%5])}
brick(tx,ty+1.075,tz-.07,.36,.25,'#b4a58c');brick(tx-.23,ty+1.18,tz-.07,.24,.25,'#9e4b38');brick(tx+.23,ty+1.18,tz-.07,.24,.25,'#4e8090');
for(let j=0;j<3;j++)brick(tx-.30+j*.28,ty+.76,tz+.23,.23,.14,palette[j]);boxCollider(tx,tz,1.18,.75);
for(let z1=7.8;z1<9.5;z1+=.30)for(let x1=-12.1;x1<-10.8;x1+=.30){if(rand()>.16)cobble(x1,z1,.14,.13)}
}
brickwrightBuilding();barrel(-9.8,11.8,.7);
function lantern(x,z){let start=verts.length;legacyLantern(x,z);if(verts.length===start)return;let k=artisanKit(x,terrain(x,z),z);k.B(0,0,0,.24,.14,.24,'#989384',ARCH.naturalStone);k.L([0,1.94,0],[.40,2.18,0],.045,.045,'#767364',ARCH.iron);for(let a of [-1,1])for(let b of [-1,1]){k.L([.4+a*.115,1.79,b*.115],[.4+a*.115,2.10,b*.115],.018,.018,'#5e6359',ARCH.iron)}k.B(.4,2.25,0,.055,.05,.055,'#b09866',ARCH.iron);artisanStats.props++}
function questNotice(s){
 const x=s.x+.30,z=s.z-.26,y=terrain(x,z),face=z+.061;
 for(const d of [-.28,.28])archCub(ARCH.oakY,x+d,y,z,.075,1.29,.084,'#756652');
 for(let i=0;i<4;i++)archCub(ARCH.oakX,x,y+.81+i*.12,z,.73,.116,.093,i%2?'#88745d':'#907b61');
 archCub(ARCH.oakX,x,y+1.29,z,.80,.055,.16,'#766651');
 const ink='#596461',paper='#d7c59e';
 archCub(ARCH.inlay,x-.054,y+.866,face,.37,.36,.012,paper);
 archCub(ARCH.inlay,x+.17,y+.936,face,.12,.215,.012,'#abbdab');
 for(let i=0;i<4;i++)archCub(ARCH.inlay,x-.072,y+.946+i*.031,face+.012,i%2?.17:.22,.009,.005,ink);
 for(let xx of [-.19,.086,.17])archCub(ARCH.inlay,x+xx,y+(xx===.17?1.13:1.20),face+.017,.018,.018,.009,'#74674f');
 arch(ARCH.inlay,()=>roundMesh(x+.035,y+.912,face+.020,.026,.026,.009,s.personal?'#6b8591':'#9b5546',9,4));
 for(let side of [-1,1]){archBeam(ARCH.timber,[x+side*.39,y+1.31,z-.12],[x+side*.39,y+1.42,z+.05],.075,.075,'#8f7353');archCub(ARCH.iron,x+side*.34,y+1.18,face+.015,.035,.035,.018,'#666759')}archCub(ARCH.timber,x,y+1.42,z,.86,.06,.21,'#967954');if(s.type==='brick')for(let i=0;i<3;i++)archCub(ARCH.inlay,x-.22+i*.22,y+1.35,z,.18,.10,.12,['#a74d3b','#4e8090','#c7a651'][i])
}
// Quest notices placed after the enlarged layout.


const accessGates=[['market',0,-10,0],['greywatch',-11,-20,0],['frostpine',0,-20,0],['mossfen',0,18,0],['briarwood',-19,-1.5,Math.PI/2],['eastmere',11.4,-1.5,Math.PI/2],['barleyfield',7.0,11.4,0],['brickwright',-11.4,8.35,0]];
function gatePoint(g,a,b){a*=worldScale;b*=worldScale;return [g[1]+a*Math.cos(g[3])-b*Math.sin(g[3]),g[2]+a*Math.sin(g[3])+b*Math.cos(g[3])]}
for(let g of accessGates){for(let s of [-1,1]){let [x,z]=gatePoint(g,s*1.16,0),y=terrain(x,z);cub(x,y,z,.31,.23,.31,'#9b9988');tapered(x,y+.22,z,.23,.23,.19,.19,1.22,'#74563a');tapered(x,y+1.44,z,.32,.32,.03,.03,.19,'#97744b')}}
function renderGates(){for(let g of accessGates){if(regionUnlocked(g[0])||Math.hypot(pos.x-g[1],pos.z-g[2])>30)continue;for(let hh of [.46,1.02]){let a=gatePoint(g,-1.02,0),b=gatePoint(g,1.02,0);beam([a[0],terrain(...a)+hh,a[1]],[b[0],terrain(...b)+hh,b[1]],.13,.14,'#745633')}for(let s of [-1,1]){let a=gatePoint(g,s*.96,0),b=gatePoint(g,-s*.96,0);beam([a[0],terrain(...a)+.43,a[1]],[b[0],terrain(...b)+1.03,b[1]],.085,.095,'#947044')}let [x,z]=gatePoint(g,0,0),y=terrain(x,z);cub(x,y+.7,z,.24,.19,.24,'#514f45',g[3]);}}
function pine(x,z,s){if(overlaps(x,z,.65))return;let y=terrain(x,z);shadow(x,z,.85*s,.65*s);let natureStart=verts.length;tapered(x,y,z,.22*s,.23*s,.13*s,.14*s,3.8*s,'#775b40');const palette=['#35563a','#416643','#52784b','#638651'];
for(let tier=0;tier<4;tier++)for(let j=0;j<9;j++){
  // Preserve the landscape seed while varying the pitch and reach of individual boughs.
  const reach=rand(),lift=rand(),tone=rand(),ang=(j/9+tier*.075)*Math.PI*2+x*.37,
    r=(1.05-tier*.19)*s*(.85+.28*reach),base=y+(.88+tier*.66)*s;
  const at=(angle,rad,height)=>[x+Math.cos(angle)*rad,base+height*s,z+Math.sin(angle)*rad];
  const tip=at(ang,r,-.17+lift*.15),left=at(ang-.46,r*.75,.08),right=at(ang+.46,r*.76,.10),
    ridge=at(ang,r*.60,.40),top=at(ang,.045*s,1.28);
  tri(tip,ridge,left,palette[tier],.90+tone*.1);tri(tip,right,ridge,palette[tier]);
  tri(left,ridge,top,palette[tier],.94);tri(ridge,right,top,palette[tier]);
}recordNature('pine',natureStart,x,y,z,s,s,s);circCollider(x,z,.24*s);mapObjects.push({x,z,r:.45*s,c:'#385630'})}
let visualSeed=seed;seed=88014;
for(let i=0;i<32;i++){let x=-3+rand()*12,z=-22-rand()*12;if(!path(x,z))pine(x,z,.82+rand()*.48)}
for(let i=0;i<38;i++){let z=-16+rand()*33,side=rand()>.5?1:-1,x=riverCenter(z)+side*(3.25+rand()*.35);if(Math.abs(z+1.5)<2.1||overlaps(x,z,.2))continue;let y=terrain(x,z);for(let j=0;j<4;j++){let a=x+(rand()-.5)*.24,b=z+(rand()-.5)*.25,hh=.19+rand()*.28;beam([a,y,b],[a+(rand()-.5)*.15,y+hh,b+(rand()-.5)*.15],.027,.023,'#84904d')}}
seed=visualSeed;


function legacyMerchantBuilding(m){
 let x=m.x,z=m.z,y=terrain(x,z),dx=m.id==='barleyfield'?1.05:1.55,dz=m.id==='brickwright'?0:.15,bx=x+dx,bz=z+dz;
 if(gateFor(bx,bz)!==m.id||overlaps(bx,bz,.65)){bx=x-1.25;bz=z+.1}if(gateFor(bx,bz)!==m.id||overlaps(bx,bz,.58)){bx=x;bz=z+1.25}
 let by=terrain(bx,bz),wood='#74563b',col=m.c,canBuild=gateFor(bx,bz)===m.id&&!overlaps(bx,bz,.55)&&Math.hypot(bx-x,bz-z)>.85;
 if(canBuild){let wide=m.id==='greywatch'?1.35:1.12,depth=.70;archCub(ARCH.stone,bx,by,bz,wide,.19,depth,'#97937d');archCub(ARCH.timber,bx,by+.19,bz,wide,.55,depth,wood);
 for(let a of [-1,1])for(let b of [-1,1])archCub(ARCH.timber,bx+a*(wide*.44),by+.72,bz+b*.33,.095,1.04,.095,wood);
 for(let j=0;j<5;j++){let xx=bx-wide*.62+j*wide*.25;quad([xx,by+1.82,bz-.49],[xx+wide*.25,by+1.82,bz-.49],[xx+wide*.25,by+1.60,bz+.54],[xx,by+1.60,bz+.54],j%2?'#bca47a':col);quad([xx,by+1.60,bz+.54],[xx+wide*.25,by+1.60,bz+.54],[xx+wide*.25,by+1.46,bz+.54],[xx,by+1.46,bz+.54],j%2?'#bca47a':col)}
 for(let i=0;i<3;i++){let px=bx-.34+i*.34;if(m.id==='barleyfield'||m.id==='briarwood'){gem(px,by+.81,bz,.13,.14,.12,col,6);cub(px,by+.73,bz,.22,.11,.21,'#ad8c59')}else if(m.id==='greywatch'||m.id==='frostpine'){beam([px,by+.72,bz],[px+.12,by+1.09,bz],.06,.06,'#adaca1');gem(px+.12,by+1.10,bz,.075,.09,.07,col,5)}else{cub(px,by+.73,bz,.25,.19,.25,i===1?col:'#a38b60')}}
 boxCollider(bx,bz,wide,depth);mapObjects.push({x:bx,z:bz,w:wide,d:depth,c:col});
 }
 let sx=x-.35,sz=z-.42,sy=terrain(sx,sz);cub(sx,sy,sz,.10,1.15,.10,wood);cub(sx,sy+1.05,sz,.57,.30,.10,wood);cub(sx,sy+1.10,sz+.06,.44,.20,.035,col);cub(sx,sy+1.14,sz+.088,.25,.035,.02,'#e1c88d');
}
function merchantBuilding(m){let start=verts.length,n=mapObjects.length;legacyMerchantBuilding(m);let a=mapObjects[n];if(!a)return;let old=seed;artisanDiscard(start);try{let i=MERCHANTS.indexOf(m);artisanStall(a.x,terrain(a.x,a.z),a.z,a.w,a.d,m.c,m.id,i);artisanStats.merchants++;let k=artisanKit(m.x-.35,terrain(m.x-.35,m.z-.42),m.z-.42);k.B(0,0,0,.085,1.15,.085,'#785b40');k.B(0,1.04,0,.57,.26,.08,'#8a6c4a');k.B(0,1.085,.046,.47,.16,.012,m.c,ARCH.inlay);artisanLettering(k,artisanTradeSigns[m.id]||'GOODS',0,1.105,.067,.41,.105,'#efddb1')}finally{seed=old}}
// Merchant stalls generated after expansion.
// Distinct regional monuments: maritime beacon, mossy standing stones, scholar's observatory and forge.
function regionMonument(x,z,type){if(overlaps(x,z,.85))return;let y=terrain(x,z);if(type==='beacon'){tapered(x,y,z,.82,.82,.42,.42,2.6,'#a69b83');cub(x,y+2.55,z,.66,.16,.66,'#715b43');for(let s of [-1,1])for(let t of [-1,1])cub(x+s*.23,y+2.71,z+t*.23,.085,.45,.085,'#65563f');gem(x,y+2.94,z,.17,.23,.17,'#d7b76c',6);tapered(x,y+3.16,z,.76,.76,.06,.06,.43,'#5e6f67')}
else if(type==='stones'){for(let i=0;i<5;i++){let a=i*6.283/5,xx=x+Math.cos(a)*.74,zz=z+Math.sin(a)*.74;tapered(xx,terrain(xx,zz),zz,.35,.29,.26,.23,.75+(i%3)*.17,'#8d9380',a);gem(xx,terrain(xx,zz)+.12,zz,.21,.08,.19,'#617c4d',6)}}else if(type==='crystal'){tapered(x,y,z,.64,.64,.44,.44,.65,'#8a8b81');gem(x,y+1.06,z,.38,.68,.38,'#83a0b0',7);for(let i=0;i<4;i++){let a=i*Math.PI/2;gem(x+Math.cos(a)*.55,y+.43,z+Math.sin(a)*.55,.14,.26,.14,'#9bafb4',5)}}else{cub(x,y,z,1.12,.66,.86,'#8d8776');cub(x,y+.13,z+.44,.66,.38,.06,'#38352b');for(let j=0;j<4;j++)gem(x-.23+j*.15,y+.27,z+.49,.08,.14,.06,j%2?'#d89a50':'#a44f35',5);cub(x+.24,y+.66,z-.16,.48,.90,.48,'#8b8170');cub(x+.24,y+1.56,z-.16,.57,.11,.57,'#625c50')}
 circCollider(x,z,.54);mapObjects.push({x,z,r:.45,c:'#8e8974'})}
regionMonument(22.7,-.9,'beacon');regionMonument(4.5,24.5,'stones');regionMonument(4.4,-28,'crystal');regionMonument(-13.8,-25.1,'forge');


const themedHubs=QUEST_SITES.filter((s,i,all)=>all.findIndex(a=>a.hub===s.hub)===i),hubStructures=[];
function freeFootprint(x,z,w,d,gate){for(let xx of [-w/2-.20,0,w/2+.20])for(let zz of [-d/2-.20,0,d/2+.20]){let a=x+xx,b=z+zz;if(gateFor(a,b)!==gate||Math.abs(a)>WORLD_PLAY_EDGE-1||Math.abs(b)>WORLD_PLAY_EDGE-1||Math.abs(a-riverCenter(b))<riverWidth+.45||overlaps(a,b,gate==='alderwick'?.60:.40)||path(a,b))return false}if(themedHubs.some(s=>(!s.townNew||s.townPlaced)&&Math.abs(s.x-x)<w/2+1.05&&Math.abs(s.z-z)<d/2+1.05)||MERCHANTS.some(m=>Math.abs(m.x-x)<w/2+.7&&Math.abs(m.z-z)<d/2+.7))return false;return true}
function hubPlot(s,w,d){for(let r of [2.8,3.8,5.1,6.7,8.5,11,14])for(let i=0;i<16;i++){let a=i*Math.PI/8,x=s.x+Math.cos(a)*r,z=s.z+Math.sin(a)*r;if(freeFootprint(x,z,w,d,s.gate)&&gateFor(x,z+d/2+.95)===s.gate&&!overlaps(x,z+d/2+.95,.35)&&!themedHubs.some(h=>h.hub!==s.hub&&Math.hypot(h.x-x,h.z-(z+d/2+.95))<2.1))return {x,z,w,d}}return null}
function gable(x,y,z,w,d,rh,col){return arch((hex(col)[0]>hex(col)[1]*1.12&&hex(col)[0]>hex(col)[2]*1.15)?ARCH.clay:ARCH.slate,()=>gableRoof(x,y,z,w,d,rh,col))}

// v52 Living Architecture: deterministic silhouettes and craftsmanship.
// All exterior additions stay in the original shell range, and never move the door.
function buildingIdentity(x,z,type='home'){
 let n=2166136261;for(const c of type+':'+x.toFixed(2)+':'+z.toFixed(2))n=Math.imul(n^c.charCodeAt(0),16777619);
 return (n>>>0);
}
function craftedRoof(x,y,z,w,d,rh,col,style){
 const id=buildingIdentity(x,z),mode=style||['gable','hip','saltbox','gambrel'][id%4],half=w/2+.13,deep=d/2+.16,shift=mode==='saltbox'?half*.28:0,peak=x+shift;
 const top=(u,v)=>{let ridge=mode==='hip'?Math.min(1,(1-Math.abs(v))*3.2):1;
 let shape=mode==='gambrel'?1-.56*u-.44*u*u:1-u;
 return y+rh*Math.max(0,Math.min(shape,ridge));};
 const mat=hex(col)[0]>hex(col)[2]*1.18?ARCH.clay:ARCH.slate;
 const p=(side,u,v,off=0)=>[peak+side*(half-side*shift)*u,top(u,v)+off,z+deep*v];
 for(let side of [-1,1]){
  const rows=mode==='gambrel'?10:8,cols=Math.max(5,Math.ceil(d/.33));
  for(let i=0;i<rows;i++)for(let j=0;j<cols;j++){
   let u=i/rows,U=(i+1)/rows,v=-1+2*j/cols,V=-1+2*(j+1)/cols,shade=.92+.10*(.5+.5*Math.sin(i*17+j*31+id%103));
   let a=p(side,u,v,.018),b=p(side,u,V,.018),c=p(side,U,V,.035),e=p(side,U,v,.035);
   if(side===1){archQuad(mat,a,b,c,e,col,shade,false);archQuad(mat,e,c,p(side,U,V,-.025),p(side,U,v,-.025),col,.76,false)}else{archQuad(mat,e,c,b,a,col,shade,false);archQuad(mat,p(side,U,v,-.025),p(side,U,V,-.025),c,e,col,.76,false)}
  }
  for(let v of [-1,1])for(let i=0;i<8;i++){let u=i/8,U=(i+1)/8,a=p(side,u,v),b=p(side,U,v);if(Math.max(a[1],b[1])>y+.001)archQuad(ARCH.plaster,[a[0],y,a[2]],a,b,[b[0],y,b[2]],'#b4a58c',1,false);archBeam(ARCH.timber,a,b,.073,.08,'#674d37')}
  const a=p(side,1,-1),b=p(side,1,1);archBeam(ARCH.timber,a,b,.11,.14,'#5e4936');
  // Fascia, gutters and evenly spaced rafter tails.
  archBeam(ARCH.iron,[a[0],y-.09,a[2]],[b[0],y-.09,b[2]],.047,.048,'#77746b');
  for(let j=0;j<Math.ceil(d/.45);j++){let zz=z-d/2+.20+j*.45;archCub(ARCH.timber,x+side*(w*.5-.025),y-.13,zz,.28,.14,.08,'#72543c')}
 }
 let prev=p(1,0,-1,.048);for(let i=1;i<=12;i++){let next=p(1,0,-1+i/6,.048);archBeam(mat,prev,next,.12,.10,col);prev=next}
}
function livingFacade(x,y,z,w,d,hh,accent,type){
 const id=buildingIdentity(x,z,type),f=z+d/2,back=z-d/2,old=seed,wood='#624b36';
 try{
 const formal=['library','museum','detective','guild','shrine'].includes(type),industrial=['forge','workshop','brick','salvage','laboratory'].includes(type),garden=['herbal','glasshouse','infirmary','aviary'].includes(type),trade=['inn','kitchen','clothier','post','market','music','musicroom'].includes(type);
 // Irregular foundation blocks and side/rear windows, not just a decorated front.
 for(let side of [-1,1]){
  let xx=x+side*(w/2+.035);
  for(let j=0;j<Math.ceil(d/.34);j++){let zz=z-d/2+.16+j*.34;if(zz>z+d/2-.07)break;archCub(ARCH.stone,xx,y+.025,zz,.09,.13+.06*Math.sin(j+id%7)**2,.29,['#8d8a79','#a69a82','#777b6d'][j%3])}
  for(let j=0;j<(d>3?2:1);j++){
   let zz=z+(j-(d>3?.5:0))*d*.38,ww=Math.min(.57,d*.28),h=formal?.85:.54,base=y+hh*.39;
   archCub(ARCH.stone,xx,base-.06,zz,.13,.09,ww+.20,'#a69b83');
   archCub(ARCH.timber,xx,base,zz,.105,h+.10,ww+.10,'#614a36');
   archCub(ARCH.glass,xx+side*.065,base+.05,zz,.027,h,ww,'#9bafa9');
   archCub(ARCH.timber,xx+side*.085,base+.04,zz,.027,h,.045,'#725339');
   archCub(ARCH.timber,xx+side*.085,base+h*.55,zz,.027,.045,ww,'#725339');
  }
 }
 // Trade-specific silhouette changes sit above the walkable plot, not in the doorway.
 if(formal){
  for(let side of [-1,1]){
   let xx=x+side*w*.32;archCub(ARCH.stone,xx,y+.23,f+.09,.15,hh-.30,.15,'#c0b49a');archCub(ARCH.stone,xx,y+hh-.10,f+.12,.26,.12,.23,'#d0c0a3');
  }
  archCub(ARCH.stone,x,y+hh-.13,f+.10,w*.78,.15,.19,'#9e927e');
 }else if(industrial){
  let xx=x+(id%2?1:-1)*w*.36,zz=z-d*.28;
  archCub(ARCH.stone,xx,y+hh*.72,zz,.34,1.35,.34,'#827c71');
  archCub(ARCH.stone,xx,y+hh*.72+1.35,zz,.46,.12,.44,'#61594d');
  for(let j=0;j<4;j++)archCub(ARCH.iron,xx,y+hh*.72+.22+j*.25,zz+.18,.29,.035,.025,'#534d46');
  chimneys.push({x:xx,y:y+hh*.72+1.47,z:zz});
 }else if(garden){
  for(let j=0;j<5;j++){let xx=x+(j-2)*w*.14;archCub(ARCH.timber,xx,y+.55,f+.14,w*.125,.14,.19,'#927451');for(let k=0;k<3;k++){let a=k*2.39+j;archBeam(ARCH.leaf,[xx,y+.69,f+.15],[xx+.07*Math.cos(a),y+.93+.04*k,f+.15+.06*Math.sin(a)],.023,.024,'#6c8c4d');arch(ARCH.petal,()=>roundMesh(xx+.07*Math.cos(a),y+.94+.04*k,f+.15+.06*Math.sin(a),.045,.04,.045,['#d6bd67','#ad879b','#d8d2b2'][(j+k)%3],6,3))}}
 }else if(trade){
  let ww=w*.84,top=y+hh*.86;for(let j=0;j<8;j++){let a=x-ww/2+j*ww/8,b=a+ww/8;archQuad(ARCH.inlay,[a,top,f+.06],[b,top,f+.06],[b,top-.24,f+.40],[a,top-.24,f+.40],j%2?accent:'#c9b99b',1,false);archQuad(ARCH.inlay,[a,top-.24,f+.40],[b,top-.24,f+.40],[b,top-.34,f+.40],[a,top-.34,f+.40],j%2?accent:'#c9b99b',1,false)}
  for(let side of [-1,1])archBeam(ARCH.timber,[x+side*ww/2,top-.24,f+.40],[x+side*ww/2,top-.54,f+.06],.06,.06,wood);
 }else{
  // Individual half-timber pattern: diagonal bracing, sill, flower box or shutters.
  for(let side of [-1,1]){let xx=x+side*w*.31;archBeam(ARCH.timber,[xx-side*w*.12,y+.28,f+.11],[xx+side*w*.12,y+hh*.79,f+.11],.075,.075,wood);archCub(ARCH.timber,xx,y+.83,f+.13,.45,.12,.22,'#8a6a4b')}
 }
 // v67: facade shutters, metal hinge straps and carved verge details anchored to the existing shell.
 if(window.irlArt67){let g=gateFor(x,z),pal=window.irlArt67.profile(g);for(let side of [-1,1]){let xx=x+side*w*.32,yy=y+hh*.44;let sx=x+side*w*.47;if(!formal&&!industrial){archCub(ARCH.timber,sx,yy,f+.055,.16,.48,.06,accent);for(let j=0;j<3;j++)archCub(ARCH.iron,sx,yy+.08+j*.14,f+.096,.13,.025,.02,'#57554b')}if(g==='frostpine'||g==='greywatch'||g==='crown'){archCub(ARCH.stone,xx,y+.10,f+.055,.21,.25,.13,pal.ground);archCub(ARCH.stone,xx,y+hh-.25,f+.055,.24,.10,.14,'#b8b2a1')}else if(g==='tide'||g==='eastmere'){archBeam(ARCH.timber,[xx,y+.14,f+.07],[xx,y+.44,f+.07],.075,.07,'#92775a')}else if(g==='amber'||g==='verdant'||g==='briarwood'){for(let j=0;j<4;j++)archBeam(ARCH.leaf,[sx,y+.16+j*.07,f+.09],[sx-side*.09,y+.20+j*.07,f+.10],.018,.021,pal.plants[j%4])}}}
 // Side drainage, weathering and tiny moss patches with deterministic placement.
 for(let j=0;j<8;j++){let xx=x+(Math.sin(j*12.98+id%47)*.44)*w,zz=back-.066;archCub(ARCH.leaf,xx,y+.03+j%3*.045,zz,.11+.045*(j%3),.045,.025,['#64714b','#7b8058','#8e8d68'][j%3])}
 let side=id%2?1:-1,xx=x+side*(w/2+.07);archBeam(ARCH.iron,[xx,y+.17,back],[xx,y+hh-.08,back],.044,.045,'#77736a');
 }finally{seed=old}
}
function livingRoomDetails(r,x,y,z,w,d,put){
 const id=buildingIdentity(x,z,r.type),type=r.type,formal=['library','tower','museum','detective','observatory','maproom','arcane'].includes(type),industry=['forge','workshop','brick','salvage','laboratory'].includes(type),garden=['herbal','glasshouse','infirmary'].includes(type);
 const wood='#70543b',floor=industry?'#a29a85':formal?'#a79775':garden?'#879579':'#b09a76';
 // Perimeter inlay and window recesses, keeping the cutaway view and walking lane clear.
 for(let side of [-1,1]){
  put(side*(w*.5-.16),0,.07,.012,d*.88,floor,.026);
  let u=side*(w*.5-.075),v=d*.18;
  arch(ARCH.timber,()=>put(u,v,.07,.53,.46,wood,.62));
  arch(ARCH.glass,()=>put(u-side*.045,v,.025,.42,.35,'#c7c3a0',.68));
  put(u-side*.055,v,.03,.43,.033,wood,.68);
  put(u-side*.06,v,.04,.035,.36,wood,.88);
 }
 for(let side of [-1,1])put(0,side*(d*.5-.16),w*.88,.013,.055,floor,.027);
 let v=-d*.5+.075;
 if(formal){for(let j=0;j<3;j++){let u=(j-1)*Math.min(.43,w*.18);put(u,v,.30,.34,.045,'#715e48',.76);put(u,v+.03,.25,.29,.02,['#a9b5b0','#d3c4a4','#b09b85'][(j+id%3)%3],.785)}}
 else if(industry){for(let j=0;j<5;j++){let u=(j-2)*Math.min(.19,w*.11);archBeam(ARCH.iron,[x+u,y+.73,z+v+.04],[x+u+.08,y+1.12,z+v+.04],.035,.037,'#a4a49a')}}
 else if(garden){for(let j=0;j<4;j++){let u=(j-1.5)*Math.min(.23,w*.12);put(u,v,.12,.28,.055,'#79845a',.82);for(let k=0;k<3;k++)archBeam(ARCH.leaf,[x+u,y+.84,z+v+.05],[x+u+(k-1)*.07,y+1.09,z+v+.05],.022,.025,'#87975d')}}
 else {put(0,v,Math.min(w*.42,.83),.39,.055,r.accent||'#917a59',.74);for(let j=0;j<5;j++)put((j-2)*Math.min(.12,w*.06),v+.035,.035,.32,.018,'#d1b68a',.77)}
 // Additional unobstructed floor motif, distinctive between buildings.
 if(w>2.3&&d>1.9)for(let j=0;j<5;j++){let u=(j-2)*w*.065;put(u,0,.045,.009,d*.30,j%2?'#c3ab7b':floor,.052)}
}

function gableRoof(x,y,z,w,d,rh,col){craftedRoof(x,y,z,w,d,rh,col)}
function pane(x,y,z,w,h,col){
 archCub(ARCH.stone,x,y,z,w+.14,h+.15,.085,'#a69b83');
 archCub(ARCH.timber,x,y+.035,z+.052,w+.045,h+.065,.065,'#514333');
 archCub(ARCH.glass,x,y+.075,z+.093,w-.045,h-.025,.022,col);
 for(let a of [-1,1]){archBeam(ARCH.timber,[x+a*(w*.5-.018),y+.065,z+.124],[x+a*(w*.5-.018),y+h+.045,z+.124],.033,.035,'#725339');archCub(ARCH.timber,x+a*(w*.5+.075),y+.025,z+.075,.055,h+.07,.11,'#725339')}
 archBeam(ARCH.timber,[x,y+.075,z+.13],[x,y+h+.042,z+.13],.033,.033,'#725339');
 archBeam(ARCH.timber,[x-w*.5,y+h*.54,z+.13],[x+w*.5,y+h*.54,z+.13],.033,.033,'#725339');
 for(let i=0;i<2;i++)for(let j=0;j<2;j++){let cx=x+(i-.5)*w*.47,cy=y+.075+(j+.5)*h*.47;archBeam(ARCH.iron,[cx-w*.105,cy,z+.116],[cx+w*.105,cy+h*.20,z+.116],.012,.011,'#99836a');archBeam(ARCH.iron,[cx-w*.105,cy+h*.20,z+.116],[cx+w*.105,cy,z+.116],.012,.011,'#99836a')}
 archCub(ARCH.stone,x,y-.025,z+.07,w+.22,.065,.22,'#b4a58c');
 archCub(ARCH.stone,x,y+h+.09,z+.045,w+.22,.075,.19,'#9b886c');
}
function dome(x,y,z,r,h,col){for(let j=0;j<5;j++)for(let i=0;i<12;i++){let a=j*Math.PI/10,b=(j+1)*Math.PI/10,u=i*6.283/12,v=(i+1)*6.283/12,p=(q,t)=>[x+r*Math.cos(q)*Math.cos(t),y+h*Math.sin(q),z+r*Math.cos(q)*Math.sin(t)];quad(p(a,u),p(a,v),p(b,v),p(b,u),col)}}

// Taller, individually recognizable architecture within the existing walkable footprint.
function upperStorey(x,y,z,w,d,height,accent,style){
 const oldSeed=seed;
 try{
 let front=z+d/2+.065,back=z-d/2-.055,wood='#594433';
 archCub(ARCH.stone,x,y,z,w+.14,.12,d+.12,'#928674');
 archCub(style==='masonry'?ARCH.stone:ARCH.plaster,x,y+.10,z,w,height-.10,d,style==='masonry'?'#aba696':'#bcb09a');
 for(let side of [-1,1]){
  let xx=x+side*(w*.5-.045),sx=x+side*(w*.5+.03);
  for(let zz of [front,back]){archBeam(ARCH.timber,[xx,y+.10,zz],[xx,y+height-.02,zz],.10,.10,wood);archBeam(ARCH.timber,[x,y+.12,zz],[xx,y+height-.05,zz],.065,.070,wood)}
  archBeam(ARCH.timber,[sx,y+.12,z-d*.48],[sx,y+.12,z+d*.48],.10,.10,wood);
  archBeam(ARCH.timber,[sx,y+height-.08,z-d*.48],[sx,y+height-.08,z+d*.48],.085,.095,wood);
  for(let j=0;j<3;j++){let zz=z-d*.42+j*d*.42;archBeam(ARCH.timber,[sx,y+.12,zz],[sx,y+height-.08,zz],.075,.075,wood)}
 }
 archCub(ARCH.timber,x,y+height-.11,front,w+.09,.12,.12,wood);
 archCub(ARCH.timber,x,y+.12,front,w+.09,.10,.12,wood);
 let count=w>3.1?3:2,ww=Math.min(.52,w/(count*2.7)),hh=Math.min(.53,height-.29);
 for(let j=0;j<count;j++){let xx=x+(j-(count-1)/2)*w/(count+0.4);pane(xx,y+.18,front,ww,hh,style==='masonry'?'#94b4bd':'#d7c49b');if(style==='inn'){for(let side of [-1,1])archCub(ARCH.timber,xx+side*(ww*.5+.10),y+.20,front+.10,.12,hh,.06,accent)}}
 }finally{seed=oldSeed}
}
function archedEntrance(x,y,z,w,h,color){
 let radius=w*.5,cy=y+h-radius,front=z+.02,stone='#a69a85';
 archCub(ARCH.timber,x,y,z,w,h-radius,.065,color);
 for(let i=0;i<12;i++){let a=i*Math.PI/12,b=(i+1)*Math.PI/12;archTri(ARCH.timber,[x,cy,front],[x+Math.cos(a)*radius,cy+Math.sin(a)*radius,front],[x+Math.cos(b)*radius,cy+Math.sin(b)*radius,front],color);
 let ri=radius+.02,ro=radius+.13;archQuad(ARCH.stone,[x+Math.cos(a)*ri,cy+Math.sin(a)*ri,front+.055],[x+Math.cos(a)*ro,cy+Math.sin(a)*ro,front+.055],[x+Math.cos(b)*ro,cy+Math.sin(b)*ro,front+.055],[x+Math.cos(b)*ri,cy+Math.sin(b)*ri,front+.055],i===5||i===6?'#c2b39a':stone)}
 for(let side of [-1,1])archCub(ARCH.stone,x+side*(radius+.075),y,front,.12,h-radius,.13,stone);
 for(let j=0;j<5;j++){let xx=x+(j-2)*w*.17;archBeam(ARCH.timber,[xx,y+.03,front+.035],[xx,cy+Math.sqrt(Math.max(0,radius*radius-(xx-x)**2))-.03,front+.035],.015,.018,'#594333')}
 for(let dy of [.27,.86])archCub(ARCH.iron,x,y+dy,front+.065,w*.76,.045,.02,'#3f403b');
 archCub(ARCH.iron,x+w*.29,y+.66,front+.08,.055,.07,.035,'#c2a16b')
}
function architecturalTrim(x,y,z,w,d,hh,accent,type){
 // Add only shallow façade elements; footprints, door positions and collision remain untouched.
 const oldSeed=seed,f=z+d/2+.082,back=z-d/2-.055;
 try{
  archCub(ARCH.stone,x,y-.008,z,w+.12,.24,d+.12,'#8e8b7e');
  for(let side of [-1,1]){
   let xx=x+side*(w/2-.055);for(let zz of [f,back]){archBeam(ARCH.timber,[xx,y+.24,zz],[xx,y+hh-.06,zz],.095,.095,'#5e4936');archBeam(ARCH.timber,[x+side*.12,y+hh-.12,zz],[xx,y+hh-.53,zz],.070,.070,'#76583c')}
   let sx=x+side*(w/2+.032);archBeam(ARCH.timber,[sx,y+hh-.18,z-d/2],[sx,y+hh-.18,z+d/2],.085,.095,'#725339');
   archBeam(ARCH.timber,[sx,y+.25,z-d/2],[sx,y+.25,z+d/2],.08,.08,'#725339');
   for(let j=0;j<3;j++){let zz=z-d/2+.10+j*(d-.20)/2;archBeam(ARCH.timber,[sx,y+.25,zz],[sx,y+hh-.18,zz],.075,.075,'#806145')}
   archBeam(ARCH.timber,[sx,y+.30,z-d*.40],[sx,y+hh*.72,z+d*.38],.065,.065,'#83654a');
  }
  // Oak door, stone surround, hinges and handle. The doorway remains at its original centre.
  let dw=type==='cottage'?Math.min(.75,w*.26):Math.min(.57,w*.30),dh=type==='cottage'?1.59:1.36;
  archCub(ARCH.timber,x,y+.04,f+.045,dw,dh,.055,'#684d35');
  for(let j=0;j<4;j++){let xx=x-dw*.375+j*dw*.25;archCub(ARCH.timber,xx,y+.065,f+.082,dw*.228,dh-.045,.021,j%2?'#846043':'#775438')}
  for(let dy of [.24,.96]){archCub(ARCH.iron,x-dw*.10,y+dy,f+.105,dw*.72,.055,.022,'#4d4b44')}
  for(let side of [-1,1]){archCub(ARCH.stone,x+side*(dw*.5+.075),y+.02,f+.04,.115,dh+.03,.12,'#a99d87');archCub(ARCH.stone,x+side*(dw*.5+.075),y+dh-.03,f+.053,.145,.12,.15,'#bbb098')}
  archCub(ARCH.stone,x,y+dh+.035,f+.043,dw+.27,.14,.15,'#b2a58d');
  archCub(ARCH.iron,x+dw*.34,y+.70,f+.12,.045,.085,.025,'#b8a26e');
  if(['library','museum','detective','shrine'].includes(type))archedEntrance(x,y+.045,f+.15,Math.min(.62,w*.33),1.48,'#70513a');
  // Rear window, stone quoins and shallow rain flashing.
  if(w>1.5&&d>1.4){let bw=Math.min(.42,w*.22),bh=.48;archCub(ARCH.timber,x,y+hh*.44,back-.032,bw+.10,bh+.10,.055,'#644e36');archCub(ARCH.glass,x,y+hh*.44+.045,back-.067,bw,bh,.022,'#80969a');archBeam(ARCH.timber,[x,y+hh*.44,back-.09],[x,y+hh*.44+bh,back-.09],.035,.035,'#70563e')}
  for(let side of [-1,1])for(let j=0;j<3;j++)archCub(ARCH.stone,x+side*(w/2-.065),y+.27+j*.29,back,.14,.15,.095,'#a69b86');
  if(['library','post','maproom','laboratory'].includes(type)){let sy=y+hh-.32;archCub(ARCH.timber,x,sy,f+.13,Math.min(w*.55,.95),.22,.065,'#5d4630');archCub(ARCH.iron,x,sy+.028,f+.172,Math.min(w*.48,.82),.165,.021,accent);for(let side of [-1,1])archCub(ARCH.iron,x+side*Math.min(w*.23,.39),sy+.055,f+.19,.027,.085,.023,'#c4ac75')}
  livingFacade(x,y,z,w,d,hh,accent,type);
 }finally{seed=oldSeed}
}
function regionalFacade(s,x,y,z,w,d,front){let q=s.hub,fx=front+.11;
function sign(col){cub(x,y+1.94,fx,w*.57,.23,.06,col)}
function post(xx,yy,zz,cc){beam([xx,yy,zz],[xx,yy+1.15,zz],.065,.065,'#78634b');gem(xx,yy+1.20,zz,.12,.19,.12,cc,7)}
if(q==='mill'){sign('#ad8755');for(let i=0;i<3;i++){let xx=x-w*.37+i*.22;roundMesh(xx,y+.25,fx,.13,.23,.12,'#b8a47c',8,5);beam([xx,y+.43,fx],[xx,y+.49,fx],.07,.06,'#8e764e')}for(let j=0;j<4;j++)beam([x+.48,y+1.25,fx],[x+.48+Math.cos(j*Math.PI/2)*.37,y+1.25+Math.sin(j*Math.PI/2)*.37,fx],.08,.04,'#ba9b69')}
else if(q==='woodcarve'||q==='amberrest'){for(let i=0;i<3;i++)beam([x-w*.43+i*.18,y+.27,fx],[x-w*.43+i*.18,y+.27,fx+.38],.16,.16,'#8d6a41');cub(x+w*.29,y+.86,fx,.48,.06,.22,'#ac875b');for(let i=0;i<3;i++)tapered(x+w*.14+i*.15,y+.92,fx,.065,.09,.04,.05,.22,'#b1aa94')}
else if(q==='wildtrail'||q==='camp'){for(let side of [-1,1])post(x+side*w*.43,y,fx,side===1?'#e4ad55':'#a7c3a0');cub(x,y+.10,fx,.55,.12,.27,'#91714d');for(let j=0;j<3;j++)cub(x-.2+j*.2,y+.24,fx,.12,.11,.14,'#bea47a')}
else if(q==='pottery'){cub(x,y+.83,fx,w*.84,.07,.28,'#a17a50');for(let i=0;i<5;i++){let xx=x+(i-2)*w*.15;roundMesh(xx,y+1.04,fx+.03,.12,.15+(i%2)*.07,.12,['#be845e','#77958e','#c7b593'][i%3],10,5);tapered(xx,y+1.16+(i%2)*.07,fx+.03,.13,.13,.15,.15,.06,'#9b7958')}}
else if(s.type!=='dock'&&(q==='fish'||q==='tideport')){for(let i=0;i<3;i++){let xx=x-w*.34+i*w*.34;beam([xx,y+.25,fx],[xx,y+.25,fx+.38],.12,.12,'#896849')}for(let j=0;j<5;j++){let xx=x+(j-2)*.14;beam([xx,y+1.4,fx],[xx,y+1.7,fx],.04,.04,'#bda786')}let a=x+w*.31;for(let i=0;i<8;i++){let u=i*Math.PI/4,v=(i+1)*Math.PI/4;beam([a+.25*Math.cos(u),y+1.2+.25*Math.sin(u),fx],[a+.25*Math.cos(v),y+1.2+.25*Math.sin(v),fx],.045,.045,'#a28b66')}}
else if(q==='herb'||q==='verdantgarden'){for(let i=0;i<4;i++){let xx=x-w*.36+i*w*.24;roundMesh(xx,y+.19,fx,.13,.19,.13,'#a18356',8,4);for(let j=0;j<3;j++){let a=j*2.094;beam([xx,y+.32,fx],[xx+.12*Math.cos(a),y+.63,fx+.12*Math.sin(a)],.027,.027,'#77965d');gem(xx+.12*Math.cos(a),y+.63,fx+.12*Math.sin(a),.09,.12,.07,'#91ac70',6)}}}
else if(q==='clock'){let cy=y+1.58;for(let i=0;i<12;i++){let a=i*Math.PI/6,b=(i+1)*Math.PI/6;beam([x+.32*Math.cos(a),cy+.32*Math.sin(a),fx],[x+.32*Math.cos(b),cy+.32*Math.sin(b),fx],.075,.045,'#b3a171');beam([x+.28*Math.cos(a),cy+.28*Math.sin(a),fx],[x+.39*Math.cos(a),cy+.39*Math.sin(a),fx],.06,.04,'#b0a182')}beam([x,cy,fx],[x+.17,cy+.19,fx],.055,.03,'#e1c785')}
else if(q==='observatory2'||q==='crownlab'){for(let i=0;i<3;i++){let xx=x-w*.32+i*w*.32;gem(xx,y+.86,fx,.13,.36,.15,['#94b7cc','#aca0c6','#83b4b1'][i],6)}let xx=x+w*.34;beam([xx,y+1.25,fx],[xx+.25,y+1.75,fx-.38],.14,.14,'#c0a376');gem(xx+.25,y+1.75,fx-.38,.14,.12,.12,'#90b2c3',8)}
else if(q==='champion'){for(let side of [-1,1]){let xx=x+side*w*.41;beam([xx,y+.3,fx],[xx,y+2.55,fx],.07,.07,'#826444');quad([xx,y+2.36,fx],[xx+side*.36,y+2.36,fx],[xx+side*.36,y+1.75,fx],[xx,y+1.63,fx],'#6d8584');gem(xx+side*.18,y+2.08,fx+.035,.1,.15,.04,'#d4ba85',5)}}
else if(q==='amberart'){for(let side of [-1,1]){let xx=x+side*w*.26;for(let a of [-1,1])beam([xx+a*.16,y+.10,fx+.16],[xx,y+.98,fx],.045,.045,'#8d6b46');cub(xx,y+.70,fx,.34,.40,.06,'#c4b093');cub(xx,y+.75,fx+.04,.25,.29,.02,side===1?'#8f9b82':'#bc906b');gem(xx,y+.91,fx+.07,.08,.08,.02,'#ded1aa',5)}}
}

function hubBuilding(s){if(s.type==='brick')return;let type=s.type,size=({music:[2.8,2.35],library:[2.6,2.1],tower:[1.65,1.65],keep:[1.7,1.55],arena:[2.1,1.7],glasshouse:[2.1,1.7],observatory:[2.1,1.8],guild:[2.4,1.9],camp:[1.7,1.6]}[type]||[1.9,1.6]),p=(['arena','dock','camp','trail','expedition','ranger','glasshouse','observatory','arcane','tower','keep'].includes(type)?null:hubPlot(s,Math.max(3.35,size[0]*1.35),Math.max(2.85,size[1]*1.35)))||hubPlot(s,...size)||hubPlot(s,1.15,1.05);if(!p)return;let {x,z,w,d}=p,y=terrain(x,z),front=z+d/2+.025,hh=type==='library'?2.7:2.05,start=verts.length;
let [wallCol,roof,accent]=({music:['#c0a99b','#72546f','#c6a575'],library:['#a7a69a','#55717d','#b6ad8e'],tower:['#aaa0a0','#77607d','#c3ab84'],arcane:['#a9a89a','#667b92','#8da4ab'],shrine:['#96998a','#6e7770','#d3c7a2'],infirmary:['#c0bda6','#8b9270','#d2c49c'],kitchen:['#b8a585','#a4673c','#e2bb79'],clothier:['#b5a58b','#896784','#b7a3a2'],forge:['#8e8d80','#665a4d','#d5a362'],workshop:['#b3a181','#8c633f','#aa8251'],trail:['#8c8d70','#64724b','#c4b585'],herbal:['#a4a48b','#77925e','#b9ad78'],arena:['#9b998c','#805e4e','#bda57b'],keep:['#92968e','#686c70','#b1b8ae'],dock:['#a59b82','#4d7882','#c0a574'],expedition:['#9d957d','#68734b','#b89c6e'],market:['#b6a387','#936d46','#d1ab71'],ranger:['#928f74','#517044','#b7aa80'],glasshouse:['#9b9d79','#789b7c','#b3ccac'],observatory:['#a4a69e','#5c748a','#9db6bc'],camp:['#9b987c','#82794e','#c3b487'],guild:['#b5a08a','#967347','#c7aa72']}[type]||['#b0a58a','#7f6a4b','#a9a078']);shadow(x,z,w*.65,d*.62);
if(type==='music'){
archCub(ARCH.plaster,x,y,z,w,2.45,d,wallCol);cub(x,y,z,w+.14,.22,d+.14,'#9b8c81');gable(x,y+2.45,z,w,d,1.14,roof);cub(x,y,front,.76,1.45,.09,'#513d36');
for(let s of [-1,1]){let xx=x+s*w*.31;pane(xx,y+.72,front,.46,.74,'#b1a3b8');cub(x+s*w*.45,y+.22,front+.10,.12,2.2,.15,'#80654b');cub(xx,y+1.79,front,.44,.28,.09,'#98764e');for(let j=0;j<4;j++)cub(xx-.15+j*.10,y+1.83,front+.06,.048,.17,.035,'#d7c09a')}
let az=front+.15;for(let j=0;j<6;j++){let a=j*Math.PI/6,b=(j+1)*Math.PI/6;beam([x+Math.cos(a)*.37,y+2.14+Math.sin(a)*.26,az],[x+Math.cos(b)*.37,y+2.14+Math.sin(b)*.26,az],.065,.065,accent)}
for(let j=0;j<7;j++){let xx=x-.27+j*.09;beam([xx,y+2.12,az],[xx,y+2.14+Math.sqrt(Math.max(0,1-Math.pow((xx-x)/.37,2)))*.24,az],.022,.025,'#dbbd7a')}
cub(x,y+.12,front+.36,.96,.15,.44,'#a78e69');for(let s of [-1,1]){let xx=x+s*w*.48;beam([xx,y+.2,front+.08],[xx,y+1.75,front+.08],.07,.07,'#7e6246');quad([xx,y+1.66,front+.12],[xx+s*.43,y+1.66,front+.12],[xx+s*.43,y+1.21,front+.12],[xx,y+1.21,front+.12],'#875d82')}
}else if(type==='arena'){trainingCourt(x,y,z,w,d)}
else if(type==='glasshouse'){cub(x,y,z,w,.23,d,'#8e8e75');for(let side of [-1,1])for(let i=0;i<4;i++){let xx=x-w/2+i*w/3;beam([xx,y+.22,z+side*d/2],[xx,y+1.55,z+side*d/2],.065,.065,'#765c42')}for(let side of [-1,1]){quad([x-w/2,y+1.55,z+side*d/2],[x+w/2,y+1.55,z+side*d/2],[x+w/2,y+2.10,z],[x-w/2,y+2.10,z],roof);for(let i=0;i<5;i++){let xx=x-w/2+i*w/4;beam([xx,y+1.55,z+side*d/2],[xx,y+2.10,z],.045,.045,'#c7c3a0')}}for(let i=0;i<4;i++){let xx=x-w*.36+i*w*.24;cub(xx,y+.23,z,.24,.25,.26,'#9f7750');gem(xx,y+.64,z,.19,.25,.18,'#65874a',7)}}
else if(['observatory','arcane','tower','keep'].includes(type)){let h=type==='tower'?3.3:2.5;arch(ARCH.stone,()=>tapered(x,y,z,w,d,w*.90,d*.90,h,wallCol));if(type==='keep'){for(let i=0;i<4;i++)cub(x-w*.4+i*w*.27,y+h,z+d*.43,.24,.38,.26,accent)}else if(type==='tower'){gable(x,y+h,z,w,d,.9,roof);for(let j=0;j<2;j++)pane(x,y+.95+j*1.05,front,.36,.48,'#c6b685')}else{arch(ARCH.slate,()=>dome(x,y+h,z,Math.min(w,d)*.58,.95,roof));beam([x,y+h+.95,z],[x,y+h+1.55,z],.07,.07,'#79654b');gem(x,y+h+1.59,z,.13,.17,.13,accent,7);pane(x-w*.26,y+1.15,front,.34,.55,'#8bb2bb')}cub(x,y,front,.58,1.35,.08,'#4c4031')}
else if(['camp','trail','ranger','expedition'].includes(type)){let h=1.75;for(let side of [-1,1])quad([x+side*w/2,y,z-d/2],[x+side*w/2,y,z+d/2],[x,y+h,z+d/2],[x,y+h,z-d/2],roof);tri([x-w/2,y,z-d/2],[x+w/2,y,z-d/2],[x,y+h,z-d/2],accent);beam([x,y,z+d/2],[x,y+h,z+d/2],.075,.075,'#806443');cub(x-w*.27,y,z+d*.35,.35,.32,.32,'#98784c')}
else if(type==='dock'){
 const deck=y+.31,eave=y+1.72,ridge=eave+.43;
 for(let i=0;i<9;i++)archCub(ARCH.oakZ,x-w/2+(i+.5)*w/9,deck-.09,z,w/9-.009,.09,d,i%3?'#93806a':'#a08b6f');
 for(let a of [-1,1])for(let b of [-1,1]){
  let xx=x+a*w*.43,zz=z+b*d*.43;
  archCub(ARCH.oakY,xx,y,zz,.094,1.78,.094,'#736352');
  archBeam(ARCH.oakX,[xx,eave-.29,zz],[xx-a*.24,eave,zz],.058,.066,'#89755f');
 }
 // Overlapping teal sailcloth panels over a timber ridge, open at both gables.
 for(let side of [-1,1])for(let i=0;i<6;i++){
  const edge=(j,t)=>[x+side*(w*.53+.06)*t,ridge-(ridge-eave)*t-.064*Math.sin(t*Math.PI),z+(j/6-.5)*(d+.21)];
  for(let j=0;j<4;j++)archQuad(ARCH.inlay,edge(i,j/4),edge(i+1,j/4),edge(i+1,(j+1)/4),edge(i,(j+1)/4),i===1||i===4?'#96a69a':'#577f7d',1,false);
  let A=edge(i,1),B=edge(i+1,1);archQuad(ARCH.inlay,A,B,[B[0],eave-.08,B[2]],[A[0],eave-.08,A[2]],'#527674');
 }
 archBeam(ARCH.oakZ,[x,ridge-.04,z-d*.54],[x,ridge-.04,z+d*.54],.065,.07,'#8c795d');
 const table=deck+.43;
 for(let side of [-1,1])archCub(ARCH.oakY,x+side*w*.30,deck,z,.07,.43,.34,'#756451');
 archCub(ARCH.oakX,x,table-.055,z,w*.82,.055,.43,'#aa9273');
 for(let i=0;i<3;i++){
  const xx=x+(i-1)*w*.23;
  let k=artisanKit(xx,table,z,.85,Math.PI/2);artisanFood(k,['herring','trout','crab'][i],0,0,0,.88,i);
 }
 // Looped lines form a hanging net against the back of the stall.
 const net=(i,j)=>[x+(i-3)*w*.105+.025*(j%2),eave-.10-.083*j-.09*Math.sin(i*Math.PI/6),z-d*.42+.03*Math.sin(j*.55)];
 for(let i=0;i<=6;i++)for(let j=0;j<6;j++){
  archBeam(ARCH.inlay,net(i,j),net(i,j+1),.009,.009,'#9c9277');
  if(i<6)archBeam(ARCH.inlay,net(i,j),net(i+1,j),.009,.009,'#ada087');
 }
}
else {archCub(['forge','library','shrine'].includes(type)?ARCH.stone:ARCH.plaster,x,y,z,w,hh,d,wallCol);cub(x,y,z,w+.04,.20,d+.04,'#888778');for(let side of [-1,1]){cub(x+side*w*.44,y+.20,front,.10,hh-.2,.10,'#725539');beam([x+side*w*.40,y+.30,front+.025],[x+side*w*.13,y+hh-.25,front+.025],.075,.075,'#7d5d3d')}if(['library','guild','clothier'].includes(type)){upperStorey(x,y+hh,z,w+.08,d+.05,.78,accent,type==='library'?'masonry':'inn');craftedRoof(x,y+hh+.78,z,w+.08,d+.05,1.04,roof,type==='library'?'hip':'gambrel')}else craftedRoof(x,y+hh,z,w,d,type==='forge'?.64:type==='herbal'?1.08:.87,roof,type==='forge'?'saltbox':type==='herbal'?'gambrel':type==='kitchen'?'hip':undefined);cub(x,y,front,.64,1.42,.09,'#4c4031');for(let a of [-1,1])pane(x+a*w*.31,y+1.05,front,.33,.52,type==='library'?'#91a7b3':'#c6b17c');if(type==='library'||type==='guild'){cub(x,y+hh-.24,front,w*.78,.18,.12,accent);for(let i=0;i<3;i++)pane(x-w*.26+i*w*.26,y+hh-.80,front,.27,.39,'#9baeb7');for(let a of [-1,1])cub(x+a*w*.42,y,front+.13,.15,hh,.15,accent)}if(type==='forge'||type==='kitchen'){cub(x+w*.27,y+hh+.25,z-d*.21,.34,1.08,.34,'#8a8171');cub(x+w*.27,y+hh+1.33,z-d*.21,.43,.12,.43,'#635b4c');chimneys.push({x:x+w*.27,y:y+hh+1.45,z:z-d*.21});}if(type==='clothier'){for(let a of [-1,1])cub(x+a*w*.37,y+.45,front+.12,.26,.68,.10,a===1?'#8a717e':'#779079')}if(type==='infirmary'||type==='shrine'){cub(x,y+hh-.35,front+.11,.12,.32,.045,accent);cub(x,y+hh-.25,front+.12,.32,.12,.045,accent)}if(type==='workshop'){cub(x,y+.2,front+.22,.78,.50,.30,'#8e6d44');cub(x,y+.7,front+.22,.9,.07,.38,'#b18c5a')}}
regionalFacade(s,x,y,z,w,d,front);if(!['arena','dock','camp','trail','expedition','ranger','glasshouse','observatory','arcane','tower','keep'].includes(type))architecturalTrim(x,y,z,w,d,type==='music'?2.45:hh,accent,type);boxCollider(x,z,w+.10,d+.10);mapObjects.push({x,z,w,d,c:roof});hubStructures.push({hub:s.hub,x,z,type});for(let q of HUB_GROUPS.get(s.hub)||[]){q.x=x;q.z=z+d/2+.95}if(!['arena','dock','camp','trail','expedition','ranger'].includes(type))registerRoom({id:s.hub,name:s.name,type,x,z,w,d,start,end:verts.length,gate:s.gate,col:wallCol,accent});
}
let frontierSeed=seed;seed=94321;for(let i=0;i<200;i++){let x=rand()*104-52,z=rand()*104-52;if(Math.max(Math.abs(x),Math.abs(z))<38||path(x,z)||Math.abs(x-riverCenter(z))<4.2||overlaps(x,z,.85)||FRONTIER.some(a=>Math.hypot(a.x-x,a.z-z)<3.8))continue;let r=gateFor(x,z);if(r==='crown'){if(i%3)pine(x,z,.9+rand()*.45);else stone(x,z,.6+rand()*.6)}else if(r==='tide'){stone(x,z,.45+rand()*.7);if(i%4===0)tree(x,z,.8,1)}else if(i%3===0)stone(x,z,.5);else tree(x,z,.85+rand()*.45,r==='amber'?1:0)}
for(let a of FRONTIER){let x=a.x,z=a.z;for(let side of [-1,1]){let xx=x+side*2.7,zz=z+1.6;if(!overlaps(xx,zz,.6)){tapered(xx,terrain(xx,zz),zz,.40,.40,.24,.24,1.8,a.color);gem(xx,terrain(xx,zz)+1.85,zz,.17,.23,.17,'#d9b875',7)}}}
for(let a of FRONTIER){lantern(a.x-1.6,a.z-1.2);lantern(a.x+1.6,a.z+1.2)}seed=frontierSeed;
// Jagged sedimentary rock, with colour strata and uneven fractured planes.
function caveRock(x,y,z,rx,ry,rz,phase,col='#77786c'){
 let rows=[],n=15;for(let j=0;j<=7;j++){let t=-Math.PI*.5+j*Math.PI/7;rows.push(Array.from({length:n},(_,i)=>{let a=i*6.283185/n,rough=1+.17*Math.sin(a*3+phase)+.10*Math.cos(a*7+t*3+phase),h=Math.sin(t);return [x+rx*Math.cos(t)*Math.cos(a)*rough+.09*rx*h,y+ry*(h+.08*Math.sin(a*5+phase)*Math.cos(t)),z+rz*Math.cos(t)*Math.sin(a)*rough]}))}
 for(let j=0;j<7;j++)for(let i=0;i<n;i++){let k=(i+1)%n,c=j<2?'#66685a':j>5?'#929387':col,shade=.86+.13*Math.sin(i*2.39+j*1.6+phase);if(j>0)archTri(ARCH.naturalStone,rows[j][i],rows[j+1][i],rows[j][k],c,shade,false);if(j<6)archTri(ARCH.naturalStone,rows[j][k],rows[j+1][i],rows[j+1][k],c,shade,false)}
}
function alderCave(){let x=0,z=12.5,y=terrain(x,z);shadow(x,z,2.4,1.9);
 for(let side of [-1,1]){
  caveRock(x+side*1.56,y+.68,z-.13,.85,.96,1.35,side*3.1);
  caveRock(x+side*1.43,y+1.57,z-.22,.79,.78,1.15,side*5.2,'#84857b');
  caveRock(x+side*1.55,y+2.18,z-.34,.68,.49,.95,side*8.2);
  caveRock(x+side*1.99,y+.30,z+.63,.39,.45,.54,side*12);
  boxCollider(x+side*1.55,z,1.38,2.48);
  for(let j=0;j<6;j++){let xx=x+side*(1.14+j*.19),zz=z+1.1+.08*Math.sin(j*2.3);caveRock(xx,terrain(xx,zz)+.08,zz,.12+j*.026,.10+j*.012,.15,j+side*9,'#929285')}
  // Uneven dark tunnel cheeks, mineral deposits and hanging root strands.
  archQuad(ARCH.naturalStone,[x+side*.93,y+.04,z+.65],[x+side*.81,y+1.74,z+.40],[x+side*.66,y+1.48,z-1.10],[x+side*.72,y+.02,z-1.10],'#41453e',.70,false);
  for(let j=0;j<5;j++){let xx=x+side*(1.20+j*.095),zz=z+.72+.09*Math.sin(j);archBeam(ARCH.timber,[xx,y+2.2,zz],[xx+side*.10,y+1.85-.12*Math.sin(j),zz+.04],.018,.016,'#6f6850')}
  let xx=x+side*1.08;archBeam(ARCH.timber,[xx,y+.28,z+1.30],[xx,y+1.28,z+1.30],.08,.08,'#74593b');archCub(ARCH.iron,xx,y+1.25,z+1.30,.16,.13,.16,'#505044');arch(ARCH.petal,()=>roundMesh(xx,y+1.43,z+1.30,.075,.15,.075,'#e1a456',8,5));
  lanterns.push({x:xx,y:y+1.43,z:z+1.3});
  // Preserve the ten legacy gem draws per five-sided equivalent? Original 7-sided gems consume 14 each.
  for(let j=0;j<42+16;j++)rand();
 }
 caveRock(x-.67,y+2.62,z-.12,1.08,.59,1.29,13,'#85877c');
 caveRock(x+.62,y+2.77,z-.32,1.22,.62,1.16,22,'#7c8075');
 caveRock(x+.08,y+2.20,z+.54,1.33,.36,.78,35,'#74786f');
 // Lichen and moss on the upper exposed shelves; irregular patches instead of spherical ornaments.
 for(let side of [-1,1])for(let j=0;j<7;j++){let xx=x+side*(1.12+.09*j),zz=z+.20+.34*Math.sin(j*2.39),yy=y+2.22+.15*Math.sin(j*.91);let c=['#626d46','#748051','#8c9161'][j%3];for(let k=0;k<4;k++){let a=k*1.57+j,rr=.08+.025*Math.sin(k+j);archTri(ARCH.leaf,[xx,yy+.018,zz],[xx+Math.cos(a)*rr,yy,zz+Math.sin(a)*rr],[xx+Math.cos(a+1.57)*rr,yy+.03,zz+Math.sin(a+1.57)*rr],c,1,false)}}
 // Recessed irregular rock wall, not a featureless black rectangle.
 caveRock(x,y+.92,z-1.21,1.10,1.38,.29,44,'#41453e');
 boxCollider(x,z-1.12,2.05,.31);
 for(let i=0;i<16;i++){let zz=z-1.04+i*.16,next=zz+.16,hw=.83+.12*Math.sin(i*.61),c=i<5?'#42463e':i<10?'#626454':'#82755e';archQuad(ARCH.naturalStone,[x-hw,terrain(x-hw,zz)+.018,zz],[x-hw,terrain(x-hw,next)+.018,next],[x+hw,terrain(x+hw,next)+.018,next],[x+hw,terrain(x+hw,zz)+.018,zz],c,1,false)}
 // A little prospector's equipment rests against the rock, clear of the doorway.
 let px=x-1.83,pz=z+.77,py=terrain(px,pz);
 archCub(ARCH.timber,px,py+.02,pz,.26,.18,.30,'#826445');archCub(ARCH.timber,px,py+.20,pz,.29,.035,.33,'#a08253');
 for(let i=0;i<3;i++)archBeam(ARCH.timber,[px-.10+i*.10,py+.24,pz-.12],[px-.10+i*.10,py+.24,pz+.12],.027,.023,'#74563a');
 archBeam(ARCH.timber,[px+.12,py+.05,pz+.24],[px+.28,py+.71,pz+.14],.032,.032,'#8e6d44');
 archBeam(ARCH.iron,[px+.16,py+.69,pz+.14],[px+.38,py+.75,pz+.14],.045,.04,'#777c74');
 mapObjects.push({x,z,w:3.7,d:2.4,c:'#666e65'});hubStructures.push({hub:'alderstone-cave',x,z,type:'cave'})
}
alderCave();

const scenicThemes=[['amber','Amberfall Terraces',-46,-15,'arch','#b8a16c'],['amber','Emberwood Ruins',-46,19,'ruin','#9d9177'],['crown','Crownspire Crystal Circle',-15,-46,'crystal','#86b2cd'],['crown','The Skyglass Monument',16,-47,'spire','#9da8ba'],['tide','Stormglass Beacon',46,-16,'lighthouse','#729ca6'],['tide','The Tideward Arch',46,19,'arch','#a1b4ae'],['verdant','Verdant Lotus Court',-17,46,'garden','#96b37a'],['verdant','The Emerald Menhirs',18,46,'ruin','#8eaa78']];
function scenicLandmark([gate,name,x,z,type,col]){let plot=null;for(let r of [0,2,4,6,8]){for(let i=0;i<12;i++){let a=i*Math.PI/6,xx=x+Math.cos(a)*r,zz=z+Math.sin(a)*r;if(freeFootprint(xx,zz,2.4,2.2,gate)){plot={x:xx,z:zz};break}}if(plot)break}if(!plot)return;({x,z}=plot);let y=terrain(x,z);shadow(x,z,1.6,1.4);cub(x,y,z,2.2,.12,1.8,'#808b7b');
if(type==='arch'){for(let s of [-1,1]){tapered(x+s*.80,y+.12,z,.48,.62,.36,.49,2.2,col);cub(x+s*.80,y+2.25,z,.58,.20,.63,'#d1c5a5')}for(let j=0;j<10;j++){let a=j*Math.PI/10,b=(j+1)*Math.PI/10;beam([x+Math.cos(a)*.80,y+2.30+Math.sin(a)*.67,z],[x+Math.cos(b)*.80,y+2.30+Math.sin(b)*.67,z],.23,.46,col)}}
else if(type==='crystal'||type==='spire'){for(let j=0;j<6;j++){let a=j*Math.PI/3,xx=x+Math.cos(a)*.85,zz=z+Math.sin(a)*.67;tapered(xx,y+.13,zz,.28,.28,.12,.13,1.0+(j%3)*.33,col);gem(xx,y+1.3+(j%3)*.33,zz,.20,.41,.19,'#b1d6db',7)}tapered(x,y+.12,z,.64,.65,.42,.42,2.6,'#7b8d95');gem(x,y+3.0,z,.47,.86,.47,'#9ecfd6',9)}
else if(type==='lighthouse'){tapered(x,y+.10,z,1.1,1.1,.64,.64,3.8,'#acb8ae');for(let j=0;j<3;j++)tapered(x,y+.7+j*1.1,z,.99-j*.14,.99-j*.14,.94-j*.14,.94-j*.14,.20,col);cub(x,y+3.91,z,.84,.30,.84,'#657c80');gem(x,y+4.38,z,.28,.35,.28,'#f3dca2',8);dome(x,y+4.66,z,.52,.48,'#64848a');lanterns.push({x,y:y+4.4,z})}
else if(type==='garden'){for(let j=0;j<8;j++){let a=j*Math.PI/4,xx=x+Math.cos(a)*.79,zz=z+Math.sin(a)*.65;roundMesh(xx,y+.35,zz,.20,.29,.20,col,9,5);gem(xx,y+.63,zz,.12,.18,.12,'#d1bc8a',6)}cub(x,y+.13,z,.85,.18,.78,'#819d99');gem(x,y+.43,z,.31,.24,.31,'#b7d2c2',8)}
else {for(let j=0;j<5;j++){let a=j*1.256,xx=x+Math.cos(a)*.81,zz=z+Math.sin(a)*.68;tapered(xx,y+.12,zz,.42,.40,.31,.32,1.2+(j%3)*.35,col,.15*j);gem(xx,y+1.32+(j%3)*.35,zz,.20,.17,.20,'#87977b',5)}}
let old=seed;try{let k=artisanKit(x,y,z);for(let side of [-1,1]){for(let j=0;j<5;j++)k.B((j-2)*.40,.035,side*.88,.37,.11,.11,'#aba690',ARCH.naturalStone);k.B(side*1.03,.03,0,.11,.12,1.7,'#aaa591',ARCH.naturalStone)}if(type==='arch'){for(let side of [-1,1]){for(let j=0;j<6;j++)k.B(side*.80,.30+j*.32,.322,.40,.041,.027,'#777e70',ARCH.inlay);k.B(side*.80,.15,0,.64,.14,.69,'#b3a68e',ARCH.naturalStone)}}else if(type==='lighthouse'){for(let j=0;j<9;j++){let r=.53-j*.016;k.ring(0,.35+j*.36,0,r,.024,'#8e998d','xz',12)}for(let i=0;i<8;i++){let a=i*Math.PI/4;k.L([.40*Math.cos(a),4.05,.40*Math.sin(a)],[.40*Math.cos(a),4.58,.40*Math.sin(a)],.035,.035,'#5e716b',ARCH.iron)}k.ring(0,4.59,0,.43,.045,'#71827a','xz',16)}else if(type==='crystal'||type==='spire'){for(let j=0;j<8;j++){let a=j*Math.PI/4;k.L([.28*Math.cos(a),.25,.28*Math.sin(a)],[.21*Math.cos(a),2.6,.21*Math.sin(a)],.028,.028,'#a4a89e',ARCH.iron)}k.ring(0,.35,0,.37,.06,'#b6b7a3','xz',20)}else{for(let j=0;j<5;j++){let a=j*1.256;k.B(.81*Math.cos(a),.11,.68*Math.sin(a),.46,.11,.44,'#aea897',ARCH.naturalStone)}}artisanStats.props++}finally{seed=old}boxCollider(x,z,2.28,1.94);mapObjects.push({x,z,w:2.2,d:1.8,c:col});frontierLandmarks.push({name,x,z,gate,type})}

function expandLandscape(){
 let factor=WORLD_EXPANSION,ri=0;for(let i=0;i<verts.length;i+=6){while(ri<layoutRanges.length&&i>=layoutRanges[ri].end)ri++;let a=layoutRanges[ri];if(a&&i>=a.begin&&i<a.end){verts[i]+=a.x*(factor-1);verts[i+2]+=a.z*(factor-1)}else{verts[i]*=factor;verts[i+2]*=factor}}
 for(let list of [solid,mapObjects,chimneys,lanterns,rooms,frontierLandmarks,hubStructures])for(let o of list){let a=layoutAnchors.get(o);if(a){o.x+=a.x*(factor-1);o.z+=a.z*(factor-1)}else{o.x*=factor;o.z*=factor;for(let key of ['w','d','r'])if(Number.isFinite(o[key]))o[key]*=factor}}
 for(let o of [...QUEST_SITES,...MERCHANTS,...FRONTIER,...ALDERWICK_DISCOVERIES,BOSS_SITE]){o.x*=factor;o.z*=factor}
 for(let g of accessGates){g[1]*=factor;g[2]*=factor}for(let a of scenicThemes){a[2]*=factor;a[3]*=factor}
 for(let n of natureRecords){if(n.scale!==1)continue;let a=layoutRanges.find(r=>n.start>=r.begin&&n.end<=r.end);if(a){n.x+=a.x*(factor-1);n.z+=a.z*(factor-1)}else{n.x*=factor;n.z*=factor;n.sx*=factor;n.sz*=factor}n.scale=factor}
 riverWidth*=factor;bridgeZ*=factor;bx*=factor;worldScale=factor;
}
expandLandscape();
for(let m of MERCHANTS)merchantBuilding(m);
let savedHubSeed=seed;seed=12731;for(let s of themedHubs.filter(s=>!s.townNew))hubBuilding(s);let guild=themedHubs.find(s=>s.hub==='market');if(guild&&!hubStructures.some(h=>h.hub==='market')){let x=guild.x+.30,z=guild.z-.26,y=terrain(x,z);cub(x,y+1.36,z,.75,.19,.13,'#ad8b53');cub(x,y+1.4,z+.08,.58,.09,.04,'#d7c28c');for(let i=0;i<3;i++)gem(x-.23+i*.23,y+1.62,z,.10,.12,.08,['#b59a65','#8ca099','#b28c61'][i],5);hubStructures.push({hub:'market',x,z,type:'shared market pavilion'})}for(let s of scenicThemes)scenicLandmark(s);
function townOpen(x,z,r=.35){return gateFor(x,z)==='alderwick'&&Math.abs(x-riverCenter(z))>riverWidth+.5&&!overlaps(x,z,r)}
function townPlot(x,z,w,d){for(let r of [0,2,4,6,8,11,15,20,26])for(let i=0;i<24;i++){let a=i*Math.PI/12,xx=x+Math.cos(a)*r,zz=z+Math.sin(a)*r;if(!freeFootprint(xx,zz,w,d,'alderwick')||path(xx,zz))continue;if(!townOpen(xx,zz+d/2+.95,.36)||!townOpen(xx,zz+d/2+.35,.28)||themedHubs.some(s=>(!s.townNew||s.townPlaced)&&Math.hypot(s.x-xx,s.z-(zz+d/2+.95))<2.6))continue;return {x:xx,z:zz,w,d}}return null}
function townRing(x,y,z,inner,outer,height,col){for(let j=0;j<20;j++){let a=j*Math.PI/10,b=(j+1)*Math.PI/10,p=(r,t,h)=>[x+r*Math.cos(t),y+h,z+r*Math.sin(t)];quad(p(inner,a,height),p(inner,b,height),p(outer,b,height),p(outer,a,height),col);quad(p(outer,a,0),p(outer,a,height),p(outer,b,height),p(outer,b,0),col);quad(p(inner,b,0),p(inner,b,height),p(inner,a,height),p(inner,a,0),'#797d72')}}
function townDisk(x,y,z,r,col){for(let j=0;j<20;j++){let a=j*Math.PI/10,b=(j+1)*Math.PI/10;tri([x,y,z],[x+r*Math.cos(b),y,z+r*Math.sin(b)],[x+r*Math.cos(a),y,z+r*Math.sin(a)],col)}}
function townFlowers(x,z,r,col){for(let j=0;j<12;j++){let a=j*Math.PI/6,xx=x+Math.cos(a)*r,zz=z+Math.sin(a)*r;if(!townOpen(xx,zz,.08))continue;for(let k=0;k<12;k++)rand();for(let k=0;k<3;k++){let a2=a+k*2.399;wildBloom(xx+Math.cos(a2)*.09,zz+Math.sin(a2)*.09,k===1?'#e5ca78':col,a2+j)}}}
function townNewBuilding(s){let p=(s.hub==='fox-fig'?townPlot(s.x,s.z,5.6,4.8)||townPlot(s.x,s.z,4.8,4.2):null)||townPlot(s.x,s.z,3.8,3.25)||townPlot(s.x,s.z,3.1,2.65)||townPlot(s.x,s.z,2.4,1.9)||townPlot(s.x,s.z,1.8,1.55);if(!p)return false;let {x,z,w,d}=p,y=terrain(x,z),front=z+d/2+.05,start=verts.length,col=s.keeper[3],type=s.type;shadow(x,z,w*.7,d*.65);archCub(['detective','museum','observatory'].includes(type)?ARCH.stone:ARCH.plaster,x,y,z,w,2.15,d,'#b6ad98');for(let side of [-1,1]){cub(x+side*(w/2-.055),y+.18,front,.12,1.94,.13,'#755638');cub(x+side*(w/2-.055),y+.18,z-d/2-.025,.12,1.94,.13,'#755638');cub(x+side*(w/2+.015),y+.21,z,.065,.13,d,'#8b7050');cub(x+side*(w/2+.015),y+1.94,z,.065,.15,d,'#8b7050')}cub(x,y+1.84,front,w,.14,.12,'#72563c');cub(x,y+.18,front,w,.11,.13,'#8b7050');cub(x,y+1.42,front+.075,.82,.10,.13,'#9d8764');for(let side of [-1,1])cub(x+side*.37,y+.05,front+.075,.08,1.39,.12,'#8c6b47');cub(x,y,z,w+.14,.19,d+.14,'#93968a');cub(x,y,front,.66,1.42,.09,'#504334');for(let side of [-1,1]){pane(x+side*w*.32,y+.94,front,.37,.57,type==='observatory'?'#a1c8cc':'#d7bd85');cub(x+side*w*.46,y+.2,front,.13,1.9,.13,col)}
if(type==='observatory'){tapered(x,y+2.10,z,w,d,w*.84,d*.84,.32,'#9bafb4');arch(ARCH.slate,()=>dome(x,y+2.42,z,Math.min(w,d)*.58,.95,'#577e8e'));for(let i=0;i<8;i++){let a=i*Math.PI/4,r=Math.min(w,d)*.58;for(let j=0;j<5;j++){let p=j*Math.PI/10,q=(j+1)*Math.PI/10;archBeam(ARCH.iron,[x+r*Math.cos(p)*Math.cos(a),y+2.42+.95*Math.sin(p),z+r*Math.cos(p)*Math.sin(a)],[x+r*Math.cos(q)*Math.cos(a),y+2.42+.95*Math.sin(q),z+r*Math.cos(q)*Math.sin(a)],.035,.035,'#b5a377')}}beam([x,y+3.1,z],[x+.54,y+3.58,z+.45],.15,.15,'#b8a575');gem(x+.58,y+3.63,z+.48,.19,.15,.19,'#9dbbb9',8);cub(x,y+1.85,front,.86,.21,.08,col)}
else if(type==='tower'){upperStorey(x,y+2.12,z,w*.88,d*.88,1.05,'#8f774b','masonry');gable(x,y+3.17,z,w*.88,d*.88,.94,'#8f774b');let zz=front+.15;for(let j=0;j<12;j++){let a=j*Math.PI/6,b=(j+1)*Math.PI/6;beam([x+.23*Math.cos(a),y+1.83+.23*Math.sin(a),zz],[x+.23*Math.cos(b),y+1.83+.23*Math.sin(b),zz],.046,.046,'#e1c378')}beam([x,y+1.61,zz],[x,y+1.31,zz],.09,.07,'#e1c378')}
else if(type==='library'){upperStorey(x,y+2.12,z,w,d,.78,'#7b5679','masonry');gable(x,y+2.90,z,w,d,1.05,'#7b5679');for(let side of [-1,1]){cub(x+side*w*.31,y+.3,front+.08,.31,1.28,.08,col);for(let j=0;j<3;j++)cub(x+side*w*.31,y+.4+j*.34,front+.14,.27,.055,.05,'#c8af7b')}cub(x,y+1.75,front+.1,.9,.22,.07,'#bba46e');}
else if(type==='forge'){gable(x,y+2.15,z,w,d,.69,'#514f4c');cub(x+w*.28,y+2.25,z-d*.22,.44,1.32,.42,'#8b8578');cub(x+w*.28,y+3.57,z-d*.22,.56,.14,.53,'#564e45');chimneys.push({x:x+w*.28,y:y+3.71,z:z-d*.22});for(let side of [-1,1]){let xx=x+side*w*.32;gem(xx,y+1.70,front+.1,.19,.19,.07,'#bba675',10);gem(xx,y+1.70,front+.16,.07,.07,.04,'#5c5b51',6)}}

else if(type==='museum'){tapered(x,y+2.10,z,w,d,w*.92,d*.9,.27,'#867b92');gable(x,y+2.37,z,w*.94,d*.92,.66,'#66596f');for(let j of [-1,1]){cub(x+j*w*.36,y+.15,front+.16,.17,1.92,.17,'#d0c3ab');cub(x+j*w*.36,y+2.02,front+.16,.28,.10,.27,'#c6b99f');gem(x+j*w*.36,y+.72,front+.31,.13,.23,.11,'#b9a2c2',8)}cub(x,y+1.86,front+.12,w*.62,.22,.09,'#846d95');gem(x,y+2.24,front+.10,.16,.16,.07,'#d1b774',10)}
else if(type==='post'){gable(x,y+2.15,z,w,d,.73,'#984d3e');cub(x,y+1.72,front+.13,.82,.39,.09,'#d6c39d');beam([x-.40,y+1.94,front+.19],[x,y+1.73,front+.19],.04,.04,'#9b6551');beam([x+.40,y+1.94,front+.19],[x,y+1.73,front+.19],.04,.04,'#9b6551');cub(x-w*.37,y+.10,front+.25,.32,.70,.31,'#a94e40');cub(x-w*.37,y+.57,front+.43,.23,.07,.03,'#342b28')}
else if(type==='musicroom'){gable(x,y+2.15,z,w,d,.86,'#605039');for(let j of [-1,1]){beam([x+j*w*.35,y+.65,front+.13],[x+j*w*.27,y+1.30,front+.13],.09,.09,'#c3a15c');gem(x+j*w*.27,y+1.32,front+.16,.16,.17,.10,'#d8b972',9)}for(let i=0;i<5;i++)beam([x-.22+i*.11,y+1.65,front+.14],[x-.22+i*.11,y+2.03-i*.04,front+.14],.035,.035,'#e4be6d');cub(x,y+2.12,front+.1,.82,.11,.08,'#b69b63')}
else if(type==='maproom'){tapered(x,y+2.10,z,w,d,w*.75,d*.77,.35,'#9ca8a3');gable(x,y+2.45,z,w*.82,d*.85,.48,'#467d85');let zz=front+.14;gem(x,y+1.92,zz,.25,.25,.06,'#d7c59a',12);for(let j=0;j<4;j++){let t=j*Math.PI/2;beam([x,y+1.92,zz+.05],[x+.25*Math.cos(t),y+1.92+.25*Math.sin(t),zz+.05],.035,.035,'#527d82')}beam([x,y+2.91,z],[x,y+3.46,z],.05,.05,'#b39d6c');beam([x-.29,y+3.32,z],[x+.29,y+3.32,z],.05,.05,'#b39d6c')}
else if(type==='inn'){upperStorey(x,y+2.12,z,w+.14,d+.08,.92,'#7f573c','inn');gable(x,y+3.04,z,w+.14,d+.08,1.05,'#a96743');cub(x,y+1.78,front+.25,w*.86,.13,.48,'#7f573c');for(let j of [-1,1]){beam([x+j*w*.40,y+.12,front+.43],[x+j*w*.40,y+1.80,front+.43],.10,.10,'#775239');gem(x+j*w*.30,y+1.50,front+.44,.10,.16,.10,'#e2b65d',8)}cub(x+w*.34,y+1.94,front+.26,.43,.42,.10,'#78533f');gem(x+w*.34,y+2.14,front+.33,.15,.12,.06,'#cf945f',7);for(let j of [-1,1])gem(x+w*.34+j*.09,y+2.25,front+.33,.055,.08,.05,'#cf945f',5)}
else if(type==='detective'){upperStorey(x,y+2.12,z,w*.95,d*.95,.68,'#485c6b','masonry');gable(x,y+2.80,z,w*.95,d*.95,.83,'#485c6b');cub(x,y+1.93,front+.10,.80,.35,.08,'#9b7955');townRing(x+w*.28,y+1.35,z+d/2+.24,.12,.19,.035,'#c7ab73');beam([x+w*.28,y+1.35,front+.24],[x+w*.4,y+1.07,front+.24],.06,.06,'#ba9b69');for(let j of [-1,1])gem(x+j*w*.42,y+1.62,front+.17,.075,.14,.08,'#d7c58c',8)}
else if(type==='aviary'){gable(x,y+2.15,z,w,d,.65,'#64845d');for(let j of [-1,1]){let xx=x+j*w*.32;cub(xx,y+.25,front+.18,.42,.09,.25,'#9e7c48');for(let k=0;k<4;k++)beam([xx-.16+k*.10,y+.34,front+.19],[xx-.16+k*.10,y+1.50,front+.19],.028,.028,'#c0ab78');beam([xx-.18,y+.8,front+.19],[xx+.18,y+.8,front+.19],.06,.06,'#b58e5a')}gem(x,y+2.33,front,.18,.13,.14,'#dbc79b',7);gem(x+.13,y+2.43,front,.085,.09,.08,'#dbc79b',7)}
else if(type==='kite'){gable(x,y+2.15,z,w,d,.54,'#ac864f');let zz=front+.15;quad([x,y+2.28,zz],[x+.34,y+1.82,zz],[x,y+1.38,zz],[x-.34,y+1.82,zz],'#cc9058');beam([x,y+2.28,zz+.02],[x,y+1.38,zz+.02],.035,.035,'#ead2a4');beam([x-.34,y+1.82,zz+.02],[x+.34,y+1.82,zz+.02],.035,.035,'#ead2a4');beam([x,y+1.38,zz],[x+.14,y+.93,zz],.025,.025,'#d2bd8c')}
else if(type==='laboratory'){gable(x,y+2.15,z,w,d,.70,'#a56943');cub(x+w*.32,y+2.16,z-d*.22,.38,.96,.38,'#9f8470');chimneys.push({x:x+w*.32,y:y+3.12,z:z-d*.22});for(let j of [-1,1]){let xx=x+j*w*.35;cub(xx,y+.22,front+.20,.40,.45,.28,'#856345');for(let k=0;k<3;k++)roundMesh(xx-.12+k*.12,y+.81,front+.20,.07,.15,.07,['#c49d68','#a66c42','#859963'][k],8,5)}}
else if(type==='salvage'){gable(x,y+2.15,z,w,d,.56,'#746658');for(let j of [-1,1]){let xx=x+j*w*.33;cub(xx,y+.17,front+.17,.36,.25,.30,'#86694b');for(let k=0;k<3;k++)gem(xx-.1+k*.1,y+.49,front+.19,.07,.09,.06,'#b1aa8f',6)}let zz=front+.11;for(let j=0;j<8;j++){let t=j*Math.PI/4;beam([x+.12*Math.cos(t),y+1.92+.12*Math.sin(t),zz],[x+.30*Math.cos(t),y+1.92+.30*Math.sin(t),zz],.08,.06,'#b9a875')}gem(x,y+1.92,zz,.16,.16,.06,'#9f8963',8)}
else {gable(x,y+2.15,z,w,d,.62,'#679078');for(let side of [-1,1]){let xx=x+side*w*.39;cub(xx,y+.18,front+.16,.31,.33,.31,'#9f8055');gem(xx,y+.59,front+.16,.24,.31,.23,'#719653',8);for(let j=0;j<3;j++)gem(xx-.12+j*.12,y+.78,front+.17,.075,.08,.075,'#e1c28e',6)}cub(x,y+1.84,front+.08,w*.65,.22,.10,'#7a9c79')}
architecturalTrim(x,y,z,w,d,2.15,col,type);boxCollider(x,z,w+.10,d+.10);mapObjects.push({x,z,w,d,c:col});hubStructures.push({hub:s.hub,x,z,type});registerRoom({id:s.hub,name:s.name,type,x,z,w,d,start,end:verts.length,gate:s.gate,col:'#b6ad98',accent:col});let point=[x,z+d/2+.95];for(let q of HUB_GROUPS.get(s.hub)||[]){q.x=point[0];q.z=point[1];q.townPlaced=true}return true}
for(let s of themedHubs.filter(s=>s.townNew&&s.townChapter===1))townNewBuilding(s);
// Fired tesserae follow concentric courses. Each motif has its own palette,
// with narrow mortar joints cut into the geometry of both inlays.
function inlaidRoundel(x,y,z,compass){
 const radius=.86, palettes=[['#234b49','#579180','#e2d2a1'],['#254b61','#cb9b46','#f5d988'],['#713e33','#bd7054','#e8bb73'],['#29445b','#7299a9','#e0e6dc']];
 const point=(r,a,h)=>[x+Math.cos(a)*r,y+h,z+Math.sin(a)*r];
 arch(ARCH.naturalStone,()=>townRing(x,y+.016,z,.84,.94,.047,'#a99980'));
 arch(ARCH.inlay,()=>townDisk(x,y+.055,z,.90,'#555149'));
 function tileColor(r,a){
  if(r>.91)return Math.floor(a*48/Math.PI)%4<2?'#ceb887':'#4e6764';
  if(r>.82)return Math.cos(48*a+r*22)>-.12?'#d6c58f':'#546a6c';
  if(r<.12)return r<.06?'#e8c777':'#775940';
  if(compass){
   const sector=Math.PI/4,t=((a+sector*.5)%sector)-sector*.5;
   const ray=(Math.round(a/sector)%2===0?.80:.51)*(1-Math.min(1,Math.abs(t)/(.39*Math.max(.03,1-r))));
   if(r<ray)return t<0?'#dbc58a':'#ae8246';
   return r>.71&&Math.cos(32*a)>.91?'#d8c494':r>.67&&r<.70?'#96afaa':'#35575a';
  }
  const q=Math.floor(a/(Math.PI*.5))%4, angle=a-(q+.5)*Math.PI*.5;
  const u=r*Math.sin(angle),v=r*Math.cos(angle)-.49, pal=palettes[q];
  if(Math.abs(angle)>.755)return '#e0d0a8';
  let motif=false,spine=false;
  if(q===0||q===2){ // A willow leaf in spring, a lobed copper oak leaf in autumn.
   let width=.123*Math.max(0,1-(v/.258)**2)*(q===2?.78+.22*Math.cos(v*52):1);
   motif=Math.abs(u)<width;spine=motif&&(Math.abs(u)<.014||Math.abs((v-Math.abs(u)*.82+.4)%.10-.05)<.012);
  }else if(q===1){
   const rho=Math.hypot(u,v);motif=rho<.120||(rho<.209&&rho>.147&&Math.cos(10*Math.atan2(v,u))>.63);spine=rho<.068;
  }else{
   const rho=Math.hypot(u,v),angle=Math.atan2(v,u),axis=Math.abs(Math.sin(3*angle))*rho;
   motif=rho<.215&&(axis<.041||rho>.11&&Math.abs(axis-(.18-rho))<.023);spine=axis<.018;
  }
  return spine?pal[2]:motif?pal[1]:pal[0];
 }
 for(let row=0;row<21;row++){
  const lo=row/21,hi=(row+1)/21,n=Math.max(8,Math.round(2*Math.PI*(row+.5)));
  for(let i=0;i<n;i++){
   const mid=(i+.5+(row%2)*.40)*Math.PI*2/n,half=Math.PI*.91/n;
   const col=tileColor((lo+hi)/2,mid%(Math.PI*2)),lift=.064+.002*Math.sin(row*8+i*17);
   const inner=(lo+.0018)*radius,outer=(hi-.0018)*radius;
   archQuad(ARCH.inlay,point(inner,mid-half,lift),point(inner,mid+half,lift),point(outer,mid+half,lift),point(outer,mid-half,lift),col,.97+.03*Math.sin(i+row*3),false);
  }
 }
}
function trainingCourt(x,y,z,w,d){
 archCub(ARCH.naturalStone,x,y-.025,z,w,.11,d,'#777567');
 archCub(ARCH.soil,x,y+.08,z,w*.94,.035,d*.93,'#99856a');
 const strand='#9d835a',wood='#76583f';
 for(let side of [-1,1]){
  const xx=x+side*w*.235,cy=y+1.02,zz=z+.02,r=Math.min(.32,w*.195);
  for(let leg of [-1,1])archBeam(ARCH.timber,[xx+leg*r*.69,y+.12,zz+.13],[xx,cy+.08,zz-.08],.058,.072,wood);
  archBeam(ARCH.timber,[xx,y+.12,zz-.29],[xx,cy+.06,zz-.08],.065,.07,wood);
  // The straw butt has a bound edge and a stitched ochre and madder face.
  const point=(rad,a,dep)=>[xx+rad*Math.cos(a),cy+rad*Math.sin(a),zz+dep];
  for(let j=0;j<36;j++){
   const a=j*Math.PI/18,b=(j+1)*Math.PI/18;
   archQuad(ARCH.inlay,point(r,a,-.11),point(r,b,-.11),point(r,b,.028),point(r,a,.028),j%3?'#a4865f':'#b19a70');
   archTri(ARCH.inlay,[xx,cy,zz-.11],point(r,b,-.11),point(r,a,-.11),'#aa8d65');
   for(let k=0;k<15;k++){
    let inner=r*k/15,outer=r*(k+1)/15,c=k<2?'#a9543e':k===6||k===7?'#635b4c':k>12?'#8a704f':k%2?'#cab27e':'#bfa575';
    archQuad(ARCH.inlay,point(inner,a,.031),point(outer,a,.031),point(outer,b,.031),point(inner,b,.031),c,.97+.025*Math.sin(j*1.7+k),false);
   }
  }
  for(let end of [-1,1]){
   let px=x+side*w*.45,pz=z+end*d*.40;
   archCub(ARCH.timber,px,y+.08,pz,.08,.40,.08,wood);
   archBeam(ARCH.iron,[px-.055,y+.44,pz],[px+.055,y+.44,pz],.034,.092,'#605c50');
  }
  for(let j=0;j<8;j++){let px=x+side*w*.45,start=z-d*.40,span=d*.80;
   const knot=t=>[px,y+.385-.09*Math.sin(Math.PI*t),start+t*span];
   beam(knot(j/8),knot((j+1)/8),.022,.021,strand);
  }
 }
}
function turnedVessel(x,y,z,profile,color,mat){
 for(let j=0;j<profile.length-1;j++)for(let i=0;i<32;i++){
  const at=(row,side)=>[x+row[1]*Math.cos(side*Math.PI/16),y+row[0],z+row[1]*Math.sin(side*Math.PI/16)];
  archQuad(mat,at(profile[j],i),at(profile[j+1],i),at(profile[j+1],i+1),at(profile[j],i+1),color);
 }
}
function basin(x,y,z,r,second){
 fountainSites.push({x,y,z,r});
 const stone=second?'#86938c':'#afa48e';
 turnedVessel(x,y,z,[[.018,r*1.11],[.07,r*1.11],[.11,r],[.29,r*.96],[.35,r*1.025],[.39,r*1.025],[.405,r*.94],[.34,r*.89],[.18,r*.76]],stone,ARCH.naturalStone);
 arch(ARCH.inlay,()=>townDisk(x,y+.30,z,r*.93,second?'#649491':'#629497'));
 turnedVessel(x,y,z,[[.28,.24],[.35,.29],[.39,.29],[.45,.16],[.65,.11],[.72,.19],[.77,.20],[.80,.31],[.93,.51],[.97,.53],[.995,.49],[.91,.28]],stone,ARCH.naturalStone);
 arch(ARCH.inlay,()=>townDisk(x,y+.966,z,.46,'#77a5a0'));
 turnedVessel(x,y,z,[[.96,.13],[1.04,.15],[1.08,.095],[1.26,.075],[1.32,.115],[1.36,.08],[1.37,.035]],second?'#7a8d79':'#977c51',ARCH.iron);
 for(let j=0;j<6;j++){
  const angle=j*Math.PI/3,point=t=>[x+Math.cos(angle)*(.065+.34*t),y+1.32+.33*t-.695*t*t,z+Math.sin(angle)*(.065+.34*t)];
  for(let i=0;i<10;i++)archBeam(ARCH.jet,point(i/10),point((i+1)/10),.017,.014,'#a1c0bb');
 }
}
function discoveryDetails(a,x,y,z){
 const brass='#af9869',wood='#71553e';
 if(a.kind==='door'){
  for(let j=0;j<5;j++)archCub(ARCH.timber,x+(j-2)*.106,y+.23,z+.076,.098,1.40,.018,j%2?'#85684e':'#766049');
  for(let j=0;j<3;j++){
   const cy=y+.61+j*.28;
   archCub(ARCH.iron,x+.19,cy-.052,z+.124,.090,.106,.028,brass);
   archCub(ARCH.inlay,x+.19,cy-.027,z+.142,.015,.034,.006,'#443c31');
  }
  for(let dy of [.39,1.43])archCub(ARCH.iron,x-.12,y+dy,z+.116,.27,.043,.021,'#50534b');
 }
 if(a.kind==='book'){
  archCub(ARCH.timber,x,y+.50,z,.68,.056,.54,'#744739');
  for(let side of [-1,1])for(let j=0;j<6;j++){
   const px=x+side*(.052+j*.045);archBeam(ARCH.inlay,[px,y+.572-j*.006,z-.18],[px,y+.572-j*.006,z+.18],.038,.020,'#cfbd96');
  }
  archBeam(ARCH.inlay,[x,y+.58,z-.22],[x,y+.58,z+.29],.032,.018,'#984f40');
 }
 if(a.kind==='clock'){
  archCub(ARCH.timber,x,y+.36,z+.22,.265,1.12,.042,wood);
  archCub(ARCH.inlay,x,y+.45,z+.25,.194,.83,.012,'#403e36');
  archBeam(ARCH.iron,[x,y+1.26,z+.27],[x+.04,y+.62,z+.27],.018,.018,brass);
  arch(ARCH.iron,()=>roundMesh(x+.04,y+.60,z+.27,.069,.082,.022,brass,14,6));
 }
 if(a.kind==='orrery'){
  for(let i=0;i<36;i++){
   let t=i*Math.PI/18,p=u=>[x+.44*Math.cos(u),y+1.13+.42*Math.sin(u),z+.11*Math.sin(u)];
   archBeam(ARCH.iron,p(t),p(t+Math.PI/18),.024,.021,brass);
  }
  if(a.id==='outskirts-orbit')for(let j=0;j<4;j++)archBeam(ARCH.glass,[x+.32,y+1.41,z+.10],[x+.14-j*.045,y+1.53-j*.018,z+.07+j*.015],.018,.016,'#adcac6');
 }
 if(a.kind==='kite'){
  const tail=[[0,1.13,0],[.13,.95,-.05],[.25,.80,.02],[.21,.65,.05],[.33,.52,.08]];
  for(let i=1;i<tail.length;i++){
   const p=k=>[x+tail[k][0],y+tail[k][1],z+tail[k][2]];beam(p(i-1),p(i),.013,.014,wood);
   let [xx,yy,zz]=p(i);archTri(ARCH.inlay,[xx-.065,yy+.026,zz],[xx,yy,zz],[xx-.045,yy-.038,zz+.016],i%2?'#697f7b':'#b77e58');
  }
 }
 if(a.kind==='chest'){
  for(let side of [-1,1]){archCub(ARCH.iron,x+side*.27,y+.48,z,.068,.065,.58,'#626660');archCub(ARCH.iron,x+side*.27,y+.02,z,.084,.045,.57,'#626660')}
  if(a.id==='outskirts-detective'){archCub(ARCH.inlay,x,y+.548,z,.38,.018,.22,'#d5c59c',.16);arch(ARCH.inlay,()=>roundMesh(x+.12,y+.57,z+.05,.035,.012,.036,'#934e42',12,4));}
 }
 if(a.kind==='cat'){
  for(let j=0;j<3;j++){
   const t=j*2.094,xx=x+.42*Math.cos(t),zz=z+.42*Math.sin(t);
   for(let side of [-1,1]){
    arch(ARCH.inlay,()=>roundMesh(xx+side*.059,y+.659,zz+.132,.020,.012,.009,'#53584f',9,4));
    arch(ARCH.naturalStone,()=>roundMesh(xx+side*.086,y+.115,zz+.14,.071,.062,.089,'#96988b',10,5));
   }
   arch(ARCH.inlay,()=>roundMesh(xx,y+.614,zz+.15,.027,.018,.018,'#666a60',9,4));
  }
 }
 if(a.kind==='fox'){
  for(let side of [-1,1])arch(ARCH.inlay,()=>roundMesh(x+side*.067,y+.678,z+.248,.021,.014,.012,'#493d32',10,5));
  arch(ARCH.inlay,()=>roundMesh(x,y+.598,z+.365,.038,.027,.037,'#514338',12,5));
  arch(ARCH.iron,()=>roundMesh(x+.195,y+.174,z+.245,.074,.019,.052,'#b9a06c',12,5));
 }
 if(a.kind==='sword'){
  for(let j=0;j<4;j++)archBeam(ARCH.inlay,[x+.13,y+.988+j*.033,z-.017],[x+.165,y+1.005+j*.033,z+.024],.018,.025,'#79563a');
 }
 if(a.kind==='lantern'){
  for(let side of [-1,1]){
   const xx=x+side*.074;archCub(ARCH.inlay,xx,y+.777,z+.162,.058,.028,.012,'#60827d');
   archCub(ARCH.inlay,xx+.021,y+.69,z+.16,.074,.036,.014,'#e2d2ad');
  }
 }
 if(a.kind==='postbox'){
  archCub(ARCH.iron,x,y+.99,z+.226,.27,.103,.013,'#a58b60');
  archCub(ARCH.inlay,x,y+1.015,z+.237,.178,.054,.007,'#e1d0a8');
 }
 if(a.kind==='vane'){
  archBeam(ARCH.iron,[x-.34,y+1.70,z],[x+.34,y+1.70,z],.033,.026,brass);
  archTri(ARCH.iron,[x+.29,y+1.77,z],[x+.43,y+1.7,z],[x+.29,y+1.63,z],brass);
  archQuad(ARCH.iron,[x-.36,y+1.76,z],[x-.23,y+1.72,z],[x-.23,y+1.68,z],[x-.36,y+1.64,z],'#90794f');
 }
 if(a.kind==='scrap'){
  for(let j=0;j<3;j++){
   let xx=x-.25+j*.25,yy=y+.52+j*.16;
   arch(ARCH.iron,()=>roundMesh(xx,yy,z+.10,.044,.044,.019,'#786c58',12,5));
  }
 }
 if(a.kind==='aviary'||a.kind==='cat'){
  const last=a.kind==='cat'?3:7,angle=last===3?.94:Math.PI/7,xx=x+.50*Math.cos(angle),zz=z+.50*Math.sin(angle);
  archCub(ARCH.timber,xx,y+.06,zz,.23,.22,.24,wood);archCub(ARCH.timber,xx,y+.28,zz,.31,.037,.26,'#9a7e57');
 }
 if(a.kind==='stage'){
  for(let j=0;j<8;j++)archCub(ARCH.timber,x+(j-3.5)*.097,y+.227,z,.091,.024,.51,'#a5855e');
  for(let side of [-1,1])for(let j=0;j<5;j++){
   let xx=x+side*(.19+j*.034);archBeam(ARCH.inlay,[xx,y+1.10,z-.187],[xx+side*.021,y+.37+Math.sin(j)*.045,z-.18],.043,.032,j%2?'#794853':'#98606b');
  }
 }
}

const fountainSites=[];
function placeTownDiscovery(a){let radius=a.kind==='fountain'?2.35:a.kind==='garden'?1.65:1.10,p=townPlot(a.x,a.z,radius*2,radius*2)||townPlot(a.x,a.z,1.25,1.25);if(!p)return false;a.x=p.x;a.z=p.z;a.placed=true;let x=a.x,z=a.z,y=terrain(x,z),artisanStart=verts.length;
if(a.kind==='fountain'){let r=Math.min(1.45,p.w*.35);basin(x,y,z,r,a.chapter===3);circCollider(x,z,r+.02);townFlowers(x,z,r+.4,'#d4b8ce')}
else if(a.kind==='cat'){townDisk(x,y+.04,z,.83,'#a4a292');for(let j=0;j<3;j++){let ang=j*2.094,xx=x+.42*Math.cos(ang),zz=z+.42*Math.sin(ang);roundMesh(xx,y+.32,zz,.18,.27,.20,'#92958c',9,5);gem(xx,y+.64,zz,.15,.16,.15,'#aaa99d',7);for(let side of [-1,1])gem(xx+side*.10,y+.79,zz,.055,.10,.055,'#a3a297',5);beam([xx+.15,y+.15,zz],[xx+.30,y+.35,zz+.16],.065,.065,'#8e9288')}circCollider(x,z,.70)}
else if(a.kind==='clock'){cub(x,y,z,.86,.18,.76,'#999d91');tapered(x,y+.18,z,.48,.48,.35,.35,1.5,'#93764d');cub(x,y+1.63,z,.86,.80,.35,'#886b45');gem(x,y+2.02,z+.20,.32,.32,.05,'#d5c293',16);for(let j=0;j<12;j++){let t=j*Math.PI/6;gem(x+.25*Math.cos(t),y+2.02+.25*Math.sin(t),z+.25,.03,.03,.02,'#594e3e',4)}beam([x,y+2.02,z+.26],[x+.18,y+2.13,z+.26],.03,.03,'#4e473b');beam([x,y+2.02,z+.26],[x-.08,y+2.22,z+.26],.03,.03,'#4e473b');circCollider(x,z,.48)}
else if(a.kind==='mosaic'){inlaidRoundel(x,y,z,a.id==='outskirts-mosaic')}
else if(a.kind==='sword'){gem(x,y+.35,z,.51,.37,.48,'#989c91',7);beam([x,y+.53,z],[x+.16,y+1.12,z],.085,.06,'#b1b9b8');beam([x-.08,y+.95,z],[x+.31,y+.86,z],.075,.075,'#a78d54');gem(x+.18,y+1.16,z,.09,.09,.09,'#c6af78',6);circCollider(x,z,.48)}
else if(a.kind==='lantern'){lantern(x,z);cub(x,y+.65,z+.10,.38,.28,.05,'#b7a177');for(let i=0;i<2;i++)cub(x-.07+i*.14,y+.70,z+.14,.08,.13,.025,'#e2d5b9');circCollider(x,z,.18)}
else if(a.kind==='garden'){townDisk(x,y+.04,z,1.2,'#b8ac84');tree(x,z,.68,0);bench(x,z+1.05);townFlowers(x,z,1.2,'#cdbdd5')}

else if(a.kind==='door'){cub(x,y,z,.95,.16,.52,'#90968b');for(let j of [-1,1])cub(x+j*.38,y+.16,z,.17,1.65,.27,'#9b9481');cub(x,y+1.80,z,.95,.19,.28,'#b8ab91');cub(x,y+.16,z,.58,1.50,.13,'#755f49');for(let j=0;j<3;j++)gem(x+.19,y+.61+j*.28,z+.10,.06,.06,.035,'#d0b468',6);circCollider(x,z,.44)}
else if(a.kind==='bell'){
 archCub(ARCH.naturalStone,x,y,z,.90,.17,.75,'#939180');
 for(let side of [-1,1]){
  archCub(ARCH.timber,x+side*.33,y+.17,z,.105,1.36,.145,'#80654c');
  archBeam(ARCH.timber,[x+side*.32,y+1.18,z],[x+side*.09,y+1.47,z],.062,.070,'#8f7558');
 }
 archCub(ARCH.timber,x,y+1.50,z,.80,.115,.20,'#82684e');
 turnedVessel(x,y,z,[[.78,.208],[.795,.231],[.824,.228],[.86,.187],[.95,.152],[1.09,.134],[1.16,.098],[1.18,.041],[1.27,.032]],'#a68c59',ARCH.iron);
 archBeam(ARCH.iron,[x,y+1.17,z],[x,y+1.50,z],.033,.035,'#69604b');
 arch(ARCH.iron,()=>roundMesh(x,y+.76,z,.052,.070,.052,'#86744f',12,5));circCollider(x,z,.43)}
else if(a.kind==='postbox'){cub(x,y,z,.37,.22,.36,'#9c9284');cub(x,y+.22,z,.23,.76,.23,'#89644e');cub(x,y+.90,z,.64,.41,.42,'#ab5144');gable(x,y+1.31,z,.72,.49,.21,'#7f4239');cub(x,y+1.16,z+.23,.38,.065,.035,'#302c29');gem(x,y+1.56,z,.14,.13,.15,'#a8a49c',8);gem(x,y+1.71,z+.10,.08,.08,.08,'#b1aa9b',7);circCollider(x,z,.34)}
else if(a.kind==='orrery'){cub(x,y,z,.64,.20,.64,'#9e9d8b');cub(x,y+.20,z,.24,.65,.24,'#827154');gem(x,y+1.10,z,.17,.17,.17,'#e2bd65',10);for(let j=0;j<3;j++){let t=j*2.094,r=.29+j*.11;townRing(x,y+.83+j*.08,z,r-.025,r+.025,.018,'#ac9560');gem(x+r*Math.cos(t),y+.92+j*.08,z+r*Math.sin(t),.075,.075,.075,['#8eb2ba','#a16e58','#83976a'][j],8)}circCollider(x,z,.40)}
else if(a.kind==='fox'){cub(x,y,z,.78,.15,.72,'#a3a08d');roundMesh(x,y+.38,z,.25,.22,.23,'#a57859',9,5);gem(x,y+.66,z+.10,.17,.15,.18,'#b38662',7);for(let j of [-1,1])gem(x+j*.12,y+.83,z+.10,.07,.15,.07,'#b38662',5);gem(x,y+.58,z+.29,.08,.07,.09,'#ba9b7e',6);beam([x-.13,y+.22,z-.13],[x-.36,y+.49,z-.36],.13,.13,'#a57859');circCollider(x,z,.36)}
else if(a.kind==='chest'){cub(x,y,z,.79,.43,.55,'#8a6b4c');cub(x,y+.43,z,.83,.11,.59,'#b49265');for(let j of [-1,1])cub(x+j*.28,y+.06,z+.30,.07,.43,.035,'#a9a495');gem(x,y+.34,z+.32,.08,.09,.035,'#d0b06a',7);circCollider(x,z,.40)}
else if(a.kind==='vane'){cub(x,y,z,.55,.16,.55,'#92978b');beam([x,y+.16,z],[x,y+1.68,z],.09,.09,'#877551');for(let j=0;j<4;j++){let t=j*Math.PI/2;beam([x,y+1.38,z],[x+.34*Math.cos(t),y+1.38,z+.34*Math.sin(t)],.045,.045,'#ba9e64')}gem(x,y+1.75,z,.16,.12,.10,'#b2905c',7);gem(x+.14,y+1.86,z,.07,.09,.07,'#b2905c',6);circCollider(x,z,.24)}
else if(a.kind==='aviary'){townDisk(x,y+.04,z,.83,'#a4a292');for(let j=0;j<7;j++){let t=j*Math.PI*2/7,xx=x+.5*Math.cos(t),zz=z+.5*Math.sin(t);gem(xx,y+.27,zz,.12,.10,.10,'#b5a16d',7);gem(xx+.06,y+.40,zz,.065,.07,.06,'#b5a16d',6);beam([xx-.08,y+.27,zz],[xx-.2,y+.38,zz],.05,.05,'#b5a16d')}circCollider(x,z,.65)}
else if(a.kind==='kite'){cub(x,y,z,.75,.19,.65,'#a79c86');beam([x,y+.2,z],[x,y+1.6,z],.08,.08,'#917251');quad([x,y+2.03,z],[x+.43,y+1.57,z],[x,y+1.11,z],[x-.43,y+1.57,z],'#ce9764');beam([x,y+2.03,z+.02],[x,y+1.11,z+.02],.04,.04,'#e0c596');beam([x-.43,y+1.57,z+.02],[x+.43,y+1.57,z+.02],.04,.04,'#e0c596');circCollider(x,z,.39)}
else if(a.kind==='scrap'){cub(x,y,z,.86,.22,.75,'#8e9287');for(let j=0;j<3;j++){let xx=x-.25+j*.25,yy=y+.52+j*.16;gem(xx,yy,z,.18,.18,.10,'#ad9874',10);for(let i=0;i<8;i++){let t=i*Math.PI/4;beam([xx+.13*Math.cos(t),yy+.13*Math.sin(t),z],[xx+.22*Math.cos(t),yy+.22*Math.sin(t),z],.065,.07,'#b9a47f')}}circCollider(x,z,.43)}
else if(a.kind==='stage'){townDisk(x,y+.045,z,.68,'#b5a68d');cub(x,y+.04,z,.83,.19,.58,'#997755');for(let j of [-1,1]){cub(x+j*.34,y+.23,z-.23,.10,.91,.11,'#7d5b47');cub(x+j*.25,y+.32,z-.24,.18,.71,.075,'#946d90')}cub(x,y+1.12,z-.23,.86,.13,.13,'#9a7298')}
else{cub(x,y,z,.70,.40,.60,'#999b8b');cub(x,y+.40,z,.64,.12,.53,'#a18c69',.15);for(let j=0;j<5;j++)gem(x-.22+j*.11,y+.48,z+.26,.035,.06,.04,'#e0d4b8',4);circCollider(x,z,.4)}discoveryDetails(a,x,y,z);let old=seed;try{if(!['fountain','garden','mosaic','lantern'].includes(a.kind)){artisanDiscard(artisanStart);let s=Math.min(1,p.w/1.45);artisanCuriosity(a,x,y,z,s);if(['clock','orrery','kite','vane'].includes(a.kind))artisanSites.push({kind:a.kind,x,y,z,s})}else if(a.kind==='fountain'){let k=artisanKit(x,y,z);k.E(.19,.317,.15,.052,.008,.052,'#bd9860',ARCH.iron)}else if(a.kind==='lantern'){let k=artisanKit(x,y,z);k.B(0,.64,.19,.38,.28,.026,'#b09a6b',ARCH.inlay);for(let j=0;j<2;j++){k.B(-.09+j*.18,.71,.213,.066,.105,.013,'#d8c9ac',ARCH.inlay);k.B(-.065+j*.18,.69,.215,.105,.04,.014,'#d8c9ac',ARCH.inlay)}}artisanStats.curiosities++;artisanPreview.set(a.id,{start:artisanStart,end:verts.length,x,y,z})}finally{seed=old}mapObjects.push({x,z,r:.45,c:'#c3ae79'});return true}
for(let a of ALDERWICK_DISCOVERIES.filter(a=>!a.chapter||a.chapter===1))placeTownDiscovery(a);
for(let s of themedHubs.filter(s=>s.townNew&&s.townChapter===2))townNewBuilding(s);
for(let a of ALDERWICK_DISCOVERIES.filter(a=>a.chapter===2))placeTownDiscovery(a);
for(let s of themedHubs.filter(s=>s.townNew&&s.townChapter===3))townNewBuilding(s);
for(let a of ALDERWICK_DISCOVERIES.filter(a=>a.chapter===3))placeTownDiscovery(a);
for(let s of themedHubs.filter(s=>!s.townNew||s.townPlaced))questNotice(s);
const districts=[{name:'Hearthcross',x:0,z:-2.0},{name:'Scribe’s Quarter',x:-8.5,z:-15.3},{name:'Artisan Row',x:-15.2,z:-1.0},{name:'Willow Green',x:-6.4,z:14.5},{name:'Silverbank',x:10.4,z:-1.5},{name:'Lantern Gardens',x:7.7,z:-16.5},{name:'Rookgate',x:-22,z:10},{name:'Windwhistle Fields',x:-15,z:21},{name:'Starfall Rise',x:7,z:-22}].map(d=>({...d,x:d.x*worldScale,z:d.z*worldScale}));
function districtAt(x,z){return districts.reduce((a,b)=>Math.hypot(x-a.x,z-a.z)<=Math.hypot(x-b.x,z-b.z)?a:b)}
for(let d of districts){for(let side of [-1,1]){let x=d.x+side*2.7,z=d.z+1.9;if(gateFor(x,z)==='alderwick'&&!path(x,z)&&Math.abs(x-riverCenter(z))>riverWidth+.8&&!overlaps(x,z,.8)){bench(x,z);for(let i=0;i<4;i++){let xx=x+side*(.6+i*.22),zz=z+.6;if(!overlaps(xx,zz,.12))flower(xx,zz)}}}}


// Quiet public spaces with an open centre and a low stone ring.
const publicGreens=[];
for(let [name,lx,lz] of [['The Village Common',-2.6,-4.8],['Willow Meadow',-4.0,12.7],['Silverbank Rest',10.2,-4.8]]){
 let p=null;for(let r of [0,2,4,6,9,13,17,22,28,34]){for(let i=0;i<24;i++){let a=i*Math.PI/12,x=lx*worldScale+r*Math.cos(a),z=lz*worldScale+r*Math.sin(a);if(gateFor(x,z)!=='alderwick'||Math.abs(x-riverCenter(z))<riverWidth+3||overlaps(x,z,2.25)||path(x,z)||themedHubs.some(h=>Math.hypot(h.x-x,h.z-z)<3.0)||publicGreens.some(g=>Math.hypot(g.x-x,g.z-z)<9)||[0,1,2,3,4,5,6,7].some(j=>{let xx=x+2.25*Math.cos(j*Math.PI/4),zz=z+2.25*Math.sin(j*Math.PI/4);return gateFor(xx,zz)!=='alderwick'||path(xx,zz)}))continue;p={x,z};break}if(p)break}if(!p)continue;
 let {x,z}=p;publicGreens.push({name,x,z});
 for(let j=0;j<28;j++){let a=j*Math.PI/14,b=(j+1)*Math.PI/14,pt=(r,t)=>{let xx=x+r*Math.cos(t),zz=z+r*Math.sin(t);return [xx,terrain(xx,zz)+.04,zz]};quad(pt(1.7,a),pt(2.0,a),pt(2.0,b),pt(1.7,b),'#b2aa90',1,false)}
 for(let side of [-1,1]){let xx=x+side*2.6,zz=z;if(gateFor(xx,zz)==='alderwick'&&!path(xx,zz)&&!overlaps(xx,zz,.65)&&!themedHubs.some(h=>Math.hypot(h.x-xx,h.z-zz)<2.2))bench(xx,zz,Math.PI/2)}let old=seed;try{for(let side of [-1,1]){let xx=x+side*1.35,zz=z+1.35;if(!townOpen(xx,zz,.26))continue;let k=artisanKit(xx,terrain(xx,zz),zz);k.vessel(0,0,0,.22,.21,'#aa8b6c');for(let j=0;j<5;j++){let a=j*2.4;k.L([0,.17,0],[.14*Math.cos(a),.37,.14*Math.sin(a)],.013,.014,'#6d8950');k.E(.14*Math.cos(a),.38,.14*Math.sin(a),.055,.019,.045,['#d5b29d','#d5ca8f','#b4c5a6'][j%3])}circCollider(xx,zz,.22)}if(name==='The Village Common'&&townOpen(x,z-1.10,.35)){let k=artisanKit(x,terrain(x,z-1.10),z-1.10);k.B(0,0,0,.27,.54,.27,'#9b9987',ARCH.naturalStone);k.B(0,.54,0,.52,.06,.52,'#aeaa94',ARCH.naturalStone);for(let i=0;i<6;i++)for(let j=0;j<6;j++)k.B((i-2.5)*.064,.601,(j-2.5)*.064,.062,.007,.062,(i+j)%2?'#737f70':'#c6b99b',ARCH.inlay);circCollider(x,z-1.10,.26)}artisanStats.props++}finally{seed=old}
}
// A single private cottage instance shared as a world entrance, with per-character interiors.
let homeRoom=null;function buildPlayerHome(){let p=null;for(let [ww,dd] of [[5.4,4.8],[5.0,4.5],[4.8,4.3]]){for(let r of [0,3,6,9,12,16,20,25,30,36]){for(let i=0;i<32;i++){let a=i*Math.PI/16,x=-11*worldScale+r*Math.cos(a),z=5*worldScale+r*Math.sin(a);if(!freeFootprint(x,z,ww,dd,'alderwick')||publicGreens.some(g=>Math.hypot(g.x-x,g.z-z)<5.4)||!townOpen(x,z+dd/2+.95,.42)||themedHubs.some(h=>Math.hypot(h.x-x,h.z-(z+dd/2+.95))<2.8))continue;p={x,z,w:ww,d:dd};break}if(p)break}if(p)break}if(p){cottage(p.x,p.z,p.w,p.d,1);homeRoom=rooms.at(-1);Object.assign(homeRoom,{id:'player-home',name:'Your cottage',type:'player-home',gate:'alderwick'});let y=terrain(p.x,p.z);cub(p.x,y+1.9,p.z+p.d/2+.22,1.10,.32,.07,'#866344');gem(p.x,y+2.06,p.z+p.d/2+.27,.14,.10,.04,'#d2bb7d',8);homeRoom.end=verts.length}else{let r=rooms.find(r=>r.type==='home'&&r.gate==='alderwick'&&r.w>=4.2&&r.d>=3.8);if(r){homeRoom=r;Object.assign(r,{id:'player-home',name:'Your cottage',type:'player-home'})}}}
buildPlayerHome();

function dressLivingProperties(){
 const old=seed;
 try{
 for(const r of rooms){
  if(r.gate!=='alderwick'||r.type==='player-home')continue;
  const {x,z,w,d,type}=r,id=buildingIdentity(x,z,type),side=id%2?1:-1;
  let px=x+side*(w/2+.65),pz=z-d*.28;
  if(!townOpen(px,pz,.40)||path(px,pz)||themedHubs.some(h=>Math.hypot(h.x-px,h.z-pz)<1.4))continue;
  const y=terrain(px,pz);
  // A compact courtyard feature, with collision registered before the spatial index is built.
  if(['herbal','glasshouse','infirmary','home','aviary'].includes(type)){
   archCub(ARCH.stone,px,y,pz,.58,.13,.61,'#979481');archCub(ARCH.soil,px,y+.13,pz,.48,.03,.50,'#75664c');
   for(let j=0;j<5;j++){let a=j*2.39;wildBloom(px+.16*Math.cos(a),pz+.17*Math.sin(a),['#d0b266','#d2a7b3','#e5ddc1'][j%3],a)}
   boxCollider(px,pz,.58,.61);
  }else if(['forge','workshop','brick','salvage','kitchen','laboratory'].includes(type)){
   for(let j=0;j<3;j++)for(let k=0;k<2;k++)archBeam(ARCH.timber,[px-.23,y+.09+j*.12,pz+(k-.5)*.16],[px+.23,y+.09+j*.12,pz+(k-.5)*.16],.11,.12,'#8e7456');
   boxCollider(px,pz,.49,.40);let k=artisanKit(px,y,pz);artisanFood(k,type==='kitchen'?'pot':type==='laboratory'?'vial':type==='brick'?'mini-house':'hammer',.06,.43,0,.92,0);
  }else{
   arch(ARCH.timber,()=>roundMesh(px,y+.23,pz,.23,.26,.23,'#93734e',10,5));
   for(let a of [.08,.32])arch(ARCH.iron,()=>townRing(px,y+a,pz,.215,.239,.045,'#77776c'));
   boxCollider(px,pz,.48,.48);let k=artisanKit(px,y,pz);artisanFood(k,['library','museum','detective','observatory'].includes(type)?'book':'rope',0,.49,0,.86,0);
  }
  // Flat, irregular flagstones beside the courtyard, never across the entrance.
  for(let j=0;j<3;j++){let xx=px,zz=pz+.47+j*.27;if(!townOpen(xx,zz,.13)||path(xx,zz))continue;let yy=terrain(xx,zz);archCub(ARCH.naturalStone,xx,yy+.005,zz,.28,.035,.23,['#a7a08a','#949381','#b3a68e'][j],.13*Math.sin(id+j))}
 }
 }finally{seed=old}
}
dressLivingProperties();
function attachArchitectureCuriosities(){
 const definitions=[['mason-mark',['home','library','museum']],['carved-fox',['inn']],['herb-emblem',['herbal','glasshouse','infirmary']]];
 for(const [id,types] of definitions){
  const a=ALDERWICK_DISCOVERIES.find(d=>d.id===id),r=rooms.find(r=>r.gate==='alderwick'&&types.includes(r.type)&&r.w>1.8);
  if(!a||!r)continue;
  const x=r.x-r.w*.33,z=r.z+r.door*(r.d/2+.13),y=terrain(r.x,r.z)+1.55,zz=z+r.door*.035;
  a.x=x;a.z=z+r.door*.24;a.placed=true;let artisanStart=verts.length;
  archCub(ARCH.stone,x,y,z,.27,.25,.075,'#ada28b');
  if(id==='mason-mark'){archBeam(ARCH.iron,[x-.09,y+.04,zz],[x+.09,y+.21,zz],.025,.025,'#665b48');archBeam(ARCH.iron,[x-.09,y+.21,zz],[x+.09,y+.04,zz],.025,.025,'#665b48')}
  else if(id==='carved-fox'){archTri(ARCH.timber,[x-.10,y+.23,zz],[x-.03,y+.05,zz],[x+.10,y+.23,zz],'#90694e');archCub(ARCH.iron,x-.038,y+.15,zz,.025,.025,.015,'#443f39');archCub(ARCH.iron,x+.038,y+.15,zz,.025,.025,.015,'#443f39')}
  else {archBeam(ARCH.leaf,[x,y+.03,zz],[x,y+.22,zz],.025,.025,'#688454');for(let j=0;j<3;j++)archBeam(ARCH.leaf,[x,y+.07+j*.045,zz],[x+(j%2?-.08:.08),y+.12+j*.045,zz],.025,.025,'#688454')}for(let side of [-1,1])archCub(ARCH.naturalStone,x+side*.12,y+.015,z+r.door*.045,.026,.22,.032,'#bab09b');artisanPreview.set(id,{start:artisanStart,end:verts.length,x,y,z});
 }
}
attachArchitectureCuriosities();artisanStats.curiosities+=ALDERWICK_DISCOVERIES.filter(a=>a.kind==='architecture'&&a.placed).length;

// Light real destinations and street verges, without blocking doors or walking routes.
const lightDestinations=[...themedHubs.filter(s=>!s.townNew||s.townPlaced).map(s=>({x:s.x,z:s.z,gate:s.gate})),...MERCHANTS.map(m=>({x:m.x,z:m.z,gate:m.id})),{x:-1.6*worldScale,z:2.1*worldScale,gate:'alderwick'},...rooms.map(r=>({x:r.x,z:r.z+r.door*(r.d/2+.75),gate:r.gate})),...publicGreens.map(g=>({...g,gate:'alderwick'})),...ALDERWICK_DISCOVERIES.filter(a=>a.placed).map(a=>({x:a.x,z:a.z,gate:gateFor(a.x,a.z)}))];
function lampNear(x,z,range=3.0){return lanterns.some(p=>Math.hypot(p.x-x,p.z-z)<range)}
function goodLamp(x,z,gate){return Math.max(Math.abs(x),Math.abs(z))<WORLD_PLAY_EDGE-.6&&gateFor(x,z)===gate&&Math.abs(x-riverCenter(z))>riverWidth+.65&&!path(x,z)&&!overlaps(x,z,.36)&&Math.hypot(x,z)>1.25&&!lightDestinations.some(p=>Math.hypot(p.x-x,p.z-z)<.95)}
let destinationLamps=0,streetLamps=0;
for(let p of lightDestinations){if(lampNear(p.x,p.z,2.9))continue;let placed=false;for(let r of [1.35,1.8,2.3,2.8]){for(let i=0;i<16;i++){let a=i*Math.PI/8,x=p.x+Math.cos(a)*r,z=p.z+Math.sin(a)*r;if(!goodLamp(x,z,p.gate)||lampNear(x,z,1.7))continue;let before=lanterns.length;lantern(x,z);if(lanterns.length>before){destinationLamps++;placed=true;break}}if(placed)break}}
for(let z=-87;z<=87;z+=2)for(let x=-87;x<=87;x+=2){if(!goodLamp(x,z,gateFor(x,z))||lampNear(x,z,4.7)||![[1,0],[-1,0],[0,1],[0,-1]].some(([dx,dz])=>path(x+dx,z+dz)))continue;let before=lanterns.length;lantern(x,z);if(lanterns.length>before)streetLamps++}
let lampSelection={x:Infinity,z:Infinity,room:null,items:[]};function nearbyLamps(){let center=interior?{x:interior.x,z:interior.z}:pos,room=interior?.id||null;if(room===lampSelection.room&&Math.hypot(center.x-lampSelection.x,center.z-lampSelection.z)<.65)return lampSelection.items;let items=lanterns.filter(p=>Math.hypot(p.x-center.x,p.z-center.z)<22).sort((a,b)=>Math.hypot(a.x-center.x,a.z-center.z)-Math.hypot(b.x-center.x,b.z-center.z)).slice(0,8);lampSelection={x:center.x,z:center.z,room,items};return items}
// River edge dressing stays below the navigation boundary. Original geometry, deterministic.
const bankDressing={rocks:0,reeds:0,lilies:0};
for(let z=-86;z<87;z+=1.75)for(let side of [-1,1]){
 let phase=z*1.83+side*2.7;
 if(Math.sin(z*.29+side*2)+.67*Math.sin(z*.73-side) < -.45)continue;
 let x=riverCenter(z)+side*(riverWidth-.25+.29*Math.sin(phase));
 if(Math.abs(z-bridgeZ)<4.0||onBridge(x,z))continue;
 let palette=['#777c83','#8b8b83','#747d87','#999589'],col=palette[Math.abs(Math.round(z*3+side))%4];
 let rx=.40+.10*Math.sin(phase),ry=.27+.12*Math.cos(phase*1.7),rz=.57+.18*Math.cos(phase);
 sculptRock(x,-.19,z,rx,ry*.78,rz,col,phase);bankDressing.rocks++;
 if(Math.sin(phase*1.31)>.23){sculptRock(x-side*.32,-.21,z+.47,.24,.21,.33,palette[1],phase+2);bankDressing.rocks++}
 if(Math.cos(phase*.92)>.05){for(let j=0;j<5;j++){let angle=j*2.399+phase,xx=x+side*.12+Math.cos(angle)*.14,zz=z+Math.sin(angle)*.18,hh=.24+.29*(.5+.5*Math.sin(j+phase));let tip=[xx+Math.cos(angle)*.14,-.12+hh,zz+Math.sin(angle)*.14];tri([xx-.027,-.13,zz],[xx+.027,-.13,zz],tip,'#83924d',1,false);tri([xx,-.13,zz-.025],[xx,-.13,zz+.025],tip,'#64793c',1,false)}bankDressing.reeds++}
 if(Math.sin(phase*.65)>.73){let xx=x-side*.9,zz=z+.43;for(let j=0;j<9;j++){let t=j*Math.PI/5,u=(j+1)*Math.PI/5;tri([xx,-.142,zz],[xx+.17*Math.cos(t),-.142,zz+.13*Math.sin(t)],[xx+.17*Math.cos(u),-.142,zz+.13*Math.sin(u)],'#577e40',1,false)}bankDressing.lilies++}
}
// Late dressing: never move existing buildings, NPCs, discovery plots or doors.
const artisanDistricts={greens:0,carts:0,farm:0,boats:0,bunting:0,paving:0,signs:0};
const artisanBunting=[];
function artisanClear(x,z,r,gate){if(gateFor(x,z)!==gate||Math.abs(x)>WORLD_PLAY_EDGE-r-.3||Math.abs(z)>WORLD_PLAY_EDGE-r-.3||Math.abs(x-riverCenter(z))<riverWidth+r+.35||overlaps(x,z,r)||path(x,z))return false;
 if(themedHubs.some(s=>Math.hypot(s.x-x,s.z-z)<r+1.2)||MERCHANTS.some(m=>Math.hypot(m.x-x,m.z-z)<r+1.1)||ALDERWICK_DISCOVERIES.some(a=>a.placed&&Math.hypot(a.x-x,a.z-z)<r+1.2))return false;
 for(let j=0;j<8;j++){let a=j*Math.PI/4,u=x+Math.cos(a)*r,v=z+Math.sin(a)*r;if(gateFor(u,v)!==gate||path(u,v))return false}return true}
function artisanFind(x,z,gate,r,avoid=[]){for(let d of [0,1.4,2.7,4.2,6,8.5,12,16,22,28,34])for(let i=0;i<24;i++){let a=i*Math.PI/12,u=x+Math.cos(a)*d,v=z+Math.sin(a)*d;if(artisanClear(u,v,r,gate)&&!avoid.some(o=>Math.hypot(o.x-u,o.z-v)<4.0))return {x:u,z:v}}return null}
function artisanGarden(p,name,style){let {x,z}=p,y=terrain(x,z),k=artisanKit(x,y,z),{B,L,E,Q,ring}=k,r=.69;for(let i=0;i<18;i++){let t=i*Math.PI/9,u=(i+1)*Math.PI/9,at=(a,b)=>{let xx=x+Math.cos(a)*b,zz=z+Math.sin(a)*b;return [xx,terrain(xx,zz)+.023,zz]};archQuad(ARCH.naturalStone,at(t,.77),at(t,1.01),at(u,1.01),at(u,.77),i%2?'#b3aa91':'#989e8c',1,false)}
 if(style===0){B(0,0,0,.26,.56,.26,'#959587',ARCH.naturalStone);B(0,.56,0,.62,.06,.62,'#a9a58f',ARCH.naturalStone);for(let i=0;i<8;i++)for(let j=0;j<8;j++)B((i-3.5)*.064,.623,(j-3.5)*.064,.061,.009,.061,(i+j)%2?'#586e63':'#d6c6a5',ARCH.inlay);for(let j=0;j<4;j++)for(let side of [-1,1]){E((j-1.5)*.11,.66,side*.16,.024,.035,.024,side<0?'#b2b4a1':'#646453')}}
 else if(style===1){B(0,0,0,.51,.15,.51,'#9b9c8b',ARCH.naturalStone);k.vessel(0,.15,0,.29,.27,'#a7977b',ARCH.naturalStone);E(0,.43,0,.23,.015,.23,'#7ba6a1',ARCH.glass);for(let j=0;j<3;j++)artisanAnimals(k,'bird',.23*Math.cos(j*2.1),.43,.23*Math.sin(j*2.1),j*2.1)}
 else{B(0,0,0,.49,.15,.48,'#a39c86',ARCH.naturalStone);B(0,.15,0,.23,.47,.23,'#a39c86',ARCH.naturalStone);E(0,.65,0,.26,.045,.26,'#b3a17b',ARCH.iron);for(let j=0;j<12;j++){let a=j*Math.PI/6;L([.19*Math.cos(a),.69,.19*Math.sin(a)],[.24*Math.cos(a),.69,.24*Math.sin(a)],.010,.010,'#686953',ARCH.iron)}k.T([-.03,.68,0],[.03,.68,0],[0,.91,-.14],'#957b54',ARCH.iron)}
 for(let side of [-1,1]){let xx=x+side*.65,zz=z+.23;if(overlaps(xx,zz,.17))continue;let q=artisanKit(xx,terrain(xx,zz),zz,.78);q.vessel(0,0,0,.20,.18,'#a98362');for(let j=0;j<5;j++){let a=j*2.4;q.L([0,.14,0],[.14*Math.cos(a),.37,.14*Math.sin(a)],.013,.014,'#6d8950');q.E(.14*Math.cos(a),.38,.14*Math.sin(a),.055,.019,.045,['#d5b29d','#d5ca8f','#b4c5a6'][j%3])}circCollider(xx,zz,.16)}
 circCollider(x,z,.34);mapObjects.push({x,z,r:.34,c:'#aab09b'});publicGreens.push({name,x,z});artisanDistricts.greens++}
function artisanCart(p,kind,rot=0){let {x,z}=p,k=artisanKit(x,terrain(x,z),z,.82,rot),{B,L,E,ring}=k;B(0,.38,0,1.16,.10,.65,'#9e7b54');for(let j=0;j<6;j++)B((j-2.5)*.18,.49,0,.17,.035,.61,'#aa8c64');for(let side of [-1,1]){B(0,.51,side*.33,1.15,.19,.04,'#8e6e4b');for(let j=0;j<2;j++)B((j-.5)*.72,.39,side*.34,.05,.33,.06,'#6e563e');let a=side*.39;E(0,.28,a,.24,.24,.045,'#83694b');ring(0,.28,a,.24,.037,'#71776d','xy',18);for(let i=0;i<8;i++){let t=i*Math.PI/4;L([0,.28,a],[.21*Math.cos(t),.28+.21*Math.sin(t),a],.027,.023,'#b29a71')}L([-.46,.41,a],[-.83,.56,a],.045,.055,'#896849')}artisanCrate(k,-.28,.53,0,.39,.45,.24);artisanFood(k,kind,.27,.54,0,1.75,1);boxCollider(x,z,.98,.69);mapObjects.push({x,z,w:.98,d:.69,c:'#9c805d'});artisanDistricts.carts++}
function artisanFarmProps(){let gate='barleyfield',p=artisanFind(7.5*worldScale,11.9*worldScale,gate,.42);if(!p)p=artisanFind(10.7*worldScale,8.1*worldScale,gate,.42);if(p){let k=artisanKit(p.x,terrain(p.x,p.z),p.z),{B,L,E,T}=k;L([0,0,0],[0,1.86,0],.07,.07,'#92764e');L([-.54,1.34,0],[.54,1.34,0],.065,.065,'#a38c64');B(0,.84,0,.39,.48,.18,'#8a8068',ARCH.inlay);E(0,1.51,0,.14,.17,.135,'#beaa79');B(0,1.65,0,.45,.045,.35,'#b49a62');E(0,1.73,0,.14,.12,.14,'#b9a06a');for(let side of [-1,1])for(let j=0;j<5;j++)L([side*.36,1.34,0],[side*(.56+.04*Math.sin(j)),1.18+j*.04,.025*Math.cos(j)],.016,.016,'#bca269');circCollider(p.x,p.z,.12);artisanDistricts.farm++}let q=artisanFind(10.4*worldScale,12.4*worldScale,gate,.75,p?[p]:[]);if(q){artisanCart(q,'sack',.1);artisanDistricts.farm++}}
function artisanBoat(x,z,rot){let k=artisanKit(x,-.11,z,1,rot),{B,L,Q,T}=k;const point=(i,side,h)=>{let t=i/12,u=-.85+1.7*t,ww=.30*Math.sin(Math.PI*t)+.018;return [side*ww*(h===0?.45:1),h===0?-.11:.15+.09*Math.abs(t-.5)*2,u]};for(let side of [-1,1])for(let i=0;i<12;i++){let a=point(i,side,0),b=point(i+1,side,0),c=point(i+1,side,1),d=point(i,side,1);Q(a,b,c,d,i%2?'#9c7d54':'#886c49',ARCH.timber);L(d,c,.035,.038,'#b59a6e');let aa=point(i,-1,0),bb=point(i,1,0),cc=point(i+1,1,0),dd=point(i+1,-1,0);if(side===1)Q(aa,bb,cc,dd,'#7b6447',ARCH.timber)}for(let zz of [-.40,0,.40])B(0,.085,zz,.47,.045,.12,'#b09165');L([-.22,.19,-.45],[.26,.19,.51],.037,.037,'#ad8b59');B(.26,.17,.54,.10,.04,.22,'#ac8c63',ARCH.timber,.45);artisanDistricts.boats++}
function artisanDistrictDressing(){const old=seed;try{
 // Actual compact public gardens, placed after the entire original village layout.
 for(let [name,lx,lz,style] of [['The Village Common',-2.6,-4.8,0],['Willow Meadow',-4.0,12.7,1],['Silverbank Rest',10.2,-4.8,2]]){if(publicGreens.some(g=>g.name===name))continue;let p=artisanFind(lx*worldScale,lz*worldScale,'alderwick',1.05,publicGreens);if(!p)p=artisanFind(lx*worldScale,lz*worldScale,'alderwick',.84,publicGreens);if(p)artisanGarden(p,name,style)}
 let stands=artisanSites.filter(a=>a.kind==='awning'&&a.pre).map(a=>({...a,x:a.x*worldScale,z:a.z*worldScale})).sort((a,b)=>a.x-b.x);
 for(let a of stands){let gate=gateFor(a.x,a.z);for(let i=-3;i<=3;i++)for(let j=0;j<4;j++){let x=a.x+i*.25,z=a.z+a.d*.55+.12+j*.23;if(gateFor(x,z)!==gate||Math.abs(x-riverCenter(z))<riverWidth+.25||overlaps(x,z,.10)||path(x,z))continue;let p=(u,v)=>[u,terrain(u,v)+.024,v];archQuad(ARCH.naturalStone,p(x-.115,z-.102),p(x+.115,z-.102),p(x+.115,z+.102),p(x-.115,z+.102),['#b4aa92','#9e9c8d','#a9a38e'][(i+j+9)%3],1,false);artisanDistricts.paving++}}
 for(let i=1;i<stands.length;i++){let a=stands[i-1],b=stands[i],ax=a.x+a.w*.43,bx=b.x-b.w*.43,z=a.z;if(gateFor(ax,z)!==gateFor(bx,z)||Math.abs(ax-riverCenter(z))<riverWidth||Math.abs(bx-riverCenter(z))<riverWidth||Math.sign(ax-riverCenter(z))!==Math.sign(bx-riverCenter(z)))continue;let ay=a.y+a.roof+.34,by=b.y+b.roof+.34;archBeam(ARCH.timber,[ax,a.y+a.roof-.05,z],[ax,ay,z],.05,.05,'#8c704d');archBeam(ARCH.timber,[bx,b.y+b.roof-.05,z],[bx,by,z],.05,.05,'#8c704d');artisanBunting.push({ax,bx,z,ay,by});artisanDistricts.bunting++}
 let market=MERCHANTS.find(m=>m.id==='market');if(market){let p=artisanFind(market.x-3,market.z+2,'market',.85);if(p)artisanCart(p,'sack',0)}
 artisanFarmProps();
 for(let z of [7.6*worldScale,-13.1*worldScale,21.5*worldScale]){if(Math.abs(z-bridgeZ)<4)continue;let x=riverCenter(z)+riverWidth*.45;artisanBoat(x,z,.10*Math.sin(z))}
 for(let g of accessGates){let gate=g[0],x=g[1],z=g[2],side=gate==='eastmere'||gate==='briarwood'?1:-1;let p=artisanFind(x+side*2,z+2,gate,.23);if(!p)continue;let k=artisanKit(p.x,terrain(p.x,p.z),p.z);k.B(0,0,0,.085,1.38,.085,'#806447');k.B(0,1.20,0,.69,.19,.07,'#a48560');k.T([.34,1.20,.04],[.49,1.30,.04],[.34,1.39,.04],'#a48560');artisanLettering(k,({alderwick:'TOWN',market:'MARKET',greywatch:'KEEP',frostpine:'FROST',mossfen:'MOSSFEN',briarwood:'WOOD',eastmere:'EASTMERE',barleyfield:'FARMS',brickwright:'WORKS'})[gate]||'ROAD',0,1.24,.043,.61,.10,'#504634');circCollider(p.x,p.z,.075);artisanDistricts.signs++}
 }finally{seed=old}}
function artisanBuntingMotion(t){if(interior)return;let wind=audioPrefs().reduce?0:Math.min(1.7,.3+climate.wind/24);for(let a of artisanBunting){if(Math.hypot(pos.x-(a.ax+a.bx)/2,pos.z-a.z)>18)continue;let k=artisanKit(0,0,0),p=u=>[a.ax+(a.bx-a.ax)*u,a.ay+(a.by-a.ay)*u-.13*Math.sin(u*Math.PI),a.z];for(let j=0;j<12;j++){let u=j/12,v=(j+1)/12;k.L(p(u),p(v),.014,.014,'#a48e65');if(j%2===0){let A=p(u+.01),B=p(v-.01),x=(A[0]+B[0])/2,y=(A[1]+B[1])/2-.20,z=a.z+wind*.07*Math.sin(t*2.6+j);k.T(A,B,[x,y,z],['#ab735b','#7b9185','#d0b779'][j%3])}}}}

artisanDistrictDressing();
// Connect doors to existing streets only where a clear, same-region route exists.
function connectGroundLinks(){
 for(let r of rooms){
  const ax=r.x,az=r.z+r.door*(r.d/2+.39);
  if(trailDistance(ax/worldScale,az/worldScale)*worldScale<.12)continue;
  let best=null;for(let length of [1.4,2.4,3.8,5.5,7.5,10,13]){
   for(let j=0;j<24;j++){
    let a=j*Math.PI/12,bx=ax+Math.cos(a)*length,bz=az+Math.sin(a)*length;
    if((bz-az)*r.door<-.12||trailDistance(bx/worldScale,bz/worldScale)*worldScale>-.05)continue;
    let clear=true;for(let t=.12;t<=1;t+=.085){let x=ax+(bx-ax)*t,z=az+(bz-az)*t;if(gateFor(x,z)!==r.gate||Math.abs(x-riverCenter(z))<riverWidth+.4||overlaps(x,z,.19)){clear=false;break}}
    if(clear){best={ax,az,bx,bz,width:.43,cobble:['inn','library','museum','guild'].includes(r.type)?1:0,minX:Math.min(ax,bx)-1.1,maxX:Math.max(ax,bx)+1.1,minZ:Math.min(az,bz)-1.1,maxZ:Math.max(az,bz)+1.1};break}
   }if(best)break;
  }if(best)groundLinks.push(best)
 }
}
connectGroundLinks();

seed=savedHubSeed;
collisionIndex=new Map();for(let o of solid){let rx=o.r??o.w,rz=o.r??o.d;for(let x=Math.floor((o.x-rx-.6)/4);x<=Math.floor((o.x+rx+.6)/4);x++)for(let z=Math.floor((o.z-rz-.6)/4);z<=Math.floor((o.z+rz+.6)/4);z++){let k=x+','+z;if(!collisionIndex.has(k))collisionIndex.set(k,[]);collisionIndex.get(k).push(o)}}


// Limited CPU ray-traced ambient occlusion: short hemispherical rays against
// conservative collision-proxy boxes. This is a baked ground effect, not path tracing.
function proxyRayHit(o,x,y,z,dx,dy,dz,maxDist){let rx=o.r??o.w,rz=o.r??o.d,base=terrain(o.x,o.z),height=o.r!==undefined?Math.min(3.2,Math.max(.35,o.r*4)):Math.min(4,Math.max(.45,Math.min(rx,rz)*2.1));let lo=.06,hi=maxDist;for(let [p,d,min,max] of [[x,dx,o.x-rx,o.x+rx],[y,dy,base,base+height],[z,dz,o.z-rz,o.z+rz]]){if(Math.abs(d)<1e-6){if(p<min||p>max)return false;continue}let a=(min-p)/d,b=(max-p)/d;if(a>b)[a,b]=[b,a];lo=Math.max(lo,a);hi=Math.min(hi,b);if(lo>hi)return false}return hi>=lo}
const aoGrid=new Map(),aoMemo=new Map();
for(let o of solid){let r=o.r??Math.max(o.w,o.d);for(let z=Math.floor((o.z-r-3.5)/4);z<=Math.floor((o.z+r+3.5)/4);z++)for(let x=Math.floor((o.x-r-3.5)/4);x<=Math.floor((o.x+r+3.5)/4);x++){let k=x+','+z;if(!aoGrid.has(k))aoGrid.set(k,[]);aoGrid.get(k).push(o)}}
function groundAO(x,z){let tx=Math.floor(x*2),tz=Math.floor(z*2),key=tx+','+tz;if(aoMemo.has(key))return aoMemo.get(key);let xx=(tx+.5)/2,zz=(tz+.5)/2,obs=aoGrid.get(Math.floor(xx/4)+','+Math.floor(zz/4))||[],y=terrain(xx,zz)+.08,hit=0;if(obs.length)for(let i=0;i<8;i++){let a=i*Math.PI/4+.21,dx=Math.cos(a)*.89,dz=Math.sin(a)*.89,dy=.456;if(obs.some(o=>proxyRayHit(o,xx,y,zz,dx,dy,dz,3.2)))hit++}let f=1-.25*hit/8;aoMemo.set(key,f);return f}

function allowed(x,z){if(interior)return indoorAllowed(interior,x,z);return worldWalkable(x,z)}
function safeWorldPosition(p){if(allowed(p.x,p.z))return p;for(let r of [.6,1.2,2,3,4,6])for(let i=0;i<16;i++){let x=p.x+Math.cos(i*Math.PI/8)*r,z=p.z+Math.sin(i*Math.PI/8)*r;if(allowed(x,z))return {x,z}}return {x:0,z:0}}
pos=safeWorldPosition(pos);camera={...pos};
const vertex='attribute vec3 aPos;attribute vec3 aColor;uniform mat4 uViewProj;uniform vec3 uCamera;varying vec3 vColor;varying float vDist;varying vec3 vWorld;void main(){gl_Position=uViewProj*vec4(aPos,1.0);vColor=aColor;vDist=distance(aPos,uCamera);vWorld=aPos;}';
const fragment='precision mediump float;varying vec3 vColor;varying float vDist;varying vec3 vWorld;uniform float uTime;uniform float uDay;uniform vec3 uLamps[8];float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*4375.58);}float noise(vec2 p){vec2 i=floor(p),f=fract(p);vec2 u=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),u.x),u.y);}void main(){vec3 col=vColor;float grass=step(col.r*1.1,col.g)*step(col.b*1.3,col.g);float water=step(col.r*1.24,col.b)*step(col.g*0.92,col.b)*step(vWorld.y,0.0);float n1=noise(vWorld.xz*4.4+vWorld.y*vec2(2.1,3.8));float n2=noise(vWorld.xz*24.0+vWorld.y*9.7);float n3=noise(vWorld.xz*.32);float tex=(n1-.5)*.105+(n2-.5)*.053;float broad=(n3-.5)*.20;float stone=1.0-step(.16,max(max(abs(col.r-col.g),abs(col.g-col.b)),abs(col.r-col.b)));float mortar=smoothstep(.70,.96,noise(vWorld.xz*12.0+vWorld.y*vec2(7.0,17.0)));col*=1.0+tex+grass*broad-stone*mortar*.055;col=mix(col,col*vec3(1.06,1.04,.94),grass*.31);if(water>.5){float ripple=sin(vWorld.x*11.0+vWorld.z*7.0+noise(vWorld.xz*2.0)*3.0+uTime*1.35)*.027;float shimmer=smoothstep(.72,.99,noise(vWorld.xz*5.0+vec2(uTime*.09,-uTime*.05)))*.045;col+=vec3(ripple*.72+shimmer,ripple+shimmer,ripple+shimmer);}float glow=0.0;for(int i=0;i<8;i++){float d=length(vWorld-uLamps[i]);glow+=pow(max(0.0,1.0-d/5.6),2.0)*2.1;}float night=1.0-uDay;col=col*mix(vec3(.29,.37,.53),vec3(1.0),uDay)+col*vec3(1.0,.73,.38)*min(1.15,glow)*night;float fog=smoothstep(24.0,68.0,vDist);col=mix(col,mix(vec3(.065,.092,.16),vec3(.63,.69,.52),uDay),fog*.76);col=pow(max(col,vec3(0.0)),vec3(.94,.94,.96));gl_FragColor=vec4(col,1.0);}';
function shader(type,src){let s=gl.createShader(type);gl.shaderSource(s,src);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s));return s}
let program=gl.createProgram();gl.attachShader(program,shader(gl.VERTEX_SHADER,vertex));gl.attachShader(program,shader(gl.FRAGMENT_SHADER,fragment));gl.linkProgram(program);if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));gl.useProgram(program);
const uTime=gl.getUniformLocation(program,'uTime'),uDay=gl.getUniformLocation(program,'uDay'),uLamps=gl.getUniformLocation(program,'uLamps[0]');const classicLampData=new Float32Array(24);const aPos=gl.getAttribLocation(program,'aPos'),aColor=gl.getAttribLocation(program,'aColor'),uVP=gl.getUniformLocation(program,'uViewProj'),uCam=gl.getUniformLocation(program,'uCamera');
function buffer(arr,usage){let b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(arr),usage);return b}
const staticBuf=buffer(verts,gl.STATIC_DRAW),staticCount=verts.length/6,dynBuf=gl.createBuffer();
function bind(b){gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.enableVertexAttribArray(aPos);gl.vertexAttribPointer(aPos,3,gl.FLOAT,false,24,0);gl.enableVertexAttribArray(aColor);gl.vertexAttribPointer(aColor,3,gl.FLOAT,false,24,12)}
gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);gl.clearColor(.47,.56,.32,1);
function lookAt(eye,target){let z=unit(vsub(eye,target)),x=unit(cross([0,1,0],z)),y=cross(z,x);return new Float32Array([x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,eye),-dot(y,eye),-dot(z,eye),1])}
function perspective(fov,a,n,f){let q=1/Math.tan(fov/2),nf=1/(n-f);return new Float32Array([q/a,0,0,0,0,q,0,0,0,0,(f+n)*nf,-1,0,0,2*f*n*nf,0])}
function mult(a,b){let o=new Float32Array(16);for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let i=0;i<4;i++)o[c*4+r]+=a[i*4+r]*b[c*4+i];return o}
let dynamic=[];

const NPCS=[...QUEST_SITES.map((s,i)=>({id:'q'+i,s,kind:'quest',x:s.x,z:s.z,gate:s.gate,info:questKeeper(s),equip:{head:questKeeper(s)[4],body:questKeeper(s)[5],feet:'Leather boots'}})),...MERCHANTS.map((m,i)=>({id:'m'+i,m,kind:'merchant',x:m.x,z:m.z,gate:m.id,info:[...merchantKeeper(m),'',m.c],equip:{body:'Canvas work vest',feet:'Leather boots'}})),{id:'steward',kind:'steward',x:-1.6*worldScale,z:2.1*worldScale,gate:'alderwick',info:['Alden','Village steward','','#8b7954'],equip:{head:"Wayfarer's hood",body:'Canvas work vest',feet:'Leather boots'}}];

// The same traveller appears under different names as the campaign advances.
if(window.irlLoreEngine){for(const [i,t] of window.irlLoreEngine.C.travellers.entries()){let anchor=QUEST_SITES.find(s=>s.storyGate===t[0]);if(!anchor)continue;let p=null;for(let rad of [2.4,3.2,4.4,5.6]){for(let j=0;j<16;j++){let a=j*Math.PI/8,x=anchor.x+Math.cos(a)*rad,z=anchor.z+Math.sin(a)*rad;if(gateFor(x,z)===anchor.gate&&!overlaps(x,z,.55)&&Math.abs(x-riverCenter(z))>riverWidth+.6&&!themedHubs.some(h=>Math.hypot(x-h.x,z-h.z)<1.6)){p={x,z};break}}if(p)break}if(p)NPCS.push({id:'lore-traveller-'+i,kind:'lore-traveller',loreAct:i,gate:anchor.gate,...p,info:[t[1],'Mysterious traveller',t[3],'#b49361'],equip:{head:"Wayfarer's hood",body:"Harbour master's coat",weapon:"Traveler's walking staff",feet:'Leather boots'}})}}
const portraitCache=new Map();
window.irlNpcPortrait=function(a){try{let n=a?.site?NPCS.find(n=>n.kind==='quest'&&n.s===a.site):a?.merchant?NPCS.find(n=>n.kind==='merchant'&&n.m===a.merchant):NPCS.find(n=>n.info[0]===a?.name&&npcVisible(n));if(!n)return '';let modular=window.irlModularNpcPortrait?.(n);if(modular)return modular;let key=(n.kind==='quest'?'hub:'+n.s.hub:n.id)+'|'+JSON.stringify(n.equip);if(portraitCache.has(key))return portraitCache.get(key);let oldDest=dest,oldSeed=seed,oldTick=sceneTick,oldBlend=walkBlend,arr;try{dest=[];sceneTick=0;walkBlend=0;appendHuman({x:0,z:0},0,0,false,false,{equip:n.equip},n,true);arr=dest}finally{dest=oldDest;seed=oldSeed;sceneTick=oldTick;walkBlend=oldBlend}let ground=terrain(0,0),shape=Math.abs(Math.round(n.x*13+n.z*7))%7,stature=.92+shape*.025,build=.84+shape*.035,canvas=document.createElement('canvas');canvas.width=240;canvas.height=256;let ctx=canvas.getContext('2d');if(!ctx)return '';let bg=ctx.createRadialGradient(120,98,8,120,128,160);bg.addColorStop(0,'#556763');bg.addColorStop(1,'#192b30');ctx.fillStyle=bg;ctx.fillRect(0,0,240,256);let faces=[],yaw=.22,tilt=.03,co=Math.cos(yaw),si=Math.sin(yaw),ct=Math.cos(tilt),st=Math.sin(tilt);function proj(x,y,z){let xx=x*co-z*si,zz=x*si+z*co,yy=y-ground,dy=yy*ct-zz*st;return [120-xx*330/build,119-(dy-1.68*stature)*330/stature,yy*st+zz*ct]}for(let i=0;i<arr.length;i+=18){if(Math.max(arr[i+1],arr[i+7],arr[i+13])<ground+.95*stature)continue;let p=[proj(arr[i],arr[i+1],arr[i+2]),proj(arr[i+6],arr[i+7],arr[i+8]),proj(arr[i+12],arr[i+13],arr[i+14])],z=(p[0][2]+p[1][2]+p[2][2])/3,col=arr.slice(i+3,i+6).map(v=>Math.max(0,Math.min(255,Math.round(v*280))));faces.push({p,z,col})}faces.sort((a,b)=>a.z-b.z);for(let {p,col} of faces){ctx.beginPath();ctx.moveTo(p[0][0],p[0][1]);ctx.lineTo(p[1][0],p[1][1]);ctx.lineTo(p[2][0],p[2][1]);ctx.closePath();ctx.fillStyle='rgb('+col.join(',')+')';ctx.fill();ctx.strokeStyle=ctx.fillStyle;ctx.lineWidth=.55;ctx.stroke()}let url=canvas.toDataURL('image/png');portraitCache.set(key,url);if(portraitCache.size>100)portraitCache.delete(portraitCache.keys().next().value);return url}catch(e){console.warn('NPC portrait fallback',e);return ''}};

const tavernRoom=rooms.find(r=>r.id==='fox-fig');
if(tavernRoom)for(let hub of [...new Set(TAVERN_VISITS.flat())]){let original=NPCS.find(n=>n.kind==='quest'&&n.s.hub===hub);if(original)NPCS.push({...original,id:'tavern:'+hub,kind:'tavern-guest',hub,x:tavernRoom.x,z:tavernRoom.z,gate:'alderwick'})}
function tavernGuestPosition(n){let r=interior;if(!r||r.id!=='fox-fig'||r.floorIndex>0||r.w<4.5)return null;let i=tavernSchedule().visitors.indexOf(n.hub);if(i<0)return null;let positions=[[-r.w*.30,r.d*.19],[r.w*.30,-r.d*.14]];let [u,v]=positions[i]||[0,1];if(r.plan){let p=window.irlInteriorPlan.safe(r.plan,u,v);u=p.x;v=p.z}return {x:r.x+u,z:r.z+v}}
const npcLabels=new Map(),npcPositions=new Map();let sceneTick=0,walkBlend=0,celebrateUntil=0,celebrateKind='',lastFoot=-1;
function npcVisible(n){if(n.kind==='lore-traveller')return !interior&&regionUnlocked(n.gate)&&window.irlLoreUI?.chapter()===n.loreAct;if(n.kind==='tavern-guest')return interior?.id==='fox-fig'&&tavernSchedule().visitors.includes(n.hub)&&!!tavernGuestPosition(n);return (!interior||!interior.floorIndex&&n.kind==='quest'&&n.s.hub===interior.id)&&regionUnlocked(n.gate)&&(n.kind!=='quest'||hubNPCVisible(n.s))}
function npcPosition(n){if(n.kind==='tavern-guest')return tavernGuestPosition(n)||{x:n.x,z:n.z};if(interior&&n.kind==='quest'&&n.s.hub===interior.id){let r=interior;return r.plan?{x:r.x+r.plan.npc.x,z:r.z+r.plan.npc.z}:{x:r.x+r.w*.22,z:r.z-r.d*.25}}let p=npcPositions.get(n.kind==='quest'?'hub:'+n.s.hub:n.id);if(p)return p;for(let [dx,dz] of [[.55,.65],[-.65,.55],[.75,-.4],[-.7,-.45],[0,0]]){let x=n.x+dx,z=n.z+dz;if(gateFor(x,z)===n.gate&&allowed(x,z)){p={x,z};break}}p=p||{x:n.x,z:n.z};if(npcVisible(n))npcPositions.set(n.kind==='quest'?'hub:'+n.s.hub:n.id,p);return p}
function npcHeading(n,p){let d=Math.hypot(pos.x-p.x,pos.z-p.z);if(d>3.1&&interior?.plan?.activity&&n.kind==='quest'){let a=interior.plan.activity;return Math.atan2(-(interior.x+a.x-p.x),interior.z+a.z-p.z)}return d<5?Math.atan2(-(pos.x-p.x),pos.z-p.z):.35+Math.sin(sceneTick*.001+n.x)*.17}

function showNPC(n){if(n.kind==='lore-traveller'){if(!npcVisible(n)||Math.hypot(pos.x-npcPosition(n).x,pos.z-npcPosition(n).z)>3.6){toast('Walk closer to the traveller.');return}keys.clear();window.irlLoreUI?.traveller(n.loreAct);return}if(n.kind==='tavern-guest'){if(!npcVisible(n))return;let p=npcPosition(n);if(Math.hypot(pos.x-p.x,pos.z-p.z)>3.6){toast('Walk closer to '+n.info[0]+'.');return}keys.clear();showTavernVisitor(n.hub);return}if(n.kind==='quest'){let s=hubQuest(n.s);if(s)n=NPCS.find(v=>v.kind==='quest'&&v.s===s)||n}let p=npcPosition(n);if((!npcVisible(n)&&n.kind!=='quest')||(!interior&&gateFor(pos.x,pos.z)!==n.gate)||Math.hypot(pos.x-p.x,pos.z-p.z)>3.6){toast('Walk closer to '+n.info[0]+'.');return}keys.clear();if(n.kind==='quest'){rememberNPC('hub:'+n.s.hub);if(n.s.hub==='fox-fig')showTavern();else showQuestDialogue(n.s)}else if(n.kind==='merchant'){rememberNPC(n.id);showMerchantDialogue(n.m)}else{rememberNPC(n.id);showSteward()}}

function updateNPCLabels(){let seen=new Set(),ww=world.clientWidth,hh=world.clientHeight;for(let n of NPCS){if((!interior&&Math.hypot(pos.x-n.x,pos.z-n.z)>=10)||!npcVisible(n)||!knownNPC(n))continue;let p=npcPosition(n),dist=Math.hypot(pos.x-p.x,pos.z-p.z),xy=dist<8.5&&vp&&projectPoint(p.x,h(p.x,p.z)+2.12,p.z);if(!xy)continue;let id=n.kind==='quest'?'hub:'+n.s.hub:n.id,b=npcLabels.get(id);if(!b){b=document.createElement('button');b.type='button';b.className='npc-label';world.append(b);npcLabels.set(id,b)}if(b.dataset.host!==n.id){b.dataset.host=n.id;b.onclick=()=>showNPC(n);b.textContent=n.info[0];b.title=n.info[1]}b.hidden=false;pinAt(b,xy);b.classList.toggle('near',dist<3.6);seen.add(id)}for(let [id,b] of npcLabels)if(!seen.has(id))b.hidden=true}

window.irlCelebrate=kind=>{celebrateKind=kind;celebrateUntil=performance.now()+2200;if(artPrefs67?.cinematics&&!audioPrefs().reduce&&!combatWorld?.active()&&!photo67?.active)artCelebration67=performance.now();force=true};
function celebrationMesh(){if(sceneTick>=celebrateUntil||audioPrefs().reduce)return;let elapsed=1-(celebrateUntil-sceneTick)/2200,rr=.35+elapsed*.8,col=celebrateKind==='quest'?'#f0c45f':celebrateKind==='unlock'?'#a7d2ab':'#e0c47e';for(let i=0;i<14;i++){let a=i*6.283/14+elapsed*2.7,x=pos.x+Math.cos(a)*rr,z=pos.z+Math.sin(a)*rr,y=h(pos.x,pos.z)+.18+elapsed*2.05+(i%3)*.10;gem(x,y,z,.035,.060,.035,col,5)}}
function soundFootContact(x=pos.x,z=pos.z){
 if(!walking)return;
 const cave=Math.abs(pos.x)<1.15*worldScale&&Math.abs(pos.z-12.5*worldScale)<1.65*worldScale,road=roadInfo(x,z),g=gateFor(x,z),bank=Math.abs(x-riverCenter(z))-riverWidth;
 const kind=interior?(interior.plan?(Math.abs(x-interior.x)<Math.min(interior.w*.16,1.65)&&Math.abs(z-interior.z-interior.d*.18)<Math.min(interior.d*.17,1.7)?'carpet':interior.plan.material==='wood'?'wood':interior.plan.material==='tile'?'tile':'stone'):['forge','workshop','brick','keep'].includes(interior.type)?'stone':/home/.test(interior.type)?'wood':'interior'):
 onBridge(x,z)?'bridge':cave?'cave':bank<.7?'wet':road.distance<0?(road.cobble>.5?'stone':climate.rain>.15?'mud':'gravel'):/tide|eastmere/.test(g)?'sand':/briar|amber/.test(g)?'leaves':/mossfen/.test(g)&&climate.rain>.08?'mud':/greywatch|crown|frost/.test(g)?'gravel':climate.rain>.15?'wet':'grass';
 if(audioPrefs().steps)worldAudio.step(kind,run);
 if(!interior&&!audioPrefs().reduce)window.irlTerrainStep?.(x,z,heading,kind,run)
}
function proceduralFootContact(){
 const beat=walking?Math.floor(phase/Math.PI):-1;
 if(lastFoot>=0&&beat>=0&&beat!==lastFoot)soundFootContact();
 lastFoot=beat;
}
function animateLife(){walkBlend+=(Number(walking)-walkBlend)*.2;if(Math.abs(walkBlend-Number(walking))<.015)walkBlend=Number(walking);}


function appendHuman(pos,heading,phase,walking,run,state,npc=null,projectedShadow=false,parts=null){
  seed=267;let partStart=0;
  const mesh={projectedShadow,h:projectedShadow?terrain:h,tri,quad,cub,roundedTaper,beam,roundLimb,gem,roundMesh,walkBlend,sceneTick,
    beginPart:parts?()=>{partStart=dest.length}:undefined,endPart:parts?id=>{parts[id]=dest.slice(partStart)}:undefined,capturePart:parts?(id,a,b)=>{parts[id]=dest.slice(a,b)}:undefined,
    beginHead:()=>dest.length,
    endHead:(start,p,pivot)=>{for(let i=start;i<dest.length;i+=6){
      dest[i]=p.x+(dest[i]-p.x)*.78;
      dest[i+1]=pivot+(dest[i+1]-pivot)*.79;
      dest[i+2]=p.z+(dest[i+2]-p.z)*.78;
    }}};
  drawEldervaleAdventurer(mesh,pos,heading,phase,walking,run,state,npc);
}

const climate={code:null,cloud:35,wind:9,temp:null,rain:0,sunrise:null,sunset:null,last:0};
const weatherLabel=document.createElement('div');weatherLabel.className='weather-hud';world.append(weatherLabel);
const precip=document.createElement('canvas');precip.className='weather-overlay';world.append(precip);const pc=precip.getContext('2d');
const weatherURL='https://api.open-meteo.com/v1/forecast?latitude=41.1579&longitude=-8.6291&current=temperature_2m,weather_code,cloud_cover,precipitation,wind_speed_10m,wind_direction_10m&daily=sunrise,sunset&timezone=Europe%2FLisbon&forecast_days=1';
try{let v=JSON.parse(localStorage.getItem('eldervale-porto-weather'));if(v&&Number.isFinite(v.code)&&Number.isFinite(v.last))Object.assign(climate,v)}catch(e){}
let fetchingWeather=false;
async function fetchWeather(){if(fetchingWeather)return;fetchingWeather=true;let ctrl=new AbortController(),timeout=setTimeout(()=>ctrl.abort(),9000);try{let r=await fetch(weatherURL,{signal:ctrl.signal});if(!r.ok)throw Error('Weather unavailable');let j=await r.json(),c=j.current;if(!Number.isFinite(c.weather_code))throw Error('Invalid weather');Object.assign(climate,{code:c.weather_code,cloud:c.cloud_cover??35,bearing:c.wind_direction_10m??235,wind:c.wind_speed_10m??9,temp:c.temperature_2m,rain:c.precipitation??0,sunrise:j.daily.sunrise[0],sunset:j.daily.sunset[0],last:Date.now()});localStorage.setItem('eldervale-porto-weather',JSON.stringify(climate));force=true}catch(e){console.info('Porto weather unavailable; clock and cached weather retained')}finally{clearTimeout(timeout);fetchingWeather=false}}
const clockFormat=new Intl.DateTimeFormat('en-GB',{timeZone:'Europe/Lisbon',year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',second:'2-digit',hourCycle:'h23'});
function solar(d=new Date()){let a=Object.fromEntries(clockFormat.formatToParts(d).map(x=>[x.type,x.value])),hour=+a.hour+ +a.minute/60+ +a.second/3600,date=a.year+'-'+a.month+'-'+a.day,n=(Date.UTC(+a.year,+a.month-1,+a.day)-Date.UTC(+a.year,0,1))/86400000,decl=.409*Math.sin(2*Math.PI*(n-80)/365),lat=41.1579*Math.PI/180,half=Math.acos(clamp(-Math.tan(lat)*Math.tan(decl),-1,1))*12/Math.PI,offset=(hour-(d.getUTCHours()+d.getUTCMinutes()/60)+24)%24,mid=12.575+(offset>.5&&offset<1.5?1:0),rise=mid-half,set=mid+half,parse=s=>+s.slice(11,13)+ +s.slice(14,16)/60;if(climate.sunrise?.startsWith(date)&&climate.sunset?.startsWith(date)){rise=parse(climate.sunrise);set=parse(climate.sunset)}let daylight=clamp(Math.min((hour-rise+.60)/1.20,(set+.60-hour)/1.20),0,1),progress=clamp((hour-rise)/(set-rise),0,1),height=Math.max(.08,Math.sin(progress*Math.PI));return {label:a.hour+':'+a.minute,daylight,progress,height,golden:daylight*Math.max(0,1-height*2.7)}}
function weatherName(c){return c==null?'Weather unavailable':c===0?'Clear':c<=2?'Partly cloudy':c===3?'Overcast':c<=48?'Fog':c<=57?'Drizzle':c<=67?'Rain':c<=77?'Snow':c<=82?'Showers':c<=86?'Snow showers':'Thunderstorm'}
let climateState=solar(),lastWeatherPaint=-1000;let lastPrecip=-100;function updateClimate(t){if(t-lastWeatherPaint>1000){lastWeatherPaint=t;climateState=solar();weatherLabel.textContent='Porto '+climateState.label+' · '+weatherName(climate.code)+(climate.temp!=null?' · '+Math.round(climate.temp)+'°C':'')+(climate.last&&Date.now()-climate.last>3600000?' · cached':'');weatherLabel.title='Weather: Open-Meteo · Europe/Lisbon'}if(!pc||t-lastPrecip<33)return;lastPrecip=t;let code=climate.code,rain=code!==null&&((code>=51&&code<=67)||(code>=80&&code<=82)||code>=95),snow=code!==null&&(code>=71&&code<=77||code>=85&&code<=86);if(interior||audioPrefs().reduce||!rain&&!snow){if(precip.width>1){precip.width=1;precip.height=1}return}let r=world.getBoundingClientRect(),ww=Math.max(1,Math.round(r.width)),hh=Math.max(1,Math.round(r.height));if(precip.width!==ww||precip.height!==hh){precip.width=ww;precip.height=hh}pc.clearRect(0,0,ww,hh);pc.strokeStyle='rgba(194,215,230,.32)';pc.fillStyle='rgba(235,241,245,.75)';let count=snow?55:Math.min(170,55+Math.round(climate.rain*35));for(let i=0;i<count;i++){let y=(i*89.13+t*(snow?.024:.57))%hh,x=(i*137.31+t*(snow?.012:.12+climate.wind*.003))%ww;pc.beginPath();if(snow){pc.arc(x,y,1.5,0,6.283);pc.fill()}else{pc.moveTo(x,y);pc.lineTo(x-3-climate.wind*.13,y-12);pc.stroke()}}}

// Original procedural ambience: continuous filtered nature beds, with softly spaced
// bird and cricket calls. Shared audio context, no network or asset downloads.
const worldAudio=(()=>{
 let ctx=null,master=null,beds=[],last=-10000,nextBird=0,nextCricket=0,nextVillage=0,preview=null,previewUntil=0,unlocked=false,stepMaster=null,stepCache=new Map(),lastStep=-1;
 const unitClamp=v=>Math.max(0,Math.min(1,v));
 function noiseBuffer(seconds,kind){let len=Math.floor(ctx.sampleRate*seconds),buf=ctx.createBuffer(1,len,ctx.sampleRate),a=buf.getChannelData(0),low=0,mid=0;for(let i=0;i<len;i++){let white=Math.random()*2-1;low=.989*low+.011*white;mid=.84*mid+.16*white;let phase=i/len*Math.PI*2;let swell=.78+.12*Math.sin(phase*3)+.09*Math.sin(phase*7+1);a[i]=kind==='wind'?low*2.7*swell:kind==='water'?(mid-low)*.72*(.92+.08*Math.sin(phase*11)):kind==='rain'?(white*.24+mid*.28)*swell:(mid-low)*.55*swell}let n=Math.min(Math.floor(ctx.sampleRate*.16),len>>2);for(let i=0;i<n;i++){let f=i/n;a[i]*=f;a[len-1-i]*=f}return buf}
 function bed(kind,frequency,Q){let source=ctx.createBufferSource(),filter=ctx.createBiquadFilter(),gain=ctx.createGain();source.buffer=noiseBuffer(9,kind);source.loop=true;filter.type=kind==='wind'?'lowpass':'bandpass';filter.frequency.value=frequency;filter.Q.value=Q;gain.gain.value=0;source.connect(filter);filter.connect(gain);gain.connect(master);source.start();beds.push({kind,gain,source});}
 function start(){if(unlocked&&ctx?.state==='running')return;let p=audioPrefs();if((!p.ambience||p.ambienceVolume===0)&&(!p.sound||!p.steps||p.volume===0))return;try{ctx=audio=audio||window.irlAudioContext61?.()||new (window.AudioContext||window.webkitAudioContext)();if(!master){master=ctx.createGain();master.gain.value=0;let limiter=ctx.createDynamicsCompressor();limiter.threshold.value=-21;limiter.knee.value=24;limiter.ratio.value=3;master.connect(limiter);limiter.connect(ctx.destination);bed('wind',420,.25);bed('water',720,.55);bed('rain',2350,.45);bed('hearth',380,.60);bed('cave',190,.40)}if(!stepMaster){stepMaster=ctx.createGain();stepMaster.gain.value=.65;stepMaster.connect(ctx.destination)}unlocked=true;if(ctx.state==='suspended')ctx.resume().catch(()=>{});last=-10000;}catch(e){if(!master)unlocked=false}}
 // Original offline footfall samples, synthesized from impact, filtered grit and resonance.
 const footParams={grass:[.18,.27,1300,.16],dirt:[.15,.42,750,.13],stone:[.13,.68,2700,.11],wood:[.18,.65,1200,.08],bridge:[.22,.72,900,.10],wet:[.24,.42,1650,.29],cave:[.22,.70,2100,.13],interior:[.15,.58,1050,.09],gravel:[.22,.47,3500,.41],mud:[.25,.36,580,.27],sand:[.19,.25,1600,.26],leaves:[.23,.20,4300,.38],tile:[.17,.54,2900,.15],carpet:[.15,.18,950,.08]};
 function footSamples(kind){if(stepCache.has(kind))return stepCache.get(kind);let p=footParams[kind]||footParams.dirt,arr=[];
  for(let v=0;v<6;v++){let len=Math.floor(ctx.sampleRate*(p[0]+v*.007)),buf=ctx.createBuffer(1,len,ctx.sampleRate),a=buf.getChannelData(0),seed=(48291+v*173+kind.charCodeAt(0)*937)>>>0,slow=0,fast=0;let freq=70+v*9+(kind==='wood'?45:0);
   for(let i=0;i<len;i++){seed=(Math.imul(seed,1664525)+1013904223)>>>0;let n=seed/4294967296*2-1,t=i/ctx.sampleRate;slow+=.018*(n-slow);fast+=Math.min(.8,p[2]/ctx.sampleRate*6)*(n-fast);let env=Math.min(1,t/.004)*Math.exp(-t/(p[0]*.27)),heel=Math.sin(6.283185*freq*t)*Math.exp(-t*48)*p[1],grit=(fast-slow)*p[3]*(.55+.45*Math.sin(t*(kind==='wet'?190:415)+v));let toe=Math.exp(-Math.pow((t-.054-v*.002)/.022,2))*(n*.11+slow*.20);let splash=kind==='wet'?Math.sin(t*440+fast*9)*Math.exp(-t*14)*.09:0;let ring=kind==='cave'||kind==='bridge'?Math.sin(t*(kind==='cave'?1230:880))*Math.exp(-t*23)*.04:0;a[i]=Math.max(-1,Math.min(1,(heel+grit+toe+splash+ring)*env*1.25))}
   arr.push(buf)
  }stepCache.set(kind,arr);return arr
 }
 function step(kind,running){let p=audioPrefs();if(!p.sound||!p.steps||!p.volume||!p.stepVolume||!ctx||ctx.state!=='running'||!stepMaster||document.hidden)return;let now=ctx.currentTime;if(now-lastStep<.12)return;lastStep=now;let arr=footSamples(kind),src=ctx.createBufferSource(),gain=ctx.createGain(),filter=ctx.createBiquadFilter();src.buffer=arr[Math.floor(Math.random()*arr.length)];src.playbackRate.value=.91+Math.random()*.19+(running?.07:0);filter.type='lowpass';filter.frequency.value=(climate.rain>0&&kind!=='wet')?2400:6200;gain.gain.value=p.volume*p.stepVolume*(running?.26:.19)*(.84+Math.random()*.25);src.connect(filter);filter.connect(gain);gain.connect(stepMaster);src.start(now);src.onended=()=>{src.disconnect();filter.disconnect();gain.disconnect()}
 }
 function tone(f0,f1,start,duration,amp,pan,type='sine'){let o=ctx.createOscillator(),v=ctx.createGain();o.type=type;o.frequency.setValueAtTime(f0,start);o.frequency.exponentialRampToValueAtTime(f1,start+duration*.75);v.gain.setValueAtTime(.00001,start);v.gain.exponentialRampToValueAtTime(amp,start+duration*.22);v.gain.exponentialRampToValueAtTime(.00001,start+duration);o.connect(v);if(ctx.createStereoPanner){let p=ctx.createStereoPanner();p.pan.value=pan;v.connect(p);p.connect(master)}else v.connect(master);o.start(start);o.stop(start+duration+.01)}
 function bird(now){let pan=Math.random()*1.5-.75,f=1450+Math.random()*800,count=2+Math.floor(Math.random()*3);for(let j=0;j<count;j++){let t=now+j*(.13+Math.random()*.045);tone(f*(1+j*.035),f*(1.35-j*.04),t,.105+Math.random()*.045,.018,pan);tone(f*.84,f*.72,t+.085,.08,.008,pan)}}
 function cricket(now){let pan=Math.random()*1.5-.75,f=2650+Math.random()*600;for(let j=0;j<3;j++)tone(f,f*.97,now+j*.085,.042,.0085,pan,'triangle')}
 function update(t,immediate=false){if(!master||!ctx||ctx.state!=='running')return;if(!immediate&&t-last<250)return;last=t;let p=audioPrefs(),volume=preview!==null&&performance.now()<previewUntil?preview:p.ambienceVolume,enabled=p.ambience&&volume>0&&!document.hidden,now=ctx.currentTime,day=climateState.daylight,rain=unitClamp((climate.rain||0)*.32),riverDist=Math.max(0,Math.abs(pos.x-riverCenter(pos.z))-riverWidth),fountainDist=Infinity;for(let a of ALDERWICK_DISCOVERIES)if(a.placed&&a.kind==='fountain')fountainDist=Math.min(fountainDist,Math.hypot(pos.x-a.x,pos.z-a.z));let water=Math.max(unitClamp(1-riverDist/10),unitClamp(1-fountainDist/6)*.8),inside=!!interior;
 master.gain.setTargetAtTime(enabled?volume*.78:0,now,enabled?.3:.12);let values={wind:(inside?.018:.105)*(1+unitClamp(climate.wind/35)*.5),water:inside?0:water*.20,rain:rain*(inside?.035:.14),hearth:inside?(/forge|inn|kitchen|home/.test(interior?.type||'')?.11:.025):0,cave:!inside?unitClamp(1-Math.hypot(pos.x,pos.z-12.5*worldScale)/5)*.11:0};for(let b of beds)b.gain.gain.setTargetAtTime(values[b.kind],now,.45);
 if(!enabled)return;if(inside){if(now>=nextVillage){let type=interior?.type||'home';if(/forge|brick|workshop/.test(type)){tone(1250,750,now+.03,.12,.018,0,'triangle');tone(870,580,now+.28,.08,.012,0,'triangle')}else if(/library|maproom|detective/.test(type)){tone(740,290,now+.02,.13,.006,0,'triangle')}else if(type==='inn'){tone(880,620,now+.04,.10,.010,-.3,'triangle');tone(620,450,now+.34,.08,.007,.4,'sine')}else if(interior?.floorIndex===2)tone(1200,520,now+.08,.14,.007,0,'sine');nextVillage=now+3+Math.random()*5}return}if(rain>.65)return;if(day>.45&&now>=nextVillage){let forge=hubStructures.find(h=>h.type==='forge'||h.hub==='original-4'),d=forge?Math.hypot(pos.x-forge.x,pos.z-forge.z):Infinity;if(d<7){let amp=.009*(1-d/7);tone(1320,900,now+.03,.09,amp,0,'triangle');tone(870,580,now+.22,.10,amp*.7,0,'triangle')}nextVillage=now+3+Math.random()*5}if(day>.4&&now>=nextBird){bird(now+.04);nextBird=now+3.5+Math.random()*7.5}if(day<.35&&now>=nextCricket){cricket(now+.04);nextCricket=now+1.7+Math.random()*4.1}}
 function refresh(){preview=null;start();update(performance.now(),true)}
 window.addEventListener('pointerdown',start,{passive:true});window.addEventListener('keydown',start,{passive:true});document.addEventListener('visibilitychange',()=>update(performance.now(),true));window.addEventListener('irl-profile-change',()=>{preview=null;update(performance.now(),true)});
 window.irlAmbienceRefresh=refresh;window.irlAmbiencePreview=v=>{preview=unitClamp(v);previewUntil=performance.now()+1500;start();update(performance.now(),true)};
 return {update,step}
})();

function startClimate(){updateClimate(0);if(Date.now()-climate.last>1200000)fetchWeather();setInterval(()=>{if(!document.hidden&&Date.now()-climate.last>1200000)fetchWeather()},1200000)}

// Lightweight local environmental life, with no gameplay rewards.
function livingWorld(t){
 const night=climateState.daylight<.35,near=(x,z,r=20)=>Math.hypot(pos.x-x,pos.z-z)<r&&regionUnlocked(gateFor(x,z));
 if(!night)for(let i=0;i<13;i++){let cx=(-36+(i%5)*17)*worldScale,cz=(-38+Math.floor(i/5)*32)*worldScale,ang=t*.22+i*1.7,x=cx+Math.cos(ang)*5,z=cz+Math.sin(ang)*4;if(!near(x,z,24))continue;let y=terrain(x,z)+5.7+Math.sin(ang*2)*.35,dx=-Math.sin(ang),dz=Math.cos(ang),flap=Math.sin(t*7+i)*.16,col=i%3?'#77766d':'#d5c9ad';gem(x,y,z,.075,.05,.11,col,5);for(let side of [-1,1])tri([x,y,z],[x+side*dz*.31,y+flap,z-side*dx*.31],[x-dx*.12,y-.04,z-dz*.12],col)}
 for(let i=0;i<7;i++){let z=(-42+i*13)*worldScale+Math.sin(t*.15+i)*2.5;if(Math.abs(z-bridgeZ)<3)continue;let x=riverCenter(z)+Math.sin(t*.27+i*2)*1.25;if(!near(x,z,19))continue;let y=-.07+Math.sin(t*2+i)*.018,col=i%2?'#978063':'#d2d1bd',head=i%2?'#625442':'#407052';gem(x,y+.10,z,.13,.10,.23,col,6);gem(x,y+.22,z+.13,.09,.11,.09,head,6);gem(x,y+.20,z+.22,.06,.035,.07,'#c7a355',5)}
 for(let i=0;i<28;i++){let cx=(-42+(i%7)*13)*worldScale,cz=(-39+Math.floor(i/7)*24)*worldScale,x=cx+Math.sin(t*.42+i*3)*1.1,z=cz+Math.cos(t*.32+i*2)*1.1;if(!near(x,z,18)||Math.abs(x-riverCenter(z))<riverWidth||overlaps(x,z,.15))continue;let y=terrain(x,z)+.55+.18*Math.sin(t*1.4+i);if(night){let pulse=.025+.025*(.5+.5*Math.sin(t*2.7+i));gem(x,y,z,pulse,pulse,pulse,'#f8e6a1',5)}else{let flap=.035+.07*Math.abs(Math.sin(t*9+i)),col=['#d7b55d','#ce8a78','#a7b6dc'][i%3];tri([x,y,z],[x-.13,y+flap,z-.04],[x-.055,y,z+.08],col);tri([x,y,z],[x+.13,y+flap,z-.04],[x+.055,y,z+.08],col)}}
 for(let a of ALDERWICK_DISCOVERIES){if(!a.placed||a.kind!=='fountain'||!near(a.x,a.z,18))continue;let y=terrain(a.x,a.z);for(let i=0;i<16;i++){let f=(t*.73+i/16)%1,ang=(i%6)*Math.PI/3,r=.065+.34*f;gem(a.x+Math.cos(ang)*r,y+1.32+.33*f-.695*f*f,a.z+Math.sin(ang)*r,.012,.019,.012,'#b3c9c1',5)}}
}
function ambientWorld(){if(audioPrefs().reduce||interior)return;let t=sceneTick/1000;livingWorld(t);for(let [x,z,c] of [[-2.7,-.5,'#ad714d'],[3.1,-9,'#a48c54'],[-11.7,-20,'#81949a'],[11.3,-.4,'#698e98']]){x*=worldScale;z*=worldScale;if(Math.hypot(pos.x-x,pos.z-z)>14)continue;let y=terrain(x,z)+1.55;beam([x,y-.35,z],[x,y+.30,z],.05,.05,'#725637');for(let i=0;i<5;i++){let a=i/5,b=(i+1)/5,aa=Math.sin(t*2.7+a*4.5)*.11*a,bb=Math.sin(t*2.7+b*4.5)*.11*b;quad([x+a*.66,y+.27,z+aa],[x+b*.66,y+.27,z+bb],[x+b*.66,y-.04-.07*b,z+bb],[x+a*.66,y-.04-.07*a,z+aa],c)}}
for(let ch of chimneys){if(Math.hypot(pos.x-ch.x,pos.z-ch.z)>16)continue;for(let i=0;i<4;i++){let a=(t*.36+i/4)%1,s=.043+a*.115,wind=Math.min(1.3,climate.wind/30);roundMesh(ch.x+a*a*(.16+wind),ch.y+.035+a*1.1,ch.z+a*a*.18,s,s*.75,s,'#a9a69a',8,4)}}}



let remotePlayers=[],liveLabels=new Map(),liveBadge=document.createElement('div');liveBadge.className='world-online';liveBadge.setAttribute('role','status');liveBadge.tabIndex=0;world.append(liveBadge);
function liveStatus(){let a=window.irlLive?.status()||{enabled:false,mode:'Offline',online:0},s=a.mode==='Connected'?'World 1 · '+a.online+' online':a.enabled?'World 1 · '+a.mode:'Guest world · sign in to play together';if(liveBadge.textContent!==s)liveBadge.textContent=s;liveBadge.classList.toggle('connected',a.mode==='Connected');liveBadge.title=a.mode==='Connected'?(a.players.length?'Online: '+a.players.join(', '):'You are the only adventurer online'):'Multiplayer connects automatically when signed in.'}
function onlineRoster(){let a=window.irlLive?.status();if(!a||a.mode!=='Connected')return;let names=a.players||[];showDialog('<h2>World 1</h2><p class="sub">'+a.online+' adventurer'+(a.online===1?'':'s')+' online · Your shared world connects automatically.</p><div class="online-roster"><div class="online-player"><span class="online-dot"></span><b>'+esc(window.irlAccountId?.()||S.name)+'</b><small>You</small></div>'+names.map(n=>'<div class="online-player"><span class="online-dot"></span><b>'+esc(n)+'</b><small>Online</small></div>').join('')+'</div><p class="sub">Nearby adventurers appear in the world and on the minimap. Private quest records are never shared.</p><button class="btn" onclick="closeDialog()">Close</button>')}liveBadge.onclick=onlineRoster;liveBadge.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();onlineRoster()}});window.irlLive?.subscribe(liveStatus);liveStatus();
function interiorLiveKey(){return interior?.type==='player-home'?'private-home':interior?.plan?interior.id+'#'+interior.floorIndex:interior?.id||null}
function visibleRemote(){if(interior?.type==='player-home')return [];return remotePlayers.filter(p=>(p.room||null)===interiorLiveKey()&&Math.hypot(pos.x-p.px,pos.z-p.pz)<18&&(interior?.plan?indoorAllowed(interior,p.px,p.pz):regionUnlocked(gateFor(p.px,p.pz))))}

function remoteEquip(p){let eq={};for(let [k,n] of Object.entries(p.equip||{}))if(item(n)?.s===k)eq[k]=n;return eq}
function updateLiveLabels(){let seen=new Set();for(let p of visibleRemote()){let xy=projectPoint(p.px,h(p.px,p.pz)+2.25,p.pz);if(!xy)continue;seen.add(p.id);let b=liveLabels.get(p.id);if(!b){b=document.createElement('span');b.className='remote-name';b.textContent=p.name;world.append(b);liveLabels.set(p.id,b)}pinAt(b,xy)}for(let [id,b] of liveLabels)if(!seen.has(id)){b.remove();liveLabels.delete(id)}}


function livingArchitectureProgress(){
 if(interior)return;
 const t=audioPrefs().reduce?0:sceneTick/1000;
 for(const r of rooms){
  if(Math.hypot(pos.x-r.x,pos.z-r.z)>12||!regionUnlocked(r.gate))continue;
  const group=HUB_GROUPS.get(r.id);if(!group?.length)continue;
  const original=group.filter(s=>!s.lore);const quests=(original.length?original:group).map(siteQuest).filter(Boolean);if(!quests.length)continue;
  const count=quests.filter(q=>complete(q)).length;if(!count)continue;
  const f=r.z+r.door*(r.d/2+.25),x=r.x+r.w*.34,y=terrain(r.x,r.z)+1.75;
  // A permanent heraldic badge per completed assignment, capped at three, with a
  // larger guild pennant only after the entire questline is complete. No XP awarded.
  for(let i=0;i<Math.min(3,count);i++){
   const xx=x-(i-1)*.14;archCub(ARCH.timber,xx,y,f,.12,.17,.045,'#694f36');
   arch(ARCH.iron,()=>gem(xx,y+.085,f+r.door*.04,.045,.055,.025,'#d7b76c',6));
  }
  if(count===quests.length){
   const wind=.04*Math.sin(t*2.5+x)*Math.min(2,Math.max(.4,(climate.wind||5)/8));
   archBeam(ARCH.timber,[x,y+.35,f],[x+.28,y+.35,f],.04,.04,'#775638');
   archQuad(ARCH.inlay,[x,y+.33,f],[x+.28,y+.33,f],[x+.28,y-.05,f+wind],[x+.14,y-.16,f+wind*.8],r.accent||'#a58b5e',1,false);
   archTri(ARCH.inlay,[x,y+.33,f],[x+.14,y-.16,f+wind*.8],[x,y-.05,f+wind*.35],r.accent||'#a58b5e',1,false);
  }
 }
}

// Collision-free, account-specific heraldic restorations. Dynamic geometry is
// bounded to nearby unlocked regions and does not alter routes or static shadows.
const loreSealAnchors=new Map();
function loreWorldDecor(){let active=window.irlLoreUI?.restored();if(!active?.size||interior)return;let oldSeed=seed;try{for(let gate of active){let r=window.irlLoreEngine?.byGate[gate];if(!r)continue;let p=loreSealAnchors.get(gate);if(!p){let s=QUEST_SITES.find(s=>s.storyGate===gate);if(!s)continue;for(let rad of [1.8,2.4,3.2,4.2]){for(let i=0;i<16;i++){let a=i*Math.PI/8,x=s.x+Math.cos(a)*rad,z=s.z+Math.sin(a)*rad;if(gateFor(x,z)===s.gate&&!overlaps(x,z,.40)&&!path(x,z)&&Math.abs(x-riverCenter(z))>riverWidth+.5){p={x,z};break}}if(p)break}if(!p)continue;loreSealAnchors.set(gate,p)}let {x,z}=p;if(Math.hypot(pos.x-x,pos.z-z)>17)continue;let y=terrain(x,z),col=r.color,final=gate==='alderwick'&&window.irlLoreUI.ending(),w=final ? .52 : .32;
 cub(x,y,z,.48,.12,.48,'#6b7366');cub(x,y+.12,z,.36,.15,.36,'#a69b83');cub(x,y+.27,z,.22,.85,.22,'#776b55');cub(x,y+1.12,z,.36,.09,.36,'#c1aa75');
 for(let i=0;i<4;i++){let a=i*Math.PI/2+.785,xx=x+Math.cos(a)*.14,zz=z+Math.sin(a)*.14;roundLimb([xx,y+1.20,zz],[xx,y+1.61,zz],.025,.025,'#b49a5d')}
 gem(x,y+1.40,z,.11,.21,.11,col,6);gem(x,y+1.66,z,.23,.13,.23,'#b59d65',6);cub(x,y+1.76,z,.055,.54,.055,'#887146');
 let wind=audioPrefs().reduce?0:.045*Math.sin(sceneTick*.002+x),zz=z+.035;quad([x,y+2.25,zz],[x+w,y+2.25,zz],[x+w,y+1.94,zz+wind],[x,y+1.94,zz+wind],col,1,false);tri([x,y+1.94,zz+wind],[x+w,y+1.94,zz+wind],[x+w*.5,y+1.83,zz+wind],col,1,false);
 gem(x+w*.5,y+2.08,zz+.022,.075,.09,.014,'#e1c98b',6);regionalRestoration66(gate,x,y,z,col);
 }}finally{seed=oldSeed}}
function regionalRestoration66(g,x,y,z,col){let u=x+.75,v=z+.42;if(overlaps(u,v,.30)||path(u,v))return;let yy=terrain(u,v),time=sceneTick*.001;const box=(dx,dy,dz,a,b,c,k)=>cub(u+dx,yy+dy,v+dz,a,b,c,k),line=(a,b,r,k)=>roundLimb([u+a[0],yy+a[1],v+a[2]],[u+b[0],yy+b[1],v+b[2]],r,r,k),gold='#c2a371',wood='#806044';
if(g==='alderwick'){box(0,.27,0,.32,.05,.30,wood);for(let dx of [-.12,.12])for(let dz of [-.10,.10])line([dx,0,dz],[dx,.28,dz],.025,wood);for(let dx of [-.12,.12])line([dx,.28,-.12],[dx,.62,-.12],.025,wood);box(0,.49,-.12,.30,.10,.04,wood);gem(u,yy+.58,v-.09,.055,.05,.02,gold,6)}
else if(g==='barleyfield'||g==='verdant'||g==='amber'||g==='briarwood'){box(0,0,0,.54,.11,.44,'#695b3d');for(let i=0;i<7;i++){let dx=(i%3-1)*.14,dz=(Math.floor(i/3)-1)*.12,height=.28+(i%3)*.06,sway=audioPrefs().reduce?0:.025*Math.sin(time*2+i);line([dx,.11,dz],[dx+sway,height,dz],.018,'#63874d');gem(u+dx+sway,yy+height,v+dz,.052,.09,.039,g==='barleyfield'?'#d9b469':g==='amber'?'#c38146':col,6)}}
else if(g==='eastmere'||g==='tide'){box(0,0,0,.30,.08,.28,'#71634c');line([0,.08,0],[0,.65,0],.035,wood);gem(u,yy+.64,v,.095,.15,.095,col,8);for(let dx of [-.09,.09])line([dx,.54,0],[dx,.76,0],.015,gold);gem(u,yy+.79,v,.13,.06,.12,gold,6)}
else if(g==='market'){box(0,.30,0,.48,.06,.31,wood);for(let dx of [-.18,.18])line([dx,0,0],[dx,.31,0],.035,wood);gem(u-.10,yy+.39,v,.09,.065,.09,'#c7a46d',8);gem(u+.12,yy+.40,v,.09,.07,.07,'#b7c3a0',6)}
else if(g==='greywatch'){box(0,0,0,.36,.15,.34,'#8e9180');line([-.16,.19,0],[.15,.54,0],.045,'#a9b5b4');line([-.17,.29,0],[.02,.16,0],.04,gold);gem(u+.17,yy+.58,v,.045,.06,.035,col,5)}
else if(g==='brickwright'){box(0,0,0,.34,.19,.30,wood);gem(u,yy+.31,v,.11,.09,.08,'#b5864e',8);gem(u+.10,yy+.38,v,.075,.065,.06,'#d3ae73',8);tri([u+.16,yy+.38,v],[u+.25,yy+.36,v],[u+.16,yy+.34,v],gold)}
else if(g==='frostpine'||g==='crown'){box(0,0,0,.32,.12,.32,'#7c8079');line([0,.12,0],[0,.46,0],.03,gold);for(let i=0;i<12;i++){let a=i*Math.PI/6,b=(i+1)*Math.PI/6;line([.15*Math.cos(a),.52+.15*Math.sin(a),0],[.15*Math.cos(b),.52+.15*Math.sin(b),0],.016,gold)}gem(u,yy+.52,v,.05,.07,.04,col,8)}
else{box(0,0,0,.36,.18,.28,'#7b6954');box(0,.18,0,.28,.05,.23,'#d4c29a');for(let i=0;i<4;i++)line([-.10,.24,-.08+i*.045],[.10,.24,-.08+i*.045],.008,'#776855')}
}
function v59SecurityDecor(){if(interior||!window.irlCombat59||!window.irlEnemyCatalog)return;let oldSeed=seed;try{for(let r of window.irlEnemyCatalog.regions){let progress=window.irlCombat59.secure(S,r.gate);if(!progress.secured)continue;let a=QUEST_SITES.find(s=>s.gate===r.gate);if(!a||Math.hypot(pos.x-a.x,pos.z-a.z)>14)continue;let x=a.x+.58,z=a.z-.48,y=terrain(x,z);cub(x,y,z,.28,.10,.28,'#6e7466');cub(x,y+.10,z,.05,1.56,.05,'#725b3c');let t=audioPrefs().reduce?0:sceneTick*.002,w=.06*Math.sin(t+x);quad([x,y+1.6,z],[x+.37,y+1.6,z],[x+.37,y+1.19,z+w],[x,y+1.19,z+w],r.boss.glow,1,false);gem(x+.19,y+1.39,z+.015,.065,.09,.015,'#e1c98b',6)}}finally{seed=oldSeed}}
function buildAvatar(includePeople=true){dest=dynamic=[];if(includePeople){appendHuman(pos,heading,phase,walking,run,{...S,equip:window.irlVisualEquipment65?.()||S.equip});proceduralFootContact()}if(includePeople){for(let n of NPCS){if(Math.hypot(pos.x-n.x,pos.z-n.z)>15||!npcVisible(n))continue;let p=npcPosition(n);appendHuman(p,npcHeading(n,p),0,false,false,{equip:n.equip,audioPrefs:S.audioPrefs},n)}for(let p of visibleRemote())appendHuman({x:p.px,z:p.pz},p.ph,p.phase,p.walk,p.run,{equip:remoteEquip(p)})}if(!interior){renderGates();livingArchitectureProgress();loreWorldDecor();v59SecurityDecor();artisanMotion(sceneTick/1000);artisanBuntingMotion(sceneTick/1000);if(includePeople||!window.irlAtmosphereFactory)ambientWorld()}celebrationMesh();if(combatWorld&&!interior){let oldSeed=seed;combatWorld.draw({height:terrain,ell:gem,box:cub,limb:roundLimb,tri,quad,skip:e=>!includePeople&&hdRender.enemyVisible?.(e.site.id)},sceneTick);seed=oldSeed}dest=verts;
}
const mapCanvas=world.querySelector('.minimap canvas');let mapCtx=mapCanvas?.getContext('2d');const regionTileCounts=new Map();const mpos=(x,z)=>[(x+WORLD_EDGE)/(2*WORLD_EDGE)*512,(z+WORLD_EDGE)/(2*WORLD_EDGE)*512],scale=512/(2*WORLD_EDGE);for(let z=-WORLD_EDGE;z<WORLD_EDGE;z++)for(let x=-WORLD_EDGE;x<WORLD_EDGE;x++){let g=gateFor(x+.5,z+.5);regionTileCounts.set(g,(regionTileCounts.get(g)||0)+1)}
const Atlas=window.irlAtlas;function worldWalkable(x,z){return regionUnlocked(gateFor(x,z))&&Math.abs(x)<WORLD_PLAY_EDGE&&Math.abs(z)<WORLD_PLAY_EDGE&&(Math.abs(x-riverCenter(z))>riverWidth+.18||onBridge(x,z))&&!overlaps(x,z,.19)}
let atlasFrame=0,atlasPrefs={};try{atlasPrefs=JSON.parse(localStorage.getItem('eldervale-atlas-v55')||'{}')||{}}catch{}
const atlas=Atlas.atlas({edge:WORLD_EDGE,worldScale,terrain,gateFor,roadInfo,riverCenter,riverWidth,bridgeZ,rooms,records:natureRecords,objects:mapObjects,links:groundLinks,identity:buildingIdentity,invalidate:()=>{force=true;if(fullMap.open)requestAtlasPaint()}});
const routeEngine=Atlas.router({edge:WORLD_PLAY_EDGE,allowed:worldWalkable,road:path,risk:(x,z)=>atlasPrefs.avoidDanger?combatWorld?.risk(x,z)||0:0,step:.65});
let atlasRoute={status:'none',points:[],distance:0},atlasRouteKey='',lastRouteOrigin=null,lastRouteTime=0;
function mapPosition(){return interior&&entryReturn?entryReturn:pos}
function routeTarget(){return currentWaypoint()||(atlasPrefs.questRoute?trackedTarget()?.s:null)}
function routeUpdate(forceRoute=false){let a=mapPosition(),b=routeTarget();if(!b){atlasRoute={status:'none',points:[],distance:0};atlasRouteKey='';return atlasRoute}let key=[b.x,b.z,+!!atlasPrefs.avoidDanger,REGION_DATA.map(r=>+regionUnlocked(r.id)).join('')].join('|'),now=performance.now();if(!regionUnlocked(gateFor(b.x,b.z))){atlasRoute={status:'blocked',points:[],distance:0};atlasRouteKey=key;return atlasRoute}if(!forceRoute&&key===atlasRouteKey&&lastRouteOrigin){if(Math.hypot(a.x-lastRouteOrigin.x,a.z-lastRouteOrigin.z)<.12&&atlasRoute.status!=='rerouting')return atlasRoute;if(atlasRoute.status==='ok'){let p=Atlas.progress(atlasRoute.points,a,worldWalkable);if(p){atlasRoute={...atlasRoute,points:p.points,distance:p.distance};lastRouteOrigin={...a};return atlasRoute}}if(now-lastRouteTime<900){atlasRoute={status:'rerouting',points:[],distance:0};return atlasRoute}}atlasRouteKey=key;lastRouteOrigin={...a};lastRouteTime=now;atlasRoute=routeEngine.find(a,b,key.split('|').at(-1));return atlasRoute}
function routeLine(g,points,f=1){if(points.length<2)return;g.save();g.lineJoin=g.lineCap='round';g.beginPath();for(let i=0;i<points.length;i++){let a=mpos(points[i].x,points[i].z);i?g.lineTo(a[0]-256,a[1]-256):g.moveTo(a[0]-256,a[1]-256)}g.strokeStyle='#344e3e';g.lineWidth=4.5*f;g.stroke();g.strokeStyle='#f5d681';g.lineWidth=2.15*f;g.stroke();g.restore()}
function requestAtlasPaint(){if(!atlasFrame)atlasFrame=requestAnimationFrame(()=>{atlasFrame=0;if(fullMap.open)mapPaint()})}
window.irlAtlasStatus=()=>({...atlas.status(),route:atlasRoute.status,routePoints:atlasRoute.points.length,routeDistance:atlasRoute.distance});

function drawObjective(ctx,x,z,px,pz,small=false,f=1){ctx.save();ctx.strokeStyle='#7edacf';ctx.lineWidth=(small?1.1:1.6)*f;ctx.setLineDash((small?[2,3]:[5,4]).map(v=>v*f));ctx.beginPath();ctx.moveTo(px,pz);ctx.lineTo(x,z);ctx.stroke();ctx.setLineDash([]);ctx.fillStyle='#153a42';ctx.strokeStyle='#c2fbeb';ctx.lineWidth=(small?1.2:1.7)*f;ctx.beginPath();ctx.arc(x,z,(small?5.4:10)*f,0,Math.PI*2);ctx.fill();ctx.stroke();ctx.fillStyle='#b9f4e3';ctx.beginPath();let r=(small?3.4:6)*f;ctx.moveTo(x,z-r);ctx.lineTo(x+r,z);ctx.lineTo(x,z+r);ctx.lineTo(x-r,z);ctx.closePath();ctx.fill();ctx.restore()}

function minimap(){if(!mapCtx)return;let dim=Atlas.resize(mapCanvas,300000);if(!dim)return;let d=dim.d;if(interior?.plan){mapCtx.save();mapCtx.scale(d,d);window.irlInteriorPlan.map(mapCtx,interior.plan,pos.x-interior.x,pos.z-interior.z,mapCanvas.width/d,mapCanvas.height/d,heading);mapCtx.restore();return}const miniScale=.82*worldScale*d;let m=mapCtx;let w=mapCanvas.width,hh=mapCanvas.height;m.fillStyle='#416327';m.fillRect(0,0,w,hh);m.save();m.translate(w/2,hh/2);m.rotate(yaw);let [x,z]=mpos(pos.x,pos.z);m.save();m.scale(miniScale,miniScale);m.translate(256-x,256-z);atlas.draw(m,{w:Math.hypot(w,hh),h:Math.hypot(w,hh),mx:(256-x)*miniScale,my:(256-z)*miniScale,s:miniScale},2,true);routeUpdate();routeLine(m,atlasRoute.points,1.15*d/miniScale);m.restore();let miniHubs=new Set();for(let s of QUEST_SITES){if(miniHubs.has(s.hub)||!mapSiteVisible(s))continue;miniHubs.add(s.hub);let p=mpos(s.x,s.z);drawQuestGlyph(m,(p[0]-x)*miniScale,(p[1]-z)*miniScale,s,.65*d)}let t=trackedTarget();if(t){let p=mpos(t.s.x,t.s.z),dx=(p[0]-x)*miniScale,dz=(p[1]-z)*miniScale,f=Math.min(1,(Math.min(w,hh)/2-12*d)/(Math.hypot(dx,dz)||1));if(!atlasPrefs.questRoute||atlasRoute.status!=='ok')drawObjective(m,dx*f,dz*f,0,0,true,d)}let wp=currentWaypoint();if(wp){let a=mpos(wp.x,wp.z),dx=(a[0]-x)*miniScale,dz=(a[1]-z)*miniScale,f=Math.min(1,(Math.min(w,hh)/2-12*d)/(Math.hypot(dx,dz)||1));waypointGlyph(m,dx*f,dz*f,.72*d)}for(let p of visibleRemote()){let a=mpos(p.px,p.pz);m.fillStyle='#8de6ed';m.beginPath();m.arc((a[0]-x)*miniScale,(a[1]-z)*miniScale,2.4,0,Math.PI*2);m.fill()}if(homeRoom){let hp=mpos(homeRoom.x,homeRoom.z);homeMapGlyph(m,(hp[0]-x)*miniScale,(hp[1]-z)*miniScale,.7*d)}for(let s of combatWorld?.sites||[{...BOSS_SITE,def:{boss:true}}]){if(s.compact&&!s.def.boss||!regionUnlocked(s.gate)||Math.hypot(pos.x-s.x,pos.z-s.z)>20)continue;let bp=mpos(s.x,s.z);if(s.def.boss){m.save();m.translate((bp[0]-x)*miniScale,(bp[1]-z)*miniScale);m.scale(d,d);bossGlyph(m,0,0,!window.irlBossGate66?.(s.gate).allowed);m.restore()}else{m.fillStyle='#c78064';m.beginPath();m.arc((bp[0]-x)*miniScale,(bp[1]-z)*miniScale,2.4*d,0,Math.PI*2);m.fill()}}for(let sh of MERCHANTS){if(!merchantOpen(sh.id))continue;let p=mpos(sh.x,sh.z);drawMerchantGlyph(m,(p[0]-x)*miniScale,(p[1]-z)*miniScale,sh,.65*d)}m.restore();m.save();m.translate(w/2,hh/2);m.rotate(heading+yaw);m.scale(d,d);m.fillStyle='#fff7d1';m.beginPath();m.moveTo(0,5);m.lineTo(-3,-3);m.lineTo(3,-3);m.closePath();m.fill();m.restore();m.fillStyle='#ead6a1';m.font='bold '+11*d+'px Arial';m.fillText('N',w/2+Math.sin(yaw)*47*d-4*d,hh/2-Math.cos(yaw)*47*d+4*d)}
function region(x,z){if(interior?.plan)return interior.name+' · '+interior.plan.name;if(interior?.id==='fox-fig')return 'Alderwick · The Fox & Fig';if(interior?.type==='player-home')return 'Alderwick · Your cottage';let id=gateFor(x,z);if(id==='alderwick')return 'Alderwick · '+districtAt(x,z).name;if(id==='eastmere')return Math.abs(x-riverCenter(z))<4*worldScale?'Silverbrook Crossing':'Eastmere';return REGION_DATA.find(a=>a.id===id)?.name||'Alderwick'}
let gateMessageTime=-3000;let vp,lastTime=0,lastSave=0,lastMap=0,frameCount=0,gearKey='',prevName='',force=true,keys=new Set(),drag=null,visibility=true;
let adaptiveScale=1,frameAvg=16.7,lastScaleChange=0,frameSamples=0;
let graphicsProfile=matchMedia('(pointer:coarse)').matches?'balanced':'high';try{let v=localStorage.getItem('eldervale-graphics-v32');if(['ultra','high','balanced','classic'].includes(v))graphicsProfile=v}catch(e){}
let artPrefs67=window.irlArt67?.normalize({},graphicsProfile),photo67=window.irlArt67?.photo(),artFrame67=null,artCelebration67=0,photoCapture67=false;try{artPrefs67=window.irlArt67?.normalize(JSON.parse(localStorage.getItem('eldervale-art-v67')||'{}'),graphicsProfile);if(artPrefs67)graphicsProfile=artPrefs67.profile}catch(e){}const artQuality67=()=>window.irlArt67?.quality(artPrefs67,matchMedia('(pointer:coarse)').matches);function renderDimensions(){let r=world.getBoundingClientRect(),high=graphicsProfile==='high'||graphicsProfile==='ultra',d=Math.min(window.devicePixelRatio||1,artQuality67()?.resolution||(high?2:1.25),Math.sqrt((graphicsProfile==='ultra'?3000000:high?2400000:1600000)/Math.max(1,r.width*r.height)))*(graphicsProfile==='classic'?1:adaptiveScale);return [Math.max(2,Math.round(r.width*d)),Math.max(2,Math.round(r.height*d))]}function resize(){let [w,hh]=renderDimensions();if(canvas.width!==w||canvas.height!==hh){canvas.width=w;canvas.height=hh;gl.viewport(0,0,w,hh);force=true}}
const ro=typeof ResizeObserver!=='undefined'?new ResizeObserver(resize):null;ro?.observe(world);window.addEventListener('resize',resize);window.irlLayoutChanged=()=>{resize();force=true};

function projectName(){let xy=projectPoint(pos.x,h(pos.x,pos.z)+2.23,pos.z);if(!xy){nameTag.style.display='none';return}nameTag.style.display='block';pinAt(nameTag,xy);if(nameTag.textContent!==S.name)nameTag.textContent=S.name}

const questMarkers=new Map(),tracker=document.createElement('div');tracker.className='quest-tracker';tracker.hidden=true;tracker.innerHTML='<div class="tracker-top"><span id="track-arrow" class="tracker-arrow">➤</span><div><small id="track-kicker">TRACKED QUEST</small><b id="track-title"></b></div><button id="track-clear" aria-label="Stop tracking">×</button></div><span id="track-step"></span><div class="track-progress"><i id="track-fill"></i></div><span id="track-distance"></span><div class="tracker-actions"><button id="track-map">Map</button><button id="track-journal">Journal</button><button id="track-log">Log step</button></div>';world.append(tracker);
tracker.querySelector('#track-clear').onclick=()=>{if(!clearQuestTracking())return;if(tab==='Quests')renderQuests();force=true;updateQuestHUD()};
tracker.querySelector('#track-map').onclick=()=>{let t=trackedTarget();if(t)openMapFor(t.s.q)};tracker.querySelector('#track-log').onclick=resumeTracked;tracker.querySelector('#track-journal').onclick=()=>{let t=trackedTarget();if(!t)return;if(t.follow)switchGameTab('Quests');else focusQuest(t.q[0])};
const nearby=document.createElement('button');nearby.className='quest-nearby';nearby.hidden=true;world.append(nearby);
let currentNearby=null;
const worldQuestByName=new Map(QUESTS.map(q=>[q[0],q]));worldQuestByName.set(personalQuest[0],personalQuest);function siteQuest(s){return worldQuestByName.get(s.q)}
function rememberNPC(id){if(!S.discoveredNPCs)S.discoveredNPCs={};if(!S.discoveredNPCs[id]){S.discoveredNPCs[id]=true;save()}}
function knownNPC(n){if(n.kind==='lore-traveller')return true;if(n.kind==='tavern-guest'||n.kind==='quest'&&n.s.hub==='fox-fig'&&interior?.id==='fox-fig')return true;if(n.kind==='quest')return !!(S.discoveredNPCs?.['hub:'+n.s.hub]||(HUB_GROUPS.get(n.s.hub)||[]).some(s=>questKnown(siteQuest(s))));return !!S.discoveredNPCs?.[n.id]}
function showSite(s,deliberate=false){s=hubQuest(s)||s;let q=siteQuest(s),inside=interior&&interior.id===s.hub;if(!q||(!activeSite(s)&&!complete(q))||!regionUnlocked(s.gate)||!inside&&(Math.hypot(pos.x-s.x,pos.z-s.z)>3.1||gateFor(pos.x,pos.z)!==s.gate)){toast('Walk closer to the quest notice.');return}if(!questKnown(q)&&!deliberate){keys.clear();showQuestDialogue(s);return}if(deliberate){rememberNPC('hub:'+s.hub);nextQuestScan=-1;}keys.clear();if(s.hub==='fox-fig'&&deliberate)showTavern();else showQuestDialogue(s)}
nearby.onclick=()=>{if(interior?.id==='fox-fig'&&!interior.floorIndex){showTavern();return}let s=findNearbyQuest();if(s)showSite(s,true)};
window.addEventListener('keydown',e=>{if(e.key.toLowerCase()!=='f'||e.repeat||e.ctrlKey||e.metaKey||e.altKey||/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)||document.getElementById('modal')?.open||fullMap.open)return;if(interior?.id==='fox-fig'&&!interior.floorIndex){e.preventDefault();showTavern();return}if(interior?.type==='player-home')return;if(bossNear()){e.preventDefault();openBoss();return}let here=findNearbyQuest();if(here){e.preventDefault();showSite(here,true)}else{let n=NPCS.filter(n=>n.kind==='steward'||n.kind==='lore-traveller'&&npcVisible(n)).sort((a,b)=>Math.hypot(pos.x-a.x,pos.z-a.z)-Math.hypot(pos.x-b.x,pos.z-b.z))[0],p=npcPosition(n);if(Math.hypot(pos.x-p.x,pos.z-p.z)<3.6){e.preventDefault();showNPC(n)}}});

window.irlGearPreview65=(canvas,angle=.65)=>{if(!canvas)return;let data,old=dest,ob=walkBlend,ot=sceneTick,os=seed;try{dest=[];walkBlend=0;sceneTick=0;appendHuman({x:0,z:0},0,0,false,false,{equip:window.irlVisualEquipment65?.()||S.equip},null,true);data=dest}finally{dest=old;walkBlend=ob;sceneTick=ot;seed=os}let ctx=canvas.getContext('2d'),W=canvas.width,H=canvas.height,ground=terrain(0,0),co=Math.cos(angle),si=Math.sin(angle),scale=Math.min(W/1.7,H/2.65),jobs=[],grad=ctx.createRadialGradient(W/2,H*.43,0,W/2,H*.43,H*.70);grad.addColorStop(0,'#415249');grad.addColorStop(1,'#172521');ctx.fillStyle=grad;ctx.fillRect(0,0,W,H);ctx.fillStyle='#111b18aa';ctx.beginPath();ctx.ellipse(W/2,H*.91,W*.25,H*.035,0,0,Math.PI*2);ctx.fill();let p=i=>{let x=data[i],y=data[i+1]-ground,z=data[i+2],u=x*co-z*si,v=x*si+z*co;return [W/2+u*scale,H*.91-y*scale+v*scale*.15,v+y*.12]};for(let i=0;i+17<data.length;i+=18){let a=[p(i),p(i+6),p(i+12)];jobs.push({a,d:(a[0][2]+a[1][2]+a[2][2])/3,c:data.slice(i+3,i+6).map(v=>Math.round(clamp(v,0,1)*255))})}jobs.sort((a,b)=>a.d-b.d);for(let j of jobs){ctx.fillStyle='rgb('+j.c.join(',')+')';ctx.beginPath();j.a.forEach((v,i)=>i?ctx.lineTo(v[0],v[1]):ctx.moveTo(v[0],v[1]));ctx.closePath();ctx.fill()}};
function nearbyCuriosity(){if(interior||gateFor(pos.x,pos.z)!=='alderwick')return null;return ALDERWICK_DISCOVERIES.filter(a=>a.placed&&Math.hypot(pos.x-a.x,pos.z-a.z)<3.05).sort((a,b)=>Math.hypot(pos.x-a.x,pos.z-a.z)-Math.hypot(pos.x-b.x,pos.z-b.z))[0]||null}
function artisanPreviewDraw(a,canvas,angle=.5){let v=artisanPreview.get(a.id);if(!v||!canvas)return;let ctx=canvas.getContext('2d'),W=canvas.width,H=canvas.height,lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity],jobs=[],stride=Math.max(1,Math.ceil((v.end-v.start)/18/2600))*18;
 for(let i=v.start;i<v.end;i+=6)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],verts[i+k]);hi[k]=Math.max(hi[k],verts[i+k])}let center=lo.map((x,i)=>(x+hi[i])/2),scale=Math.min(W,H)*.77/Math.max(.15,Math.hypot(hi[0]-lo[0],hi[2]-lo[2]),hi[1]-lo[1]),co=Math.cos(angle),si=Math.sin(angle),proj=i=>{let x=verts[i]-center[0],y=verts[i+1]-center[1],z=verts[i+2]-center[2],u=x*co-z*si,v=x*si+z*co;return [W/2+u*scale,H*.50-y*scale*.92+v*scale*.37,v+y*.15]};
 let grad=ctx.createLinearGradient(0,0,0,H);grad.addColorStop(0,'#273632');grad.addColorStop(1,'#111f20');ctx.fillStyle=grad;ctx.fillRect(0,0,W,H);for(let i=v.start;i+17<v.end;i+=stride){let p=[proj(i),proj(i+6),proj(i+12)],c=verts.slice(i+3,i+6).map(v=>Math.round(clamp(v,0,1)*255));jobs.push({p,c,d:p.reduce((n,a)=>n+a[2],0)/3})}jobs.sort((a,b)=>a.d-b.d);for(let a of jobs){ctx.fillStyle='rgb('+a.c.join(',')+')';ctx.beginPath();a.p.forEach((p,i)=>i?ctx.lineTo(p[0],p[1]):ctx.moveTo(p[0],p[1]));ctx.closePath();ctx.fill()}}
function showArtisanCuriosity(a,fresh=false){let has=artisanPreview.has(a.id);showDialog('<div class="curiosity-dialog"><div class="curiosity-kicker">'+(fresh?'NEW DISCOVERY':'ALDERWICK CURIOSITY')+'</div><h2>'+esc(a.name)+'</h2>'+(has?'<canvas id="artisan-preview" width="640" height="400" style="width:100%;max-width:640px;border:1px solid #85775b;border-radius:6px;display:block;margin:auto"></canvas><label class="tiny">Rotate sculpture <input id="artisan-angle" type="range" min="0" max="628" value="50" style="width:100%"></label>':'')+'<p>'+esc(a.text)+'</p><p class="sub">'+ALDERWICK_DISCOVERIES.filter(a=>S.milestones?.['town:'+a.id]).length+' / '+ALDERWICK_DISCOVERIES.length+' curiosities discovered</p><button class="btn" onclick="closeDialog()">Continue exploring</button></div>');if(has){let canvas=document.getElementById('artisan-preview'),slider=document.getElementById('artisan-angle');artisanPreviewDraw(a,canvas);slider.oninput=()=>artisanPreviewDraw(a,canvas,Number(slider.value)/100)}}
window.irlOpenCuriosity=id=>{let a=ALDERWICK_DISCOVERIES.find(a=>a.id===id);if(a&&S.milestones?.['town:'+id]&&!combatWorld?.active())showArtisanCuriosity(a)};
function inspectCuriosity(){let a=nearbyCuriosity();if(!a||combatWorld?.active())return;if(window.irlProgressReady&&!window.irlProgressReady()){toast('Wait for your cloud save.');return}keys.clear();let fresh=discoverTown(a.id),inscription=window.irlRelics65?.inscription(S,window.irlGearContext65(),a.id);if(inscription){save();toast('Hidden inscription deciphered · +1 Relic Fragment');window.irlReward60?.({kind:'rare'})}showArtisanCuriosity(a,fresh);if(tab==='World')renderUnlocks();force=true}
const curiosityBtn=document.createElement('button');curiosityBtn.className='curiosity-nearby';curiosityBtn.hidden=true;world.append(curiosityBtn);curiosityBtn.onclick=inspectCuriosity;
function updateCuriosity(){let a=nearbyCuriosity(),sense=window.irlRelicEffects65?.().sense||0,signal=!a&&!interior&&sense>0&&ALDERWICK_DISCOVERIES.some(d=>d.placed&&!S.milestones?.['town:'+d.id]&&Math.hypot(pos.x-d.x,pos.z-d.z)<3.05+sense);curiosityBtn.hidden=!a&&!signal;curiosityBtn.disabled=!a;if(a||signal){let text=a?'G · Inspect '+(S.milestones?.['town:'+a.id]?a.name:'curiosity'):'Relic resonance · a curiosity is nearby';if(curiosityBtn.textContent!==text)curiosityBtn.textContent=text}}
window.addEventListener('keydown',e=>{if(e.key.toLowerCase()!=='g'||e.repeat||e.ctrlKey||e.altKey||e.metaKey||/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)||document.getElementById('modal')?.open||fullMap.open)return;if(nearbyCuriosity()){e.preventDefault();inspectCuriosity()}});

function projectPoint(x,y,z){let hd=hdRender.project?.(x,y,z);if(hd)return hd[0]>=3&&hd[0]<=97&&hd[1]>=5&&hd[1]<=93?hd:null;let p=[x,y,z,1],v=[0,0,0,0];for(let i=0;i<4;i++)for(let j=0;j<4;j++)v[i]+=vp[j*4+i]*p[j];if(v[3]<=0)return null;let sx=(v[0]/v[3]+1)*50,sy=(1-v[1]/v[3])*50;if(sx<3||sx>97||sy<5||sy>93)return null;return [sx,sy]}

let pinWidth=world.clientWidth,pinHeight=world.clientHeight;function pinAt(b,p){let tx='translate3d('+(p[0]*pinWidth/100).toFixed(2)+'px,'+(p[1]*pinHeight/100).toFixed(2)+'px,0) translate(-50%,-100%)';if(b.style.transform!==tx)b.style.transform=tx}
let localQuestMarkers=[],nextQuestScan=-1;

function findNearbyQuest(){if(interior){if(interior.plan&&(interior.floorIndex||Math.hypot(pos.x-interior.x-interior.plan.npc.x,pos.z-interior.z-interior.plan.npc.z)>3.6))return null;let a=HUB_GROUPS.get(interior.id)?.[0];return a?hubQuest(a):null}let best=null,dmin=Infinity,gate=gateFor(pos.x,pos.z);for(let a of HUB_GROUPS.values()){if(!a.some(s=>s.gate===gate&&Math.hypot(pos.x-s.x,pos.z-s.z)<3.1))continue;let s=hubQuest(a[0]);if(!s||s.gate!==gate||!regionUnlocked(s.gate))continue;let d=Math.hypot(pos.x-s.x,pos.z-s.z);if(d>=3.1)continue;let score=d+(activeSite(s)?0:4);if(score<dmin){dmin=score;best=s}}return best}
function updateTracker(){let t=trackedTarget();tracker.hidden=!t;if(!t)return;let {s,q,follow}=t,j=S.quests[q[0]]||0,step=q[3][j],inside=interior?.id===s.hub,dx=s.x-pos.x,dz=s.z-pos.z,d=Math.hypot(dx,dz),angle=Math.atan2(dx,-dz)*180/Math.PI,dirs=['N','NE','E','SE','S','SW','W','NW'];function set(id,txt){let e=tracker.querySelector('#'+id);if(e.textContent!==txt)e.textContent=txt}set('track-kicker',follow?'NEXT QUEST AVAILABLE':'TRACKED QUEST');set('track-title',follow?s.name:q[0]);set('track-step',follow?'Return to the keeper and press F.':step?('Step '+(j+1)+'/'+q[3].length+' · '+step[0]+(questStepMinutes(q,j)?' · '+questStepMinutes(q,j)+' min logged':'')):'');set('track-distance',inside||d<3.1?'At destination · F to speak':Math.ceil(d)+' tiles '+dirs[Math.round((angle+360)/45)%8]+' · '+s.name+(!regionUnlocked(s.gate)?' · Region locked':''));tracker.querySelector('#track-fill').style.width=(follow?100:j/q[3].length*100)+'%';tracker.querySelector('#track-arrow').style.transform='rotate('+(Math.atan2(dx,-dz)+yaw-Math.PI/2)+'rad)';tracker.querySelector('#track-log').hidden=follow;tracker.classList.toggle('followup',follow)}
function updateQuestHUD(){updateTracker();let t=trackedTarget();if(interior){for(let b of questMarkers.values())b.hidden=true;let s=findNearbyQuest();currentNearby=s;if(interior.id==='fox-fig'&&(!interior.plan||!interior.floorIndex)){nearby.hidden=false;nearby.textContent='F · Talk at the Fox & Fig';return}nearby.hidden=!s;if(s){let q=siteQuest(s),txt='F · '+(questKnown(q)?complete(q)?'Talk to quest keeper':q[0]:'Discover next quest');if(nearby.textContent!==txt)nearby.textContent=txt}return}
if(sceneTick>=nextQuestScan){nextQuestScan=sceneTick+90;localQuestMarkers=[];for(let a of HUB_GROUPS.values()){if(!a.some(s=>Math.hypot(pos.x-s.x,pos.z-s.z)<=18))continue;let s=hubQuest(a[0]);if(!s||Math.hypot(pos.x-s.x,pos.z-s.z)>18||!regionUnlocked(s.gate)||!activeSite(s))continue;let q=siteQuest(s);if(!q)continue;let known=questKnown(q),b=questMarkers.get(s.hub);if(!b){b=document.createElement('button');b.type='button';b.className='quest-world-pin';b.onclick=()=>{let live=hubQuest(a[0]);if(live)showSite(live)};world.append(b);questMarkers.set(s.hub,b)}localQuestMarkers.push({s,b,known})}let seen=new Set(localQuestMarkers.map(a=>a.s.hub));for(let [id,b] of questMarkers)if(!seen.has(id))b.hidden=true}
for(let {s,b} of localQuestMarkers){let live=hubQuest(s),q=live&&siteQuest(live);if(!live||!q||!activeSite(live)){b.hidden=true;continue}let known=questKnown(q),tracked=t?.s.hub===live.hub,glyph=tracked?'◆':known?'!':'?';if(b.textContent!==glyph)b.textContent=glyph;b.classList.toggle('tracked',tracked);b.classList.toggle('known',known);let tooltip=tracked?(t.follow?'Next quest available':q[0]):known?q[0]:'Undiscovered quest';if(b.title!==tooltip){b.title=tooltip;b.setAttribute('aria-label',tooltip)}let d=Math.hypot(pos.x-live.x,pos.z-live.z),p=d<18&&projectPoint(live.x,terrain(live.x,live.z)+1.85,live.z);b.hidden=!p;if(p)pinAt(b,p)}
let close=findNearbyQuest();currentNearby=close;nearby.hidden=!close;if(close){let q=siteQuest(close),txt='F · '+(questKnown(q)?complete(q)?'Talk to quest keeper':q[0]:'Discover a quest');if(nearby.textContent!==txt)nearby.textContent=txt}}
window.irlRefreshObjectives=()=>{nextQuestScan=-1;geometryDirty=true;force=true;updateQuestHUD()};

let lastDiscover=0;
// Quest discovery requires explicit F interaction. No proximity-based discovery.
function drawQuestGlyph(ctx,x,z,s,scale=1){let q=siteQuest(s);if(!q||!siteVisible(s))return;let known=questKnown(q);ctx.save();ctx.translate(x,z);ctx.scale(scale,scale);ctx.fillStyle=s.personal?'#4184a0':known?'#9c793a':'#d7ad43';ctx.strokeStyle=s.personal?'#fff0aa':'#33291a';ctx.lineWidth=1.2;ctx.beginPath();ctx.moveTo(0,-6);ctx.lineTo(6,0);ctx.lineTo(0,6);ctx.lineTo(-6,0);ctx.closePath();ctx.fill();ctx.stroke();ctx.fillStyle=s.personal?'#fff0a5':known?'#fff3c1':'#382b1c';ctx.font='bold 8px Arial';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(known&&complete(q)?'✓':known?'!':'?',0,.6);ctx.restore()}
function mapSiteVisible(s){let q=siteQuest(s);return q&&activeSite(s)&&hubNPCVisible(s)&&regionUnlocked(s.gate)&&(questKnown(q)||Math.hypot(pos.x-s.x,pos.z-s.z)<12)}


const merchantPins=new Map();let nearMerchant=null;const tradeBtn=document.createElement('button');tradeBtn.className='trade-nearby';tradeBtn.hidden=true;world.append(tradeBtn);
function useMerchant(m){if(!m||Math.hypot(pos.x-m.x,pos.z-m.z)>3.2||gateFor(pos.x,pos.z)!==m.id||!merchantOpen(m.id)){toast('Walk to the merchant in its unlocked region.');return}keys.clear();rememberNPC('m'+MERCHANTS.indexOf(m));showMerchantDialogue(m)}
tradeBtn.onclick=()=>useMerchant(nearMerchant);
window.addEventListener('keydown',e=>{if(e.key.toLowerCase()==='g'&&!e.repeat&&!e.ctrlKey&&!e.metaKey&&!e.altKey&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)&&!document.getElementById('modal')?.open&&!fullMap.open&&nearMerchant){e.preventDefault();useMerchant(nearMerchant)}});
function updateMerchants(){if(interior){for(let b of merchantPins.values())b.hidden=true;nearMerchant=null;tradeBtn.hidden=true;return}let close=null,dmin=Infinity;for(let m of MERCHANTS){let d=Math.hypot(pos.x-m.x,pos.z-m.z),can=merchantOpen(m.id),p=can&&d<13&&vp&&projectPoint(m.x,terrain(m.x,m.z)+1.55,m.z);let b=merchantPins.get(m.id);if(!b&&!p)continue;if(!b){b=document.createElement('button');b.className='merchant-pin';b.textContent='¤';b.title=m.name;b.setAttribute('aria-label',m.name);b.onclick=()=>useMerchant(m);world.append(b);merchantPins.set(m.id,b)}b.hidden=!p;if(p){pinAt(b,p)}if(can&&gateFor(pos.x,pos.z)===m.id&&d<3.2&&d<dmin){dmin=d;close=m}}
 nearMerchant=close;tradeBtn.hidden=!close;if(close)tradeBtn.textContent='G · '+close.name}
function drawMerchantGlyph(ctx,x,z,m,sc=1){ctx.save();ctx.translate(x,z);ctx.scale(sc,sc);ctx.fillStyle=merchantOpen(m.id)?'#d6bd79':'#666155';ctx.strokeStyle='#30271d';ctx.lineWidth=1;ctx.beginPath();ctx.rect(-5,-5,10,10);ctx.fill();ctx.stroke();ctx.fillStyle='#342e22';ctx.font='bold 8px Arial';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText('¤',0,.4);ctx.restore()}

let lastGeometry=-100,geometryDirty=true,lastHUD=-100,lastMini=-100;
function paint(){resize();pinWidth=world.clientWidth;pinHeight=world.clientHeight;let beat=artCelebration67&&!photo67?.active&&!audioPrefs().reduce&&!walking&&!combatWorld?.active()?Math.max(0,1-(performance.now()-artCelebration67)/2200):0,cz67=zoom*(1-.055*Math.sin(Math.PI*beat));let eye=[camera.x+Math.sin(yaw)*cz67*Math.cos(pitch),h(camera.x,camera.z)+cz67*Math.sin(pitch),camera.z+Math.cos(yaw)*cz67*Math.cos(pitch)],target=[camera.x,h(camera.x,camera.z)+(photo67?.active?photo67.height:.68),camera.z];vp=mult(perspective(photo67?.active?photo67.fov*Math.PI/180:Math.PI/3.15,canvas.width/canvas.height,.12,95),lookAt(eye,target));let hd=hdRender.active?.();if(!hd||!dynamic.length||sceneTick-lastGeometry>=(hd?150:85)||geometryDirty){buildAvatar(!hd);lastGeometry=sceneTick;geometryDirty=false}if(!hdRender.draw(eye,target,dynamic)){if(hd)buildAvatar(true);canvas.style.filter='none';let day=(window.irlArt67?.clock(climateState,photo67)||climateState).daylight,lights=nearbyLamps();classicLampData.fill(999);for(let i=0;i<lights.length;i++){let p=lights[i];classicLampData.set([p.x,p.y,p.z],i*3)}gl.uniform1f(uDay,day);gl.uniform3fv(uLamps,classicLampData);gl.clearColor(.055+.415*day,.08+.48*day,.14+.18*day,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.uniformMatrix4fv(uVP,false,vp);gl.uniform3fv(uCam,eye);gl.uniform1f(uTime,performance.now()/1000);bind(staticBuf);gl.drawArrays(gl.TRIANGLES,0,staticCount);gl.bindBuffer(gl.ARRAY_BUFFER,dynBuf);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(dynamic),gl.DYNAMIC_DRAW);bind(dynBuf);gl.drawArrays(gl.TRIANGLES,0,dynamic.length/6);}if(photoCapture67){photoCapture67=false;capturePhoto67(canvas)}if(!photo67?.active||!photo67.clean)combatFX61?.draw(sceneTick);projectName();if(sceneTick-lastMini>100){lastMini=sceneTick;minimap()}updateQuestHUD();updateWaypointHUD();updateMerchants();updateNPCLabels();updateLiveLabels();updateBossPin();combatWorld?.updateUI(sceneTick);updateRoomButton();updateCuriosity();label.textContent=region(pos.x,pos.z);let tag=world.querySelector('.worldfoot>.tag');if(tag)tag.textContent='⚑ '+region(pos.x,pos.z);force=false}

// Three.js r160.1, MIT; opt-in high-definition rendering on a separate canvas.
// The legacy WebGL renderer is retained in full and continues if the engine fails.
const hdRender=(()=>{
let T=window.irlThree;if(!T)return {draw:()=>false};
let artisanAssets=null;let enemyAssets=null;let renderer,layer,scene,cam,light,hemi,nightFill,groundMesh,propsMesh,actor,waterMesh,waterMat,waterUniform={value:0},skyDay={value:1},skyCloud={value:0},skyGold={value:0},skyTime={value:0},skySun={value:null},skyDome,badge,failed=false,disposed=false;
const waterSurfaces=[];
const linear=v=>v<=.04045?v/12.92:Math.pow((v+.055)/1.055,2.4);

let hdAtlas=null,environmentTarget=null,natureSystem=null,cinematicSystem=null,atmosphereSystem=null,terrainSystem=null;const litMaterials=new Set(),terrainLods=[],groundMaterialMeshes=[];let terrainShaderFallback='',lastGroundLod={x:Infinity,z:Infinity,mode:''};
function materialAtlas(){
 if(hdAtlas)return hdAtlas;const size=256,pad=8,inner=size-2*pad,can=document.createElement('canvas');can.width=size*4;can.height=size*2;const ctx=can.getContext('2d'),img=ctx.createImageData(can.width,can.height),data=img.data;
 const fract=x=>x-Math.floor(x),wrap=(x,n)=>(x%n+n)%n,cl=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),hash=(x,y,n=0)=>{let v=Math.imul(x+73856093,19349663)^Math.imul(y+83492791,73856093)^Math.imul(n+97531,83492791);v=Math.imul(v^(v>>>13),1274126177);return ((v^(v>>>16))>>>0)/4294967295};
 const ease=t=>t*t*(3-2*t);
 function noise(u,v,n,seed){let x=u*n,y=v*n,i=Math.floor(x),j=Math.floor(y),a=ease(fract(x)),b=ease(fract(y)),p=(dx,dy)=>hash(wrap(i+dx,n),wrap(j+dy,n),seed);return (p(0,0)*(1-a)+p(1,0)*a)*(1-b)+(p(0,1)*(1-a)+p(1,1)*a)*b}
 function cells(u,v,nx,ny,seed){let x=u*nx,y=v*ny,i=Math.floor(x),j=Math.floor(y),a=99,b=99,id=0;for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){let ix=i+dx,iy=j+dy,r=hash(wrap(ix,nx),wrap(iy,ny),seed),q=hash(wrap(ix,nx),wrap(iy,ny),seed+11),d=Math.hypot(ix+.5+(r-.5)*.62-x,iy+.5+(q-.5)*.62-y);if(d<a){b=a;a=d;id=r}else if(d<b)b=d}return [a,b-a,id]}
 for(let k=0;k<8;k++)for(let py=0;py<size;py++)for(let px=0;px<size;px++){let u=fract((px-pad)/inner),v=fract((py-pad)/inner),n=noise(u,v,8,k+1),fine=noise(u,v,64,k+7),grain=hash(px%inner,py%inner,k),val=.5,rel=.5;
 if(k===0){let blades=Math.abs(Math.sin((u*83+noise(u,v,16,8)*2.1)*Math.PI*2));val=.50+(n-.5)*.23+(fine-.5)*.27+(grain-.5)*.15+(blades-.5)*.09;rel=val}
 if(k===1){let [d,edge,id]=cells(u,v,13,15,19),pebble=cl((.30-d)*4);val=.52+(n-.5)*.20+(fine-.5)*.21+(grain-.5)*.16+pebble*(id-.25)*.14;rel=.47+pebble*.1+(fine-.5)*.16}
 if(k===2){let row=Math.floor(v*7),yy=fract(v*7),xx=fract(u*4+(row%2)*.5),m=ease(cl(Math.min(xx,1-xx,yy,1-yy)*17)),id=hash(Math.floor(u*4+(row%2)*.5)%4,row,29);val=.36+m*(.28+id*.14)+(fine-.5)*.11;rel=.23+m*.52+(fine-.5)*.09}
 if(k===3){let plank=fract(u*5),m=cl(Math.min(plank,1-plank)*40),rings=Math.sin((u*36+noise(u,v,5,39)*1.8+noise(u,v,12,41)*.3)*Math.PI*2);val=.36+m*.25+rings*.13+(fine-.5)*.11;rel=.33+m*.28+rings*.065}
 if(k===4){let weave=(Math.sin(u*96*Math.PI*2)*Math.sin(v*96*Math.PI*2));val=.57+weave*.11+(n-.5)*.17+(fine-.5)*.07;rel=.50+weave*.11}
 if(k===5){let [d,edge,id]=cells(u,v,15,17,51);let leaf=cl((edge-.018)*9);val=.31+leaf*(.23+id*.23)+(fine-.5)*.13;rel=.29+leaf*.40-d*.08}
 if(k===6){let row=Math.floor(v*9),yy=fract(v*9),xx=fract(u*7+(row%2)*.5),edge=cl(Math.min(xx,1-xx)*35),m=cl(yy*18);val=.25+edge*m*(.31+hash(Math.floor(u*7+(row%2)*.5)%7,row,66)*.17)+(fine-.5)*.12;rel=.15+edge*m*.50+yy*.17}
 if(k===7){val=.43+(n-.5)*.24+(fine-.5)*.22+(grain-.5)*.12;rel=val}
 let x=(k%4)*size+px,y=Math.floor(k/4)*size+py,i=(y*can.width+x)*4;data[i]=Math.round(cl(val)*255);data[i+1]=Math.round(cl(rel)*255);data[i+2]=data[i];data[i+3]=255}
 ctx.putImageData(img,0,0);hdAtlas=new T.CanvasTexture(can);hdAtlas.colorSpace=T.NoColorSpace;hdAtlas.wrapS=hdAtlas.wrapT=T.ClampToEdgeWrapping;hdAtlas.anisotropy=Math.min(16,renderer.capabilities.getMaxAnisotropy());hdAtlas.magFilter=T.LinearFilter;hdAtlas.minFilter=T.LinearMipmapLinearFilter;return hdAtlas
}
// Seamless architecture atlas: albedo luminance and relief, independent of terrain and actor materials.
let archAtlas=null;
function architectureAtlas(){
 if(archAtlas)return archAtlas;
 const size=256,pad=8,inner=size-2*pad,can=document.createElement('canvas');can.width=4*size;can.height=2*size;
 const ctx=can.getContext('2d'),im=ctx.createImageData(can.width,can.height),data=im.data;
 const F=x=>x-Math.floor(x),C=(x,a=0,b=1)=>Math.max(a,Math.min(b,x)),W=(x,n)=>(x%n+n)%n;
 const hash=(x,y,n=0)=>{let v=Math.imul(x+73856093,19349663)^Math.imul(y+83492791,73856093)^Math.imul(n+97531,83492791);v=Math.imul(v^(v>>>13),1274126177);return ((v^(v>>>16))>>>0)/4294967295};
 const smooth=x=>x*x*(3-2*x),mix=(a,b,t)=>a+(b-a)*t;
 function noise(u,v,n,seed){let x=u*n,y=v*n,i=Math.floor(x),j=Math.floor(y),a=smooth(F(x)),b=smooth(F(y));return mix(mix(hash(W(i,n),W(j,n),seed),hash(W(i+1,n),W(j,n),seed),a),mix(hash(W(i,n),W(j+1,n),seed),hash(W(i+1,n),W(j+1,n),seed),a),b)}
 for(let k=0;k<8;k++)for(let py=0;py<size;py++)for(let px=0;px<size;px++){
  let u=F((px-pad)/inner),v=F((py-pad)/inner),n=noise(u,v,8,31+k),fine=noise(u,v,64,69+k),micro=hash(W(px-pad,inner),W(py-pad,inner),90+k),val=.56,rel=.5;
  if(k===0){let row=Math.floor(v*5),fy=F(v*5),offset=(row%2)*.5+(hash(row,0,3)-.5)*.24,x=u*4+offset,fx=F(x),id=hash(W(Math.floor(x),4),row,17),wear=(n-.5)*.045,face=smooth(C((Math.min(fx,1-fx,fy,1-fy)+wear-.017)*22));val=mix(.37,.55+id*.17,face)+(fine-.5)*.105+(micro-.5)*.05;rel=mix(.20,.68+id*.09,face)+(fine-.5)*.11}
  else if(k===1){let broad=noise(u,v,4,50),pits=Math.pow(C((.28-fine)*3),1.4);val=.64+(broad-.5)*.19+(n-.5)*.13+(fine-.5)*.12+(micro-.5)*.065-pits*.11;rel=.56+(n-.5)*.15+(fine-.5)*.13-pits*.10}
  else if(k===2||k===7){let boards=k===7?7:4,xx=u*boards,row=Math.floor(xx),f=F(xx),joint=smooth(C(Math.min(f,1-f)*55)),grain=Math.sin((u*95+noise(u,v,6,38)*2.1+noise(u,v,16,41)*.32)*Math.PI*2),grain2=Math.sin((u*181+noise(u,v,9,47)*1.25)*Math.PI*2),id=hash(row,0,12),knotX=(row+.36+hash(row,3,44)*.3)/boards,knotY=.20+hash(row,4,44)*.60,dist=Math.hypot((u-knotX)*6,(v-knotY)*1.5),knot=Math.exp(-dist*dist*140)*(.5+.5*Math.sin(dist*110));val=mix(.27,.53+id*.14,joint)+grain*.072+grain2*.023+(fine-.5)*.065-knot*.13;rel=mix(.20,.59,joint)+grain*.055+grain2*.022-knot*.07}
  else if(k===3||k===4){let clay=k===4,ny=clay?7:9,nx=clay?7:8,row=Math.floor(v*ny),fy=F(v*ny),x=u*nx+(row%2)*.5,fx=F(x),id=hash(W(Math.floor(x),nx),row,29),edge=smooth(C(Math.min(fx,1-fx)*44)),lip=smooth(C(fy*24)),curve=clay?Math.sin(fx*Math.PI)*.17:0;val=mix(.26,.51+id*.17+curve,edge*lip)+(n-.5)*.075+(fine-.5)*.10+(micro-.5)*.025;rel=.18+edge*lip*(.43+curve)+fy*.14+(fine-.5)*.055}
  else if(k===5){val=.62+(n-.5)*.16+Math.sin((u+v*.45)*Math.PI*4)*.06+(fine-.5)*.03;rel=.50+(n-.5)*.03}
  else{val=.49+(n-.5)*.19+(fine-.5)*.15+(micro-.5)*.055;rel=.50+(fine-.5)*.10}
  let idx=(((k>>2)*size+py)*can.width+(k%4)*size+px)*4;data[idx]=Math.round(C(val)*255);data[idx+1]=Math.round(C(rel)*255);data[idx+2]=data[idx];data[idx+3]=255;
 }
 ctx.putImageData(im,0,0);archAtlas=new T.CanvasTexture(can);archAtlas.colorSpace=T.NoColorSpace;archAtlas.wrapS=archAtlas.wrapT=T.ClampToEdgeWrapping;archAtlas.anisotropy=Math.min(8,renderer.capabilities.getMaxAnisotropy());archAtlas.magFilter=T.LinearFilter;archAtlas.minFilter=T.LinearMipmapLinearFilter;return archAtlas;
}
// Real photo textures are packed into a shared GPU atlas after loading. The existing
// procedural atlas stays available if a network request or individual asset fails.
const archPhotoMaskA={value:new T.Vector4()},archPhotoMaskB={value:new T.Vector4()};
let archPhotoTex=null,archPhotoPromise=null,archPhotoCount=0;
function architecturePhotoAtlas(){
 if(archPhotoTex)return archPhotoTex;
 let data=new Uint8Array(2048*1024*4);data.fill(128);
 archPhotoTex=new T.DataTexture(data,2048,1024,T.RGBAFormat,T.UnsignedByteType);archPhotoTex.colorSpace=T.NoColorSpace;archPhotoTex.magFilter=T.LinearFilter;archPhotoTex.minFilter=T.LinearMipmapLinearFilter;archPhotoTex.generateMipmaps=true;archPhotoTex.needsUpdate=true;
 return archPhotoTex
}
const PHOTO_ASSETS=[{tile:0,asset:'rustic_stone_wall_02'},{tile:1,asset:'medieval_wall_01'},{tile:2,asset:'roof_planks'},{tile:3,asset:'grey_roof_tiles_02'},{tile:4,asset:'clay_roof_tiles'},{tile:7,asset:'roof_planks'}];
function loadArchitecturePhotos(){if(archPhotoPromise)return archPhotoPromise;
 const safeFile=s=>typeof s==='string'&&/^[a-z0-9_]+\.(jpg|png)$/.test(s);
 const remoteFile=(data,key)=>{let names=key==='diff'?['diff','diffuse','albedo']:['disp','displacement','height','bump'];for(let name of names){let d=Object.entries(data).find(([k])=>k.toLowerCase()===name)?.[1],res=d?.['1k']||d?.['1K'];let url=res?.jpg?.url||res?.png?.url;if(url)return url}return null};
 const loadImage=async url=>{let u=new URL(url,location.href);if(u.origin!==location.origin&&!['dl.polyhaven.org','cdn.polyhaven.com'].includes(u.hostname))throw Error('Unapproved asset origin');let r=await fetch(u,{signal:AbortSignal.timeout(15000),mode:'cors'});if(!r.ok)throw Error('Texture '+r.status);let blob=await r.blob();if(typeof createImageBitmap==='function')return createImageBitmap(blob);let src=URL.createObjectURL(blob);try{return await new Promise((resolve,reject)=>{let image=new Image();image.onload=()=>resolve(image);image.onerror=reject;image.src=src})}finally{URL.revokeObjectURL(src)}};
 const imagePixels=(im)=>{let canvas=document.createElement('canvas');canvas.width=canvas.height=496;let c=canvas.getContext('2d',{willReadFrequently:true});c.drawImage(im,0,0,496,496);let data=c.getImageData(0,0,496,496).data;im.close?.();return data};
 function pack(tile,diff,disp){let data=architecturePhotoAtlas().image.data,n=496;for(let y=0;y<512;y++)for(let x=0;x<512;x++){let sx=(x-8+n)%n,sy=(y-8+n)%n,i=(sy*n+sx)*4,o=(((tile>>2)*512+y)*2048+(tile%4)*512+x)*4;data[o]=diff[i];data[o+1]=diff[i+1];data[o+2]=diff[i+2];data[o+3]=disp?disp[i]:Math.round((diff[i]*.2126+diff[i+1]*.7152+diff[i+2]*.0722)*.7+38)}(tile<4?archPhotoMaskA.value:archPhotoMaskB.value).setComponent(tile%4,1);archPhotoCount++;archPhotoTex.needsUpdate=true;force=true}
 archPhotoPromise=(async()=>{let manifest=[];try{let r=await fetch('./assets/architecture/manifest.json',{signal:AbortSignal.timeout(8000)});if(r.ok)manifest=(await r.json()).textures||[]}catch{}
 let unique=new Map();for(let entry of PHOTO_ASSETS){if(!unique.has(entry.asset))unique.set(entry.asset,[]);unique.get(entry.asset).push(entry)}
 for(let batch of [Array.from(unique.entries()).slice(0,3),Array.from(unique.entries()).slice(3)])await Promise.allSettled(batch.map(async([asset,entries])=>{
  let local=manifest.find(e=>e.asset===asset),diff=null,disp=null;
  if(safeFile(local?.diff)){try{diff=imagePixels(await loadImage('./assets/architecture/'+local.diff));if(safeFile(local.disp))try{disp=imagePixels(await loadImage('./assets/architecture/'+local.disp))}catch{}}catch{}}
  if(!diff){try{let r=await fetch('https://api.polyhaven.com/files/'+asset,{signal:AbortSignal.timeout(10000)});if(!r.ok)throw Error('Asset manifest '+r.status);let d=await r.json();let url=remoteFile(d,'diff');if(!url)throw Error('No diffuse');diff=imagePixels(await loadImage(url));let h=remoteFile(d,'disp');if(h)try{disp=imagePixels(await loadImage(h))}catch{}}catch(e){console.warn('Architecture texture fallback',asset,e);return}}
  for(let entry of entries)pack(entry.tile,diff,disp)
 }));
 return archPhotoCount})().catch(e=>{console.warn('Photo texture loader fallback',e);return archPhotoCount});
 return archPhotoPromise
}
window.irlArchitectureStatus=()=>({photoTiles:archPhotoCount,expected:PHOTO_ASSETS.length,source:'Poly Haven CC0',fallback:'procedural'});
const actorSkinPalette=['#b99471','#a57c59','#c5a17e','#8b654b','#d0ad86','#ce9e77'].map(hex);
function triangleMaterial(arr,i,kind){let r=arr[i+3],g=arr[i+4],b=arr[i+5],x=(arr[i]+arr[i+6]+arr[i+12])/3,y=(arr[i+1]+arr[i+7]+arr[i+13])/3,z=(arr[i+2]+arr[i+8]+arr[i+14])/3,a=[arr[i+6]-arr[i],arr[i+7]-arr[i+1],arr[i+8]-arr[i+2]],c=[arr[i+12]-arr[i],arr[i+13]-arr[i+1],arr[i+14]-arr[i+2]],nn=cross(a,c),up=Math.abs(nn[1])/(Math.hypot(...nn)||1);
 if(kind==='ground')return up>.45&&r>g*1.05&&r>b*1.25?1:0;
 if(kind==='props'&&onBridge(x,z)&&up>.65&&y>.12&&y<.40)return 3;
 if(kind==='actor'){if(actorSkinPalette.some(c=>Math.hypot(r-c[0],g-c[1],b-c[2])<.045))return 7;if(Math.max(r,g,b)-Math.min(r,g,b)<.10&&Math.max(r,g,b)>.38)return 8;return 4;}
 if(g>r*1.08&&g>b*1.18)return 5;
 if(up>.55&&y>terrain(x,z)+1.55&&r>g*1.08&&g>b*1.1)return 6;
 if(up>.7&&y<terrain(x,z)+.14&&r>=g&&g>=b)return 7;
 if(r>g*1.13&&g>b*1.12)return 3;
 if(Math.max(r,g,b)-Math.min(r,g,b)<.17||r>g&&g>b&&r-b<.25)return 2;
 return 4
}
function makeGeo(arr,kind='actor'){let n=arr.length/6,p=new Float32Array(n*3),c=new Float32Array(n*3),ids=new Float32Array(n);for(let i=0,j=0;i<arr.length;i+=6,j+=3){p[j]=arr[i];p[j+1]=arr[i+1];p[j+2]=arr[i+2];let rgb=[arr[i+3],arr[i+4],arr[i+5]];if(kind==='ground'){let broad=1+.027*Math.sin(p[j]*.35)*Math.cos(p[j+2]*.31);rgb=rgb.map(v=>clamp(v*broad,0,1))}c[j]=linear(rgb[0]);c[j+1]=linear(rgb[1]);c[j+2]=linear(rgb[2]);if(i%18===0){let k=arr.architecture?.get(i)||triangleMaterial(arr,i,kind);ids[i/6]=ids[i/6+1]=ids[i/6+2]=k}}let g=new T.BufferGeometry();if(kind==='props'){let height=new Float32Array(n);for(let i=0;i<n;i++)if(ids[i]===18||ids[i]===20)height[i]=clamp(p[i*3+1]-terrain(p[i*3],p[i*3+2]),0,.72);g.setAttribute('plantHeight',new T.BufferAttribute(height,1))}g.setAttribute('position',new T.BufferAttribute(p,3));g.setAttribute('color',new T.BufferAttribute(c,3));g.setAttribute('eldMat',new T.BufferAttribute(ids,1));g.computeVertexNormals();return g}
function softenActor(g,character=false){let p=g.attributes.position,n=g.attributes.normal,a=n.array,ids=g.attributes.eldMat?.array,groups=new Map();for(let i=0;i<p.count;i++){let k=Math.round(p.getX(i)*10000)+','+Math.round(p.getY(i)*10000)+','+Math.round(p.getZ(i)*10000)+','+(ids?.[i]||0);let q=groups.get(k);if(!q)groups.set(k,q=[]);q.push(i)}let original=a.slice();for(let q of groups.values()){if(q.length<2||q.length>48)continue;for(let i of q){let x=0,y=0,z=0,ix=original[i*3],iy=original[i*3+1],iz=original[i*3+2];for(let j of q){let jx=original[j*3],jy=original[j*3+1],jz=original[j*3+2];if(ix*jx+iy*jy+iz*jz>(character?.30:.56)){x+=jx;y+=jy;z+=jz}}let m=Math.hypot(x,y,z)||1;a[i*3]=x/m;a[i*3+1]=y/m;a[i*3+2]=z/m}}n.needsUpdate=true;return g}


function makeEnvironment(){let c=document.createElement('canvas');c.width=512;c.height=256;let ctx=c.getContext('2d'),im=ctx.createImageData(c.width,c.height);for(let y=0;y<c.height;y++)for(let x=0;x<c.width;x++){let v=y/(c.height-1),u=x/(c.width-1),alt=Math.cos(v*Math.PI),ang=u*Math.PI*2,sky=Math.max(0,alt),ground=Math.max(0,-alt),sun=Math.pow(Math.max(0,Math.cos(ang-1.6)*Math.sin(v*Math.PI)*.72+alt*.69),28),cloud=.5+.5*Math.sin(ang*3+v*16)*Math.cos(ang*7-v*10),i=(y*c.width+x)*4;let rgb=[.64-.30*sky-.31*ground,.72-.24*sky-.36*ground,.79-.09*sky-.48*ground];for(let k=0;k<3;k++)im.data[i+k]=Math.round(255*clamp(rgb[k]+sun*(k===2?.22:.50)+cloud*.045*sky,0,1));im.data[i+3]=255}ctx.putImageData(im,0,0);let tex=new T.CanvasTexture(c);tex.colorSpace=T.SRGBColorSpace;tex.mapping=T.EquirectangularReflectionMapping;let pmrem=new T.PMREMGenerator(renderer);try{environmentTarget=pmrem.fromEquirectangular(tex);scene.environment=environmentTarget.texture}finally{tex.dispose();pmrem.dispose()}}
function surface(kind){
 let m=new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:kind==='actor'?.67:.85,metalness:kind==='actor'?.025:.015});
 m.envMapIntensity=.55;litMaterials.add(m);m.onBeforeCompile=shader=>{
 shader.uniforms.eldAtlas={value:materialAtlas()};shader.uniforms.eldArchAtlas={value:architectureAtlas()};shader.uniforms.eldArchPhoto={value:architecturePhotoAtlas()};shader.uniforms.eldPhotoA=archPhotoMaskA;shader.uniforms.eldPhotoB=archPhotoMaskB;shader.uniforms.jetTime=waterUniform;shader.uniforms.eldSurfaceDay=skyDay;shader.uniforms.eldWet={value:0};m.userData.wetUniform=shader.uniforms.eldWet;if(natureSystem?.ground.rock){shader.uniforms.eldRockPhoto=natureSystem.ground.rock;shader.uniforms.eldRockReady=natureSystem.ground.rockReady;}if(kind==='ground'&&natureSystem){let n=natureSystem.ground;shader.uniforms.eldGrassPhoto=n.grass;shader.uniforms.eldForestPhoto=n.forest;shader.uniforms.eldLitterPhoto=n.litter;shader.uniforms.eldNatureReady=n.ready;}
 shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nattribute float eldMat;varying float vEldMat;varying vec3 vEldPos;varying vec3 vEldNormal;').replace('#include <begin_vertex>','#include <begin_vertex>\nvEldMat=eldMat;vEldPos=position;vEldNormal=normal;');
 if(kind==='props'){
  shader.uniforms.breezeTime=waterUniform;shader.uniforms.breeze=windVector;
  shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nattribute float plantHeight;uniform vec2 breeze;uniform float breezeTime;')
   .replace('vEldNormal=normal;', 'vEldNormal=normal;float sweep=.58+.43*sin(dot(position.xz,breeze)*.47-breezeTime*2.1);transformed.xz+=breeze*sweep*plantHeight*(.22+plantHeight)*.55;');
 }
 shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nuniform sampler2D eldAtlas;uniform sampler2D eldArchAtlas;uniform sampler2D eldArchPhoto;uniform vec4 eldPhotoA;uniform vec4 eldPhotoB;uniform float jetTime;uniform float eldSurfaceDay;uniform float eldWet;varying float vEldMat;varying vec3 vEldPos;varying vec3 vEldNormal;\nvec2 eldUV(vec2 uv,float id){vec2 tile=vec2(mod(id,4.0),floor(id/4.0));vec2 p=(fract(uv)*240.0+8.0)/256.0;return (tile+p)/vec2(4.0,2.0);}\nvec2 eldSample(vec2 uv,float id){vec2 t=eldUV(uv,id);t.y=1.0-t.y;return texture2D(eldAtlas,t).rg;}\nvec2 eldArchSample(vec2 uv,float id){vec2 tile=vec2(mod(id,4.0),floor(id/4.0));vec2 p=(fract(uv)*240.0+8.0)/256.0;vec2 t=(tile+p)/vec2(4.0,2.0);t.y=1.0-t.y;return texture2D(eldArchAtlas,t).rg;}\nfloat eldPhotoReady(float id){return id<.5?eldPhotoA.x:id<1.5?eldPhotoA.y:id<2.5?eldPhotoA.z:id<3.5?eldPhotoA.w:id<4.5?eldPhotoB.x:id<5.5?eldPhotoB.y:id<6.5?eldPhotoB.z:eldPhotoB.w;}\nvec4 eldPhotoSample(vec2 uv,float id){vec2 tile=vec2(mod(id,4.0),floor(id/4.0));vec2 p=(fract(uv)*496.0+8.0)/512.0;return texture2D(eldArchPhoto,(tile+p)/vec2(4.0,2.0));}')
 .replace('#include <color_fragment>','#include <color_fragment>\nfloat materialID=floor(vEldMat+.5);bool eldSoil=materialID>16.5&&materialID<17.5;bool eldLeaf=materialID>17.5&&materialID<18.5;bool eldRock=materialID>18.5&&materialID<19.5;bool eldInlay=materialID>20.5;bool eldPetal=materialID>19.5&&materialID<20.5;float mid=eldSoil?1.0:eldLeaf?5.0:eldRock?2.0:eldPetal?4.0:min(materialID,7.0);vec3 en=vEldNormal/max(length(vEldNormal),.0001);vec3 weights=pow(abs(en),vec3(3.0));weights/=max(dot(weights,vec3(1.0)),.0001);float freq=mid<.5?.7:mid<1.5?.55:mid<2.5?1.0:mid<3.5?.85:mid<4.5?3.5:mid<5.5?1.1:mid<6.5?.65:.8;vec2 mx=eldSample(vEldPos.zy*freq,mid),my=eldSample(vEldPos.xz*freq,mid),mz=eldSample(vEldPos.xy*freq,mid);vec2 eldSurfaceSample=mx*weights.x+my*weights.y+mz*weights.z;bool eldArchitecture=materialID>=8.5&&materialID<16.5;float aid=clamp(materialID-9.0,0.0,7.0);float photoReady=eldArchitecture?eldPhotoReady(aid):0.0;vec4 photo=vec4(.5);if(eldArchitecture){float af=aid<.5?.92:aid<1.5?.65:aid<2.5?1.12:aid<4.5?.90:aid<5.5?.85:aid<6.5?1.8:1.04;vec3 aw=pow(abs(en),vec3(6.0));aw/=max(dot(aw,vec3(1.0)),.0001);if(photoReady>.5){float scale=aid<.5?.7:aid<1.5?.5:aid<2.5?1.15:aid<3.5?.67:aid<4.5?.45:.9;photo=eldPhotoSample(vEldPos.zy*scale,aid)*aw.x+eldPhotoSample(vEldPos.xz*scale,aid)*aw.y+eldPhotoSample(vEldPos.xy*scale,aid)*aw.z;eldSurfaceSample=vec2(dot(photo.rgb,vec3(.2126,.7152,.0722)),photo.a);}else eldSurfaceSample=eldArchSample(vEldPos.zy*af,aid)*aw.x+eldArchSample(vEldPos.xz*af,aid)*aw.y+eldArchSample(vEldPos.xy*af,aid)*aw.z;}' + (kind==='ground'?'float eldRoadBlend=smoothstep(.02,.13,vColor.r-vColor.g);vec2 eldGrass=eldSample(vEldPos.xz*.75,0.0),eldGravel=eldSample(vEldPos.xz*.65,1.0);eldSurfaceSample=mix(eldGrass,eldGravel,eldRoadBlend);':'') + 'if(eldRock){float strata=.5+.5*sin(vEldPos.y*19.0+sin(vEldPos.x*3.0+vEldPos.z*4.0)*2.1);float grain=.5+.5*sin(vEldPos.x*31.0+sin(vEldPos.z*27.0+vEldPos.y*19.0)*2.0);eldSurfaceSample=vec2(.48+strata*.13+grain*.08,.42+strata*.12+grain*.09);diffuseColor.rgb*=.82+eldSurfaceSample.r*.32;}if(eldPetal){eldSurfaceSample=vec2(.72,.5);}if(eldSoil){vec2 grit=eldSample(vEldPos.xz*1.35,1.0),micro=eldSample(vEldPos.xz*4.3,1.0);eldSurfaceSample=mix(grit,micro,.30);diffuseColor.rgb*=.78+grit.r*.46;}if(eldLeaf){eldSurfaceSample=vec2(.65,.5);diffuseColor.rgb*=1.08;}if(eldInlay){eldSurfaceSample=vec2(.53,.5);}if(materialID>22.5){vec3 wood=materialID<23.5?vEldPos.yzx:materialID<24.5?vEldPos.xzy:vEldPos.xyz;float warp=sin(wood.z*2.3+wood.x*6.)*.24;float ring=length(wood.xy+vec2(.27,.39))*48.+warp;float fiber=sin(ring+sin(ring*.41))*exp(-fwidth(ring));diffuseColor.rgb*=.99+.075*fiber;eldSurfaceSample.g=.50+.027*fiber;}if(materialID>21.5&&materialID<22.5){float bead=.5+.5*sin(vEldPos.y*96.+jetTime*14.+vEldPos.x*12.);diffuseColor.rgb=mix(vec3(.075,.22,.24),vec3(.58,.75,.72),bead*bead);}float eldRelief=mix(eldSurfaceSample.g,.5,smoothstep(12.0,45.0,length(vViewPosition)));float strength=mid<1.5?.48:mid<2.5?.52:mid<3.5?.48:mid<4.5?.18:mid<5.5?.46:mid<6.5?.48:.045;diffuseColor.rgb*=mix(1.0, mid>6.5? .96+eldSurfaceSample.r*.08 : .48+eldSurfaceSample.r*1.02,strength*(1.0-.45*smoothstep(22.0,75.0,length(vViewPosition))));if(eldArchitecture){float detail=aid<.5?.85:aid<1.5?.57:aid<2.5?.82:aid<4.5?.88:aid<5.5?.36:.68;diffuseColor.rgb*=mix(1.0,.48+eldSurfaceSample.r*1.05,detail*(1.0-.42*smoothstep(18.0,60.0,length(vViewPosition))));if(photoReady>.5){vec3 tint=pow(max(vColor.rgb,vec3(.005)),vec3(.33));vec3 realColor=pow(max(photo.rgb,vec3(.005)),vec3(2.2));vec3 coloured=realColor*mix(vec3(.86),tint*1.35,.44);diffuseColor.rgb=mix(diffuseColor.rgb,coloured,.86);}}')
 .replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nroughnessFactor=eldInlay?.64:eldRock?.93:eldPetal?.88:eldSoil?.94:eldLeaf?.78:eldArchitecture?(aid<1.5?.88:aid<2.5?.74:aid<3.5?.69:aid<4.5?.75:aid<5.5?.23:aid<6.5?.50:.69):materialID>7.5?.28:mid>6.5?.68:mid>5.5?.66:mid>4.5?.84:mid>3.5?.85:mid>2.5?.63:mid>1.5?.82:.90;roughnessFactor=mix(roughnessFactor,max(.30,roughnessFactor*.58),eldWet*(eldArchitecture&&aid>4.5?.24:.72));diffuseColor.rgb*=1.-eldWet*.10;').replace('#include <metalnessmap_fragment>','#include <metalnessmap_fragment>\nmetalnessFactor=eldInlay||eldSoil||eldLeaf||eldRock||eldPetal?0.0:eldArchitecture?(aid>5.5&&aid<6.5?.62:aid>4.5&&aid<5.5?.10:.01):materialID>7.5?.54:mid>2.5&&mid<3.5?.035:.005;')
 .replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\nvec3 esx=dFdx(-vViewPosition),esy=dFdy(-vViewPosition);vec3 er1=cross(esy,normal),er2=cross(normal,esx);float ed=dot(esx,er1);vec3 eg=sign(ed)*(dFdx(eldRelief)*er1+dFdy(eldRelief)*er2);normal=normalize(max(abs(ed),.0000001)*normal-eg*(eldArchitecture?(aid<.5?.024:aid<1.5?.007:aid<2.5?.012:aid<4.5?.021:aid<5.5?.0015:.008):mid<1.5?.020:mid<2.5?.017:mid<3.5?.008:mid<4.5?.0018:mid<5.5?.011:mid<6.5?.012:.0002));')
 .replace('#include <opaque_fragment>','float eldRim=pow(1.0-clamp(abs(dot(normal,normalize(vViewPosition))),0.0,1.0),3.0);vec3 eldSkyNormal=inverseTransformDirection(normal,viewMatrix);float eldSkyFacing=clamp(eldSkyNormal.y*.5+.5,0.0,1.0);vec3 eldSkyTint=mix(vec3(.08,.11,.18),vec3(.31,.43,.55),eldSurfaceDay);if(eldLeaf||eldPetal)outgoingLight+=diffuseColor.rgb*.16*eldSurfaceDay;outgoingLight+=eldSkyTint*eldSkyFacing*(materialID>7.5&&materialID<8.5?.22+eldRim*.28:eldRim*.035);\n#include <opaque_fragment>');
 if(natureSystem?.ground.rock){shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nuniform sampler2D eldRockPhoto;uniform float eldRockReady;').replace('#include <roughnessmap_fragment>','if(eldRock&&eldRockReady>.5){vec3 rp=texture2D(eldRockPhoto,vEldPos.zy*.92).rgb*weights.x+texture2D(eldRockPhoto,vEldPos.xz*.92).rgb*weights.y+texture2D(eldRockPhoto,vEldPos.xy*.92).rgb*weights.z;diffuseColor.rgb=mix(diffuseColor.rgb,rp*mix(vec3(.38),vColor.rgb,.60),.62);}\n#include <roughnessmap_fragment>')}
 if(kind==='ground'&&natureSystem){shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nuniform sampler2D eldGrassPhoto;uniform sampler2D eldForestPhoto;uniform sampler2D eldLitterPhoto;uniform vec3 eldNatureReady;').replace('#include <roughnessmap_fragment>','float eldWoodland=smoothstep(23.0,39.0,-vEldPos.x);float eldMarsh=smoothstep(27.0,40.0,vEldPos.z);float eldTrees=max(eldWoodland,eldMarsh*.55);float eldPatch=.5+.5*sin(vEldPos.x*.49)*cos(vEldPos.z*.63);vec3 eldGrassRGB=pow(max(texture2D(eldGrassPhoto,vEldPos.xz*.52).rgb,vec3(.001)),vec3(2.2));vec3 eldForestRGB=pow(max(texture2D(eldForestPhoto,vEldPos.xz*.64).rgb,vec3(.001)),vec3(2.2));vec3 eldLitterRGB=pow(max(texture2D(eldLitterPhoto,vEldPos.xz*.65).rgb,vec3(.001)),vec3(2.2));vec3 eldNat=mix(diffuseColor.rgb,eldGrassRGB,eldNatureReady.x*.72);eldNat=mix(eldNat,eldForestRGB,eldNatureReady.y*eldTrees*.74);eldNat=mix(eldNat,eldLitterRGB,eldNatureReady.z*eldWoodland*smoothstep(.72,.93,eldPatch)*.62);diffuseColor.rgb=mix(diffuseColor.rgb,eldNat,(1.0-eldRoadBlend)*.91);\n#include <roughnessmap_fragment>')}
 };m.customProgramCacheKey=()=> 'eldervale-nature-v48-'+kind+(kind==='ground'&&natureSystem?'-photo':'');return m
}
// Single-pass water: world-space waves, analytic sky reflection and continuous time.
const windVector={value:new T.Vector2()};
const weatherField=new T.TextureLoader().load('./assets/atmosphere/weather-field.png');
weatherField.wrapS=weatherField.wrapT=T.RepeatWrapping;
weatherField.minFilter=T.LinearMipmapLinearFilter;
const cloudPhotoReady={value:0};
const cloudPhoto=new T.TextureLoader().load('./assets/atmosphere/highveld-clouds.webp',()=>{cloudPhotoReady.value=1;force=true});
cloudPhoto.wrapS=T.RepeatWrapping;
const cloudSampling=`
 uniform sampler2D cloudPlate;
 uniform float cloudPlateReady;
 vec2 sampleCloudPlate(vec3 direction,vec3 sun,float time){
  vec3 d=normalize(direction);
  float azimuth=atan(d.z,d.x)-atan(sun.z,sun.x);
  vec2 uv=vec2(azimuth*.15915494+.595+sin(time*.00030)*.012,asin(clamp(d.y,0.,1.))*.63661977);
  return texture2D(cloudPlate,uv).rg;
 }`;
function waterMaterial(){
 const material=new T.MeshPhongMaterial({side:T.DoubleSide,shininess:58,specular:0x383e40});
 material.onBeforeCompile=shader=>{
  Object.assign(shader.uniforms,{eldTime:waterUniform,eldDay:skyDay,eldCloud:skyCloud,eldGold:skyGold,eldSun:skySun,cloudPlate:{value:cloudPhoto},cloudPlateReady:cloudPhotoReady,field:{value:weatherField},riverScale:{value:worldScale},halfWidth:{value:riverWidth},rain:{value:0}});
  material.userData.rainUniform=shader.uniforms.rain;
  shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 surfacePoint;').replace('#include <worldpos_vertex>','#include <worldpos_vertex>\nsurfacePoint=(modelMatrix*vec4(transformed,1.)).xyz;');
  shader.fragmentShader=shader.fragmentShader.replace('#include <common>',`#include <common>
   ${cloudSampling}
   uniform sampler2D field;
   varying vec3 surfacePoint;
   uniform float eldTime,eldDay,eldCloud,eldGold,rain,riverScale,halfWidth;
   uniform vec3 eldSun;`)
   .replace('#include <color_fragment>',`#include <color_fragment>
   vec2 p=surfacePoint.xz;
   float center=riverScale*(15.+1.25*sin(p.y*.105/riverScale));
   float fromShore=max(0.,halfWidth-abs(p.x-center));
   float depth=smoothstep(.04,3.8,fromShore);
   vec2 flow=vec2(p.x-center,p.y);
   vec2 bends=texture2D(field,flow*.046+vec2(0.,-eldTime*.005)).gb-.5;
   vec2 waves=texture2D(field,flow*vec2(.055,.114)+bends*.08+vec2(.003,-.013)*eldTime).gb-.5;
   vec2 capillary=texture2D(field,flow*vec2(.21,.37)-vec2(.012,.035)*eldTime).rg-.5;
   vec3 waveN=normalize(vec3(waves.x*.16+capillary.x*.055,1.,waves.y*.115+capillary.y*(.045+rain*.08)));
   vec3 viewDir=normalize(cameraPosition-surfacePoint);

   waveN=normalize(waveN+vec3(.011*sin(flow.y*9.+bends.x*5.+eldTime),0.,.018*cos(flow.y*12.+flow.x*2.+waves.x*7.-eldTime*1.6)));
   float current=eldTime*(.42+.43*depth);
   vec2 advected=vec2(flow.x+.22*sin(flow.y*.75),flow.y-current);
   float eddy=texture2D(field,advected*vec2(.16,.074)).g;
   float crest=sin(advected.y*5.8+flow.x*1.4+eddy*9.);
   float streak=smoothstep(.66,.95,crest)*smoothstep(.39,.66,eddy);
   waveN=normalize(waveN+vec3(.045,.0,.095)*crest);
   vec3 reflected=reflect(-viewDir,waveN);
   float grazing=pow(1.-clamp(dot(viewDir,waveN),0.,1.),3.);
   vec2 bedUV=p*.14+waveN.xz*.40;
   float silt=texture2D(field,bedUV).r,gravel=texture2D(field,bedUV*2.9).g;
   vec3 sediment=mix(vec3(.108,.088,.054),vec3(.27,.263,.18),silt*.65+gravel*.35);
   vec3 water=mix(vec3(.037,.145,.142),vec3(.011,.068,.080),depth);
   diffuseColor.rgb=mix(sediment,water,.30+depth*.70);
   float sunlit=max(0.,dot(waveN,eldSun));
   float filament=1.-smoothstep(.012,.055,abs(waves.x-capillary.y*.65));
   diffuseColor.rgb+=vec3(.040,.047,.030)*filament*(1.-depth)*eldDay*sunlit;
   vec3 horizon=mix(vec3(.065,.095,.17),vec3(.55,.68,.77),eldDay);
   horizon=mix(horizon,vec3(.87,.49,.27),eldGold*.52);
   vec3 sky=mix(horizon,mix(vec3(.020,.039,.095),vec3(.11,.32,.54),eldDay),sqrt(clamp(reflected.y,0.,1.)));
   vec2 skyUV=reflected.xz/(.21+max(0.,reflected.y))*.16+vec2(eldTime*.001,0.);
   float reflectedCloud=smoothstep(.59-eldCloud*.18,.72-eldCloud*.18,texture2D(field,skyUV).r);
   vec2 cloudImage=sampleCloudPlate(reflected,eldSun,eldTime);
   reflectedCloud=mix(reflectedCloud,cloudImage.r*(.48+.52*eldCloud),cloudPlateReady);
   sky=mix(sky,mix(vec3(.075,.10,.16),vec3(.46,.52,.57)+cloudImage.g*.3,eldDay),reflectedCloud*.78);`)
   .replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\nnormal=normalize(mat3(viewMatrix)*waveN);')
   .replace('#include <opaque_fragment>',`float glitter=pow(max(0.,dot(reflected,eldSun)),170.)*eldDay*(1.-eldCloud*.8);
   outgoingLight=mix(outgoingLight,sky,.085+.74*grazing)+vec3(.066,.105,.108)*streak*(.36+.64*eldDay)+vec3(1.,.84,.58)*glitter*.42;
   #include <opaque_fragment>`);
 };
 material.customProgramCacheKey=()=> 'eldervale-river-49';
 return material;
}
let localLights=[],lampOrbs=[],roomShells=new Map(),interiorMesh=null,shownRoom=null,shownHomeSignature='',interiorEngine=null,outdoorMeshes=[],outdoorVisibility=null;
function makeSky(){skySun.value=new T.Vector3(-.6,.7,.4).normalize();
 const moonPhase={value:((Date.now()/86400000-10957.7597)%29.53059+29.53059)%29.53059/29.53059},storm={value:0};window.irlSkyWeather=()=>{storm.value=climate.code>=95?.8:climate.rain>0?.36:0};
 let mat=new T.ShaderMaterial({side:T.BackSide,depthWrite:false,uniforms:{day:skyDay,cloud:skyCloud,gold:skyGold,time:skyTime,sunDir:skySun,cloudPlate:{value:cloudPhoto},cloudPlateReady:cloudPhotoReady,field:{value:weatherField},moonPhase,storm},vertexShader:'varying vec3 vSky;void main(){vSky=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',fragmentShader:`${cloudSampling}
 varying vec3 vSky;uniform sampler2D field;uniform float day;uniform float cloud;uniform float gold;uniform float time;uniform vec3 sunDir;uniform float moonPhase;uniform float storm;
 float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
 void main(){vec3 d=normalize(vSky);float h=max(0.,d.y),sun=max(0.,dot(d,sunDir));vec3 horizon=mix(vec3(.067,.093,.17),vec3(.69,.78,.85),day);vec3 zenith=mix(vec3(.009,.025,.073),vec3(.075,.28,.61),day);horizon=mix(horizon,vec3(.99,.42,.18),gold*(.30+.55*pow(sun,2.)));vec3 col=mix(horizon,zenith,pow(h,.48));col+=vec3(.9,.48,.20)*pow(sun,18.)*gold*.8;col+=vec3(2.4,1.75,.9)*smoothstep(.99945,.99986,sun)*day;col+=vec3(.50,.37,.22)*pow(sun,190.)*day;
 vec3 moonDir=normalize(vec3(-.62,.68,.44));float md=dot(d,moonDir);vec3 right=normalize(cross(vec3(0.,1.,0.),moonDir));float phase=cos(moonPhase*6.283185);float disc=smoothstep(.99942,.99965,md);float limb=smoothstep(-.004,.003,dot(d,right)*sign(sin(moonPhase*6.283185))-.024*phase);col+=vec3(.64,.74,1.)*disc*limb*(1.-day)*1.3;col+=vec3(.07,.10,.18)*pow(max(0.,md),210.)*(1.-day);
 vec2 starUV=vec2(atan(d.z,d.x)*190.,asin(clamp(d.y,-1.,1.))*190.);vec2 cell=floor(starUV),f=fract(starUV)-.5;float st=step(.994,hash(cell))*(1.-smoothstep(.07,.23,length(f)));col+=vec3(.75,.85,1.)*st*(1.-day)*smoothstep(.02,.30,h)*(1.-cloud*.7);
 // A projected cloud deck gives the banks perspective. All bands come from a
 // tileable, mipmapped density field so distant cloud detail fades into haze.
 vec2 drift=vec2(time*.0010,time*.00028);
 vec2 uv=d.xz/(.21+h)*.16+drift;
 vec3 weather=texture2D(field,uv).rgb;
 float erosion=texture2D(field,uv*2.63+weather.gb*.048).g;
 float density=weather.r+(erosion-.5)*.21;
 float threshold=.605-cloud*.22;
 float cover=smoothstep(threshold-.014,threshold+.060,density)*smoothstep(.002,.12,h);
 float thickness=smoothstep(threshold,threshold+.24,density);
 vec2 lightOffset=sunDir.xz*.016;
 float ahead=texture2D(field,uv+lightOffset).r, beyond=texture2D(field,uv+lightOffset*2.7).r;
 float relief=clamp(.58+(weather.r-ahead)*2.05+(weather.r-beyond)*.48-thickness*.23,0.,1.);
 vec3 shade=mix(vec3(.052,.069,.121),vec3(.34,.41,.51),day);
 vec3 lit=mix(vec3(.17,.21,.32),vec3(.97,.95,.87),day);
 lit=mix(lit,vec3(1.13,.70,.41),gold*(.39+.44*pow(sun,3.)));
 vec3 cloudColour=mix(shade,lit,relief)*(1.-storm*.33);
 cloudColour+=vec3(.27,.18,.09)*pow(sun,8.)*day*(1.-thickness);
 vec2 streak=d.xz/(.32+h)*vec2(.12,.42)-drift*.42;
 float cirrus=smoothstep(.62,.82,texture2D(field,streak).g)*smoothstep(.04,.32,h);
 col=mix(col,lit,cirrus*.19);
 vec2 plate=sampleCloudPlate(d,sunDir,time);
 float photographicCover=smoothstep(.07,.93,plate.r)*smoothstep(-.015,.07,d.y)*(.52+.48*smoothstep(.02,.43,cloud));
 vec3 photographicLight=mix(shade,lit,smoothstep(.07,.86,plate.g))*(1.-storm*.23);
 col=mix(col,photographicLight,photographicCover*cloudPlateReady);
 float extraDeck=mix(1.,smoothstep(.52,.96,cloud)*.78,cloudPlateReady);
 col=mix(col,cloudColour,cover*extraDeck);
 float haze=exp(-h*17.);col=mix(col,horizon,haze*.31);gl_FragColor=vec4(col,1.);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
 }`});let mesh=new T.Mesh(new T.SphereGeometry(82,64,40),mat);mesh.frustumCulled=false;mesh.renderOrder=-1000;scene.add(mesh);return mesh}
function coarseGroundChunk(arr,cx,cz){
 const stride=worldScale,span=7*stride,ax=cx*span,az=cz*span,points=new Map(),key=(x,z)=>Math.round(x/stride*2)+','+Math.round(z/stride*2);
 for(let i=0;i<arr.length;i+=6){
  const x=arr[i],z=arr[i+2];if(Math.abs(x-riverCenter(z))<riverWidth+stride*.9)return null;
  if(Math.abs(x/stride*2-Math.round(x/stride*2))>1e-4||Math.abs(z/stride*2-Math.round(z/stride*2))>1e-4)return null;
  points.set(key(x,z),arr.slice(i,i+6));
 }
 const result=[],at=(i,j)=>points.get(key(ax+i*stride,az+j*stride));
 const add=(a,b,c)=>{if(!a||!b||!c)return false;result.push(...a,...b,...c);return true};
 for(let j=0;j<7;j++)for(let i=0;i<7;i++){
  const a=at(i,j),b=at(i,j+1),c=at(i+1,j+1),d=at(i+1,j);
  if(!a||!b||!c||!d)return null;
  if(i===0||j===0||i===6||j===6){
   let poly=[a];if(i===0)poly.push(at(i,j+.5));poly.push(b);if(j===6)poly.push(at(i+.5,j+1));poly.push(c);if(i===6)poly.push(at(i+1,j+.5));poly.push(d);if(j===0)poly.push(at(i+.5,j));let mid=at(i+.5,j+.5);
   for(let k=0;k<poly.length;k++)if(!add(mid,poly[k],poly[(k+1)%poly.length]))return null;
  }else if(!add(a,b,c)||!add(a,c,d))return null
 }return result;
}
function updateGroundLods(){
 if(lastGroundLod.mode===graphicsProfile&&Math.hypot(camera.x-lastGroundLod.x,camera.z-lastGroundLod.z)<2)return;
 lastGroundLod={x:camera.x,z:camera.z,mode:graphicsProfile};
 let near=graphicsProfile==='ultra'?40:graphicsProfile==='high'?33:25;
 for(let a of terrainLods){let dist=Math.hypot(camera.x-a.x,camera.z-a.z),limit=a.high.visible?near+6:near;a.high.visible=dist<limit;a.low.visible=!a.high.visible}
}
function staticGeo(){
 try{if(window.irlTerrainFactory){terrainSystem=window.irlTerrainFactory({T,renderer,scene,edge:WORLD_EDGE,terrain,roadInfo,gateFor,riverCenter,riverWidth,rooms,overlaps,invalidate:()=>{force=true}});litMaterials.add(terrainSystem.material);window.irlTerrainStatus=()=>({...terrainSystem.status(),connectedEntrances:groundLinks.length,lodChunks:terrainLods.length,rendererFallback:terrainShaderFallback});window.irlTerrainStep=(...a)=>terrainSystem.step(...a);setTimeout(()=>terrainSystem.load(),600)}}catch(e){console.warn('Living terrain fallback',e);terrainSystem=null}
 const mats={ground:terrainSystem?.material||surface('ground'),props:surface('props'),water:waterMaterial()},chunks=new Map();
 groundMesh={material:mats.ground};waterMat=mats.water;
 let artisanByStart=new Map(artisanModels.map(r=>[r.start,r])),natureSkip=natureSystem?.skip||new Map(),byStart=new Map(rooms.map(r=>[r.start,r])),paintedShadows=new Map(shadowMeshes.map(s=>[s.start,s.end]));function roomShellData(room){let data=[];for(let i=room.start;i<room.end;i+=18){let end=paintedShadows.get(i);if(end){i=end-18;continue}let mat=verts.architecture?.get(i);if(mat){if(!data.architecture)data.architecture=new Map();data.architecture.set(data.length,mat)}for(let j=0;j<18;j++)data.push(verts[i+j])}return data}for(let i=0;i<verts.length;i+=18){let prop=artisanByStart.get(i);if(prop&&window.irlArtisanAssets){let data=roomShellData(prop),m=new T.Mesh(makeGeo(data,'props'),mats.props);m.castShadow=true;m.receiveShadow=true;scene.add(m);outdoorMeshes.push(m);m.geometry.computeBoundingBox();prop.fallback=m;prop.bounds=m.geometry.boundingBox.clone();i=prop.end-18;continue}let room=byStart.get(i);if(room){let mesh=new T.Mesh(softenActor(makeGeo(roomShellData(room),'props')),mats.props);mesh.castShadow=true;mesh.receiveShadow=true;scene.add(mesh);outdoorMeshes.push(mesh);roomShells.set(room.id,mesh);i=room.end-18;continue}if(paintedShadows.has(i)){i=paintedShadows.get(i)-18;continue}if(natureSkip.has(i)){i=natureSkip.get(i)-18;continue}let a=verts[i+3],b=verts[i+4],c=verts[i+5],isGround=i<groundVertexEnd,isWater=isGround&&verts[i+1]<-.1&&verts[i+7]<-.1&&verts[i+13]<-.1&&b>a*1.12&&c>a*1.2&&c>b*.85,kind=isWater?'water':isGround?'ground':'props',x=(verts[i]+verts[i+6]+verts[i+12])/3,z=(verts[i+2]+verts[i+8]+verts[i+14])/3,span=kind==='ground'?worldScale*7:12,cx=Math.floor(x/span),cz=Math.floor(z/span),k=kind+','+cx+','+cz,chunk=chunks.get(k);if(!chunk){chunk={kind,arr:[],cx,cz};chunks.set(k,chunk)}let mat=verts.architecture?.get(i);if(mat){if(!chunk.arr.architecture)chunk.arr.architecture=new Map();chunk.arr.architecture.set(chunk.arr.length,mat)}for(let j=0;j<18;j+=6){let k=i+j,f=kind==='ground'?groundAO(verts[k],verts[k+2]):1;chunk.arr.push(verts[k],verts[k+1],verts[k+2],verts[k+3]*f,verts[k+4]*f,verts[k+5]*f)}}
 for(let {kind,arr,cx,cz} of chunks.values()){let geo=makeGeo(arr,kind);if(kind==='props')softenActor(geo);geo.computeBoundingSphere();let m=new T.Mesh(geo,mats[kind]);m.receiveShadow=true;m.castShadow=kind==='props';if(kind==='water')waterSurfaces.push(m);scene.add(m);outdoorMeshes.push(m);if(kind==='ground'){groundMaterialMeshes.push(m);let coarse=coarseGroundChunk(arr,cx,cz);if(coarse&&coarse.length<arr.length*.8){let low=new T.Mesh(makeGeo(coarse,kind),mats[kind]);low.receiveShadow=true;low.visible=false;low.geometry.computeBoundingSphere();scene.add(low);outdoorMeshes.push(low);groundMaterialMeshes.push(low);terrainLods.push({high:m,low,x:(cx+.5)*worldScale*7,z:(cz+.5)*worldScale*7})}}}updateGroundLods();chunks.clear();aoMemo.clear();aoGrid.clear();try{artisanAssets=window.irlArtisanAssets?.({T,scene,sites:artisanModels,refresh:()=>{force=true;renderer.shadowMap.needsUpdate=true}});window.irlArtisanAssetStatus=()=>artisanAssets?.status()}catch(e){console.warn('Artisan assets fallback',e)}
 actor=new T.Mesh(new T.BufferGeometry(),surface('actor'));actor.castShadow=false;actor.receiveShadow=true;actor.frustumCulled=false;scene.add(actor);
 for(let i=0;i<8;i++){let l=new T.PointLight(0xffbd75,0,9,2);scene.add(l);localLights.push(l)}
 let orbGeo=new T.SphereGeometry(.105,10,8),orbMat=new T.MeshBasicMaterial({color:0xffd69a,transparent:true,opacity:.2});let glowCanvas=document.createElement('canvas');glowCanvas.width=glowCanvas.height=64;let gc=glowCanvas.getContext('2d'),grad=gc.createRadialGradient(32,32,1,32,32,32);grad.addColorStop(0,'rgba(255,215,155,.75)');grad.addColorStop(.24,'rgba(255,176,77,.23)');grad.addColorStop(1,'rgba(255,130,45,0)');gc.fillStyle=grad;gc.fillRect(0,0,64,64);let glowTex=new T.CanvasTexture(glowCanvas),glowMat=new T.SpriteMaterial({map:glowTex,transparent:true,opacity:.6,depthWrite:false,blending:T.AdditiveBlending});for(let p of lanterns){let o=new T.Mesh(orbGeo,orbMat),halo=new T.Sprite(glowMat);o.position.set(p.x,p.y,p.z);halo.position.set(0,0,0);halo.scale.set(1.15,1.15,1);o.add(halo);scene.add(o);lampOrbs.push(o)}
}

try{
 layer=document.createElement('canvas');layer.className='hd-layer';layer.setAttribute('aria-hidden','true');
 renderer=new T.WebGLRenderer({canvas:layer,antialias:true,alpha:false,powerPreference:'high-performance'});
 renderer.setPixelRatio(1);renderer.setClearColor(0x7d8d60,1);renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.15;
 if(renderer.debug)renderer.debug.onShaderError=()=>{throw Error('HD shader compilation failed')};renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;renderer.shadowMap.autoUpdate=false;renderer.shadowMap.needsUpdate=true;
 scene=new T.Scene();try{enemyAssets=window.irlCombatAssets?.({T,scene,height:terrain,invalidate:()=>{geometryDirty=true;force=true}});window.irlCreatureModelStatus=()=>enemyAssets?.status()}catch(e){console.warn('Creature asset initialization fallback',e)}scene.background=new T.Color(0x7d8d60);scene.fog=new T.Fog(0x9ba985,26,65);skyDome=makeSky();try{makeEnvironment()}catch(e){console.warn('Environment lighting fallback',e)}
 cam=new T.PerspectiveCamera(180/3.15,1,.12,95);
 hemi=new T.HemisphereLight(0xfff2db,0x8b9875,1.32);scene.add(hemi);nightFill=new T.AmbientLight(0xd7e3ff,0);scene.add(nightFill);
 light=new T.DirectionalLight(0xfff0d3,1.18);light.castShadow=true;let ms=Math.min(Math.max(512,artQuality67()?.shadows||1024),renderer.capabilities.maxTextureSize);
 light.shadow.mapSize.set(ms,ms);let range=26;Object.assign(light.shadow.camera,{left:-range,right:range,top:range,bottom:-range,near:.5,far:65});light.shadow.camera.updateProjectionMatrix();light.shadow.bias=-.00045;light.shadow.normalBias=.024;light.shadow.radius=2;scene.add(light,light.target);
 try{if(window.irlNatureFactory){let records=natureRecords.filter(n=>!rooms.some(r=>n.start>=r.start&&n.start<r.end));let points=[...themedHubs,...MERCHANTS,...ALDERWICK_DISCOVERIES,...frontierLandmarks,{x:-1.6*worldScale,z:2.1*worldScale}].map(p=>({x:p.x,z:p.z,radius:1.10}));natureSystem=window.irlNatureFactory({T,scene,records,points,rooms,terrain,path,roadInfo,overlaps,gateFor,riverWidth,riverCenter,bridgeZ,noPlants:(x,z,r)=>{let u=x/worldScale,v=z/worldScale;return u>3.5-r&&u<10.8+r&&v>4.65-r&&v<11.15+r||Math.abs(u)<1.02+r&&v>11.1-r&&v<14.15+r},edge:WORLD_PLAY_EDGE,invalidate:()=>{force=true}});window.irlNatureStatus=()=>natureSystem.status();natureSystem.update(pos.x,pos.z,!!interior,graphicsProfile==='ultra'?'high':graphicsProfile,0,true,0);setTimeout(()=>natureSystem.loadPhotos(),850)}}catch(e){console.warn('Natural environment fallback',e);natureSystem=null}
 staticGeo();
 try{if(window.irlInteriorFactory){interiorEngine=window.irlInteriorFactory({T,scene,renderer,invalidate:()=>{force=true}});window.irlInteriorStatus=()=>interiorEngine.status();setTimeout(()=>interiorEngine.load(),1200)}}catch(e){console.warn('Interior engine fallback',e);interiorEngine=null}window.irlInteriorReady=()=>!!interiorEngine;
 const poolMaterial=new T.ShaderMaterial({uniforms:{t:waterUniform,day:skyDay},vertexShader:`varying vec2 local;void main(){local=position.xy;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,fragmentShader:`varying vec2 local;uniform float t,day;
 void main(){float rings=0.;for(int j=0;j<6;j++){float a=float(j)*1.047198;float d=length(local-.405*vec2(cos(a),sin(a)));rings+=sin(68.*d-t*7.)*exp(-d*4.2);}
 float rip=sin(length(local)*43.-t*4.+.5*sin(local.y*12.));vec3 c=mix(vec3(.038,.119,.126),vec3(.12,.32,.32),day);
 gl_FragColor=vec4(c+vec3(.78,.94,1.)*(.018*rip+.062*rings),1.);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
 }`});
 for(const f of fountainSites)for(const [height,radius] of [[.303,f.r*.925],[.969,.458]]){
  const pool=new T.Mesh(new T.CircleGeometry(radius,48),poolMaterial);pool.rotation.x=-Math.PI/2;pool.position.set(f.x,f.y+height,f.z);scene.add(pool);
 }

 try{cinematicSystem=window.irlCinematicFactory?.({T,renderer,scene,cam})||null;atmosphereSystem=window.irlAtmosphereFactory?.({T,scene,terrain,chimneys,fountains:ALDERWICK_DISCOVERIES.filter(a=>a.placed&&a.kind==='fountain'),mills:rooms.filter(r=>r.id==='mill'),flags:[[-2.7,-.5,'#ad714d'],[3.1,-9,'#a48c54'],[-11.7,-20,'#81949a'],[11.3,-.4,'#698e98']].map(([x,z,color])=>({x:x*worldScale,z:z*worldScale,color})),riverCenter,wet:(x,z)=>Math.abs(x-riverCenter(z))<riverWidth})||null;window.irlCinematicStatus=()=>({profile:graphicsProfile,resolutionScale:adaptiveScale,frameIntervalMs:Math.round(frameAvg*10)/10,composition:cinematicSystem?.status(),ambience:atmosphereSystem?.status()})}catch(e){console.warn('Atmosphere fallback',e)}
 // Defer image decoding/upload until after the first scene has been constructed.
 setTimeout(()=>loadArchitecturePhotos(),400);
 world.append(layer);badge=document.createElement('button');badge.type='button';badge.className='hd-indicator';badge.title='Cycle Ultra, High, Balanced and Classic graphics';world.append(badge);
 function setGraphicsProfile(mode,remember=true){if(graphicsProfile!==mode){adaptiveScale=1;frameAvg=16.7;frameSamples=0;lastScaleChange=performance.now()}graphicsProfile=mode;let classic=mode==='classic',high=mode==='high'||mode==='ultra';layer.style.display=classic?'none':'block';badge.textContent=classic?'v59 · Classic · Click for HD':mode==='ultra'?'HD Ultra · Cinematic':high?'HD High · Cinematic':'HD Balanced · Atmospheric';badge.classList.toggle('off',classic);window.irlRefreshGraphicsBadge?.();if(artPrefs67)artPrefs67.profile=mode;let q=artQuality67(),sz=Math.min(Math.max(512,q?.shadows||1024),renderer.capabilities.maxTextureSize);renderer.shadowMap.enabled=!!(q?.shadows??1024);light.castShadow=renderer.shadowMap.enabled;if(light.shadow.mapSize.x!==sz){light.shadow.map?.dispose();light.shadow.map=null;light.shadow.mapSize.set(sz,sz);renderer.shadowMap.needsUpdate=true}if(remember)try{localStorage.setItem('eldervale-graphics-v32',mode);if(artPrefs67)localStorage.setItem('eldervale-art-v67',JSON.stringify(artPrefs67))}catch(e){}force=true}
 badge.onclick=()=>{if(failed)return;setGraphicsProfile(graphicsProfile==='ultra'?'high':graphicsProfile==='high'?'balanced':graphicsProfile==='balanced'?'classic':'ultra')};window.irlClassicMode=()=>graphicsProfile==='classic';window.irlSetGraphics67=p=>{artPrefs67=window.irlArt67.normalize(p,graphicsProfile);setGraphicsProfile(artPrefs67.profile);natureSystem?.invalidate?.();force=true};window.irlGetGraphics67=()=>({...artPrefs67});setGraphicsProfile(graphicsProfile,false);
 layer.addEventListener('webglcontextlost',e=>{e.preventDefault();failed=true;layer.remove();if(badge){badge.textContent='v38 · Classic renderer';badge.classList.add('off')}force=true});
}catch(e){console.warn('HD initialization failed, using classic renderer',e);layer?.remove();renderer?.dispose();return {draw:()=>false}}
let pw=0,ph=0,shadowX=Infinity,shadowZ=Infinity,shadowSunTime=-Infinity,lastAvatar='';

const peopleMeshes=new Map(),peopleGeo=new Map();let peopleMat;

const importedPlayer={state:'loading',error:'',activeOnScreen:false,root:null,model:null,mixer:null,actions:{},active:null,lastTick:null,gearKey:null,parts:[],materials:[],components:{},head:null,headScale:null,prefer:'rigged'};
try{importedPlayer.prefer=localStorage.getItem('eldervale-player-appearance-v38')==='legacy'?'legacy':'rigged'}catch(e){}
function rigBone(root,name){let exact=root.getObjectByName(name)||root.getObjectByName(T.PropertyBinding.sanitizeNodeName(name));if(exact?.isBone)return exact;let found=null;root.traverse(n=>{if(!found&&n.isBone&&(n.userData?.name===name||n.name===T.PropertyBinding.sanitizeNodeName(name)))found=n});return found}
function setImportedStatus(){let el=document.getElementById('rigged-status');if(el)el.textContent=window.irlRiggedStatus();if(badge&&!failed&&!window.irlClassicMode?.()){let r=importedPlayer,tag=r.prefer==='legacy'?'Original':r.state==='fallback'?'Model fallback':r.activeOnScreen?'Modular active':r.state==='ready'?'Modular ready':'Loading model';badge.textContent='v63 · '+(graphicsProfile==='ultra'?'HD Ultra':graphicsProfile==='high'?'HD High':'HD Balanced')+' · '+tag;badge.title='Cycle graphics quality. '+window.irlRiggedStatus()}}
window.irlRefreshGraphicsBadge=setImportedStatus;
window.irlRiggedStatus=()=>{let r=importedPlayer;if(window.irlClassicMode?.())return 'Classic graphics selected. Choose HD High or HD Balanced to use the modular character.';if(r.prefer==='legacy')return 'Original equipment-accurate model selected.';if(r.activeOnScreen)return 'Textured modular adventurer active in the world.';if(r.state==='ready')return 'Modular adventurer ready; awaiting render.';if(r.state==='loading')return 'Loading modular adventurer; original model remains available.';return 'Modular model fallback: '+(r.error||'Unknown loading error')};
window.irlRiggedFrameInterval=()=>importedPlayer.state==='ready'&&importedPlayer.prefer==='rigged'&&!window.irlClassicMode?.()?50:100;
window.irlSetPlayerAppearance=mode=>{importedPlayer.prefer=mode==='legacy'?'legacy':'rigged';importedPlayer.lastTick=null;importedPlayer.activeOnScreen=false;if(importedPlayer.root)importedPlayer.root.visible=false;force=true;setImportedStatus()};
let npcRigTemplate=null;
const npcRigs=new Map(),npcRigFailures=new Set();
function cloneModularRig(source){
 let model=source.model.clone(true),originals=[],copies=[],mapping=new Map(),bones=new Map(),components={},materials=[];
 source.model.traverse(o=>originals.push(o));model.traverse(o=>copies.push(o));if(originals.length!==copies.length)throw Error('NPC skeleton clone mismatch');
 originals.forEach((o,i)=>mapping.set(o,copies[i]));model.traverse(o=>{if(o.isBone)bones.set(o.name,o)});
 for(let [key,meshes] of Object.entries(source.components)){components[key]=[];for(let original of meshes){let m=mapping.get(original);if(!m?.isSkinnedMesh)throw Error('Missing NPC component '+key);let joints=original.skeleton.bones.map(b=>mapping.get(b));if(joints.some(b=>!b?.isBone))throw Error('NPC bone remapping failed');
  m.bind(new T.Skeleton(joints,original.skeleton.boneInverses.map(b=>b.clone())),original.bindMatrix.clone());m.material=Array.isArray(original.material)?original.material.map(a=>a.clone()):original.material.clone();m.visible=false;m.frustumCulled=false;components[key].push(m);for(let mat of Array.isArray(m.material)?m.material:[m.material])materials.push({key,material:mat,original:mat.color?.clone(),name:String(mat.name||'').toLowerCase()});
 }}
 let mixer=new T.AnimationMixer(model),actions={};for(let k of ['idle','walk','run'])actions[k]=mixer.clipAction(source.actions[k].getClip());actions.idle.play();mixer.update(0);model.updateMatrixWorld(true);let head=bones.get('Head');return {model,bones,components,materials,mixer,actions,head,headScale:head.scale.clone(),parts:[],gearSurfaces:[],ownedGeometry:[],active:'idle',lastTick:null,gearKey:null};
}
const modularFiles={head:'head',hair:'hair',peasantTorso:'male-peasant-torso',peasantArms:'male-peasant-arms',peasantLegs:'male-peasant-legs',peasantFeet:'male-peasant-feet',rangerTorso:'male-ranger-torso',rangerArms:'male-ranger-arms',rangerLegs:'male-ranger-legs',rangerFeet:'male-ranger-boots',hood:'male-ranger-hood',pauldron:'male-ranger-pauldron',idle:'idle',walk:'walk',run:'jog'};
function prepareModularHead(mesh){
 let g=mesh.geometry,kind=mesh.name.toLowerCase(),p=g.attributes.position;
 if(kind.includes('superhero')){
  // The source is a complete humanoid. Keep only the head and neck;
  // the imported clothes include the hands, arms, torso, legs and feet.
  let index=g.index,ids=[],count=index?index.count:p.count;
  for(let i=0;i<count;i+=3){let a=index?index.getX(i):i,b=index?index.getX(i+1):i+1,c=index?index.getX(i+2):i+2;if(Math.min(p.getY(a),p.getY(b),p.getY(c))>=1.515)ids.push(a,b,c)}
  if(ids.length<100)throw Error('Missing head geometry');g.setIndex(ids);
  mesh.material=new T.MeshStandardMaterial({color:0xffffff,roughness:.72,metalness:0,vertexColors:true});
  let colors=new Float32Array(p.count*3),skin=new T.Color('#c89c78'),warm=new T.Color('#aa735d'),shade=new T.Color('#89634e');for(let i=0;i<p.count;i++){let x=p.getX(i),y=p.getY(i),z=p.getZ(i),col=skin.clone();let blush=Math.exp(-((y-1.666)**2/.00058+(Math.abs(x)-.051)**2/.00055+(z-.071)**2/.0018));col.lerp(warm,blush*.38);let under=Math.max(0,Math.min(1,(1.59-y)*12));col.lerp(shade,under*.15);colors.set([col.r,col.g,col.b],i*3)}g.setAttribute('color',new T.BufferAttribute(colors,3));
 }else if(kind.includes('eyebrow'))mesh.material=new T.MeshStandardMaterial({color:0x49352c,roughness:.88});
 else if(kind.includes('eyes')){
  let colors=new Float32Array(p.count*3);for(let i=0;i<p.count;i++){let x=Math.abs(p.getX(i)),y=p.getY(i),z=p.getZ(i),r=Math.hypot((x-.028)*1.0,(y-1.699)*1.12),col=new T.Color(z>.071&&r<.006?0x211c19:z>.068&&r<.011?0x665038:0xe9ddd0);colors.set([col.r,col.g,col.b],i*3)}g.setAttribute('color',new T.BufferAttribute(colors,3));mesh.material=new T.MeshStandardMaterial({vertexColors:true,roughness:.39,metalness:0});
 }
}
function modularMeshes(gltf){let out=[];gltf.scene.traverse(n=>{if(n.isSkinnedMesh)out.push(n)});return out}
function composeModularPlayer(T,assets){
 let canonical=assets.peasantTorso.scene;canonical.updateMatrixWorld(true);
 let model=new T.Group();model.add(canonical);model.updateMatrixWorld(true);let bones=new Map();canonical.traverse(n=>{if(n.isBone)bones.set(n.name,n)});if(!['Head','hand_l','hand_r','spine_03','pelvis'].every(n=>bones.has(n)))throw Error('Incomplete modular skeleton');
 let components={},materials=[];
 for(let [key,gltf] of Object.entries(assets)){if(['idle','walk','run'].includes(key))continue;let meshes=modularMeshes(gltf);if(!meshes.length)throw Error('Missing skinned mesh: '+key);gltf.scene.updateMatrixWorld(true);components[key]=[];
  for(let m of meshes){if(key==='head')prepareModularHead(m);if(key!=='peasantTorso'){let original=m.skeleton,mapped=original.bones.map(b=>bones.get(b.name));if(mapped.some(b=>!b))throw Error('Incompatible clothing skeleton: '+key);let bind=m.bindMatrix.clone(),inverses=original.boneInverses.map(x=>x.clone());model.attach(m);m.bind(new T.Skeleton(mapped,inverses),bind)}
   m.castShadow=false;m.receiveShadow=true;m.frustumCulled=false;m.visible=false;components[key].push(m);for(let mat of Array.isArray(m.material)?m.material:[m.material]){if(!mat)continue;mat.envMapIntensity=.55;materials.push({key,material:mat,original:mat.color?.clone(),name:mat.name.toLowerCase()})}
  }
 }
 const clips={idle:assets.idle.animations[0],walk:assets.walk.animations[0],run:assets.run.animations[0]};if(!Object.values(clips).every(Boolean))throw Error('Missing locomotion');const mixer=new T.AnimationMixer(model),actions={};for(let [key,clip] of Object.entries(clips))actions[key]=mixer.clipAction(clip);actions.idle.play();mixer.update(0);model.updateMatrixWorld(true);
 return {model,bones,components,materials,mixer,actions,head:bones.get('Head'),headScale:bones.get('Head').scale.clone()};
}
async function loadRiggedPlayer(){
 let r=importedPlayer;
 try{
  const {GLTFLoader}=await import('./vendor/GLTFLoader-r160.js');const {MeshoptDecoder}=await import('./vendor/meshopt-decoder-r160.js');await MeshoptDecoder.ready;let loader=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
  // Bound concurrency limits decoded texture memory and avoids saturating mobile connections.
  let assets={},entries=Object.entries(modularFiles);for(let i=0;i<entries.length;i+=4)await Promise.all(entries.slice(i,i+4).map(async([key,file])=>{assets[key]=await loader.loadAsync('./models/v38/'+file+'.glb')}));
  let result=composeModularPlayer(T,assets);Object.assign(r,result);try{npcRigTemplate=cloneModularRig(result)}catch(e){console.warn('NPC rig template unavailable',e)}r.root=new T.Group();r.root.add(r.model);r.active='idle';r.root.visible=false;scene.add(r.root);r.state='ready';r.lastTick=null;force=true;setImportedStatus();window.irlCreatureModels61?.playerClips().then(clips=>{for(let [k,clip] of Object.entries(clips)){if(!clip?.tracks?.length)continue;let a=r.mixer.clipAction(clip);a.setLoop(T.LoopOnce,1);a.clampWhenFinished=true;r.actions['combat-'+k]=a}force=true}).catch(e=>console.warn('Combat clips',e));
 }catch(e){if(r.root)scene.remove(r.root);r.state='fallback';r.error=String(e?.message||e).slice(0,180);r.activeOnScreen=false;console.warn('Modular adventurer fallback',e);force=true;setImportedStatus()}
}

function modularSelection(equip){
 let body=designOf(item(equip.body)),head=designOf(item(equip.head)),armored=!!equip.body&&!['apron','robe','coat'].includes(body);
 let selected=new Set(['head',armored?'rangerTorso':'peasantTorso',armored||equip.hands?'rangerArms':'peasantArms',equip.legs?'rangerLegs':'peasantLegs',equip.feet?'rangerFeet':'peasantFeet']);
 if(head==='hood')selected.add('hood');else if(!equip.head||['circlet','goggles','spectacles','headphones','antler'].includes(head))selected.add('hair');
 if(body==='brigandine')selected.add('pauldron');
 return selected;
}
// All fit calculations are in the imported avatar's neutral, animated coordinate system.
// Rigid items are converted to actual bone space; armour uses the original skinned surfaces.
const FIT_KEY='eldervale-equipment-fit-v40';
let equipmentFit={};try{let raw=JSON.parse(localStorage.getItem(FIT_KEY)||'{}');if(raw&&typeof raw==='object'&&!Array.isArray(raw))equipmentFit=raw}catch(e){}
const FIT_FIELDS=['dx','dy','dz','rx','ry','rz','s'];
const fitClamp=(n,a,b)=>Math.max(a,Math.min(b,n));
function fitOverride(name){let v=equipmentFit[item(name)?.visualBase||name]||{},o={dx:0,dy:0,dz:0,rx:0,ry:0,rz:0,s:1};for(let k of FIT_FIELDS)if(Number.isFinite(v[k]))o[k]=fitClamp(v[k],k==='s'?.65:k.startsWith('r')?-1.2:-.18,k==='s'?1.35:k.startsWith('r')?1.2:.18);return o}
window.irlEquipmentFit=()=>JSON.parse(JSON.stringify(equipmentFit));
window.fitItem=(name,changes)=>{if(!item(name))return false;if(changes===null)delete equipmentFit[name];else{let v=fitOverride(name);for(let k of FIT_FIELDS)if(Number.isFinite(changes?.[k]))v[k]=changes[k];equipmentFit[name]=v;equipmentFit[name]=fitOverride(name)}try{localStorage.setItem(FIT_KEY,JSON.stringify(equipmentFit))}catch(e){}importedPlayer.gearKey=null;force=true;return fitOverride(name)};
const V=(x=0,y=0,z=0)=>new T.Vector3(x,y,z);
function bonePoint(b){return b.getWorldPosition(V())}
function meshPoints(meshes,headOnly=false){
 let points=[],v=V();for(let m of meshes||[]){let g=m.geometry,p=g.attributes.position,idx=g.index,ids=idx?new Set(idx.array):null;
  for(let i=0;i<p.count;i++){if(ids&&!ids.has(i))continue;if(headOnly&&p.getY(i)<1.54)continue; m.getVertexPosition(i,v);v.applyMatrix4(m.matrixWorld);if([v.x,v.y,v.z].every(Number.isFinite))points.push(v.clone())}
 }return points
}
function fitBounds(points,fallback){let b=new T.Box3();for(let p of points)b.expandByPoint(p);return b.isEmpty()?new T.Box3(V(...fallback[0]),V(...fallback[1])):b}
function bodyProfile(r,selected){
 let key=selected.has('rangerTorso')?'rangerTorso':'peasantTorso';
 let points=meshPoints(r.components[key]),bounds=fitBounds(points,[[-.22,.91,-.20],[.22,1.56,.14]]);
 let center=bounds.getCenter(V()),height=bounds.max.y-bounds.min.y;
 function section(y){let near=points.filter(p=>Math.abs(p.y-y)<.065&&Math.abs(p.x-center.x)<.27);if(!near.length)near=points.filter(p=>Math.abs(p.y-y)<.14);let b=fitBounds(near,[[bounds.min.x,y,bounds.min.z],[bounds.max.x,y,bounds.max.z]]);return {front:b.max.z,back:b.min.z,width:Math.min(.25,(b.max.x-b.min.x)/2),cx:(b.max.x+b.min.x)/2}}
 return {bounds,center,height,section}
}
function restoreGearSurfaces(r){for(let a of r.gearSurfaces||[]){a.mesh.material=a.material;a.mesh.geometry=a.geometry;a.replacement.dispose();if(a.fitted!==a.geometry)a.fitted.dispose()}r.gearSurfaces=[]}
function fittedSurface(r,m,gear,kind){
 // Keep the original skeletal weights, UVs and vertex topology. No detached breastplates.
 let original=m.material,geometry=m.geometry,g=geometry.clone(),p=g.attributes.position,base=new T.Color(gear.c||'#9da6a9'),dark=base.clone().multiplyScalar(.56),light=base.clone().lerp(new T.Color('#eee4d0'),.19),colors=new Float32Array(p.count*3),metal=kind==='plate'||kind==='metal',body=kind==='plate';
 for(let i=0;i<p.count;i++){let x=p.getX(i),y=p.getY(i),z=p.getZ(i),c=base.clone();
  if(body){let edge=Math.abs(x)>.16||y<.98||y>1.49;let seam=Math.min(Math.abs(y-1.10),Math.abs(y-1.18),Math.abs(y-1.26));let front=z>-.02;if(edge)c.lerp(dark,.28);else if(front&&seam<.012)c.lerp(dark,.44);else c.lerp(light,.25+Math.max(0,1-Math.abs(x)*6)*.18)}
  else if(kind==='apron'){let front=z>.025&&Math.abs(x)<.14&&y<1.38;c=front?base.clone():base.clone().lerp(new T.Color('#574a3b'),.57);if(front&&y<1.01)c.lerp(dark,.12)}
  else if(kind==='robe'||kind==='coat'){let trim=Math.abs(x)<.026&&z>.045;c.lerp(trim?new T.Color('#bda67b'):dark,trim?.43:.11)}
  else if(kind==='glove')c.lerp(dark,.14);
  else if(metal)c.lerp(light,.13+Math.abs(Math.sin(y*18))*.10);
  if(gear.relic65){let accent=new T.Color(gear.accent||'#d1b582'),front=z>-.015,edge=Math.abs(x)>.145,band=Math.abs(Math.sin(y*31+x*5)),weave=.04*Math.sin(x*110+y*90);c.multiplyScalar(1+weave);if((body||kind==='robe'||kind==='coat'||kind==='apron')&&front){let line=Math.abs(Math.abs(x)-(.055+.02*Math.sin(y*11)))<.009,hem=y<.99||y>1.41;if(line||hem)c.lerp(accent,.70);else if(edge&&band<.20)c.lerp(accent,.35)}else if(band<.13)c.lerp(accent,.45)}colors.set([c.r,c.g,c.b],i*3)
 }
 g.setAttribute('color',new T.BufferAttribute(colors,3));let physical=window.irlArt67?.gearMaterial(gear,gear.s),replacement=new T.MeshStandardMaterial({color:0xffffff,vertexColors:true,roughness:metal?.44:physical?.roughness??(kind==='glove'?.82:.86),metalness:metal?.68:physical?.metalness??.035,side:original.side??T.FrontSide,envMapIntensity:.55});
 // Restrained brushed-metal grain and tiny scuffs in local skinned UV coordinates.
 if(metal){replacement.onBeforeCompile=shader=>{shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vEldArmour;').replace('#include <begin_vertex>','#include <begin_vertex>\nvEldArmour=position;');shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 vEldArmour;').replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nfloat brush=.5+.5*sin(vEldArmour.y*630.+sin(vEldArmour.x*83.)*2.);float scuff=pow(max(0.,sin(vEldArmour.x*137.+vEldArmour.z*109.+vEldArmour.y*27.)),18.);float engrave=1.-smoothstep(.26,1.6,fwidth(vEldArmour.y)*630.);brush=mix(.5,brush,engrave);scuff*=engrave;roughnessFactor=clamp(roughnessFactor+brush*.08+scuff*.12,.34,.72);diffuseColor.rgb*=.91+brush*.07+scuff*.07;')};replacement.customProgramCacheKey=()=> 'eld-metal-brushed-v48'}

 if(!metal){replacement.onBeforeCompile=shader=>{shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 artFabric67;').replace('#include <begin_vertex>','#include <begin_vertex>\nartFabric67=position;');shader.fragmentShader=shader.fragmentShader.replace('#include <common>','#include <common>\nvarying vec3 artFabric67;').replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\nfloat weave67=sin(artFabric67.x*390.)*sin(artFabric67.y*460.);float fade67=1.-smoothstep(.15,1.3,fwidth(artFabric67.y)*460.);diffuseColor.rgb*=1.+weave67*.065*fade67;roughnessFactor=clamp(roughnessFactor+weave67*.035*fade67,.1,1.);')};replacement.customProgramCacheKey=()=> 'eld-fabric-v67'}m.material=replacement;m.geometry=g;r.gearSurfaces.push({mesh:m,material:original,geometry,replacement,fitted:g})
}
function applyModularSurfaces(r,selected,equip){
 let body=item(equip.body),bd=designOf(body),legs=item(equip.legs),feet=item(equip.feet),gloves=item(equip.hands);
 for(let a of r.materials){if(!a.material.color||!a.original)continue;a.material.color.copy(a.original);let slot=/Torso|pauldron/.test(a.key)?'body':/Arms/.test(a.key)?'hands':/Legs/.test(a.key)?'legs':/Feet/.test(a.key)?'feet':a.key==='hood'?'head':null;let color=slot&&item(equip[slot])?.c;
  if(/Arms/.test(a.key)&&!gloves&&body&&bd!=='brigandine')color=body.c;
  if(color&&!/regular_male|skin/i.test(a.name))a.material.color.lerp(new T.Color(color),.75);
 }
 for(let [key,meshes] of Object.entries(r.components)){if(!selected.has(key))continue;for(let m of meshes){
  let name=m.name.toLowerCase(),matname=String(m.material?.name||'').toLowerCase(),skin=/regular_male|skin/.test(matname);
  if(body&&bd==='brigandine'&&(/Torso/.test(key)&&!/belt/.test(name)||key==='pauldron'))fittedSurface(r,m,body,'plate');
  else if(body&&['apron','robe','coat'].includes(bd)&&/Torso/.test(key)&&!/belt/.test(name))fittedSurface(r,m,body,bd);else if(body?.relic65&&/Torso/.test(key)&&!/belt/.test(name))fittedSurface(r,m,body,'coat');
  else if(legs&&/Legs/.test(key)&&(/platelegs|metal|armou?r/i.test(legs.n)||legs.relic65))fittedSurface(r,m,legs,legs.set==='sentinel'||/platelegs|metal|armou?r/i.test(legs.n)?'metal':'cloth');
  else if(feet&&/Feet/.test(key)&&(/^(bronze|iron|steel|black|mithril|adamant|rune|dragon) boots$/i.test(feet.n)||feet.relic65))fittedSurface(r,m,feet,feet.set==='sentinel'||/^(bronze|iron|steel|black|mithril|adamant|rune|dragon) boots$/i.test(feet.n)?'metal':'glove');
  else if(gloves&&/Arms/.test(key)&&skin&&/glove|gauntlet/i.test(gloves.n))fittedSurface(r,m,gloves,'glove');
 }}
}
function fitPart(r,id,data,bone,source,target,scale,rotation,name){
 if(!bone||!data?.length)return null;let geo=softenActor(makeGeo(data),true),mesh=new T.Mesh(geo,peopleMat),o=fitOverride(name);
 // Data are in legacy world coordinates; zero the true grip/anchor first.
 if(id==='headgear'&&['toque','cap','strawhat','tricorne'].includes(designOf(item(name))))geo.attributes.eldMat.array.fill(4);
 geo.translate(-source.x,-source.y,-source.z);if(window.irlArt67&&['weapon','shield','cape','headgear','neck','ring','tool'].includes(id)){let i=item(name),m=window.irlArt67.gearMaterial(i,id==='headgear'?'head':id),mat=new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:m.roughness,metalness:m.metalness,envMapIntensity:.55});mesh.material=mat;mesh.userData.ownGearMaterial=true}
 mesh.scale.set(scale.x*o.s,scale.y*o.s,scale.z*o.s);mesh.rotation.set(rotation.x+o.rx,rotation.y+o.ry,rotation.z+o.rz);
 mesh.position.copy(target).add(V(o.dx,o.dy,o.dz));mesh.castShadow=false;mesh.receiveShadow=true;r.root.add(mesh);r.root.updateMatrixWorld(true);bone.attach(mesh);mesh.userData.gearPart=id;mesh.userData.gearRotation=mesh.quaternion.clone();r.parts.push(mesh);return mesh
}
function attachSimple(r,bone,geometry,material,target,name,rotation=V()){
 let o=fitOverride(name),mesh=new T.Mesh(geometry,material);mesh.position.copy(target).add(V(o.dx,o.dy,o.dz));mesh.rotation.set(rotation.x+o.rx,rotation.y+o.ry,rotation.z+o.rz);mesh.scale.setScalar(o.s);mesh.castShadow=false;mesh.receiveShadow=true;mesh.userData.ownGearMaterial=true;r.root.add(mesh);r.root.updateMatrixWorld(true);bone.attach(mesh);r.parts.push(mesh);return mesh
}
function palmNormal(r,side){let hand=r.bones.get('hand_'+side);return V(side==='l'?1:-1,0,0).applyQuaternion(hand.getWorldQuaternion(new T.Quaternion())).normalize()}
function palmPoint(r,side,grip=false){let hand=r.bones.get('hand_'+side),middle=r.bones.get('middle_01_'+side),index=r.bones.get('index_01_'+side),ring=r.bones.get('ring_01_'+side),w=bonePoint(hand);if(!middle||!index||!ring)return w;let knuckle=bonePoint(middle).add(bonePoint(index)).add(bonePoint(ring)).multiplyScalar(1/3);w.lerp(knuckle,.79);if(grip)w.addScaledVector(palmNormal(r,side),.019);return w}
// Restore the unmodified animation pose before every mixer update. This also prevents
// idle IK and finger curl from accumulating when reduced motion freezes the mixer.
function restoreCarryPose(r){for(let [bone,q] of r.carryPose||[])bone.quaternion.copy(q);r.carryPose=new Map()}
function rememberCarryPose(r,bone){if(!r.carryPose)r.carryPose=new Map();if(!r.carryPose.has(bone))r.carryPose.set(bone,bone.quaternion.clone())}
function curlHeldFingers(r){if(!r.carryHands)return;r.root.updateMatrixWorld(true);
 for(let side of ['r','l']){if(!r.carryHands[side])continue;let normal=palmNormal(r,side);
  for(let name of ['index','middle','ring','pinky'])for(let j=1;j<=3;j++){let bone=r.bones.get(name+'_0'+j+'_'+side),next=r.bones.get(name+'_0'+(j+1)+'_'+side)||r.bones.get(name+'_04_leaf_'+side);if(!bone||!next)continue;let direction=bonePoint(next).sub(bonePoint(bone)).normalize(),toward=direction.clone().addScaledVector(normal,j===1?.43:.62).normalize();if(direction.lengthSq()<.5||toward.lengthSq()<.5)continue;let delta=new T.Quaternion().setFromUnitVectors(direction,toward),parentQ=bone.parent.getWorldQuaternion(new T.Quaternion());rememberCarryPose(r,bone);bone.quaternion.premultiply(parentQ.clone().invert().multiply(delta).multiply(parentQ));bone.updateMatrixWorld(true)}
 }
}
function weaponFit(design,name){
 // Source grip coordinates correspond to the individual procedural weapon family, not the wrist.
 let f={greatsword:[.41,.80,.71,.72,.72],spear:[.425,.79,.78,.72,.78],crossbow:[.43,.80,.72,.72,.72],wand:[.41,.80,.86,.86,.86],longbow:[.75,1,.72,.72,.74],staff:[.425,.79,.78,.76,.78],crystalstaff:[.425,.79,.77,.73,.77],halberd:[.425,.79,.75,.73,.75],scythe:[.425,.79,.72,.70,.72],warhammer:[.407,.79,.73,.75,.73],whip:[.39,.75,.76,.76,.76],dagger:[.410,.80,.83,.80,.83],cutlass:[.41,.80,.73,.72,.73],sword:[.41,.80,.72,.70,.72]}[design]||[.41,.80,.72,.70,.72];
 if(/wand|focus of/i.test(name)&&design==='crystalstaff')f=[.425,.79,.56,.45,.56];return f
}
const TWO_HAND_CARRY=new Set(['longbow','halberd','scythe','warhammer','greatsword','spear','crossbow']);
function importedGear(equip,r=importedPlayer){
 let signature=JSON.stringify(equip);if(r.gearKey===signature)return;
 restoreCarryPose(r);for(let m of r.parts){m.removeFromParent();m.geometry.dispose();if(m.userData.ownGearMaterial)m.material.dispose()}r.parts=[];r.weaponCarry=null;restoreGearSurfaces(r);
 r.root.position.set(0,0,0);r.root.rotation.set(0,0,0);r.mixer.stopAllAction();r.actions.idle.reset().play();r.active='idle';r.mixer.update(0);r.head.scale.copy(r.headScale).multiplyScalar(.94);r.root.scale.setScalar(1);r.root.updateMatrixWorld(true);
 let selected=modularSelection(equip),headDesign=designOf(item(equip.head));for(let [key,meshes] of Object.entries(r.components))for(let m of meshes)m.visible=selected.has(key);
 applyModularSurfaces(r,selected,equip);if(r.appearance)applyNpcPalette(r,selected,equip);
 let keep=dest,oldBlend=walkBlend,oldTick=sceneTick,oldSeed=seed,parts={};try{dest=[];walkBlend=0;sceneTick=0;appendHuman({x:0,z:0},0,0,false,false,{equip},null,true,parts)}finally{dest=keep;walkBlend=oldBlend;sceneTick=oldTick;seed=oldSeed}
 let handR=r.bones.get('hand_r'),handL=r.bones.get('hand_l'),torso=r.bones.get('spine_03'),hips=r.bones.get('pelvis'),ground=terrain(0,0),profile=bodyProfile(r,selected),b=profile.bounds;
 // The old generated avatar uses build=.945 and stature=1.004; undo only its known anchor convention.
 const src=(x,y,z)=>V(x*.945,ground+y*1.004,z),right=palmPoint(r,'r'),left=palmPoint(r,'l'),rightSign=right.x>=left.x?1:-1,leftSign=-rightSign;
 let weaponDesign=designOf(item(equip.weapon)),twoHand=TWO_HAND_CARRY.has(weaponDesign);r.carryHands={r:!!equip.weapon&&weaponDesign!=='longbow',l:weaponDesign==='longbow'||!!equip.shield&&!twoHand};
 for(let [id,data] of Object.entries(parts)){
  if(!data.length||id==='body-detail'||id==='ring'||id==='headgear'&&headDesign==='hood')continue;
  if(id==='weapon'){
   let f=weaponFit(weaponDesign,item(equip.weapon)?.visualBase||equip.weapon||''),bow=weaponDesign==='longbow',sign=bow?leftSign:rightSign,hand=bow?handL:handR,rot=V(0,0,sign*.10);
   // Longbow is carried upright at its central grip. Long polearms are angled inward when idle.
   if(twoHand&&weaponDesign!=='longbow')rot.z=rightSign*(weaponDesign==='crossbow'?.78:.48);
   let grip=palmPoint(r,bow?'l':'r',true);let m=fitPart(r,id,data,hand,src(f[0],f[1],.13),grip,V(f[2]*sign,f[3],f[4]),rot,equip.weapon);
   if(m&&twoHand&&weaponDesign!=='longbow')r.weaponCarry={mesh:m,grip:V(0,.27,0)};
  }else if(id==='shield'){
   let arm=r.bones.get('lowerarm_l')||handL,center=left.clone().lerp(bonePoint(arm),.27);center.z+=.072;center.x+=leftSign*.035;
   let d=designOf(item(equip.shield)),f=d==='towershield'?.70:d==='roundshield'?.84:.77;
   let origin=src(d==='roundshield'?-.475:-.50,d==='roundshield'?.888:.90,.28);
   if(twoHand){let y=b.max.y-.32,back=profile.section(y),clearance=(equip.cape?.18:.09)+(equip.ammo?.055:0);fitPart(r,id,data,torso,origin,V(back.cx+leftSign*.035,y,back.back-clearance),V(f*.91,f*.91,f),V(0,Math.PI,0),equip.shield)}
   else fitPart(r,id,data,arm,origin,center,V(-leftSign*f,f,f),V(0,leftSign*.16,0),equip.shield);
  }else if(id==='headgear'){
   let hb=fitBounds(meshPoints(r.components.head,true),[[-.10,1.53,-.11],[.10,1.81,.10]]),hc=hb.getCenter(V()),hs=hb.getSize(V());
   // Fit the crown and facial opening to the actual imported head, with a small clearance.
   let x=fitClamp(hs.x/.215,.75,1.20),y=fitClamp(hs.y/.30,.76,1.13),z=fitClamp(hs.z/.226,.75,1.22);
   if(window.irlCloth66&&['goggles','spectacles','headphones'].includes(headDesign)){let f=window.irlCloth66.faceFit(hb,headDesign),ear=headDesign==='headphones';fitPart(r,id,data,r.head,V(0,ground+(ear?1.67:1.715),ear?0:.14),V(f.x,f.y,f.z),V(f.sx,f.sy,f.sz),V(),equip.head)}else fitPart(r,id,data,r.head,V(0,ground+1.685,0),hc,V(x,y,z),V(),equip.head);
  }else if(id==='cape'){
   let shoulder=b.max.y-.15,back=profile.section(shoulder),satchel=designOf(item(equip.cape))==='satchel';
   if(satchel){let at=V(profile.center.x,b.min.y+.20,profile.section(b.min.y+.22).back-.028);fitPart(r,id,data,torso,src(.14,1.10,-.22),at,V(.78,.76,.75),V(),equip.cape)}
   else {let at=V(back.cx,shoulder,back.back-.035),m=fitPart(r,id,data,torso,src(0,1.42,-.145),at,V(fitClamp(back.width/.23,.70,.96),.87,.88),V(),equip.cape);if(m&&window.irlCloth66){m.userData.cloth66=window.irlCloth66.create(m.geometry.attributes.position.array,r.appearance?7:11,r.appearance?9:15);m.userData.heavy66=/wool|velvet|plate|sentinel|mantle/i.test(equip.cape||'');m.geometry.attributes.position.setUsage(T.DynamicDrawUsage);m.frustumCulled=false}}
  }else if(id==='neck'){
   // Project the chain and pendant onto the actual garment's front surface.
   let top=b.max.y-.13,lo=top-.205,display=[];for(let i=0;i<data.length;i+=6){let oy=(data[i+1]-ground)/1.004,ny=top+(oy-1.40)*.82,section=profile.section(ny),depth=(data[i+2]-.19)*.40;display.push(section.cx+data[i]*.80,ny,section.front+.012+depth,...data.slice(i+3,i+6))}
   fitPart(r,id,display,torso,V(),V(),V(1,1,1),V(),equip.neck);
  }else if(id==='tool'){
   let d=designOf(item(equip.tool)),long=['axe','pick','hammer','rod'].includes(d),sec=profile.section(b.min.y+.15);
   if(long){let at=V(profile.center.x,b.min.y+.23,sec.back-.07);fitPart(r,id,data,torso,src(0,1.05,-.21),at,V(.76,.76,.75),V(0,0,-.05),equip.tool)}
   else {let at=V(profile.center.x+rightSign*(sec.width+.015),b.min.y+.10,sec.back*.42);fitPart(r,id,data,hips,src(.25,.87,-.13),at,V(.68,.68,.70),V(),equip.tool)}
  }else if(id==='ammo'){
   let at=V(profile.center.x-leftSign*.11,b.max.y-.24,profile.section(b.max.y-.24).back-.075);fitPart(r,id,data,torso,src(-.25,1.36,-.29),at,V(.76,.76,.76),V(),equip.ammo);
  }
 }
 if(equip.ring){let finger=r.bones.get('ring_01_r')||handR,at=bonePoint(finger),next=r.bones.get('ring_02_r'),axis=next?bonePoint(next).sub(at).normalize():V(0,1,0);at.addScaledVector(axis,.009);let geo=new T.TorusGeometry(.012,.003,6,16);geo.applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,0,1),axis));attachSimple(r,finger,geo,new T.MeshStandardMaterial({color:item(equip.ring)?.c||'#c2ad68',metalness:.65,roughness:.36}),at,equip.ring)}
 r.gearKey=signature;r.lastTick=null;r.feetBaseline=null;
}
// Gentle two-handed idle carry: the offhand follows a second grip on long weapons.
// Limit corrections so the original walk and run animations are untouched.
function updateTwoHandCarry(r,walk){
 if(walk||!r.weaponCarry)return;let a=r.bones.get('upperarm_l'),b=r.bones.get('lowerarm_l'),c=r.bones.get('hand_l');if(!a||!b||!c)return;
 r.root.updateMatrixWorld(true);let target=r.weaponCarry.mesh.localToWorld(r.weaponCarry.grip.clone()),p=bonePoint(c);if(p.distanceTo(target)>.72)return;
 for(let pass=0;pass<3;pass++)for(let joint of [b,a]){let origin=bonePoint(joint),from=bonePoint(c).sub(origin),to=target.clone().sub(origin);if(from.lengthSq()<1e-6||to.lengthSq()<1e-6)continue;from.normalize();to.normalize();let delta=new T.Quaternion().setFromUnitVectors(from,to),angle=2*Math.acos(fitClamp(delta.w,-1,1));let weight=Math.min(.40,.16/Math.max(.001,angle));delta=new T.Quaternion().slerp(delta,weight);let parentQ=joint.parent.getWorldQuaternion(new T.Quaternion());rememberCarryPose(r,joint);joint.quaternion.premultiply(parentQ.clone().invert().multiply(delta).multiply(parentQ));joint.updateMatrixWorld(true)}
}
// Additive animation layers are restored before the mixer advances; never accumulate.
function additiveBone(r,name,x,y,z){let bone=r.bones.get(name);if(!bone)return;rememberCarryPose(r,bone);bone.quaternion.multiply(new T.Quaternion().setFromEuler(new T.Euler(x,y,z,'XYZ')))}
function animateCape(r,t,walk,run,reduce){for(let m of r.parts){if(m.userData.gearPart!=='cape'||!m.userData.gearRotation)continue;m.quaternion.copy(m.userData.gearRotation);let c=m.userData.cloth66;if(!c||!window.irlCloth66)continue;let budget=artQuality67()?.cloth??40;reduce=reduce||!budget;let dt=c.last===null?Infinity:t-c.last;if(!reduce&&dt<1/(r.appearance?Math.min(24,budget):budget))continue;if(reduce&&c.reduced)continue;c.reduced=reduce;window.irlCloth66.step(c,t,{walk,run,reduce,heading:r.root.rotation.y,heavy:m.userData.heavy66});window.irlCloth66.deform(c,m.geometry.attributes.position.array);m.geometry.attributes.position.needsUpdate=true;m.geometry.computeVertexNormals()}}
function actorPose(r,p,walk,run,n=null){let reduced=audioPrefs().reduce,t=sceneTick/1000,phase=r.appearance?.phase||0;if(!reduced){
 let breath=Math.sin(t*1.65+phase*6.283),cycle=(t*.11+phase)%1,gesture=Math.pow(Math.max(0,Math.sin(cycle*6.283)),5);
 if(walk){additiveBone(r,'spine_03',run?-.055:-.025,0,Math.sin(t*(run?10:7))*.014)}
 else {additiveBone(r,'spine_03',breath*.017,Math.sin(t*.43+phase*9)*.025,Math.sin(t*.35+phase*5)*.021);additiveBone(r,'Head',Math.sin(t*.51+phase*12)*.027,Math.sin(t*.38+phase*7)*.09*gesture,Math.sin(t*.63)*.018)}
 if(n&&!walk){let distance=Math.hypot(pos.x-p.x,pos.z-p.z),role=(n.info?.[1]||'')+' '+(n.s?.type||''),active=distance>3.1?(interior?.plan?.activity?.kind==='forge'||interior?.plan?.activity?.kind==='anvil'?.55+.45*Math.sin(t*5.2):gesture):0,freeR=!r.carryHands?.r,freeL=!r.carryHands?.l;
  if(/smith|forge|brick|craft|model|engineer|cook|chef|potter|carv/i.test(role)){if(freeR){additiveBone(r,'upperarm_r',-.16*active,0,-.10*active);additiveBone(r,'lowerarm_r',0,.12*active,.16*active*Math.sin(t*4.4))}additiveBone(r,'Head',.055*active,0,0)}
  else if(/scholar|professor|archiv|librar|scribe|detective|writer|wizard/i.test(role)){additiveBone(r,'Head',.10*active,0,0);if(freeL)additiveBone(r,'lowerarm_l',.10*active,0,-.16*active);if(freeR)additiveBone(r,'lowerarm_r',.08*active,0,.14*active)}
  else if(distance<3.1&&freeR){let greet=Math.pow(Math.max(0,Math.sin(t*.62+phase*3)),9);additiveBone(r,'upperarm_r',-.07*greet,0,-.12*greet);additiveBone(r,'lowerarm_r',0,.07*greet,.12*greet)}
 }
 }
 if(!n&&combatMotion&&(!r.actions['combat-'+combatMotion.clip]||combatMotion.plan?.type==='bow'||combatMotion.kind==='guard')){let dt=combatMotion.plan?.elapsed??(sceneTick-combatMotion.t)/1000;if(dt>=0&&dt<combatMotion.total&&!combatMotion.plan?.cancelled){let f=Math.sin(Math.PI*dt/combatMotion.total),guard=combatMotion.kind==='guard',bow=combatMotion.plan?.type==='bow';if(bow){let pull=clamp(dt/(combatMotion.plan.release||.5),0,1)*(dt<combatMotion.plan.release?1:Math.max(0,1-(dt-combatMotion.plan.release)/.25));additiveBone(r,'upperarm_l',-.75*f,.18*f,.35*f);additiveBone(r,'lowerarm_l',-.18*f,0,-.16*f);additiveBone(r,'upperarm_r',-.70*f,-.35*pull,-.55*pull);additiveBone(r,'lowerarm_r',-.70*pull,.15*f,.60*pull);additiveBone(r,'spine_03',-.08*f,.38*pull,0)}else{additiveBone(r,'upperarm_r',-.5*f,guard?0:.32*f,-.30*f);additiveBone(r,'lowerarm_r',-.24*f,.12*f,.30*f);additiveBone(r,'spine_03',-.08*f,.15*f,0);if(guard){additiveBone(r,'upperarm_l',-.65*f,.12*f,.40*f);additiveBone(r,'lowerarm_l',-.55*f,0,-.25*f);additiveBone(r,'spine_01',-.12*f,0,.06*f)}}}}if(!n&&combatMotion?.plan?.weaponClass&&!combatMotion.plan.cancelled){let m=combatMotion.plan,dt=m.elapsed,cl=m.weaponClass;if(dt>=0&&dt<m.total){let f=Math.sin(Math.PI*dt/m.total),hit=Math.sin(Math.PI*clamp((dt-m.release)/Math.max(.05,m.contact-m.release),0,1));if(cl==='spear'){additiveBone(r,'upperarm_r',-.32*f,.06*f,-.04*f);additiveBone(r,'lowerarm_r',-.27*f,0,.12*f);additiveBone(r,'spine_03',-.08*f,.04*f,0)}else if(cl==='warhammer'||cl==='greatsword'||cl==='scythe'){additiveBone(r,'upperarm_r',-.18*f,.15*f,-.12*f);additiveBone(r,'upperarm_l',-.20*f,-.10*f,.10*f);additiveBone(r,'spine_03',-.10*hit,.20*f,0)}else if(cl==='dagger'||cl==='sabre'||cl==='whip'){additiveBone(r,'lowerarm_r',-.12*f,.08*f,.14*hit);additiveBone(r,'spine_03',-.035*f,.12*f,0)}else if(cl==='wand'){additiveBone(r,'lowerarm_r',-.22*f,0,.14*f);additiveBone(r,'upperarm_r',-.08*f,.12*f,-.06*f)}else if(cl==='crossbow'){additiveBone(r,'upperarm_l',.18*f,-.06*f,-.14*f);additiveBone(r,'lowerarm_r',.12*f,-.08*f,.10*f)}}}animateCape(r,t,walk,run,reduced);
 // Correct body height against the current foot contacts on uneven terrain.
 // Small bounded corrections preserve the authored stride and prevent exaggerated IK.
 r.root.updateMatrixWorld(true);if(walk&&!interior&&!reduced){let footL=r.bones.get('foot_l'),footR=r.bones.get('foot_r');if(footL&&footR){let a=bonePoint(footL),b=bonePoint(footR),f=a.y<b.y?a:b,dy=clamp(h(f.x,f.z)-h(p.x,p.z),-.10,.10);r.groundCorrection=(r.groundCorrection||0)*.76+dy*.24;r.root.position.y+=r.groundCorrection}}else r.groundCorrection=0;
 if(!n&&!walk&&combatMotion?.kind==='hit'&&!reduced){let u=clamp((sceneTick-combatMotion.t)/450,0,1),recoil=Math.sin(Math.PI*u);additiveBone(r,'spine_03',.09*recoil,-.11*recoil,.045*recoil);additiveBone(r,'Head',-.06*recoil,0,.025*recoil)}r.root.updateMatrixWorld(true)
}
// Measure the rendered heel and toe after animation blending. Arm a foot on
// the upswing, then trigger once on contact, including a forefoot jog landing.
const footPoint=new T.Vector3(),liftedFeet=[false,false];
function rigFootContact(r,walk){
 lastFoot=-1;
 for(let i=0;i<2;i++){
  if(!walk){liftedFeet[i]=false;continue}
  const side=i?'r':'l',heel=r.bones.get('foot_'+side),toe=r.bones.get('ball_'+side);
  if(!heel||!toe)continue;
  let hp=heel.getWorldPosition(new T.Vector3()),tp=toe.getWorldPosition(new T.Vector3());const clearance=Math.min(hp.y-h(hp.x,hp.z)-.101,tp.y-h(tp.x,tp.z)-.015);
  if(clearance>.055)liftedFeet[i]=true;
  if(liftedFeet[i]&&clearance<.017){liftedFeet[i]=false;heel.getWorldPosition(footPoint);soundFootContact(footPoint.x,footPoint.z)}
 }
}
function footIK67(r,walk){if(interior||!walk)return;for(let side of ['l','r']){let foot=r.bones.get('foot_'+side);if(!foot||!foot.parent?.isBone||!foot.parent.parent?.isBone)continue;let p=bonePoint(foot),ground=h(p.x,p.z)+.101,dy=ground-p.y;if(dy<-.025||dy>.14)continue;let target=p.clone();target.y+=clamp(dy,0,.085);for(let joint of [foot.parent,foot.parent.parent]){let origin=bonePoint(joint),a=bonePoint(foot).sub(origin),b=target.clone().sub(origin);if(a.lengthSq()<1e-6||b.lengthSq()<1e-6)continue;let d=new T.Quaternion().setFromUnitVectors(a.normalize(),b.normalize()),angle=2*Math.acos(clamp(d.w,-1,1));d=new T.Quaternion().slerp(d,Math.min(.6,.09/Math.max(.001,angle)));let parentQ=joint.parent.getWorldQuaternion(new T.Quaternion());rememberCarryPose(r,joint);joint.quaternion.premultiply(parentQ.clone().invert().multiply(d).multiply(parentQ));joint.updateMatrixWorld(true)}}}
function drawImportedPlayer(p,head,equip,walk,run){
 let r=importedPlayer;if(r.state!=='ready'||r.prefer!=='rigged'){if(r.root)r.root.visible=false;return false}
 try{
  importedGear(equip);restoreCarryPose(r);let m=combatMotion,elapsed=m?.plan?m.plan.elapsed:(sceneTick-(m?.t||0))/1000,combat=!!m&&elapsed<m.total&&!m.plan?.cancelled,clip=combat&&r.actions['combat-'+m.clip],target=clip?'combat-'+m.clip:walk?(run?'run':'walk'):'idle';
  if(r.active!==target||clip&&r.lastCombatSeq!==m.seq){if(clip)r.lastCombatSeq=m.seq;let prev=r.actions[r.active],next=r.actions[target];if(audioPrefs().reduce&&!walk&&!combat){r.mixer.stopAllAction();next.reset().setEffectiveWeight(1).play();r.mixer.update(0)}else{next.reset().setEffectiveWeight(1).setEffectiveTimeScale(1).play();if(prev&&prev!==next)prev.crossFadeTo(next,.26,false)}r.active=target}
  let dt=r.lastTick===null?0:Math.min(.1,Math.max(0,(sceneTick-r.lastTick)/1000));r.lastTick=sceneTick;if(audioPrefs().reduce&&!walk&&!combat)dt=0;if(clip)clip.setEffectiveTimeScale(clip.getClip().duration/Math.max(.15,m.total));else if(walk)r.actions[target].setEffectiveTimeScale((run?1.48:1.54)*clamp(gaitSpeed,.28,1));r.mixer.update(dt);r.head.scale.copy(r.headScale).multiplyScalar(.94);r.root.position.set(p.x,h(p.x,p.z),p.z);r.root.rotation.y=-head;actorPose(r,p,walk,run);if(!combat)updateTwoHandCarry(r,walk);if(!combat&&!audioPrefs().reduce)footIK67(r,walk);if(!walk&&r.weaponCarry&&r.carryHands)r.carryHands.l=true;else if(r.weaponCarry&&r.carryHands)r.carryHands.l=false;curlHeldFingers(r);
  rigFootContact(r,walk);r.root.visible=true;if(!r.activeOnScreen){r.activeOnScreen=true;setImportedStatus()}
  let day=climateState.daylight;for(let a of r.materials)a.material.envMapIntensity=interior?.25:.12+day*.65;for(let a of r.gearSurfaces||[])a.replacement.envMapIntensity=interior?.25:.12+day*.65;for(let m of r.parts)if(m.userData.ownGearMaterial)m.material.envMapIntensity=(interior?.25:.12+day*.65)*(artPrefs67?.reflections===false?.18:1);return true;
 }catch(e){r.state='fallback';r.error=String(e?.message||e).slice(0,180);r.activeOnScreen=false;if(r.root)r.root.visible=false;console.warn('Modular avatar render fallback',e);setImportedStatus();return false}
}
loadRiggedPlayer();

function poseGeometry(equip,npc,pose,walking,run){let key=JSON.stringify(equip)+'|'+(npc?.id||'player')+'|'+pose+'|'+Number(walking)+'|'+Number(run);let g=peopleGeo.get(key);if(g)return g;let keep=dest,oldBlend=walkBlend,oldTick=sceneTick;dest=[];walkBlend=walking?1:0;sceneTick=0;appendHuman({x:0,z:0},0,pose/4,walking,run,{equip},npc,true);g=softenActor(makeGeo(dest),true);dest=keep;walkBlend=oldBlend;sceneTick=oldTick;peopleGeo.set(key,g);if(peopleGeo.size>56){let used=new Set([...peopleMeshes.values()].map(m=>m.geometry));for(let [k,v] of peopleGeo){if(!used.has(v)&&v!==g){peopleGeo.delete(k);v.dispose();if(peopleGeo.size<=42)break}}}return g}

function npcIdentity(n){return n.kind==='lore-traveller'?'lore-lantern-merchant':n.kind==='quest'?'hub:'+n.s.hub:n.kind==='tavern-guest'?'hub:'+n.hub:n.id}
function npcHash(s){let h=2166136261;for(let c of s){h^=c.charCodeAt(0);h=Math.imul(h,16777619)}return h>>>0}
// Authored wardrobe accents, tools and silhouette overrides. Existing questkeeper
// gear is retained where not explicitly changed. NPC identity never depends on coordinates.
const NPC_STYLE={
 'original-0':{primary:'#a34b38',accent:'#ead2a2',tool:'Copperleaf mixing spoon',head:"Chef's hat"},
 'original-1':{primary:'#946980',accent:'#d6ba99',head:null,tool:'Clothworker\'s shears'},
 'original-2':{primary:'#807c6d',accent:'#9e8d70',tool:"Oswin's lantern",height:.96,hair:'#a5a29b'},
 'original-3':{primary:'#526c9c',accent:'#d5b66e',head:'Bronze filigree circlet',tool:"Ilyra's rune quill"},
 'original-4':{primary:'#77503b',accent:'#a6aeb2',head:null,tool:"Doric's rivet hammer",width:1.10},
 'original-5':{primary:'#9b9f9e',accent:'#80634c',weapon:"Knight's practice blade",shield:'Wooden shield',hair:'#a29a8c',height:1.02},
 'original-6':{primary:'#487b6d',accent:'#b99e72',cape:"Nessa's wayfarer cape",tool:"Trailfinder's compass"},
 'original-7':{primary:'#718d4a',accent:'#d9c48e',tool:"Herbalist's mortar",cape:"Botanist's satchel"},
 'original-8':{primary:'#776657',accent:'#b99d71',head:null,hands:'Braided leather wristguards',width:1.12},
 'original-9':{primary:'#536477',accent:'#c9ae76',weapon:'Greywatch oathblade',shield:'Greywatch kiteshield',height:1.07},
 'original-10':{primary:'#476b81',accent:'#d3c09a',tool:'Silverbrook compass'},
 'original-11':{primary:'#816b47',accent:'#a0aa78',tool:'Explorer\'s sextant'},
 'original-12':{primary:'#874c54',accent:'#ead3a5',tool:"Pantry keeper's ladle"},
 'original-13':{primary:'#b08b50',accent:'#5f8792',tool:'Brickwright precision mallet'},
 mind:{primary:'#52647c',accent:'#c3ae87',head:'Gilded artisan spectacles',tool:'Alderwick novice journal',hair:'#b2aaa0',height:1.03},
 craft:{primary:'#957451',accent:'#6c9295',tool:'Brickwright layout compass'},
 arena:{primary:'#725c52',accent:'#bea16c',weapon:'Greywatch warhammer',head:null,width:1.12},
 forest:{primary:'#3f694f',accent:'#c19e66',weapon:'Briarwood longbow'},
 grow:{primary:'#8e9a5d',accent:'#c5a475',tool:'Barleyfield pruning shears'},
 sea:{primary:'#426b78',accent:'#bfa36b',tool:'Silverbrook compass'},
 marsh:{primary:'#706e4e',accent:'#91a99c',tool:'Mossfen observation lens'},
 frost:{primary:'#7987ae',accent:'#c0d0dc',tool:'Frostpine illuminated codex',hair:'#c6c1b6'},
 market:{primary:'#9b764a',accent:'#874d52',cape:"Merchant's velvet cape"},
 archive:{primary:'#795b82',accent:'#c9b481',tool:'Copperleaf drafting quill'},
 healer:{primary:'#668e85',accent:'#d8cfb0',tool:"Herbalist's mortar"},
 resonance:{primary:'#7c5388',accent:'#bd9c66',head:'Dustgroove headphones'},
 mill:{primary:'#bd9256',accent:'#e4ceaa',tool:'Copperleaf mixing spoon'},
 woodcarve:{primary:'#875f3e',accent:'#c3b28b',tool:'Copperleaf carving knife'},
 pottery:{primary:'#b77859',accent:'#789a99',head:null},
 fish:{primary:'#4a7983',accent:'#c0a475',tool:'Silverbrook fishing rod'},
 herb:{primary:'#68906b',accent:'#c2ad8b',tool:"Herbalist's mortar"},
 clock:{primary:'#85734d',accent:'#c8ae77',head:'Gilded artisan spectacles',tool:'Apprentice hammer'},
 observatory2:{primary:'#56628b',accent:'#b4c6d0',tool:'Glasslight lens'},
 'lens-court':{primary:'#566d7a',accent:'#c59a61',head:'Gilded artisan spectacles',tool:"Sable's last-light lens"},
 'puzzle-den':{primary:'#6f497f',accent:'#d2b564',head:"Riddlewright's cap",tool:"Master riddlewright's codex"},
 'paper-theatre':{primary:'#8b4857',accent:'#dfc2a0',head:null,tool:"Fenn's playwright quill",cape:'Red cape'},
 clockwork:{primary:'#ae824b',accent:'#617d84',head:"Master modelmaker's lenses",tool:"Tavi's precision hammer"},
 'tea-garden':{primary:'#80966d',accent:'#d8c6a0',tool:"Jun's porcelain tasting spoon"},
 oddments:{primary:'#6d647e',accent:'#b9ad84',head:'Gilded artisan spectacles',tool:"Moth's curatorial lens"},
 deadletters:{primary:'#a44742',accent:'#d2c19a',cape:"Postmaster's red dispatch bag",tool:"Nim's future-post quill"},
 'brass-ear':{primary:'#55446b',accent:'#d3b36b',head:'Dustgroove headphones'},
 'map-folly':{primary:'#477d7f',accent:'#bda779',cape:"Pell's teal mapcase",tool:"Pell's surveyor compass"},
 'fox-fig':{primary:'#a16b40',accent:'#e0cba3',head:null,tool:"Pantry keeper's ladle"},
 detective:{primary:'#3f5366',accent:'#a98c65',head:null,tool:"Voss's magnifying lens",height:1.04},
 aviary:{primary:'#789653',accent:'#ddc690',cape:'Featherwatch field satchel',tool:"Wren's field lens"},
 'kite-yard':{primary:'#c28d45',accent:'#648e9d',head:"Brickwright cap",hands:'Windwhistle engineer gloves',tool:"Puck's folding gauge"},
 'pantry-lab':{primary:'#b66b3e',accent:'#ddbf86',tool:"Saffron's tasting spoon"},
 'star-watch':{primary:'#5b568d',accent:'#d3c590',head:'Moonphase circlet',tool:"Lyra's starfinder lens"},
 salvage:{primary:'#8e6d55',accent:'#8b9b9e',head:null,tool:'Rag & Rivet valuation lens'},
 steward:{primary:'#776445',accent:'#d2b56c',tool:'Alderwick novice journal'}
};
const MERCHANT_STYLE=[
 ['#907246',"Merchant's velvet cape",null],['#86596f',null,'Bronze filigree circlet'],['#7c9855',"Botanist's satchel",'Barleyfield straw hat'],
 ['#4c734c',null,'Briarwood ranger hood'],['#4d7889',null,'Eastmere tricorne'],['#8d8058',null,'Mossfen trail hat'],
 ['#6b699c',null,'Frostpine scholar hood'],['#727778',null,'Greywatch open helm'],['#b28a53',null,'Brickwright cap'],
 ['#96714d',null,'Amberfall Explorer\'s hood'],['#6f83a8',null,'Crownspire Explorer\'s hood'],['#51878c',null,'Eastmere tricorne'],['#7c935d',null,'Barleyfield straw hat']
];
const npcAppearanceCache=new Map();
function npcAppearance(n){
 let id=npcIdentity(n),cached=npcAppearanceCache.get(id);if(cached)return cached;let hash=npcHash(id+'|'+(n.kind==='lore-traveller'?'Lantern Merchant':n.info[0])),hub=id.startsWith('hub:')?id.slice(4):id,style=NPC_STYLE[hub]||{},merchant=n.kind==='merchant'?MERCHANT_STYLE[Number(n.id.slice(1))]:null;
 let skin=['#c89c78','#b98764','#e1b395','#916448','#d2a27d','#a67455','#e0ba98'][(hash>>>3)%7],hair=['#352a22','#674832','#8f623b','#42322b','#a18b68','#584033','#292823','#b3aba0'][(hash>>>9)%8];
 let primary=style.primary||merchant?.[0]||n.info[3]||'#7c8462',accent=style.accent||['#c4ae80','#9e7052','#758d87','#a5a4a1'][(hash>>>15)%4];
 let equip={...n.equip};if(merchant){equip.head=merchant[2];if(merchant[1])equip.cape=merchant[1];if(/Grower|provisioner/i.test(n.info[1]))equip.body="Grower's linen apron";else if(/Chandler|quartermaster/i.test(n.info[1]))equip.body="Harbour master's coat";else if(/Arcane|curator/i.test(n.info[1]))equip.body="Frostpine study robe";else if(/Armourer/i.test(n.info[1]))equip.body='Greywatch brigandine'}
 for(let slot of ['head','body','cape','tool','weapon','shield','hands','feet','neck','legs'])if(Object.prototype.hasOwnProperty.call(style,slot))equip[slot]=style[slot];
 for(let [slot,name] of Object.entries(equip))if(!name||item(name)?.s!==slot)delete equip[slot];
 let result={id,equip,primary,accent,skin,hair:style.hair||hair,height:style.height||.94+(hash%13)*.009,width:style.width||.92+((hash>>>6)%13)*.013,faceWidth:.91+((hash>>>12)%13)*.015,faceDepth:.94+((hash>>>17)%9)*.014,jaw:.92+((hash>>>21)%9)*.025,nose:.92+((hash>>>25)%7)*.027,hairVolume:.89+((hash>>>19)%9)*.026,phase:(hash%997)/997};npcAppearanceCache.set(id,result);return result;
}
function personaliseNpcFace(r,a){
 let skin=new T.Color(a.skin),base=new T.Color('#c89c78'),ratio=V(skin.r/Math.max(.01,base.r),skin.g/Math.max(.01,base.g),skin.b/Math.max(.01,base.b));
 for(let key of ['head','hair'])for(let m of r.components[key]||[]){let g=m.geometry.clone(),p=g.attributes.position; r.ownedGeometry.push(g);m.geometry=g;
  for(let i=0;i<p.count;i++){let x=p.getX(i),y=p.getY(i),z=p.getZ(i);if(y<1.53)continue;let jawWeight=Math.max(0,1-Math.abs(y-1.59)/.12),noseWeight=Math.exp(-((x/.043)**2+((y-1.68)/.045)**2))*Math.max(0,Math.min(1,(z-.05)*20));p.setXYZ(i,x*a.faceWidth*(1+(a.jaw-1)*jawWeight),key==='hair'&&y>1.72?1.72+(y-1.72)*a.hairVolume:y,z*a.faceDepth+(a.nose-1)*.07*noseWeight)}
  p.needsUpdate=true;g.computeVertexNormals();let mat=m.material,n=String(m.name).toLowerCase();
  if(key==='hair'){if(mat.color)mat.color.set(a.hair);continue}
  if(/eye|brow/.test(n)){if(/brow/.test(n)&&mat.color)mat.color.set(a.hair);continue}
  let col=g.attributes.color;if(col){for(let i=0;i<col.count;i++)col.setXYZ(i,Math.min(1,col.getX(i)*ratio.x),Math.min(1,col.getY(i)*ratio.y),Math.min(1,col.getZ(i)*ratio.z));col.needsUpdate=true}else if(mat.color)mat.color.set(a.skin);
 }
 for(let v of r.materials)if(['head','hair'].includes(v.key)&&v.material.color)v.original=v.material.color.clone();
}
function applyNpcPalette(r,selected,equip){let a=r.appearance;for(let v of r.materials){let {key,material:m,name}=v;if(!selected.has(key)||!m.color)continue;if(key==='head')continue;if(key==='hair'){m.color.set(a.hair);continue}if(/regular_male|skin/.test(name)){m.color.lerp(new T.Color(a.skin),.55);continue}if(/Torso|Arms|hood/.test(key))m.color.lerp(new T.Color(a.primary),.78);else if(/Legs|Feet|pauldron/.test(key))m.color.lerp(new T.Color(a.accent).multiplyScalar(.68),.58)}
 for(let v of r.gearSurfaces||[]){let aKey=Object.entries(r.components).find(([,meshes])=>meshes.includes(v.mesh))?.[0]||'';v.replacement.color.lerp(new T.Color(/Torso|pauldron/.test(aKey)?a.primary:a.accent),.55)}
}
function disposeNpcRig(r){r.root.removeFromParent();restoreCarryPose(r);r.mixer.stopAllAction();r.mixer.uncacheRoot(r.model);restoreGearSurfaces(r);for(let m of r.parts){m.geometry.dispose();if(m.userData.ownGearMaterial)m.material.dispose()}for(let g of r.ownedGeometry)g.dispose();for(let a of r.materials)a.material.dispose();let skeletons=new Set();r.model.traverse(m=>{if(m.isSkinnedMesh)skeletons.add(m.skeleton)});for(let skeleton of skeletons)skeleton.dispose()}
function getNpcRig(n){let a=npcAppearance(n),id=a.id;if(!npcRigTemplate||npcRigFailures.has(id))return null;let r=npcRigs.get(id);if(r)return r;
 try{if(!peopleMat)peopleMat=surface('actor');r=cloneModularRig(npcRigTemplate);r.appearance=a;r.root=new T.Group();r.root.add(r.model);personaliseNpcFace(r,a);scene.add(r.root);r.root.visible=false;importedGear(a.equip,r);r.actions.idle.time=a.phase*r.actions.idle.getClip().duration;r.mixer.update(0);r.lastUsed=sceneTick;npcRigs.set(id,r);return r}catch(e){if(r?.root)disposeNpcRig(r);npcRigFailures.add(id);console.warn('NPC modular fallback',id,e);return null}}
function drawModularNpc(n,p,heading){let r=getNpcRig(n);if(!r)return false;try{let a=r.appearance,dt=r.lastTick===null?0:Math.min(.1,Math.max(0,(sceneTick-r.lastTick)/1000));r.lastTick=sceneTick;r.lastUsed=sceneTick;restoreCarryPose(r);r.mixer.update(audioPrefs().reduce?0:dt*(.85+a.phase*.30));r.head.scale.copy(r.headScale).multiplyScalar(.94);r.root.position.set(p.x,h(p.x,p.z),p.z);r.root.rotation.y=-heading;r.root.scale.set(a.width,a.height,a.width);actorPose(r,p,false,false,n);curlHeldFingers(r);r.root.visible=true;let intensity=interior?.25:.12+climateState.daylight*.65;for(let a of r.materials)a.material.envMapIntensity=intensity;for(let a of r.gearSurfaces||[])a.replacement.envMapIntensity=intensity;return true}catch(e){r.root.visible=false;npcRigFailures.add(r.appearance.id);console.warn('NPC pose fallback',e);return false}}
function pruneNpcRigs(seen){for(let [id,r] of npcRigs){if(seen.has(id))continue;r.root.visible=false;r.lastTick=null}let inactive=[...npcRigs.entries()].filter(([id])=>!seen.has(id)).sort((a,b)=>a[1].lastUsed-b[1].lastUsed);while(npcRigs.size>24&&inactive.length){let [id,r]=inactive.shift();disposeNpcRig(r);npcRigs.delete(id)}}
const modularPortraitCache=new Map();
window.irlModularNpcPortrait=n=>{
 if(!npcRigTemplate||failed||window.irlClassicMode?.())return '';let id=npcIdentity(n);if(modularPortraitCache.has(id))return modularPortraitCache.get(id);
 let r=getNpcRig(n);if(!r)return '';let root=r.root,parent=root.parent,position=root.position.clone(),rotation=root.quaternion.clone(),scale=root.scale.clone(),visible=root.visible,target=renderer.getRenderTarget(),viewport=renderer.getViewport(new T.Vector4()),scissor=renderer.getScissor(new T.Vector4()),scissorTest=renderer.getScissorTest(),rt=null;
 try{
  let portraitScene=new T.Scene();portraitScene.background=new T.Color('#293d40');portraitScene.environment=scene.environment;
  let ambient=new T.HemisphereLight('#e7ebef','#917d72',1.32),key=new T.DirectionalLight('#fff1df',2.3),fill=new T.DirectionalLight('#b1cee3',1.0);key.position.set(2,4,3);fill.position.set(-3,2,1);portraitScene.add(ambient,key,fill);
  portraitScene.add(root);root.position.set(0,0,0);root.rotation.set(0,-.17,0);let a=r.appearance;root.scale.set(a.width,a.height,a.width);root.visible=true;root.updateMatrixWorld(true);
  let head=bonePoint(r.head),tallHat=designOf(item(a.equip.head))==='toque',cy=head.y+(tallHat?.085:.022)*a.height;
  let half=tallHat?.345:.29;let camera=new T.OrthographicCamera(-half*.9375,half*.9375,half,-half,.05,12);
  camera.position.set(head.x+.21,cy+.055,3.8);camera.lookAt(head.x,cy,head.z);
  const rim=new T.DirectionalLight('#ffd4a1',1.7);rim.position.set(-1.4,2,-2);portraitScene.add(rim);
  rt=new T.WebGLRenderTarget(240,256,{depthBuffer:true});rt.texture.colorSpace=T.SRGBColorSpace;renderer.setRenderTarget(rt);renderer.setViewport(0,0,240,256);renderer.setScissorTest(false);renderer.render(portraitScene,camera);let pixels=new Uint8Array(240*256*4);renderer.readRenderTargetPixels(rt,0,0,240,256,pixels);
  let canvas=document.createElement('canvas');canvas.width=240;canvas.height=256;let ctx=canvas.getContext('2d');if(!ctx)return '';let im=ctx.createImageData(240,256);for(let y=0;y<256;y++)im.data.set(pixels.subarray((255-y)*240*4,(256-y)*240*4),y*240*4);ctx.putImageData(im,0,0);let url=canvas.toDataURL('image/png');modularPortraitCache.set(id,url);return url
 }catch(e){console.warn('Modular portrait unavailable',e);return ''}finally{if(parent)parent.add(root);else root.removeFromParent();root.position.copy(position);root.quaternion.copy(rotation);root.scale.copy(scale);root.visible=visible;root.updateMatrixWorld(true);renderer.setRenderTarget(target);renderer.setViewport(viewport);renderer.setScissor(scissor);renderer.setScissorTest(scissorTest);rt?.dispose();renderer.shadowMap.needsUpdate=true}
};
window.irlNpcRigStatus=()=>({ready:!!npcRigTemplate,cached:npcRigs.size,active:[...npcRigs.values()].filter(r=>r.root.visible).length,fallbacks:[...npcRigFailures]});

function updatePeople(){let seen=new Set(),npcSeen=new Set();frameContacts.clear();frameContacts.set('local',pos);if(!peopleMat)peopleMat=surface('actor');function place(id,p,head,equip,npc,pose,walk,run){let m=peopleMeshes.get(id),geo=poseGeometry(equip,npc,pose,walk,run);if(!m){m=new T.Mesh(geo,peopleMat);m.castShadow=false;m.receiveShadow=true;scene.add(m);peopleMeshes.set(id,m)}else if(m.geometry!==geo)m.geometry=geo;m.position.set(p.x,h(p.x,p.z)-terrain(0,0)+(walk||audioPrefs().reduce?0:Math.sin(sceneTick*.002+(npc?.x||0))*.012),p.z);m.rotation.y=-head;m.visible=true;seen.add(id)}
let pose=walking?Math.round((phase%(Math.PI*2))*4)%25:0,visual=window.irlVisualEquipment65?.()||S.equip;if(!drawImportedPlayer(pos,heading,visual,walking,run)){liftedFeet.fill(false);place('local-player',pos,heading,visual,null,pose,walking,run);proceduralFootContact()}for(let n of NPCS){if(!interior&&Math.hypot(pos.x-n.x,pos.z-n.z)>17||!npcVisible(n))continue;let p=npcPosition(n);if(Math.hypot(pos.x-p.x,pos.z-p.z)>15)continue;frameContacts.set(npcIdentity(n),p);let heading=npcHeading(n,p);if(drawModularNpc(n,p,heading))npcSeen.add(npcIdentity(n));else place(n.id,p,heading,npcAppearance(n).equip,n,0,false,false)}pruneNpcRigs(npcSeen);for(let p of visibleRemote()){frameContacts.set('remote:'+p.id,{x:p.px,z:p.pz});let pose=p.walk?Math.round((p.phase%(Math.PI*2))*4)%25:0;place('remote:'+p.id,{x:p.px,z:p.pz},p.ph,remoteEquip(p),null,pose,p.walk,p.run)}for(let [id,m] of peopleMeshes)if(!seen.has(id)){scene.remove(m);peopleMeshes.delete(id)}}

// Soft contact shadows use the current actor position on every frame, independent of static sun shadows.
const contactShadows=new Map(),frameContacts=new Map();let contactTexture=null,contactGeo=null;
function contactShadow(id,p,day){let m=contactShadows.get(id);if(!m){
 if(!contactTexture){let can=document.createElement('canvas');can.width=can.height=64;let c=can.getContext('2d'),g=c.createRadialGradient(32,32,1,32,32,31);g.addColorStop(0,'rgba(24,18,14,.62)');g.addColorStop(.42,'rgba(24,18,14,.40)');g.addColorStop(1,'rgba(24,18,14,0)');c.fillStyle=g;c.fillRect(0,0,64,64);contactTexture=new T.CanvasTexture(can);contactGeo=new T.PlaneGeometry(1,1)}
 m=new T.Mesh(contactGeo,new T.MeshBasicMaterial({map:contactTexture,transparent:true,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2}));m.rotation.x=-Math.PI/2;m.renderOrder=1;scene.add(m);contactShadows.set(id,m)
 }m.position.set(p.x,h(p.x,p.z)+.025,p.z);m.scale.set(.73,.55,1);m.material.opacity=.55+day*.35;m.visible=true
}
function updateContactShadows(day){for(let [id,p] of frameContacts)contactShadow(id,p,day);for(let [id,m] of contactShadows)if(!frameContacts.has(id)){scene.remove(m);m.material.dispose();contactShadows.delete(id)}}
let uploadedDynamic=null;
function syncInterior(){
 let sig=interior?.plan?interior.id+'|'+interior.floorIndex+'|'+interior.progress+'|'+(interiorEngine?.revision()||0)+'|'+(interior.type==='player-home'?homeViewSignature():''):interior?.type==='player-home'?homeViewSignature():'';
 if(shownRoom===interior&&shownHomeSignature===sig)return;shownHomeSignature=sig;
 if(outdoorVisibility){for(let [m,visible] of outdoorVisibility)m.visible=visible;outdoorVisibility=null}
 interiorEngine?.hide();
 if(shownRoom&&!shownRoom.plan){let m=roomShells.get(shownRoom.id);if(m)m.visible=true}
 if(interiorMesh){scene.remove(interiorMesh);interiorMesh.geometry.dispose();litMaterials.delete(interiorMesh.material);interiorMesh.material.dispose();interiorMesh=null}
 shownRoom=interior;
 if(interior?.plan&&interiorEngine){try{outdoorVisibility=outdoorMeshes.map(m=>[m,m.visible]);for(let m of outdoorMeshes)m.visible=false;interiorEngine.show(interior,interior.plan,sig)}catch(e){console.warn('Living interior failed, returning safely to exterior',e);for(let [m,visible] of outdoorVisibility||[])m.visible=visible;outdoorVisibility=null;interiorEngine.hide();window.irlInteriorReady=()=>false;leaveRoom();shownRoom=null;toast('Detailed interior unavailable; use legacy room.');return}}
 else if(interior){let m=roomShells.get(interior.id);if(m)m.visible=false;interiorMesh=new T.Mesh(softenActor(makeGeo(roomMesh(interior),'props')),surface('props'));interiorMesh.receiveShadow=true;scene.add(interiorMesh)}
 renderer.shadowMap.needsUpdate=true;shadowX=Infinity
}
function renderFrame(eye,target,dyn){
 if(failed||window.irlClassicMode?.())return false;
 try{
 let [w,hh]=renderDimensions();if(w!==pw||hh!==ph){pw=w;ph=hh;renderer.setSize(w,hh,false);cam.aspect=w/hh;cam.updateProjectionMatrix()}
 const bearing=(climate.bearing??235)*Math.PI/180;
 windVector.value.set(-Math.sin(bearing),Math.cos(bearing)).multiplyScalar(audioPrefs().reduce?0:.24+clamp(climate.wind/22,0,1.6));
 syncInterior();if(!interior?.plan)updateGroundLods();let fov=photo67?.active?photo67.fov:180/3.15;if(cam.fov!==fov){cam.fov=fov;cam.updateProjectionMatrix()}cam.position.set(...eye);cam.lookAt(...target);let a=window.irlArt67?.clock(climateState,photo67)||climateState,cloud=climate.cloud/100,day=a.daylight,gold=a.golden,quality=artQuality67(),gate=gateFor(pos.x,pos.z);artFrame67=window.irlArt67?.atmosphere(artFrame67,gate,1/30)||null;skyDome.position.copy(cam.position);skyDay.value=day;for(let m of litMaterials){m.envMapIntensity=(interior?.type==='player-home'?.20:interior?.16:.10+.63*day)*(1-cloud*.22)*(artPrefs67?.reflections===false?.18:1);if(m.userData.wetUniform)m.userData.wetUniform.value=interior?0:clamp(climate.rain*.40,0,1)}skyCloud.value=cloud;skyGold.value=gold;window.irlSkyWeather?.();skyTime.value=audioPrefs().reduce?0:performance.now()/1000;skySun.value.set(Math.cos(a.progress*Math.PI)*23,7+a.height*27,-13).normalize();scene.background.set(0x1b263b).lerp(new T.Color(0xadc2d0),day).lerp(new T.Color(0xe4b28b),gold*.38).lerp(new T.Color(0x77848d),cloud*day*.55);scene.fog.color.copy(scene.background);scene.fog.near=climate.code===45||climate.code===48?13:24+day*5;scene.fog.far=climate.code===45||climate.code===48?47:83+day*9;hemi.color.set(0x9db8ec).lerp(new T.Color(0xc5ddf6),day);hemi.groundColor.set(0x5d657e).lerp(new T.Color(0x9c9477),day);hemi.intensity=.88+day*.36;nightFill.intensity=(1-day)*.32+(interior ? .40 : 0);light.color.set(0xb9cef8).lerp(new T.Color(0xffe6bb),day).lerp(new T.Color(0xffa15c),gold*.70);let stormFlash=climate.code>=95&&!audioPrefs().reduce?Math.pow(Math.max(0,Math.sin(sceneTick*.00067)),90)*.55:0;light.intensity=.32+day*(2.55-1.20*cloud)+stormFlash;renderer.toneMappingExposure=(1.14+day*.04)*(artFrame67?.exposure||1)*(photo67?.active?photo67.exposure:1);if(artFrame67&&!interior){let tint=new T.Color().setRGB(...artFrame67.fog,T.SRGBColorSpace),sunTint=new T.Color().setRGB(...artFrame67.sun,T.SRGBColorSpace),earth=new T.Color().setRGB(...artFrame67.ground,T.SRGBColorSpace);scene.fog.color.lerp(tint,day*.48);hemi.groundColor.lerp(earth,.65);light.color.lerp(sunTint,day*.42);if(climate.code!==45&&climate.code!==48){scene.fog.near=artFrame67.near;scene.fog.far=artFrame67.far}}groundMesh.material.roughness=climate.rain>0?.46:.87;let night=1-day,near=nearbyLamps();localLights.forEach((l,i)=>{let p=near[i];l.intensity=p&&!interior&&Math.hypot(p.x-pos.x,p.z-pos.z)<22?night*(24+(audioPrefs().reduce?0:1.0*Math.sin(sceneTick*.002+i*1.9))):0;if(p)l.position.set(p.x,p.y,p.z);if(interior){let a=interior.plan&&interiorEngine?.lights()[i];if(a){l.position.set(interior.x+a.x,interior.floor+a.y,interior.z+a.z);l.color.set(a.kind==='window'?0xd9e8ff:0xffc080);l.intensity=a.kind==='window'?3+day*11:a.kind==='fire'?17+(audioPrefs().reduce?0:Math.sin(sceneTick*.006+i)*2):14;l.distance=a.kind==='fire'?7:9;l.decay=2}else if(!interior.plan&&i===0){l.position.set(interior.x,(interior.floor||terrain(interior.x,interior.z))+2.6,interior.z);l.intensity=18}else l.intensity=0}else l.color.set(0xffbd75)});for(let orb of lampOrbs){orb.visible=night>.15&&!interior;orb.material.opacity=night*.95;if(orb.children[0])orb.children[0].material.opacity=night*.70}
 // The static shadow projection and its texture are updated together, never independently.
 // A fixed world-space grid keeps the map stationary while the player/camera moves.
 if(!Number.isFinite(shadowX)||Math.abs(camera.x-shadowX)>7||Math.abs(camera.z-shadowZ)>7||sceneTick-shadowSunTime>30000||renderer.shadowMap.needsUpdate){
  shadowX=Math.round(camera.x/8)*8;shadowZ=Math.round(camera.z/8)*8;shadowSunTime=sceneTick;
  let level=interior?.plan?interior.floor:0;light.position.set(shadowX+Math.cos(a.progress*Math.PI)*23,level+7+a.height*27,shadowZ-13);light.target.position.set(shadowX,level,shadowZ);light.target.updateMatrixWorld();light.updateMatrixWorld();renderer.shadowMap.needsUpdate=true;
 }
 let stamp=Math.floor(sceneTick/45)+','+pos.x.toFixed(3)+','+pos.z.toFixed(3)+','+heading.toFixed(3)+','+phase.toFixed(3)+','+walking+','+run+','+JSON.stringify(S.equip)+JSON.stringify(S.worldUnlocks);
 if(uploadedDynamic!==dyn){uploadedDynamic=dyn;lastAvatar=stamp;let old=actor.geometry;actor.geometry=makeGeo(dyn,'props');old.dispose()}updatePeople();artisanAssets?.update(pos,!!interior,graphicsProfile,climate.rain);if(enemyAssets){let aa=combatWorld?.actors()||[];enemyAssets.update(aa,pos,sceneTick,!!interior,regionUnlocked,audioPrefs().reduce);for(let e of aa)if(!e.dead&&enemyAssets.visible(e.site.id))frameContacts.set('enemy:'+e.site.id,e)}updateContactShadows(day);natureSystem?.update(pos.x,pos.z,!!interior,graphicsProfile==='ultra'?'high':graphicsProfile,performance.now()/1000,audioPrefs().reduce,clamp(climate.rain*.40,0,1),climate.wind,climate.bearing,quality?.density??1);atmosphereSystem?.update({x:pos.x,z:pos.z,time:performance.now()/1000,day,cloud,inside:!!interior,room:interior,reduce:audioPrefs().reduce,mode:graphicsProfile,wind:climate.wind||0,rain:climate.rain||0,viewport:hh,gate,budget:quality?.particles??1});
 terrainSystem?.tick({x:pos.x,z:pos.z,day,time:performance.now()/1000,rain:climate.rain,temp:climate.temp,gold:a.progress<.5?gold:0,inside:!!interior,reduce:audioPrefs().reduce,mode:graphicsProfile});
 waterUniform.value=audioPrefs().reduce?0:performance.now()/1000;if(waterMat?.userData.rainUniform)waterMat.userData.rainUniform.value=clamp(climate.rain*.65,0,1);
 if(interior?.plan){skyDome.visible=false;scene.background.set(0x171c20);scene.fog.color.set(0x171c20);scene.fog.near=25;scene.fog.far=65;hemi.intensity=.72;nightFill.intensity=.30;light.intensity=.25+day*.55;if(interiorEngine?.update(eye,target,{day,time:performance.now()/1000,reduce:audioPrefs().reduce}))renderer.shadowMap.needsUpdate=true;}else skyDome.visible=true;
 cam.updateMatrixWorld();if(cinematicSystem)cinematicSystem.render(quality?.ao===0?'balanced':graphicsProfile,w,hh,{day,gold,cloud,sun:skySun.value,inside:!!interior,saturation:artFrame67?.saturation||1,focus:photo67?.active?photo67.focus:0,focusDistance:Math.hypot(eye[0]-target[0],eye[1]-target[1],eye[2]-target[2])});else renderer.render(scene,cam);if(photoCapture67){photoCapture67=false;capturePhoto67(layer)}return true
 }catch(e){if(interior?.plan){console.warn('Interior render fallback',e);window.irlInteriorReady=()=>false;leaveRoom();force=true;return false}if(terrainSystem&&!terrainShaderFallback){terrainShaderFallback=String(e?.message||e).slice(0,180);console.warn('Living terrain shader fallback; retaining HD scenery',e);let previous=groundMesh.material,m=surface('ground');for(let mesh of groundMaterialMeshes)mesh.material=m;groundMesh.material=m;litMaterials.delete(previous);previous.dispose();force=true;return false}console.warn('HD rendering failed, returning to classic mode',e);failed=true;layer.remove();if(badge){badge.textContent='Classic renderer';badge.classList.add('off')}return false}
}
const projectedVector=new T.Vector3();return {draw:renderFrame,enemyVisible:id=>!!enemyAssets?.visible(id),enemyState:id=>enemyAssets?.state(id)||'unavailable',active:()=>!failed&&!window.irlClassicMode?.(),project:(x,y,z)=>{if(failed||window.irlClassicMode?.())return null;projectedVector.set(x,y,z).project(cam);return projectedVector.z>1||projectedVector.z< -1?null:[(projectedVector.x+1)*50,(1-projectedVector.y)*50]}};
})();

const combatFX61=window.irlCombatEffects61?.mount(world,projectPoint,terrain,()=>audioPrefs().reduce);window.irlCombatEffectsStatus61=()=>combatFX61?.status();const originalDraw=draw;draw=function(){force=true;geometryDirty=true;paint()};
function importedPlayerFrameInterval(){return hdRender.active?.()?1000/(combatWorld?.animated()&&adaptiveScale>.76?60:artQuality67()?.fps||30):(window.irlRiggedFrameInterval?.()||100)}
let lastLiveMap=-1000,moveSpeed=0,gaitSpeed=0,combatAccum61=0,combatSeq61=0;function update(t){let dt=Math.min(.10,Math.max(0,(t-lastTime)/1000||0));lastTime=t;if(!visibility){lastFoot=-1;requestAnimationFrame(update);return}let vx=(keys.has('d')||keys.has('arrowright')?1:0)-(keys.has('a')||keys.has('arrowleft')?1:0),vz=(keys.has('s')||keys.has('arrowdown')?1:0)-(keys.has('w')||keys.has('arrowup')?1:0),moving=!!(vx||vz);if(document.getElementById('modal')?.open||fullMap.open)keys.clear();if(keys.has('q'))targetYaw-=dt*1.25;if(keys.has('e'))targetYaw+=dt*1.25;if(keys.has('pageup'))targetPitch=clamp(targetPitch+dt*.75,.18,1.36);if(keys.has('pagedown'))targetPitch=clamp(targetPitch-dt*.75,.18,1.36);run=keys.has('shift')||runToggle;let prevWalk=walking;walking=false;if(document.getElementById('modal')?.open||fullMap.open||photo67?.active){keys.clear();moving=false}if(photo67?.active&&(combatWorld?.active()||combatWorld?.status()?.tactical))exitPhoto67();if(moving){let m=Math.hypot(vx,vz);vx/=m;vz/=m;let dx=vx*Math.cos(yaw)+vz*Math.sin(yaw),dz=-vx*Math.sin(yaw)+vz*Math.cos(yaw),desiredSpeed=(interior?(run?2.8:1.75):(run?5.8:3.1))*(combatWorld?.speed()||1)*(1+(combatWorld?.active()?0:window.irlRelicEffects65?.().move||0));moveSpeed+=(desiredSpeed-moveSpeed)*(1-Math.exp(-dt*9));let fromX=pos.x,fromZ=pos.z,speed=moveSpeed,xx=pos.x+dx*dt*speed,zz=pos.z+dz*dt*speed;if(allowed(xx,pos.z)){if(Math.abs(xx-pos.x)>1e-5)walking=true;pos.x=xx}if(allowed(pos.x,zz)){if(Math.abs(zz-pos.z)>1e-5)walking=true;pos.z=zz}let blocked=gateFor(xx,zz);if(!interior&&!regionUnlocked(blocked)&&t-gateMessageTime>2500){gateMessageTime=t;let g=REGION_DATA.find(a=>a.id===blocked);toast('Locked: '+g.name+' · '+reqText(g));}let goal=Math.atan2(-dx,dz),delta=Math.atan2(Math.sin(goal-heading),Math.cos(goal-heading));heading+=delta*Math.min(1,dt*13);gaitSpeed=dt>0?Math.min(1,Math.hypot(pos.x-fromX,pos.z-fromZ)/(dt*desiredSpeed)):0;if(walking)phase+=dt*(run?12.5:8.8)*gaitSpeed;force=true}else moveSpeed=0;
if((walking||combatWorld?.animated())&&hdRender.active?.()&&!audioPrefs().reduce){frameAvg=frameAvg*.94+dt*1000*.06;frameSamples++;if(artPrefs67?.adaptive===false&&adaptiveScale!==1){adaptiveScale=1;force=true}if(frameSamples>70&&t-lastScaleChange>3000){let next=window.irlArt67?.stepScale(adaptiveScale,frameAvg,t-lastScaleChange,artPrefs67)||adaptiveScale;if(next!==adaptiveScale){adaptiveScale=next;lastScaleChange=t;force=true}}}else{frameSamples=0;frameAvg=16.7}
if(prevWalk!==walking||walkBlend>0&&walkBlend<1)force=true;let dy=targetYaw-yaw,dz=targetZoom-zoom,dp=targetPitch-pitch,dcx=pos.x-camera.x,dcz=pos.z-camera.z;if(Math.abs(dy)>.0005||Math.abs(dz)>.001||Math.abs(dp)>.0005||Math.hypot(dcx,dcz)>.002){let f=1-Math.exp(-dt*12);yaw+=dy*f;zoom+=dz*f;pitch+=dp*f;camera.x+=dcx*f;camera.z+=dcz*f;force=true}
if(interior?.plan&&interiorProgress(interior.source)!==interior.progress){try{let old=interior,next=createInterior(old.source,old.floorIndex),p=window.irlInteriorPlan.safe(next.plan,pos.x-old.x,pos.z-old.z);positionInterior(next,p)}catch(e){console.warn('Interior progress refresh',e)}}if(!interior&&!allowed(pos.x,pos.z)){pos=safeWorldPosition(pos);camera={...pos};force=true}recordAtlasExploration();combatAccum61=Math.min(.10,combatAccum61+dt);while(combatAccum61>=1/30){combatWorld?.tick(1/30,t-combatAccum61*1000+1000/30);combatAccum61-=1/30}sceneTick=t;remotePlayers=window.irlLive?.tick({x:pos.x,z:pos.z,heading,walking,run,equip:window.irlVisualEquipment65?.()||S.equip,room:interiorLiveKey()},dt)||[];updateClimate(t);worldAudio.update(t);animateLife(t);let g=JSON.stringify(window.irlVisualEquipment65?.()||S.equip)+JSON.stringify(S.worldUnlocks)+JSON.stringify(S.discoveredQuests)+JSON.stringify(S.quests)+S.trackedQuest+S.followupQuest;if(g!==gearKey||S.name!==prevName){nextQuestScan=-1;gearKey=g;prevName=S.name;geometryDirty=true;force=true}if(force||visibleRemote().some(p=>p.walk||Math.hypot(p.x-p.px,p.z-p.pz)>.02)||t-lastMap>(audioPrefs().reduce&&!combatWorld?.animated()?500:importedPlayerFrameInterval())||t<celebrateUntil&&t-lastMap>45){lastMap=t;paint()}if(fullMap.open&&t-lastLiveMap>750){lastLiveMap=t;mapPaint()}if(walking&&t-lastSave>1500){lastSave=t;persistWorldPosition();}requestAnimationFrame(update)}
/* Art direction UI: local settings only; photo clock never affects gameplay. */
let photoPanel67=null;
function installGearIcons67(){const supported={weapon:'weapon',shield:'shield',cape:'cape',head:'headgear',neck:'neck',ring:'ring',tool:'tool',ammo:'ammo'},cache=new Map(),pending=new Set();let timer=0,root=document.body;
function make(i){let data,old=dest,ob=walkBlend,ot=sceneTick,os=seed,parts={};try{dest=[];walkBlend=0;sceneTick=0;appendHuman({x:0,z:0},0,0,false,false,{equip:{[i.s]:i.n}},null,true,parts);data=parts[supported[i.s]]}finally{dest=old;walkBlend=ob;sceneTick=ot;seed=os}if(!data?.length)return null;let canvas=document.createElement('canvas');canvas.width=canvas.height=96;let ctx=canvas.getContext('2d'),lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];for(let j=0;j<data.length;j+=6)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],data[j+k]);hi[k]=Math.max(hi[k],data[j+k])}let center=lo.map((v,k)=>(v+hi[k])/2),scale=76/Math.max(.06,Math.hypot(hi[0]-lo[0],hi[2]-lo[2]),hi[1]-lo[1]),angle=i.s==='weapon'?.32:i.s==='cape'?Math.PI:.65,co=Math.cos(angle),si=Math.sin(angle),p=j=>{let x=data[j]-center[0],y=data[j+1]-center[1],z=data[j+2]-center[2];return [48+(x*co-z*si)*scale,48-y*scale+(x*si+z*co)*scale*.18,x*si+z*co+y*.12]};let jobs=[];for(let j=0;j+17<data.length;j+=18){let a=[p(j),p(j+6),p(j+12)],ux=data[j+6]-data[j],uy=data[j+7]-data[j+1],uz=data[j+8]-data[j+2],vx=data[j+12]-data[j],vy=data[j+13]-data[j+1],vz=data[j+14]-data[j+2],nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx,len=Math.hypot(nx,ny,nz)||1,shade=.72+.35*Math.abs((nx*.45+ny*.75+nz*.49)/len);jobs.push({a,d:(a[0][2]+a[1][2]+a[2][2])/3,c:data.slice(j+3,j+6).map(v=>Math.round(clamp(v*shade,0,1)*255))})}jobs.sort((a,b)=>a.d-b.d);for(let j of jobs){ctx.fillStyle='rgb('+j.c.join(',')+')';ctx.beginPath();j.a.forEach((v,k)=>k?ctx.lineTo(v[0],v[1]):ctx.moveTo(v[0],v[1]));ctx.closePath();ctx.fill()}return canvas.toDataURL('image/png')}
function fill(node,url){if(!url||node.dataset.gear67Ready)return;let im=document.createElement('img');im.src=url;im.alt='';node.replaceChildren(im);node.dataset.gear67Ready='1'}
function flush(){timer=0;let nodes=[...root.querySelectorAll('[data-gear67]:not([data-gear67-ready])')].filter(n=>n.getClientRects().length),done=0;for(let node of nodes){let name=node.dataset.gear67;if(cache.has(name)){fill(node,cache.get(name));node.dataset.gear67Ready='1';continue}if(done>=2)continue;let i=item(name),url=null;try{if(i&&supported[i.s])url=make(i)}catch(e){console.warn('Gear icon fallback',e)}cache.set(name,url);if(cache.size>160)cache.delete(cache.keys().next().value);fill(node,url);node.dataset.gear67Ready='1';done++}if(nodes.some(n=>!n.dataset.gear67Ready))schedule()}
function schedule(){if(timer)return;timer=setTimeout(flush,90)}
window.irlGearIcon67=(i,legacy)=>{if(!i||!supported[i.s])return legacy;let url=cache.get(i.n);if(url)return '<span class="gear67-icon"><img alt="" src="'+url+'"></span>';if(cache.has(i.n))return legacy;schedule();return '<span class="gear67-icon" data-gear67="'+esc(i.n)+'">'+legacy+'</span>'};if(typeof MutationObserver!=='undefined')new MutationObserver(records=>{if(records.some(r=>[...r.addedNodes].some(n=>n.nodeType===1&&(n.matches?.('[data-gear67]')||n.querySelector?.('[data-gear67]')))))schedule()}).observe(root,{childList:true,subtree:true})
}

function capturePhoto67(source){try{let copy=document.createElement('canvas');copy.width=source.width;copy.height=source.height;copy.getContext('2d').drawImage(source,0,0);copy.toBlob(blob=>{if(!blob){toast('Screenshot unavailable in this renderer');return}let url=URL.createObjectURL(blob),a=document.createElement('a');a.href=url;a.download='Eldervale-'+new Date().toISOString().replace(/[:.]/g,'-')+'.png';document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(url),2000)},'image/png')}catch(e){toast('Screenshot unavailable')}}
function exitPhoto67(){if(!photo67)return;photo67.active=false;photoCapture67=false;world.classList.remove('art67-clean','art67-photo');photoPanel67?.remove();photoPanel67=null;force=true}
function installArtUI67(){if(!window.irlArt67)return;installGearIcons67();window.irlArtSettings67=root=>{if(!root)return;if(!window.irlSetGraphics67){root.textContent='HD settings are unavailable in the classic fallback.';return}let p=window.irlGetGraphics67();root.innerHTML='<label>Quality <select id="art67-quality"><option value="balanced">Balanced · mobile</option><option value="high">High · cinematic</option><option value="ultra">Ultra · maximum detail</option><option value="classic">Classic · compatibility</option></select></label><label>Vegetation density <input id="art67-density" type="range" min="35" max="100" value="'+Math.round(p.vegetation*100)+'"></label>'+[['shadows','Dynamic shadows'],['ao','Cinematic ambient occlusion'],['particles','Atmospheric particles'],['cloth','Cloth simulation'],['reflections','Environment reflections'],['adaptive','Adaptive resolution'],['cinematics','Gentle reward camera']].map(([k,n])=>'<label><input type="checkbox" data-art67="'+k+'" '+(p[k]?'checked':'')+'> '+n+'</label>').join('')+'<p class="tiny">Ultra uses screen-space contact shadows, not hardware ray tracing. Camera and graphics settings never change your real-life progression.</p>';let sel=root.querySelector('#art67-quality'),density=root.querySelector('#art67-density');sel.value=p.profile;let apply=()=>{let next={...p,profile:sel.value,vegetation:+density.value/100};root.querySelectorAll('[data-art67]').forEach(x=>next[x.dataset.art67]=x.checked);window.irlSetGraphics67(next)};root.onchange=apply};
const button=document.createElement('button');button.type='button';button.className='art67-photo-button';button.textContent='Photo (P)';button.title='Open photography mode';world.append(button);
function open(){if(photo67.active){exitPhoto67();return}if(combatWorld?.active()||combatWorld?.status()?.tactical||document.getElementById('modal')?.open||fullMap.open){toast('Photography is available outside encounters and menus.');return}clear();photo67=window.irlArt67.photo({...photo67,active:true});photoPanel67=document.createElement('section');photoPanel67.className='art67-photo-panel';photoPanel67.innerHTML='<div class="art67-photo-head"><b>Photography</b><button type="button" data-photo-exit>Close</button></div><p>Drag to orbit · scroll to zoom</p><label>Field of view <input type="range" data-photo="fov" min="32" max="82" value="'+photo67.fov+'"></label><label>Camera aim height <input type="range" data-photo="height" min=".2" max="2.4" step=".05" value="'+photo67.height+'"></label><label>Exposure <input type="range" data-photo="exposure" min=".7" max="1.35" step=".01" value="'+photo67.exposure+'"></label><label>Depth of field (HD) <input type="range" data-photo="focus" min="0" max="1" step=".05" value="'+photo67.focus+'"></label><label>Lighting <select data-photo="time"><option value="live">Live weather</option><option value="dawn">Dawn</option><option value="day">Day</option><option value="dusk">Dusk</option><option value="night">Night</option></select></label><label><input type="checkbox" data-photo="clean" '+(photo67.clean?'checked':'')+'> Hide world HUD</label><button type="button" data-photo-shot>Save PNG</button>';world.append(photoPanel67);photoPanel67.querySelector('[data-photo="time"]').value=photo67.time;world.classList.add('art67-photo');world.classList.toggle('art67-clean',photo67.clean);photoPanel67.addEventListener('input',e=>{let k=e.target.dataset.photo;if(!k)return;photo67=window.irlArt67.photo({...photo67,[k]:k==='clean'?e.target.checked:k==='time'?e.target.value:Number(e.target.value)});world.classList.toggle('art67-clean',photo67.clean);force=true});photoPanel67.querySelector('[data-photo-exit]').onclick=exitPhoto67;photoPanel67.querySelector('[data-photo-shot]').onclick=()=>{photoCapture67=true;force=true};force=true}
button.onclick=open;window.addEventListener('keydown',e=>{if(e.ctrlKey||e.metaKey||e.altKey||/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName))return;if(e.key.toLowerCase()==='p'&&!e.repeat){e.preventDefault();open()}else if(e.key==='Escape'&&photo67.active){e.preventDefault();exitPhoto67()}},true);window.addEventListener('irl-profile-change',exitPhoto67);
}
function clear(){keys.clear();drag=null;moveSpeed=0}window.irlClearMovement=clear;window.addEventListener('blur',clear);document.addEventListener('visibilitychange',()=>{visibility=!document.hidden;clear();force=true});
const accepted=new Set(['w','a','s','d','arrowup','arrowdown','arrowleft','arrowright','shift','q','e','pageup','pagedown']);window.addEventListener('keydown',e=>{let k=e.key.toLowerCase();if(fullMap.open||!accepted.has(k)||e.ctrlKey||e.metaKey||e.altKey||/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)||document.getElementById('modal')?.open)return;e.preventDefault();keys.add(k)},{passive:false});window.addEventListener('keyup',e=>{keys.delete(e.key.toLowerCase())});
dpad.querySelectorAll('button').forEach(b=>{let k=b.dataset.key;b.addEventListener('pointerdown',e=>{e.preventDefault();b.setPointerCapture(e.pointerId);keys.add(k)});for(let ev of ['pointerup','pointercancel','lostpointercapture'])b.addEventListener(ev,()=>keys.delete(k))});runbtn.onclick=()=>{runToggle=!runToggle;runbtn.classList.toggle('active',runToggle)};
const buttons=controls.querySelectorAll('button');buttons[0].onclick=()=>targetYaw-=Math.PI/5;buttons[1].onclick=()=>targetYaw+=Math.PI/5;buttons[2].onclick=()=>targetZoom=clamp(targetZoom+1.6,3.5,30);buttons[3].onclick=()=>targetZoom=clamp(targetZoom-1.6,3.5,30);buttons[4].onclick=()=>{if(interior)leaveRoom();pos={x:0,z:0};camera={...pos};keys.clear();persistWorldPosition();force=true};
canvas.addEventListener('pointerdown',e=>{drag={x:e.clientX,y:e.clientY,yaw:targetYaw,pitch:targetPitch};canvas.setPointerCapture(e.pointerId)});canvas.addEventListener('pointermove',e=>{if(drag){targetYaw=drag.yaw+(e.clientX-drag.x)*.007;targetPitch=clamp(drag.pitch-(e.clientY-drag.y)*.006,.18,1.36)}});for(let ev of ['pointerup','pointercancel','lostpointercapture'])canvas.addEventListener(ev,()=>drag=null);canvas.addEventListener('wheel',e=>{e.preventDefault();targetZoom=clamp(targetZoom+e.deltaY*.012,3.5,30)},{passive:false});
window.addEventListener('pagehide',()=>{persistWorldPosition();});



const homeBtn=document.createElement('button');homeBtn.className='home-manage-btn';homeBtn.hidden=true;homeBtn.textContent='H · Furnish / trophies';homeBtn.onclick=()=>showHome();world.append(homeBtn);const roomBtn=document.createElement('button');roomBtn.className='room-enter';roomBtn.hidden=true;world.append(roomBtn);const camTools=document.createElement('div');camTools.className='elevation-controls';camTools.innerHTML='<button title="Raise camera">▲</button><button title="Lower camera">▼</button><button title="Reset camera">◎</button>';world.append(camTools);let cb=camTools.querySelectorAll('button');cb[0].onclick=()=>{targetPitch=clamp(targetPitch+.18,.18,1.36);force=true};cb[1].onclick=()=>{targetPitch=clamp(targetPitch-.18,.18,1.36);force=true};cb[2].onclick=()=>{targetPitch=.77;targetZoom=12.8;force=true};
// Indoor affordances use existing dialog and quest systems, with no free XP.
const interiorPanel=document.createElement('div');interiorPanel.className='living-interior-panel';interiorPanel.hidden=true;
const indoorTitle=document.createElement('span'),indoorFloor=document.createElement('span'),indoorAction=document.createElement('button'),indoorCamera=document.createElement('button'),indoorMap=document.createElement('button');
indoorTitle.className='living-interior-title';indoorFloor.className='living-interior-floor';indoorAction.type=indoorCamera.type=indoorMap.type='button';indoorCamera.textContent='View';indoorMap.textContent='Floor plan';interiorPanel.append(indoorTitle,indoorFloor,indoorAction,indoorCamera,indoorMap);world.append(interiorPanel);
function indoorSpot(){let r=interior;return r?.plan?window.irlInteriorPlan.nearest(r.plan,pos.x-r.x,pos.z-r.z):null}
function interiorAction(){let s=indoorSpot(),r=interior;if(!s||!r?.plan)return;keys.clear();if(s.action==='floor'){changeInteriorFloor(s.target);return}if(s.action==='door'){let a=r.plan.doors[s.door];if(!a)return;if(a.open&&Math.abs(pos.x-r.x-a.x)<a.w/2+.20&&Math.abs(pos.z-r.z-a.z)<.31){toast('Step clear of the doorway.');return}a.open=!a.open;force=true;return}if(s.action==='tavern'&&r.id==='fox-fig'){showTavern();return}if(s.action==='quest'){let a=HUB_GROUPS.get(r.id)?.[0];if(a){showSite(a,true);return}}
 if(s.action==='trophies'&&r.type==='player-home'){showHome();return}
 if(s.action==='journal'){let completed=(HUB_GROUPS.get(r.id)||[]).map(siteQuest).filter(q=>q&&complete(q));let text=completed.length?'<p>Completed assignments:</p>'+completed.map(q=>'<p>✦ '+esc(q[0])+'</p>').join(''):'<p>The archive is ready for future accomplishments.</p>';showDialog('<h2>'+esc(s.label)+'</h2>'+text+'<p class="tiny">Your Adventure Log contains completed quests and any attached manuscripts.</p><button id="indoor-log">Open Adventure Log</button> <button onclick="closeDialog()">Close</button>');document.getElementById('indoor-log').onclick=()=>{closeDialog();switchGameTab('Log')};return}
 if(s.action==='secret'){let id='interior:'+r.id+':'+r.floorIndex;let discovered=recordMilestone(id,'discovery',r.name+' · Hidden detail',s.text);if(discovered){save();toast('Discovery recorded');}showDialog('<h2>Hidden detail</h2><p>'+esc(s.text)+'</p><button onclick="closeDialog()">Close</button>');return}
 let description=s.action==='sky'?'The brass instrument is pointed toward the sky. Outside, the current sky is '+weatherName(climate.code)+'.':s.action==='rest'?'A moment of quiet. Resting is cosmetic and grants no XP.':'A carefully made '+s.label.toLowerCase()+' belonging to '+r.name+'.';
 showDialog('<h2>'+esc(s.label)+'</h2><p>'+esc(description)+'</p><button onclick="closeDialog()">Close</button>');
}
function updateInteriorPanel(){let r=interior;interiorPanel.hidden=!r?.plan;if(!r?.plan)return;indoorTitle.textContent=r.name;indoorFloor.textContent='Floor '+(r.floorIndex+1)+' / '+r.plan.levels+' · '+r.plan.name;let s=indoorSpot();indoorAction.hidden=!s;if(s)indoorAction.textContent='X · '+(s.action==='door'?(r.plan.doors[s.door].open?'Close door':'Open door'):s.label)}
indoorAction.onclick=interiorAction;indoorCamera.onclick=()=>{let r=interior;if(!r?.plan)return;let wide=targetZoom<Math.max(r.w,r.d)*.66;targetZoom=wide?clamp(Math.max(r.w,r.d)*1.05,8,22):3.7;targetPitch=wide?1.18:.30;force=true};
indoorMap.onclick=()=>{let r=interior;if(!r?.plan)return;showDialog('<h2>'+esc(r.name)+' · Floor plans</h2><div id="living-floor-tabs" class="row">'+Array.from({length:r.plan.levels},(_,i)=>'<button data-floor="'+i+'">'+(i===r.floorIndex?'● ':'')+'Floor '+(i+1)+'</button>').join('')+'</div><p id="living-floor-name"></p><canvas id="living-floor-map" width="640" height="500" style="width:100%;max-width:640px;aspect-ratio:32/25;display:block;margin:auto"></canvas><p class="tiny">Gold squares: stairs. Green: keeper. White: you. Walk along a stair and press X to change floor.</p><button onclick="closeDialog()">Close</button>');let c=document.getElementById('living-floor-map');function drawFloor(f){let p=f===r.floorIndex?r.plan:window.irlInteriorPlan.plan(r.source,f,r.progress,interiorHome(r));document.getElementById('living-floor-name').textContent=p.name;let dim=Atlas.resize(c,1800000);if(!dim)return;let ctx=c.getContext('2d');ctx.save();ctx.scale(dim.d,dim.d);window.irlInteriorPlan.map(ctx,p,f===r.floorIndex?pos.x-r.x:999,f===r.floorIndex?pos.z-r.z:999,dim.w/dim.d,dim.h/dim.d,heading);ctx.restore()}document.querySelectorAll('#living-floor-tabs button').forEach(b=>b.onclick=()=>drawFloor(Number(b.dataset.floor)));drawFloor(r.floorIndex)};
window.addEventListener('keydown',e=>{if(e.key.toLowerCase()==='x'&&!e.repeat&&!e.ctrlKey&&!e.metaKey&&!e.altKey&&interior?.plan&&!fullMap.open&&!document.querySelector('dialog[open]')&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)){e.preventDefault();interiorAction()}});

let nearbyRoom=null,previousCam=null;
function roomNearby(){let best=null,dist=2.0;for(let r of rooms){if(!regionUnlocked(r.gate))continue;let d=Math.hypot(pos.x-r.x,pos.z-(r.z+r.door*(r.d/2+.30)));if(d<dist){dist=d;best=r}}return best}
function updateRoomButton(){updateInteriorPanel();if(interior&&!hdRender.active?.()){leaveRoom();return}nearbyRoom=interior||roomNearby();let isHome=nearbyRoom?.type==='player-home';homeBtn.hidden=interior?.type!=='player-home';roomBtn.hidden=!nearbyRoom||!hdRender.active?.()&&!isHome&&nearbyRoom?.id!=='fox-fig';if(!roomBtn.hidden){let name=interior?'B · Leave '+interior.name:isHome&&!homeState().claimed?'B · View cottage deed':isHome&&!hdRender.active?.()?'B · Manage cottage':nearbyRoom.id==='fox-fig'&&!hdRender.active?.()?'B · Visit Fox & Fig':'B · Enter '+nearbyRoom.name;if(roomBtn.textContent!==name)roomBtn.textContent=name}}
function interiorProgress(r){return (HUB_GROUPS.get(r.id)||[]).map(siteQuest).filter(q=>q&&complete(q)).length}
function interiorHome(r){if(r.type!=='player-home')return {};let a=homeState(),ts=homeTrophies(),out={trophies:ts.length,bedTier:a.equipped.bed||0,displays:HOME_MOUNTS.map(([id,,req])=>{let t=homeQuestCount()>=req?ts.find(t=>t.id===a.displays[id]):null;return t?{kind:t.kind,slot:t.item?.s,color:/^#[0-9a-f]{6}$/i.test(t.color)?t.color:'#c7b27b'}:null})};for(let [id,,opts] of HOME_FURNITURE)out[id]=opts[a.equipped[id]||0][3];return out}
function createInterior(r,f=0){let e=window.irlInteriorPlan,p=e.plan(r,f,interiorProgress(r),interiorHome(r)),ok=e.validate(p);if(!ok.spawn||!ok.npc||ok.unreachable.length)throw Error('Interior floor unreachable');return {...r,source:r,plan:p,w:p.w,d:p.d,x:clamp(r.x,-WORLD_PLAY_EDGE+p.w/2+.2,WORLD_PLAY_EDGE-p.w/2-.2),z:clamp(r.z,-WORLD_PLAY_EDGE+p.d/2+.2,WORLD_PLAY_EDGE-p.d/2-.2),floorIndex:f,floor:60+f*3.1,progress:interiorProgress(r),obstacles:p.blocks.map(b=>({u:b.x,v:b.z,a:b.w/2,b:b.d/2}))}}
function positionInterior(r,point=r.plan?.spawn){interior=r;let q=point||{x:0,z:r.d*.23};pos={x:r.x+q.x,z:r.z+q.z};camera={...pos};keys.clear();moveSpeed=0;walking=false;lastFoot=-1;nextQuestScan=-1;geometryDirty=true;force=true;updateRoomButton()}
function changeInteriorFloor(f){let r=interior;if(!r?.plan||!Number.isInteger(f)||Math.abs(f-r.floorIndex)!==1||f<0||f>=r.plan.levels)return;try{let next=createInterior(r.source,f),s=f>r.floorIndex?next.plan.down:next.plan.stair,arrival=s?{x:s.x,z:f>r.floorIndex?s.top-.48:s.bottom+.10}:next.plan.spawn;arrival=window.irlInteriorPlan.safe(next.plan,arrival.x,arrival.z);positionInterior(next,arrival);toast(next.plan.name)}catch(e){console.warn(e);toast('This floor is unavailable.')}}
function enterRoom(){if(combatWorld?.active()){toast('Retreat from combat first.');return}if(interior){leaveRoom();return}let r=roomNearby();if(!r)return;if(r.type==='player-home'&&(!homeState().claimed||!hdRender.active?.())){showHome();return}if(r.id==='fox-fig'&&!hdRender.active?.()){showTavern();return}if(!hdRender.active?.())return;entryReturn={...pos};previousCam={zoom:targetZoom,pitch:targetPitch};
 if(window.irlInteriorReady?.()&&window.irlInteriorPlan){try{let next=createInterior(r);zoom=targetZoom=clamp(Math.max(next.w,next.d)*.83,6.2,15);pitch=targetPitch=1.04;positionInterior(next);return}catch(e){console.warn('Using legacy room',e)}}
 roomMesh(r);interior=r;let points=[[0,r.d*.23],[0,0],[r.w*.19,r.d*.22],[-r.w*.19,r.d*.22]],p=points.find(([x,z])=>indoorAllowed(r,r.x+x,r.z+z));if(!p){interior=null;entryReturn=null;return}zoom=targetZoom=Math.max(4.8,Math.min(7.5,Math.max(r.w,r.d)*1.25));pitch=targetPitch=1.08;positionInterior(r,{x:p[0],z:p[1]})
}
function leaveRoom(){if(!interior)return;interior=null;pos=entryReturn||{x:0,z:0};entryReturn=null;camera={...pos};zoom=targetZoom=previousCam?.zoom||12.8;pitch=targetPitch=previousCam?.pitch||.77;nextQuestScan=-1;keys.clear();geometryDirty=true;force=true;updateRoomButton()}
window.irlHomeRefresh=()=>{if(interior?.type==='player-home'){if(interior.plan){let old=interior,next=createInterior(old.source,old.floorIndex),p=window.irlInteriorPlan.safe(next.plan,pos.x-old.x,pos.z-old.z);positionInterior(next,p)}else{roomMesh(interior);if(!indoorAllowed(interior,pos.x,pos.z)){pos={x:interior.x,z:interior.z};camera={...pos}}}}geometryDirty=true;force=true};window.addEventListener('keydown',e=>{if(e.key.toLowerCase()==='h'&&!e.repeat&&!e.ctrlKey&&!e.metaKey&&!e.altKey&&!document.querySelector('dialog[open]')&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)&&interior?.type==='player-home'){e.preventDefault();showHome()}});roomBtn.onclick=enterRoom;window.addEventListener('keydown',e=>{if(e.key.toLowerCase()==='b'&&!e.repeat&&!fullMap.open&&!document.getElementById('modal')?.open&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)){e.preventDefault();enterRoom()}});

const bossPin=document.createElement('button');bossPin.className='boss-world-pin';bossPin.textContent='✦';bossPin.title='Alderstone Hollow';bossPin.onclick=()=>openBoss();world.append(bossPin);
const bossEnter=document.createElement('button');bossEnter.className='boss-nearby';bossEnter.textContent='F · Enter Alderstone Hollow';bossEnter.onclick=()=>openBoss();world.append(bossEnter);
function bossNear(){return combatWorld?!!combatWorld.nearestBoss():!interior&&Math.hypot(pos.x-BOSS_SITE.x,pos.z-BOSS_SITE.z)<3.2}
function updateBossPin(){if(combatWorld){bossPin.hidden=true;let s=combatWorld.nearestBoss();bossEnter.hidden=!s||combatWorld.active();if(s)bossEnter.textContent='F · '+(window.irlBossGate66?.(s.gate).allowed?'Challenge ':'Inspect sealed lair · ')+s.def.name;return}if(interior){bossPin.hidden=true;bossEnter.hidden=true;return}let d=Math.hypot(pos.x-BOSS_SITE.x,pos.z-BOSS_SITE.z),p=d<16&&projectPoint(BOSS_SITE.x,terrain(BOSS_SITE.x,BOSS_SITE.z)+2.5,BOSS_SITE.z);bossPin.hidden=!p;if(p)pinAt(bossPin,p);bossEnter.hidden=!bossNear()}
function openBoss(){if(combatWorld){let s=combatWorld.nearestBoss();if(s)combatWorld.bossMenu(s);return}if(!bossNear()){toast('Walk to Alderstone Hollow first.');return}keys.clear();if(S.bossVictories?.alderstone){showDialog('<div class="boss-dialog"><div class="boss-kicker">ALDERSTONE HOLLOW</div><h2>Guardian defeated</h2><p>The hollow is quiet. Your reward has already been claimed.</p><button class="btn" onclick="closeDialog()">Leave cave</button></div>');return}if(!window.irlBossGate66?.('alderwick').allowed){let x=window.irlBossGate66('alderwick');showDialog('<h2>Sealed lair</h2><p>'+esc(x.missing.length?x.missing.join(' · '):x.revelation)+'</p><button class="btn" id="legacy-lore66">Open Chronicles</button><button class="btn" onclick="closeDialog()">Leave</button>');el('legacy-lore66').onclick=()=>window.irlLoreUI?.open('campaign');return}if(!bossReady()){showDialog('<div class="boss-dialog"><div class="boss-kicker">BOSS ENCOUNTER · ALDERWICK</div><h2>Alderstone Guardian</h2><p>Something ancient guards the cavern. Train in real life to prepare.</p><div class="boss-req">'+[['Attack',8],['Strength',8],['Defence',8],['Hitpoints',5]].map(([k,l])=>'<div class="row"><span>'+k+'</span><b class="'+(level(k)>=l?'met':'')+'">'+level(k)+' / '+l+'</b></div>').join('')+'<div class="row"><span>Quest points</span><b>'+S.qp+' / 2</b></div></div><button class="btn" onclick="closeDialog()">Leave cave</button></div>');return}bossFight(bossNew())}

function battleArt(){return '<svg class="guardian-stage" viewBox="0 0 480 210" role="img" aria-label="Ancient stone guardian facing the adventurer in a crystal cavern"><defs><linearGradient id="caveBg" x2="0" y2="1"><stop stop-color="#122329"/><stop offset="1" stop-color="#324847"/></linearGradient><radialGradient id="coreGlow"><stop stop-color="#defff5"/><stop offset=".5" stop-color="#6bd5c5"/><stop offset="1" stop-color="#6bd5c5" stop-opacity="0"/></radialGradient><linearGradient id="stoneArmor" x2="1" y2="1"><stop stop-color="#a1afa4"/><stop offset=".5" stop-color="#667d75"/><stop offset="1" stop-color="#384e4d"/></linearGradient></defs><rect width="480" height="210" fill="url(#caveBg)"/><path d="M0 0H480V80L429 49 398 89 355 24 318 58 266 17 227 52 174 19 122 73 83 30 38 90 0 52Z" fill="#192d31"/><path d="M0 178L94 156 168 175 269 153 353 172 480 149V210H0Z" fill="#50615a"/><ellipse cx="317" cy="174" rx="87" ry="12" fill="#142b30" opacity=".8"/><ellipse cx="116" cy="174" rx="43" ry="7" fill="#152a2b" opacity=".8"/><g fill="#78a7a5" stroke="#abd4c7"><path d="M24 176L37 114 54 176Z"/><path d="M49 176L63 138 75 176Z"/><path d="M432 164L442 100 458 164Z"/><path d="M415 166L420 130 437 166Z"/></g><g class="fight-player" stroke="#2b3433" stroke-width="2"><path d="M91 125L106 123 119 171 106 174 99 147 91 173 79 171Z" fill="#77786c"/><path d="M88 87L122 86 135 126 86 130 75 108Z" fill="#628b84"/><path d="M92 75L92 64 109 58 123 68 123 86 105 93Z" fill="#bc977a"/><path d="M89 73L89 58 105 53 123 60 128 72 109 67Z" fill="#8f9e94"/><path d="M124 92L137 102 153 88 159 95 137 117 122 108Z" fill="#9daba2"/><path d="M150 91L192 46 198 47 161 97Z" fill="#d0dfd6"/><path d="M143 87L166 107" stroke="#d3b87a" stroke-width="5"/><path d="M76 104L91 110 88 140 76 147 61 131 60 114Z" fill="#a38e62"/><path d="M76 111L82 130 76 140 68 130Z" fill="#789c8c"/></g><g class="fight-guardian" stroke="#233d3c" stroke-width="2.5" stroke-linejoin="round"><path d="M278 135L312 131 306 175 271 179 267 165Z" fill="url(#stoneArmor)"/><path d="M328 133L355 135 367 169 360 179 328 177 319 159Z" fill="url(#stoneArmor)"/><path d="M272 73L299 55 338 57 365 79 353 124 330 145 295 143 270 119Z" fill="url(#stoneArmor)"/><path d="M298 31L315 21 339 33 347 55 333 70 305 66 290 51Z" fill="url(#stoneArmor)"/><path d="M302 43L314 46 312 51 300 48ZM328 46L339 43 340 48 329 51Z" fill="#9cf9e3" stroke="none"/><g class="guardian-arm"><path d="M272 72L252 65 230 83 237 112 255 120 274 99Z" fill="url(#stoneArmor)"/><path d="M239 111L216 128 214 152 240 163 258 145 255 121Z" fill="url(#stoneArmor)"/><path d="M217 146L231 136 249 147 241 166 221 165Z" fill="#768f83"/></g><path d="M361 72L385 69 405 91 394 116 375 117 357 101Z" fill="url(#stoneArmor)"/><path d="M383 114L404 113 416 143 401 161 379 152 371 132Z" fill="url(#stoneArmor)"/><circle class="guardian-core-glow" cx="320" cy="103" r="36" fill="url(#coreGlow)" stroke="none"/><path d="M320 84L338 103 320 125 302 103Z" fill="#8ce5cc" stroke="#bcebdd"/><path d="M320 88L327 103 320 118 313 103Z" fill="#e1fff3" stroke="none"/><path d="M282 85L296 93 284 110M345 74L339 86M296 132L308 123M346 117L336 128" fill="none" stroke="#b0c1a8"/><path d="M267 75L249 73 235 85 245 92 266 87M344 62L356 71 348 80" fill="#84946e" stroke="none"/></g><g class="fight-slash"><path d="M167 129Q230 26 298 69Q245 62 187 140Z" fill="#d4fff0" opacity=".9"/></g><ellipse class="fight-shock" cx="260" cy="176" rx="76" ry="13" fill="none" stroke="#84d6c6" stroke-width="4"/><text class="battle-damage" x="318" y="24" text-anchor="middle" fill="#ffdeb1" font-size="21" font-family="Georgia"></text></svg>'}
function animateBattle(b,move){let next=bossStep(b,move);if(next===b)return;let stage=document.querySelector('.guardian-stage');window.irlGuardianMotion?.(move,bossIntent(b),b.boss-next.boss);document.querySelectorAll('[data-move]').forEach(x=>x.disabled=true);if(stage&&!audioPrefs().reduce){stage.classList.add('move-'+move,bossIntent(b)==='Crushing slam'?'slam':'swipe');let d=stage.querySelector('.battle-damage');d.textContent=next.boss<b.boss?'−'+(b.boss-next.boss):'GUARD';setTimeout(()=>{if(document.getElementById('modal')?.open&&document.querySelector('.guardian-stage')===stage)bossFight(next)},650)}else bossFight(next)}

function bossFight(b){if(!window.irlBossGate66?.('alderwick').allowed){closeDialog();return}let intent=bossIntent(b),result=b.result;showDialog('<div class="boss-dialog"><div class="boss-kicker">ALDERSTONE HOLLOW · GUARDIAN I</div><div class="boss-emblem">'+battleArt()+'</div><h2>Alderstone Guardian</h2><div class="boss-health"><div class="row"><span>Guardian</span><b>'+b.boss+' / 88</b></div><div class="boss-bar"><i style="width:'+b.boss/88*100+'%"></i></div><div class="row"><span>Your health</span><b>'+b.hp+' / '+b.max+'</b></div><div class="boss-bar player"><i style="width:'+b.hp/b.max*100+'%"></i></div></div><div class="boss-intent '+(intent==='Crushing slam'?'danger':'')+'">'+(result==='victory'?'VICTORY':result==='defeat'?'DEFEATED':'Next attack: '+intent)+'</div><p class="sub">'+esc(b.note)+'</p>'+(result==='victory'?'<p class="gold">First victory: Alderstone aegis · 180 gp. No combat XP.</p><button id="boss-claim" class="btn">Claim reward</button>':result==='defeat'?'<button id="boss-retry" class="btn">Retry encounter</button><button class="btn" onclick="closeDialog()">Leave</button>':'<div class="boss-actions"><button class="btn" data-move="strike">Strike</button><button class="btn" data-move="guard">Guard</button><button class="btn" data-move="surge" '+(b.charge<3?'disabled':'')+'>Surge '+b.charge+'/3</button></div><p class="tiny">Guard against the slam. Attack the exposed core. Surge costs three charges.</p><button class="btn" onclick="closeDialog()">Retreat</button>')+'</div>');window.irlGuardianMount?.(document.querySelector('.boss-emblem'),b);document.querySelectorAll('[data-move]').forEach(x=>x.onclick=()=>animateBattle(b,x.dataset.move));if(el('boss-retry'))el('boss-retry').onclick=()=>bossFight(bossNew());if(el('boss-claim'))el('boss-claim').onclick=()=>{closeDialog();if(claimBoss())toast('Guardian defeated. Your aegis is in the bank.')} }

const fullMap=document.createElement('dialog');fullMap.className='map-dialog';fullMap.setAttribute('aria-label','World map');fullMap.innerHTML='<div class="map-top"><h2>World map</h2><button class="btn" id="map-close">Close · M</button></div><canvas class="map-view" width="800" height="800" aria-label="World map showing terrain, buildings, roads and your location"></canvas><div class="map-tools"><span class="map-marker">◆ Your location</span><span>Drag to pan · scroll to zoom</span><div><button class="btn" id="map-minus">−</button> <button class="btn" id="map-plus">+</button> <button class="btn" id="map-center">Center</button></div></div>';document.body.append(fullMap);
const mapView=fullMap.querySelector('canvas'),fm=mapView.getContext('2d');let mz=1,mx=0,my=0,mdrag=null,mapDpr=1,mapLabels=[],mapClusterHits=[],mapRegionHits=[];function mapScale(){return Math.min(mapView.width,mapView.height)/512*mz}function markerFactor(){return mapDpr/mapScale()}function saveAtlas(){try{localStorage.setItem('eldervale-atlas-v55',JSON.stringify(atlasPrefs))}catch{}}function fitAtlasCanvas(){let old=Math.min(mapView.width,mapView.height),dim=Atlas.resize(mapView);if(!dim)return false;mapDpr=dim.d;let f=Math.min(dim.w,dim.h)/old;mx*=f;my*=f;return true}function mapCenterAt(x,z){let p=mpos(x,z);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale()}
const landmarks=[...ALDERWICK_DISCOVERIES.filter(a=>a.placed&&a.kind==='fountain').map(a=>[a.name,a.x,a.z]),...frontierLandmarks.map(a=>[a.name,a.x,a.z]),...FRONTIER.map(z=>[z.name,z.x,z.z]),...[["Brickwright Workshop",-11.5,10.5],["Greywatch Keep",-11,-27],["Copperleaf Market",0,-13],["Alderwick",0,-2],["Barleyfield",7,8],["Silverbrook Crossing",15,-1.5],["Eastmere",26,5],["Briarwood",-25,12],["Frostpine Reach",0,-29],["Mossfen",0,25],["Rookgate",-22,10],["Windwhistle Fields",-15,21],["Starfall Rise",7,-22]].map(([n,x,z])=>[n,x*worldScale,z*worldScale])];

const mapGuide=document.createElement('p');mapGuide.className='map-quest-guide';mapGuide.textContent='Select a marker to inspect it. Discover quests in the world with F.';fullMap.querySelector('.map-tools').after(mapGuide);

const mapObjectiveBar=document.createElement('div');mapObjectiveBar.className='map-objective-bar';mapObjectiveBar.innerHTML='<div><b id="map-objective-title"></b><span id="map-objective-step"></span><small>Gold: navigable route. Dashed cyan: quest bearing.</small></div><button class="btn" id="map-objective-center">Center objective</button>';mapGuide.before(mapObjectiveBar);
function updateMapObjective(){let t=trackedTarget();mapObjectiveBar.hidden=!t;if(!t)return;mapObjectiveBar.querySelector('#map-objective-title').textContent=t.follow?'Next quest · '+t.s.name:'Tracked · '+t.q[0];mapObjectiveBar.querySelector('#map-objective-step').textContent=t.follow?'Press F at the quest keeper.':(t.q[3][S.quests[t.q[0]]||0]?.[0]||'');}
mapObjectiveBar.querySelector('#map-objective-center').onclick=()=>{let t=trackedTarget();if(!t)return;fitMapRegion(gateFor(t.s.x,t.s.z));let p=mpos(t.s.x,t.s.z);mz=Math.max(mz,1.55);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();mapPaint()};

const filters={known:true,unknown:true,done:false,merchants:true,landmarks:true,locked:true,bosses:true,players:true,...Object.fromEntries(Object.entries(atlasPrefs.filters||{}).filter(([k,v])=>['known','unknown','done','merchants','landmarks','locked','bosses','players'].includes(k)&&typeof v==='boolean'))};
const mapFilters=document.createElement('div');mapFilters.className='map-filters';mapFilters.innerHTML='<span class="map-filter-title">MAP LAYERS</span>'+[['known','! Discovered'],['unknown','? Nearby undiscovered'],['done','✓ Completed'],['merchants','¤ Merchants'],['landmarks','◆ Locations'],['locked','▧ Locked regions'],['bosses','✦ Combat sites'],['players','● Players']].map(([k,t])=>'<label class="map-chip"><input type="checkbox" data-map-layer="'+k+'" '+(filters[k]?'checked':'')+'><span>'+t+'</span></label>').join('');fullMap.querySelector('.map-top').after(mapFilters);mapFilters.querySelectorAll('input').forEach(b=>b.onchange=()=>{filters[b.dataset.mapLayer]=b.checked;atlasPrefs.filters={...filters};saveAtlas();mapPaint()});
function lockedOverlay(){fm.save();fm.fillStyle='#202e3655';for(let r of REGION_DATA){if(regionUnlocked(r.id))continue;regionGeometry(r.id);fm.fill(regionPaths.get(r.id))}fm.restore()}
function filteredSite(s){let q=siteQuest(s);if(!q)return false;if(questKnown(q)&&complete(q))return filters.done;if(questKnown(q))return filters.known&&mapSiteVisible(s);return filters.unknown&&mapSiteVisible(s)}
function mapLayerSites(){return QUEST_SITES.filter(s=>inMapRegion(s.x,s.z)&&filteredSite(s)).sort((a,b)=>Number(b.q===trackedTarget()?.q[0])-Number(a.q===trackedTarget()?.q[0])||Number(complete(siteQuest(a))&&questKnown(siteQuest(a)))-Number(complete(siteQuest(b))&&questKnown(siteQuest(b))))}
function mapText(n,x,z,priority=1){let p=mpos(x,z),f=markerFactor(),screen=Atlas.toScreen({x:p[0]-256,z:p[1]-256},{w:mapView.width,h:mapView.height,mx,my,s:mapScale()});let font=priority>1?13:11;fm.font='600 '+font*f+'px Georgia';let width=fm.measureText(n).width*mapScale()+8*mapDpr,ht=(font+5)*mapDpr,rect={x:screen.x-width/2,y:screen.z-ht-5*mapDpr,w:width,h:ht};if(rect.x<3||rect.y<3||rect.x+width>mapView.width-3||rect.y+ht>mapView.height-3||mapLabels.some(a=>rect.x<a.x+a.w&&rect.x+rect.w>a.x&&rect.y<a.y+a.h&&rect.y+rect.h>a.y))return;mapLabels.push(rect);fm.textAlign='center';fm.strokeStyle='#ebdfb5';fm.lineWidth=2.8*f;fm.lineJoin='round';fm.strokeText(n,p[0]-256,p[1]-256-7*f);fm.fillStyle=regionUnlocked(gateFor(x,z))?'#343e2d':'#4c4a43';fm.fillText(n,p[0]-256,p[1]-256-7*f)}
function bossGlyph(ctx,x,z,locked=false){ctx.save();ctx.translate(x,z);if(locked){ctx.fillStyle='#a39677';ctx.strokeStyle='#e3cf9d';ctx.lineWidth=1.2;ctx.beginPath();ctx.arc(0,-2,3.8,Math.PI,0);ctx.stroke();ctx.fillRect(-5,-1,10,7);ctx.fillStyle='#594c39';ctx.fillRect(-.8,1,1.6,3);ctx.restore();return}ctx.fillStyle='#7faea6';ctx.strokeStyle='#dfd1a5';ctx.lineWidth=1.1;ctx.beginPath();for(let i=0;i<8;i++){let a=i*Math.PI/4-Math.PI/2,r=i%2?3:8;ctx.lineTo(Math.cos(a)*r,Math.sin(a)*r)}ctx.closePath();ctx.fill();ctx.stroke();ctx.restore()}

let atlasOpened=false,mapRegion='all',regionBounds=new Map(),regionPaths=new Map(),mapSelection=null,mapTrackName=null;const mapTrackButton=document.createElement('button');mapTrackButton.className='btn';mapTrackButton.textContent='Track selected quest';mapTrackButton.hidden=true;mapGuide.after(mapTrackButton);function clearMapQuestSelection(){mapTrackName=null;mapTrackButton.hidden=true}mapTrackButton.onclick=()=>{if(mapTrackName&&setQuestTracking(mapTrackName)){mapGuide.textContent='Tracking: '+mapTrackName;clearMapQuestSelection();if(tab==='Quests')renderQuests();mapPaint()}};
function regionGeometry(id){if(regionBounds.has(id))return regionBounds.get(id);let minX=WORLD_EDGE,minZ=WORLD_EDGE,maxX=-WORLD_EDGE,maxZ=-WORLD_EDGE,path=new Path2D();const step=.5;for(let z=-WORLD_EDGE;z<WORLD_EDGE;z+=step){let begin=null;for(let x=-WORLD_EDGE;x<=WORLD_EDGE;x+=step){let inside=x<WORLD_EDGE&&gateFor(x+step/2,z+step/2)===id;if(inside&&begin===null)begin=x;if(!inside&&begin!==null){minX=Math.min(minX,begin);maxX=Math.max(maxX,x);minZ=Math.min(minZ,z);maxZ=Math.max(maxZ,z+step);let p=mpos(begin,z);path.rect(p[0]-256,p[1]-256,(x-begin)*scale+.015,step*scale+.015);begin=null}}}let b={minX,minZ,maxX,maxZ};regionBounds.set(id,b);regionPaths.set(id,path);return b}
function inMapRegion(x,z){return mapRegion==='all'||gateFor(x,z)===mapRegion}
function fitMapRegion(id){if(id!=='all'&&!REGION_DATA.some(r=>r.id===id))id='all';fitAtlasCanvas();mapRegion=id;mapSelection=null;clearMapQuestSelection();mz=1;mx=my=0;if(id!=='all'){let b=regionGeometry(id),p=mpos((b.minX+b.maxX)/2,(b.minZ+b.maxZ)/2),span=Math.max(b.maxX-b.minX,b.maxZ-b.minZ);mz=clamp(2*WORLD_EDGE/Math.max(1,span)*.87,1,16);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale()}regionSelect.value=id;mapGuide.textContent=id==='all'?'Select a marker to inspect it. Discover quests in the world with F.':REGION_DATA.find(r=>r.id===id).name+' · '+(regionUnlocked(id)?'Unlocked':reqText(REGION_DATA.find(r=>r.id===id)));mapPaint()}
function zoomMap(next,x=mapView.width/2,y=mapView.height/2){let z=clamp(next,.8,16),f=z/mz;mx=x-mapView.width/2-(x-mapView.width/2-mx)*f;my=y-mapView.height/2-(y-mapView.height/2-my)*f;mz=z;mapPaint()}
function mapRegionInfo(){let r=REGION_DATA.find(r=>r.id===mapRegion),list=QUEST_SITES.filter(s=>gateFor(s.x,s.z)===mapRegion),known=list.filter(s=>questKnown(siteQuest(s))),done=known.filter(s=>complete(siteQuest(s)));regionInfo.textContent=r?r.name+' · '+(regionUnlocked(r.id)?'Unlocked':'Locked')+' · '+(regionTileCounts.get(r.id)||0).toLocaleString('en-US')+' map tiles · '+done.length+'/'+known.length+' discovered quests complete · '+window.irlCombat59.secure(S,r.id).done+'/4 security objectives'+(!regionUnlocked(r.id)?' · '+reqText(r):''):'All '+REGION_DATA.length+' regions · '+REGION_DATA.filter(r=>regionUnlocked(r.id)).length+' unlocked';}
const regionControls=document.createElement('div');regionControls.className='map-region-controls';regionControls.innerHTML='<label for="region-select">MAP REGION</label><select id="region-select"><option value="all">Entire world</option>'+REGION_DATA.map(r=>'<option value="'+r.id+'">'+esc(r.name)+'</option>').join('')+'</select><div class="row"><button class="btn" id="region-current">Find me</button><button class="btn" id="region-fit">Fit view</button></div><p id="map-region-info"></p><div class="row"><button class="btn" id="map-waypoint" disabled>Set waypoint</button><button class="btn" id="map-clear-waypoint" hidden>Clear</button></div>';fullMap.querySelector('.map-top').after(regionControls);const regionSelect=regionControls.querySelector('select'),regionInfo=regionControls.querySelector('#map-region-info');regionSelect.onchange=()=>fitMapRegion(regionSelect.value);regionControls.querySelector('#region-current').onclick=()=>{
 let here=mapPosition();fitMapRegion(gateFor(here.x,here.z));const p=mpos(here.x,here.z);
 mz=Math.max(mz,2.4);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();
 mapGuide.textContent='Your position · '+regionInfo.textContent.split(' · ')[0];mapPaint()
};regionControls.querySelector('#region-fit').onclick=()=>fitMapRegion(mapRegion);regionControls.querySelector('#map-waypoint').onclick=()=>{if(!mapSelection||!regionUnlocked(gateFor(mapSelection.x,mapSelection.z))||Math.max(Math.abs(mapSelection.x),Math.abs(mapSelection.z))>=WORLD_PLAY_EDGE)return;let target=selectWalkable(mapSelection);if(!target)return;let route=routeEngine.find(mapPosition(),target,REGION_DATA.map(r=>+regionUnlocked(r.id)).join(''));if(route.status!=='ok'){mapGuide.textContent='No walkable route to this destination.';return}S.waypoint={...route.target,layout:WORLD_LAYOUT};mapSelection=null;save();routeUpdate(true);mapGuide.textContent='Waypoint placed. Follow the gold route.';mapPaint();updateWaypointHUD();force=true};regionControls.querySelector('#map-clear-waypoint').onclick=()=>{S.waypoint=null;save();mapPaint();updateWaypointHUD();force=true};
window.irlOpenRegion=id=>{if(document.getElementById('modal')?.open)return;keys.clear();if(!fullMap.open)fullMap.showModal();fitMapRegion(id)};


function currentWaypoint(){let p=S.waypoint;if(!p||!Number.isFinite(p.x)||!Number.isFinite(p.z))return null;let f=p.layout===WORLD_LAYOUT?1:WORLD_EXPANSION,x=p.x*f,z=p.z*f;return Math.abs(x)<WORLD_PLAY_EDGE&&Math.abs(z)<WORLD_PLAY_EDGE?{x,z}:null}
function waypointGlyph(ctx,x,z,f=1){ctx.save();ctx.translate(x,z);ctx.scale(f,f);ctx.fillStyle='#e7bb78';ctx.strokeStyle='#392d23';ctx.lineWidth=1.3;ctx.beginPath();ctx.moveTo(-2,8);ctx.lineTo(-2,-9);ctx.lineTo(9,-5);ctx.lineTo(-2,0);ctx.closePath();ctx.fill();ctx.stroke();ctx.restore()}
function drawMapWaypoint(ctx,f){let p=currentWaypoint();if(p&&inMapRegion(p.x,p.z)){let a=mpos(p.x,p.z);waypointGlyph(ctx,a[0]-256,a[1]-256,f)}if(mapSelection&&inMapRegion(mapSelection.x,mapSelection.z)){let a=mpos(mapSelection.x,mapSelection.z);ctx.save();ctx.strokeStyle='#f0d7a1';ctx.lineWidth=1.5*f;ctx.beginPath();ctx.arc(a[0]-256,a[1]-256,6*f,0,Math.PI*2);ctx.stroke();ctx.restore()}let button=regionControls.querySelector('#map-waypoint');button.disabled=!mapSelection||!regionUnlocked(gateFor(mapSelection.x,mapSelection.z))||Math.max(Math.abs(mapSelection.x),Math.abs(mapSelection.z))>=WORLD_PLAY_EDGE;regionControls.querySelector('#map-clear-waypoint').hidden=!p}
function updateWaypointHUD(){let p=interior?null:routeTarget();waypointHUD.hidden=!p;if(!p)return;let r=routeUpdate(),next=r.points.slice(1).find(a=>Math.hypot(a.x-pos.x,a.z-pos.z)>.15)||p,d=Math.hypot(p.x-pos.x,p.z-pos.z),dx=next.x-pos.x,dz=next.z-pos.z,angle=Math.atan2(dx,-dz)*180/Math.PI,dirs=['N','NE','E','SE','S','SW','W','NW'];let txt=d<1.6?'Waypoint reached':r.status==='ok'?'Route · '+Math.ceil(r.distance)+' tiles · '+dirs[Math.round((angle+360)/45)%8]:'No walkable route';if(waypointHUD.querySelector('span').textContent!==txt)waypointHUD.querySelector('span').textContent=txt;waypointHUD.querySelector('i').style.visibility=r.status==='ok'?'visible':'hidden';waypointHUD.querySelector('i').style.transform='rotate('+(Math.atan2(dx,-dz)+yaw-Math.PI/2)+'rad)'}
const waypointHUD=document.createElement('div');waypointHUD.className='waypoint-hud';waypointHUD.hidden=true;waypointHUD.innerHTML='<i>➤</i><span></span><button type="button" aria-label="Clear waypoint" title="Clear waypoint">×</button>';world.append(waypointHUD);waypointHUD.querySelector('button').onclick=()=>{if(S.waypoint)S.waypoint=null;else{atlasPrefs.questRoute=false;aq('atlas-quest-route').checked=false;saveAtlas()}save();routeUpdate(true);updateWaypointHUD();force=true};

function homeMapGlyph(ctx,x,z,f=1){ctx.save();ctx.translate(x,z);ctx.scale(f,f);ctx.fillStyle=homeState().claimed?'#e7d19a':'#ada68c';ctx.strokeStyle='#253839';ctx.lineWidth=1.2;ctx.beginPath();ctx.moveTo(-6,-1);ctx.lineTo(0,-7);ctx.lineTo(6,-1);ctx.lineTo(4,-1);ctx.lineTo(4,5);ctx.lineTo(-4,5);ctx.lineTo(-4,-1);ctx.closePath();ctx.fill();ctx.stroke();ctx.fillStyle='#594634';ctx.fillRect(-1.3,1,2.6,4);ctx.restore()}
function mapPaint(){if(!fullMap.open||!fitAtlasCanvas())return;let bound=256*mapScale();mx=clamp(mx,-bound,bound);my=clamp(my,-bound,bound);updateMapObjective();mapRegionInfo();mapLabels=[];mapClusterHits=[];mapRegionHits=[];let W=mapView.width,H=mapView.height,sc=mapScale();fm.fillStyle='#19282b';fm.fillRect(0,0,W,H);fm.save();fm.translate(W/2+mx,H/2+my);fm.scale(sc,sc);fm.save();if(mapRegion!=='all'){fm.fillStyle='#19282b';fm.fillRect(-256,-256,512,512);regionGeometry(mapRegion);fm.clip(regionPaths.get(mapRegion))}atlas.draw(fm,{w:W,h:H,mx,my,s:sc},mz);if(filters.locked)lockedOverlay();drawAtlasExploration(fm);routeUpdate();routeLine(fm,atlasRoute.points,markerFactor());fm.restore();let markerScale=markerFactor();if(homeRoom&&inMapRegion(homeRoom.x,homeRoom.z)){let hp=mpos(homeRoom.x,homeRoom.z);homeMapGlyph(fm,hp[0]-256,hp[1]-256,markerScale);if(mz>1.3)mapText('Your cottage',homeRoom.x,homeRoom.z+1.5)}if(filters.landmarks)for(let a of ALDERWICK_DISCOVERIES){if(!a.placed||!S.milestones?.['town:'+a.id]||!inMapRegion(a.x,a.z))continue;let p=mpos(a.x,a.z);fm.save();fm.fillStyle='#d3b779';fm.beginPath();fm.arc(p[0]-256,p[1]-256,3.8*markerScale,0,Math.PI*2);fm.fill();fm.restore();mapText(a.name,a.x,a.z)}if(filters.landmarks){if(mz<2.2)for(let r of REGION_DATA){if(mapRegion!=='all'&&mapRegion!==r.id)continue;let b=regionGeometry(r.id),x=(b.minX+b.maxX)/2,z=(b.minZ+b.maxZ)/2;mapText(r.name,x,z,2);let p=mpos(x,z);mapRegionHits.push({id:r.id,x:p[0]-256,z:p[1]-256})}for(let [n,x,z] of landmarks)if(inMapRegion(x,z))mapText((filters.locked&&!regionUnlocked(gateFor(x,z))?'LOCKED · ':'')+n,x,z);if(mz>1.6)for(let g of publicGreens)if(inMapRegion(g.x,g.z))mapText(g.name,g.x,g.z);if(mz>1.6)for(let d of districts)if(inMapRegion(d.x,d.z))mapText(d.name,d.x,d.z);if(mz>3.8)for(let r of rooms)if(inMapRegion(r.x,r.z)&&!r.id.startsWith('cottage:'))mapText(r.name,r.x,r.z);if(mz>2.2)for(let s of themedHubs)if(inMapRegion(s.x,s.z))mapText(s.name,s.x,s.z)}
if(filters.landmarks)for(let a of frontierLandmarks){if(!inMapRegion(a.x,a.z))continue;let p=mpos(a.x,a.z);fm.fillStyle='#d5c394';fm.strokeStyle='#253a3a';fm.lineWidth=.8*markerScale;fm.beginPath();fm.moveTo(p[0]-256,p[1]-256-4*markerScale);fm.lineTo(p[0]-256+4*markerScale,p[1]-256);fm.lineTo(p[0]-256,p[1]-256+4*markerScale);fm.lineTo(p[0]-256-4*markerScale,p[1]-256);fm.closePath();fm.fill();fm.stroke()}let painted=new Set(),groups=new Map();for(let s of mapLayerSites()){if(painted.has(s.hub))continue;painted.add(s.hub);let p=mpos(s.x,s.z),xx=p[0]-256,zz=p[1]-256,selected=S.trackedQuest===s.q;if(mz<3.2&&!selected){let size=25*markerScale,k=Math.floor(xx/size)+':'+Math.floor(zz/size);if(!groups.has(k))groups.set(k,[]);groups.get(k).push({s,xx,zz});continue}if(selected){fm.strokeStyle='#ffdf77';fm.lineWidth=1.5*markerScale;fm.beginPath();fm.arc(xx,zz,10*markerScale,0,Math.PI*2);fm.stroke()}drawQuestGlyph(fm,xx,zz,s,markerScale)}
for(let a of groups.values()){if(a.length===1){drawQuestGlyph(fm,a[0].xx,a[0].zz,a[0].s,markerScale);continue}let x=a.reduce((n,p)=>n+p.xx,0)/a.length,z=a.reduce((n,p)=>n+p.zz,0)/a.length;fm.save();fm.fillStyle='#394c41';fm.strokeStyle='#f0d7a1';fm.lineWidth=1.4*markerScale;fm.beginPath();fm.arc(x,z,9*markerScale,0,Math.PI*2);fm.fill();fm.stroke();fm.font='bold '+10*markerScale+'px Arial';fm.textAlign='center';fm.textBaseline='middle';fm.fillStyle='#f6e4b7';fm.fillText(a.length,x,z);fm.restore();mapClusterHits.push({x,z})}
if(filters.merchants)for(let sh of MERCHANTS){if(!inMapRegion(sh.x,sh.z))continue;let p=mpos(sh.x,sh.z);drawMerchantGlyph(fm,p[0]-256,p[1]-256,sh,1.1*markerScale)}
if(filters.bosses)for(let s of combatWorld?[...combatWorld.sites,...combatWorld.legendSites()]:[{...BOSS_SITE,def:{boss:true,id:'alderstone'}}]){if(s.compact&&!s.def.boss||!inMapRegion(s.x,s.z))continue;let threat=window.irlCombat59.status(S,s.id);if(threat==='hidden')continue;let p=mpos(s.x,s.z);fm.save();if(!s.def.boss&&!s.legend&&threat==='active'&&mz>1.3){fm.fillStyle=s.rare?'#a77b4730':'#b96d5029';fm.strokeStyle=s.rare?'#b18b5d77':'#a05a4380';fm.lineWidth=.5*markerScale;fm.beginPath();fm.arc(p[0]-256,p[1]-256,3.8*markerScale,0,Math.PI*2);fm.fill();fm.stroke()}fm.translate(p[0]-256,p[1]-256);fm.scale(markerScale,markerScale);if(s.def.boss){bossGlyph(fm,0,0,!window.irlBossGate66?.(s.gate).allowed);if(S.bossVictories?.[s.def.id]){fm.fillStyle='#d9efaa';fm.font='bold 11px Arial';fm.fillText('✓',3,-4)}}else{fm.fillStyle=s.legend?'#c6b7ef':threat==='cleared'?'#86ac8d':threat==='recovering'?'#92a7a5':s.rare?'#d6a960':'#b96d50';fm.strokeStyle='#e2d0aa';fm.lineWidth=1;fm.beginPath();if(s.legend){fm.moveTo(0,-5);fm.lineTo(5,0);fm.lineTo(0,5);fm.lineTo(-5,0);fm.closePath()}else fm.arc(0,0,3.8,0,Math.PI*2);fm.fill();fm.stroke();if(threat==='cleared'){fm.fillStyle='#15392a';fm.font='bold 8px Arial';fm.fillText('✓',-2.8,2.7)}}fm.restore();if(mz>2.2&&(s.def.boss||s.legend||S.combatV56?.seen?.[s.def.id]))mapText(s.name+(threat==='cleared'?' · Cleared':threat==='recovering'?' · Recovering':''),s.x,s.z)}
if(filters.players)for(let p of remotePlayers){if(p.room||!inMapRegion(p.px,p.pz)||!regionUnlocked(gateFor(p.px,p.pz)))continue;let xy=mpos(p.px,p.pz);fm.fillStyle='#76e0cc';fm.beginPath();fm.arc(xy[0]-256,xy[1]-256,2.8*markerScale,0,Math.PI*2);fm.fill()}
let here=mapPosition(),p=mpos(here.x,here.z),t=trackedTarget();if(t&&inMapRegion(t.s.x,t.s.z)){let a=mpos(t.s.x,t.s.z);if(!atlasPrefs.questRoute||atlasRoute.status!=='ok'||currentWaypoint())drawObjective(fm,a[0]-256,a[1]-256,p[0]-256,p[1]-256,false,markerScale);else drawObjective(fm,a[0]-256,a[1]-256,a[0]-256,a[1]-256,false,markerScale);fm.font='bold '+8*markerScale+'px Georgia';fm.textAlign='center';fm.strokeStyle='#193238';fm.lineWidth=3*markerScale;let n=t.follow?'NEXT QUEST':t.q[0];fm.strokeText(n,a[0]-256,a[1]-256-13*markerScale);fm.fillStyle='#c2fbeb';fm.fillText(n,a[0]-256,a[1]-256-13*markerScale)}if(inMapRegion(here.x,here.z)){fm.beginPath();fm.arc(p[0]-256,p[1]-256,4.6*markerScale,0,Math.PI*2);fm.fillStyle='#fff4a8';fm.fill();fm.strokeStyle='#574322';fm.lineWidth=1.5*markerScale;fm.stroke()}drawMapWaypoint(fm,markerScale);drawAtlasPins(fm,markerScale);fm.restore();drawAtlasChrome(W,H);updateAtlasRouteInfo()}
function openMapFor(name){if(combatWorld?.active()){toast('Retreat from combat before opening the atlas.');return}if(document.getElementById('modal')?.open)return;if(interior?.plan&&!name){indoorMap.click();return}keys.clear();let t=trackedTarget(),s=questSite(name||t?.s.q);if(!fullMap.open)fullMap.showModal();fitAtlasCanvas();if(name&&s){fitMapRegion(gateFor(s.x,s.z))}else if(!name){if(!atlasOpened){atlasOpened=true;let a=atlasPrefs.view;if(a&&['all',...REGION_DATA.map(r=>r.id)].includes(a.region)&&Number.isFinite(a.zoom+a.x+a.z)){mapRegion=a.region;mz=clamp(a.zoom,.8,16);regionSelect.value=mapRegion;mapCenterAt(a.x,a.z)}else{fitMapRegion(gateFor(mapPosition().x,mapPosition().z));return}}mapPaint();return}else{fitMapRegion('all');return}if(s&&(t?.s.q===s.q||questTrackable(s.q,false))){filters[questKnown(siteQuest(s))?'known':'unknown']=true;mapFilters.querySelector('[data-map-layer="'+(questKnown(siteQuest(s))?'known':'unknown')+'"]').checked=true;mz=Math.max(mz,1.55);let p=mpos(s.x,s.z);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();let q=siteQuest(s);mapGuide.textContent=(questKnown(q)?q[0]:'Next quest location')+' · '+s.name+(t?.q[0]===s.q?' · Current objective':' · Current tracking unchanged');if(questTrackable(s.q)&&t?.q[0]!==s.q){mapTrackName=s.q;mapTrackButton.hidden=false}}mapPaint()}
window.irlLocateHome=()=>{if(!homeRoom){toast('Cottage plot unavailable.');return}if(document.getElementById('modal')?.open)closeDialog();window.irlOpenRegion('alderwick');if(!fullMap.open)return;let p=mpos(homeRoom.x,homeRoom.z);mz=Math.max(mz,2.2);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();mapSelection=selectWalkable({x:homeRoom.x,z:homeRoom.z+(homeRoom.door||1)*(homeRoom.d/2+.85)});mapGuide.textContent='Your cottage · Select Set waypoint to mark the entrance.';mapPaint()};window.irlOpenMap=()=>openMapFor(null);window.irlLocateQuest=name=>openMapFor(name);window.irlLocateMerchant=id=>{let sh=merchant(id);if(!sh)return;window.irlOpenRegion(gateFor(sh.x,sh.z));if(!fullMap.open)return;filters.merchants=true;mapFilters.querySelector('[data-map-layer="merchants"]').checked=true;mz=Math.max(mz,1.55);let p=mpos(sh.x,sh.z);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();mapGuide.textContent=sh.name+' · '+(merchantOpen(id)?'Open':'Locked');mapPaint()};
function selectWalkable(p){return p&&regionUnlocked(gateFor(p.x,p.z))?Atlas.snap(p,worldWalkable,5):null}
function clickMap(e){clearMapQuestSelection();let r=mapView.getBoundingClientRect(),x=(e.clientX-r.left)*mapView.width/r.width,z=(e.clientY-r.top)*mapView.height/r.height,sc=mapScale(),xx=(x-mapView.width/2-mx)/sc+256,zz=(z-mapView.height/2-my)/sc+256;let gx=xx/512*2*WORLD_EDGE-WORLD_EDGE,gz=zz/512*2*WORLD_EDGE-WORLD_EDGE;if(Math.abs(gx)>WORLD_EDGE||Math.abs(gz)>WORLD_EDGE||!inMapRegion(gx,gz))return;let cluster=mapClusterHits.find(a=>Math.hypot(a.x-xx+256,a.z-zz+256)<11*markerFactor());if(cluster){zoomMap(Math.min(16,mz*1.9),x,z);return}let closest=null,dist=13*markerFactor();function consider(kind,a){if(!inMapRegion(a.x,a.z))return;let p=mpos(a.x,a.z),d=Math.hypot(p[0]-xx,p[1]-zz);if(d<dist){dist=d;closest={kind,a}}}let t=trackedTarget();if(t)consider('objective',t.s);let seenHubs=new Set();for(let s of mapLayerSites())if(!seenHubs.has(s.hub)){seenHubs.add(s.hub);consider('quest',s)}if(homeRoom)consider('home',homeRoom);if(filters.merchants)for(let m of MERCHANTS)consider('shop',m);if(filters.bosses)for(let s of combatWorld?[...combatWorld.sites,...combatWorld.legendSites()]:[BOSS_SITE])if((!s.compact||s.def.boss)&&(!s.def||window.irlCombat59.status(S,s.id)!=='hidden'))consider('boss',s);if(mz>3.1)for(let r of rooms){if(Math.abs(gx-r.x)<r.w/2&&Math.abs(gz-r.z)<r.d/2&&!closest)closest={kind:'building',a:r};else consider('building',r)}for(let a of atlasPins())consider('pin',a);if(!closest&&mapRegion==='all'&&mz<2.2){let hit=mapRegionHits.find(a=>Math.hypot(a.x-xx+256,a.z-zz+256+7*markerFactor())<16*markerFactor());if(hit){fitMapRegion(hit.id);return}}if(!closest){let reg=REGION_DATA.find(a=>a.id===gateFor(gx,gz));mapSelection=selectWalkable({x:gx,z:gz});if(reg)mapGuide.textContent=reg.name+' · '+(regionUnlocked(reg.id)?mapSelection?'Select Set waypoint to navigate here.':'No nearby walkable tile.':reqText(reg));mapPaint();return}mapSelection=null;let {kind,a}=closest;mapSelection=selectWalkable(kind==='home'||kind==='building'?{x:a.x,z:a.z+(a.door||1)*(a.d/2+.85)}:a);if(kind==='building'||kind==='pin'){mapGuide.textContent=(a.name||'Saved pin')+' · '+(mapSelection?'Select Set waypoint to navigate.':'Locked or inaccessible.')}else if(kind==='objective'){let t=trackedTarget();mapGuide.textContent=t.follow?'Next quest available · '+t.s.name+' · Press F':t.q[0]+' · '+t.s.name+' · Tracked'}else if(kind==='home'){mapSelection=selectWalkable({x:a.x,z:a.z+(a.door||1)*(a.d/2+.85)});mapGuide.textContent='Your cottage · Set waypoint to mark the entrance.'}else if(kind==='shop')mapGuide.textContent=a.name+' · '+(merchantOpen(a.id)?'Open':'Locked');else if(kind==='boss')mapGuide.textContent=a.def?a.name+' · '+(a.legend?'Legend · ':a.def.boss?'Boss · ':'Habitat · ')+'Level '+a.def.lv+' · '+(a.def.boss&&!window.irlBossGate66?.(a.gate).allowed?'Story locked · '+(window.irlBossGate66?.(a.gate).done||0)+'/4 records':window.irlCombat59.status(S,a.id))+(S.bossVictories?.[a.def.id]?' · Defeated':'')+(regionUnlocked(a.gate)?' · Set waypoint':' · Locked'):'Alderstone Hollow';else{let q=siteQuest(a);if(questKnown(q)){mapGuide.textContent=q[0]+' · '+a.name+(complete(q)?' · Completed':questIsLocked(q)?' · Locked':S.trackedQuest===q[0]?' · Tracked':' · Select Track quest to switch');if(questTrackable(q[0])&&S.trackedQuest!==q[0]){mapTrackName=q[0];mapTrackButton.hidden=false}}else mapGuide.textContent='Undiscovered quest · Approach and press F.'}mapPaint()}

// Search, personal annotations, route status and native resolution map chrome.
function atlasPins(){return (Array.isArray(atlasPrefs.pins)?atlasPrefs.pins:[]).filter(p=>p&&typeof p.name==='string'&&Number.isFinite(p.x+p.z)&&Math.abs(p.x)<WORLD_PLAY_EDGE&&Math.abs(p.z)<WORLD_PLAY_EDGE)}
const atlasTools=document.createElement('section');atlasTools.className='atlas-extra';atlasTools.innerHTML='<label for="atlas-search">SEARCH ATLAS</label><input id="atlas-search" type="search" placeholder="Region, NPC, quest, skill…" autocomplete="off"><div id="atlas-results"></div><div class="atlas-options"><label><input id="atlas-quest-route" type="checkbox"> Route to tracked quest</label><label><input id="atlas-exploration" type="checkbox"> Exploration overlay</label><label><input id="atlas-avoid-danger" type="checkbox"> Prefer safer routes</label><select id="atlas-theme" aria-label="Map theme"><option value="illustrated">Illustrated atlas</option><option value="parchment">Parchment atlas</option></select></div><div class="atlas-pins"><input id="atlas-pin-name" maxlength="36" placeholder="Name selected location"><button class="btn" id="atlas-add-pin">Save pin</button></div><div id="atlas-pin-list"></div><p id="atlas-route-info" aria-live="polite"></p>';
regionControls.after(atlasTools);const aq=id=>atlasTools.querySelector('#'+id);aq('atlas-quest-route').checked=!!atlasPrefs.questRoute;aq('atlas-exploration').checked=!!atlasPrefs.exploration;aq('atlas-avoid-danger').checked=!!atlasPrefs.avoidDanger;aq('atlas-avoid-danger').onchange=()=>{atlasPrefs.avoidDanger=aq('atlas-avoid-danger').checked;saveAtlas();routeUpdate(true);mapPaint();force=true};aq('atlas-theme').value=atlasPrefs.theme==='parchment'?'parchment':'illustrated';atlas.setTheme(aq('atlas-theme').value);
aq('atlas-theme').onchange=()=>{atlasPrefs.theme=aq('atlas-theme').value;atlas.setTheme(atlasPrefs.theme);saveAtlas();mapPaint()};
aq('atlas-quest-route').onchange=()=>{atlasPrefs.questRoute=aq('atlas-quest-route').checked;saveAtlas();routeUpdate(true);mapPaint();force=true};
aq('atlas-exploration').onchange=()=>{atlasPrefs.exploration=aq('atlas-exploration').checked;saveAtlas();mapPaint()};
function updateAtlasRouteInfo(){let r=atlasRoute;aq('atlas-route-info').textContent=r.status==='ok'?'Route: '+Math.ceil(r.distance)+' tiles · ~'+Math.max(1,Math.ceil(r.distance/3.1))+' s walking':r.status==='none'?'Select a destination to set a waypoint.':'No walkable route.';aq('atlas-add-pin').disabled=!mapSelection}
function focusAtlasLocation(a){if(a.region){fitMapRegion(a.region);return}fitMapRegion(gateFor(a.x,a.z));mz=Math.max(mz,3.8);mapCenterAt(a.x,a.z);mapSelection=selectWalkable(a.dest||a);mapGuide.textContent=a.name+' · '+(mapSelection?'Select Set waypoint to navigate.':'Locked or inaccessible.');mapPaint()}
function atlasSearch(q){let a=[];for(let r of REGION_DATA)a.push({name:r.name,region:r.id,detail:'Region · '+(regionUnlocked(r.id)?'Unlocked':'Locked')});for(let r of rooms)if(!r.id.startsWith('cottage:'))a.push({name:r.name,x:r.x,z:r.z,dest:{x:r.x,z:r.z+(r.door||1)*(r.d/2+.85)},detail:'Building'});for(let n of NPCS)if(n.kind!=='tavern-guest'&&knownNPC(n))a.push({name:n.info[0],x:n.x,z:n.z,detail:'NPC'});for(let s of QUEST_SITES){let v=siteQuest(s);if(v&&questKnown(v)&&siteVisible(s))a.push({name:v[0],x:s.x,z:s.z,detail:'Quest · '+(complete(v)?'Completed':'Discovered'),words:v[3].map(x=>x[1]).join(' ')})}for(let m of MERCHANTS)a.push({name:m.name,x:m.x,z:m.z,detail:'Merchant'});for(let p of ALDERWICK_DISCOVERIES)if(p.placed&&S.milestones?.['town:'+p.id])a.push({...p,detail:'Discovery'});for(let p of atlasPins())a.push({...p,detail:'Saved pin'});for(let s of combatWorld?[...combatWorld.sites,...combatWorld.legendSites()]:[])if((s.def.boss||s.legend||S.combatV56?.seen?.[s.def.id])&&window.irlCombat59.status(S,s.id)!=='hidden')a.push({...s,detail:(s.legend?'Legend':s.def.boss?'Regional boss':'Enemy habitat')+' · '+window.irlCombat59.status(S,s.id)+' · Level '+s.def.lv,words:s.def.name});return a.filter(a=>(a.name+' '+a.detail+' '+(a.words||'')).toLowerCase().includes(q)).sort((a,b)=>Number(!a.name.toLowerCase().startsWith(q))-Number(!b.name.toLowerCase().startsWith(q))).slice(0,12)}
aq('atlas-search').oninput=()=>{let q=aq('atlas-search').value.trim().toLowerCase(),out=aq('atlas-results');out.replaceChildren();if(!q)return;let list=atlasSearch(q);if(!list.length){out.textContent='No matching discovered locations.';return}for(let a of list){let b=document.createElement('button');b.type='button';b.className='atlas-search-result';b.textContent=a.name+' · '+a.detail;b.onclick=()=>{focusAtlasLocation(a);out.replaceChildren()};out.append(b)}};
function renderAtlasPins(){let out=aq('atlas-pin-list');out.replaceChildren();for(let p of atlasPins()){let row=document.createElement('div'),b=document.createElement('button'),del=document.createElement('button');b.textContent=p.name;b.onclick=()=>focusAtlasLocation(p);del.textContent='×';del.title='Remove pin';del.onclick=()=>{atlasPrefs.pins=atlasPins().filter(a=>a.id!==p.id);saveAtlas();renderAtlasPins();mapPaint()};row.append(b,del);out.append(row)}}
aq('atlas-add-pin').onclick=()=>{if(!mapSelection)return;let pins=atlasPins();if(pins.length>=24){toast('Maximum 24 saved pins.');return}pins.push({...mapSelection,name:aq('atlas-pin-name').value.trim()||'Saved location '+(pins.length+1),id:Date.now().toString(36)});atlasPrefs.pins=pins;saveAtlas();aq('atlas-pin-name').value='';renderAtlasPins();mapPaint()};renderAtlasPins();
let explored=new Set(Array.isArray(atlasPrefs.explored)?atlasPrefs.explored.slice(0,2000):[]),lastExploreCell='';
function recordAtlasExploration(){if(interior)return;let x=Math.floor(pos.x/6),z=Math.floor(pos.z/6),k=x+','+z;if(k===lastExploreCell)return;lastExploreCell=k;if(!explored.has(k)){explored.add(k);atlasPrefs.explored=[...explored].slice(-2000);saveAtlas()}}
function drawAtlasExploration(g){if(!atlasPrefs.exploration)return;g.save();g.fillStyle='#20362d38';for(let z=Math.floor(-WORLD_EDGE/6);z<Math.ceil(WORLD_EDGE/6);z++)for(let x=Math.floor(-WORLD_EDGE/6);x<Math.ceil(WORLD_EDGE/6);x++)if(!explored.has(x+','+z)){let p=mpos(Math.max(-WORLD_EDGE,x*6),Math.max(-WORLD_EDGE,z*6)),e=mpos(Math.min(WORLD_EDGE,(x+1)*6),Math.min(WORLD_EDGE,(z+1)*6));g.fillRect(p[0]-256,p[1]-256,e[0]-p[0],e[1]-p[1])}g.restore()}
function drawAtlasPins(g,f){for(let p of atlasPins()){if(!inMapRegion(p.x,p.z))continue;let a=mpos(p.x,p.z);g.save();g.translate(a[0]-256,a[1]-256);g.scale(f,f);g.fillStyle='#7d637f';g.strokeStyle='#f2e1b5';g.lineWidth=1.4;g.beginPath();g.arc(0,0,5,0,Math.PI*2);g.fill();g.stroke();g.restore();if(mz>2)mapText(p.name,p.x,p.z)}}
function drawAtlasChrome(W,H){let d=mapDpr;fm.save();fm.scale(d,d);let w=W/d,h=H/d,x=w-28,z=32;fm.fillStyle='#263a33db';fm.beginPath();fm.arc(x,z,22,0,Math.PI*2);fm.fill();fm.strokeStyle='#d3c59a';fm.lineWidth=1;fm.stroke();fm.fillStyle='#f5e1a3';fm.beginPath();fm.moveTo(x,z-15);fm.lineTo(x+4,z+4);fm.lineTo(x,z+1);fm.lineTo(x-4,z+4);fm.closePath();fm.fill();fm.font='bold 10px Georgia';fm.textAlign='center';fm.fillText('N',x,z-16);let tile=mapScale()*scale/d,step=[1,2,5,10,20,50,100].find(n=>n*tile>=54)||100,len=step*tile;fm.fillStyle='#263a33df';fm.fillRect(8,h-31,len+20,24);fm.strokeStyle='#edddb3';fm.lineWidth=1.5;fm.beginPath();fm.moveTo(16,h-12);fm.lineTo(16+len,h-12);fm.moveTo(16,h-16);fm.lineTo(16,h-9);fm.moveTo(16+len,h-16);fm.lineTo(16+len,h-9);fm.stroke();fm.fillStyle='#f4e3ba';fm.font='10px Arial';fm.fillText(step+' tiles',16+len/2,h-19);fm.restore()}
const atlasCollapse=document.createElement('button');atlasCollapse.className='btn atlas-collapse';atlasCollapse.textContent='Layers / search';atlasCollapse.onclick=()=>{fullMap.classList.toggle('atlas-collapsed');requestAtlasPaint()};fullMap.querySelector('.map-top').append(atlasCollapse);

function toggleMap(){if(fullMap.open){fullMap.close();return}openMapFor(null)}
fullMap.querySelector('h2').textContent='Eldervale · World Atlas';fullMap.querySelector('#map-close').onclick=toggleMap;fullMap.querySelector('#map-plus').onclick=()=>zoomMap(mz*1.25);fullMap.querySelector('#map-minus').onclick=()=>zoomMap(mz/1.25);fullMap.querySelector('#map-center').onclick=()=>{let here=mapPosition();if(!inMapRegion(here.x,here.z))fitMapRegion(gateFor(here.x,here.z));let p=mpos(here.x,here.z);mx=-(p[0]-256)*mapScale();my=-(p[1]-256)*mapScale();mapPaint()};fullMap.addEventListener('close',()=>{keys.clear();clearMapQuestSelection();let s=mapScale();atlasPrefs.view={region:mapRegion,zoom:mz,x:-mx/s/scale,z:-my/s/scale};saveAtlas()});
const atlasPointers=new Map();let pinch=null,panMoved=false,lastPan=null,panVelocity={x:0,z:0},inertia=0;
function stopInertia(){if(inertia)cancelAnimationFrame(inertia);inertia=0}
function localMapPoint(e){let r=mapView.getBoundingClientRect();return {x:(e.clientX-r.left)*mapView.width/r.width,z:(e.clientY-r.top)*mapView.height/r.height}}
mapView.addEventListener('wheel',e=>{e.preventDefault();stopInertia();let p=localMapPoint(e);zoomMap(mz*Math.exp(-e.deltaY*.0015),p.x,p.z)},{passive:false});
mapView.addEventListener('pointerdown',e=>{stopInertia();let p=localMapPoint(e);atlasPointers.set(e.pointerId,p);mapView.setPointerCapture(e.pointerId);if(atlasPointers.size===1){mdrag={...p,mx,my};panMoved=false;lastPan={...p,t:performance.now()};panVelocity={x:0,z:0}}else if(atlasPointers.size===2){let [a,b]=atlasPointers.values();pinch={d:Math.hypot(a.x-b.x,a.z-b.z),x:(a.x+b.x)/2,z:(a.z+b.z)/2};panMoved=true}});
mapView.addEventListener('pointermove',e=>{if(!atlasPointers.has(e.pointerId))return;let p=localMapPoint(e);atlasPointers.set(e.pointerId,p);if(atlasPointers.size===2){let [a,b]=atlasPointers.values(),n={d:Math.hypot(a.x-b.x,a.z-b.z),x:(a.x+b.x)/2,z:(a.z+b.z)/2};if(pinch&&pinch.d>1){let old=mz,next=clamp(old*n.d/pinch.d,.8,16),f=next/old;mx=n.x-mapView.width/2-(pinch.x-mapView.width/2-mx)*f;my=n.z-mapView.height/2-(pinch.z-mapView.height/2-my)*f;mz=next;requestAtlasPaint()}pinch=n;return}if(mdrag&&atlasPointers.size===1){let dx=p.x-mdrag.x,dz=p.z-mdrag.z;if(Math.hypot(dx,dz)>4*mapDpr)panMoved=true;if(!panMoved)return;mx=mdrag.mx+dx;my=mdrag.my+dz;let now=performance.now(),dt=Math.max(8,now-lastPan.t);panVelocity={x:(p.x-lastPan.x)/dt,z:(p.z-lastPan.z)/dt};lastPan={...p,t:now};requestAtlasPaint()}});
function finishPointer(e,cancel=false){if(!atlasPointers.has(e.pointerId))return;atlasPointers.delete(e.pointerId);if(atlasPointers.size){let p=atlasPointers.values().next().value;mdrag={...p,mx,my};pinch=null;panMoved=true;return}let click=!panMoved&&!cancel&&mdrag;mdrag=null;pinch=null;if(click){clickMap(e);return}if(cancel||audioPrefs().reduce||!lastPan||performance.now()-lastPan.t>100)return;let vx=panVelocity.x*15,vz=panVelocity.z*15;function coast(){if(!fullMap.open||Math.hypot(vx,vz)<.5){inertia=0;return}mx+=vx;my+=vz;vx*=.83;vz*=.83;mapPaint();inertia=requestAnimationFrame(coast)}inertia=requestAnimationFrame(coast)}
mapView.addEventListener('pointerup',e=>finishPointer(e));for(let ev of ['pointercancel','lostpointercapture'])mapView.addEventListener(ev,e=>finishPointer(e,true));
if(typeof ResizeObserver!=='undefined')new ResizeObserver(()=>{if(fullMap.open)requestAtlasPaint()}).observe(mapView);

window.addEventListener('keydown',e=>{let k=e.key.toLowerCase();if(k==='m'&&!e.ctrlKey&&!e.metaKey&&!e.altKey&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)&&!document.getElementById('modal')?.open){e.preventDefault();e.stopImmediatePropagation();if(!e.repeat)toggleMap();return}if(fullMap.open&&!/INPUT|TEXTAREA|SELECT/.test(document.activeElement?.tagName)){if(accepted.has(k)||['+','=','-','0'].includes(k)){e.preventDefault();e.stopImmediatePropagation();if(k==='+'||k==='=')zoomMap(mz*1.2);else if(k==='-')zoomMap(mz/1.2);else if(k==='0')fitMapRegion(mapRegion);else{let d=38*mapDpr;mx+=k==='arrowleft'||k==='a'?d:k==='arrowright'||k==='d'?-d:0;my+=k==='arrowup'||k==='w'?d:k==='arrowdown'||k==='s'?-d:0;requestAtlasPaint()}}}},true);
let mapBtn=document.createElement('button');mapBtn.className='map-key';mapBtn.textContent='Map (M)';mapBtn.title='Open world map';mapBtn.onclick=toggleMap;world.querySelector('.worldhud>.tag').append(document.createElement('br'),mapBtn);let mm=world.querySelector('.minimap');mm.title='Open world map (M)';mm.onclick=toggleMap;
hint.textContent='WASD · Shift run · M map · F talk · G trade · Drag camera';
window.addEventListener('irl-profile-change',()=>{interior=null;entryReturn=null;nextQuestScan=-1;remotePlayers=[];geometryDirty=true;celebrateUntil=0;walkBlend=0;npcPositions.clear();el('world').querySelector('.progress-celebration')?.remove();pos=safeWorldPosition(readWorldPosition());camera={...pos};keys.clear();force=true});

const atlasSidebar=document.createElement('aside');atlasSidebar.className='atlas-sidebar';for(let a of [regionControls,atlasTools,mapFilters,fullMap.querySelector('.map-tools'),mapObjectiveBar,mapGuide,mapTrackButton])atlasSidebar.append(a);fullMap.append(atlasSidebar);
// v56: collision-checked, region-specific encounter sites; no modification of quest or terrain geometry.
if(window.irlCombatWorld){try{
const safePoints=[...rooms.map(r=>({x:r.x,z:r.z,r:Math.max(r.w,r.d)*.5+.65})),...themedHubs.map(s=>({x:s.x,z:s.z,r:1.6})),...MERCHANTS.map(s=>({x:s.x,z:s.z,r:1.4})),{x:0,z:0,r:4}];
function combatSafeDistance(p){let best=Infinity;for(let a of safePoints)best=Math.min(best,Math.hypot(p.x-a.x,p.z-a.z)-a.r);return best}
function combatOpen(x,z,gate){return Math.abs(x)<WORLD_PLAY_EDGE-.4&&Math.abs(z)<WORLD_PLAY_EDGE-.4&&gateFor(x,z)===gate&&Math.abs(x-riverCenter(z))>riverWidth+.4&&!overlaps(x,z,.35)}
combatWorld=window.irlCombatWorld.factory({edge:WORLD_PLAY_EDGE,gate:gateFor,open:combatOpen,safeDistance:combatSafeDistance,road:path,alderstone:BOSS_SITE,world,state:()=>S,ready:()=>!window.irlProgressReady||window.irlProgressReady(),level,item,give,save,render,toast,msg:t=>msg(t,'rare'),milestone:recordMilestone,esc,unlocked:regionUnlocked,inside:()=>!!interior,paused:()=>fullMap.open||!!document.getElementById('modal')?.open||!visibility,pos:()=>pos,height:terrain,project:projectPoint,pin:pinAt,walkable:(x,z,g)=>combatOpen(x,z,g)&&regionUnlocked(g),line:(a,b)=>{let n=Math.max(1,Math.ceil(Math.hypot(a.x-b.x,a.z-b.z)/.22));for(let i=0;i<=n;i++){let t=i/n,x=a.x+(b.x-a.x)*t,z=a.z+(b.z-a.z)*t;if(!worldWalkable(x,z))return false}return true},dodge:e=>{let dx=pos.x-e.x,dz=pos.z-e.z,L=Math.hypot(dx,dz)||1;for(let i=0;i<5;i++){let x=pos.x+dx/L*.18,z=pos.z+dz/L*.18;if(!allowed(x,z))break;pos.x=x;pos.z=z}force=true},reduce:()=>audioPrefs().reduce,hd:()=>!!hdRender.active?.(),modelState:id=>hdRender.active?.()?hdRender.enemyState?.(id)||'unavailable':'unavailable',effect:e=>combatFX61?.emit(e),cancelMotion:()=>{combatMotion=null},motion:(kind,e,plan)=>{let clip=kind==='guard'?'ready':kind==='dodge'?'dodge':kind==='hit'?'hit':plan?.type==='staff'?'cast':plan?.type==='bow'?'ready':'sword';combatMotion={kind,clip,plan,t:performance.now(),total:plan?.total||(kind==='dodge'?.65:.55),seq:++combatSeq61};heading=Math.atan2(-(e.x-pos.x),e.z-pos.z);force=true},invalidate:()=>{force=true},respawn:()=>{if(interior)leaveRoom();let r=null,near=[...safePoints].sort((a,b)=>Math.hypot(a.x-pos.x,a.z-pos.z)-Math.hypot(b.x-pos.x,b.z-pos.z));for(let a of near){if(!regionUnlocked(gateFor(a.x,a.z)))continue;let p=Atlas.snap(a,worldWalkable,Math.max(5,a.r+1));if(p&&combatSafeDistance(p)<1.6){r=p;break}}if(!r)r=safeWorldPosition({x:0,z:0});pos={...r};camera={...r};keys.clear();moveSpeed=0;persistWorldPosition();force=true},dialog:showDialog,close:closeDialog,regionName:g=>REGION_DATA.find(r=>r.id===g)?.name||g,locateRecovery:()=>{let a=safePoints.filter(a=>regionUnlocked(gateFor(a.x,a.z))).sort((a,b)=>Math.hypot(a.x-pos.x,a.z-pos.z)-Math.hypot(b.x-pos.x,b.z-pos.z))[0];if(!a)return;let p=Atlas.snap(a,worldWalkable,Math.max(4,a.r+1));if(!p)return;openMapFor(null);if(fullMap.open)focusAtlasLocation({...p,name:'Nearest protected recovery area'})},locate:s=>{openMapFor(null);if(fullMap.open)focusAtlasLocation({...s,name:s.name})},sound:e=>{if(!audioPrefs().sound)return;if(typeof e==='boolean'){playCue(e?'combatHit':'combatBlock');return}if(e.enemy){let dx=e.enemy.x-pos.x,dz=e.enemy.z-pos.z;e.pan=Math.max(-.8,Math.min(.8,(dx*Math.cos(yaw)-dz*Math.sin(yaw))/7));}window.irlCombatAudio60?.(e)}});
window.irlBestiary=container=>combatWorld.bestiary(container);window.irlCombatOpen=page=>combatWorld.open(page);window.irlCombatUseFood=n=>combatWorld.useFood(n);window.irlCombatStatus=()=>combatWorld.status();
}catch(e){console.warn('Combat world unavailable; legacy guardian retained',e)}}
installArtUI67();window.irlMusicWorld64=()=>{let c=combatWorld?.status(),name=interior?.name||'',hour=parseInt(climateState.label,10);return {gate:gateFor(pos.x,pos.z),hour,rain:climate.rain>0||climate.code>=51&&climate.code<=67||climate.code>=80&&climate.code<=82||climate.code>=95,inside:!!interior,tavern:interior?.id==='fox-fig'||/tavern|inn|hearth/i.test(name),cave:/cave|hollow|cavern|mine|crypt|ruin/i.test(name),combat:!!c?.active,boss:!!c?.boss}};window.irlArtisanStatus=()=>({...artisanStats,distinctMerchandise:artisanKinds.size,animations:artisanSites.length+artisanBunting.length,previews:artisanPreview.size,districts:artisanDistricts});startClimate();window.irlLive?.start();paint();requestAnimationFrame(update);
})();
