// These quests leave the player with a written work they may want to keep.
const writingQuests = new Set([
  "The Hundred-Word Tale",
  "The Unreliable Narrator",
  "A Story Worth Keeping",
  "The Play That Ate Its Author",
  "The Unsent Letter",
  "Return to Sender",
  "The Address That Vanished",
  "Mail for the Future",
  "The Guestbook of Ordinary Days",
  "The Clockwork Diorama",
  "The Invisible City",
  "A Puzzle for the Ages",
  "The Scrolls of Tomorrow",
  "The Alderwick Dossier",
  "The Trial of the Missing Ring",
  "The Festival of False Endings",
  "The Locked Room Without a Lock",
  "A Message Across the Void",
  "The Museum of Failed Inventions",
  "The Letter to a Fictional Stranger",
  "The Great Migration",
  "The Pocket Field Guide",
  "The Moon’s Missing Face",
  "The Moon's Missing Face",
  "The Shield of Common Sense",
  "The Restless Ghost",
  "Language of Symptoms",
  "Art of Listening",
  "Unshaken Belief",
  "Tangled Thread",
  "Weight of Pain",
  "Tempest Within",
  "Aesthetic Cipher",
  "Grand Formulation",
  "Verdant Sentinel",
  "Living Chronicle",
  "The Hidden Clearing",
  "Campfire Without Fire",
  "The Astrologer's Error",
  "The Captain's Chart",
  "Margins of the Unwritten",
  "The Quiet Hour",
  "The Witness Who Lied",
  "The Merchant of Small Fortunes",
  "The Last Supper of the Fridge",
  "The Unburied Task",
  "The Spell of Forgetting",
  "The Compass of Borrowed Streets",
  "The Benchwright's Verdict",
  "The Orchard of Names",
  "The Cloudsmith's Register",
  "The Garden of Unwritten Hours",
  "The Memorial Without a Name",
  "A Letter from the Landscape",
  "The Ritual of the Passing Season",
  "The Journey of a Street Sign",
  "The Civic Courtesy Survey",
  "The Case of the Misleading Plaque",
  "The Blank Seventh Line",
  "The Petition Underwater",
  "The Last Good Day",
  "The Stormglass Log",
  "A Letter Outside Time",
  "The Last Unwritten Page",
  "Two Signatures",
  "A Signature in Pencil",
  "Beyond the Words I: The Guarded Patient",
  "Beyond the Words II: The Concealed Manic Episode",
  "Beyond the Words III: The Reluctant Patient",
  "Beyond the Words IV: The Ambiguous Voice",
  "Beyond the Words V: The Incomplete Risk Assessment",
  "Beyond the Words VI: The Ruptured Alliance",
  "The Unwritten",
  "Against the Author"
]);

function manuscriptButton(title, label) {
  return writingQuests.has(title)
    ? (window.irlPhotoAlbum?.button(title)||'') + (window.irlWritingWR?.button(title)||'') + '<button type="button" class="btn" data-manuscript="' + esc(title) + '">' + label + '</button>'
    : (window.irlPhotoAlbum?.button(title)||'');
}

