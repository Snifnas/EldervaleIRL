import * as T from './ma/three.module.js';
import {GLTFLoader} from './ma/GLTFLoader-r160.js';
import {MeshoptDecoder} from './ma/meshopt-decoder-r160.js';
import {validateCatalog,outfit,inspectGLB,previewYaw} from './mobile-avatar-tripo-contract.mjs';
export async function catalog(signal){const r=await fetch('./ma/catalog.json',{signal,credentials:'same-origin'});if(!r.ok)throw Error('Tripo catalogue unavailable');return validateCatalog(await r.json())}
function disposeObject(o){const textures=new Set(),mats=new Set(),geos=new Set();o.traverse(n=>{if(n.geometry)geos.add(n.geometry);for(const m of (Array.isArray(n.material)?n.material:[n.material]).filter(Boolean)){mats.add(m);for(const v of Object.values(m))if(v?.isTexture)textures.add(v)}});for(const t of textures){t.image?.close?.();t.dispose()}for(const m of mats)m.dispose();for(const g of geos)g.dispose()}
export async function mountTripo(root,gear,{signal,live,manifest,localFile=null}){
 const canvas=root.querySelector('canvas'),status=root.querySelector('[data-ec7-status]'),notes=root.querySelector('[data-ec7-notes]'),controls=root.querySelector('[data-ec7-controls]');
 const lightSelect=root.querySelector('[data-ec10-light]');
 const scene=new T.Scene(),group=new T.Group();scene.add(group);const camera=new T.PerspectiveCamera(33,1,.01,100);
 let renderer,observer,frame=0,closed=false,rigged=false,yaw=0,pitch=0,zoom=1,center=new T.Vector3(),radius=1,points=new Map(),pinch=0;
 const alive=()=>!closed&&!signal.aborted&&live()&&root.isConnected;
 const cleanup=()=>{if(closed)return;closed=true;cancelAnimationFrame(frame);observer?.disconnect();document.removeEventListener('visibilitychange',schedule);signal.removeEventListener('abort',cleanup);canvas.removeEventListener('webglcontextlost',lost);canvas.onpointerdown=canvas.onpointermove=canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=null;controls.onclick=null;if(lightSelect)lightSelect.onchange=null;disposeObject(group);renderer?.dispose();renderer?.forceContextLoss();points.clear()};
 function lost(e){e.preventDefault();status.textContent='Tripo preview unavailable. Reopen to retry.';canvas.hidden=true;controls.hidden=true;cleanup()}
 const fill=new T.HemisphereLight(0xffefd7,0x697a91,2.1),key=new T.DirectionalLight(0xffe6c6,3),rim=new T.DirectionalLight(0xb9d7ff,2);key.position.set(-3,4,5);rim.position.set(3,3,-4);scene.add(fill,key,rim);
 function schedule(){if(!alive()||document.hidden||!renderer||frame)return;frame=requestAnimationFrame(()=>{frame=0;if(!alive()||document.hidden)return;const w=Math.max(1,canvas.clientWidth),h=Math.max(1,canvas.clientHeight);renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();const fov=Math.min(camera.fov*Math.PI/180,2*Math.atan(Math.tan(camera.fov*Math.PI/360)*camera.aspect)),d=radius*1.12/Math.sin(fov/2)/zoom;camera.position.copy(center).add(new T.Vector3(Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),Math.cos(yaw)*Math.cos(pitch)).multiplyScalar(d));camera.lookAt(center);renderer.render(scene,camera)})}
 if(signal.aborted)return cleanup;signal.addEventListener('abort',cleanup,{once:true});
 try{
  const loader=new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
  async function load(a,raw,isBase=false){let b;if(raw)b=await raw.arrayBuffer();else{const res=await fetch('./ma/'+a.file,{signal,credentials:'same-origin'});if(!res.ok)throw Error('Tripo asset unavailable');b=await res.arrayBuffer();if(b.byteLength!==a.bytes)throw Error('Tripo length mismatch');const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',b)),x=>x.toString(16).padStart(2,'0')).join('');if(hash!==a.sha256)throw Error('Tripo hash mismatch')}
   inspectGLB(b,{allowSkin:isBase});if(!alive())throw Error('Cancelled');const gltf=await loader.parseAsync(b,'');if(!alive()){disposeObject(gltf.scene);throw Error('Cancelled')}const o=gltf.scene;if(a){o.position.fromArray(a.position);o.rotation.set(...a.rotation);o.scale.fromArray(a.scale)}return o;
  }
  const base=await load(localFile?null:manifest.base,localFile,true);group.add(base);
  base.traverse(n=>{if(n.isSkinnedMesh)rigged=true});
  yaw=previewYaw('front',rigged);
  if(rigged){key.position.z=-5;rim.position.z=4;}
  if(localFile){base.rotation.y=rigged?0:Math.PI/2;const b=new T.Box3().setFromObject(base),s=b.getSize(new T.Vector3());base.scale.setScalar(1.75/Math.max(.001,s.y));base.updateMatrixWorld(true);const bb=new T.Box3().setFromObject(base),mid=bb.getCenter(new T.Vector3());base.position.set(-mid.x,-bb.min.y,-mid.z)}
  const result=localFile?{pieces:[],missing:Object.values(gear).map(i=>i.name),dyed:[]}:outfit(manifest,gear);
  for(const a of result.pieces){const masks=a.hide.map(n=>base.getObjectByName(n));if(masks.some(n=>!n)){result.missing.push(a.name+' (coverage not fitted)');continue}const piece=await load(a,null);group.add(piece);for(const n of masks)n.visible=false}
  if(!alive())return cleanup;
  const box=new T.Box3().setFromObject(group);box.getCenter(center);radius=Math.max(.01,box.getSize(new T.Vector3()).length()/2);
  renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,powerPreference:'low-power'});renderer.setPixelRatio(Math.min(1.5,devicePixelRatio||1));renderer.outputColorSpace=T.SRGBColorSpace;renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;
  status.textContent='Drag to rotate · pinch to zoom';notes.textContent=(localFile?'Local Tripo source review · orientation provisional · no equipment fitted.':'Tripo companion avatar · fixed pose.')+(result.missing.length?' Missing 3D equipment: '+result.missing.join(', ')+'.':'')+(result.dyed.length?' Dyes not yet authored: '+result.dyed.join(', ')+'.':'');canvas.hidden=false;controls.hidden=false;
  observer=new ResizeObserver(schedule);observer.observe(canvas);document.addEventListener('visibilitychange',schedule);canvas.addEventListener('webglcontextlost',lost);
  const dist=()=>{const p=[...points.values()];return p.length===2?Math.hypot(p[0][0]-p[1][0],p[0][1]-p[1][1]):0};
  canvas.onpointerdown=e=>{canvas.setPointerCapture(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);pinch=dist()};
  canvas.onpointermove=e=>{if(!points.has(e.pointerId))return;const old=points.get(e.pointerId);points.set(e.pointerId,[e.clientX,e.clientY]);if(points.size===1){yaw-=(e.clientX-old[0])*.012;pitch=Math.max(-.55,Math.min(.55,pitch+(e.clientY-old[1])*.008))}else if(points.size===2){const next=dist();if(pinch>0)zoom=Math.max(.65,Math.min(2.4,zoom*next/pinch));pinch=next}schedule()};
  canvas.onpointerup=canvas.onpointercancel=canvas.onlostpointercapture=e=>{points.delete(e.pointerId);pinch=dist()};
  controls.onclick=e=>{const a=e.target.closest('button')?.dataset.ec7Control;if(a==='front'){yaw=previewYaw('front',rigged);pitch=0;zoom=1}else if(a==='back'){yaw=previewYaw('back',rigged);pitch=0}else if(a==='in')zoom=Math.min(2.4,zoom*1.2);else if(a==='out')zoom=Math.max(.65,zoom/1.2);schedule()};
  if(lightSelect)lightSelect.onchange=()=>{const mode=lightSelect.value;key.color.set(mode==='forge'?0xffa05a:mode==='daylight'?0xe9f3ff:0xffe6c6);canvas.closest('.ec7-stage').dataset.light=mode;schedule()};schedule();return cleanup;
 }catch(e){if(alive()){status.textContent='Tripo preview unavailable: '+(e.message||'model error');canvas.hidden=true;controls.hidden=true}cleanup();throw e}
}
