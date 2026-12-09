import assert from 'node:assert/strict';
export function patchQuestNavigationQO3(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO3 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO3=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {QUEST_SECTIONS,questSection,questHash,sectionFromHash,navForOwner,navigateQuest,questDestination}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 // Existing archive renderer supports both an inline host and legacy modal links.
 replace('function qf5Open(){',"function qf5Open(embedded=false){if(!embedded&&tab==='Quests'&&qo3State().section==='archive'){closeDialog();renderMobileQuestsMC6();return}");
 replace("showDialog('<section id=\"qf5-archive\"","const mountArchive=embedded?html=>{const target=el('qo3-content');if(target)target.innerHTML=html}:showDialog;\n mountArchive('<section id=\"qf5-archive\"");
 replace("const host=el('qf5-archive'),live=()=>host?.isConnected&&el('modal').open&&window.irlAccountId?.()===owner;","const host=el('qf5-archive'),live=()=>host?.isConnected&&(embedded?tab==='Quests'&&qo3State().section==='archive':el('modal').open)&&window.irlAccountId?.()===owner;");
 replace("if(!live())return;el('qf5-close').disabled=false;","if(window.irlAccountId?.()!==owner)return;if(embedded&&result.status==='confirmed'){qo3Navigate(r.action==='restore'?'discover':'active');toast(r.action==='restore'?'Adventure restored to available.':'Adventure resumed at saved progress.');return}if(!live())return;el('qf5-close').disabled=false;");
 replace("el('qf5-close').onclick=()=>{if(!busy)closeDialog()};paint();","el('qf5-close').onclick=()=>{if(!busy){if(embedded)qo3Navigate('active');else closeDialog()}};if(embedded)el('qf5-close').textContent='Back to active';paint();");
 replace("if(el('qf5-archive'))closeDialog()","if(el('modal').querySelector('#qf5-archive'))closeDialog()");
 replace("if(host.isConnected&&window.irlAccountId?.()===owner)qf5Open()","if(host.isConnected&&window.irlAccountId?.()===owner){closeDialog();if(tab==='Quests'&&qo3State().section==='archive')renderMobileQuestsMC6();else qf5Open()}");
 // Preserve existing Active cards and their bound handlers. QO4 replaces their layout.
 replace('function renderMobileQuestsMC6(){','function renderMobileQuestsLegacyQO3(){');
 replace('journalNames=new Set(presentation.journalNames)','journalNames=new Set(presentation.active.flatMap(r=>r.members.map(m=>m.name)))');
 replace("if(!qf3Visible(mobileMediaName,v.done)||!mobileMediaVisible(v,filter))return;","if(v.status!=='accepted'||v.done||!qf3Visible(mobileMediaName,v.done)||!mobileMediaVisible(v,filter))return;");
 replace("if(!qf3Visible(M.NAME,v.done)||!M.visible(v,filter))return;","if(v.status!=='accepted'||v.done||!qf3Visible(M.NAME,v.done)||!M.visible(v,filter))return;");
 const bridge=`
let qo3Navigation=null,qo3Intent=null,qo3DiscoverPage=0;
function qo3Owner(){return window.irlAccountId?.()||null}
function qo3State(){
 const owner=qo3Owner(),prior=qo3Navigation;
 qo3Navigation=window.irlQO3.navForOwner(prior,owner);
 if(prior!==qo3Navigation){qo3DiscoverPage=0;qo3Intent=null;const deep=window.irlQO3.sectionFromHash(location.hash);if(!prior&&deep)qo3Navigation.section=deep}
 return qo3Navigation;
}
function qo3Remember(){
 const s=qo3State(),root=el('panel');
 if(tab==='Quests'&&root?.querySelector('#qo3-nav'))s.scroll[s.section]=root.scrollTop;
}
function qo3Navigate(section,record=true){
 const s=qo3State(),next=window.irlQO3.questSection(section),from=tab;
 if(from==='Quests')qo3Remember();
 const root=el('panel');qo3Navigation=window.irlQO3.navigateQuest(s,qo3Owner(),next,s.scroll[s.section]);
 if(record&&from==='Quests'&&next!==s.section){
  history.replaceState({...history.state,ss1Tab:'Quests',qo3Owner:qo3Owner(),qo3Section:s.section},'',window.irlQO3.questHash(s.section));
  history.pushState({ss1Tab:'Quests',qo3Owner:qo3Owner(),qo3Section:next},'',window.irlQO3.questHash(next));
 }
 if(el('modal').open)closeDialog();
 if(from!=='Quests')switchGameTab('Quests',record);else renderMobileQuestsMC6();
 if(root)root.scrollTop=qo3Navigation.scroll[next]||0;
}
function qo3Button(id,label,fn){
 const b=document.createElement('button');b.type='button';b.className='btn';b.id=id;b.textContent=label;b.onclick=fn;return b;
}
function qo3Header(root,section){
 const nav=document.createElement('nav');nav.id='qo3-nav';nav.setAttribute('aria-label','Quest journal sections');
 const labels={active:'Active',discover:'Discover',archive:'Archive'};
 for(const key of window.irlQO3.QUEST_SECTIONS){const b=qo3Button(key==='archive'?'qf5-open':'qo3-'+key,labels[key],()=>qo3Navigate(key));b.dataset.qo3Section=key;b.setAttribute('aria-current',key===section?'page':'false');nav.append(b)}
 root.prepend(nav);
}
function qo3Discover(root){
 const p=qo2Snapshot(),host=document.createElement('section');host.id='qo3-content';root.append(host);
 const title=document.createElement('h2');title.textContent='Discover adventures';host.append(title);
 const tools=document.createElement('div');tools.className='qo3-tools';tools.append(qo3Button('fa10-board','Adventure board',openMobileAdventureBoardFA10),qo3Button('mr5-quest-atlas','World atlas',()=>openMobileAtlasMR5()),qo3Button('qf9-open','Recommendations',()=>qf9Open()),qo3Button('qo3-keepers','Meet keepers',openMobileKeeperDirectoryMR2));host.append(tools);
 if(!p.ok){host.append(document.createTextNode('Adventure catalogue unavailable. Existing progress is preserved.'));return}
 const rows=p.discover,limit=12;
 if(qo3Intent){const index=rows.findIndex(r=>r.id===qo3Intent);if(index>=0)qo3DiscoverPage=Math.floor(index/limit)}
 const pages=Math.max(1,Math.ceil(rows.length/limit));qo3DiscoverPage=Math.max(0,Math.min(pages-1,qo3DiscoverPage));
 const count=document.createElement('p');count.className='tiny';count.textContent=rows.length+' available adventures · '+(qo3DiscoverPage+1)+' / '+pages;host.append(count);
 for(const r of rows.slice(qo3DiscoverPage*limit,(qo3DiscoverPage+1)*limit)){
  const card=document.createElement('article');card.className='mc6-quest';card.dataset.qo3Adventure=r.id;
  const title=document.createElement('b');title.textContent=r.title;const sub=document.createElement('small');sub.textContent=r.category+(r.next?.skill?' · '+r.next.skill:'');card.append(title,sub);
  if(r.next){const text=document.createElement('p');text.textContent=r.next.label;card.append(text)}
  const candidate=p.candidates.find(c=>c.id===r.id&&c.name===r.next?.member);
  if(candidate?.kind==='specialist'){
   const model=nativeQuestModelsMC9().find(m=>m.name===candidate.name);
   if(model?.archive&&model.canAccept){const detail=document.createElement('div');detail.innerHTML=window.irlQuestSyncMC9.archiveControls(model,esc);card.append(detail);bindArchiveVA2(detail)}
  }else if(candidate)card.append(qo3Button('qo3-view-'+encodeURIComponent(r.id),'View adventure',()=>{if(!qf9Focus(candidate))toast('Adventure changed. Refresh the journal.')}));
  host.append(card);
 }
 const book=nativeQuestModelsMC9().find(m=>m.book&&!m.known&&!m.done&&qf2Allowed(m.name));
 if(book){const card=document.createElement('article');card.className='mc6-quest';card.dataset.qo3Preview=book.name;const b=document.createElement('b');b.textContent=book.book;const note=document.createElement('p');note.textContent='Not accepted. This reading route currently needs its existing acceptance record before objectives can be logged.';card.append(b,note);host.append(card)}
 if(!rows.length){const empty=document.createElement('p');empty.className='mc6-hint';empty.textContent='No new eligible adventures in this view.';host.append(empty)}
 const paging=document.createElement('div');paging.className='qo3-tools';const prev=qo3Button('qo3-prev','Previous',()=>{qo3DiscoverPage--;renderMobileQuestsMC6()}),next=qo3Button('qo3-next','Next',()=>{qo3DiscoverPage++;renderMobileQuestsMC6()});prev.disabled=qo3DiscoverPage===0;next.disabled=qo3DiscoverPage===pages-1;paging.append(prev,next);host.append(paging);
}
function qo3Archive(root){
 const host=document.createElement('section');host.id='qo3-content';root.append(host);
 const tools=document.createElement('div');tools.className='qo3-tools';tools.append(qo3Button('qf8-open','Decision chronicle',qf8Open));
 const writing=document.createElement('button');writing.type='button';writing.className='btn';writing.dataset.writingArchive='';writing.textContent='Writing archive';const photo=document.createElement('button');photo.type='button';photo.className='btn';photo.dataset.photoArchive='';photo.textContent='Photography album';tools.append(writing,photo);root.insertBefore(tools,host);
 qf5Open(true);
 if(!host.childElementCount){const note=document.createElement('p');note.className='mc6-hint';note.textContent='Sign in and sync to view archived adventures.';host.append(note)}
}
function renderMobileQuestsMC6(){
 const root=el('panel'),state=qo3State(),section=state.section;
 if(root.querySelector('#qo3-nav [aria-current="page"]')?.dataset.qo3Section===section)state.scroll[section]=root.scrollTop;
 if(section==='active'){
  renderMobileQuestsLegacyQO3();
  for(const id of ['fa10-board','mr5-quest-atlas','qf5-open','qf8-open','qf9-open'])el(id)?.remove();
  for(const button of root.querySelectorAll('[data-writing-archive],[data-photo-archive]')){const group=button.parentElement;button.remove();if(group&&!group.childElementCount)group.remove()}
  // Legacy filter still supports completed chapters inside an active line; completed lines live in Archive.
  // Retain a discover shortcut where the legacy filter controls expect one.
  const discover=root.querySelector('[data-mc6-discover]');if(discover)discover.onclick=()=>qo3Navigate('discover');
 }else{
  root.replaceChildren();
  if(section==='discover')qo3Discover(root);else qo3Archive(root);
 }
 qo3Header(root,section);
 if(qo3Intent){const id=qo3Intent;qo3Intent=null;requestAnimationFrame(()=>{if(tab!=='Quests'||qo3State().section!==section)return;const target=[...root.querySelectorAll('[data-qo3-adventure],[data-qf5-id],[data-quest-name]')].find(x=>x.dataset.qo3Adventure===id||x.dataset.qf5Id===id||x.dataset.questName&&qf2Id(x.dataset.questName)===id);target?.scrollIntoView({block:'start'})})}
}
function qo3OpenAdventure(id){
 const p=qo2Snapshot(),section=window.irlQO3.questDestination(p,id);if(!section)return false;
 const r=p.adventures.find(x=>x.id===id);
 if(section==='active'){mc6Filter='All';mc6Open.add(r.title);mc6Closed.delete(r.title)}
 qo3Navigate(section);qo3Intent=id;renderMobileQuestsMC6();
 if(section==='archive'&&el('qf5-search')){el('qf5-search').value=r.title;el('qf5-search').dispatchEvent(new Event('input'))}
 return true;
}
window.irlQuestNavigationQO3={open:qo3OpenAdventure,section:()=>qo3State().section,navigate:qo3Navigate};
window.addEventListener('popstate',()=>{
 const section=window.irlQO3.sectionFromHash(location.hash);
 if(section){const same=history.state?.qo3Owner===qo3Owner()||history.state?.qo3Owner===undefined;qo3Navigate(same?section:'active',false)}
 else if(tab==='Quests'&&history.state?.ss1Tab&&history.state.ss1Tab!=='Quests'&&MOBILE_TABS.includes(history.state.ss1Tab))switchGameTab(history.state.ss1Tab,false);
});
window.addEventListener('irl-profile-change',()=>{
 if(qo3Navigation?.owner===qo3Owner())return;
 qo3Navigation=window.irlQO3.navForOwner(null,qo3Owner());qo3Intent=null;qo3DiscoverPage=0;
 if(tab==='Quests'){history.replaceState({ss1Tab:'Quests',qo3Owner:qo3Owner(),qo3Section:'active'},'',window.irlQO3.questHash('active'));renderMobileQuestsMC6()}
});
`;
 replace('function renderMobileQuestsLegacyQO3(){',bridge+'\nfunction renderMobileQuestsLegacyQO3(){');
 // Integrate with the existing SS1 history router instead of installing competing route state.
 replace("({'#skin-shop':'SkinShop','#combat-arena':'CombatArena'}[location.hash]||'Skills')","({'#skin-shop':'SkinShop','#combat-arena':'CombatArena'}[location.hash]||(/^#quests\\/(active|discover|archive)$/.test(location.hash)?'Quests':'Skills'))");
 replace("if(p)panelScroll[tab]=p.scrollTop;if(n!==tab&&mobileSkillsOnly){const wasRoute=Object.hasOwn(ss1Routes,tab),isRoute=Object.hasOwn(ss1Routes,n);","if(p)panelScroll[tab]=p.scrollTop;if(tab==='Quests')qo3Remember();if(n!==tab&&mobileSkillsOnly){const wasRoute=Object.hasOwn(ss1Routes,tab)||tab==='Quests',isRoute=Object.hasOwn(ss1Routes,n)||n==='Quests';");
 replace("if(isRoute)url.hash=ss1Routes[n];else url.hash='';","if(n==='Quests')url.hash=window.irlQO3.questHash(qo3State().section);else if(isRoute)url.hash=ss1Routes[n];else url.hash='';");
 replace("history.pushState({ss1Tab:n,ss9Intent:isRoute?ss9Clean(n,ss9Intent??{}):null},'',url)","history.pushState({ss1Tab:n,ss9Intent:isRoute?ss9Clean(n,ss9Intent??{}):null,...(n==='Quests'?{qo3Owner:qo3Owner(),qo3Section:qo3State().section}:{})},'',url)");
 // Skill shortcuts bypass switchGameTab in legacy code; use the existing router first.
 replace("mobileSkillOpen=true;tab='Skills';renderMobileViewMC7();","if(tab==='Quests')switchGameTab('Skills');mobileSkillOpen=true;tab='Skills';renderMobileViewMC7();");
 replace("if(root)root.scrollTop=prior||0;}","if(root)root.scrollTop=tab==='Quests'?qo3State().scroll[qo3State().section]||0:prior||0;}");
 // Existing specialist recommendation and chapter links must select the correct subpage.
 replace("if(fresh.kind==='specialist'){const m=","if(fresh.kind==='specialist'&&qo2Snapshot().discover.some(r=>r.id===fresh.id))return qo3OpenAdventure(fresh.id);\n if(fresh.kind==='specialist'){const m=");
 replace("mc6Closed.delete(m.line);switchGameTab('Quests');","mc6Closed.delete(m.line);qo3Navigate('active');");
 replace("closeDialog();mc6Filter='All';switchGameTab('Quests');requestAnimationFrame","closeDialog();mc6Filter='All';qo3Navigate('active');requestAnimationFrame");
 // Accepted investigations move from discovery to their newly active questline.
 replace("toast(action==='bookmark'?'Viewing position saved.'","if(action==='accept'&&tab==='Quests'&&qo3State().section==='discover')qo3OpenAdventure(qf2Id(name));\n  toast(action==='bookmark'?'Viewing position saved.'");
 // Exact legacy callbacks for Archive/reading and ordinary quest replay deep links.
 replace("mc6Closed.delete(q.line);switchGameTab('Quests');","mc6Closed.delete(q.line);qo3Navigate('active');");
 replace("if(q.done)mc6Completed.add(q.line);switchGameTab('Quests');","if(q.done)mc6Completed.add(q.line);if(q.done&&qo3OpenAdventure(qf2Id(q.name)))return;qo3Navigate('active');");
 replace("if(done)mc6Completed.add(s.line||'__standalone__');switchGameTab('Quests');","if(done)mc6Completed.add(s.line||'__standalone__');if(done&&qo3OpenAdventure(qf2Id(q[0])))return;qo3Navigate('active');");
 // CSS stays in the already precached HTML; no new dependencies.
 replace('</head>',`<style id="qo3-style">
#qo3-nav{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:5px;margin:0 0 12px}
#qo3-nav button{min-width:0;min-height:44px;padding:8px 4px;font-size:inherit}
#qo3-nav button[aria-current="page"]{border-color:#b9a36c;background:rgba(185,163,108,.18);box-shadow:inset 0 -2px #b9a36c}
.qo3-tools{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0 12px}
.qo3-tools button{min-height:44px}
#qo3-content #qf5-archive{max-width:none;width:auto;margin:0;padding:0}
#qo3-content .mc6-quest{margin:8px 0}
</style></head>`);
 return html;
}
