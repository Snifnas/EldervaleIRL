import {readingStatus,completionNotice} from './oracle-experience.mjs';
import {makeCodex} from './oracle-codex-ui.mjs';
import {rewardPlan} from './oracle-progress.mjs';
import {syntheses,synthesisFor,synthesesAt,milestoneStatus} from './oracle-syntheses.mjs';
import {EDITION,BOOK_ID,validateMapping,loadLocalEdition,saveLocalEdition,deleteLocalEdition} from './oracle.mjs';
// OP8: reader explicitly submits completion to the authenticated bridge; browsing is read-only.
export const defaults=Object.freeze({page:1,font:19,spacing:1.75,theme:'night'});
export function readerPrefs(raw){
 const r=raw&&typeof raw==='object'?raw:{};
 return {page:Number.isInteger(r.page)&&r.page>=1&&r.page<=300?r.page:1,font:Number.isInteger(r.font)&&r.font>=16&&r.font<=28?r.font:19,spacing:[1.5,1.75,2].includes(r.spacing)?r.spacing:1.75,theme:['night','paper','sepia'].includes(r.theme)?r.theme:'night'};
}
const key=owner=>'eldervale-oracle-reader-v1:'+encodeURIComponent(owner);
const readPrefs=owner=>{try{return readerPrefs(JSON.parse(localStorage.getItem(key(owner))))}catch{return readerPrefs(null)}};
const savePrefs=(owner,p)=>{try{localStorage.setItem(key(owner),JSON.stringify(readerPrefs(p)))}catch{}};
export function validEdition(e){
 try{return e?.schema===1&&e.bookId===BOOK_ID&&e.edition===EDITION&&validateMapping(e.entries,e.notes)}catch{return false}
}
const node=(tag,text,cls)=>{const n=document.createElement(tag);if(text!==undefined)n.textContent=text;if(cls)n.className=cls;return n};
const button=(text,action)=>{const b=node('button',text,'op3-btn');b.type='button';b.onclick=action;return b};
// The existing authenticated companion storage bridge uses the auth UUID, not the player name.
export function oracleCloudStore(getStore=()=>window.irlWritingStore?.()){
 const store=getStore();
 if(!store||!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(store.owner)||!store.client?.storage)return null;
 const bucket=store.client.storage.from('oracle-books'),path=store.owner+'/'+EDITION+'.epub';
 const current=()=>getStore()?.owner===store.owner;
 return {current,async download(){if(!current())throw Error('Account changed');const r=await bucket.download(path);if(!current())throw Error('Account changed');if(r.error)throw r.error;if(!(r.data instanceof Blob))throw Error('Invalid cloud file');return r.data},async upload(file){if(!current())throw Error('Account changed');const r=await bucket.upload(path,file,{upsert:true,contentType:'application/epub+zip',cacheControl:'0'});if(!current())throw Error('Account changed');if(r.error)throw r.error;return r.data}};
}
export function renderTokens(host,tokens,onNote){
 for(const t of tokens||[]){
  if(t?.kind==='text'&&typeof t.text==='string')host.append(document.createTextNode(t.text));
  else if(t?.kind==='emphasis'&&typeof t.text==='string')host.append(node('em',t.text));
  else if(t?.kind==='note'&&typeof onNote==='function'&&typeof t.id==='string'&&/^\d{1,3}$/.test(t.label)){const b=button(t.label,()=>onNote(t.id,b));b.className='op3-note-ref';b.setAttribute('aria-label','Editorial note '+t.label);b.setAttribute('aria-expanded','false');const sup=node('sup');sup.append(b);host.append(sup)}
 }
}
export async function openOracleReader({owner,live=()=>true,next=1,progress=()=>null,claim=null,canClaim=()=>false,syncReady=()=>false,receiptFor=()=>null,initialReview=null,initialCodex=false,history=()=>[],referenceOnly=false,syncState=()=>syncReady()?'ready':'unknown',lifecycle=()=>canClaim()?'active':null,refreshCloud=null,reviewCloud=null,openObjective=false}={}){
 if((!referenceOnly&&(typeof owner!=='string'||!owner))||!live())return null;
 document.querySelector('#op3-reader')?.close();
 let edition=null,p=referenceOnly?readerPrefs(null):readPrefs(owner),closed=false,busy=false,selectedNote=null,ref=null,reviewId=synthesisFor(initialReview)?.id??null,claimBusy=false,claimBlocked=false,codexOpen=!!initialCodex||referenceOnly,focusMode=false,syncBusy=false,lastStateKey='',openedFocus=document.activeElement;
 // Opening the reader restores the last browsing page, not a completion record.
 const safe=()=>!closed&&live()&&dialog.isConnected;
 const dialog=node('dialog');dialog.id='op3-reader';dialog.setAttribute('aria-label','The Oracle of Prudence reader');dialog.dataset.theme=p.theme;
 const top=node('header',undefined,'op3-top'),title=node('div');title.append(node('small','THE ORACLE OF PRUDENCE'),node('b','Baltasar Gracián'));
 const close=button('Close reader',()=>{if(!claimBusy)dialog.close()}),focusToggle=button('Focus mode',()=>{focusMode=!focusMode;dialog.dataset.focus=String(focusMode);focusToggle.setAttribute('aria-pressed',String(focusMode));focusToggle.textContent=focusMode?'Show controls':'Focus mode'});focusToggle.setAttribute('aria-pressed','false');const headerActions=node('div',undefined,'op11-header-actions');headerActions.append(focusToggle,close);top.append(title,headerActions);
 const body=node('main',undefined,'op3-body'),status=node('p',undefined,'op3-status');status.setAttribute('role','status');
 const toolbar=node('div',undefined,'op3-tools');toolbar.setAttribute('aria-label','Reading navigation and settings');
 const settings=node('details',undefined,'op3-settings');settings.append(node('summary','Reading settings'));
 const makeSelect=(label,values,current,fn)=>{const wrap=node('label',label),s=node('select');for(const [v,t] of values){const o=node('option',t);o.value=String(v);s.append(o)}s.value=String(current);s.onchange=()=>{if(safe())fn(s.value)};wrap.append(s);return wrap};
 const update=()=>{if(!safe())return;if(!referenceOnly)savePrefs(owner,p);dialog.dataset.theme=p.theme;dialog.style.setProperty('--op3-font',p.font+'px');dialog.style.setProperty('--op3-spacing',String(p.spacing))};
 settings.append(makeSelect('Text size',[16,17,18,19,20,22,24,26,28].map(x=>[x,x+' px']),p.font,v=>{p.font=Number(v);update()}),makeSelect('Line spacing',[[1.5,'Compact'],[1.75,'Comfortable'],[2,'Spacious']],p.spacing,v=>{p.spacing=Number(v);update()}),makeSelect('Theme',[['night','Night'],['sepia','Sepia'],['paper','Paper']],p.theme,v=>{p.theme=v;update()}));
 const file=node('input');file.type='file';file.accept='.epub,application/epub+zip';file.id='op3-file';const label=node('label','Import your Penguin EPUB');label.htmlFor=file.id;
 const library=node('details',undefined,'op3-library');library.hidden=referenceOnly;library.append(node('summary','Local book library'),node('p','ISBN 9780141966977 · import once while signed in to save the original EPUB privately to your account. Other devices can restore it automatically. A local reading copy remains available offline.'),label,file);
 const bookStatus=node('p','', 'op3-meta');bookStatus.setAttribute('role','status');
 const restore=button('Restore from cloud',async()=>{if(!safe()||referenceOnly||busy||claimBusy)return;const store=oracleCloudStore();if(!store){bookStatus.textContent='Sign in to restore your private book.';return}busy=true;file.disabled=restore.disabled=true;bookStatus.textContent='Checking private cloud library…';try{await restoreBook(store)}catch{if(safe())bookStatus.textContent='Cloud copy unavailable. Your local copy is unchanged.'}finally{busy=false;if(safe())file.disabled=restore.disabled=false}});
 library.append(restore,bookStatus);
 const remove=button('Remove local copy',async()=>{if(!safe()||busy||claimBusy||!edition||!confirm('Remove the book from this device? Quest progress is unaffected.'))return;busy=true;try{await deleteLocalEdition(owner);if(safe()){edition=null;status.textContent='Local copy removed.';paint();if(codexOpen)codex.show()}}catch{if(safe())status.textContent='Could not remove local copy.'}finally{busy=false}});library.append(remove);
 const navigation=node('div',undefined,'op3-nav'),jump=node('input');jump.type='number';jump.min='1';jump.max='300';jump.step='1';jump.setAttribute('aria-label','Aphorism number');
 const go=n=>{if(!safe()||claimBusy||!edition||!Number.isInteger(n)||n<1||n>300)return;p.page=n;notification.hidden=true;reviewId=null;codexOpen=false;codex.hide();selectedNote=null;ref=null;update();paint();codex.visit(edition.entries[n-1].id);body.scrollTop=0;heading.focus({preventScroll:true})};
 const prev=button('‹ Previous',()=>go(p.page-1)),forward=button('Next ›',()=>go(p.page+1)),jumpBtn=button('Go',()=>go(Number(jump.value))),resume=button('Quest objective',()=>{const n=progress();go(Number.isInteger(n)?Math.min(300,n+1):Number.isInteger(next)&&next>=1&&next<=300?next:1)});
 jump.onkeydown=e=>{if(e.key==='Enter'){e.preventDefault();go(Number(jump.value))}};
 navigation.append(prev,jump,jumpBtn,forward);
 const reviews=node('details',undefined,'op7-library');reviews.append(node('summary','Milestone library'));
 const reviewLabel=node('label','Choose a milestone'),reviewSelect=node('select');reviewSelect.setAttribute('aria-label','Choose a milestone');
 for(const m of syntheses){const option=node('option',m.label);option.value=m.id;reviewSelect.append(option)}
 reviewLabel.append(reviewSelect);reviews.append(reviewLabel,button('Open milestone',()=>openReview(reviewSelect.value)));
 const codexButton=button('Codex of Prudence',()=>openCodex());toolbar.append(navigation,resume,codexButton,reviews,settings,library);
 const overview=node('section',undefined,'op11-overview'),progressLabel=node('p',undefined,'op11-progress-label'),meter=node('progress'),syncLabel=node('p',undefined,'op11-sync-label'),syncDetail=node('p',undefined,'op11-sync-detail');meter.max=300;meter.setAttribute('aria-label','Recorded reading progress');syncLabel.setAttribute('role','status');
 const refresh=button('Refresh cloud save',async()=>{if(!safe()||syncBusy||claimBusy||!refreshCloud||navigator.onLine===false)return;syncBusy=true;refreshState();let result;try{result=await refreshCloud()}catch{result='unavailable'}finally{syncBusy=false}if(!safe())return;if(result==='confirmed'){claimBlocked=false;status.textContent='Cloud save refreshed. Your current objective is up to date.';codex.refresh()}else if(result==='conflict'){claimBlocked=true;status.textContent='Another device saved first. Review the cloud save in Account.'}else{status.textContent='Cloud confirmation unavailable. No new completion has been recorded.'}refreshState(true)}),reviewSync=button('Review cloud save',()=>{if(!safe()||!reviewCloud)return;dialog.close();reviewCloud()});
 const syncActions=node('div',undefined,'op11-sync-actions');syncActions.append(refresh,reviewSync);overview.append(progressLabel,meter,syncLabel,syncDetail,syncActions);
 const notification=node('section',undefined,'op11-notice');notification.hidden=true;notification.setAttribute('role','status');notification.setAttribute('aria-live','polite');
 function currentState(){return readingStatus({online:navigator.onLine!==false,sync:referenceOnly?'unknown':syncState(),ready:!referenceOnly&&syncReady(),lifecycle:referenceOnly?null:lifecycle(),completed:referenceOnly?null:progress(),busy:claimBusy||syncBusy,blocked:claimBlocked})}
 function refreshState(force=false){if(!safe())return;const state=currentState(),key=JSON.stringify(state);if(!force&&key===lastStateKey)return;lastStateKey=key;progressLabel.textContent=state.count===null?'Book index · 300 aphorisms':state.count+'/300 recorded · '+state.chapter+'/30 chapters · '+state.act+'/6 acts'+(state.next?' · Next '+String(state.next).padStart(3,'0'):'');meter.hidden=state.count===null;if(state.count!==null)meter.value=state.count;syncLabel.textContent=referenceOnly?'Public reference · read only':state.label;syncLabel.dataset.state=state.kind;syncDetail.textContent=referenceOnly?'The numbered book index is available without signing in. Your private library remains locked.':state.detail;refresh.hidden=referenceOnly||!refreshCloud||!state.refresh;refresh.disabled=claimBusy||syncBusy;reviewSync.hidden=referenceOnly||state.kind!=='conflict'||!reviewCloud;if(!claimBusy&&edition&&!codexOpen&&!reviewId)paintCompletion(edition.entries[p.page-1]);}
 function notifyReceipt(receipt){const event=completionNotice(receipt);if(!event)return;notification.replaceChildren(node('h2',event.title),node('p',rewardText({...receipt.credited,gp:receipt.gp})));for(const name of event.unlocks)notification.append(node('p','Unlocked · '+name));if(event.milestones.length>1)notification.append(node('small',event.milestones.join(' · ')));if(event.n<300)notification.append(button('Read next aphorism',()=>go(event.n+1)));for(const m of synthesesAt(event.n)){if(receipt.grants.includes(m.id))notification.append(button('Revisit '+m.label.toLowerCase(),()=>{notification.hidden=true;openReview(m.id)}))}notification.append(button('Dismiss reward notice',()=>{notification.hidden=true}));notification.dataset.kind=event.kind;notification.hidden=false;}

 const article=node('article',undefined,'op3-article'),heading=node('h1');heading.tabIndex=-1;
 const passage=node('p',undefined,'op3-passage'),foot=node('section',undefined,'op3-footnote');foot.hidden=true;
 const boundary=node('section',undefined,'op7-boundary');boundary.setAttribute('aria-label','Reading milestones');
 const completion=node('section',undefined,'op8-completion');completion.setAttribute('aria-label','Reading completion');
 const personal=node('div',undefined,'op9-reader-tools');article.append(heading,passage,foot,personal,completion,boundary);
 const rewardText=(r)=>'+'+r.Magic+' Magic XP · +'+r.Thieving+' Thieving XP · +'+r.gp+' gp';
 function paintCompletion(row){
  completion.replaceChildren(node('h2','Reading objective'));
  const count=progress(),plan=rewardPlan(p.page),receipt=receiptFor(row.id);
  if(Number.isInteger(count)&&p.page<=count){
   completion.append(node('p',navigator.onLine!==false&&syncReady()&&!claimBlocked?'Completed · no repeat rewards.':'Locally recorded · cloud confirmation unavailable. No repeat claim.'));
   if(receipt){completion.append(node('p',rewardText({...receipt.credited,gp:receipt.gp}),'op8-award'));if(receipt.grants.length>1)completion.append(node('p',receipt.grants.slice(1).map(id=>synthesisFor(id)?.label??id).join(' · ')+' milestone rewards included.'))}
   if(p.page<300)completion.append(button('Continue to next aphorism',()=>go(p.page+1)));
   return;
  }
  if(!Number.isInteger(count)||p.page!==count+1){completion.append(node('p','Preview · complete preceding aphorisms in order.'));return}
  completion.append(node('p','Base rewards: '+rewardText(plan)));
  if(plan.grants.length>1)completion.append(node('p','Includes '+plan.grants.slice(1).map(g=>synthesisFor(g.id)?.label??g.id).join(' · ')+' milestone bonuses.'));
  const ready=!!claim&&!referenceOnly&&navigator.onLine!==false&&canClaim()&&!claimBlocked&&!syncBusy;
  const b=button('Confirm aphorism completed',async()=>{
   if(!safe()||claimBusy||syncBusy||claimBlocked||navigator.onLine===false||!canClaim()||progress()!==p.page-1)return;
   if(!confirm('Confirm that you have read this aphorism?'))return;
   claimBusy=true;b.disabled=true;refreshState();const id=row.id;
   let result;try{result=await claim(id)}catch{result={status:'unavailable'}}finally{claimBusy=false}
   if(!safe())return;
   if(result?.status==='confirmed'&&result.receipt?.id===id){
    paintCompletion(row);refreshState(true);notifyReceipt(result.receipt);status.textContent='Saved · '+rewardText({...result.receipt.credited,gp:result.receipt.gp});notification.scrollIntoView({block:'nearest'});
   }else if(result?.status==='pending'||result?.status==='conflict'){
    claimBlocked=true;refreshState(true);paintCompletion(row);status.textContent=result.status==='pending'?'Save pending. Close the reader and sync before recording more reading.':'Another device saved first. Close the reader and review the cloud save.';
   }else{refreshState(true);paintCompletion(row);status.textContent='Completion not confirmed. Check your current objective and connection before retrying.'}
  });b.dataset.op8Claim=row.id;b.disabled=!ready||claimBusy;
  completion.append(b,node('p',ready?'Confirm only after reading. Equipped skin bonuses may increase XP; the skill cap still applies.':'Claims require an active adventure and a ready cloud save. Reading remains available.'));
 }
 const reviewPanel=node('section',undefined,'op7-review');reviewPanel.hidden=true;reviewPanel.setAttribute('aria-label','Reading milestone');
 function openReview(id){if(!safe()||claimBusy||!synthesisFor(id))return;codexOpen=false;codex.hide();reviewId=id;reviewSelect.value=id;reviews.open=false;paint();body.scrollTop=0;reviewPanel.querySelector('h1')?.focus({preventScroll:true})}
 function closeReview(){if(!safe())return;reviewId=null;if(referenceOnly){openCodex();return}paint();body.scrollTop=0;if(edition)heading.focus({preventScroll:true})}
 function paintReview(){
  const m=synthesisFor(reviewId);reviewPanel.hidden=!m;reviewPanel.replaceChildren();delete reviewPanel.dataset.op7Review;
  if(!m)return;
  reviewPanel.dataset.op7Review=m.id;reviewSelect.value=m.id;
  const h=node('h1',m.label+' progress');h.tabIndex=-1;
  let count=null;try{count=progress()}catch{}
  const state=milestoneStatus(m.id,count),label=state?(state.complete?'Milestone reached':'Preview · milestone not yet reached')+' · '+state.covered+'/'+state.total+' recorded aphorisms':'Preview · recorded progress unavailable';
  reviewPanel.append(button('Return to reading',closeReview),node('p','Aphorisms '+String(m.first).padStart(3,'0')+'–'+String(m.last).padStart(3,'0'),'op3-meta'),h,node('p',label,'op7-status'),node('p','Viewing milestones does not grant rewards.','op3-meta'));
  const links=node('section',undefined,'op7-links');links.append(node('h3','Open original aphorisms'));
  if(!edition)links.append(node('p','Import your EPUB to open the corresponding passages.'));
  for(const n of [m.first,m.last]){const b=button('Aphorism '+String(n).padStart(3,'0'),()=>go(n));b.disabled=!edition;links.append(b)}
  reviewPanel.append(links);
 }
 const welcome=node('section',undefined,'op3-welcome');welcome.append(node('h1','Open your Oracle'),node('p','Import the supplied Penguin edition to read all 300 aphorisms and their editorial notes. Your imported book is backed up privately when signed in and connected.'),button('Choose EPUB',()=>{if(safe())file.click()}));
 const codex=makeCodex({owner,live:safe,progress,history,syncReady:()=>navigator.onLine!==false&&syncReady(),privateEnabled:!referenceOnly,entries:()=>edition?.entries??[],hasEdition:()=>!!edition,openPassage:n=>go(n),close:()=>{if(!safe())return;if(referenceOnly){dialog.close();return}codexOpen=false;codex.hide();paint();body.scrollTop=0},scroll:()=>{body.scrollTop=0}});
 function openCodex(id){if(!safe()||claimBusy)return;codexOpen=true;paint();codex.show(id)}
 body.append(overview,status,notification,welcome,article,reviewPanel,codex.panel);dialog.append(top,toolbar,body);
 const noteIndex=()=>new Map(edition.notes.map(n=>[n.id,n]));
 function showNote(id,b){
  if(!safe()||!edition)return;
  ref?.setAttribute('aria-expanded','false');
  if(selectedNote===id){selectedNote=null;ref=null;foot.hidden=true;return}
  const n=noteIndex().get(id);if(!n||n.aphorismId!==edition.entries[p.page-1].id)return;
  selectedNote=id;ref=b;b.setAttribute('aria-expanded','true');foot.replaceChildren(node('h2','Editorial note '+n.number));
  const content=node('p');renderTokens(content,n.tokens);foot.append(content,button('Close note',()=>{foot.hidden=true;selectedNote=null;ref?.setAttribute('aria-expanded','false');ref?.focus();ref=null}));foot.hidden=false;foot.tabIndex=-1;foot.focus({preventScroll:true});
  foot.scrollIntoView({block:'nearest'});
 }
 function paint(){
  if(!safe())return;
  welcome.hidden=referenceOnly||!!edition||!!reviewId||codexOpen;article.hidden=!edition||!!reviewId||codexOpen;navigation.hidden=!edition||codexOpen;resume.hidden=!edition||codexOpen;remove.disabled=!edition;
  if(codexOpen){reviewPanel.hidden=true;return}
  paintReview();
  if(!edition){if(!reviewId&&!referenceOnly)library.open=true;return}
  const row=edition.entries[p.page-1];heading.textContent='Aphorism '+String(p.page).padStart(3,'0');jump.value=String(p.page);prev.disabled=p.page===1;forward.disabled=p.page===300;
  passage.replaceChildren();renderTokens(passage,row.tokens,showNote);foot.hidden=true;paintCompletion(row);personal.replaceChildren(codex.tools(row.id));
  boundary.replaceChildren();const at=synthesesAt(p.page);boundary.hidden=!at.length;
  if(at.length){boundary.append(node('h2','Reading milestones'),node('p','Milestones are recorded automatically when the required aphorisms are completed.'));for(const m of at){const b=button('Review '+m.label.toLowerCase(),()=>openReview(m.id));b.dataset.op7Milestone=m.id;boundary.append(b)}}
  const meta=node('p','Chapter '+Math.ceil(p.page/10)+' of 30 · Act '+Math.ceil(p.page/50)+' of 6 · '+p.page+'/300','op3-meta');article.querySelector('.op3-meta')?.remove();heading.before(meta);
  status.textContent='Reading position is separate from recorded progress.';
 }
 async function restoreBook(store){
  const original=await store.download();
  if(!safe()||!store.current())return false;
  await saveLocalEdition(owner,original);
  if(!safe()||!store.current())return false;
  const loaded=await loadLocalEdition(owner);
  if(!safe()||!store.current())return false;
  if(!validEdition(loaded))throw Error('Invalid cloud edition');
  edition=loaded;selectedNote=null;ref=null;
  if(openObjective&&!reviewId&&!codexOpen){const n=progress();if(Number.isInteger(n))p.page=Math.min(300,n+1);update()}
  paint();refreshState(true);if(codexOpen)codex.show();else if(!reviewId)codex.visit(edition.entries[p.page-1].id);
  bookStatus.textContent='Private cloud copy restored.';status.textContent='Private cloud copy restored. Available offline on this device.';return true;
 }
 file.onchange=async()=>{const f=file.files?.[0];file.value='';if(!safe()||referenceOnly||busy||claimBusy||!f)return;busy=true;file.disabled=restore.disabled=true;const store=oracleCloudStore();status.textContent='Checking EPUB and editorial links…';
  try{await saveLocalEdition(owner,f);if(!safe())return;const loaded=await loadLocalEdition(owner);if(!safe())return;if(!validEdition(loaded))throw Error('Invalid stored book');edition=loaded;library.open=false;selectedNote=null;ref=null;paint();if(codexOpen)codex.show();else if(!reviewId)codex.visit(edition.entries[p.page-1].id);
   if(store&&store.current()&&navigator.onLine!==false){
    bookStatus.textContent='Uploading original EPUB privately…';status.textContent='Uploading original EPUB privately…';
    try{await store.upload(f);if(safe()&&store.current()){bookStatus.textContent='Original EPUB saved to your private cloud library.';status.textContent='Original EPUB saved to your private cloud library.'}}
    catch{if(safe()){bookStatus.textContent='Local import saved. Cloud upload not confirmed; re-import when connected.';status.textContent=bookStatus.textContent}}
   }else if(safe()){bookStatus.textContent='Local copy only. Re-import while signed in and online to back up the original.';status.textContent=bookStatus.textContent}
  }
  catch{if(safe())status.textContent='Import failed. Select the matching Penguin EPUB (ISBN 9780141966977). Your previous copy, if any, is preserved.'}
  finally{busy=false;if(safe())file.disabled=restore.disabled=false}
 };
 const profile=()=>{if((referenceOnly||!live())&&dialog.open){closed=true;dialog.close();dialog.remove()}};
 const stateChanged=e=>{if(!live()&&dialog.open){dialog.close();return}refreshState();if(!referenceOnly&&(e?.type==='online'||e?.type==='pageshow'||(e?.type==='visibilitychange'&&!document.hidden)))void codex.syncNotes()};
 const keys=e=>{if(!safe()||!edition||codexOpen||reviewId||claimBusy||!e.altKey||e.ctrlKey||e.metaKey||!['ArrowLeft','ArrowRight'].includes(e.key))return;e.preventDefault();go(p.page+(e.key==='ArrowRight'?1:-1))};
 dialog.addEventListener('keydown',keys);dialog.addEventListener('cancel',e=>{if(claimBusy)e.preventDefault()});
 dialog.addEventListener('close',()=>{closed=true;window.removeEventListener('irl-profile-change',profile);for(const event of ['online','offline','irl-oracle-sync-change','pageshow'])window.removeEventListener(event,stateChanged);document.removeEventListener('visibilitychange',stateChanged);dialog.remove();if(openedFocus?.isConnected)openedFocus.focus({preventScroll:true})},{once:true});
 window.addEventListener('irl-profile-change',profile);for(const event of ['online','offline','irl-oracle-sync-change','pageshow'])window.addEventListener(event,stateChanged);document.addEventListener('visibilitychange',stateChanged);document.body.append(dialog);dialog.showModal();update();paint();refreshState(true);
 if(referenceOnly){codex.show();return {close:()=>{if(dialog.open)dialog.close()}}}
 void codex.syncNotes();
 status.textContent='Checking local library…';
 busy=true;file.disabled=restore.disabled=true;
 try{const loaded=await loadLocalEdition(owner);if(!safe())return null;edition=validEdition(loaded)?loaded:null;if(edition&&openObjective&&!reviewId&&!codexOpen){const n=progress();if(Number.isInteger(n))p.page=Math.min(300,n+1);update()}paint();refreshState(true);if(codexOpen){codex.show();status.textContent='';}else{if(edition&&!reviewId)codex.visit(edition.entries[p.page-1].id);status.textContent=edition?'Reading position is separate from recorded progress.':'No local book imported.'}
  const store=oracleCloudStore();if(!edition&&store&&navigator.onLine!==false){bookStatus.textContent='Checking private cloud library…';try{await restoreBook(store)}catch{if(safe()){bookStatus.textContent='No readable cloud copy found. Import your EPUB to back it up.';status.textContent=bookStatus.textContent}}}else if(edition){bookStatus.textContent='Local reading copy available. Restore or import to manage the private cloud copy.'}}
 catch{if(safe()){if(codexOpen)codex.show();refreshState(true);status.textContent='Local book storage unavailable. The numbered book index remains available.'}}
 finally{busy=false;if(safe())file.disabled=restore.disabled=false}
 return {close:()=>{if(dialog.open)dialog.close()}};
}
