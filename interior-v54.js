/* Eldervale v54: independent, validated interior floors and detailed modular furnishings. */
(function(){
'use strict';
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),hash=s=>{let h=2166136261;for(let c of String(s)){h^=c.charCodeAt(0);h=Math.imul(h,16777619)}return h>>>0};
const random=s=>()=>{s=(Math.imul(s,1664525)+1013904223)>>>0;return s/4294967296};
const themes={
 home:['Cottage','living room','bedroom','pantry','wood','bed,chest,hearth,table,shelf'],
 'player-home':['Your cottage','living room','study','trophy gallery','wood','hearth,table,bed,desk,shelf,trophy'],
 inn:['Tavern','drinking hall','kitchen','pantry','wood','bar,table,bench,hearth,oven,barrel'],
 kitchen:['Kitchen','cooking hall','pantry','recipe room','tile','oven,table,bar,shelf,barrel'],
 library:['Library','reading hall','archive','study','wood','books,desk,globe,chair'],
 tower:['Tower','study','archive','observatory','stone','books,desk,globe,telescope'],
 arcane:['Arcane hall','ritual hall','archive','study','tile','altar,books,lab,globe'],
 observatory:['Observatory','chart hall','instrument room','archive','stone','telescope,globe,desk,books'],
 forge:['Forge','smithy','coal store','tool room','stone','forge,anvil,workbench,barrel,tools'],
 workshop:['Workshop','workshop','timber store','finishing room','wood','workbench,tools,shelf,chest'],
 brick:['Brickwright','assembly hall','brick storage','design room','tile','workbench,brick,tools,desk'],
 keep:['Keep','great hall','armoury','guard room','stone','trophy,table,bench,hearth,tools'],
 herbal:['Herbalist','apothecary','drying room','garden room','tile','herbs,lab,shelf,table'],
 glasshouse:['Glasshouse','growing hall','potting room','seed store','tile','herbs,planter,workbench,shelf'],
 infirmary:['Infirmary','consultation hall','patient ward','dispensary','tile','bed,lab,screen,desk,shelf'],
 music:['Music hall','recital hall','practice room','instrument store','wood','stage,harp,piano,bench,desk'],
 musicroom:['Music room','recital hall','practice room','instrument store','wood','stage,harp,piano,bench,desk'],
 clothier:['Clothier','fitting hall','sewing room','fabric store','wood','loom,mannequin,workbench,shelf'],
 detective:['Detective agency','investigation hall','archive','evidence store','wood','evidence,desk,books,chest'],
 post:['Post office','sorting hall','parcel store','writing room','wood','post,desk,chest,shelf'],
 museum:['Museum','exhibition hall','gallery','conservation room','tile','display,trophy,globe,bench'],
 laboratory:['Laboratory','experiment hall','specimen room','archive','stone','lab,workbench,books,display'],
 salvage:['Salvage workshop','sorting hall','restoration room','storage','stone','workbench,chest,tools,display'],
 maproom:['Cartography hall','map hall','chart archive','survey room','wood','map,globe,desk,books'],
 shrine:['Shrine','sanctuary','quiet alcove','reliquary','tile','altar,bench,display,books'],
 aviary:['Aviary','bird hall','feed store','observation room','wood','cage,desk,shelf,herbs'],
 kite:['Kite workshop','assembly hall','fabric room','design room','wood','kite,workbench,loom,shelf'],
 guild:['Guild hall','meeting hall','trophy room','training room','stone','table,trophy,bench,tools']
};
const size={home:[6.5,6.1,1],'player-home':[12,10,3],inn:[14,11,3],library:[12,10,2],museum:[14,10,2],keep:[17,13,3],guild:[15,12,2],tower:[9,8,2],observatory:[11,9,2],arcane:[11,9,2],forge:[10,8,1],workshop:[10,8,1],brick:[9,8,1],herbal:[10,8,1],glasshouse:[11,9,1],infirmary:[11,9,2],music:[12,10,2],musicroom:[11,9,2],shrine:[11,9,1],laboratory:[11,9,2]};
const spec={
 table:[1.55,.88,'Dining table','inspect'],desk:[1.48,.65,'Writing desk','journal'],map:[1.9,1.05,'Map table','journal'],books:[1.72,.47,'Bookcase','journal'],shelf:[1.42,.45,'Storage shelves','inspect'],chair:[.5,.5,'Chair','rest'],bench:[1.48,.48,'Bench','rest'],bed:[1.12,1.83,'Bed','rest'],chest:[.98,.57,'Chest','inspect'],hearth:[1.65,.66,'Fireplace','rest'],forge:[1.65,.77,'Forge furnace','inspect'],oven:[1.3,.77,'Bread oven','inspect'],bar:[2.15,.68,'Counter','tavern'],barrel:[.63,.63,'Cask','inspect'],anvil:[1.08,.62,'Anvil','inspect'],workbench:[1.7,.76,'Workbench','quest'],tools:[1.38,.40,'Tool rack','inspect'],brick:[.88,.75,'Brick samples','inspect'],lab:[1.6,.69,'Specimen bench','quest'],herbs:[1.44,.55,'Herb drying rack','inspect'],planter:[1.42,.6,'Planter','inspect'],screen:[1.2,.22,'Privacy screen','inspect'],stage:[2.4,1.2,'Stage','quest'],harp:[.8,.72,'Harp','quest'],piano:[1.35,.72,'Keyboard','quest'],loom:[1.36,.74,'Loom','quest'],mannequin:[.56,.56,'Dress form','inspect'],evidence:[1.53,.39,'Evidence board','journal'],post:[1.7,.52,'Letter sorting rack','quest'],display:[1.28,.68,'Exhibition case','inspect'],trophy:[1.52,.52,'Trophy cabinet','trophies'],globe:[.65,.65,'Celestial globe','inspect'],telescope:[1.15,.78,'Telescope','sky'],altar:[1.6,.74,'Altar','inspect'],cage:[.84,.7,'Aviary cage','inspect'],kite:[1.35,.46,'Kite display','inspect']
};
const secretText={inn:'A fox is carved beneath the old counter. The fig leaf beside it marks the original keeper’s favourite seat.',library:'A pressed leaf marks a manuscript left by an earlier scholar.',forge:'The maker stamped a tiny alder leaf into the first anvil.',detective:'A sealed note lists three objects which have gone missing from the village.',museum:'The oldest catalogue has a second date written in a different hand.',observatory:'A star chart marks a constellation that does not appear on the newer charts.','player-home':'A tiny inscription beneath a shelf records the cottage’s first owner.'};
function bounds(r){const t=themes[r.type]||['Hall','main hall','study','storeroom','wood','desk,shelf,table,chest'];let a=size[r.type]||[9,7.6,1];let w=Math.max(a[0],r.w*1.6),d=Math.max(a[1],r.d*1.6);if(r.type==='home'){w=Math.min(9,w);d=Math.min(8,d)}return {w:Math.min(22,w),d:Math.min(18,d),floors:a[2],theme:t}}
function allowed(p,x,z,pad=.18){if(!Number.isFinite(x+z)||Math.abs(x)>p.w/2-.20-pad||Math.abs(z)>p.d/2-.20-pad)return false;return !p.blocks.some(b=>Math.abs(x-b.x)<b.w/2+pad&&Math.abs(z-b.z)<b.d/2+pad)&&!(p.doors||[]).some(a=>!a.open&&Math.abs(x-a.x)<a.w/2+pad&&Math.abs(z-a.z)<.07+pad)}
function nav(p){let step=.24,W=Math.ceil(p.w/step),D=Math.ceil(p.d/step),ox=-p.w/2,oz=-p.d/2,ix=x=>clamp(Math.round((x-ox)/step),0,W-1),iz=z=>clamp(Math.round((z-oz)/step),0,D-1),idx=(i,j)=>j*W+i,seen=new Uint8Array(W*D),q=[],at=(i,j)=>[ox+i*step,oz+j*step],si=ix(p.spawn.x),sj=iz(p.spawn.z);if(!allowed(p,...at(si,sj)))return {count:0,reachable:()=>false};q.push(idx(si,sj));seen[q[0]]=1;for(let k=0;k<q.length;k++){let i=q[k]%W,j=q[k]/W|0;for(let [di,dj] of [[1,0],[-1,0],[0,1],[0,-1]]){let a=i+di,b=j+dj,c=idx(a,b);if(a<0||b<0||a>=W||b>=D||seen[c]||!allowed(p,...at(a,b)))continue;seen[c]=1;q.push(c)}}return {count:q.length,reachable:(x,z)=>{let i=ix(x),j=iz(z);for(let di=-1;di<=1;di++)for(let dj=-1;dj<=1;dj++)if(i+di>=0&&i+di<W&&j+dj>=0&&j+dj<D&&seen[idx(i+di,j+dj)]&&allowed(p,x,z))return true;return false}}}
function plan(r,f=0,progress=0,home={}){
 const b=bounds(r),{w,d,theme:t}=b,rand=random(hash(r.id+'|'+f)),p={w,d,f,levels:b.floors,theme:t[0],name:f===0?t[1]:f===1?(r.type==='inn'?'Guest chambers':r.type==='player-home'?'Bedroom and armoury':'Upper gallery'):(r.type==='inn'?'Cellar':r.type==='player-home'?'Personal workshop':'Lower vault'),material:f===2?'stone':t[4],blocks:[],walls:[],doors:[],items:[],spots:[],lights:[],rooms:[],spawn:{x:0,z:d/2-.8},npc:{x:0,z:.67},progress,home};
 const addWall=(x,z,a,c)=>{if(a<.03||c<.03)return;p.walls.push({x,z,w:a,d:c});p.blocks.push({x,z,w:a,d:c,wall:true})};
 const small=w<8;
 const back=-d*(r.type==='inn'||r.type==='museum'||r.type==='music'||r.type==='keep'?.16:r.type==='infirmary'||r.type==='player-home'?.025:.06),doorWidth=r.type==='museum'||r.type==='inn'?1.65:1.30,doorX=w*.25;
 if(!small){for(let [lo,hi] of [[-w/2,-doorX-doorWidth/2],[-doorX+doorWidth/2,doorX-doorWidth/2],[doorX+doorWidth/2,w/2]])addWall((lo+hi)/2,back,hi-lo,.14);addWall(0,(-d/2+back)/2,.14,back+d/2)}
 else{let zz=-d*.13;addWall(-w*.26,zz,w*.48,.13)}
 if(!small)for(let side of [-1,1]){let x=side*doorX,z=back,door={x,z,w:doorWidth,open:true,id:p.doors.length};p.doors.push(door);for(let n of [-1,1])p.spots.push({x,z:z+n*.54,label:'Interior door',action:'door',door:door.id})}
 p.rooms=[{name:f===0?t[1]:p.name,x:0,z:d*.22},{name:f===0?t[2]:r.type==='inn'?'Private room':'Study',x:-w*.25,z:-d*.24},{name:f===0?t[3]:r.type==='inn'?'Storage':'Archive',x:w*.25,z:-d*.24}];
 if(b.floors>1){
  const stair=(lower,up)=>{let x=(lower%2? -1:1)*(w/2-1.05),bottom=d/2-.82,top=bottom-2.65,z=(bottom+top)/2;
   let a={x,z,bottom,top,w:1.06,up,target:up?lower+1:lower};
   for(let side of [-1,1])p.blocks.push({x:x+side*.58,z,w:.08,d:bottom-top,rail:true});
   const end=up?top-.08:bottom+.08;p.blocks.push({x,z:end,w:1.10,d:.07,rail:true,stop:true});
   p.spots.push({x,z:up?top+.32:bottom-.32,label:up?'Ascend to '+(lower===0&&r.type==='inn'?'guest chambers':lower===0?'upper floor':'next level'):'Descend to '+(lower===0?'ground floor':'previous level'),action:'floor',target:a.target,stair:true});return a};
  if(f<b.floors-1)p.stair=stair(f,true);
  if(f>0)p.down=stair(f-1,false);
 }
 const nearReserved=(x,z,a,c)=>[p.spawn,p.npc,...p.spots].some(s=>Math.abs(s.x-x)<a/2+.63&&Math.abs(s.z-z)<c/2+.63)||p.doors.some(s=>Math.abs(x-s.x)<a/2+s.w/2+.24&&Math.abs(z-s.z)<c/2+.70)||[p.stair,p.down].filter(Boolean).some(s=>Math.abs(x-s.x)<a/2+.76&&Math.abs(z-s.z)<c/2+1.62);
 function place(kind,x,z,turn=false,extra={}){
  const q=spec[kind];if(!q)return false;let [a,c,label,action]=q;if(turn)[a,c]=[c,a];if(Math.abs(x)+a/2> w/2-.23||Math.abs(z)+c/2>d/2-.23||nearReserved(x,z,a,c)||p.blocks.some(b=>Math.abs(x-b.x)<(a+b.w)/2+.12&&Math.abs(z-b.z)<(c+b.d)/2+.12))return false;
  // Do not block the central aisle or rear door approach.
  if(Math.abs(x)<a/2+.67&&z>back-.7)return false;
  let item={kind,x,z,w:a,d:c,turn,label,action,variant:Math.floor(rand()*4),...extra},block={x,z,w:a,d:c};
  p.blocks.push(block);let choices=[[x,z+c/2+.44],[x,z-c/2-.44],[x+a/2+.44,z],[x-a/2-.44,z]],safe=nav(p);
  let loc=choices.find(([u,v])=>safe.reachable(u,v));if(!loc||!safe.reachable(p.npc.x,p.npc.z)||p.spots.some(s=>!safe.reachable(s.x,s.z))){p.blocks.pop();return false}
  p.items.push(item);p.spots.push({x:loc[0],z:loc[1],label,action,item});return true
 }
 const list=(f===0?t[5]:f===2?(r.type==='inn'?'barrel,barrel,chest,table,barrel':r.type==='player-home'?'workbench,trophy,chest,tools,desk':'chest,trophy,display,books'):(r.type==='inn'?'bed,bed,chest,desk,table,hearth':r.type==='player-home'?'bed,trophy,books,desk,chest,hearth':t[5]+',desk,chest')).split(',');
 const candidates=[];
 for(let side of [-1,1]){
  for(let z of [-d/2+.68,-d*.28,d*.09,d*.30])candidates.push([side*(w/2-.75),z,true]);
  for(let z of [-d/2+.72,-d*.27,d*.15,d*.36])candidates.push([side*w*.26,z,false]);
 }
 for(let z of [-d/2+.75,d*.13,d*.32])for(let x of [-w*.32,w*.32,-w*.20,w*.20])candidates.push([x,z,false]);
 let used=0;for(let i=0;i<list.length+(small?1:3);i++){let kind=list[i%list.length],start=(i*5+Math.floor(rand()*3))%candidates.length;for(let j=0;j<candidates.length;j++){let [x,z,turn]=candidates[(start+j)%candidates.length];if(place(kind,x,z,turn)){used++;break}}}
 // Add useful seating and room-specific dressing only if a walking route remains.
 if(!small)for(let [x,z] of [[-w*.24,d*.34],[w*.24,d*.34],[-w*.23,-d*.28],[w*.23,-d*.28]])place('chair',x,z);
 if(r.type==='player-home')for(let [kind,x,z] of [['trophy',-w*.26,-d*.30],['books',w*.26,-d*.30],['desk',w*.26,d*.14]])place(kind,x,z);
 const reach=nav(p);let station=p.spots.find(s=>s.item&&['forge','anvil','workbench','lab','desk','books','bar','map','herbs','piano','loom','post','altar','display'].includes(s.item.kind)&&reach.reachable(s.x,s.z));if(station&&f===0&&r.type!=='home'&&r.type!=='player-home'){let dx=station.item.x-station.x,dz=station.item.z-station.z,L=Math.hypot(dx,dz)||1;let loc=[{x:station.x-dz/L*.46,z:station.z+dx/L*.46},{x:station.x+dz/L*.46,z:station.z-dx/L*.46}].find(a=>reach.reachable(a.x,a.z));if(loc){p.npc=loc;p.activity={x:station.item.x,z:station.item.z,kind:station.item.kind}}}let secretCandidates=[{x:-w*.25,z:-d*.23},{x:w*.25,z:-d*.23},{x:-w*.29,z:d*.25},{x:w*.29,z:d*.25},{x:0,z:d*.18}];let secret=secretCandidates.find(a=>reach.reachable(a.x,a.z)&&!p.spots.some(s=>Math.hypot(s.x-a.x,s.z-a.z)<.55))||{...p.spawn};p.spots.push({...secret,label:'Unusual detail',action:'secret',text:secretText[r.type]||'A tiny '+t[0].toLowerCase()+' maker’s mark survives in the '+p.name.toLowerCase()+'. Someone has carefully preserved the old carving.'});
 p.lights=[{x:-w*.30,z:-d*.30,y:2.35,kind:'window'},{x:w*.30,z:-d*.30,y:2.35,kind:'window'},{x:0,z:d*.19,y:2.55,kind:'chandelier'}];
 for(let a of p.items.filter(i=>['hearth','forge','oven'].includes(i.kind)))p.lights.push({x:a.x,z:a.z,y:.75,kind:'fire'});
 return p
}
function validate(p){let n=nav(p);return {reachable:n.count,spawn:allowed(p,p.spawn.x,p.spawn.z),npc:n.reachable(p.npc.x,p.npc.z),unreachable:p.spots.filter(s=>!n.reachable(s.x,s.z)).map(s=>s.label)}}
function height(p,x,z){for(let s of [p.stair,p.down])if(s&&Math.abs(x-s.x)<.54&&z>=s.top-.02&&z<=s.bottom+.02){let t=clamp((s.bottom-z)/(s.bottom-s.top),0,1);return s.up?3.1*t:3.1*(t-1)}return 0}
function nearest(p,x,z){return p.spots.filter(s=>Math.hypot(x-s.x,z-s.z)<1.02).sort((a,b)=>Math.hypot(x-a.x,z-a.z)-Math.hypot(x-b.x,z-b.z))[0]||null}
const navCache=new WeakMap();function safe(p,x,z){let n=navCache.get(p);if(!n){n=nav(p);navCache.set(p,n)}if(n.reachable(x,z))return {x,z};return {...p.spawn}}
function map(ctx,p,x,z,W,H,heading=0){ctx.save();ctx.fillStyle='#202e2c';ctx.fillRect(0,0,W,H);let sc=Math.min((W-20)/p.w,(H-34)/p.d),X=v=>W/2+v*sc,Z=v=>H/2+v*sc+5;ctx.fillStyle=p.material==='wood'?'#c5ac86':p.material==='tile'?'#c3c0a9':'#a9aea2';ctx.fillRect(X(-p.w/2),Z(-p.d/2),p.w*sc,p.d*sc);ctx.strokeStyle='#615344';ctx.lineWidth=2;ctx.strokeRect(X(-p.w/2),Z(-p.d/2),p.w*sc,p.d*sc);
ctx.strokeStyle='#78644928';ctx.lineWidth=.55;for(let v=-p.w/2+.4;v<p.w/2;v+=.4){ctx.beginPath();ctx.moveTo(X(v),Z(-p.d/2));ctx.lineTo(X(v),Z(p.d/2));ctx.stroke()}if(p.material!=='wood')for(let v=-p.d/2+.7;v<p.d/2;v+=.7){ctx.beginPath();ctx.moveTo(X(-p.w/2),Z(v));ctx.lineTo(X(p.w/2),Z(v));ctx.stroke()}
ctx.fillStyle='#8c6b5c';let rw=Math.min(p.w*.32,3.3),rd=Math.min(p.d*.34,3.4);ctx.fillRect(X(-rw/2),Z(p.d*.18-rd/2),rw*sc,rd*sc);
for(let b of p.walls){ctx.fillStyle='#675442';ctx.fillRect(X(b.x-b.w/2),Z(b.z-b.d/2),b.w*sc,b.d*sc)}for(let a of p.items){let u=X(a.x-a.w/2),v=Z(a.z-a.d/2),w=a.w*sc,h=a.d*sc;ctx.fillStyle='#514d4144';ctx.fillRect(u+1.5,v+2,w,h);ctx.fillStyle=['bed','screen'].includes(a.kind)?'#a27868':['hearth','forge','oven','anvil'].includes(a.kind)?'#777c73':['books','shelf','trophy'].includes(a.kind)?'#7d6346':'#9a805d';ctx.fillRect(u,v,w,h);ctx.strokeStyle='#61513d';ctx.lineWidth=.8;ctx.strokeRect(u,v,w,h);if(a.kind==='bed'){ctx.fillStyle='#e7d9bb';ctx.fillRect(u+1,v+1,w-2,Math.max(2,h*.2))}else if(['books','shelf'].includes(a.kind)){ctx.strokeStyle='#d6c3a2';for(let j=1;j<5;j++){ctx.beginPath();ctx.moveTo(u+w*j/5,v+1);ctx.lineTo(u+w*j/5,v+h-1);ctx.stroke()}}}
for(let a of [p.stair,p.down].filter(Boolean)){let u=X(a.x-.52),v=Z(a.top),w=1.04*sc,h=(a.bottom-a.top)*sc;ctx.fillStyle='#b29565';ctx.fillRect(u,v,w,h);ctx.strokeStyle='#695b43';for(let i=0;i<14;i++){ctx.beginPath();ctx.moveTo(u,v+i*h/14);ctx.lineTo(u+w,v+i*h/14);ctx.stroke()}ctx.fillStyle='#f4db95';ctx.beginPath();ctx.moveTo(u+w/2,v+(a.up?0:h));ctx.lineTo(u+w*.2,v+h*.45);ctx.lineTo(u+w*.8,v+h*.45);ctx.closePath();ctx.fill()}
for(let a of p.doors||[]){ctx.strokeStyle='#604b36';ctx.lineWidth=1.5;ctx.beginPath();ctx.moveTo(X(a.x-a.w/2),Z(a.z));ctx.lineTo(X(a.x-a.w/2+(a.open?0:a.w)),Z(a.z+(a.open?-a.w:0)));ctx.stroke()}
for(let s of p.spots.filter(s=>s.action==='floor')){ctx.fillStyle='#f0d18a';ctx.strokeStyle='#60513c';ctx.fillRect(X(s.x)-3,Z(s.z)-3,6,6);ctx.strokeRect(X(s.x)-3,Z(s.z)-3,6,6)}ctx.fillStyle='#83d2b0';ctx.beginPath();ctx.arc(X(p.npc.x),Z(p.npc.z),3.5,0,Math.PI*2);ctx.fill();
if(Math.abs(x)<p.w/2&&Math.abs(z)<p.d/2){ctx.save();ctx.translate(X(x),Z(z));ctx.rotate(-heading);ctx.fillStyle='#fff5c3';ctx.strokeStyle='#614f34';ctx.beginPath();ctx.moveTo(0,5);ctx.lineTo(-4,-3);ctx.lineTo(4,-3);ctx.closePath();ctx.fill();ctx.stroke();ctx.restore()}ctx.font='bold '+(W>220?12:9)+'px Georgia';ctx.fillStyle='#f0d7a1';ctx.fillText('F'+(p.f+1)+' · '+(W>220?p.name:''),7,13);if(W>220){ctx.font='11px Georgia';ctx.textAlign='center';ctx.strokeStyle='#e2d4b8';ctx.lineWidth=2.5;ctx.fillStyle='#423b2c';for(let r of p.rooms){ctx.strokeText(r.name,X(r.x),Z(r.z));ctx.fillText(r.name,X(r.x),Z(r.z))}}ctx.restore()}
window.irlInteriorPlan={plan,bounds,allowed,validate,nearest,safe,map,height};
window.irlInteriorFactory=function(o){
 const T=o.T,scene=o.scene,cache=new Map(),materials=new Map(),photoMaps=new Map(),scans=new Map(),scanRequests=new Map(),textures=[],lights=[],flames=[],walls=[],ceilings=[];let active=null,group=null,revision=0,scanManifest=null;
 function applyMaps(m,maps){if(!maps?.diff)return;m.map=maps.diff;if(maps.normal){m.normalMap=maps.normal;m.normalScale.set(.48,.48)}if(maps.rough)m.roughnessMap=maps.rough;m.needsUpdate=true}
 const mat=(name,color,opts={})=>{let key=name+'|'+color+JSON.stringify(opts);if(materials.has(key))return materials.get(key);let m=new T.MeshStandardMaterial({color,roughness:.84,...opts});applyMaps(m,photoMaps.get(name));materials.set(key,m);return m};
 const wood=mat('wood','#9a7958'),dark=mat('wood','#674c36'),pale=mat('wood','#c1a17a'),iron=mat('metal','#676d69',{metalness:.65,roughness:.45}),brass=mat('metal','#b59a5b',{metalness:.62,roughness:.43}),stone=mat('stone','#a39d8b'),plaster=mat('plaster','#c4b8a1'),brick=mat('brick','#a47a61'),glass=mat('glass','#8eb1ac',{transparent:true,opacity:.45,roughness:.15,depthWrite:false}),paper=mat('paper','#e3cda4'),leaf=mat('leaf','#7c9255',{side:T.DoubleSide}),fire=mat('fire','#ffb04e',{emissive:0xff7a19,emissiveIntensity:2,roughness:.7});
 const palettes=['#9d5a4f','#657f83','#9d8c50','#78668a','#55745d','#c2a876'];
 const cloth=c=>mat('cloth',c),books=palettes.map(c=>mat('book',c)),ceramic=palettes.map(c=>mat('ceramic',c,{roughness:.52}));
 // Local build-time CC0 maps. Geometry supplies true-scale repeating UVs.
 async function load(){try{let res=await fetch('./assets/interiors/manifest.json');if(!res.ok)return;let list=(await res.json()).textures||[],loader=new T.TextureLoader(),valid=f=>typeof f==='string'&&/^[a-z0-9_]+\.(jpg|png)$/.test(f);
  for(let item of list){let maps={};await Promise.all(['diff','normal','rough'].map(async k=>{if(!valid(item[k]))return;try{let t=await loader.loadAsync('./assets/interiors/'+item[k]);t.wrapS=t.wrapT=T.RepeatWrapping;t.anisotropy=Math.min(8,o.renderer.capabilities.getMaxAnisotropy());t.colorSpace=k==='diff'?T.SRGBColorSpace:T.NoColorSpace;textures.push(t);maps[k]=t}catch{}}));if(!maps.diff)continue;photoMaps.set(item.kind,maps);for(let [key,m] of materials){if(key.startsWith(item.kind+'|'))applyMaps(m,maps)}o.invalidate()}
 }catch(e){console.warn('Interior textures fallback',e)}}
 async function modelList(){if(!scanManifest)scanManifest=fetch('./assets/interiors/models/manifest.json').then(r=>r.ok?r.json():{models:[]}).then(j=>j.models||[]).catch(()=>[]);return scanManifest}
 async function ensureScans(p,r){if(r.type==='player-home')return;let kinds=new Set(p.items.map(a=>a.kind)),list=await modelList();for(let info of list){if(!kinds.has(info.kind)||scanRequests.has(info.kind)||!/^[a-zA-Z0-9_]+\/model\.gltf$/.test(info.path))continue;let task=(async()=>{try{let {GLTFLoader}=await import('./vendor/GLTFLoader-r160.js'),gltf=await new GLTFLoader().loadAsync('./assets/interiors/models/'+info.path),source=gltf.scene;source.updateMatrixWorld(true);let n=0;source.traverse(o=>{if(o.isMesh)n+=(o.geometry.index?.count||o.geometry.attributes.position.count)/3});if(!n||n>60000)return;let b=new T.Box3().setFromObject(source),s=b.getSize(new T.Vector3()),c=b.getCenter(new T.Vector3());if(Math.min(s.x,s.y,s.z)<.001||![s.x,s.y,s.z].every(Number.isFinite))return;scans.set(info.kind,{source,size:s,center:c,bottom:b.min.y,asset:info.asset});revision++;o.invalidate()}catch(e){console.warn('Furniture scan fallback',info.kind,e)}})();scanRequests.set(info.kind,task)}}
 function scanObject(item){let a=scans.get(item.kind);if(!a)return null;let dims=spec[item.kind],height={chair:1.04,table:.76,bench:.87,barrel:.69,bed:1.30}[item.kind]||1.15,wrapper=new T.Group(),fit=new T.Group(),source=a.source.clone(true);source.position.x-=a.center.x;source.position.y-=a.bottom;source.position.z-=a.center.z;fit.scale.set(dims[0]*.97/a.size.x,height/a.size.y,dims[1]*.97/a.size.z);fit.add(source);wrapper.add(fit);wrapper.position.set(item.x,0,item.z);wrapper.rotation.y=item.turn?Math.PI/2:0;source.traverse(o=>{if(o.isMesh){o.userData.interiorSharedScan=true;o.castShadow=true;o.receiveShadow=true}});return wrapper}

 // Batch static opaque geometry by material and visibility section. No hundreds of per-object draw calls.
 function build(r,p){
  const root=new T.Group();root.position.set(r.x,r.floor,r.z);const batches=new Map(),sections=new Map(),anim=[],lightPoints=[],solids=[];
  function section(k){if(!sections.has(k)){let g=new T.Group();g.name=k;root.add(g);sections.set(k,g)}return sections.get(k)}
  function geo(g,m,x,y,z,ry=0,part='furniture',rx=0,rz=0){g.rotateX(rx);g.rotateY(ry);g.rotateZ(rz);g.translate(x,y,z);if(m.transparent){let a=new T.Mesh(g,m);section(part).add(a);return}let key=part+'|'+m.uuid;if(!batches.has(key))batches.set(key,{m,part,geos:[]});batches.get(key).geos.push(g)}
  function box(x,y,z,a,b,c,m,part='furniture',rot=0){if(Math.min(a,b,c)<=0)return;let g=new T.BoxGeometry(a,b,c),uv=g.attributes.uv;for(let i=0;i<uv.count;i++){let face=i/4|0,u=face<2?c:a,v=face===2||face===3?c:b;uv.setXY(i,uv.getX(i)*u,uv.getY(i)*v)}geo(g,m,x,y+b/2,z,rot,part)}
  function cyl(x,y,z,r1,r2,h,m,part='furniture',rz=0){geo(new T.CylinderGeometry(r2,r1,h,10),m,x,y+h/2,z,0,part,0,rz)}
  function ball(x,y,z,a,b,c,m,part='furniture'){let g=new T.SphereGeometry(1,10,7);g.scale(a,b,c);geo(g,m,x,y,z,0,part)}
  function trim(x,z,a,c,m=dark){box(x,.035,z,a,.085,c,m)}
  const w=p.w,d=p.d,H=3.0,wallColor=r.type==='keep'||p.material==='stone'?stone:plaster;
  const floorMat=mat(p.material==='wood'?'floorwood':p.material==='tile'?'floortile':'floorstone',p.material==='wood'?'#af9579':p.material==='tile'?'#a99d88':'#969587');
  const hole=p.down;const inHole=(x,z,a=0,c=0)=>hole&&Math.abs(x-hole.x)<.63+a/2&&z+c/2>hole.top&&z-c/2<hole.bottom;
  if(!hole)box(0,-.11,0,w,.11,d,floorMat,'floor');else{let lo=hole.x-.63,hi=hole.x+.63;box((-w/2+lo)/2,-.11,0,lo+w/2,.11,d,floorMat,'floor');box((hi+w/2)/2,-.11,0,w/2-hi,.11,d,floorMat,'floor');box(hole.x,-.11,(-d/2+hole.top)/2,1.26,.11,hole.top+d/2,floorMat,'floor');box(hole.x,-.11,(d/2+hole.bottom)/2,1.26,.11,d/2-hole.bottom,floorMat,'floor')}
  if(p.material==='wood'){for(let x=-w/2+.20;x<w/2;x+=.32){if(!hole||Math.abs(x-hole.x)>.64)box(x,.001,0,.012,.007,d,dark,'floor');else{box(x,.001,(-d/2+hole.top)/2,.012,.007,hole.top+d/2,dark,'floor');box(x,.001,(d/2+hole.bottom)/2,.012,.007,d/2-hole.bottom,dark,'floor')}}for(let z=-d/2+.75;z<d/2;z+=1.34)for(let x=-w/2+.35;x<w/2-.2;x+=.64){let zz=z+(Math.round(x*10)%2)*.27;if(!inHole(x,zz,.3,.012))box(x,.006,zz,.30,.008,.012,dark,'floor')}}
  else for(let x=-w/2+.45;x<w/2;x+=.9)for(let z=-d/2+.45;z<d/2;z+=.90){if(inHole(x,z,.885,.885))continue;box(x,.002,z,.885,.018,.885,mat(p.material==='tile'?'floortile':'floorstone',['#979384','#b3a995','#8f9388'][Math.abs(Math.round(x*13+z*17))%3]),'floor')}
  function windowAt(x,z,axis,part){let t=axis==='x';const B=(u,y,v,a,b,c,m)=>t?box(x+v,y,z+u,c,b,a,m,part):box(x+u,y,z+v,a,b,c,m,part);B(0,1.05,0,.84,1.12,.055,glass);for(let s of [-1,1]){B(s*.45,1.0,0,.095,1.24,.15,dark);B(0,1.0+(s+1)*.58,0,.98,.08,.15,dark);B(s*.27,1.08,0,.05,1.02,.08,brass)}B(0,1.56,0,.84,.055,.10,brass);B(0,.99,0,1.03,.095,.25,pale);for(let s of [-1,1])B(s*.60,1.05,0,.18,1.20,.12,cloth(r.accent||'#687e75'))}
  function outer(side){let axis=side==='east'||side==='west',sign=side==='east'||side==='south'?1:-1,length=axis?d:w,fixed=sign*(axis?w:d)/2,part='wall-'+side,open=side==='south';const B=(u,y,a,b,m,thick=.17)=>axis?box(fixed,y,u,thick,b,a,m,part):box(u,y,fixed,a,b,thick,m,part);
   let count=Math.max(1,Math.floor(length/3.5)),centers=Array.from({length:count},(_,i)=>(i-(count-1)/2)*length/(count+1)).filter(u=>!open||Math.abs(u)>1.3);
   let openings=centers.map(u=>({u,half:.43,low:1.04,high:2.17}));if(open)openings.push({u:0,half:.65,low:0,high:2.28});openings.sort((a,b)=>a.u-b.u);let at=-length/2;
   for(let a of openings){B((at+a.u-a.half)/2,0,a.u-a.half-at,H,wallColor);B(a.u,0,a.half*2,a.low,wallColor);B(a.u,a.high,a.half*2,H-a.high,wallColor);at=a.u+a.half;if(a.low>0)windowAt(axis?fixed:a.u,axis?a.u:fixed,axis?'x':'z',part);else{B(-.70,0,.12,2.38,dark,.24);B(.70,0,.12,2.38,dark,.24);B(0,2.28,1.52,.14,dark,.24)}}B((at+length/2)/2,0,length/2-at,H,wallColor);
   for(let y of [.08,.87,2.82]){if(open&&y<2.28){B(-length*.25-.34,y,length*.5-.72,.09,dark,.25);B(length*.25+.34,y,length*.5-.72,.09,dark,.25)}else B(0,y,length,.09,dark,.25)}
   for(let u=-length/2+.12;u<length/2;u+=2.9)if(!openings.some(a=>Math.abs(a.u-u)<a.half+.14))B(u,0,.13,H,dark,.24)
  }
  for(let s of ['north','south','east','west'])outer(s);
  const doorMeshes=[];for(let a of p.doors){let part='door-frame-'+a.id;for(let side of [-1,1])box(a.x+side*(a.w/2-.035),0,a.z,.085,2.24,.20,dark,part);box(a.x,2.20,a.z,a.w+.13,.15,.23,dark,part);let pivot=new T.Group(),panel=new T.Mesh(new T.BoxGeometry(a.w-.13,2.07,.08),wood),handle=new T.Mesh(new T.SphereGeometry(.045,8,5),brass);pivot.position.set(a.x-a.w/2+.065,0,a.z);panel.position.set((a.w-.13)/2,1.035,0);handle.position.set(a.w-.23,1.02,.08);panel.castShadow=true;panel.receiveShadow=true;pivot.add(panel,handle);pivot.rotation.y=Math.PI/2;root.add(pivot);doorMeshes.push(pivot)}
  for(let [i,a] of p.walls.entries()){let part='partition-'+i;box(a.x,0,a.z,a.w,2.66,a.d,wallColor,part);box(a.x,.06,a.z,a.w+.035,.10,a.d+.035,dark,part);box(a.x,2.58,a.z,a.w+.04,.14,a.d+.04,dark,part)}
  for(let x=-w/2+.4;x<w/2;x+=2.1)box(x,2.80,0,.16,.22,d,dark,'ceiling');for(let z of [-d/2+.25,0,d/2-.25])box(0,2.79,z,w,.16,.19,wood,'ceiling');box(0,3.04,0,w,.09,d,plaster,'ceiling');
  // Carpets with real borders, fringe and patterned inlays.
  let rug=cloth(p.home.rug||r.accent||'#647c75');let rw=Math.min(w*.32,3.3),rd=Math.min(d*.34,3.4),rz=d*.18;
  box(0,.022,rz,rw,.017,rd,rug,'floor');for(let s of [-1,1]){box(s*(rw/2-.07),.04,rz,.055,.008,rd-.07,cloth('#c1a16e'),'floor');box(0,.04,rz+s*(rd/2-.07),rw-.05,.008,.06,cloth('#c1a16e'),'floor');for(let j=0;j<20;j++)box(-rw/2+.08+j*(rw-.16)/19,.024,rz+s*(rd/2+.025),.035,.007,.08,cloth('#bca17c'),'floor')}
  for(let j=0;j<7;j++)box(0,.043,rz+(j-3)*rd*.115,rw*.60,.008,.025,cloth('#c4b58d'),'floor');
  function furniture(a){
   let q=spec[a.kind],A=q[0],D=q[1],rot=a.turn?Math.PI/2:0,co=Math.cos(rot),si=Math.sin(rot),tone=p.home[a.kind==='books'?'shelf':a.kind]?mat('wood',p.home[a.kind==='books'?'shelf':a.kind]):[wood,dark,pale,wood][a.variant],C=(u,v)=>[a.x+u*co+v*si,a.z-u*si+v*co];
   const B=(u,y,v,x,h,z,m=tone)=>{let [X,Z]=C(u,v);box(X,y,Z,x,h,z,m,'furniture',rot)},Y=(u,y,v,r1,r2,h,m=tone)=>{let [X,Z]=C(u,v);cyl(X,y,Z,r1,r2,h,m)},S=(u,y,v,x,h,z,m=tone)=>{let [X,Z]=C(u,v);ball(X,y,Z,x,h,z,m)};
   const legs=(y=.66)=>{for(let u of [-1,1])for(let v of [-1,1]){Y(u*(A*.5-.11),.02,v*(D*.5-.11),.052,.065,y-.02);B(u*(A*.5-.11),.15,0,.08,.07,D-.18,dark)}B(0,y-.12,0,A-.10,.10,D-.10,dark);B(0,y,0,A,.075,D,tone);B(0,y+.075,0,A+.025,.025,D+.025,pale)};
   const book=(u,y,v,j)=>{let H=.21+(j%3)*.035,m=books[j%books.length];B(u,y,v,.095,H,.19,m);B(u+.012,y+.012,v-.006,.07,H-.024,.172,paper);B(u,y+.02,v+.099,.068,.018,.018,brass);B(u,y+H-.035,v+.099,.068,.008,.012,brass);B(u,y+H*.55,v+.10,.044,.024,.009,brass)};
   const bottle=(u,y,v,j)=>{Y(u,y,v,.055,.045,.15,ceramic[j%ceramic.length]);Y(u,y+.15,v,.026,.026,.075,ceramic[j%ceramic.length]);Y(u,y+.225,v,.03,.03,.03,pale)};
   const kind=a.kind;
   if(['table','desk','map','workbench','lab','bar','anvil','stage'].includes(kind)){
    if(kind==='stage'){B(0,0,0,A,.25,D,dark);for(let i=0;i<6;i++)B(-A/2+.2+i*.4,.26,0,.013,.012,D,pale);return}
    if(kind==='anvil'){B(0,0,0,A*.66,.32,D*.75,dark);B(0,.32,0,A*.66,.16,D*.63,iron);B(0,.48,0,A,.16,D*.57,iron);S(-A*.45,.54,0,.14,.08,.09,iron);return}
    if(kind==='bar'){B(0,0,0,A,.93,D,dark);for(let j=0;j<5;j++)B((j-2)*A*.17,.10,D*.50,.06,.70,.03,pale);B(0,.93,0,A+.10,.09,D+.10,pale);for(let i=0;i<5;i++)bottle((i-2)*.29,1.03,-.08,i);return}
    legs();if(kind==='desk'||kind==='map'){B(0,.76,0,A*.68,.025,D*.70,paper);B(-A*.31,.795,-D*.18,.21,.019,.24,books[a.variant%books.length]);B(-A*.31,.815,-D*.18,.19,.012,.22,paper);B(A*.24,.80,D*.18,.025,.025,.21,brass);Y(A*.31,.79,-D*.20,.042,.046,.09,iron);for(let j=0;j<6;j++)B((j-2.5)*.11,.79,.05,.016,.006,D*.49,cloth('#738b81'));Y(A*.36,.76,D*.15,.06,.06,.12,brass)}
    else if(kind==='lab'){for(let j=0;j<6;j++)bottle((j-2.5)*.20,.76,(j%2)*.17-.09,j);S(-.45,.82,.18,.12,.07,.12,stone);Y(-.45,.85,.18,.025,.025,.18,dark)}
    else if(kind==='workbench'){for(let j=0;j<4;j++)B((j-1.5)*.24,.76,.08,.18,.035,.32,j%2?iron:pale);B(A*.34,.76,-D*.20,.18,.10,.12,iron);B(A*.34,.86,-D*.20,.045,.055,.20,wood);B(-A*.32,.79,-D*.18,.12,.038,.27,wood);B(-A*.32,.83,-D*.18,.16,.08,.07,iron);for(let j=0;j<4;j++)B((j-1.5)*.07,.79,D*.23,.045,.025,.045,pale)}
    else{for(let j of [-1,1]){S(j*.33,.78,0,.13,.025,.13,paper);bottle(j*.37,.78,.26,2)}B(0,.76,0,.34,.018,D*.8,cloth('#9a6351'));Y(0,.78,-D*.18,.042,.035,.105,brass);S(0,.91,-D*.18,.024,.055,.024,fire);S(.15,.80,D*.22,.08,.045,.07,pale)}
   }else if(['books','shelf','tools','post','evidence','trophy','herbs','kite','display'].includes(kind)){
    let height=kind==='display'?1.0:1.83;B(0,0,0,A,.10,D,dark);for(let u of [-1,1])B(u*(A/2-.05),.09,0,.10,height-.08,D,tone);B(0,.08,-D/2+.045,A,.1+height-.18,.065,dark);B(0,height,0,A+.07,.09,D+.05,pale);
    for(let j=0;j<(kind==='display'?1:4);j++){let yy=.15+j*.41;B(0,yy,0,A-.06,.045,D,pale);
     for(let k=0;k<Math.floor(A/.13)-1;k++){let u=-A/2+.13+k*.13;if(kind==='books'||kind==='post'||kind==='evidence')book(u,yy+.045,0,k+j);else if(kind==='tools'){B(u,yy+.06,0,.035,.23,.04,iron);B(u,yy+.06,.02,.055,.10,.055,wood)}else if(kind==='herbs'){Y(u,yy+.05,0,.06,.05,.10,ceramic[k%6]);for(let m=0;m<3;m++)S(u+(m-1)*.035,yy+.20,0,.048,.095,.035,leaf)}else if(kind==='trophy'||kind==='display'){if(k%3===0&&(j===0||p.progress>j||r.type==='player-home'&&p.home.trophies>j)){Y(u,yy+.05,0,.055,.07,.09,brass);let chosen=r.type==='player-home'?p.home.displays?.[j]:null,cm=chosen?mat('metal',chosen.color,{metalness:.4,roughness:.5}):brass;if(chosen?.slot==='weapon'||chosen?.slot==='tool'){B(u,yy+.12,0,.04,.22,.045,cm);B(u,yy+.18,0,.13,.035,.04,brass)}else if(chosen?.slot==='shield'){S(u,yy+.18,0,.10,.13,.035,cm);S(u,yy+.18,.035,.035,.035,.02,brass)}else if(chosen?.kind==='quest'){B(u,yy+.12,0,.12,.19,.075,paper);B(u,yy+.18,.045,.09,.03,.02,cm)}else S(u,yy+.18,0,.075,.09,.07,cm)}}else if(k%2===0)bottle(u,yy+.05,0,k+j)}
    }if(kind==='display'){B(0,.40,0,A,.62,D,dark);B(0,1.03,0,A-.06,.48,D,glass);S(0,1.19,0,.12,.15,.11,brass)}else if(kind==='evidence'||kind==='kite'){B(0,.85,D*.5,A*.82,.72,.035,paper);for(let j=0;j<5;j++)B((j-2)*.19,1.0+(j%2)*.21,D*.5+.03,.14,.16,.015,books[j])}
   }else if(kind==='chair'||kind==='bench'){let hh=.42;legs(hh);for(let s of [-1,1])B(s*(A/2-.06),hh,-D/2+.065,.07,.60,.075,dark);for(let j=0;j<4;j++)B(0,hh+.14+j*.13,-D/2+.065,A-.08,.075,.06,tone);B(0,hh+.08,0,A-.09,.05,D-.08,cloth('#8a6957'))}
   else if(kind==='bed'){for(let u of [-1,1])for(let z of [-1,1])Y(u*(A/2-.075),0,z*(D/2-.075),.065,.055,.40,dark);B(0,.23,0,A,.20,D,dark);B(0,.43,0,A-.08,.16,D-.10,paper);B(0,.58,D*.14,A-.09,.075,D*.64,cloth(p.home.bed||palettes[a.variant]));S(0,.64,-D*.32,A*.34,.075,.19,paper);B(0,.28,-D/2+.04,A,.78,.11,tone);for(let i=0;i<6;i++)B(-A*.40+i*A*.16,.51,-D/2+.11,.04,.47,.03,pale);if((p.home.bedTier||0)>=2){for(let s of [-1,1])for(let z of [-1,1])Y(s*(A*.5-.06),.4,z*(D*.5-.06),.045,.04,1.85,dark);B(0,2.24,0,A+.07,.12,D+.05,cloth(p.home.bed||'#776c83'))}}
   else if(['hearth','forge','oven'].includes(kind)){let m=p.home.hearth&&kind==='hearth'?mat('stone',p.home.hearth):kind==='forge'?brick:stone;B(0,0,0,A,.14,D+.08,m);for(let s of [-1,1])B(s*A*.38,.14,0,A*.23,1.37,D,m);B(0,1.25,0,A,.26,D,m);B(0,1.52,0,A*.64,.8,D*.78,m);B(0,.18,-D*.28,A*.56,1.04,.10,dark);B(0,.18,D*.08,A*.60,.06,D*.57,iron);for(let j=0;j<4;j++)B((j-1.5)*.15,.25,D*.17,.12,.09,.28,dark);let [X,Z]=C(0,D*.24);for(let j=0;j<5;j++){let flame=new T.Mesh(new T.ConeGeometry(.10,.30+(j%3)*.09,6),fire);flame.position.set(X+(j-2)*.12,.48,Z);root.add(flame);anim.push({kind:'fire',m:flame,phase:j})}}
   else if(kind==='barrel'){Y(0,0,0,.27,.31,.16,tone);Y(0,.16,0,.31,.31,.36,tone);Y(0,.52,0,.31,.26,.13,tone);for(let y of [.10,.50])Y(0,y,0,.315,.315,.055,iron);Y(0,.65,0,.255,.255,.035,pale)}
   else if(kind==='chest'){B(0,0,0,A,.40,D,dark);B(0,.40,0,A+.03,.14,D+.03,tone);for(let s of [-1,1])B(s*A*.30,.05,D/2+.02,.08,.43,.045,iron);B(0,.30,D/2+.035,.15,.14,.04,brass)}
   else if(kind==='globe'||kind==='telescope'){Y(0,0,0,.23,.12,.10,dark);Y(0,.10,0,.075,.075,.74,brass);if(kind==='globe'){S(0,1.04,0,.26,.26,.26,ceramic[1]);Y(0,.99,0,.27,.27,.025,brass)}else{B(0,.91,0,.83,.16,.16,brass);B(.40,.89,0,.10,.20,.20,iron);B(-.39,.92,0,.14,.10,.10,glass)}}
   else if(kind==='altar'){B(0,0,0,A,.10,D,stone);B(0,.10,0,A*.72,.65,D*.75,stone);B(0,.75,0,A,.14,D,stone);S(0,1.10,0,.17,.23,.17,brass);for(let s of [-1,1]){Y(s*.48,.90,0,.05,.04,.18,paper);S(s*.48,1.11,0,.033,.075,.033,fire)}}
   else if(kind==='planter'||kind==='brick'){B(0,0,0,A,.33,D,kind==='brick'?brick:dark);B(0,.33,0,A,.055,D,pale);for(let j=0;j<6;j++){let u=(j-2.5)*A*.14;if(kind==='brick')B(u,.39,0,.12,.13,D*.67,ceramic[j]);else{Y(u,.38,0,.009,.009,.22,leaf);S(u,.64,0,.10,.16,.09,leaf)}}}
   else if(kind==='screen'||kind==='loom'||kind==='cage'||kind==='harp'||kind==='piano'||kind==='mannequin'){
    if(kind==='mannequin'){Y(0,0,0,.25,.13,.10,dark);Y(0,.10,0,.045,.045,.72,dark);S(0,1.12,0,.23,.43,.17,cloth(palettes[a.variant]));S(0,1.62,0,.085,.10,.085,pale)}
    else if(kind==='piano'){legs();B(0,.76,0,A,.36,D*.64,dark);for(let j=0;j<16;j++)B(-A*.45+j*A*.056,.76,D*.37,.067,.045,.18,paper);for(let j=0;j<10;j++)B(-A*.42+j*A*.086,.81,D*.34,.032,.05,.10,iron)}
    else{for(let s of [-1,1])B(s*(A/2-.055),0,0,.10,1.69,.13,dark);B(0,1.60,0,A,.12,.13,pale);B(0,.18,0,A,.09,.15,pale);if(kind==='screen')B(0,.29,0,A-.14,1.29,.06,cloth(palettes[a.variant]));else for(let j=0;j<15;j++)B(-A*.45+j*A*.064,.29,0,.018,1.27,.018,kind==='cage'?iron:brass)}
   }
  }
  for(let a of p.items){let scanned=r.type!=='player-home'&&scanObject(a);if(scanned)root.add(scanned);else furniture(a)}
  for(let [k,s] of [['up',p.stair],['down',p.down]])if(s){let part='stairs-'+k,n=14,run=(s.bottom-s.top)/n,level=k==='up'?0:-3.1;
   for(let i=0;i<n;i++){let z=s.bottom-(i+.5)*run,y=level+(i+1)*3.1/n;
    box(s.x,y-.18,z,1.04,.18,run+.015,wood,part);box(s.x,y-.04,z+run*.40,1.06,.04,.045,pale,part);
    if(i%3===0)for(let side of [-1,1])box(s.x+side*.55,y,z,.075,.78,.075,dark,part)
   }for(let side of [-1,1]){let g=new T.BoxGeometry(.08,.10,Math.hypot(s.bottom-s.top,3.1));geo(g,pale,s.x+side*.55,level+1.55+.78,s.z,0,part,Math.atan2(3.1,s.bottom-s.top))}
  }
  // Wall art and occupation-specific heraldry; quest completion adds visible books/medals.
  for(let s of p.spots.filter(s=>s.action==='secret')){box(s.x,.018,s.z,.13,.024,.13,brass,'floor');box(s.x,.045,s.z,.085,.008,.085,dark,'floor');box(s.x,.055,s.z,.015,.006,.062,brass,'floor')}
  for(let side of [-1,1]){let part='wall-'+(side<0?'west':'east'),x=side*(w/2-.14);for(let j=0;j<3;j++){let z=-d*.34+j*d*.32;box(x,1.22,z,.07,.78,.64,dark,part);box(x-side*.05,1.28,z,.035,.65,.51,cloth(palettes[(j+hash(r.id))%6]),part);box(x-side*.075,1.45,z,.025,.28,.22,brass,part)}}
  for(let i=0;i<Math.min(p.progress,12);i++){let x=-w*.36+i*Math.min(.23,w*.065);box(x,2.20,-d/2+.14,.14,.20,.055,brass,'wall-north')}
  // Soft contact shading under furnishings, inexpensive transparent geometry.
  let shadowMat=new T.MeshBasicMaterial({color:0x28251f,transparent:true,opacity:.105,depthWrite:false,side:T.DoubleSide});
  for(let a of p.items){let g=new T.PlaneGeometry(a.w*1.04,a.d*1.04);geo(g,shadowMat,a.x,.020,a.z,0,'floor',-Math.PI/2)}
  let dustGeo=new T.BufferGeometry(),dustPositions=new Float32Array(24*3);for(let i=0;i<24;i++){dustPositions[i*3]=(hash(r.id+i)%100/100-.5)*w*.68;dustPositions[i*3+1]=.9+(hash(r.id+'d'+i)%100/100)*1.6;dustPositions[i*3+2]=(hash(r.id+'z'+i)%100/100-.5)*d*.68}dustGeo.setAttribute('position',new T.BufferAttribute(dustPositions,3));let dust=new T.Points(dustGeo,new T.PointsMaterial({color:0xe6d6a8,size:.025,transparent:true,opacity:.20,depthWrite:false}));root.add(dust);anim.push({kind:'dust',m:dust});
  for(let a of p.lights){if(a.kind==='chandelier'){cyl(a.x,2.47,a.z,.035,.035,.50,iron,'furniture');for(let i=0;i<6;i++){let b=i*Math.PI/3,x=a.x+Math.cos(b)*.36,z=a.z+Math.sin(b)*.36;cyl(x,2.42,z,.055,.055,.17,paper);ball(x,2.63,z,.035,.075,.035,p.home.lamp?mat('fire',p.home.lamp,{emissive:p.home.lamp,emissiveIntensity:1.7}):fire)}}else if(a.kind==='window'){// Transparent light shaft with softly tinted glass, not a blocking wall.
    let m=new T.MeshBasicMaterial({color:0xffe6ba,transparent:true,opacity:.055,depthWrite:false,side:T.DoubleSide});let shaft=new T.Mesh(new T.PlaneGeometry(.72,2.15),m);shaft.rotation.x=-.64;shaft.position.set(a.x,1.36,a.z+.56);root.add(shaft);anim.push({kind:'beam',m:shaft})}lightPoints.push(a)}
  // Merge non-indexed triangles by material, preserving UVs and normals.
  for(let {m,part,geos} of batches.values()){let pos=[],normal=[],uv=[];for(let source of geos){let g=source.index?source.toNonIndexed():source;pos.push(g.attributes.position.array);normal.push(g.attributes.normal.array);uv.push(g.attributes.uv.array);if(g!==source)g.dispose();source.dispose()}let concat=a=>{let n=a.reduce((s,v)=>s+v.length,0),b=new Float32Array(n),i=0;for(let v of a){b.set(v,i);i+=v.length}return b},g=new T.BufferGeometry();g.setAttribute('position',new T.BufferAttribute(concat(pos),3));g.setAttribute('normal',new T.BufferAttribute(concat(normal),3));g.setAttribute('uv',new T.BufferAttribute(concat(uv),2));g.computeBoundingSphere();let m2=new T.Mesh(g,m);m2.receiveShadow=true;m2.castShadow=part!=='floor'&&part!=='ceiling';section(part).add(m2)}
  return {root,sections,anim,lightPoints,p,doorMeshes}
 }
 function dispose(a){scene.remove(a.root);let freed=new Set();a.root.traverse(m=>{if((m.isMesh||m.isPoints)&&!m.userData.interiorSharedScan){m.geometry.dispose();if((m.material?.isMeshBasicMaterial||m.material?.isPointsMaterial)&&!freed.has(m.material)){freed.add(m.material);m.material.dispose()}}})}
 function show(r,p,key){ensureScans(p,r);if(active?.key===key){active.p=p;return}hide();let a=cache.get(key);if(!a){a=build(r,p);a.key=key;cache.set(key,a);while(cache.size>3){let [k,b]=cache.entries().next().value;cache.delete(k);dispose(b)}}a.p=p;group=a.root;scene.add(group);group.visible=true;active=a}
 function hide(){if(active){scene.remove(active.root);active=null;group=null}}
 function update(eye,target,v){if(!active)return false;let changed=false;let a=active,p=a.p,root=a.root,dx=eye[0]-root.position.x,dz=eye[2]-root.position.z,px=target[0]-root.position.x,pz=target[2]-root.position.z;for(let [name,g] of a.sections){let before=g.visible;if(name==='ceiling')g.visible=eye[1]<root.position.y+2.78;else if(name.startsWith('wall-'))g.visible=!(name==='east'&&dx>px+.3||name==='west'&&dx<px-.3||name==='south'&&dz>pz+.3||name==='north'&&dz<pz-.3);else if(name.startsWith('partition-')){let b=p.walls[Number(name.slice(10))],vx=dx-px,vz=dz-pz,t=((b.x-px)*vx+(b.z-pz)*vz)/(vx*vx+vz*vz||1);g.visible=!(t>0&&t<1&&Math.abs(px+vx*t-b.x)<b.w/2+.5&&Math.abs(pz+vz*t-b.z)<b.d/2+.5)}if(before!==g.visible)changed=true;}
  for(let i=0;i<p.doors.length;i++){let g=a.doorMeshes[i],goal=p.doors[i].open?Math.PI/2:0,delta=goal-g.rotation.y;if(Math.abs(delta)>.005){g.rotation.y+=v.reduce?delta:delta*.22;changed=true}}for(let a of active.anim){if(a.kind==='fire'){a.m.scale.y=v.reduce?1:.75+.28*Math.sin(v.time*9+a.phase*2.7);a.m.rotation.y=v.reduce?0:v.time*.9+a.phase}else if(a.kind==='dust'){a.m.visible=!v.reduce&&v.day>.23;a.m.rotation.y=v.time*.014;a.m.position.y=.07*Math.sin(v.time*.42);a.m.material.opacity=v.day*.20}else a.m.material.opacity=v.day*.07}return changed
 }
 return {show,hide,update,load,revision:()=>revision,lights:()=>active?.lightPoints||[],status:()=>({cached:cache.size,active:active?.p.name||null,drawGroups:active?.sections.size||0,photoMaps:textures.length,scannedFurniture:[...scans.values()].map(s=>s.asset)})}
};
})();
