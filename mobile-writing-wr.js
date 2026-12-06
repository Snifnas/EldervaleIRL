/* WR3 candidate: shared private Grimoire editor. No reward writes. */
(function(w){'use strict';
const LIMIT=65536, table='writing_grimoire', select='owner_id,quest_key,body,revision,updated_at,revisit_at,opened_at,notify_on_revisit';
const drafts=new Map();
const keyFor=title=>String(title).toLowerCase().replace(/[^a-z0-9]+/g,'-');
const bytes=body=>new TextEncoder().encode(body).length;
const validBody=body=>typeof body==='string'&&!body.includes('\0')&&bytes(body)<=LIMIT;
const words=body=>body.trim().split(/\s+/u).filter(Boolean).length;
const escaped=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
function knownTitle(title){return typeof writingQuests!=='undefined'&&writingQuests.has(title)}
function button(title,step){return knownTitle(title)?'<button type="button" class="btn" data-writing-quest="'+escaped(title)+'">Open writing desk</button>':''}
function checkRow(row,owner,key){return !!row&&row.owner_id===owner&&row.quest_key===key&&validBody(row.body)&&Number.isSafeInteger(row.revision)&&row.revision>0}
async function load(store,key){
 const r=await store.client.from(table).select(select).eq('owner_id',store.owner).eq('quest_key',key).maybeSingle();
 if(r.error)throw Error('load');
 if(r.data&&!checkRow(r.data,store.owner,key))throw Error('invalid row');
 return r.data||null;
}
async function saveEntry(store,key,body,revision){
 if(!validBody(body)||!Number.isSafeInteger(revision)||revision<0)throw Error('invalid input');
 const base=store.client.from(table);
 const query=revision?base.update({body,revision:revision+1}).eq('owner_id',store.owner).eq('quest_key',key).eq('revision',revision):base.insert({owner_id:store.owner,quest_key:key,body});
 try{
  const r=await query.select(select).maybeSingle();
  if(!r.error&&checkRow(r.data,store.owner,key)&&r.data.body===body&&r.data.revision===revision+1)return {ok:true,row:r.data};
 }catch{}
 // Reconcile an ambiguous acknowledgement without blind replay.
 try{const row=await load(store,key);if(row&&row.revision===revision+1&&row.body===body)return {ok:true,row};return {ok:false,conflict:(row?.revision||0)!==revision}}
 catch{return {ok:false,conflict:false}}
}
function localDate(value){
 if(!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(value))return null;
 const d=new Date(value);
 if(!Number.isFinite(d.getTime()))return null;
 const pad=x=>String(x).padStart(2,'0');
 const round=d.getFullYear()+'-'+pad(d.getMonth()+1)+'-'+pad(d.getDate())+'T'+pad(d.getHours())+':'+pad(d.getMinutes());
 return round===value?d:null;
}
async function letterMeta(store,key,revision,changes){
 if(key!=='the-unsent-letter'||revision<1)return null;
 try{const r=await store.client.from(table).update({...changes,revision:revision+1}).eq('owner_id',store.owner).eq('quest_key',key).eq('revision',revision).select(select).maybeSingle();if(!r.error&&checkRow(r.data,store.owner,key))return r.data}catch{}
 try{return await load(store,key)}catch{return null}
}
function eligible(title){
 if(!knownTitle(title)||w.irlProgressReady?.()===false)return false;
 const q=typeof QUESTS!=='undefined'&&QUESTS.find(a=>a[0]===title);
 return !!(q&&(questKnown(q)||complete(q))&&!questIsLocked(q));
}
let configPromise=null,configOwner=null;
function pushSupport(){return 'Notification'in w&&'serviceWorker'in navigator&&'PushManager'in w}
async function pushConfig(store){
 if(configOwner!==store.owner){configPromise=null;configOwner=store.owner}
 if(!configPromise)configPromise=store.client.functions.invoke('writing-push',{body:{}}).then(r=>{if(r.error||!r.data?.publicKey)throw Error('Push unavailable');return r.data.publicKey}).catch(e=>{configPromise=null;throw e});
 return configPromise;
}
function decodeKey(key){const base=key.replace(/-/g,'+').replace(/_/g,'/');return Uint8Array.from(atob(base+'='.repeat((4-base.length%4)%4)),c=>c.charCodeAt(0))}
async function enablePush(status){
 const store=w.irlWritingStore?.();if(!store||!pushSupport()){status.textContent='Install the companion on your Home Screen and sign in to enable notifications.';return}
 try{
  // Permission is requested directly from the user gesture, before network waits.
  const permission=Notification.permission==='granted'?'granted':await Notification.requestPermission();
  if(permission!=='granted'){status.textContent='Push permission denied. Due letters remain in your archive.';return}
  const key=await pushConfig(store),reg=await navigator.serviceWorker.ready;
  if(w.irlWritingStore?.()?.owner!==store.owner)return;
  let sub=await reg.pushManager.getSubscription();
  if(!sub)sub=await reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:decodeKey(key)});
  if(w.irlWritingStore?.()?.owner!==store.owner){await sub.unsubscribe();return}
  const json=sub.toJSON(),endpoint=json.endpoint,keys=json.keys;
  if(!endpoint||!keys?.p256dh||!keys?.auth)throw Error('Invalid subscription');
  const db=store.client.from('wr_push_subscriptions');
  const existing=await db.select('endpoint').eq('owner_id',store.owner).eq('endpoint',endpoint).maybeSingle();
  if(existing.error)throw existing.error;
  const r=existing.data?await store.client.from('wr_push_subscriptions').update({p256dh:keys.p256dh,auth:keys.auth}).eq('owner_id',store.owner).eq('endpoint',endpoint).select('endpoint').maybeSingle():await store.client.from('wr_push_subscriptions').insert({owner_id:store.owner,endpoint,p256dh:keys.p256dh,auth:keys.auth}).select('endpoint').maybeSingle();
  if(r.error||!r.data)throw Error('Subscription not confirmed');
  status.textContent='Notifications enabled on this device.';
 }catch{status.textContent='Could not enable push. Retry from the installed companion; your archive still shows due letters.'}
}
async function disablePush(){
 const store=w.irlWritingStore?.();if(!store||!pushSupport())return true;
 try{
  const reg=await navigator.serviceWorker.getRegistration();const sub=await reg?.pushManager.getSubscription();if(!sub)return true;
  const r=await store.client.from('wr_push_subscriptions').delete().eq('owner_id',store.owner).eq('endpoint',sub.endpoint);
  const local=await sub.unsubscribe();
  return !r.error||local;
 }catch{return false}
}
function pushControls(root,store){
 const section=document.createElement('section');section.className='wr-correspondence';
 section.innerHTML='<p class="tiny" role="status">Reminders are private and do not contain your writing.</p><div class="row"><button type="button" class="btn" data-enable>Enable notifications</button><button type="button" class="btn" data-disable>Disable on this device</button></div>';
 root.append(section);const status=section.querySelector('[role=status]');
 section.querySelector('[data-enable]').onclick=()=>void enablePush(status);
 section.querySelector('[data-disable]').onclick=async()=>{status.textContent=await disablePush()?'Notifications disabled on this device.':'Could not disable notifications. Retry or revoke permission in device settings.'};
 if(pushSupport())void pushConfig(store).catch(()=>{});
}
function archive(){
 const store=w.irlWritingStore?.();if(!store){showDialog('<h2>Writing archive</h2><p>Sign in to your adventurer to use the private shared archive.</p><button class="btn" onclick="closeDialog()">Close</button>');return}
 const titles=[...writingQuests].filter(eligible);
 showDialog('<section id="wr-archive"><h2>Writing archive</h2><p class="sub">Private pages, shared with your native Grimoire.</p><div>'+titles.map(t=>button(t).replace('Open writing desk',escaped(t))).join('')+'</div>'+(!titles.length?'<p>No discovered writing quests yet.</p>':'')+'<p data-due class="tiny" role="status"></p><button class="btn" onclick="closeDialog()">Close</button></section>');
 const root=document.getElementById('wr-archive');pushControls(root,store);
 void store.client.from(table).select('quest_key,revisit_at,opened_at').eq('owner_id',store.owner).not('revisit_at','is',null).then(r=>{if(root.isConnected&&w.irlWritingStore?.()?.owner===store.owner&&!r.error){const due=r.data?.filter(x=>!x.opened_at&&Date.parse(x.revisit_at)<=Date.now())||[];root.querySelector('[data-due]').textContent=due.length?'A sealed letter is ready to open.':'No letters due.'}});
}
let active=null;
async function open(title){
 if(!eligible(title))return;
 const store=w.irlWritingStore?.();
 if(!store){showDialog('<h2>Writing desk</h2><p>Sign in to save private writing across your devices.</p><button class="btn" onclick="closeDialog()">Close</button>');return}
 const key=keyFor(title), draftKey=store.owner+':'+key;
 showDialog('<section id="wr-editor"><h2>'+escaped(title)+'</h2><p class="sub">Private Grimoire · native and companion</p><p role="status">Loading your page…</p><label for="wr-body">Your writing</label><textarea id="wr-body" rows="12" disabled spellcheck="true"></textarea><p class="tiny" data-count></p><div class="row"><button class="btn" data-save disabled>Save now</button><button class="btn" data-copy disabled>Copy text</button><button class="btn" data-discard disabled>Discard local draft</button><button class="btn" data-close>Close</button></div><p class="tiny">Offline edits are retained only while this app remains open. Copy unsaved work before closing or signing out.</p></section>');
 const root=document.getElementById('wr-editor'), page=root.querySelector('textarea'), status=root.querySelector('[role=status]'), count=root.querySelector('[data-count]'), save=root.querySelector('[data-save]'), copy=root.querySelector('[data-copy]'), discard=root.querySelector('[data-discard]');
 let revision=0, confirmed='', ready=false, busy=false, conflict=false, timer, due=null, opened=false, reminder=false;
 const isLetter=key==='the-unsent-letter';
 const correspondence=document.createElement('section');
 if(isLetter){
  correspondence.className='wr-correspondence';
  correspondence.innerHTML='<p data-letter-status></p><label data-letter-date>Revisit date &amp; local time<input type="datetime-local" aria-label="Revisit date and time"></label><label data-letter-notify><input type="checkbox" checked> Request a reminder</label><button type="button" class="btn" data-letter-action>Seal letter</button>';
  root.insertBefore(correspondence,root.querySelector('[data-count]'));pushControls(root,store);
 }
 function readMeta(row){due=row?.revisit_at||null;opened=!!row?.opened_at;reminder=!!row?.notify_on_revisit}
 const current=()=>root.isConnected&&w.irlWritingStore?.()?.owner===store.owner;
 const controls=()=>{
  const dirty=page.value!==confirmed;
  count.textContent=words(page.value)+' words · '+bytes(page.value)+' / '+LIMIT+' bytes';
  const sealed=isLetter&&!!due,hidden=sealed&&!opened;
  page.hidden=hidden;count.hidden=hidden;
  page.disabled=!ready||conflict||sealed;
  save.disabled=!ready||busy||conflict||sealed||!dirty||!validBody(page.value);
  copy.disabled=!page.value||hidden;
  if(isLetter){
   correspondence.querySelector('[data-letter-date]').hidden=sealed;
   correspondence.querySelector('[data-letter-notify]').hidden=sealed;
   const action=correspondence.querySelector('[data-letter-action]');
   action.textContent=sealed?'Break seal':'Seal letter';
   action.hidden=opened;
   action.disabled=!ready||busy||conflict||dirty||!revision||!confirmed.trim();
   correspondence.querySelector('[data-letter-status]').textContent=sealed?(opened?'Opened letter · read only':'Sealed until '+new Date(due).toLocaleString()+(reminder?' · reminder requested':'')):'Save the letter, then choose when to reopen it. Push permission is separate.';
  }
  discard.disabled=busy||!dirty;
 };
 async function persist(){
  clearTimeout(timer);
  if(!current()||!ready||busy||conflict||due||page.value===confirmed||!validBody(page.value))return;
  const candidate=page.value, baseRevision=revision;
  busy=true;status.textContent='Saving…';controls();
  const result=await saveEntry(store,key,candidate,baseRevision);
  busy=false;
  if(!current())return;
  if(result.ok){revision=result.row.revision;confirmed=candidate;readMeta(result.row);status.textContent='Saved revision '+revision;if(page.value===candidate)drafts.delete(draftKey);else{drafts.set(draftKey,{body:page.value,revision});timer=setTimeout(persist,1200)}}
  else{conflict=result.conflict;status.textContent=conflict?'Another device changed this page. Copy your draft, then discard and reopen.':'Not saved. Your draft remains in this session. Retry when connected.'}
  controls();
 }
 page.addEventListener('input',()=>{
  if(!current())return;
  if(page.value===confirmed)drafts.delete(draftKey);else drafts.set(draftKey,{body:page.value,revision});
  clearTimeout(timer);controls();status.textContent=validBody(page.value)?'Unsaved changes':'Writing exceeds the 64 KiB limit.';
  if(validBody(page.value))timer=setTimeout(persist,1200);
 });
 if(isLetter)correspondence.querySelector('[data-letter-action]').onclick=async()=>{
  if(!current()||busy||!ready||conflict||page.value!==confirmed||!revision||opened)return;
  let changes;
  if(due){
   if(Date.parse(due)>Date.now()&&!confirm('Open this letter before its scheduled date? This cannot be undone.'))return;
   changes={opened_at:new Date().toISOString()};
  }else{
   const date=localDate(correspondence.querySelector('input[type=datetime-local]').value);
   if(!date||date.getTime()<=Date.now()){status.textContent='Choose a valid future local date and time.';return}
   changes={revisit_at:date.toISOString(),notify_on_revisit:correspondence.querySelector('input[type=checkbox]').checked};
  }
  busy=true;status.textContent='Saving correspondence…';controls();
  const row=await letterMeta(store,key,revision,changes);
  busy=false;if(!current())return;
  if(row&&row.body===confirmed&&row.revision>=revision){revision=row.revision;readMeta(row);status.textContent=(changes.opened_at?opened:!!due)?'Correspondence updated.':'Change not confirmed. Retry.'}
  else{conflict=!!row;status.textContent=row?'Another device changed the letter. Reopen to review.':'Change not confirmed. Reopen or retry.'}
  controls();
 };
 save.onclick=persist;
 copy.onclick=async()=>{try{await navigator.clipboard.writeText(page.value);if(current())status.textContent='Copied to clipboard.'}catch{page.focus();page.select();status.textContent='Select and copy your text manually.'}};
 discard.onclick=()=>{if(busy||!confirm('Discard this unsaved draft?'))return;clearTimeout(timer);drafts.delete(draftKey);open(title)};
 root.querySelector('[data-close]').onclick=()=>{if(busy){status.textContent='A save is in progress.';return}if(page.value!==confirmed&&!confirm('Close with unsaved writing? Draft stays in this app session only.'))return;clearTimeout(timer);closeDialog()};
 active={root,owner:store.owner,cancel:()=>clearTimeout(timer)};
 try{
  const row=await load(store,key);if(!current())return;
  confirmed=row?.body||'';revision=row?.revision||0;readMeta(row);page.value=confirmed;
  const draft=drafts.get(draftKey);
  if(draft){if(draft.body===confirmed)drafts.delete(draftKey);else{page.value=draft.body;conflict=draft.revision!==revision}}
  ready=true;status.textContent=conflict?'A newer cloud version exists. Copy or discard your draft.':draft&&page.value!==confirmed?'Recovered unsaved session draft.':row?'Saved revision '+revision:'A blank page awaits.';
 }catch{if(!current())return;const draft=drafts.get(draftKey);if(draft)page.value=draft.body;status.textContent='Cloud unavailable. Copy any recovered draft and reopen to retry.'}
 controls();
}
if(typeof document!=='undefined'){
 document.addEventListener('click',event=>{const b=event.target.closest?.('[data-writing-quest],[data-writing-archive]');if(!b)return;if(b.hasAttribute('data-writing-archive'))archive();else void open(b.dataset.writingQuest)});
 document.addEventListener('close',event=>{if(event.target.id==='modal'){active?.cancel();active=null}},true);
 function openDeepLink(){
  if(!new URLSearchParams(location.search).has('writing')||!w.irlWritingStore?.())return;
  if(!eligible('The Unsent Letter'))return;
  const url=new URL(location.href);url.searchParams.delete('writing');history.replaceState(null,'',url);
  void open('The Unsent Letter');
 }
 w.addEventListener('irl-profile-change',()=>{active?.cancel();if(active?.root.isConnected)closeDialog();active=null;drafts.clear();configPromise=null;configOwner=null;openDeepLink()});
 navigator.serviceWorker?.addEventListener('message',e=>{if(e.data?.kind==='writing-letter-ready'&&eligible('The Unsent Letter'))void open('The Unsent Letter')});
 w.addEventListener('pageshow',openDeepLink);
 w.addEventListener('beforeunload',event=>{if(drafts.size){event.preventDefault();event.returnValue=''}});
}
w.irlWritingWR={button,archive,open,keyFor,validBody,words,checkRow,load,saveEntry,localDate,letterMeta,disablePush};
})(window);
