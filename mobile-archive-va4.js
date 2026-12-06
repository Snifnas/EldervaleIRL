/* VA3–VA4: private investigations; independent from canonical quest catalogue. */
(function(w){'use strict';
const M=w.irlQuestSyncMC9,catalog=M.definitions,finished=M.finished;
const obj=v=>v&&typeof v==='object'&&!Array.isArray(v)?v:{};
const owner=s=>String(s.name||'').trim().toLowerCase();
/* VA3: private, bounded case files. One revision per accepted dossier edit.
 * All edits are independent of quest completion, XP and the viewing bookmark. */
// The original save key is retained for compatibility; the ledger now spans curated paths.
const DOSSIER_ID='jung-001',DOSSIER_LIMIT=65536,CLAIM_LIMIT=40;
const CLASSIFICATIONS=['Unclassified','Documented','Theoretical','Interpretative','Speculative','Disputed'];
const CLASS_HELP=['Not yet assessed.','Supported by credible historical evidence.','An explanatory framework, not necessarily an empirical finding.','A possible reading of symbols or events.','Insufficient supporting evidence.','Credible competing accounts exist.'];
const archiveDefs=()=>catalog.filter(q=>q.archive);
const dossierOwner=s=>archiveDefs().some(q=>q.owner===owner(s));
const isObject=v=>!!v&&typeof v==='object'&&!Array.isArray(v);
const emptyDossier=()=>({revision:0,notes:{},claims:[],conclusion:'',updated:''});
const bounded=(v,n)=>typeof v==='string'&&v.length<=n;
const dateOK=v=>typeof v==='string'&&Number.isFinite(Date.parse(v));
function sourceURL(v){
 if(!bounded(v,300))return null;
 const raw=v.trim();if(!raw)return '';
 try{const u=new URL(raw);return u.protocol==='https:'&&!u.username&&!u.password&&u.hostname&&u.href.length<=300?u.href:null}catch{return null}
}
function validDossier(d){
 if(!isObject(d)||!Number.isSafeInteger(d.revision)||d.revision<0||!isObject(d.notes)||!Array.isArray(d.claims)||d.claims.length>CLAIM_LIMIT||!bounded(d.conclusion,1800)||!(d.updated===''||dateOK(d.updated)))return false;
 if(Object.entries(d.notes).some(([k,v])=>!archiveDefs().some(q=>q.name===k)||!bounded(v,1200)))return false;
 const seen=new Set();
 for(const c of d.claims){
  if(!isObject(c)||!/^c[1-9][0-9]{0,15}$/.test(c.id)||seen.has(c.id)||!archiveDefs().some(q=>q.name===c.quest)||!bounded(c.claim,400)||!c.claim.trim()||!CLASSIFICATIONS.includes(c.classification)||!bounded(c.reference,240)||sourceURL(c.url)===null||!bounded(c.reasoning,600)||!dateOK(c.created)||!dateOK(c.updated)||!Array.isArray(c.history)||c.history.length>5||!Number.isSafeInteger(c.revisions)||c.revisions<0)return false;
  if(c.classification==='Documented'&&!c.reference.trim()&&!c.url)return false;
  if(c.history.some(h=>!isObject(h)||!CLASSIFICATIONS.includes(h.from)||!CLASSIFICATIONS.includes(h.to)||h.from===h.to||!bounded(h.reason,240)||!h.reason.trim()||!dateOK(h.at)))return false;
  seen.add(c.id);
 }
 return new TextEncoder().encode(JSON.stringify(d)).length<=DOSSIER_LIMIT;
}
function dossier(s){
 if(!dossierOwner(s))return null;
 const root=s.veiledArchiveV1;
 if(root!==undefined&&!isObject(root))return null;
 const cases=root?.dossiers;
 if(cases!==undefined&&!isObject(cases))return null;
 const raw=cases?.[DOSSIER_ID];
 if(raw===undefined)return emptyDossier();
 return validDossier(raw)?JSON.parse(JSON.stringify(raw)):null;
}
function editDossier(s,cmd){
 const d=dossier(s);
 if(!d||!isObject(cmd)||cmd.revision!==d.revision||!dateOK(cmd.stamp)||d.revision>=Number.MAX_SAFE_INTEGER)return false;
 const name=cmd.quest;
 if(cmd.kind==='note'){
  if(!archiveDefs().some(q=>q.name===name)||!bounded(cmd.body,1200))return false;
  const body=cmd.body.trim();if((d.notes[name]||'')===body)return false;
  if(body)d.notes[name]=body;else delete d.notes[name];
 }else if(cmd.kind==='conclusion'){
  if(!bounded(cmd.body,1800)||d.conclusion===cmd.body.trim())return false;
  d.conclusion=cmd.body.trim();
 }else if(cmd.kind==='delete'){
  const i=d.claims.findIndex(c=>c.id===cmd.id);if(i<0)return false;d.claims.splice(i,1);
 }else if(cmd.kind==='claim'){
  const x=cmd.claim;if(!isObject(x)||!archiveDefs().some(q=>q.name===x.quest)||!bounded(x.claim,400)||!x.claim.trim()||!CLASSIFICATIONS.includes(x.classification)||!bounded(x.reference,240)||!bounded(x.reasoning,600)||!bounded(x.reason,240))return false;
  const url=sourceURL(x.url);if(url===null||x.classification==='Documented'&&!x.reference.trim()&&!url)return false;
  const index=d.claims.findIndex(c=>c.id===cmd.id),old=d.claims[index];
  if(cmd.id&&index<0||!old&&d.claims.length>=CLAIM_LIMIT)return false;
  const changed=old&&old.classification!==x.classification;
  if(changed&&!x.reason.trim())return false;
  const row={...old,id:old?.id||'c'+(d.revision+1),quest:x.quest,claim:x.claim.trim(),classification:x.classification,reference:x.reference.trim(),url,reasoning:x.reasoning.trim(),created:old?.created||cmd.stamp,updated:cmd.stamp,history:old?.history||[],revisions:old?.revisions||0};
  if(old&&!changed&&['quest','claim','classification','reference','url','reasoning'].every(k=>old[k]===row[k]))return false;
  if(changed){row.history=[...row.history,{from:old.classification,to:row.classification,reason:x.reason.trim(),at:cmd.stamp}].slice(-5);row.revisions++}
  if(old)d.claims[index]=row;else d.claims.push(row);
 }else return false;
 d.revision++;d.updated=cmd.stamp;
 if(!validDossier(d))return false;
 const next={...obj(s.veiledArchiveV1),dossiers:{...obj(s.veiledArchiveV1?.dossiers),[DOSSIER_ID]:d}};
 // Keep comfortably below the native 512 KiB transport limit.
 if(new TextEncoder().encode(JSON.stringify({...s,veiledArchiveV1:next})).length>=500000)return false;
 s.veiledArchiveV1=next;return true;
}
function dossierMarkup(s,e,view={}){
 const d=dossier(s);if(!d)return '<h2>Investigation dossier</h2><p>Private archive unavailable. No records have been changed.</p><button class="btn" data-va3-close>Close</button>';
 const all=archiveDefs(),focus=all.find(q=>q.name===view.quest)||all.find(q=>!finished(s,q.name))||all[0],claim=d.claims.find(c=>c.id===view.edit),sourceList=[...new Set(all.map(q=>q.archive.source).filter(Boolean))];
 const filter=CLASSIFICATIONS.includes(view.filter)?view.filter:'All';
 const options=(xs,selected)=>xs.map(x=>'<option value="'+e(x)+'"'+(selected===x?' selected':'')+'>'+e(x)+'</option>').join('');
 const record=(c)=>'<article class="mc6-quest va3-claim"><div class="row"><b>'+e(c.classification)+'</b><small>'+e(c.quest)+'</small></div><p>'+e(c.claim)+'</p>'+(c.reference?'<small>'+e(c.reference)+'</small>':'')+(c.url&&sourceURL(c.url)?'<p><a href="'+e(sourceURL(c.url))+'" target="_blank" rel="noopener noreferrer">Open supporting source</a></p>':'')+(c.reasoning?'<p>'+e(c.reasoning)+'</p>':'')+(c.history.length?'<details><summary>Classification history · '+c.revisions+' revision'+(c.revisions===1?'':'s')+'</summary>'+c.history.slice().reverse().map(h=>'<p><small>'+e(h.at.slice(0,10))+' · '+e(h.from)+' → '+e(h.to)+'</small><br>'+e(h.reason)+'</p>').join('')+(c.revisions>c.history.length?'<small>Only the latest five changes are retained.</small>':'')+'</details>':'')+'<div class="mc6-actions"><button type="button" data-va3-edit="'+e(c.id)+'">Edit claim</button><button type="button" data-va3-delete="'+e(c.id)+'">Delete</button></div></article>';
 const form='<form class="mc9-reading-log va3-form" data-va3-form="claim" data-id="'+e(claim?.id||'')+'"><h3>'+(claim?'Revise claim':'Record a claim')+'</h3><label>Related investigation<select name="quest">'+options(all.map(q=>q.name),claim?.quest||focus.name)+'</select></label><label>Claim or question<textarea name="claim" maxlength="400" required rows="3">'+e(claim?.claim||'')+'</textarea></label><label>Your classification<select name="classification">'+options(CLASSIFICATIONS,claim?.classification||'Unclassified')+'</select></label><label>Source reference or timestamp<input name="reference" maxlength="240" value="'+e(claim?.reference||'')+'" placeholder="Author, page, or video timestamp"></label><label>Source URL (optional)<input type="url" name="url" maxlength="300" list="va3-sources" value="'+e(claim?.url||'')+'" placeholder="https://…"></label><datalist id="va3-sources">'+sourceList.map(u=>'<option value="'+e(u)+'"></option>').join('')+'</datalist><label>Evidence, alternative explanations and uncertainties<textarea name="reasoning" maxlength="600" rows="4">'+e(claim?.reasoning||'')+'</textarea></label>'+(claim?'<label>Reason for classification change<textarea name="reason" maxlength="240" rows="2"></textarea></label><small>Required only when changing classification.</small>':'')+'<div class="mc6-actions"><button type="submit" class="mc6-primary">'+(claim?'Save revision':'Add claim')+'</button>'+(claim?'<button type="button" data-va3-cancel-edit>Cancel edit</button>':'')+'</div></form>';
 return '<section class="va3-dossier" data-revision="'+d.revision+'"><div class="row"><h2>Archive dossier</h2><button type="button" data-va3-close>Close</button></div><p>Case 001 and independent paths · '+all.filter(q=>finished(s,q.name)).length+'/'+all.length+' objectives · '+d.claims.length+'/'+CLAIM_LIMIT+' claims</p><p class="mc6-hint">Private to your account, stored in the shared character save. Not end-to-end encrypted. Do not enter patient details, confidential information or secrets. No XP for notes or classifications.</p><p role="status" data-va3-status>'+e(view.status||'')+'</p><button type="button" data-va3-reload>Reload saved dossier</button><details open><summary>Observations and questions</summary><label>Investigation<select data-va3-note-select>'+options(all.map(q=>q.name),focus.name)+'</select></label><form class="mc9-reading-log va3-form" data-va3-form="note" data-quest="'+e(focus.name)+'"><label>Private notes<textarea name="body" maxlength="1200" rows="5">'+e(d.notes[focus.name]||'')+'</textarea></label><button type="submit">Save notes</button></form></details><details><summary>Research sources</summary>'+sourceList.map((u,i)=>'<p><a href="'+e(u)+'" target="_blank" rel="noopener noreferrer">'+e(all.find(q=>q.archive.source===u)?.archive.sourceLabel||['Double Agent: Carl Jung','Library of Congress · The Red Book','Deirdre Bair interview'][i]||'Research source')+'</a></p>').join('')+'</details><details open><summary>Evidence ledger · '+d.claims.length+'</summary><p class="mc6-hint">Classifications are your assessments, not verified facts. Documented requires a reference. Revise as evidence changes.</p><details><summary>Classification guide</summary>'+CLASSIFICATIONS.map((x,i)=>'<p><b>'+e(x)+'</b> · '+e(CLASS_HELP[i])+'</p>').join('')+'</details><label>Filter evidence<select data-va3-filter>'+options(['All',...CLASSIFICATIONS],filter)+'</select></label>'+d.claims.filter(c=>filter==='All'||c.classification===filter).map(record).join('')+(d.claims.length?'':'<p>No claims recorded yet.</p>')+(claim||d.claims.length<CLAIM_LIMIT?form:'<p>Claim limit reached. Delete an entry to make space.</p>')+'</details><details open><summary>Final assessment</summary><form class="mc9-reading-log va3-form" data-va3-form="conclusion"><label>What changed your view? What is uncertain? What evidence would change your mind?<textarea name="body" maxlength="1800" rows="6">'+e(d.conclusion)+'</textarea></label><button type="submit">Save assessment</button></form></details><small>Revision '+d.revision+(d.updated?' · '+e(d.updated.slice(0,10)):'')+' · Latest five classification changes per claim retained.</small></section>';
}


/* VA4: reusable, locally authored investigations. No scraping, AI or remote metadata calls.
 * User-supplied sources are unverified. Only sequential, completed objectives earn XP. */
const SUB_LIMIT=20,ACTIVE_LIMIT=4,SUB_BYTES=65536;
const TEMPLATES={
 Documentary:{minutes:60,xp:[60,45,45],first:'Watch the documentary (or the specific segment you have chosen). Record its central argument, two claims and their timestamps.'},
 Book:{minutes:90,xp:[80,45,45],first:'Read the selected book or specified chapters. Record the central argument, two claims and page or chapter references.'},
 Article:{minutes:25,xp:[35,45,45],first:'Read the article in full. Identify its main argument, two claims and the relevant passages.'},
 Podcast:{minutes:45,xp:[50,45,45],first:'Listen to the selected episode or segment. Identify its central argument, two claims and timestamps.'},
 Lecture:{minutes:45,xp:[50,45,45],first:'Watch or listen to the lecture. Identify its central argument, two claims and timestamps.'}
};
const TEMPLATE_TYPES=Object.keys(TEMPLATES);
function canonicalSubmissionURL(value){
 const normalized=sourceURL(value);if(!normalized)return null;
 try{
  const u=new URL(normalized),host=u.hostname.toLowerCase().replace(/^www\./,'');
  if(['youtube.com','m.youtube.com','youtu.be'].includes(host)){
   const id=host==='youtu.be'?u.pathname.split('/')[1]:u.pathname==='/watch'?u.searchParams.get('v'):u.pathname.match(/^\/(?:shorts|live|embed)\/([^/]+)/)?.[1];
   if(!/^[A-Za-z0-9_-]{11}$/.test(id||''))return null;
   return 'https://www.youtube.com/watch?v='+id;
  }
  u.hash='';for(const k of [...u.searchParams.keys()])if(/^utm_/i.test(k)||['fbclid','gclid','mc_cid','mc_eid'].includes(k.toLowerCase()))u.searchParams.delete(k);
  u.searchParams.sort();return u.href.length<=300?u.href:null;
 }catch{return null}
}
function submittedSteps(type){
 const t=TEMPLATES[type];if(!Object.hasOwn(TEMPLATES,type))return [];
 return [
  {title:'The First Encounter',task:t.first,minutes:t.minutes,xp:t.xp[0]},
  {title:'The Counterweight',task:'Choose one consequential claim. Consult an independent credible source, identify a competing explanation or limitation, and classify the claim. If corroboration is unavailable, state that explicitly.',minutes:25,xp:t.xp[1]},
  {title:'The Recorded Judgment',task:'Write a short synthesis: what you learned, what remains uncertain, and what evidence would change your view. Agreement with the source is not required.',minutes:20,xp:t.xp[2]}
 ];
}
const emptySubmissions=()=>({revision:0,entries:[]});
function validSubmissionStore(v){
 if(!isObject(v)||!Number.isSafeInteger(v.revision)||v.revision<0||!Array.isArray(v.entries)||v.entries.length>SUB_LIMIT)return false;
 const ids=new Set(),urls=new Set();let active=0;
 for(const x of v.entries){
  if(!isObject(x)||!/^s[1-9][0-9]{0,15}$/.test(x.id)||ids.has(x.id)||!Object.hasOwn(TEMPLATES,x.type)||!bounded(x.title,100)||!x.title.trim()||!bounded(x.reason,400)||!bounded(x.scope,160)||!x.scope.trim()||canonicalSubmissionURL(x.url)!==x.url||urls.has(x.url)||!['queued','active','complete','retired'].includes(x.status)||!dateOK(x.created)||!dateOK(x.updated)||!Array.isArray(x.receipts)||x.receipts.length>3)return false;
  if((x.status==='queued'&&x.receipts.length)||(x.status==='complete'&&x.receipts.length!==3)||(x.status==='active'&&x.receipts.length>=3)||(x.status==='retired'&&x.receipts.length>=3))return false;
  if(x.status==='active')active++;
  const steps=submittedSteps(x.type);
  for(const [i,r] of x.receipts.entries()){
   if(!isObject(r)||r.step!==i||r.xp!==steps[i].xp||!dateOK(r.t)||!Number.isInteger(r.minutes)||r.minutes<1||r.minutes>720||!bounded(r.body,1000)||r.body.trim().length<20||!bounded(r.reference,240)||!bounded(r.classification,20))return false;
   if(i===1&&(!CLASSIFICATIONS.includes(r.classification)||r.classification==='Unclassified'||!r.reference.trim()))return false;
  }
  ids.add(x.id);urls.add(x.url);
 }
 return active<=ACTIVE_LIMIT&&new TextEncoder().encode(JSON.stringify(v)).length<=SUB_BYTES;
}
function submissions(s){
 if(!dossierOwner(s))return null;
 const root=s.veiledArchiveV1;if(root!==undefined&&!isObject(root))return null;
 const raw=root?.submissions;
 if(raw===undefined)return emptySubmissions();
 return validSubmissionStore(raw)?JSON.parse(JSON.stringify(raw)):null;
}
function submissionEdit(s,cmd,hooks){
 const v=submissions(s);if(!v||!isObject(cmd)||cmd.revision!==v.revision||v.revision>=Number.MAX_SAFE_INTEGER||!dateOK(cmd.stamp))return null;
 let reward=null;
 const x=v.entries.find(x=>x.id===cmd.id);
 if(cmd.kind==='submit'){
  const url=canonicalSubmissionURL(cmd.url);
  if(!url||v.entries.length>=SUB_LIMIT||v.entries.some(x=>x.url===url)||catalog.some(q=>q.archive&&canonicalSubmissionURL(q.archive.source)===url)||!Object.hasOwn(TEMPLATES,cmd.type)||!bounded(cmd.title,100)||!cmd.title.trim()||!bounded(cmd.reason,400)||!bounded(cmd.scope,160)||!cmd.scope.trim())return null;
  v.entries.push({id:'s'+(v.revision+1),title:cmd.title.trim(),type:cmd.type,url,reason:cmd.reason.trim(),scope:cmd.scope.trim(),status:'queued',receipts:[],created:cmd.stamp,updated:cmd.stamp});
 }else if(cmd.kind==='start'){
  if(!x||x.status!=='queued'||v.entries.filter(x=>x.status==='active').length>=ACTIVE_LIMIT)return null;
  x.status='active';x.updated=cmd.stamp;
 }else if(cmd.kind==='retire'){
  if(!x||!['queued','active'].includes(x.status))return null;
  x.status='retired';x.updated=cmd.stamp;
 }else if(cmd.kind==='finish'){
  if(!x||x.status!=='active'||cmd.step!==x.receipts.length||!Number.isInteger(cmd.minutes)||cmd.minutes<1||cmd.minutes>720||!bounded(cmd.body,1000)||cmd.body.trim().length<20||!bounded(cmd.reference,240)||!bounded(cmd.classification,20)||typeof hooks?.gain!=='function'||!Array.isArray(s.log)||!Number.isFinite(s.xp?.Magic))return null;
  if(cmd.step===1&&(!CLASSIFICATIONS.includes(cmd.classification)||cmd.classification==='Unclassified'||!cmd.reference.trim()))return null;
  const step=submittedSteps(x.type)[cmd.step];if(!step)return null;
  const receipt={step:cmd.step,t:cmd.stamp,minutes:cmd.minutes,body:cmd.body.trim(),reference:cmd.reference.trim(),classification:cmd.step===1?cmd.classification:''};
  receipt.xp=step.xp;x.receipts.push(receipt);x.updated=cmd.stamp;
  if(x.receipts.length===3)x.status='complete';
  reward={xp:step.xp,gp:0,credited:Math.min(cmd.minutes,Math.ceil(step.minutes*1.5),180),skill:'Magic',drop:null,finished:x.status==='complete'};
 }else return null;
 v.revision++;
 if(!validSubmissionStore(v))return null;
 const next={...obj(s.veiledArchiveV1),submissions:v};
 // Reserve space for the activity log and the native transport's 512 KiB limit.
 if(new TextEncoder().encode(JSON.stringify({...s,veiledArchiveV1:next})).length>=495000)return null;
 if(reward){
  hooks.gain('Magic',reward.xp);
  s.log.unshift({k:'Magic',name:'Veiled Archive · Submitted investigation · '+submittedSteps(x.type)[cmd.step].title,m:cmd.minutes,credited:reward.credited,xp:reward.xp,gp:0,drop:'',supply:null,t:cmd.stamp,rewardEpoch:18,effort:1,partial:false,archiveSubmission:x.id,archiveStep:cmd.step});
  s.log=s.log.slice(0,500);s.actionCount=Math.max(s.log.length,(s.actionCount||0)+1);
 }
 s.veiledArchiveV1=next;return {reward};
}
function submissionMarkup(s,e,view={}){
 const store=submissions(s);if(!store)return '<h2>Submitted investigations unavailable</h2><button type="button" data-va4-close>Close</button>';
 const chosen=store.entries.find(x=>x.id===view.id),active=store.entries.filter(x=>x.status==='active').length;
 const options=(xs)=>xs.map(x=>'<option>'+e(x)+'</option>').join('');
 const rows=store.entries.slice().reverse().map(x=>'<article class="mc6-quest"><div class="row"><b>'+e(x.title)+'</b><small>'+e(x.status)+'</small></div><small>'+e(x.type)+' · '+x.receipts.length+'/3 objectives</small><button type="button" data-va4-case="'+e(x.id)+'">Open investigation</button></article>').join('');
 const form='<form class="mc9-reading-log va3-form" data-va4-form="submit"><h3>Submit to the Archive</h3><label>Title<input name="title" maxlength="100" required></label><label>Type<select name="type">'+options(TEMPLATE_TYPES)+'</select></label><label>Source URL<input name="url" type="url" maxlength="300" required placeholder="https://…"></label><label>Scope<input name="scope" maxlength="160" required placeholder="Whole source, chapters, or timestamp range"></label><label>What interests you?<textarea name="reason" maxlength="400" rows="3"></textarea></label><small>Sources are not automatically fetched or fact-checked. Submission awards no XP.</small><button type="submit" class="mc6-primary">Add to backlog</button></form>';
 let detail='';
 if(chosen){
  const steps=submittedSteps(chosen.type),step=steps[chosen.receipts.length];
  const receiptHTML=chosen.receipts.map((r,i)=>'<details><summary>'+e(steps[i].title)+' · +'+r.xp+' XP</summary><p>'+e(r.body)+'</p><small>'+e(r.reference)+'</small><p>'+e(r.classification)+'</p></details>').join('');
  const plan=steps.map((t,i)=>'<p><b>'+e(t.title)+'</b> · '+t.minutes+' min · +'+t.xp+' XP'+(i<chosen.receipts.length?' · Completed':'')+'<br>'+e(t.task)+'</p>').join('');
  const work=chosen.status==='active'&&step?'<form class="mc9-reading-log va3-form" data-va4-form="finish"><h3>'+e(step.title)+'</h3><p>'+e(step.task)+'</p><label>Actual work minutes<input name="minutes" type="number" min="1" max="720" required step="1" inputmode="numeric"></label><label>Your work<textarea name="body" minlength="20" maxlength="1000" required rows="5"></textarea></label><label>Source reference or explanation of unavailable evidence<input name="reference" maxlength="240"'+(chosen.receipts.length===1?' required':'')+'></label>'+(chosen.receipts.length===1?'<label>Classification<select name="classification">'+options(CLASSIFICATIONS.slice(1))+'</select></label>':'')+'<small>Only confirm after actually finishing this objective. +'+step.xp+' Magic XP.</small><button type="submit" class="mc6-primary">Complete objective</button></form>':'';
  detail='<button type="button" data-va4-back>Back to submissions</button><h3>'+e(chosen.title)+'</h3><p>'+e(chosen.type)+' · '+e(chosen.scope)+'</p><p><a href="'+e(chosen.url)+'" target="_blank" rel="noopener noreferrer">Open original source</a></p>'+(chosen.reason?'<p>'+e(chosen.reason)+'</p>':'')+'<details><summary>Investigation plan · '+steps.reduce((n,t)=>n+t.xp,0)+' Magic XP</summary>'+plan+'</details>'+receiptHTML+(chosen.status==='queued'?'<button type="button" data-va4-start'+(active>=ACTIVE_LIMIT?' disabled':'')+'>Begin investigation</button>':'')+work+(['queued','active'].includes(chosen.status)?'<button type="button" data-va4-retire>Retire investigation</button><small>Retired sources stay in the archive and cannot be submitted again.</small>':'');
 }
 return '<section class="va3-dossier va4-submissions" data-revision="'+store.revision+'" data-id="'+e(chosen?.id||'')+'" data-step="'+(chosen?.receipts.length||0)+'"><div class="row"><h2>Submitted investigations</h2><button type="button" data-va4-close>Close</button></div><p>'+active+'/'+ACTIVE_LIMIT+' active · '+store.entries.length+'/'+SUB_LIMIT+' retained</p><p class="mc6-hint">Account-private, not encrypted end to end. Do not enter confidential information. Template assignments are self-reported, not independently verified.</p><p role="status" data-va4-status>'+e(view.status||'')+'</p>'+(chosen?detail:rows+(store.entries.length<SUB_LIMIT?form:'<p>Submission limit reached.</p>'))+'</section>';
}

Object.assign(M,{submissions,submissionEdit,submissionMarkup,submittedSteps,canonicalSubmissionURL,TEMPLATE_TYPES,dossier,editDossier,dossierMarkup,CLASSIFICATIONS});
})(window);
