/* EC7: read-only native-source character viewer, loaded only when opened. */
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const slots=['head','cape','neck','body','weapon','shield','hands','legs','feet','ring','ammo','tool'];
const palette={skin:[.78,.60,.46],hair:[.27,.20,.16],cloth:[.42,.39,.30],lining:[.20,.22,.23]};
const newAccessories=new Set(["Brickwright's mosaic pendant","Copperleaf amulet","Mossbound ring","Ring of Waking Threshold","Cutpurse buckle","Merchant’s coin purse","Dustgroove headphones"]);
const newGear=new Set(["Rune sword","Dragon sword","Dragon scimitar","Rune kiteshield","Dragon kiteshield","Iron axe","Rune axe","Dragon axe","Iron pickaxe","Rune pickaxe","Dragon pickaxe","Runewright's crystal staff","Resonance crystal staff"]);
const authored=n=>newAccessories.has(n)||newGear.has(n)||/^(Iron|Rune|Dragon) (full helm|platebody|platelegs|boots)$/.test(n);
const hex=s=>/^#[0-9a-f]{6}$/i.test(s||'')?[1,3,5].map(i=>parseInt(s.slice(i,i+2),16)/255):palette.cloth;
const norm=a=>{const n=Math.hypot(...a)||1;return a.map(x=>x/n)};
const sub=(a,b)=>a.map((x,i)=>x-b[i]),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const mix=(a,b,t)=>a.map((x,i)=>x+(b[i]-x)*t);
const safeFile=n=>typeof n==='string'&&/^[a-z0-9-]+\.bin$/.test(n);
// Bounded byte cache, not merely a count cap. Never retain player data.
export function cachePacket(cache,file,bytes,limit=16*1024*1024){
 if(!safeFile(file)||!(bytes instanceof ArrayBuffer)||bytes.byteLength>limit)return;
 cache.delete(file);let total=0;for(const value of cache.values())if(value instanceof ArrayBuffer)total+=value.byteLength;
 for(const [key,value] of cache){if(total+bytes.byteLength<=limit&&cache.size<32)break;if(value instanceof ArrayBuffer){total-=value.byteLength;cache.delete(key)}}
 cache.set(file,bytes);
}
export function projection(effective,lookup){
 const out={};
 for(const slot of slots){const value=effective?.[slot];if(typeof value!=='string'||!value||value==='hide')continue;const match=/^~65:([^:]+):(.+)$/.exec(value),name=match?match[2]:value,meta=lookup(name)||{};out[slot]={name,dye:match?.[1]||'',color:meta.c||meta.color||'',design:meta.design||'',newArt:authored(name)}}
 return out;
}
export function selection(manifest,gear){
 const name=s=>gear[s]?.name||'',meta=s=>manifest.items[name(s)]||gear[s]||{},d=s=>meta(s).design||'',metal=n=>/plate|helm|iron|steel|bronze|mithril|adamant|rune|dragon|sentinel|armou?r/i.test(n),ranger=n=>!!n&&!/peasant|novice|linen|apron|vest|scholar|robe|tunic|work|chef|toque/i.test(n),body=ranger(name('body'))&&!['apron','robe','coat','archivist'].includes(d('body')),head=d('head'),hood=head==='hood'||/hood|cowl/i.test(name('head')),closed=['fullhelm','greathelm'].includes(head)||/full helm|greathelm/i.test(name('head'));
 const art=manifest.authored||{},plateBody=!!art[name('body')]&&/platebody$/.test(name('body')),chosen=[];
 for(const g of manifest.groups){
  const n=g.name.toLowerCase();let slot='',visible=true;
  if(n.startsWith('ev_body_')){slot='body';visible=n.includes('ranger')===body}
  else if(n.startsWith('ev_arms_')){slot='hands';visible=n.includes('ranger')===body}
  else if(n.startsWith('ev_legs_')){slot='legs';visible=n.includes('ranger')===!!(name('legs')&&(metal(name('legs'))||ranger(name('legs'))))}
  else if(n.startsWith('ev_feet_')){slot='feet';visible=n.includes('ranger')===!!name('feet')}
  else if(n.startsWith('ev_hood_')){slot='head';visible=hood}
  else if(n.startsWith('ev_face_'))visible=!closed;
  else if(n.startsWith('ev_hair_'))visible=!hood&&(!name('head')||['circlet','goggles','spectacles','headphones','antler'].includes(head));
  else if(n.startsWith('ev_pauldron_')){slot='body';visible=d('body')==='brigandine'&&!plateBody}
  if(!visible)continue;
  const item=gear[slot]||{},color=manifest.dyes[item.dye]||manifest.items[item.name]?.color||item.color;
  let rgb=n.startsWith('ev_hair_')||n.includes('eyebrows')?palette.hair:n.includes('eyes')?[.62,.65,.59]:n.startsWith('ev_face_')||/regular_male|skin/i.test(g.material)?palette.skin:color?hex(color):palette.cloth;
  if(slot==='body'&&metal(name('body'))&&/regular_male|skin/i.test(g.material))rgb=palette.lining;
  const lining=(slot==='body'||slot==='hands')&&plateBody||['legs','feet'].includes(slot)&&!!art[name(slot)];
  if(lining&&!/regular_male|skin/i.test(g.material))rgb=palette.lining;
  chosen.push({...g,rgb,metal:!lining&&slot&&metal(name(slot))?1:0});
 }
 const pieces=[],missing=[],approx=[];
 for(const [slot,item] of Object.entries(gear)){
  const variants=art[item.name],original=variants?.default||variants?.[metal(name('body'))?'plated':'cloth'];
  if(original){pieces.push({...original,name:item.name,dye:manifest.dyes[item.dye]||null});if(item.dye&&newAccessories.has(item.name))approx.push(item.name+' (dye)');continue}
  const g=manifest.gear[item.name];
  if(item.newArt)approx.push(item.name);
  if(['body','hands','legs','feet'].includes(slot)||slot==='head'&&hood){if(!item.newArt)approx.push(item.name);continue}
  if(!g){missing.push(item.name);continue}
  pieces.push({...g,name:item.name,dye:manifest.dyes[item.dye]||null});
 }
 return {chosen,pieces,missing,approx:[...new Set(approx)]};
}
export function meshBase(buffer){
 if(buffer.byteLength<8)throw Error('Invalid body geometry');
 const d=new DataView(buffer),n=d.getUint32(0,true),m=d.getUint32(4,true);
 if(n<3||n>150000||m<3||m%3||buffer.byteLength!==8+n*24+m*4)throw Error('Invalid body geometry');
 const vertices=new Float32Array(buffer,8,n*6),indices=new Uint32Array(buffer,8+n*24,m);if(indices.some(i=>i>=n)||vertices.some(v=>!Number.isFinite(v)))throw Error('Invalid body geometry data');return {vertices,indices};
}
function gearMesh(buffer,g,bones,isolated=false){
 if(buffer.byteLength!==g.count*9||g.count>300000||g.count%3)throw Error('Invalid equipment geometry');
 const d=new DataView(buffer),out=new Float32Array(g.count*9),p=(n,f)=>bones[n]||f,hip=p('pelvis',[0,.92,0]),head=p('Head',[0,1.58,0]),neck=p('neck_01',[0,1.45,0]),right=p('hand_r',[.3,.9,0]),left=p('hand_l',[-.3,.9,0]),rs=right[0]>=left[0]?1:-1;
 const palm=side=>{const w=p('hand_'+side,side==='r'?right:left),j=['middle','index','ring'].map(n=>p(n+'_01_'+side,w));return mix(w,j.reduce((a,b)=>a.map((x,i)=>x+b[i]/3),[0,0,0]),.79)};
 let at=[0,0,0],angle=0,scale=1,sx=1;
 switch(g.slot){
 case 'weapon':{const side=g.design==='longbow'?'l':'r';at=palm(side);sx=side==='r'?rs:-rs;angle=sx*.10;break}
 case 'shield':at=mix(palm('l'),p('lowerarm_l',left),.27);at=at.map((x,i)=>x+[-rs*.035,0,.072][i]);sx=rs;break;
 case 'head':at=head.map((x,i)=>x+[0,.063,.012][i]);scale=['fullhelm','greathelm','openhelm'].includes(g.design)?1.08:.88;break;
 case 'neck':at=mix(neck,hip,.18).map((x,i)=>x+[0,0,.17][i]);break;
 case 'ring':at=p('ring_01_r',right);break;
 case 'tool':at=hip.map((x,i)=>x+[.20,.23,-.20][i]);angle=-.05;break;
 case 'ammo':at=neck.map((x,i)=>x+[.10,-.18,-.16][i]);break;
 }
 if(isolated){at=[0,0,0];angle=0;scale=1;sx=1}
 const cos=Math.cos(angle),sin=Math.sin(angle),dye=g.dye?hex(g.dye):null;
 for(let i=0;i<g.count;i+=3){
  const pts=[],colors=[];
  for(let k=0;k<3;k++){const o=(i+k)*9,x=d.getInt16(o,true)/8192*scale*sx,y=d.getInt16(o+2,true)/8192*scale,z=d.getInt16(o+4,true)/8192*scale;pts.push([at[0]+x*cos-y*sin,at[1]+x*sin+y*cos,at[2]+z]);const c=[6,7,8].map(j=>d.getUint8(o+j)/255);colors.push(dye?c.map((v,j)=>v*(.35+.65*dye[j])):c)}
  const normal=norm(cross(sub(pts[1],pts[0]),sub(pts[2],pts[0])));
  for(let k=0;k<3;k++)out.set([...pts[k],...normal,...colors[k]],(i+k)*9);
 }
 return out;
}
export function authoredMesh(buffer,g){
 const d=new DataView(buffer);if(buffer.byteLength<8||d.getUint32(0,true)!==0x39434545||d.getUint32(4,true)!==g.count||!Number.isInteger(g.count)||g.count<3||g.count>150000||g.count%3||buffer.byteLength!==8+g.count*16)throw Error('Invalid authored geometry');
 const out=new Float32Array(g.count*11),dye=g.dye?hex(g.dye):null;
 for(let i=0;i<g.count;i++){const o=8+i*16,mask=d.getUint8(o+14),p=[0,2,4].map(j=>d.getInt16(o+j,true)/8192),n=norm([6,7,8].map(j=>d.getInt8(o+j)/127));if(mask>2)throw Error('Invalid dye mask');let rgb=[9,10,11].map(j=>d.getUint8(o+j)/255);if(dye&&mask)rgb=mask===2?dye.map(v=>v+(1-v)*.23):dye;out.set([...p,...n,...rgb,d.getUint8(o+12)/255,d.getUint8(o+13)/255],i*11)}
 return out;
}
// EC10: fit to a rotation-safe bounding sphere, including long carried weapons.
export function meshBounds(data,stride){
 if(!Number.isInteger(stride)||stride<3||data.length<stride||data.length%stride)throw Error('Invalid framing geometry');
 const lo=[Infinity,Infinity,Infinity],hi=[-Infinity,-Infinity,-Infinity];
 for(let i=0;i<data.length;i+=stride)for(let k=0;k<3;k++){const v=data[i+k];if(!Number.isFinite(v))throw Error('Invalid framing coordinate');lo[k]=Math.min(lo[k],v);hi[k]=Math.max(hi[k],v)}return [lo,hi];
}
export function framing(bounds){const center=mix(bounds[0],bounds[1],.5),radius=Math.max(.005,Math.hypot(...sub(bounds[1],bounds[0]))*.5);return {center,radius}}
export function inspectionPiece(manifest,gear,slot){const item=gear[slot];if(!item)return null;return selection(manifest,gear).pieces.find(g=>g.name===item.name)||null}
const vertex='attribute vec2 finish;varying vec2 surface;attribute vec3 p;attribute vec3 n;attribute vec3 c;uniform vec2 rot;uniform vec2 frame;uniform float zoom;uniform vec3 center;varying vec3 col;varying vec3 normal;void main(){float a=rot.x,b=rot.y;mat3 R=mat3(cos(a),0.,-sin(a),0.,1.,0.,sin(a),0.,cos(a));mat3 T=mat3(1.,0.,0.,0.,cos(b),sin(b),0.,-sin(b),cos(b));vec3 q=T*R*(p-center);normal=T*R*n;col=c;surface=finish;gl_Position=vec4(q.x*zoom*frame.x,q.y*zoom*frame.y,-q.z*zoom*.35,1.);}';
const fragment='precision mediump float;varying vec3 col;varying vec3 normal;varying vec2 surface;uniform vec3 light;uniform vec3 warmth;void main(){vec3 N=normalize(normal);if(N.z<0.)N=-N;vec3 L=normalize(light);float diffuse=max(0.,dot(N,L));float fill=max(0.,dot(N,normalize(vec3(.8,.15,.4))));float metal=surface.x,rough=surface.y;vec3 H=normalize(L+vec3(0.,0.,1.));float spec=pow(max(0.,dot(N,H)),mix(90.,6.,rough));float rim=pow(1.-abs(N.z),2.);vec3 R=reflect(vec3(0.,0.,-1.),N);float strip=pow(max(0.,1.-abs(R.x+.35)*1.6),mix(10.,2.,rough))*smoothstep(-.4,.8,R.y);vec3 color=col*(.36+.56*diffuse*warmth+.22*fill)+mix(vec3(.08),col*.72,metal)*spec*(1.-rough*.65)+metal*strip*vec3(.18,.20,.23)+vec3(.12)*rim;gl_FragColor=vec4(clamp(color,0.,1.),1.);}';
function makeRenderer(canvas,manifest){
 const gl=canvas.getContext('webgl',{alpha:true,antialias:true,preserveDrawingBuffer:false,powerPreference:'low-power'});
 if(!gl)throw Error('3D unavailable');const ext=gl.getExtension('OES_element_index_uint');
 const shaders=[],buffers=[],draws=[],program=gl.createProgram();let bounds=null;
 function include(data,stride){const b=meshBounds(data,stride);bounds=bounds?[bounds[0].map((v,i)=>Math.min(v,b[0][i])),bounds[1].map((v,i)=>Math.max(v,b[1][i]))]:b}
 function shader(type,src){const s=gl.createShader(type);shaders.push(s);gl.shaderSource(s,src);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error('Shader unavailable');gl.attachShader(program,s)}
 let disposed=false;function dispose(){if(disposed)return;disposed=true;gl.useProgram(null);for(const b of buffers)gl.deleteBuffer(b);for(const s of shaders)gl.deleteShader(s);gl.deleteProgram(program);buffers.length=0;shaders.length=0;draws.length=0;gl.getExtension('WEBGL_lose_context')?.loseContext()}
 try{shader(gl.VERTEX_SHADER,vertex);shader(gl.FRAGMENT_SHADER,fragment);gl.linkProgram(program);if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error('3D unavailable');gl.useProgram(program)}catch(e){dispose();throw e}
 const attr=Object.fromEntries(['p','n','c','finish'].map(k=>[k,gl.getAttribLocation(program,k)])),u=Object.fromEntries(['rot','frame','zoom','center','light','warmth'].map(k=>[k,gl.getUniformLocation(program,k)]));
 function buffer(target,data){const b=gl.createBuffer();if(!b)throw Error('GPU buffer unavailable');buffers.push(b);gl.bindBuffer(target,b);gl.bufferData(target,data,gl.STATIC_DRAW);if(gl.getError()!==gl.NO_ERROR)throw Error('GPU upload failed');return b}
 function addBase(data,g){
  let verts=data.vertices,indices=data.indices,indexType=gl.UNSIGNED_INT;include(verts,6);
  if(!ext){if(verts.length/6>65535)throw Error('Index budget');indices=new Uint16Array(indices);indexType=gl.UNSIGNED_SHORT}
  draws.push({v:buffer(gl.ARRAY_BUFFER,verts),i:buffer(gl.ELEMENT_ARRAY_BUFFER,indices),count:indices.length,type:indexType,color:g.rgb,metal:g.metal,stride:24});
 }
 function addGear(data){include(data,9);draws.push({v:buffer(gl.ARRAY_BUFFER,data),count:data.length/9,metal:1,stride:36})}
 function addAuthored(data){include(data,11);draws.push({v:buffer(gl.ARRAY_BUFFER,data),count:data.length/11,stride:44,authored:true})}
 function draw(yaw,pitch,zoom,lighting='studio'){
  const lights={studio:[[-.48,.72,.56],[1.05,1,.91]],daylight:[[-.28,.92,.35],[.91,1,1.08]],forge:[[.67,.31,.52],[1.3,.86,.61]]},[light,warmth]=lights[lighting]||lights.studio;
  if(document.hidden||gl.isContextLost())return;const ratio=Math.min(1.5,devicePixelRatio||1),w=Math.max(1,Math.round(canvas.clientWidth*ratio)),h=Math.max(1,Math.round(canvas.clientHeight*ratio));if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h}
  gl.viewport(0,0,w,h);gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);
  gl.uniform2f(u.rot,yaw,pitch);gl.uniform2f(u.frame,Math.min(1,h/w),Math.min(1,w/h));const f=framing(bounds||manifest.bounds);gl.uniform1f(u.zoom,zoom*.91/f.radius);gl.uniform3fv(u.center,f.center);gl.uniform3fv(u.light,light);gl.uniform3fv(u.warmth,warmth);
  for(const d of draws){gl.bindBuffer(gl.ARRAY_BUFFER,d.v);for(const [k,off] of [['p',0],['n',12]]){gl.enableVertexAttribArray(attr[k]);gl.vertexAttribPointer(attr[k],3,gl.FLOAT,false,d.stride,off)}
   if(d.color){gl.disableVertexAttribArray(attr.c);gl.vertexAttrib3fv(attr.c,d.color)}else{gl.enableVertexAttribArray(attr.c);gl.vertexAttribPointer(attr.c,3,gl.FLOAT,false,d.stride,24)}
   if(d.authored){gl.enableVertexAttribArray(attr.finish);gl.vertexAttribPointer(attr.finish,2,gl.FLOAT,false,d.stride,36)}else{gl.disableVertexAttribArray(attr.finish);gl.vertexAttrib2f(attr.finish,d.metal||0,d.metal ? .45 : .8)}if(d.i){gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,d.i);gl.drawElements(gl.TRIANGLES,d.count,d.type,0)}else gl.drawArrays(gl.TRIANGLES,0,d.count);
  }
 }
 return {draw,addBase,addGear,addAuthored,dispose};
}
async function mountLegacy(root,gear,{live,signal,assets=new Map(),inspectSlot=null}){
 const status=root.querySelector('[data-ec7-status]'),canvas=root.querySelector('canvas'),notes=root.querySelector('[data-ec7-notes]'),controls=root.querySelector('[data-ec7-controls]');
 let renderer=null,frame=0,closed=false,yaw=inspectSlot ? .35 : 0,pitch=0,zoom=1,points=new Map(),pinch=0,observer,lighting='studio';
 const alive=()=>!closed&&!signal.aborted&&live()&&root.isConnected;
 const cleanup=()=>{if(closed)return;closed=true;cancelAnimationFrame(frame);observer?.disconnect();document.removeEventListener('visibilitychange',schedule);signal.removeEventListener('abort',cleanup);canvas.removeEventListener('webglcontextlost',contextLost);canvas.onpointerdown=canvas.onpointermove=canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=null;controls.onclick=null;const light=root.querySelector('[data-ec10-light]');if(light)light.onchange=null;renderer?.dispose();renderer=null;points.clear()};
 function contextLost(e){e.preventDefault();fail('3D context lost. Reopen the preview to retry.')}
 if(signal.aborted)return cleanup();signal.addEventListener('abort',cleanup,{once:true});
 function fail(message){if(alive()){status.textContent=message;canvas.hidden=true;controls.hidden=true}cleanup()}
 function schedule(){if(!alive()||document.hidden||!renderer||frame)return;frame=requestAnimationFrame(()=>{frame=0;if(alive())try{renderer.draw(yaw,pitch,zoom,lighting)}catch{fail('3D preview unavailable. Equipment details remain available.')}})}
 try{
  const get=async path=>{const res=await fetch('./ec7/'+path,{signal,credentials:'same-origin'});if(!res.ok)throw Error('Preview asset unavailable');return res};
  const m=assets.get('manifest.json')||await (await get('manifest.json')).json();if(!alive())return cleanup();assets.set('manifest.json',m);if(m.schema!==1||!Array.isArray(m.groups)||!Array.isArray(m.bounds))throw Error('Preview format');
  const all=selection(m,gear),piece=inspectSlot?all.pieces.find(g=>g.name===gear[inspectSlot]?.name)||null:null;
  if(inspectSlot&&!piece){status.textContent='Individual geometry not available for this item. Its icon and equipment details remain available.';notes.textContent='This item has no standalone exported model.';cleanup();return cleanup}
  const chosen=inspectSlot?{chosen:[],pieces:[piece],missing:[],approx:[]}:all,names=[...chosen.missing,...chosen.approx];
  notes.textContent=names.length?'Simplified or unavailable geometry: '+[...new Set(names)].join(', ')+'. Cape cloth, base mesh textures and some dyes remain simplified.':'Original native geometry · fixed idle pose · simplified base mesh textures.';
  if(inspectSlot)notes.textContent=piece.format==='ec9-v1'?'Original fitted native assembly · fixed geometry · studio lighting.':'Legacy native mesh · simplified materials.';
  renderer=makeRenderer(canvas,m);
  const load=async file=>{if(!safeFile(file))throw Error('Preview asset path');if(assets.has(file)){const b=assets.get(file);cachePacket(assets,file,b);return b}const b=await (await get(file)).arrayBuffer();if(alive())cachePacket(assets,file,b);return b};
  for(const g of chosen.chosen){const b=await load(g.file);if(!alive())return cleanup();renderer.addBase(meshBase(b),g)}
  for(const g of chosen.pieces){const b=await load(g.file);if(!alive())return cleanup();if(g.format==='ec9-v1')renderer.addAuthored(authoredMesh(b,g));else renderer.addGear(gearMesh(b,g,m.bones,!!inspectSlot))}
  if(!alive())return cleanup();status.textContent='Drag to rotate · pinch to zoom';controls.hidden=false;canvas.hidden=false;
  observer=new ResizeObserver(schedule);observer.observe(canvas);document.addEventListener('visibilitychange',schedule);
  const dist=()=>{const p=[...points.values()];return p.length===2?Math.hypot(p[0][0]-p[1][0],p[0][1]-p[1][1]):0};
  canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);pinch=dist()};
  canvas.onpointermove=e=>{if(!points.has(e.pointerId))return;const old=points.get(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);if(points.size===1){yaw+=(e.clientX-old[0])*.012;pitch=Math.max(-.55,Math.min(.55,pitch+(e.clientY-old[1])*.008))}else if(points.size===2){const next=dist();if(pinch>0)zoom=Math.max(.65,Math.min(2.4,zoom*next/pinch));pinch=next}schedule()};
  canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=e=>{points.delete(e.pointerId);pinch=dist()};
  controls.onclick=e=>{const a=e.target.closest('button')?.dataset.ec7Control;if(!a)return;if(a==='front'){yaw=0;pitch=0;zoom=1}else if(a==='back'){yaw=Math.PI;pitch=0}else if(a==='in')zoom=Math.min(2.4,zoom*1.2);else if(a==='out')zoom=Math.max(.65,zoom/1.2);schedule()};
  const lightingSelect=root.querySelector('[data-ec10-light]');if(lightingSelect)lightingSelect.onchange=()=>{lighting=lightingSelect.value;canvas.closest('.ec7-stage').dataset.light=lighting;schedule()};
  canvas.addEventListener('webglcontextlost',contextLost,{once:true});
  schedule();return cleanup;
 }catch(e){fail('3D preview unavailable. Equipment details remain available.');return cleanup}
}
export function view(name,gear,icon,live,interactive=false,inspectSlot=null){
 const rows=slots.map(slot=>{const i=gear[slot];return (interactive?'<button type="button" class="ec7-slot" data-ec8-slot-button="'+slot+'" aria-label="Try '+slot+' equipment">':'<div class="ec7-slot">')+(i?icon(i.name):'<span class="ec7-empty">◇</span>')+'<span><small>'+esc(slot)+'</small><b>'+esc(i?.name||'Empty')+'</b>'+(i?.dye?'<small>'+esc(i.dye)+' dye</small>':'')+'</span>'+(interactive?'</button>':'</div>')}).join('');
 const item=inspectSlot?gear[inspectSlot]:null;if(!item)inspectSlot=null;
 return '<section class="ec7-character'+(inspectSlot?' ec10-isolated':'')+'"><h2>'+esc(item?.name||'Character')+'</h2><p class="ec7-player">'+esc(item?'Individual equipment inspection':name)+'</p><div class="ec7-stage" data-light="studio"><div class="ec10-plinth" aria-hidden="true"></div><canvas hidden aria-label="Interactive native-source '+(item?'equipment':'character')+' preview"></canvas><p data-ec7-status role="status">'+(live?'Loading native-source preview…':'Waiting for character sync…')+'</p></div><div data-ec7-controls hidden><button class="btn" data-ec7-control="front">Front</button><button class="btn" data-ec7-control="back">Rear</button><button class="btn" data-ec7-control="in">Zoom +</button><button class="btn" data-ec7-control="out">Zoom −</button><label class="ec10-light">Lighting<select data-ec10-light><option value="studio">Studio</option><option value="daylight">Daylight</option><option value="forge">Forge</option></select></label></div><p data-ec7-notes class="tiny"></p>'+(inspectSlot?'<div class="ec10-item-caption">'+icon(item.name)+'<span>'+esc(inspectSlot)+(item.dye?' · '+esc(item.dye)+' dye':'')+'</span></div>':'<h3>Displayed equipment</h3><div class="ec7-slots">'+rows+'</div>')+'<button class="btn" data-ec7-close>Close</button></section>';
}

