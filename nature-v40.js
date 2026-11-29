/* Eldervale v40: deterministic, chunked natural environment. CC0 textures: Poly Haven. */
(function(){
'use strict';
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
function rng(seed){let s=seed>>>0;return ()=>{s=(Math.imul(s,1664525)+1013904223)>>>0;return s/4294967296}}
const PALETTES={
 alderwick:['#91a45c','#819953','#a8b16b','#718b4f'],briarwood:['#557445','#698644','#82964e','#416640'],
 mossfen:['#70824b','#86945b','#537b50','#a1a46b'],frostpine:['#607d68','#789181','#829678','#536d5b'],
 greywatch:['#8c8d66','#9b9b79','#767b62','#6e8059'],barleyfield:['#b5b36b','#a5b266','#c4bc7d','#829b4f'],
 eastmere:['#7c9a71','#91ad79','#71906c','#b2b58a'],default:['#849b5c','#6e884d','#a0aa6d','#718e58']
};
function biome(gate){if(window.irlArt67?.profiles[gate])return gate;if(/briar|wood|wild/i.test(gate))return'briarwood';if(/moss|fen|marsh|verdant/i.test(gate))return'mossfen';if(/frost|crown|snow/i.test(gate))return'frostpine';if(/grey|stone|mount|amber/i.test(gate))return'greywatch';if(/barley|farm|harvest/i.test(gate))return'barleyfield';if(/east|tide|silver|coast/i.test(gate))return'eastmere';return gate==='alderwick'?'alderwick':'default'}
function plan(o){
 const rand=rng(404023),out=[],protectedPoints=o.points,counts={},regions={};
 const isSafe=(x,z,r=.22,bank=false)=>!o.noPlants?.(x,z,r)&&Number.isFinite(x+z)&&Math.max(Math.abs(x),Math.abs(z))<o.edge-1.0&&!o.path(x,z)&&!o.overlaps(x,z,r)&&(!bank?Math.abs(x-o.riverCenter(z))>o.riverWidth+.32:Math.abs(z-o.bridgeZ)>4.1)&&!protectedPoints.some(p=>Math.hypot(p.x-x,p.z-z)<(p.radius||1.05)+r);
 function add(kind,x,z,s,region,extra={}){if(!Number.isFinite(x+z+s))return;let p={kind,x,z,y:o.terrain(x,z),sx:s,sy:s,sz:s,variant:Math.floor(rand()*3),angle:rand()*Math.PI*2,region,tint:rand(),...extra};out.push(p);counts[kind]=(counts[kind]||0)+1;regions[region]=(regions[region]||0)+1}
 // Stratified sampling with a density field: meadows, clearings and forest-edge patches.
 for(let gx=-o.edge+1;gx<o.edge-1;gx+=2.2)for(let gz=-o.edge+1;gz<o.edge-1;gz+=2.2){
  let x=gx+rand()*2.2,z=gz+rand()*2.2,b=biome(o.gateFor(x,z)),density=.52+.27*Math.sin(x*.31)*Math.cos(z*.27)+.14*Math.sin(x*.71+z*.43);
  if(window.irlArt67)density*=window.irlArt67.profile(b).density;if(b==='briarwood'||b==='mossfen')density+=.12;if(b==='greywatch'||b==='frostpine')density-=.15;
  if(!isSafe(x,z,.24)||rand()>density)continue;
  let roll=rand(),type=roll<.65?'grass':roll<.77?'flowers':roll<.86?'fern':roll<.92?'pebbles':roll<.96?'mushrooms':'bush';
  if(b==='barleyfield')type=roll<.86?'grass':roll<.95?'flowers':'pebbles';
  if(b==='greywatch'||b==='frostpine')type=roll<.58?'grass':roll<.79?'pebbles':roll<.91?'bush':'fern';
  if(b==='mossfen'&&roll>.72)type=roll<.91?'reed':'fern';
  if(b==='alderwick'&&roll>.89)type=roll<.96?'flowers':'bush';if(b==='amber')type=roll<.48?'grass':roll<.70?'flowers':roll<.86?'fern':'bush';if(b==='tide'||b==='crown')type=roll<.55?'grass':roll<.82?'pebbles':roll<.94?'fern':'flowers';if(b==='verdant')type=roll<.49?'grass':roll<.73?'flowers':roll<.94?'fern':'bush';
  if(type==='bush'&&!isSafe(x,z,.56))type='grass';
  add(type,x,z,(type==='grass'?.58:.62)+rand()*.65,b);
  // Clumps instead of uniform scatter.
  if(type==='grass'&&rand()<.52){let xx=x+(rand()-.5)*.8,zz=z+(rand()-.5)*.8;if(isSafe(xx,zz,.12))add('grass',xx,zz,.55+rand()*.48,b)}
 }
 // River edges are dressed outside the navigable channel and the bridge approaches.
 for(let z=-o.edge+2;z<o.edge-2;z+=1.3)for(let side of [-1,1]){
  let x=o.riverCenter(z)+side*(o.riverWidth+.20+rand()*.55),zz=z+(rand()-.5)*.65;
  if(!isSafe(x,zz,.18,true))continue;
  let b=biome(o.gateFor(x,zz));add('reed',x,zz,.76+rand()*.61,b);
  if(rand()<.38){let xx=x+side*.37;if(isSafe(xx,zz,.17,true))add('pebbles',xx,zz,.56+rand()*.42,b)}
 }
 // Understory in existing woodland: deadwood and fungi, no new large blocking objects.
 for(let t of o.records.filter(p=>p.kind==='oak'||p.kind==='pine')){
  let b=biome(o.gateFor(t.x,t.z));if(!['briarwood','frostpine','mossfen','default'].includes(b))continue;
  let a=rand()*6.283,r=1.1+rand()*1.1,x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;
  if(isSafe(x,z,.58)){let k=rand()<.5?'fern':rand()<.55?'stump':'log';add(k,x,z,.64+rand()*.43,b)}
  for(let j=0;j<2;j++){let aa=a+j*2.399,rr=1.6+rand()*1.1,xx=t.x+Math.cos(aa)*rr,zz=t.z+Math.sin(aa)*rr;if(isSafe(xx,zz,.42)&&rand()<.48)add('sapling',xx,zz,.32+rand()*.14,b)}
 }
 // Hand-placed village compositions along the side walls of existing buildings.
 for(let room of o.rooms.filter(r=>r.gate==='alderwick'&&r.type!=='player-home')){
  for(let side of [-1,1]){
   let x=room.x+side*(room.w*.5+.65),z=room.z+room.d*.25;
   if(isSafe(x,z,.42))add(['forge','workshop','laboratory','salvage'].includes(room.type)?'woodpile':['inn','tavern'].includes(room.type)?'barrel':'planter',x,z,.80+rand()*.25,'alderwick');
   let zz=room.z-room.d*.28;if(isSafe(x,zz,.30))add('flowers',x,zz,1.05,'alderwick');
  }
 }
 // Small farm details and meadow-border objects, avoiding paths and quest spaces.
 for(let x=-o.edge+3;x<o.edge-3;x+=2.8)for(let z=-o.edge+3;z<o.edge-3;z+=2.8){let xx=x+rand()*.75,zz=z+rand()*.75,b=biome(o.gateFor(xx,zz));if(b!=='barleyfield'||!isSafe(xx,zz,.55)||rand()>.42)continue;add(rand()<.48?'hay':rand()<.50?'fence':'crop',xx,zz,.65+rand()*.25,b,{angle:0})}
 for(let room of o.rooms.filter(r=>r.gate==='alderwick')){let x=room.x-room.w*.5-.85,z=room.z-room.d*.5-.35;if(isSafe(x,z,.42)&&rand()<.65)add('barrel',x,z,.76,'alderwick');let xx=room.x+room.w*.5+.7,zz=room.z+room.d*.5+.7;if(isSafe(xx,zz,.25)&&rand()<.55)add('sign',xx,zz,.67,'alderwick',{angle:0});}
 // Dense short meadow grass, with a separate deterministic seed and patch-scale variation.
 const dense=rng(48013);for(let gx=-o.edge+1;gx<o.edge-1;gx+=.93)for(let gz=-o.edge+1;gz<o.edge-1;gz+=.93){
  let x=gx+dense()*.93,z=gz+dense()*.93,b=biome(o.gateFor(x,z)),patch=.53+.24*Math.sin(x*.67+z*.37)+.19*Math.cos(z*.91-x*.30);
  if(b==='greywatch'||b==='frostpine')patch*=.63;if(dense()>patch||!isSafe(x,z,.20))continue;let scale=.68+dense()*.48;add('grass',x,z,scale,b,{variant:Math.min(2,Math.max(0,Math.floor(1.15+.71*Math.sin(x*.31)+.52*Math.cos(z*.46)+dense()*.58)))});
 }
 // v53: dense low cover, tiny surface scatter and distinct regional compositions.
 const detail=rng(53091);
 for(let gx=-o.edge+1;gx<o.edge-1;gx+=.62)for(let gz=-o.edge+1;gz<o.edge-1;gz+=.62){
  let x=gx+detail()*.62,z=gz+detail()*.62,b=biome(o.gateFor(x,z)),patch=.53+.22*Math.sin(x*.53+z*.30)+.18*Math.cos(z*.77-x*.32);
  if(b==='greywatch'||b==='frostpine')patch*=.52;
  if(detail()>patch||!isSafe(x,z,.09))continue;
  let roll=detail();
  if(roll<.68)add('grass',x,z,.34+detail()*.42,b,{variant:0});
  else if(roll<.76)add('clover',x,z,.52+detail()*.48,b);
  else if(roll<.84)add('microstone',x,z,.48+detail()*.58,b);
  else if(b==='briarwood'||b==='frostpine'||b==='amber')add(roll<.90?'litter':roll<.94?'twig':roll<.97?'cone':'root',x,z,.55+detail()*.45,b);
  else if(b==='barleyfield')add('straw',x,z,.65+detail()*.4,b);
  else if(b==='eastmere'||b==='tide')add('shell',x,z,.55+detail()*.4,b);
  else if(b==='mossfen'||b==='verdant')add('moss',x,z,.55+detail()*.4,b);
  else add(roll<.94?'litter':roll<.98?'clover':'feather',x,z,.5+detail()*.5,b)
 }
 // Small protruding stone setts and verge gravel are only cosmetic; doors remain passable.
 if(o.roadInfo)for(let gx=-o.edge+1;gx<o.edge-1;gx+=.86)for(let gz=-o.edge+1;gz<o.edge-1;gz+=.86){
  let x=gx+detail()*.86,z=gz+detail()*.86,road=o.roadInfo(x,z);
  if(road.distance> .32||road.distance<-.9||detail()>.30||o.overlaps(x,z,.09)||Math.abs(x-o.riverCenter(z))<o.riverWidth+.45||o.noPlants?.(x,z,.1))continue;
  if(protectedPoints.some(p=>Math.hypot(p.x-x,p.z-z)<.65))continue;
  add(road.cobble>.5&&road.distance<0?'setts':'microstone',x,z,.45+detail()*.55,biome(o.gateFor(x,z)))
 }
 for(let room of o.rooms){
  let kind=/forge|laboratory/.test(room.type)?'slag':/workshop|brick/.test(room.type)?'shavings':/herbal|glasshouse|infirmary/.test(room.type)?'clover':/inn|kitchen/.test(room.type)?'straw':'microstone';
  for(let i=0;i<12;i++){let side=i%2?1:-1,x=room.x+side*(room.w*.5+.25+detail()*.5),z=room.z+(detail()-.5)*room.d;if(isSafe(x,z,.07))add(i===0&&/brick|kitchen|workshop/.test(room.type)?'pottery':kind,x,z,.45+detail()*.60,biome(room.gate))}
 }
 return {points:out,counts,regions};
}
window.irlNaturePlan=plan;
window.irlNatureFactory=function(o){
 const T=o.T,scene=o.scene,random=rng(41021),parts=new Map(),batches=[],owned=[],wind={value:0},gust={value:.5},direction={value:new T.Vector2(.8,.6)},playerWind={value:new T.Vector2(1000,1000)};
 const V=(x=0,y=0,z=0)=>new T.Vector3(x,y,z),Y=V(0,1,0),temp=new T.Object3D(),color=new T.Color();
 const mat=(c,opts={})=>{let m=new T.MeshStandardMaterial({color:c,roughness:.88,...opts});owned.push(m);return m};
 const bark=mat('#a18b70'),rock=mat('#9ca398'),wood=mat('#a28a66'),cutwood=mat('#c4aa7e'),pot=mat('#9e704d'),hay=mat('#b0a15e');
 const plant=mat('#ffffff',{side:T.DoubleSide,roughness:.92}),leaf=mat('#ffffff',{side:T.DoubleSide,alphaTest:.42,roughness:.90}),needle=mat('#ffffff',{side:T.DoubleSide,alphaTest:.37,roughness:.90}),petal=mat('#ffffff',{side:T.DoubleSide,roughness:.80});
 function windy(m,amount){
  m.onBeforeCompile=shader=>{
   Object.assign(shader.uniforms,{eldWind:wind,eldGust:gust,eldDirection:direction,eldPlayer:playerWind});
   shader.vertexShader=shader.vertexShader.replace('#include <common>','#include <common>\nuniform float eldWind,eldGust;uniform vec2 eldDirection,eldPlayer;')
    .replace('#include <begin_vertex>',`#include <begin_vertex>
    #ifdef USE_INSTANCING
     vec2 ep=instanceMatrix[3].xz;
     float along=dot(ep,eldDirection);
     float sweep=.56+.38*sin(along*.43-eldWind*2.1)+.24*sin(along*.96+ep.y*.17-eldWind*3.4);
     float height=clamp(position.y,0.,4.);
     vec2 away=ep-eldPlayer;float contact=(1.-smoothstep(.08,.85,length(away)))*min(1.,height*3.);vec2 bend=normalize(away+vec2(.0001))*contact*.11*eldGust+eldDirection*sweep*height*(.30+height)*${amount.toFixed(5)}*eldGust;
     transformed.x+=dot(normalize(instanceMatrix[0].xz),bend);
     transformed.z+=dot(normalize(instanceMatrix[2].xz),bend);
    #endif`);
  };
  m.customProgramCacheKey=()=> 'eld-wind-50-'+amount;
 }
 const leafLitter=mat('#9a7547',{side:T.DoubleSide}),twigMat=mat('#756049'),shellMat=mat('#c0b49a'),slagMat=mat('#4b4945'),mossMat=mat('#74834b',{side:T.DoubleSide});
 const flowerCentre=mat('#c7a542');windy(plant,.66);windy(leaf,.007);windy(needle,.006);windy(petal,.66);windy(flowerCentre,.66);
 // A cutout atlas of individually drawn leaves with veins, colour variation and shadowed overlaps.
 function leafTexture(){let c=document.createElement('canvas');c.width=c.height=256;let ctx=c.getContext('2d'),r=rng(1407);
  for(let i=0;i<290;i++){let a=r()*Math.PI*2,rr=Math.sqrt(r())*112,x=128+Math.cos(a)*rr,y=128+Math.sin(a)*rr*.87,angle=r()*6.283,w=4+r()*8,h=8+r()*12,t=110+Math.floor(r()*105);ctx.save();ctx.translate(x,y);ctx.rotate(angle);ctx.beginPath();ctx.moveTo(0,-h);ctx.bezierCurveTo(w,-h*.5,w,h*.48,0,h);ctx.bezierCurveTo(-w,h*.45,-w,-h*.55,0,-h);ctx.fillStyle='rgb('+t+','+Math.min(255,t+9)+','+Math.max(0,t-17)+')';ctx.fill();ctx.strokeStyle='rgba(30,40,25,.18)';ctx.lineWidth=.6;ctx.stroke();ctx.beginPath();ctx.moveTo(0,-h*.73);ctx.lineTo(0,h*.72);ctx.stroke();ctx.restore()}
  let t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=4;owned.push(t);return t
 }
 leaf.map=leafTexture();
 let endCanvas=document.createElement('canvas');endCanvas.width=endCanvas.height=128;let ec=endCanvas.getContext('2d');ec.fillStyle='#be9a65';ec.fillRect(0,0,128,128);for(let i=3;i<92;i+=7){ec.strokeStyle=i%2?'#9d784d':'#d0ad7b';ec.lineWidth=1.6;ec.beginPath();ec.ellipse(59,67,i,i*.91,.15,0,Math.PI*2);ec.stroke()}let endMap=new T.CanvasTexture(endCanvas);endMap.colorSpace=T.SRGBColorSpace;cutwood.map=endMap;cutwood.color.set(0xffffff);owned.push(endMap);
 function needleTexture(){let c=document.createElement('canvas');c.width=c.height=256;let ctx=c.getContext('2d'),r=rng(1945);ctx.lineCap='round';for(let j=0;j<16;j++){let x=128+(r()-.5)*39,y=248-r()*28,ex=25+r()*206,ey=20+r()*105;ctx.strokeStyle='#8c8a75';ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(ex,ey);ctx.stroke();for(let i=1;i<25;i++){let f=i/25,px=x+(ex-x)*f,py=y+(ey-y)*f;for(let side of [-1,1]){let len=(12+r()*24)*(1-f*.63),angle=Math.atan2(ey-y,ex-x)+side*(.70+r()*.9),t=100+Math.floor(r()*112);ctx.strokeStyle='rgb('+t+','+Math.min(255,t+12)+','+(t-13)+')';ctx.lineWidth=1.5+r()*1.5;ctx.beginPath();ctx.moveTo(px,py);ctx.lineTo(px+Math.cos(angle)*len,py+Math.sin(angle)*len);ctx.stroke()}}}let t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;t.anisotropy=4;owned.push(t);return t}
 needle.map=needleTexture();
 // Merge primitive meshes into reusable templates, keeping UVs for scanned textures.
 function merge(geos){let p=[],n=[],u=[];for(let g0 of geos){let g=g0.index?g0.toNonIndexed():g0;let a=g.attributes.position,b=g.attributes.normal,c=g.attributes.uv;for(let i=0;i<a.count;i++){p.push(a.getX(i),a.getY(i),a.getZ(i));n.push(b.getX(i),b.getY(i),b.getZ(i));u.push(c?.getX(i)||0,c?.getY(i)||0)}if(g!==g0)g.dispose();g0.dispose()}let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('normal',new T.Float32BufferAttribute(n,3));g.setAttribute('uv',new T.Float32BufferAttribute(u,2));g.computeBoundingSphere();owned.push(g);return g}
 function cyl(a,b,r1,r2,sides=7){let A=V(...a),B=V(...b),dir=B.clone().sub(A),g=new T.CylinderGeometry(r2,r1,dir.length(),sides,1,false);g.applyQuaternion(new T.Quaternion().setFromUnitVectors(Y,dir.clone().normalize()));g.translate(...A.clone().add(B).multiplyScalar(.5).toArray());return g}
 function box(x,y,z,w,h,d,rot=0){let g=new T.BoxGeometry(w,h,d);g.rotateY(rot);g.translate(x,y,z);return g}
 function ball(x,y,z,rx,ry,rz,detail=1,seed=1){let g=new T.IcosahedronGeometry(1,detail),p=g.attributes.position;for(let i=0;i<p.count;i++){let a=p.getX(i),b=p.getY(i),c=p.getZ(i),k=1+.13*Math.sin(a*12+b*7+c*11+seed)+.08*Math.sin(a*19-c*13);p.setXYZ(i,a*k*rx,b*k*ry,c*k*rz)}g.computeVertexNormals();g.translate(x,y,z);return g}
 function card(x,y,z,w,h,rx,ry,rz){let g=new T.PlaneGeometry(w,h,1,1);g.rotateX(rx);g.rotateY(ry);g.rotateZ(rz);g.translate(x,y,z);return g}
 function ribbon(a,b,c,width){let A=V(...a),B=V(...b),C=V(...c),dir=C.clone().sub(A),side=V(-dir.z,0,dir.x);if(side.lengthSq()<.001)side.set(1,0,0);side.normalize().multiplyScalar(width*.5);let points=[A.clone().sub(side),A.clone().add(side),B.clone().addScaledVector(side,.48),A.clone().sub(side),B.clone().addScaledVector(side,.48),B.clone().addScaledVector(side,-.48),B.clone().addScaledVector(side,-.48),B.clone().addScaledVector(side,.48),C];let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(points.flatMap(p=>p.toArray()),3));g.setAttribute('uv',new T.Float32BufferAttribute([0,0,1,0,1,.6,0,0,1,.6,0,.6,0,.6,1,.6,.5,1],2));g.computeVertexNormals();return g}
 function define(kind,variant,level,geos,material){if(!geos.length)return;let k=kind+':'+variant+':'+level;if(!parts.has(k))parts.set(k,[]);parts.get(k).push({g:merge(geos),m:material})}
 for(let variant=0;variant<3;variant++){
  let r=rng(817+variant*319);
  for(let level of ['near','far']){
   let near=level==='near',trunk=[],crowns=[],height=2.65+variant*.19;
   trunk.push(cyl([0,-.08,0],[.04,.94,0],.22,.16,near?10:6),cyl([.04,.94,0],[-.10,height,0],.16,.065,near?10:6));
   let count=near?8:4;for(let i=0;i<count;i++){let a=i*2.399+variant*.7,len=.56+r()*.48,y=1.25+r()*.75,x=Math.cos(a)*len,z=Math.sin(a)*len,end=[x,y+.68,z];trunk.push(cyl([0,y,0],end,.085,.023,near?7:4));if(near)for(let j=0;j<2;j++){let a2=a+(j?-.75:.75);trunk.push(cyl(end,[x+Math.cos(a2)*.38,end[1]+.31,z+Math.sin(a2)*.38],.035,.010,5))}
    let nc=near?7:3;for(let j=0;j<nc;j++){let t=j*2.399,a2=a+t,rr=.15+r()*.43;crowns.push(card(x+Math.cos(a2)*rr,end[1]+.16+r()*.54,z+Math.sin(a2)*rr,.95+r()*.61,.80+r()*.61,(r()-.5)*2.4,r()*6.283,(r()-.5)*1.1))}}
   for(let j=0;j<(near?16:6);j++){let a=j*2.399,rr=r()*.75;crowns.push(card(Math.cos(a)*rr,height+.23+r()*.55,Math.sin(a)*rr,1.12+r()*.52,.95+r()*.55,(r()-.5)*2.6,a,r()*.6))}
   if(near)for(let j=0;j<6;j++){let a=j*1.047;trunk.push(cyl([Math.cos(a)*.38,-.04,Math.sin(a)*.38],[0,.28,0],.035,.11,6))}
   define('oak',variant,level,trunk,bark);define('oak',variant,level,crowns,leaf);
   let pt=[cyl([0,-.07,0],[0,3.55,0],.16,.045,near?8:5)],pc=[];
   for(let j=0;j<(near?7:5);j++){let y=.85+j*.41,rad=(1.03-j*.112)*(1+variant*.04);for(let i=0;i<(near?8:5);i++){let a=i*Math.PI*2/(near?8:5)+j*.66,x=Math.cos(a)*rad,z=Math.sin(a)*rad; if(near)pt.push(cyl([0,y+.23,0],[x,y-.08,z],.043,.009,5));for(let l=0;l<(near?3:2);l++){let f=.45+l*.25;pc.push(card(x*f,y+.12+(l%2)*.14,z*f,.68*(1-j*.07),.74*(1-j*.055),Math.PI*.22,a+Math.PI*.5,(l-.8)*.35))}}}
   for(let j=0;j<4;j++)pc.push(card(0,3.38+j*.12,0,.52-j*.09,.69,0,j*Math.PI/2,0));
   define('pine',variant,level,pt,bark);define('pine',variant,level,pc,needle);
   let bs=[];for(let j=0;j<(near?15:6);j++){let a=j*2.399,rr=r()*.37;bs.push(card(Math.cos(a)*rr,.25+r()*.27,Math.sin(a)*rr,.55+r()*.33,.48+r()*.25,(r()-.5)*2.8,a,r()*.8))}define('bush',variant,level,bs,leaf);
   define('rock',variant,level,[ball(0,0,0,1,1,1,near?2:1,variant*9)],rock)
  }
  let grass=[],fern=[],reed=[],flowers=[],centres=[],stems=[],pebbles=[],mush=[],mushCap=[];
  // Narrow, curved tapered blades with several segments, not triangular spikes.
  for(let j=0;j<12;j++){let a=j*2.399+variant,r=.025+random()*.18,x=Math.cos(a)*r,z=Math.sin(a)*r,h=(.15+random()*.19)*(variant===2?2.65:variant===1?1.50:.80),length=.07+random()*.12,w=.008+random()*.012,ps=[],uv=[];
   const row=t=>{let bend=length*t*t,xx=x+Math.cos(a)*bend,zz=z+Math.sin(a)*bend,yy=h*(t-.15*t*t),ww=w*(1-t)*(.7+.3*Math.sin(t*Math.PI));return [[xx-Math.sin(a)*ww,yy,zz+Math.cos(a)*ww],[xx+Math.sin(a)*ww,yy,zz-Math.cos(a)*ww]]};
   for(let k=0;k<4;k++){let A=row(k/4),B=row((k+1)/4);for(let p of [A[0],A[1],B[1],A[0],B[1],B[0]])ps.push(...p);uv.push(0,k/4,1,k/4,1,(k+1)/4,0,k/4,1,(k+1)/4,0,(k+1)/4)}
   let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(ps,3));g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));g.computeVertexNormals();grass.push(g)
  }
  for(let j=0;j<6;j++){let a=j*1.047+variant*.5,dx=Math.cos(a),dz=Math.sin(a);for(let k=1;k<=5;k++){let t=k/6,x=dx*t*.50,z=dz*t*.50,y=Math.sin(t*2.3)*.35;for(let side of [-1,1])fern.push(ribbon([x-dx*.09,y-.03,z-dz*.09],[x-dz*side*.08,y+.02,z+dx*side*.08],[x-dz*side*.15+dx*.06,y-.02,z+dx*side*.15+dz*.06],.043*(1-t*.55)))}}
  for(let j=0;j<7;j++){let a=j*2.399,x=Math.cos(a)*.12,z=Math.sin(a)*.12,h=.5+random()*.37;reed.push(ribbon([x,0,z],[x+Math.cos(a)*.06,h*.55,z+Math.sin(a)*.06],[x+Math.cos(a)*.17,h,z+Math.sin(a)*.17],.035));if(j%3===0)reed.push(cyl([x,0,z],[x+.035,h,z],.014,.011,4),cyl([x+.035,h-.08,z],[x+.035,h+.03,z],.033,.029,5))}
  for(let j=0;j<4;j++){let a=j*2.399+variant,x=Math.cos(a)*.12,z=Math.sin(a)*.12,h=.15+random()*.17;stems.push(cyl([x,0,z],[x+.025,h,z],.007,.005,5));for(let l=0;l<2;l++)stems.push(ribbon([x,.04+l*.04,z],[x+Math.cos(a+l)*.04,.07+l*.04,z+Math.sin(a+l)*.04],[x+Math.cos(a+l)*.075,.09+l*.04,z+Math.sin(a+l)*.075],.027));
   let count=variant===1?5:9;for(let k=0;k<count;k++){let a2=k*6.283185/count,rx=Math.cos(a2)*.027,rz=Math.sin(a2)*.027;let g=new T.SphereGeometry(1,6,3);g.scale(.027,.009,.012);g.rotateY(-a2);g.rotateZ(.10);g.translate(x+.025+rx,h,z+rz);flowers.push(g)}
   centres.push(ball(x+.025,h+.009,z,.016,.010,.016,0,j))
  }
  for(let j=0;j<5;j++){let a=j*2.399,rr=.1+random()*.13;pebbles.push(ball(Math.cos(a)*rr,.035,Math.sin(a)*rr,.05+random()*.08,.045+random()*.05,.06+random()*.05,0,j+variant))}
  for(let j=0;j<3;j++){let a=j*2.399,x=Math.cos(a)*.13,z=Math.sin(a)*.13,h=.09+random()*.12;mush.push(cyl([x,0,z],[x,h,z],.027,.023,6));mushCap.push(ball(x,h,z,.075,.037,.075,1,j))}
  define('grass',variant,'near',grass,plant);define('fern',variant,'near',fern,plant);define('reed',variant,'near',reed,plant);define('flowers',variant,'near',stems,plant);define('flowers',variant,'near',flowers,petal);define('flowers',variant,'near',centres,flowerCentre);define('pebbles',variant,'near',pebbles,rock);define('mushrooms',variant,'near',mush,cutwood);define('mushrooms',variant,'near',mushCap,pot);
 }
 // Environment story props. Geometry is deliberately compact and non-blocking.
 for(let v=0;v<3;v++){
  define('log',v,'near',[cyl([-.48,.16,0],[.48,.13,.06],.15,.12,10),cyl([.48,.13,.06],[.49,.13,.06],.11,.11,10)],bark);
  define('log',v,'near',[cyl([.487,.13,.06],[.50,.13,.06],.108,.108,10)],cutwood);
  define('stump',v,'near',[cyl([0,-.03,0],[.03,.30,0],.21,.16,9),...Array.from({length:5},(_,i)=>{let a=i*1.257;return cyl([Math.cos(a)*.30,-.015,Math.sin(a)*.30],[0,.13,0],.036,.10,5)})],bark);define('stump',v,'near',[cyl([.03,.295,0],[.03,.312,0],.155,.155,9)],cutwood);
  let pile=[],ends=[];for(let j=0;j<5;j++){let y=.10+Math.floor(j/3)*.16,z=(j%3-.9)*.13,x=.26+(j%2)*.025;pile.push(cyl([-x,y,z],[x,y,z],.075,.07,9));for(let side of [-1,1])ends.push(cyl([side*x,y,z],[side*(x+.004),y,z],.064,.064,10))}define('woodpile',v,'near',pile,bark);define('woodpile',v,'near',ends,cutwood);
  define('barrel',v,'near',[cyl([0,.01,0],[0,.40,0],.19,.20,10)],wood);define('barrel',v,'near',[cyl([0,.08,0],[0,.11,0],.204,.204,10),cyl([0,.30,0],[0,.33,0],.207,.207,10)],mat('#555b57'));
  define('planter',v,'near',[box(0,.12,0,.53,.24,.31),box(0,.245,0,.56,.05,.34)],wood);define('planter',v,'near',[card(0,.39,0,.55,.44,0,0,0),card(0,.39,0,.55,.44,0,Math.PI*.5,0)],leaf);
  define('hay',v,'near',[box(0,.20,0,.51,.40,.37)],hay);define('hay',v,'near',[box(-.12,.20,0,.025,.41,.38),box(.12,.20,0,.025,.41,.38)],wood);
  define('fence',v,'near',[box(-.37,.19,0,.07,.38,.07),box(.37,.19,0,.07,.38,.07),box(0,.17,0,.82,.055,.05),box(0,.31,0,.82,.055,.05)],wood);
  define('sign',v,'near',[box(0,.35,0,.065,.70,.065),box(0,.60,0,.40,.19,.055)],wood);
  let crop=[];for(let i=0;i<5;i++)for(let j=0;j<3;j++){let x=(i-2)*.13,z=(j-1)*.14;crop.push(ribbon([x,0,z],[x+.03,.20,z],[x+.07,.38,z+.04],.032));crop.push(ball(x+.07,.38,z+.04,.025,.06,.025,0,i+j))}define('crop',v,'near',crop,hay)
 }
 // Small objects merge into one template per material. Short grass has a cheap far template.
 for(let v=0;v<3;v++){
  let far=[];for(let j=0;j<4;j++){let a=j*2.399+v,h=v===0?.14:v===1?.26:.46;far.push(ribbon([Math.cos(a)*.06,0,Math.sin(a)*.06],[Math.cos(a)*.09,h*.55,Math.sin(a)*.09],[Math.cos(a)*.13,h,Math.sin(a)*.13],.023))}
  define('grass',v,'far',far,plant);
 }
 let clover=[],litter=[],twigs=[],straws=[],shells=[],micro=[],moss=[],slag=[],shavings=[],setts=[],cones=[],roots=[],pottery=[],feathers=[];
 for(let j=0;j<4;j++){let a=j*2.399,x=Math.cos(a)*.09,z=Math.sin(a)*.09;
  for(let i=0;i<3;i++){let b=i*2.094+a;clover.push(ball(x+Math.cos(b)*.035,.035,z+Math.sin(b)*.035,.037,.009,.027,0,i+j))}
  litter.push(card(x,.013+j*.003,z,.11,.056,-Math.PI/2,a,.13));twigs.push(cyl([x-.07,.014,z],[x+.07,.02,z+.07],.009,.004,4));
  straws.push(cyl([x-.085,.013,z],[x+.09,.018,z+.035],.004,.003,3));shells.push(ball(x,.022,z,.045,.02,.031,0,j));
  micro.push(ball(x,.017,z,.04,.019,.035,0,j));moss.push(ball(x,.012,z,.065,.016,.047,0,j));
  slag.push(ball(x,.022,z,.036,.027,.039,0,j));shavings.push(card(x,.02,z,.11,.024,-Math.PI/2,a,.28));
  setts.push(ball(x,.014,z,.067,.028,.064,0,j));cones.push(ball(x,.032,z,.030,.038,.058,0,j));
  roots.push(cyl([x-.13,.014,z-.035],[x+.13,.038,z+.03],.019,.008,5));
  pottery.push(card(x,.018,z,.058,.045,-Math.PI/2,a,.30));feathers.push(card(x,.015,z,.08,.026,-Math.PI/2,a,.20));
 }
 for(let [k,g,m] of [['clover',clover,plant],['litter',litter,leafLitter],['twig',twigs,twigMat],['straw',straws,hay],['shell',shells,shellMat],['microstone',micro,rock],['moss',moss,mossMat],['slag',slag,slagMat],['shavings',shavings,cutwood],['setts',setts,rock],['cone',cones,bark],['root',roots,bark],['pottery',pottery,pot],['feather',feathers,shellMat]])define(k,0,'near',g,m);
 const detail=plan(o),all=[...o.records.map(p=>({...p,region:biome(o.gateFor(p.x,p.z)),angle:p.kind==='rock'?(p.variant||0):random()*6.283,tint:random(),variant:Math.abs(Math.round(p.x*17+p.z*31))%3})),...detail.points];
 const groups=new Map(),size=22;
 for(let p of all){if(!['oak','pine','rock','bush','sapling','grass','flowers'].includes(p.kind))p.variant=0;let cx=Math.floor(p.x/size),cz=Math.floor(p.z/size),key=[cx,cz,p.kind,p.variant].join(':');if(!groups.has(key))groups.set(key,{cx,cz,kind:p.kind,variant:p.variant,points:[]});groups.get(key).points.push(p)}
 // Pool one instanced draw per reusable geometry/material instead of one per chunk.
 // Chunk lists are culled on CPU; only visible matrices are copied into GPU buffers.
 const pools=new Map(),capacities=new Map();
 for(let g of groups.values()){g.big=['oak','pine','rock','bush','sapling'].includes(g.kind);let key=g.kind+':'+g.variant;capacities.set(key,(capacities.get(key)||0)+g.points.length);batches.push(g)}
 function getPool(g,level){let key=g.kind+':'+g.variant+':'+level;if(pools.has(key))return pools.get(key);let defs=parts.get((g.kind==='sapling'?'oak':g.kind)+':'+g.variant+':'+level)||[],capacity=capacities.get(g.kind+':'+g.variant),pool={meshes:[],count:0};
  for(let def of defs){let m=new T.InstancedMesh(def.g,def.m,capacity);m.instanceMatrix.setUsage(T.DynamicDrawUsage);m.count=0;m.frustumCulled=false;m.castShadow=['oak','pine','rock'].includes(g.kind);m.receiveShadow=true;m.visible=false;scene.add(m);pool.meshes.push({m,def})}pools.set(key,pool);return pool
 }
 const month=new Date().getMonth();
 function tintFor(p,def){let pal=window.irlArt67?.profiles[p.region]?.plants||PALETTES[p.region]||PALETTES.default,kind=p.kind;
  if(def.m===plant||def.m===leaf||def.m===needle){color.set(pal[Math.floor(p.tint*pal.length)%pal.length]);if(kind==='pine')color.lerp(new T.Color('#456b52'),.55);if(kind==='reed')color.lerp(new T.Color('#a7a25b'),.35);color.multiplyScalar(.94+p.tint*.18);if((month===9||month===10)&&['oak','sapling','bush'].includes(kind))color.lerp(new T.Color('#b08d54'),.23);if(month===11||month<2)color.lerp(new T.Color('#819178'),.13)}
  else if(def.m===petal)color.set(['#e4d7a4','#b5a2cf','#dfb5b6','#e0cc7f'][Math.floor(p.tint*4)%4]);else if(def.m===rock)color.set(['#a4a59a','#929b8b','#b0aa99'][p.variant%3]);else color.setRGB(.82+p.tint*.18,.82+p.tint*.18,.82+p.tint*.18);return color
 }
 for(let p of all){temp.position.set(p.x,p.y,p.z);temp.rotation.set(p.kind==='rock'?(p.tint-.5)*.25:0,p.angle||0,p.kind==='rock'?(p.tint-.5)*.15:0);temp.scale.set(p.sx,p.sy,p.sz);temp.updateMatrix();p.matrix=temp.matrix.clone()}
 for(let g of batches){getPool(g,'near');if(g.big||g.kind==='grass')getPool(g,'far')}
 // Photograph-based terrain textures; update materials only once after local asset load.
 const blank=new T.DataTexture(new Uint8Array([128,128,128,255]),1,1);blank.needsUpdate=true;owned.push(blank);
 const ground={grass:{value:blank},forest:{value:blank},litter:{value:blank},rock:{value:blank},rockReady:{value:0},ready:{value:new T.Vector3()}},loaded=new Set();
 async function loadPhotos(){try{let r=await fetch('./assets/nature/manifest.json');if(!r.ok)return;let list=(await r.json()).textures||[],loader=new T.TextureLoader();
  const valid=s=>typeof s==='string'&&/^[a-z0-9_]+\.(jpg|png)$/.test(s);
  function tex(file,srgb){return new Promise((resolve,reject)=>{if(!valid(file))return reject(Error('Invalid texture path'));loader.load('./assets/nature/'+file,t=>{t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=4;t.colorSpace=srgb?T.SRGBColorSpace:T.NoColorSpace;owned.push(t);resolve(t)},undefined,reject)})}
  await Promise.allSettled(list.map(async a=>{let t=await tex(a.diff,a.tile===2||a.tile===3);if(a.tile===0){ground.grass.value=t;ground.ready.value.x=1}else if(a.tile===1){ground.forest.value=t;ground.ready.value.y=1}else if(a.tile===4){ground.litter.value=t;ground.ready.value.z=1}else if(a.tile===2||a.tile===3){let m=a.tile===2?bark:rock;if(a.tile===3){ground.rock.value=t;ground.rockReady.value=1}m.map=t;m.color.set(0xffffff);m.needsUpdate=true;if(valid(a.disp)){try{m.bumpMap=await tex(a.disp,false);m.bumpScale=a.tile===2?.055:.035;m.needsUpdate=true}catch{}}}loaded.add(a.asset);o.invalidate()}))
 }catch(e){console.warn('Nature photo fallback',e)}}
 // Optional scanned hero props: a bounded number only, so dense scenery stays inexpensive.
 const scanMeshes=new Map(),scanLoaded=[];
 async function loadScans(){try{
  let r=await fetch('./assets/nature/models/manifest.json');if(!r.ok)return;let list=(await r.json()).models||[];if(!list.length)return;
  const {GLTFLoader}=await import('./vendor/GLTFLoader-r160.js');let loader=new GLTFLoader();
  for(let info of list){if(!['rock','stump'].includes(info.kind)||!/^[a-z0-9_]+\/model\.gltf$/.test(info.path))continue;try{
   let gltf=await loader.loadAsync('./assets/nature/models/'+info.path);gltf.scene.updateMatrixWorld(true);let candidates=[];
   gltf.scene.traverse(m=>{if(!m.isMesh||!m.geometry?.attributes.position||m.isSkinnedMesh)return;let triangles=(m.geometry.index?.count||m.geometry.attributes.position.count)/3;if(triangles>=40&&triangles<=(info.kind==='stump'?45000:36000))candidates.push({m,triangles})});candidates.sort((a,b)=>b.triangles-a.triangles);if(!candidates.length)continue;
   let m=candidates[0].m,g=m.geometry.clone();g.applyMatrix4(m.matrixWorld);g.computeBoundingBox();let bounds=g.boundingBox,size=bounds.getSize(V()),center=bounds.getCenter(V());if(Math.min(size.x,size.y,size.z)<.001){g.dispose();continue}
   if(info.kind==='rock'){g.translate(-center.x,-center.y,-center.z);g.scale(2/size.x,2/size.y,2/size.z)}else{g.translate(-center.x,-bounds.min.y,-center.z);g.scale(.56/size.x,.34/size.y,.56/size.z)}
   g.computeBoundingSphere();let material=Array.isArray(m.material)?m.material.map(x=>x.clone()):m.material.clone();let inst=new T.InstancedMesh(g,material,2);inst.instanceMatrix.setUsage(T.DynamicDrawUsage);inst.count=0;inst.visible=false;inst.frustumCulled=false;inst.receiveShadow=true;inst.castShadow=false;scene.add(inst);scanMeshes.set(info.kind,inst);scanLoaded.push(info.asset);lastX=Infinity;o.invalidate()
  }catch(e){console.warn('Scanned nature asset fallback',info.asset,e)}}
 }catch(e){console.warn('Scanned nature asset fallback',e)}}
 let lastX=Infinity,lastZ=Infinity,lastMode='',lastInside=null,lastUpdate=-1000,visible=0,instances=0;
 let lastDensity67=-1;function update(x,z,inside,mode,time,reduce,weather,speed=9,bearing=235,density=1){playerWind.value.set(inside||reduce?1000:x,inside||reduce?1000:z);wind.value=reduce?0:time;gust.value=reduce?0:.24+clamp(speed/22,0,1.6);direction.value.set(-Math.sin(bearing*Math.PI/180),Math.cos(bearing*Math.PI/180));bark.roughness=.91-clamp(Number(weather)||0,0,1)*.16;rock.roughness=.94-clamp(Number(weather)||0,0,1)*.20;if(lastInside===inside&&lastMode===mode&&lastDensity67===density&&Math.hypot(x-lastX,z-lastZ)<1.6)return;lastDensity67=density;
  lastX=x;lastZ=z;lastMode=mode;lastInside=inside;visible=0;instances=0;let high=mode==='high';for(let pool of pools.values())pool.count=0;let hero=new Set();for(let [kind,m] of scanMeshes){let chosen=high&&!inside?all.filter(p=>p.kind===kind&&Math.hypot(p.x-x,p.z-z)<9).sort((a,b)=>Math.hypot(a.x-x,a.z-z)-Math.hypot(b.x-x,b.z-z)).slice(0,1):[];m.count=chosen.length;m.visible=!!chosen.length;for(let i=0;i<chosen.length;i++){let p=chosen[i];m.setMatrixAt(i,p.matrix);hero.add(p)}if(chosen.length){m.instanceMatrix.needsUpdate=true;visible++;instances+=chosen.length}}
  if(!inside)for(let b of batches){let dx=Math.max(0,Math.abs(x-(b.cx+.5)*size)-size*.5),dz=Math.max(0,Math.abs(z-(b.cz+.5)*size)-size*.5),distance=Math.hypot(dx,dz);if(distance>(b.big?high?57:43:high?32:22))continue;
   for(let p of b.points){if(hero.has(p)||!b.big&&p.tint>density)continue;let d=Math.hypot(p.x-x,p.z-z),limit=b.big?(high?55:42):p.kind==='grass'?(high?31:21):['clover','litter','twig','straw','shell','microstone','moss','slag','shavings','setts','cone','root','pottery','feather'].includes(p.kind)?(high?11:7):(high?25:17);if(d>limit)continue;let level=(b.big&&d>(high?23:15)||b.kind==='grass'&&d>(high?12:8))?'far':'near',pool=getPool(b,level),i=pool.count++;instances++;for(let {m,def} of pool.meshes){m.setMatrixAt(i,p.matrix);m.setColorAt(i,tintFor(p,def))}}
  }
  for(let pool of pools.values())for(let {m} of pool.meshes){m.count=pool.count;m.visible=pool.count>0;if(m.visible){visible++;m.instanceMatrix.needsUpdate=true;if(m.instanceColor)m.instanceColor.needsUpdate=true}}
 }
 function status(){return {replaced:o.records.length,decorations:detail.points.length,byType:detail.counts,biomes:detail.regions,templates:parts.size,batches:pools.size,spatialChunks:batches.length,visibleBatches:visible,visibleInstances:instances,photoTextures:[...loaded],scannedModels:[...scanLoaded],lod:true}}
 return {update,loadPhotos:()=>Promise.allSettled([loadPhotos(),loadScans()]),ground,status,skip:new Map(o.records.map(p=>[p.start,p.end]))}
};
})();
