// Read-only original companion models, adapted from the native collectible designs.
import * as T from './ma/three.module.js';
export function modelType(t){return t.id.startsWith('oracle-gear:')?'oracle-gear':t.id.startsWith('botanical:')?'bonsai':t.kind==='book'?'book':({'scholar:celestial-sphere':'sphere','wonder:lantern':'lantern','media:the-mentalist:projector':'projector','gaming:case':'game'}[t.id]||'replica')}
export function privateCover(v){return typeof v==='string'&&v.length<=100000&&/^UklGR[A-Za-z0-9+/]*={0,2}$/.test(v)?'data:image/webp;base64,'+v:null}
const brass=0xb08a4d,wood=0x70442b,reds=[0xa32623,0xc64221,0xe46925,0xb73924,0xe8a044,0x863226];
function material(color,metalness=0){return new T.MeshStandardMaterial({color,metalness,roughness:metalness?.38:.56})}
function mesh(g,geo,c,x=0,y=0,z=0,m=0){const n=new T.Mesh(geo,material(c,m));n.position.set(x,y,z);g.add(n);return n}
function box(g,x,y,z,w,h,d,c,m=0){return mesh(g,new T.BoxGeometry(w,h,d),c,x,y,z,m)}
function rod(g,a,b,r,c,m=0){a=new T.Vector3(...a);b=new T.Vector3(...b);const d=b.clone().sub(a),n=mesh(g,new T.CylinderGeometry(r*.78,r,d.length(),12),c,0,0,0,m);n.position.copy(a).lerp(b,.5);n.quaternion.setFromUnitVectors(new T.Vector3(0,1,0),d.normalize());return n}
function ring(g,r,t,c,x,y,z,rx=0,ry=0){const n=mesh(g,new T.TorusGeometry(r,t,8,40),c,x,y,z,.7);n.rotation.set(rx,ry,0);return n}
function label(title,author,bg='#352044',spine=false){const c=document.createElement('canvas');c.width=spine?128:512;c.height=768;const x=c.getContext('2d');x.fillStyle=bg;x.fillRect(0,0,c.width,c.height);x.strokeStyle='#c9ac75';x.lineWidth=3;x.strokeRect(12,12,c.width-24,c.height-24);x.fillStyle='#f6e8d0';x.textAlign='center';if(spine){x.translate(c.width/2,c.height/2);x.rotate(-Math.PI/2);x.font='bold 30px Georgia';x.fillText(title,0,10,700)}else{let lines=[],line='';x.font='bold 46px Georgia';for(const w of title.split(' ')){if(line&&x.measureText(line+' '+w).width>420){lines.push(line);line=w}else line+=(line?' ':'')+w}if(line)lines.push(line);lines.slice(0,8).forEach((l,i)=>x.fillText(l,256,175+i*55,430));x.font='25px Georgia';x.fillText(author||'',256,650,430)}const t=new T.CanvasTexture(c);t.colorSpace=T.SRGBColorSpace;return t}
function face(g,texture,w,h,x,y,z,ry=0){const n=mesh(g,new T.PlaneGeometry(w,h),0xffffff,x,y,z);n.material.map=texture;n.rotation.y=ry;return n}
function book(g,t){
 const shea=t.id==='scholar:shea',greene=t.id==='scholar:greene',oracle=t.id==='scholar:oracle',w=shea?.200:greene?.153:oracle?.129:.20,h=shea?.283:greene?.234:oracle?.198:.28,d=shea?.028:greene?.048:oracle?.019:.032,c=shea?0x352044:greene?0x243b51:oracle?0x263e43:0x49382d;
 const title=shea?'Psychiatric Interviewing':greene?'The Law of the Sublime':t.name,author=shea?'Shawn Christopher Shea':greene?'Robert Greene':oracle?'Baltasar Gracián':'',bg='#'+c.toString(16).padStart(6,'0');
 box(g,.003,h/2,0,w-.010,h-.007,d-.005,0xe4dcc7);
 for(const side of [-1,1])box(g,0,h/2,side*(d/2-.0015),w,h,.003,c);
 const binding=mesh(g,new T.CylinderGeometry(d/2,d/2,h,24),c,-w/2+.006,h/2,0);binding.scale.x=.56;
 for(let i=1;i<17;i++)box(g,w/2-.0018,h/2,-d/2+.004+i*(d-.008)/17,.0002,h-.010,.00022,0xc5bca6);
 const front=face(g,label(title,author,bg),w-.008,h-.005,0,h/2,d/2+.0002);
 face(g,label(title,author,bg),w-.008,h-.005,0,h/2,-d/2-.0002,Math.PI);
 face(g,label(title,'',bg,true),d*.9,h-.008,-w/2-.002,h/2,0,-Math.PI/2);
 return front;
}
function bonsai(g){
 const brown=[0x553323,0x67412e,0x76503a,0x8c6145],pebbles=[0xb7a89c,0xd2bca4,0x776454,0xe1cbb1],blocks=[],studs=[],branches=[],leaves=[];
 let seed=210364;const random=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296},range=(a,b)=>a+(b-a)*random();
 const add=(arr,at,size,color,rot=[0,0,0])=>arr.push({at,size,color,rot});
 const B=(at,size,c)=>add(blocks,at,size,c);
 for(let i=0;i<8;i++)B([(i-3.5)*.047,.012,0],[.045,.024,.237],brown[i%4]);
 for(const z of [-.08,.08])B([0,.005,z],[.34,.010,.029],brown[0]);
 B([0,.037,0],[.29,.025,.17],0x292c2e);
 for(let k=0;k<3;k++){const y=.059+k*.021,w=.30+k*.013,d=.184+k*.009;for(const s of [-1,1]){for(let i=0;i<6;i++)B([-w/2+w*(i+.5)/6,y,s*d/2],[w/6-.0015,.020,.021],0x292c2e);for(let i=0;i<4;i++)B([s*w/2,y,-d/2+d*(i+.5)/4],[.021,.020,d/4-.0015],0x292c2e)}}
 for(const s of [-1,1]){B([0,.117,s*.105],[.35,.016,.028],0x3a3d3f);B([s*.166,.117,0],[.023,.016,.19],0x3a3d3f)}
 B([0,.102,0],[.305,.015,.18],0x403128);
 for(let i=0;i<115;i++){const x=range(-.142,.142),z=range(-.082,.082),r=range(.008,.013);if(Math.hypot(x,z)>.036)add(studs,[x,.114+range(0,.006),z],[r,.006,r],pebbles[i%4])}
 function branch(points,r,k){for(let j=0;j<points.length-1;j++){const a=new T.Vector3(...points[j]),b=new T.Vector3(...points[j+1]),d=b.clone().sub(a),rr=r*(1-.45*j/(points.length-1)),q=new T.Quaternion().setFromUnitVectors(new T.Vector3(0,1,0),d.clone().normalize()),rot=new T.Euler().setFromQuaternion(q).toArray().slice(0,3);add(branches,a.clone().lerp(b,.5).toArray(),[rr*2,d.length(),rr*2],brown[(j+k)%4],rot);add(studs,a.toArray(),[rr*2.24,.007,rr*2.24],brown[(j+k+1)%4],rot)}}
 const trunk=[[0,.113,0],[-.022,.155,.005],[-.038,.208,-.008],[-.018,.257,-.014],[.025,.300,-.009],[.044,.351,.005],[.025,.399,.014]],tips=[[-.168,.292,.025],[-.122,.363,-.067],[.156,.320,-.061],[.141,.385,.063],[.012,.444,-.022],[-.076,.411,.068],[.092,.425,-.055]];
 branch(trunk,.026,0);
 const mix=(a,b,f,dy=0)=>a.map((v,i)=>v+(b[i]-v)*f+(i===1?dy:0));
 tips.forEach((tip,i)=>{const a=trunk[Math.min(2+Math.floor(i*.5),5)];branch([a,mix(a,tip,.52,-.022),tip],.014,i);for(let j=0;j<3;j++){const angle=j*Math.PI*2/3+i*.71,cl=[tip[0]+Math.cos(angle)*.039,tip[1]+range(-.010,.029),tip[2]+Math.sin(angle)*.035];branch([tip,mix(tip,cl,.6,.009),cl],.0065,i+j);for(let k=0;k<9;k++){const yaw=k*Math.PI*2/9+angle,r=range(.008,.037),at=[cl[0]+Math.sin(yaw)*r,cl[1]+range(.004,.030),cl[2]-Math.cos(yaw)*r],s=range(.041,.064),rot=[range(-.36,.45),yaw,range(-.28,.28)];add(leaves,at,[s,s*.52,s],reds[Math.floor(random()*reds.length)],rot);add(studs,[at[0],at[1]+.005,at[2]],[.0065,.004,.0065],reds[(i+j)%6],rot)}}});
 for(let i=0;i<5;i++){const a=i*Math.PI*2/5;branch([[0,.136,0],[Math.cos(a)*.055,.120,Math.sin(a)*.041]],.009,i)}
 const outline=[[0,-.56],[.13,-.16],[.46,-.33],[.34,.02],[.51,.18],[.18,.28],[.06,.45],[-.06,.45],[-.18,.28],[-.51,.18],[-.34,.02],[-.46,-.33],[-.13,-.16]],shape=new T.Shape();outline.forEach(([x,z],i)=>i?shape.lineTo(x,z):shape.moveTo(x,z));shape.closePath();
 const leaf=new T.ExtrudeGeometry(shape,{depth:.13,bevelEnabled:false});leaf.rotateX(Math.PI/2);leaf.translate(0,.065,0);
 const batch=(geo,rows)=>{const m=new T.InstancedMesh(geo,material(0xffffff),rows.length),o=new T.Object3D();m.material.roughness=.32;rows.forEach((r,i)=>{o.position.fromArray(r.at);o.scale.fromArray(r.size);o.rotation.set(...r.rot);o.updateMatrix();m.setMatrixAt(i,o.matrix);m.setColorAt(i,new T.Color(r.color))});m.instanceMatrix.needsUpdate=true;m.instanceColor.needsUpdate=true;g.add(m)};
 batch(new T.BoxGeometry(1,1,1),blocks);batch(new T.CylinderGeometry(.5,.5,1,12),studs);batch(new T.CylinderGeometry(.5,.5,1,12),branches);batch(leaf,leaves);
}
function plinth(g,w=.23){box(g,0,.012,0,w,.024,w*.65,wood);box(g,0,.025,0,w*.91,.005,w*.59,brass,.55)}
// Individual companion exhibits match the original inventory illustrations.
function oracleGear(g,n){
 const bronze=0x9c7139,gold=0xd6b474,dark=0x253947,stone=0x2d6866;
 if(n===50){
  ring(g,.026,.0048,gold,0,.033,0);ring(g,.026,.0015,bronze,0,.033,.004);const bezel=mesh(g,new T.CylinderGeometry(.019,.016,.009,8),gold,0,.058,.001,.7);bezel.rotation.x=Math.PI/2;
  const gem=mesh(g,new T.SphereGeometry(.012,24,12),stone,0,.058,.008,.25);gem.scale.set(1,.52,.36);ring(g,.014,.0013,bronze,0,.058,.006);
  for(const x of [-.013,.013])rod(g,[x,.049,.004],[x*1.35,.043,.005],.0014,bronze,.6);
 }else if(n===100){
  const disc=mesh(g,new T.CylinderGeometry(.044,.045,.013,64),bronze,0,.046,0,.75);disc.rotation.x=Math.PI/2;
  const dial=mesh(g,new T.CylinderGeometry(.038,.038,.002,64),0xd9c9a0,0,.046,.008);dial.rotation.x=Math.PI/2;ring(g,.041,.0026,gold,0,.046,.009);
  for(let i=0;i<32;i++){const a=i*Math.PI/16,r=i%4===0?.030:.034;rod(g,[Math.sin(a)*r,.046+Math.cos(a)*r,.010],[Math.sin(a)*.037,.046+Math.cos(a)*.037,.010],i%4===0?.0008:.00045,0x55452d)}
  const needle=mesh(g,new T.ConeGeometry(.006,.053,3),0xa64231,0,.046,.013,.35);needle.rotation.z=-.42;ovalGear(g,0,.046,.015,.004,gold);ring(g,.009,.002,gold,0,.095,0);
 }else if(n===150){
  const shape=new T.Shape();shape.moveTo(-.09,.135);shape.quadraticCurveTo(0,.177,.09,.135);shape.lineTo(.079,.067);shape.quadraticCurveTo(.04,.023,0,.014);shape.quadraticCurveTo(-.04,.023,-.079,.067);shape.closePath();
  for(const s of [-1,1]){const hole=new T.Path();hole.absellipse(s*.039,.109,.024,.013,s*.13,0,Math.PI*2);shape.holes.push(hole)}
  const geo=new T.ExtrudeGeometry(shape,{depth:.006,bevelEnabled:true,bevelThickness:.004,bevelSize:.003,bevelSegments:3,steps:1,curveSegments:32});mesh(g,geo,0x52466a,0,0,0,.22);
  for(const s of [-1,1]){const pts=[];for(let i=0;i<=24;i++){let a=i*Math.PI/12;pts.push([s*.039+.026*Math.cos(a),.109+.015*Math.sin(a),.010])}for(let i=1;i<pts.length;i++)rod(g,pts[i-1],pts[i],.0012,gold,.75);rod(g,[s*.082,.135,.009],[s*.076,.067,.009],.0018,gold,.7)}
  rod(g,[0,.134,.009],[0,.068,.025],.008,0x74648f,.1);rod(g,[-.021,.038,.009],[.021,.038,.009],.0015,gold,.8);
 }else if(n===200){
  for(let i=0;i<42;i++){const a=i*Math.PI*2/42,b=mesh(g,new T.TorusGeometry(.004,.0009,8,16),gold,.059*Math.sin(a),.099+.083*Math.cos(a),0,.7);b.rotation.y=i%2?Math.PI/2:0}
  const bezel=mesh(g,new T.CylinderGeometry(.025,.025,.009,4),gold,0,.018,.006,.75);bezel.rotation.x=Math.PI/2;bezel.rotation.z=Math.PI/4;const crystal=mesh(g,new T.OctahedronGeometry(.021),0x9571bd,0,.018,.016,.35);crystal.scale.set(.8,1,.6);
 }else if(n===250){
  const pos=[],idx=[],rows=28,cols=40;for(let y=0;y<=rows;y++)for(let x=0;x<=cols;x++){const f=y/rows,u=x/cols*2-1,w=.10+.13*f;pos.push(u*w,.43-.42*f,-.055*Math.cos(u*Math.PI/2)+.023*Math.sin(u*11)*f)}
  for(let y=0;y<rows;y++)for(let x=0;x<cols;x++){const i=y*(cols+1)+x;idx.push(i,i+cols+1,i+1,i+1,i+cols+1,i+cols+2)}
  const geo=new T.BufferGeometry();geo.setAttribute('position',new T.Float32BufferAttribute(pos,3));geo.setIndex(idx);geo.computeVertexNormals();const fabric=mesh(g,geo,dark);fabric.material.side=T.DoubleSide;
  for(const side of [-1,1])for(let i=1;i<=rows;i++){const point=k=>{const f=k/rows;return [side*(.10+.13*f),.43-.42*f,.023*Math.sin(side*11)*f]};rod(g,point(i-1),point(i),.004,gold,.6)}
  for(let x=1;x<=cols;x++){const point=k=>{const u=k/cols*2-1;return [u*.23,.01,-.055*Math.cos(u*Math.PI/2)+.023*Math.sin(u*11)]};rod(g,point(x-1),point(x),.003,gold,.6)}
  for(const x of [-.075,.075]){ovalGear(g,x,.426,.013,.018,gold);ovalGear(g,x,.426,.026,.009,stone)}
  rod(g,[-.075,.425,.014],[.075,.425,.014],.0025,gold,.6);
 }
}
function ovalGear(g,x,y,z,r,c){return mesh(g,new T.SphereGeometry(r,24,16),c,x,y,z,.45)}
function special(g,type,t){
 if(type==='oracle-gear'){oracleGear(g,Number(t.id.split(':').at(-1)));return}
 if(type==='sphere'){plinth(g);rod(g,[0,.027,0],[0,.085,0],.016,brass,.7);for(const [x,y] of [[0,0],[Math.PI/2,0],[.65,.9]])ring(g,.078,.0035,brass,0,.165,0,x,y);mesh(g,new T.SphereGeometry(.037,24,16),0x466477,0,.165,0,.2);return}
 if(type==='lantern'){plinth(g,.18);for(const x of [-.049,.049])for(const z of [-.049,.049])rod(g,[x,.03,z],[x,.19,z],.005,brass,.6);const glass=mesh(g,new T.CylinderGeometry(.058,.058,.14,24),0x92bbc6,0,.11,0);glass.material.transparent=true;glass.material.opacity=.19;glass.material.depthWrite=false;mesh(g,new T.ConeGeometry(.076,.045,12),brass,0,.21,0,.6);ring(g,.024,.004,brass,0,.25,0);for(let i=0;i<12;i++){const a=i*2.399;mesh(g,new T.SphereGeometry(.003,8,6),0xf9d184,Math.cos(a)*.035,.055+i*.009,Math.sin(a)*.035)}return}
 if(type==='projector'){plinth(g,.24);box(g,0,.08,0,.12,.10,.08,0x383432,.2);for(const x of [-.043,.043]){ring(g,.043,.005,brass,x,.17,0);mesh(g,new T.CylinderGeometry(.035,.035,.012,24),0x54483a,x,.17,0).rotation.x=Math.PI/2;for(let i=0;i<6;i++){const a=i*Math.PI/3;rod(g,[x,.17,.009],[x+.038*Math.cos(a),.17+.038*Math.sin(a),.009],.003,brass,.6)}}rod(g,[0,.09,.04],[0,.09,.09],.023,brass,.6);return}
 if(type==='game'){box(g,0,.085,0,.135,.17,.014,0x1d466c);face(g,label('Gaming Chronicles','Completed game case','#1d466c'),.127,.158,0,.085,.0073);face(g,label('Gaming Chronicles','Collection edition','#1d466c'),.127,.158,0,.085,-.0073,Math.PI);return}
 plinth(g);rod(g,[0,.025,0],[0,.085,0],.018,brass,.7);const c=typeof t.color==='string'&&/^#[a-f0-9]{6}$/i.test(t.color)?t.color:brass;
 if(t.kind==='diary'||t.kind==='festival'){box(g,0,.13,0,.115,.145,.019,0x604633);face(g,label(t.name,'Earned record','#604633'),.106,.133,0,.13,.01)}
 else{const med=mesh(g,new T.CylinderGeometry(.068,.068,.018,8),c,0,.145,0,.45);med.rotation.x=Math.PI/2;ring(g,.049,.004,brass,0,.145,.011);mesh(g,new T.OctahedronGeometry(.034),0xd6c696,0,.145,.018,.5)}
}
function dispose(g){const geo=new Set(),mats=new Set(),tex=new Set();g.traverse(n=>{if(n.geometry)geo.add(n.geometry);if(n.isInstancedMesh)n.dispose();for(const m of (Array.isArray(n.material)?n.material:[n.material]).filter(Boolean)){mats.add(m);if(m.map)tex.add(m.map)}});for(const t of tex)t.dispose();for(const m of mats)m.dispose();for(const v of geo)v.dispose()}
export async function mountCollectible(root,t,{live,signal,cover}){
 const type=modelType(t),scene=new T.Scene(),group=new T.Group();scene.add(group);
 root.innerHTML='<div class="ec7-stage" data-light="studio"><canvas style="width:100%;height:min(45dvh,350px);display:block;touch-action:none" aria-label="Interactive 3D exhibit"></canvas><p role="status">Drag to rotate · pinch to zoom</p></div><div class="row" style="flex-wrap:wrap" data-cc1-controls><button class="btn" data-cc1="front">Front</button><button class="btn" data-cc1="rear">Rear</button><button class="btn" data-cc1="left">Rotate left</button><button class="btn" data-cc1="right">Rotate right</button><button class="btn" data-cc1="in">Zoom +</button><button class="btn" data-cc1="out">Zoom −</button><button class="btn" data-cc1="reset">Reset</button></div><p class="tiny" data-cc1-note></p>';
 const canvas=root.querySelector('canvas'),status=root.querySelector('[role=status]'),controls=root.querySelector('[data-cc1-controls]'),note=root.querySelector('[data-cc1-note]');
 let renderer,observer,closed=false,frame=0,yaw=.34,pitch=.18,zoom=1,pinch=0,center,radius,front;const points=new Map(),camera=new T.PerspectiveCamera(36,1,.001,100);
 const alive=()=>!closed&&!signal.aborted&&live()&&root.isConnected;
 const close=()=>{if(closed)return;closed=true;cancelAnimationFrame(frame);observer?.disconnect();document.removeEventListener('visibilitychange',schedule);signal.removeEventListener('abort',close);canvas.removeEventListener('webglcontextlost',lost);canvas.onpointerdown=canvas.onpointermove=canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=canvas.onwheel=null;controls.onclick=null;dispose(group);renderer?.dispose();renderer?.forceContextLoss();points.clear()};
 function lost(e){e.preventDefault();status.textContent='3D context unavailable. Return and reopen.';canvas.hidden=true;controls.hidden=true;close()}
 function schedule(){if(!alive()||!renderer||frame||document.hidden)return;frame=requestAnimationFrame(()=>{frame=0;if(!alive()||document.hidden)return;const w=Math.max(1,canvas.clientWidth),h=Math.max(1,canvas.clientHeight);renderer.setSize(w,h,false);camera.aspect=w/h;const half=Math.min(Math.PI/10,Math.atan(Math.tan(Math.PI/10)*camera.aspect)),d=radius/Math.sin(half)*1.13/zoom;camera.position.copy(center).addScaledVector(new T.Vector3(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),Math.cos(yaw)*Math.cos(pitch)),d);camera.updateProjectionMatrix();camera.lookAt(center);renderer.render(scene,camera)})}
 if(signal.aborted||!live()){close();return close}signal.addEventListener('abort',close,{once:true});
 try{
  if(type==='bonsai')bonsai(group);else if(type==='book')front=book(group,t);else special(group,type,t);
  note.textContent=type==='bonsai'?'Original brick-built companion model adapted from the native botanical trophy.':type==='book'?'Edition-proportioned book. Cover, spine and back are typographic reconstructions unless private artwork is available.':type==='oracle-gear'?'Original Oracle equipment inspection model.':type==='replica'?'Symbolic 3D display replica; not the original native model.':'Companion reconstruction of the dedicated exhibit.';
  const b=new T.Box3().setFromObject(group);center=b.getCenter(new T.Vector3());radius=Math.max(.025,b.getSize(new T.Vector3()).length()/2);
  const a=new T.HemisphereLight(0xffefd7,0x64748b,2.1),k=new T.DirectionalLight(0xffe6c6,3),r=new T.DirectionalLight(0xb9d7ff,2);k.position.set(-3,4,5);r.position.set(3,3,-4);scene.add(a,k,r);
  renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,powerPreference:'low-power'});renderer.setPixelRatio(Math.min(1.5,devicePixelRatio||1));renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;
  observer=new ResizeObserver(schedule);observer.observe(canvas);document.addEventListener('visibilitychange',schedule);canvas.addEventListener('webglcontextlost',lost);
  const dist=()=>{const p=[...points.values()];return p.length===2?Math.hypot(p[0][0]-p[1][0],p[0][1]-p[1][1]):0};
  canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);pinch=dist()};
  canvas.onpointermove=e=>{if(!points.has(e.pointerId))return;const old=points.get(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);if(points.size===1){yaw-=(e.clientX-old[0])*.012;pitch=Math.max(-1.3,Math.min(1.3,pitch+(e.clientY-old[1])*.008))}else if(points.size===2){const next=dist();if(pinch>0)zoom=Math.max(.65,Math.min(2.4,zoom*next/pinch));pinch=next}schedule()};
  canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=e=>{points.delete(e.pointerId);pinch=dist()};
  canvas.onwheel=e=>{e.preventDefault();zoom=Math.max(.65,Math.min(2.4,zoom*Math.exp(-e.deltaY*.001)));schedule()};
  controls.onclick=e=>{const a=e.target.closest('button')?.dataset.cc1;if(a==='front'||a==='rear'||a==='reset'){yaw=a==='rear'?Math.PI:a==='reset'?.34:0;pitch=a==='reset'?.18:0;zoom=1}else if(a==='left')yaw-=Math.PI/6;else if(a==='right')yaw+=Math.PI/6;else if(a==='in')zoom=Math.min(2.4,zoom*1.2);else if(a==='out')zoom=Math.max(.65,zoom/1.2);schedule()};
  schedule();
  const src=t.id==='scholar:shea'&&front&&privateCover(cover);
  if(src){const im=new Image();im.onload=()=>{if(!alive()||im.width>2048||im.height>2048||!im.width||!im.height)return;const tex=new T.Texture(im);tex.colorSpace=T.SRGBColorSpace;tex.needsUpdate=true;front.material.map.dispose();front.material.map=tex;front.material.needsUpdate=true;note.textContent='Private front cover from your account. Spine and back are reconstructed.';schedule()};im.src=src}
  return close;
 }catch(e){if(alive()){status.textContent='3D preview unavailable on this device.';canvas.hidden=true;controls.hidden=true}close();throw e}
}