/* EC8: session-only fitting room. No save, ownership or entitlement mutations. */
export function trialGear(baseline,slot,name,owned,lookup){
 const draft={...baseline};
 if(!slots.includes(slot))return draft;
 if(name==='')delete draft[slot];
 else if(owned.some(i=>i.name===name&&i.slot===slot)){
  const projected=projection({[slot]:name},lookup);
  if(projected[slot])draft[slot]=projected[slot];
 }
 return draft;
}
export function fittingRoom(root,baseline,{name,owned,equipped,lookup,icon,live,signal,close,review}){
 const options=owned.filter(i=>slots.includes(i.slot)).slice().sort((a,b)=>a.name.localeCompare(b.name));
 let slot='body',choice=null,compare=false,active=null,lastKey=null,inspect=false;const trials=new Map(),assets=new Map();
 root.innerHTML='<section class="ec8-room"><h2>Fitting room</h2><p class="tiny">Try owned equipment without saving. Compare with your current outfit. An existing cosmetic can still cover an equipped item after confirmation.</p><div class="ec8-controls"><label>Equipment slot<select data-ec8-slot>'+slots.map(s=>'<option value="'+s+'"'+(s===slot?' selected':'')+'>'+esc(s)+'</option>').join('')+'</select></label><label>Try on<select data-ec8-item></select></label><div class="ec8-actions"><button type="button" class="btn" data-ec8-compare aria-pressed="false">Compare current</button><button type="button" class="btn" data-ec8-reset>Reset outfit</button><button type="button" class="btn" data-ec8-showcase aria-pressed="false">Showcase</button><button type="button" class="btn" data-ec10-inspect aria-pressed="false">Inspect selected item</button></div><p data-ec8-summary class="tiny" role="status"></p><button type="button" class="btn" data-ec8-review disabled>Review equipment change</button></div><div data-ec8-preview></div></section>';
 const select=root.querySelector('[data-ec8-item]'),preview=root.querySelector('[data-ec8-preview]'),summary=root.querySelector('[data-ec8-summary]'),confirm=root.querySelector('[data-ec8-review]'),comparison=root.querySelector('[data-ec8-compare]');
 function choices(){
  select.innerHTML='<option value="current">Current appearance</option><option value="empty">Empty slot</option>'+options.filter(i=>i.slot===slot).map(i=>'<option value="item:'+esc(i.name)+'">'+esc(i.name)+(i.eligible?'':' (requirements unmet)')+'</option>').join('');
  select.value=choice===null?'current':choice===''?'empty':'item:'+choice;
 }
 function paint(){
  if(!live()||signal.aborted)return;
  let draft=baseline;for(const [s,n] of trials)draft=trialGear(draft,s,n,options,lookup);
  const target=choice===''?equipped[slot]:choice;
  const candidate=options.find(i=>i.name===target&&i.slot===slot);
  const changed=choice!==null&&(choice===''?!!equipped[slot]:choice!==equipped[slot]&&candidate?.eligible);
  confirm.disabled=!changed||compare;confirm.textContent=choice===''?'Review unequip':'Review equipment change';
  comparison.setAttribute('aria-pressed',String(compare));comparison.disabled=trials.size===0;
  comparison.textContent=compare?'Return to trial':'Compare current';
  summary.textContent=compare?'Showing current outfit for comparison':trials.size===0?'Current outfit · no changes':trials.size+' trial slot(s) · '+(choice===null?'select an item for '+slot:choice===''?'empty '+slot+' slot':choice+(candidate?.eligible?'':' · requirements unmet'))+'. Nothing has been saved.';
  const display=compare?baseline:draft,inspectButton=root.querySelector('[data-ec10-inspect]');if(!display[slot])inspect=false;
  inspectButton.disabled=!display[slot];inspectButton.setAttribute('aria-pressed',String(inspect));inspectButton.textContent=inspect?'Return to character':'Inspect selected item';
  const key=JSON.stringify([display,inspect?slot:null]);
  if(key===lastKey){for(const b of preview.querySelectorAll('[data-ec8-slot-button]'))b.setAttribute('aria-pressed',String(b.dataset.ec8SlotButton===slot));return}
  lastKey=key;active?.abort();const next=new AbortController();active=next;
  preview.innerHTML=view(name,display,icon,true,true,inspect?slot:null);
  for(const b of preview.querySelectorAll('[data-ec8-slot-button]')){b.setAttribute('aria-pressed',String(b.dataset.ec8SlotButton===slot));b.onclick=()=>{selectSlot(b.dataset.ec8SlotButton);select.focus({preventScroll:true})}}
  preview.querySelector('[data-ec7-close]').onclick=close;
  void mount(preview,compare?baseline:draft,{live:()=>live()&&active===next,signal:next.signal,assets,inspectSlot:inspect?slot:null});
 }
 function selectSlot(s){if(!slots.includes(s))return;slot=s;root.querySelector('[data-ec8-slot]').value=s;choice=trials.has(slot)?trials.get(slot):null;compare=false;choices();paint()}
 root.querySelector('[data-ec8-slot]').onchange=e=>selectSlot(e.target.value);
 select.onchange=()=>{choice=select.value==='current'?null:select.value==='empty'?'':select.value.slice(5);if(choice===null)trials.delete(slot);else trials.set(slot,choice);compare=false;paint()};
 comparison.onclick=()=>{compare=!compare;paint()};
 root.querySelector('[data-ec10-inspect]').onclick=()=>{inspect=!inspect;paint()};
 root.querySelector('[data-ec8-reset]').onclick=()=>{inspect=false;trials.clear();choice=null;compare=false;choices();paint()};
 confirm.onclick=()=>{if(!live()||confirm.disabled)return;review(slot,choice,equipped[slot])};
 root.querySelector('[data-ec8-showcase]').onclick=e=>{const b=e.currentTarget,enabled=b.getAttribute('aria-pressed')!=='true';b.setAttribute('aria-pressed',String(enabled));b.textContent=enabled?'Exit showcase':'Showcase';root.querySelector('.ec8-room').classList.toggle('ec8-showcase',enabled);if(enabled)preview.querySelector('.ec7-stage')?.scrollIntoView({block:'nearest'})};
 signal.addEventListener('abort',()=>{active?.abort();assets.clear()},{once:true});
 choices();paint();
}

