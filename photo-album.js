/* PA4 candidate: private cross-device photography archive, no quest mutations. */
(function(w){'use strict';
const TITLES=["A Frame of Light","Ordinary Wonders","The Invisible City","A Portrait Without a Face","The Last Light of Alderwick","The Shadow's Second Portrait","The Palette of a Single Street","The Geometry of an Arch","The Reflection Without Water","The Weathered Alphabet","The Framing of the Horizon","The Portrait of a Season","The Still Life of Negative Space","The Lighting of an Unknown World","The Perspective That Lies","The World in Sixteen Colours","The Camera That Never Existed","The Poster of an Imaginary City","The Material That Defies the Eye","The Threshold Atlas","The Plating of Three Kingdoms"];
const table='photo_album',bucket='quest-photos',cols='owner_id,id,quest_key,digest,title,caption,photographed_on,favourite,frame_slot,created_at,revision';
const keyFor=t=>TITLES.includes(t)?t.toLowerCase().replace(/[^a-z0-9]+/g,'-'):'';
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const titleFor=k=>TITLES.find(t=>keyFor(t)===k);
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const path=(owner,id,variant)=>{if(!uuid.test(owner)||!uuid.test(id)||!['full','thumb'].includes(variant))throw Error('Invalid image path');return owner+'/'+id+'/'+variant+'.jpg'};
const currentStore=()=>w.irlWritingStore?.();
function eligible(title){
 if(!keyFor(title)||w.irlProgressReady?.()===false)return false;
 const q=typeof QUESTS!=='undefined'&&QUESTS.find(a=>a[0]===title);
 if(q)return !!((questKnown(q)||complete(q)||w.irlQuestSyncMC9?.known(S,title))&&(!questIsLocked(q)||complete(q)));
 const n=typeof nativeQuestModelsMC9==='function'&&nativeQuestModelsMC9().find(x=>x.name===title);
 return !!(n&&(n.known||n.done)&&!n.locked);
}
function button(title){return keyFor(title)?'<button type="button" class="btn" data-photo-quest="'+esc(title)+'">Photo album</button>':''}
function checkRow(row,owner,key){return !!row&&row.owner_id===owner&&uuid.test(row.id)&&row.quest_key===key&&/^[a-f0-9]{64}$/.test(row.digest)&&Number.isSafeInteger(row.revision)&&row.revision>0}
async function encode(source,max,quality){
 const ratio=Math.min(1,max/Math.max(source.width,source.height));
 const canvas=document.createElement('canvas');canvas.width=Math.max(1,Math.round(source.width*ratio));canvas.height=Math.max(1,Math.round(source.height*ratio));
 const ctx=canvas.getContext('2d',{alpha:false});if(!ctx)throw Error('Image processing unavailable');
 ctx.fillStyle='#fff';ctx.fillRect(0,0,canvas.width,canvas.height);ctx.drawImage(source,0,0,canvas.width,canvas.height);
 try{return await new Promise((resolve,reject)=>canvas.toBlob(b=>b&&b.type==='image/jpeg'&&b.size<=4194304?resolve(b):reject(Error('JPEG exceeds storage limit')),'image/jpeg',quality))}
 finally{canvas.width=canvas.height=1}
}
async function prepare(file){
 if(!file||file.size<1||file.size>20*1024*1024)throw Error('Choose a photo under 20 MB.');
 const digest=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',await file.arrayBuffer())),b=>b.toString(16).padStart(2,'0')).join('');
 let source;
 try{source=await createImageBitmap(file,{imageOrientation:'from-image'})}
 catch{throw Error('Could not decode this photo. Export it as JPEG or PNG and retry.')}
 try{if(source.width*source.height>50000000)throw Error('Photo exceeds 50 megapixels.');return {digest,full:await encode(source,2048,.86),thumb:await encode(source,360,.76)}}
 finally{source.close()}
}
let active=null;
function dispose(){if(active){for(const url of active.urls)URL.revokeObjectURL(url);active.urls.clear();active=null}}
function add(parent,tag,value){const n=document.createElement(tag);if(value!==undefined)n.textContent=value;parent.append(n);return n}
function control(parent,label,fn){const b=add(parent,'button',label);b.type='button';b.className='btn';b.onclick=fn;return b}
async function open(initial){
 dispose();
 const store=currentStore();if(!store){showDialog('<h2>Photography album</h2><p>Sign in to your adventurer to use your private album.</p><button class="btn" onclick="closeDialog()">Close</button>');return}
 const allowed=TITLES.filter(eligible);
 showDialog('<section id="pa-album"><h2>The Photographer’s Chronicle</h2><p class="sub">Private photo archive · shared with the native game</p><p data-pa-status role="status"></p><label>Quest <select data-pa-quest></select></label><div data-pa-input></div><div data-pa-rows></div><div class="row"><button class="btn" data-pa-more hidden>Show more</button><button class="btn" data-pa-close>Close</button></div></section>');
 const root=document.getElementById('pa-album'),status=root.querySelector('[data-pa-status]'),picker=root.querySelector('[data-pa-quest]'),list=root.querySelector('[data-pa-rows]'),inputs=root.querySelector('[data-pa-input]'),more=root.querySelector('[data-pa-more]');
 const state={root,urls:new Set()};active=state;
 const current=()=>active===state&&root.isConnected&&document.getElementById('modal')?.open&&currentStore()?.owner===store.owner;
 const storage=store.client.storage.from(bucket);
 let generation=0,offset=0,busy=false;
 const revoke=()=>{for(const url of state.urls)URL.revokeObjectURL(url);state.urls.clear()};
 function setBusy(v){busy=v;picker.disabled=v;for(const b of root.querySelectorAll('button,input,textarea'))if(!b.hasAttribute('data-pa-close'))b.disabled=v}
 for(const title of allowed){const o=add(picker,'option',title);o.value=title}
 root.querySelector('[data-pa-close]').onclick=()=>{dispose();closeDialog()};
 if(!allowed.length){status.textContent='Discover a photography quest to start your album.';picker.disabled=true;return}
 if(allowed.includes(initial))picker.value=initial;
 const input=add(inputs,'input');input.type='file';input.accept='image/*';input.setAttribute('aria-label','Choose photograph from library');
 const camera=add(inputs,'input');camera.type='file';camera.accept='image/*';camera.setAttribute('capture','environment');camera.setAttribute('aria-label','Take photograph');
 const title=add(inputs,'input');title.placeholder='Optional title';title.maxLength=120;
 const caption=add(inputs,'textarea');caption.placeholder='Optional reflection';caption.maxLength=2000;
 const date=add(inputs,'input');date.type='date';date.setAttribute('aria-label','Date photographed');
 const upload=control(inputs,'Add photograph',async()=>{
  if(busy||!current()||!eligible(picker.value))return;
  const file=camera.files[0]||input.files[0];if(!file){status.textContent='Choose or take a photograph first.';return}
  setBusy(true);status.textContent='Preparing photograph…';
  let id='',key=keyFor(picker.value);
  try{
   const prepared=await prepare(file);if(!current())return;
   const existing=await store.client.from(table).select(cols).eq('owner_id',store.owner).eq('quest_key',key).eq('digest',prepared.digest).maybeSingle();
   if(existing.error)throw Error('Could not check for duplicates.');
   if(existing.data){status.textContent='This photograph is already in this quest.';return}
   id=crypto.randomUUID();
   for(const variant of ['full','thumb']){
    if(!current())return;
    const r=await storage.upload(path(store.owner,id,variant),prepared[variant],{contentType:'image/jpeg',upsert:false,cacheControl:'0'});
    if(r.error)throw Error('Image upload not confirmed. No quest progress changed.');
   }
   if(!current())return;
   const result=await store.client.from(table).insert({owner_id:store.owner,id,quest_key:key,digest:prepared.digest,title:title.value,caption:caption.value,photographed_on:date.value||null}).select(cols).maybeSingle();
   if(!current())return;
   if(result.error||!checkRow(result.data,store.owner,key)){
    const check=await store.client.from(table).select(cols).eq('owner_id',store.owner).eq('id',id).maybeSingle();
    if(!current())return;
    if(check.error||!checkRow(check.data,store.owner,key))throw Error('Save not confirmed. Reopen to check before retrying.');
   }
   input.value=camera.value=title.value=caption.value=date.value='';
   await load(true);if(current())status.textContent='Photograph saved. Quest progress unchanged.';
  }catch(e){if(current())status.textContent=e.message||'Photo could not be saved.'}
  finally{if(current())setBusy(false)}
 });
 async function picture(row,variant,target,gen){
  const result=await storage.download(path(store.owner,row.id,variant));
  if(!current()||generation!==gen||!target.isConnected)return;
  if(result.error||!result.data||result.data.size>4194304){target.alt='Image unavailable';return}
  const url=URL.createObjectURL(result.data);state.urls.add(url);target.src=url;
 }
 async function mutate(row,changes){
  const result=await store.client.from(table).update({...changes,revision:row.revision+1}).eq('owner_id',store.owner).eq('id',row.id).eq('revision',row.revision).select(cols).maybeSingle();
  if(!current())return;
  if(result.error||!checkRow(result.data,store.owner,row.quest_key))throw Error('Update not confirmed. Reload before editing again.');
 }
 function card(row,gen){
  const article=add(list,'article');article.className='mc6-quest';const img=add(article,'img');img.alt='Photograph thumbnail';img.loading='lazy';img.style.cssText='max-width:100%;max-height:200px;object-fit:contain;display:block';
  add(article,'b',row.title||titleFor(row.quest_key));add(article,'p',row.caption);add(article,'small',(row.photographed_on||'Date not recorded')+' · '+(row.favourite?'Favourite':'Album')+(row.frame_slot?' · Frame '+row.frame_slot:''));
  control(article,'View full photo',async()=>{if(current())await picture(row,'full',img,gen)});
  const t=add(article,'input');t.value=row.title;t.maxLength=120;t.setAttribute('aria-label','Photo title');
  const c=add(article,'textarea');c.value=row.caption;c.maxLength=2000;c.setAttribute('aria-label','Photo caption');
  const d=add(article,'input');d.type='date';d.value=row.photographed_on||'';d.setAttribute('aria-label','Photo date');
  const f=add(article,'select');f.setAttribute('aria-label','Exhibition frame');
  for(let i=0;i<=4;i++){const o=add(f,'option',i?'Frame '+i:'Not displayed');o.value=String(i)}f.value=String(row.frame_slot||0);
  const guarded=async fn=>{if(busy||!current())return;setBusy(true);try{await fn();if(current())await load(true)}catch(e){if(current())status.textContent=e.message||'Operation failed.'}finally{if(current())setBusy(false)}};
  control(article,'Save details',()=>guarded(()=>mutate(row,{title:t.value,caption:c.value,photographed_on:d.value||null,frame_slot:Number(f.value)||null})));
  control(article,row.favourite?'Remove favourite':'Favourite',()=>guarded(()=>mutate(row,{favourite:!row.favourite})));
  control(article,'Delete photograph',()=>{if(!w.confirm('Permanently remove this photograph from your album?'))return;return guarded(async()=>{
   const r=await store.client.from(table).delete().eq('owner_id',store.owner).eq('id',row.id).eq('revision',row.revision).select('id').maybeSingle();
   if(r.error||r.data?.id!==row.id)throw Error('Deletion not confirmed.');
   const removed=await storage.remove(['full','thumb'].map(v=>path(store.owner,row.id,v)));
   if(removed.error)throw Error('Album entry removed; private image cleanup needs retry.');
  })});
  void picture(row,'thumb',img,gen).catch(()=>{if(current())img.alt='Image unavailable'});
 }
 async function load(reset){
  if(!current())return;
  if(reset){generation++;offset=0;revoke();list.replaceChildren()}
  const gen=generation,key=keyFor(picker.value);
  status.textContent='Loading private album…';
  const r=await store.client.from(table).select(cols).eq('owner_id',store.owner).eq('quest_key',key).order('created_at',{ascending:false}).order('id').range(offset,offset+19);
  if(!current()||gen!==generation)return;
  if(r.error||!Array.isArray(r.data)||r.data.some(row=>!checkRow(row,store.owner,key))){status.textContent='Album storage unavailable.';return}
  for(const row of r.data)card(row,gen);
  offset+=r.data.length;more.hidden=r.data.length<20;status.textContent=offset?offset+' photographs loaded':'No photographs yet.';
 }
 picker.onchange=()=>{if(!busy)void load(true).catch(()=>{if(current())status.textContent='Album unavailable.'})};
 more.onclick=async()=>{if(busy)return;setBusy(true);try{await load(false)}finally{if(current())setBusy(false)}};
 await load(true);
}
if(typeof document!=='undefined'){
 document.addEventListener('click',e=>{const b=e.target.closest?.('[data-photo-archive],[data-photo-quest]');if(b)void open(b.dataset.photoQuest).catch(()=>{})});
 document.addEventListener('close',e=>{if(e.target.id==='modal')dispose()},true);
 w.addEventListener('irl-profile-change',()=>{if(active?.root.isConnected)closeDialog();dispose()});
}
w.irlPhotoAlbum={button,open,keyFor,titleFor,path,checkRow,TITLES};
})(window);