async function guestManuscript(key, file) {
  const db = await new Promise((resolve, reject) => {
    const request = indexedDB.open('eldervale-guest-manuscripts', 1);
    request.onupgradeneeded = () => request.result.createObjectStore('pdfs');
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
  try {
    return await new Promise((resolve, reject) => {
      const tx = db.transaction('pdfs', file ? 'readwrite' : 'readonly');
      const store = tx.objectStore('pdfs');
      const request = file ? store.put(file, key) : store.get(key);
      tx.oncomplete = () => resolve(request.result);
      tx.onabort = () => reject(tx.error);
    });
  } finally { db.close(); }
}

let manuscriptURL;
function releaseManuscript() {
  if (manuscriptURL) URL.revokeObjectURL(manuscriptURL);
  manuscriptURL = null;
}
document.addEventListener('close', event => {
  if (event.target.id === 'modal') releaseManuscript();
}, true);
window.addEventListener('irl-profile-change', () => {
  if (document.querySelector('#manuscript-editor')) closeDialog();
  releaseManuscript();
});

async function openManuscript(title) {
  const quest = QUESTS.find(q => q[0] === title);
  if (!writingQuests.has(title) || !complete(quest) || window.irlProgressReady?.() === false) return;
  const cloud = window.irlManuscriptStore?.();
  const character = S;
  const key = title.toLowerCase().replace(/[^a-z0-9]+/g, '-');
  const folder = cloud && cloud.owner + '/' + key;
  const path = folder + '/manuscript.pdf';
  releaseManuscript();
  showDialog('<section id="manuscript-editor"><h2>' + esc(title) + '</h2><p class="sub">' +
    (cloud ? 'Your private manuscript, available on devices signed in to this character.' :
      'Guest manuscripts are kept in this browser on this device.') +
    '</p><p role="status"></p><div class="row" data-reader></div>' +
    '<label for="manuscript-file">Final work · optional PDF, up to 10 MB</label>' +
    '<input type="file" id="manuscript-file" accept="application/pdf,.pdf"><div class="row">' +
    '<button type="button" class="btn" data-store disabled>Save PDF</button>' +
    '<button type="button" class="btn" onclick="closeDialog()">Close</button></div></section>');
  const editor = el('manuscript-editor'), picker = el('manuscript-file');
  const status = editor.querySelector('[role=status]'), saveButton = editor.querySelector('[data-store]');
  const reader = editor.querySelector('[data-reader]');
  const current = () => editor.isConnected && el('modal').open && S === character &&
    (window.irlManuscriptStore?.()?.owner || null) === (cloud?.owner || null);
  function showFile(blob) {
    releaseManuscript();
    manuscriptURL = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.className = 'btn';
    link.textContent = 'Read PDF';
    link.href = manuscriptURL;
    link.target = '_blank';
    link.rel = 'noopener';
    const download = link.cloneNode(true);
    download.textContent = 'Download';
    download.download = title + '.pdf';
    reader.replaceChildren(link, download);
    saveButton.textContent = 'Replace PDF';
  }

  picker.disabled = true;
  try {
    let existing;
    if (cloud) {
      const list = await cloud.bucket.list(folder, { limit: 1, search: 'manuscript.pdf' });
      if (list.error) throw list.error;
      if (list.data.some(entry => entry.name === 'manuscript.pdf')) {
        const result = await cloud.bucket.download(path);
        if (result.error) throw result.error;
        existing = result.data;
      }
    } else existing = await guestManuscript(key);
    if (!current()) return;
    if (existing) showFile(existing);
    status.textContent = existing ? 'Saved manuscript' : 'No manuscript attached yet.';
  } catch {
    if (current()) status.textContent = 'Could not load your manuscript. Close and reopen to retry.';
    return;
  }
  picker.disabled = false;
  picker.onchange = () => { saveButton.disabled = !picker.files.length; };
  saveButton.onclick = async () => {
    const file = picker.files[0];
    if (!file || !current() || window.irlProgressReady?.() === false) return;
    saveButton.disabled = picker.disabled = true;
    try {
      if (file.size > 10 * 1024 * 1024 || !file.size ||
          !(await file.slice(0, 1024).text()).includes('%PDF-')) {
        status.textContent = 'Choose a PDF of up to 10 MB.';
        return;
      }
      if (!current()) return;
      const pdf = file.slice(0, file.size, 'application/pdf');
      status.textContent = 'Saving manuscript…';
      if (cloud) {
        const result = await cloud.bucket.upload(path, pdf, { contentType: 'application/pdf', upsert: true, cacheControl: '0' });
        if (result.error) throw result.error;
      } else await guestManuscript(key, pdf);
      if (!current()) return;
      showFile(pdf);
      picker.value = '';
      status.textContent = 'Manuscript saved. You can read it again in Adventure Log.';
    } catch {
      if (current()) status.textContent = 'The PDF could not be saved. Try again.';
    } finally {
      picker.disabled = false;
      saveButton.disabled = !picker.files.length;
    }
  };
}
document.addEventListener('click', event => {
  const button = event.target.closest?.('[data-manuscript]');
  if (button) openManuscript(button.dataset.manuscript);
});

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
 if(q)return !!((questKnown(q)||complete(q)||w.irlQuestSyncMC9?.known(S,title))&&(!questIsLocked(q)||complete(q)));
 const n=typeof nativeQuestModelsMC9==='function'&&nativeQuestModelsMC9().find(x=>x.name===title);return !!(n&&(n.known||n.done)&&!n.locked);
}
let configPromise=null,configOwner=null;
function pushSupport(){return 'Notification'in w&&'serviceWorker'in navigator&&'PushManager'in w}
async function pushConfig(store){
 if(configOwner!==store.owner){configPromise=null;configOwner=store.owner}
 if(!configPromise)configPromise=store.client.functions.invoke('writing-push',{body:{}}).then(r=>{if(r.error||!r.data?.publicKey)throw Error('Push unavailable');return r.data.publicKey}).catch(e=>{configPromise=null;throw e});
 return configPromise;
}
function decodeKey(key){const base=key.replace(/-/g,'+').replace(/_/g,'/');return Uint8Array.from(atob(base+'='.repeat((4-base.length%4)%4)),c=>c.charCodeAt(0))}
// Prepare the public key and worker before the click: WebKit requires a direct
// user gesture for PushManager.subscribe, not a gesture followed by network awaits.
async function preparePush(store){
 const [key,reg]=await Promise.all([pushConfig(store),navigator.serviceWorker.ready]);
 if(w.irlWritingStore?.()?.owner!==store.owner)throw Error('Account changed');
 const sub=await reg.pushManager.getSubscription();
 return {owner:store.owner,reg,key:decodeKey(key),sub};
}
function subscribePrepared(prepared){
 return prepared.sub?Promise.resolve(prepared.sub):prepared.reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:prepared.key});
}
async function enablePush(status,prepared){
 const store=w.irlWritingStore?.();
 if(!store||!prepared||prepared.owner!==store.owner)return false;
 if(Notification.permission==='denied'){status.textContent='Notifications are blocked. Allow Eldervale in iOS Settings > Notifications, then try again.';return false}
 let phase='device';
 try{
  // No await before subscribe: this runs inside the Enable button's click.
  const sub=await subscribePrepared(prepared);
  if(w.irlWritingStore?.()?.owner!==store.owner){await sub.unsubscribe();return false}
  phase='registration';
  const json=sub.toJSON(),endpoint=json.endpoint,keys=json.keys;
  if(!endpoint||!keys?.p256dh||!keys?.auth)throw Error('Invalid subscription');
  const normalise=value=>value.replace(/=+$/,'').split('+').join('-').split('/').join('_');
  const values={p256dh:normalise(keys.p256dh),auth:normalise(keys.auth)};
  const existing=await store.client.from('wr_push_subscriptions').select('endpoint').eq('owner_id',store.owner).eq('endpoint',endpoint).maybeSingle();
  if(existing.error)throw existing.error;
  const r=existing.data?await store.client.from('wr_push_subscriptions').update(values).eq('owner_id',store.owner).eq('endpoint',endpoint).select('endpoint').maybeSingle():await store.client.from('wr_push_subscriptions').insert({owner_id:store.owner,endpoint,...values}).select('endpoint').maybeSingle();
  if(r.error||!r.data)throw Error('Subscription not confirmed');
  status.textContent='Notifications enabled on this device.';
  return true;
 }catch(e){
  status.textContent=Notification.permission==='denied'?'Notifications blocked. Allow Eldervale in device notification settings.':phase==='registration'?'Device permission granted, but server registration failed. Tap Enable to retry.':'Could not create a device subscription. Open the installed Home Screen app and tap Enable again.';
  return false;
 }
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
 root.append(section);const status=section.querySelector('[role=status]'),enable=section.querySelector('[data-enable]'),disable=section.querySelector('[data-disable]');
 let prepared=null,busy=false;
 const current=()=>section.isConnected&&w.irlWritingStore?.()?.owner===store.owner;
 async function prepare(){
  if(!pushSupport()){status.textContent='Install and launch the companion from your Home Screen to enable notifications.';enable.disabled=true;return}
  if(busy)return;busy=true;enable.disabled=true;disable.disabled=true;
  status.textContent='Preparing notification service…';
  let timer;
  try{
   prepared=await Promise.race([preparePush(store),new Promise((_,reject)=>{timer=setTimeout(()=>reject(Error('Timeout')),12000)})]);
   if(current())status.textContent=Notification.permission==='denied'?'Notifications blocked. Allow Eldervale in device notification settings.': 'Tap Enable notifications to register this device.';
  }catch{prepared=null;if(current())status.textContent='Notification service not ready. Tap Enable to retry.'}
  finally{clearTimeout(timer);busy=false;if(current()){enable.disabled=false;disable.disabled=false}}
 }
 enable.onclick=()=>{
  if(busy||!current())return;
  if(!prepared){void prepare();return}
  busy=true;enable.disabled=true;disable.disabled=true;
  void enablePush(status,prepared).finally(()=>{busy=false;if(current()){enable.disabled=false;disable.disabled=false;prepared.sub=null}});
 };
 disable.onclick=async()=>{if(busy)return;busy=true;enable.disabled=true;disable.disabled=true;try{status.textContent=await disablePush()?'Notifications disabled on this device.':'Could not disable notifications. Retry or revoke permission in device settings.';if(prepared)prepared.sub=null}finally{busy=false;if(current()){enable.disabled=false;disable.disabled=false}}};
 // Only fetch the public key and worker state; no prompt or subscription until a tap.
 void prepare();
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
 navigator.serviceWorker?.addEventListener('message',e=>{if(e.data?.kind==='writing-letter-ready'){if(eligible('The Unsent Letter'))void open('The Unsent Letter');else{const url=new URL(location.href);url.searchParams.set('writing','letter');history.replaceState(null,'',url)}}});
 w.addEventListener('pageshow',openDeepLink);
 w.addEventListener('beforeunload',event=>{if(drafts.size){event.preventDefault();event.returnValue=''}});
}
w.irlWritingWR={button,archive,open,keyFor,validBody,words,checkRow,load,saveEntry,localDate,letterMeta,disablePush,subscribePrepared};
})(window);
