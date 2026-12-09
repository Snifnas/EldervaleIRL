import assert from 'node:assert/strict';
export function patchActiveJournalQO4(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO4 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO4=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {journalPreferences,orderActiveAdventures,activeJournalView,toggleJournalPin,moveJournalAdventure,journalProgress}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
let qo4OwnerKey=null,qo4Prefs=null,qo4Expanded=null,qo4BookTitles=new Map();
function qo4State(){
 const owner=qo3Owner()||'guest';
 if(qo4Prefs&&qo4OwnerKey===owner)return qo4Prefs;
 qo4OwnerKey=owner;qo4Expanded=null;
 let raw=null;try{if(owner!=='guest')raw=JSON.parse(localStorage.getItem('eldervale-qo4:'+encodeURIComponent(owner))||'null')}catch{}
 qo4Prefs=window.irlQO4.journalPreferences(raw);return qo4Prefs;
}
function qo4Persist(){try{if(qo4OwnerKey!=='guest')localStorage.setItem('eldervale-qo4:'+encodeURIComponent(qo4OwnerKey),JSON.stringify({pins:qo4Prefs.pins,order:qo4Prefs.order}))}catch{}}
function qo4Repaint(){const root=el('panel'),top=root.scrollTop;renderMobileQuestsMC6();root.scrollTop=top}
function qo4Node(tag,text,cls){const n=document.createElement(tag);if(text!==undefined)n.textContent=text;if(cls)n.className=cls;return n}
function qo4Button(text,fn,cls='btn'){const b=qo4Node('button',text,cls);b.type='button';b.onclick=fn;return b}
function qo4Fresh(id){return qo2Snapshot().active.find(r=>r.id===id)||null}
function qo4Title(r){return r.members.map(m=>qo4BookTitles.get(m.name)).find(Boolean)||r.title}
function qo4Meter(r){
 const root=qo4Node('div',undefined,'qo4-progress'),p=window.irlQO4.journalProgress(r.progress);
 if(!p){root.append(qo4Node('small','Progress unavailable'));return root}
 const bar=qo4Node('div',undefined,'qo4-meter');bar.setAttribute('aria-hidden','true');
 const completed=qo4Node('i',undefined,'qo4-earned');completed.style.width=p.completePercent+'%';
 const imported=qo4Node('i',undefined,'qo4-imported');imported.style.width=p.importPercent+'%';bar.append(completed,imported);
 root.append(bar,qo4Node('small',p.completed+'/'+p.total+' '+p.unit+' completed'+(p.imported?' · '+p.imported+' imported':'')+(p.skipped?' · '+p.skipped+' skipped':'')));return root;
}
function qo4Open(id,member=null){
 const row=qo4Fresh(id);if(!row)return false;
 const prefs=qo4State();prefs.category='all';prefs.skill='all';prefs.status='all';qo4Expanded=id;
 if(tab!=='Quests'||qo3State().section!=='active')qo3Navigate('active');else qo4Repaint();
 requestAnimationFrame(()=>{if(tab!=='Quests'||qo3State().section!=='active'||qo4Expanded!==id)return;const root=el('panel');const target=member?[...root.querySelectorAll('[data-quest-name]')].find(x=>x.dataset.questName===member):null;if(target?.closest('.qo4-past'))target.closest('.qo4-past').open=true;(target||[...root.querySelectorAll('[data-qo4-card]')].find(x=>x.dataset.qo4Card===id))?.scrollIntoView({block:'start'})});return true;
}
function qo4Continue(id){
 const r=qo4Fresh(id),n=r?.next;if(!n||!qf2Allowed(n.member)){toast('No available objective. Review this adventure.');return}
 if(r.family==='ordinary'){
  const q=QUESTS.find(a=>a[0]===n.member);if(!q||!mobileQuestEligible(q)||!mr2QuestVisible(q))return;
  if(!questKnown(q)){showQuestConversation(questSite(q));return}
  if(!qf4CanWork(q,n.index))return;const step=q[3][n.index];if(step)action(step[1],step[0],{quest:q[0],step:n.index,min:step[2]});return;
 }
 if(r.family==='media'||r.family==='game'){qf6Open(n.member);return}
 // Existing specialist forms remain bound to the authoritative claim paths.
 qo4Open(id,n.member);
}
function qo4Untrack(id){
 const r=qo4Fresh(id),name=r?.next?.member;
 if(!name||!r.tracked&&!r.followup)return;
 if(r.family==='specialist'&&r.tracked)return void nativeQuestTrackMC9(name,'off');
 if(r.family==='media')return void mobileMediaCommand('track','off');
 if(r.family==='game')return void mobileGameCommandVG9({route:window.irlGamesVG9.ID,kind:'track',enabled:false});
 if(clearQuestTracking())qo4Repaint();
}
function qo4Hero(r){
 const box=qo4Node('section',undefined,'mc6-tracked qo4-hero');box.dataset.qo4Hero=r.id;
 box.append(qo4Node('small',r.followup?'NEXT CHAPTER':'TRACKED ADVENTURE'),qo4Node('h3',qo4Title(r)));
 if(r.next){if(r.next.member!==r.title)box.append(qo4Node('b',r.next.member));box.append(qo4Node('p',r.next.label),qo4Node('small',[r.next.skill,r.next.minutes===null?null:Math.ceil(r.next.minutes)+' min remaining',r.next.revisit?'Revisit skipped objective':null].filter(Boolean).join(' · ')))}
 else box.append(qo4Node('p','No actionable objective right now.'));
 box.append(qo4Meter(r));
 const actions=qo4Node('div',undefined,'mc6-actions'),resume=qo4Button(r.followup?'Discover quest':r.family==='media'||r.family==='game'?'Choose stage':r.family==='specialist'?'Continue adventure':'Log objective',()=>qo4Continue(r.id),'mc6-primary');resume.dataset.mc6Resume=r.next?.member||'';resume.disabled=!r.next;actions.append(resume);const clear=qo4Button('Untrack',()=>qo4Untrack(r.id));clear.dataset.mc6Clear='';actions.append(clear);box.append(actions);return box;
}
function qo4Filter(label,key,values,prefs){
 const wrap=qo4Node('label',label,'qo4-filter'),select=qo4Node('select');select.id='qo4-'+key;
 for(const [value,title] of values){const option=qo4Node('option',title);option.value=value;select.append(option)}
 select.value=values.some(x=>x[0]===prefs[key])?prefs[key]:values[0][0];prefs[key]=select.value;select.onchange=()=>{prefs[key]=select.value;qo4Repaint()};wrap.append(select);return wrap;
}
function qo4Active(root){
 const prefs=qo4State(),M=window.irlQO4,p=qo2Snapshot(),view=M.activeJournalView(p,prefs);qo4BookTitles=new Map(nativeQuestModelsMC9().filter(m=>m.book).map(m=>[m.name,m.book]));
 if(!view.ok){renderMobileQuestsLegacyQO3();return}
 // Reuse the already bound legacy chapter/route forms inside the matching compact
 // adventure disclosure. No duplicate DOM IDs or new claim handlers.
 mc6Filter='All';renderMobileQuestsLegacyQO3();
 const cards=[...root.querySelectorAll('[data-quest-name]')],media=root.querySelector('[data-mobile-media-log]')?.closest('article'),game=root.querySelector('.vg9-game')?.closest('article');
 const reading=root.querySelector('.mc9-reading-shortcut'),investigation=root.querySelector('.va2-archive-shortcut'),curriculum=el('qf7-open');
 const manager=el('qf3-open');
 const byId=new Map(),unknown=[];
 for(const card of cards){const name=card.dataset.questName,id=qf2Id(name);if(!id){unknown.push(card);continue}if(!p.active.some(r=>r.id===id))continue;if(!byId.has(id))byId.set(id,[]);byId.get(id).push(card)}
 if(media)byId.set(qf2Id(mobileMediaName),[media]);if(game)byId.set(qf2Id(window.irlGamesVG9.NAME),[game]);
 root.replaceChildren();
 const host=qo4Node('section',undefined,'mc6-journal qo4-journal');host.id='qo3-content';root.append(host);
 const head=qo4Node('div',undefined,'qo4-title');head.append(qo4Node('h2','Quest journal'),qo4Node('small',view.count+' active adventures'));
 const manage=manager||qo4Button('Manage',()=>qf3Manage());manage.id='qf3-open';manage.textContent='Manage';head.append(manage);host.append(head);
 if(view.hero)host.append(qo4Hero(view.hero));else{const idle=qo4Node('p','Track an objective to keep your next adventure here.','mc6-hint');host.append(idle)}
 const filter=qo4Node('details',undefined,'qo4-filters');filter.open=prefs.category!=='all'||prefs.skill!=='all'||prefs.status!=='all'||prefs.group!=='none';filter.append(qo4Node('summary','Filter & group'));
 const controls=qo4Node('div',undefined,'qo4-filter-grid');controls.append(qo4Filter('Activity','category',[['all','All activities'],...view.categories.map(x=>[x,x])],prefs),qo4Filter('Skill','skill',[['all','All skills'],...view.skills.map(x=>[x,x])],prefs),qo4Filter('Progress','status',[['all','All active'],['actionable','Ready to continue'],['blocked','Blocked'],['started','Started'],['pinned','Pinned']],prefs),qo4Filter('Group by','group',[['none','None'],['category','Activity'],['skill','Skill']],prefs));filter.append(controls);host.append(filter);
 const ordered=M.orderActiveAdventures(p.active,prefs);
 for(const group of view.groups){
  const block=qo4Node('section',undefined,'qo4-group');block.append(qo4Node('h3',group.title));
  for(const r of group.rows){
   const details=qo4Node('details',undefined,'qo4-card');details.dataset.qo4Card=r.id;details.open=qo4Expanded===r.id;
   const summary=qo4Node('summary',undefined,'qo4-card-summary'),main=qo4Node('div',undefined,'qo4-card-main'),heading=qo4Node('div',undefined,'qo4-card-heading');
   if(r.next?.skill){const icon=qo4Node('span',undefined,'qo4-skill-icon');icon.innerHTML=window.irlSkillsMC2?.icon(r.next.skill)||'';heading.append(icon)}
   const titles=qo4Node('div',undefined,'qo4-card-title');titles.append(qo4Node('b',qo4Title(r)),qo4Node('small',r.category+(r.tracked?' · Tracked':prefs.pins.includes(r.id)?' · Pinned':'')+(r.blocked?' · Blocked':'')));heading.append(titles,qo4Node('span','›','qo4-chevron'));main.append(heading,qo4Meter(r));
   if(r.next)main.append(qo4Node('small',r.next.member===r.title?r.next.label:r.next.member+' · '+r.next.label,'qo4-next'));else main.append(qo4Node('small','No actionable objective','qo4-next'));
   summary.append(main);details.append(summary);
   const body=qo4Node('div',undefined,'qo4-detail'),actions=qo4Node('div',undefined,'qo4-card-actions');
   const pin=qo4Button(prefs.pins.includes(r.id)?'Unpin':'Pin',()=>{qo4Prefs=M.toggleJournalPin(qo4State(),r.id);qo4Persist();qo4Repaint()});pin.dataset.qo4Pin=r.id;actions.append(pin);
   const index=ordered.findIndex(x=>x.id===r.id);
   for(const [direction,label] of [[-1,'Move up'],[1,'Move down']]){const move=qo4Button(label,()=>{qo4Prefs=M.moveJournalAdventure(p.active,qo4State(),r.id,direction);qo4Persist();qo4Repaint()});move.disabled=!ordered[index+direction]||prefs.pins.includes(r.id)!==prefs.pins.includes(ordered[index+direction]?.id);actions.append(move)}
   const manageLine=qo4Button('Manage',()=>qf3Manage(r.id));manageLine.dataset.qf3Manage=r.id;actions.append(manageLine);body.append(actions);
   if(curriculum&&r.members.some(m=>m.name==='Lantern of Attention'))body.append(curriculum);
   if(reading&&r.members.some(m=>m.name==='Beyond the Veil'))body.append(reading);
   if(investigation&&r.members.some(m=>m.name==='The Sealed Manuscript'))body.append(investigation);
   const members=byId.get(r.id)||[],finished=members.filter(n=>n.classList.contains('done')),ongoing=members.filter(n=>!n.classList.contains('done'));
   for(const item of ongoing){for(const b of item.querySelectorAll('[data-qf3-manage]'))b.remove();body.append(item)}
   if(finished.length){const past=qo4Node('details',undefined,'qo4-past');past.append(qo4Node('summary','Completed chapters · '+finished.length),...finished);body.append(past)}
   if(!members.length)body.append(qo4Node('p','No current objective controls for this adventure. Saved progress is preserved.','mc6-hint'));
   details.append(body);details.ontoggle=()=>{if(!details.isConnected)return;if(details.open){qo4Expanded=r.id;for(const other of host.querySelectorAll('[data-qo4-card][open]'))if(other!==details)other.open=false}else if(qo4Expanded===r.id)qo4Expanded=null};
   block.append(details);
  }host.append(block);
 }
 if(!view.groups.length)host.append(qo4Node('p',view.count?'No adventures match these filters.':'No active adventures yet. Discover something new.','mc6-hint'));
 if(unknown.length){const saved=qo4Node('details',undefined,'qo4-past');saved.append(qo4Node('summary','Uncatalogued saved records · '+unknown.length),...unknown);host.append(saved)}
 const discover=qo4Button('Discover adventures',()=>qo3Navigate('discover'));discover.dataset.mc6Discover='';host.append(discover);
}
window.irlQuestJournalQO4={open:qo4Open};
window.addEventListener('irl-profile-change',()=>{if(qo4OwnerKey!==(qo3Owner()||'guest')){qo4OwnerKey=null;qo4Prefs=null;qo4Expanded=null}});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace("if(section==='active'){\n  renderMobileQuestsLegacyQO3();\n  for(const id of ['fa10-board','mr5-quest-atlas','qf5-open','qf8-open','qf9-open'])el(id)?.remove();","if(section==='active'){\n  qo4Active(root);\n  for(const id of ['fa10-board','mr5-quest-atlas','qf5-open','qf8-open','qf9-open'])el(id)?.remove();");
 replace("if(section==='active'){mc6Filter='All';mc6Open.add(r.title);mc6Closed.delete(r.title)}","if(section==='active')return qo4Open(id);");
 // Existing skill, keeper, specialist and recommendation links open the specific card.
 replace("mc6Closed.delete(q.line);qo3Navigate('active');","mc6Closed.delete(q.line);if(qo4Open(qf2Id(q.name),q.name))return;qo3Navigate('active');");
 replace("if(q.done&&qo3OpenAdventure(qf2Id(q.name)))return;qo3Navigate('active');","if(q.done&&qo3OpenAdventure(qf2Id(q.name)))return;if(qo4Open(qf2Id(q.name),q.name))return;qo3Navigate('active');");
 replace("if(done&&qo3OpenAdventure(qf2Id(q[0])))return;qo3Navigate('active');","if(done&&qo3OpenAdventure(qf2Id(q[0])))return;if(qo4Open(qf2Id(q[0]),q[0]))return;qo3Navigate('active');");
 replace("mc6Closed.delete(m.line);qo3Navigate('active');","mc6Closed.delete(m.line);if(qo4Open(fresh.id,fresh.name))return true;qo3Navigate('active');");
 replace("closeDialog();mc6Filter='All';qo3Navigate('active');requestAnimationFrame","closeDialog();mc6Filter='All';if(qo4Open(fresh.id,fresh.name))return true;qo3Navigate('active');requestAnimationFrame");
 replace('</head>',`<style id="qo4-style">
.qo4-journal{display:flex;flex-direction:column;gap:12px}.qo4-title{display:flex;align-items:center;gap:8px;flex-wrap:wrap}.qo4-title h2{margin:0;flex:1}.qo4-title .btn{min-height:44px}
.qo4-hero{margin:0;padding:14px}.qo4-hero h3{margin:5px 0}.qo4-hero p{margin:8px 0;overflow-wrap:anywhere}
.qo4-card{border:1px solid rgba(187,166,109,.34);border-radius:8px;background:rgba(125,148,117,.08);margin:7px 0;overflow:hidden}
.qo4-card-summary{cursor:pointer;list-style:none;padding:11px 12px;min-height:44px}.qo4-card-summary::-webkit-details-marker{display:none}.qo4-card[open] .qo4-chevron{transform:rotate(90deg)}
.qo4-card-heading{display:flex;align-items:center;gap:8px}.qo4-card-title{flex:1;min-width:0;overflow-wrap:anywhere}.qo4-card-title b,.qo4-card-title small{display:block}.qo4-card-title b{font-size:1rem}.qo4-chevron{font-size:1.6em;line-height:1}.qo4-skill-icon svg{width:26px;height:26px}
.qo4-progress{display:flex;flex-direction:column;gap:4px;margin:6px 0}.qo4-meter{height:5px;background:rgba(0,0,0,.35);border-radius:5px;display:flex;overflow:hidden}.qo4-meter i{display:block;flex-shrink:0}.qo4-earned{background:#c9b47d}.qo4-imported{background:#839c8e}
.qo4-next{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden;overflow-wrap:anywhere}.qo4-detail{border-top:1px solid rgba(187,166,109,.25);padding:10px}.qo4-card-actions{display:flex;flex-wrap:wrap;gap:6px;margin-bottom:8px}.qo4-card-actions button{min-height:44px}
.qo4-filters{padding:9px;border:1px solid rgba(187,166,109,.25);border-radius:8px}.qo4-filters summary,.qo4-past summary{cursor:pointer;min-height:44px;display:flex;align-items:center}.qo4-filter-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}.qo4-filter{display:flex;flex-direction:column;min-width:0}.qo4-filter select{width:100%;min-height:44px}.qo4-group h3{font-size:.92rem;margin:5px 0}.qo4-past{margin-top:8px}
</style></head>`);
 return html;
}
