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
