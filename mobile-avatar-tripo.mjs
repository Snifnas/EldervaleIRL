import * as T from './ma/three.module.js';
import {GLTFLoader} from './ma/GLTFLoader-r160.js';
import {MeshoptDecoder} from './ma/meshopt-decoder-r160.js';
import {validateCatalog,outfit,inspectGLB,previewYaw,fitDistance,assetId} from './mobile-avatar-tripo-contract.mjs';
import {attachSharedSkin,maskBaseTriangles} from './mobile-avatar-shared-skin.mjs';
import {validPreviewModel} from './shared/skins/wardrobe.mjs';
export async function catalog(signal){const r=await fetch('./ma/catalog.json',{signal,credentials:'same-origin'});if(!r.ok)throw Error('Tripo catalogue unavailable');return validateCatalog(await r.json())}
function disposeObject(o){const textures=new Set(),mats=new Set(),geos=new Set();o.traverse(n=>{if(n.geometry)geos.add(n.geometry);for(const m of (Array.isArray(n.material)?n.material:[n.material]).filter(Boolean)){mats.add(m);for(const v of Object.values(m))if(v?.isTexture)textures.add(v)}});for(const t of textures){t.image?.close?.();t.dispose()}for(const m of mats)m.dispose();for(const g of geos)g.dispose()}
export async function mountTripo(root,gear,{signal,live,manifest,localFile=null,inspectSlot=null,fullSkin=false}){
 const canvas=root.querySelector('canvas'),status=root.querySelector('[data-ec7-status]'),notes=root.querySelector('[data-ec7-notes]'),controls=root.querySelector('[data-ec7-controls]');
 const lightSelect=root.querySelector('[data-ec10-light]');
 const scene=new T.Scene(),group=new T.Group();scene.add(group);const camera=new T.PerspectiveCamera(33,1,.01,100);
 let renderer,observer,frame=0,closed=false,rigged=false,yaw=0,pitch=0,zoom=1,center=new T.Vector3(),corners=[],points=new Map(),pinch=0;
 const alive=()=>!closed&&!signal.aborted&&live()&&root.isConnected;
 const cleanup=()=>{if(closed)return;closed=true;cancelAnimationFrame(frame);observer?.disconnect();document.removeEventListener('visibilitychange',schedule);signal.removeEventListener('abort',cleanup);canvas.removeEventListener('webglcontextlost',lost);canvas.onpointerdown=canvas.onpointermove=canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=null;controls.onclick=null;if(lightSelect)lightSelect.onchange=null;disposeObject(group);renderer?.dispose();renderer?.forceContextLoss();points.clear()};
 function lost(e){e.preventDefault();status.textContent='Tripo preview unavailable. Reopen to retry.';canvas.hidden=true;controls.hidden=true;cleanup()}
 const fill=new T.HemisphereLight(0xffefd7,0x697a91,2.1),key=new T.DirectionalLight(0xffe6c6,3),rim=new T.DirectionalLight(0xb9d7ff,2);key.position.set(-3,4,5);rim.position.set(3,3,-4);scene.add(fill,key,rim);
 function visibleBounds(root){scene.updateMatrixWorld(true);const box=new T.Box3(),point=new T.Vector3();root.traverseVisible(n=>{if(!n.isMesh||!n.geometry?.attributes.position)return;if(n.isSkinnedMesh)n.skeleton.update();for(let i=0;i<n.geometry.attributes.position.count;i++){n.getVertexPosition(i,point);point.applyMatrix4(n.matrixWorld);box.expandByPoint(point)}});if(box.isEmpty()||!Number.isFinite(box.min.x+box.max.y+box.max.z))throw Error('Invalid character bounds');return box}
 function schedule(){if(!alive()||document.hidden||!renderer||frame)return;frame=requestAnimationFrame(()=>{frame=0;if(!alive()||document.hidden)return;const w=Math.max(1,canvas.clientWidth),h=Math.max(1,canvas.clientHeight);renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();const dir=new T.Vector3(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),Math.cos(yaw)*Math.cos(pitch)),right=new T.Vector3().crossVectors(new T.Vector3(0,1,0),dir).normalize(),up=new T.Vector3().crossVectors(dir,right);const ext=[0,0,0];for(const q of corners){ext[0]=Math.max(ext[0],Math.abs(q.dot(right)));ext[1]=Math.max(ext[1],Math.abs(q.dot(up)));ext[2]=Math.max(ext[2],Math.abs(q.dot(dir)))}const d=fitDistance(ext,Math.tan(camera.fov*Math.PI/360),camera.aspect)/zoom;camera.position.copy(center).addScaledVector(dir,d);camera.lookAt(center);camera.updateMatrixWorld(true);renderer.render(scene,camera);const stage=canvas.closest('.ec7-stage');if(stage){const projected=corners.map(q=>q.clone().add(center).project(camera));stage.dataset.tripoView=String(Math.round(Math.cos(yaw)*1000)/1000);stage.dataset.tripoFrame=JSON.stringify([Math.min(...projected.map(q=>q.x)),Math.max(...projected.map(q=>q.x)),Math.min(...projected.map(q=>q.y)),Math.max(...projected.map(q=>q.y))]);}})}
 if(signal.aborted)return cleanup;signal.addEventListener('abort',cleanup,{once:true});
 try{
  const loader=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
  async function load(a,raw,isBase=false){let b;if(raw)b=await raw.arrayBuffer();else{const res=await fetch('./ma/'+a.file,{signal,credentials:'same-origin'});if(!res.ok)throw Error('Tripo asset unavailable');b=await res.arrayBuffer();if(b.byteLength!==a.bytes)throw Error('Tripo length mismatch');const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',b)),x=>x.toString(16).padStart(2,'0')).join('');if(hash!==a.sha256)throw Error('Tripo hash mismatch')}
   inspectGLB(b,{allowSkin:isBase||a?.skin==='shared'});if(!alive())throw Error('Cancelled');const gltf=await loader.parseAsync(b,'');if(!alive()){disposeObject(gltf.scene);throw Error('Cancelled')}const o=gltf.scene;if(a){o.position.fromArray(a.position);o.rotation.set(...a.rotation);o.scale.fromArray(a.scale)}return o;
  }
  function dyePiece(piece,a){if(!a.dye)return;piece.traverse(n=>{if(!n.isMesh)return;for(const m of (Array.isArray(n.material)?n.material:[n.material]))if(m?.color)m.color.multiply(new T.Color(a.dye).lerp(new T.Color(0xffffff),.35));});}
  let result,rendered=[];
  if(inspectSlot){const item=gear[inspectSlot],a=manifest.items[assetId(item?.name||'')];if(!a||a.slot!==inspectSlot||a.skin!=='rigid')throw Error('Exact rigid equipment unavailable');const piece=await load({...a,position:[0,0,0]},null);dyePiece(piece,{dye:manifest.dyes?.[item.dye]});group.add(piece);rendered.push(item.name);result={pieces:[a],missing:[],dyed:[]};}
  else {
  const base=await load(localFile?null:manifest.base,localFile,true);group.add(base);
  base.traverse(n=>{if(n.isSkinnedMesh)rigged=true});
  yaw=previewYaw('front',rigged);
  if(localFile||fullSkin){if(localFile)base.rotation.y=rigged?0:Math.PI/2;const b=visibleBounds(base),s=b.getSize(new T.Vector3());base.scale.setScalar(1.75/Math.max(.001,s.y));base.updateMatrixWorld(true);const bb=visibleBounds(base),mid=bb.getCenter(new T.Vector3());base.position.set(-mid.x,-bb.min.y,-mid.z)}
  result=localFile?{pieces:[],missing:Object.values(gear).map(i=>i.name),dyed:[]}:outfit(manifest,gear);
  const coverages=[];
  for(const a of result.pieces){
   const masks=a.hide.map(n=>base.getObjectByName(n));if(masks.some(n=>!n)){result.missing.push(a.name+' (coverage not fitted)');continue}
   const piece=await load(a,null);
   if(a.skin==='shared'){
    // A verified, version-pinned triangle mask is mandatory for merged body art.
    try{if(!rigged||a.baseSha256!==manifest.base.sha256)throw Error('Shared rig required');attachSharedSkin(base,piece,group);coverages.push(a.coverage);rendered.push(a.name);}
    catch(e){disposeObject(piece);throw e;}
   }else if(a.skin==='rigid'){
    try{if(!rigged||a.baseSha256!==manifest.base.sha256)throw Error('Rigid fit requires exact base');const heads=[];base.traverse(n=>{if(n.isBone&&(n.name===a.bone||n.name===a.bone.replace(':','')))heads.push(n)});if(heads.length!==1)throw Error('Head bone unavailable');const target=base.getObjectByName(a.coverage.node);if(!target?.isSkinnedMesh||target.geometry.index?.count!==a.coverage.indexCount)throw Error('Rigid coverage mismatch');dyePiece(piece,a);group.add(piece);group.updateWorldMatrix(true,true);heads[0].attach(piece);coverages.push(a.coverage);rendered.push(a.name);}
    catch(e){piece.removeFromParent();disposeObject(piece);result.missing.push(a.name+' (rigid fit unavailable)');}
   }else{group.add(piece);for(const n of masks)n.visible=false;rendered.push(a.name);}
  }
  maskBaseTriangles(base,coverages);
  }
  canvas.closest('.ec7-stage').dataset.tripoEquipment=JSON.stringify(rendered);
  if(!alive())return cleanup;
  const box=visibleBounds(group);box.getCenter(center);corners=[];for(const x of [box.min.x,box.max.x])for(const y of [box.min.y,box.max.y])for(const z of [box.min.z,box.max.z])corners.push(new T.Vector3(x,y,z).sub(center));canvas.style.width='100%';canvas.style.display='block';
  renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,powerPreference:'low-power'});renderer.setPixelRatio(Math.min(1.5,devicePixelRatio||1));renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;
  status.textContent='Drag to rotate · pinch to zoom';notes.textContent=(inspectSlot?'Actual supplied Iron full helm · isolated model.':localFile?'Local Tripo source review · orientation provisional · no equipment fitted.':fullSkin?'Full skin GLB · fixed pose.':'Tripo companion avatar · fixed pose.')+(result.pieces.some(a=>a.preview)?' Preview armour fitted for fixed pose; native validation pending.':'')+(result.missing.length?' Missing 3D equipment: '+result.missing.join(', ')+'.':'')+(result.dyed.length?' Dyes not yet authored: '+result.dyed.join(', ')+'.':'');canvas.hidden=false;controls.hidden=false;
  observer=new ResizeObserver(schedule);observer.observe(canvas);document.addEventListener('visibilitychange',schedule);canvas.addEventListener('webglcontextlost',lost);
  const dist=()=>{const p=[...points.values()];return p.length===2?Math.hypot(p[0][0]-p[1][0],p[0][1]-p[1][1]):0};
  canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);pinch=dist()};
  canvas.onpointermove=e=>{if(!points.has(e.pointerId))return;const old=points.get(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);if(points.size===1){yaw-=(e.clientX-old[0])*.012;pitch=Math.max(-.55,Math.min(.55,pitch+(e.clientY-old[1])*.008))}else if(points.size===2){const next=dist();if(pinch>0)zoom=Math.max(.65,Math.min(2.4,zoom*next/pinch));pinch=next}schedule()};
  canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=e=>{points.delete(e.pointerId);pinch=dist()};
  controls.onclick=e=>{const a=e.target.closest('button')?.dataset.ec7Control;if(a==='front'){yaw=previewYaw('front',rigged);pitch=0;zoom=1}else if(a==='back'){yaw=previewYaw('back',rigged);pitch=0}else if(a==='in')zoom=Math.min(2.4,zoom*1.2);else if(a==='out')zoom=Math.max(.65,zoom/1.2);schedule()};
  if(lightSelect)lightSelect.onchange=()=>{const mode=lightSelect.value;key.color.set(mode==='forge'?0xffa05a:mode==='daylight'?0xe9f3ff:0xffe6c6);canvas.closest('.ec7-stage').dataset.light=mode;schedule()};schedule();return cleanup;
 }catch(e){if(alive()){status.textContent='Tripo preview unavailable: '+(e.message||'model error');canvas.hidden=true;controls.hidden=true}cleanup();throw e}
}

// Same camera, drag, pinch, zoom and disposal as Base Male. No equipment or fallback.
export async function mountSkinPreview(root,asset,options){
 const id=typeof asset?.file==='string'?asset.file.slice(5,-4):'';
 if(!validPreviewModel(id,asset))throw Error('Invalid full skin preview');
 const base={file:asset.file,bytes:asset.bytes,sha256:asset.sha256,position:[0,0,0],rotation:[0,asset.yaw*Math.PI/180,0],scale:[1,1,1],hide:[],provenance:'Verified user-supplied GLB preview'};
 return mountTripo(root,{}, {...options,manifest:validateCatalog({schema:1,base,items:{}}),fullSkin:true});
}