// Tripo review is explicit until approved runtime art is published. No account data writes.
export async function mount(root,gear,options){
 const {signal,live,inspectSlot}=options;if(inspectSlot)return mountLegacy(root,gear,options);
 let selected=null;try{const r=await fetch('./ma/catalog.json',{signal,credentials:'same-origin'});if(r.ok)selected=await r.json()}catch{}
 if(signal.aborted||!live()||!root.isConnected)return ()=>{};
 const stage=root.querySelector('.ec7-stage'),status=root.querySelector('[data-ec7-status]');
 const replaceCanvas=()=>{const c=root.querySelector('canvas');c.replaceWith(c.cloneNode(false));};
 if(selected?.base){try{const mod=await import('./mobile-avatar-tripo.mjs');return await mod.mountTripo(root,gear,{signal,live,manifest:selected})}catch{if(signal.aborted||!live())return ()=>{};replaceCanvas()}}
 let cleanup=await mountLegacy(root,gear,options);if(signal.aborted||!live()||!root.isConnected)return cleanup;
 const label=document.createElement('label');label.className='tiny';label.textContent='Tripo source review (local GLB; high memory, no fitted equipment) ';const input=document.createElement('input');input.type='file';input.accept='.glb';label.append(input);stage.after(label);
 let review=null;input.onchange=async()=>{const file=input.files?.[0];if(!file||signal.aborted||!live())return;input.disabled=true;review?.();review=null;cleanup?.();cleanup=null;replaceCanvas();status.textContent='Loading local Tripo source…';try{const mod=await import('./mobile-avatar-tripo.mjs');review=await mod.mountTripo(root,gear,{signal,live,localFile:file})}catch{if(!signal.aborted&&live()){replaceCanvas();cleanup=await mountLegacy(root,gear,options);}}finally{input.value='';input.disabled=false}};
 const end=()=>{input.onchange=null;label.remove();review?.();cleanup?.()};signal.addEventListener('abort',end,{once:true});return end;
}
