import assert from 'node:assert/strict';
export function patchAdventureDetailQO5(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO5 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO5=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {adventureDetail,objectiveRows,rewardLines,detailHistoryState,detailFromHistory}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
let qo5Detail=null,qo5Scroll=0;
function qo5Resolve(id){return window.irlQO5.adventureDetail(qo2Snapshot(),id)}
function qo5Forget(){qo5Detail=null;qo5Scroll=0}
function qo5Open(id){
 const detail=qo5Resolve(id);if(!detail)return false;
 const owner=qo3Owner();
 if(tab!=='Quests'||qo3State().section!==detail.section)qo3Navigate(detail.section);
 else if(!qo5Detail)qo3Remember();
 if(el('modal').open)closeDialog();
 if(qo5Detail?.id!==id||qo5Detail?.owner!==owner){
  qo5Detail={id,owner};qo5Scroll=0;
  history.pushState(window.irlQO5.detailHistoryState(history.state,owner,id),'',window.irlQO3.questHash(detail.section));
 }
 renderMobileQuestsMC6();el('panel').scrollTop=qo5Scroll;return true;
}
function qo5Close(){
 const section=qo3State().section,scroll=qo3State().scroll[section]||0;
 qo5Forget();const {qo5Id,...state}=history.state||{};
 history.replaceState(state,'',window.irlQO3.questHash(section));
 renderMobileQuestsMC6();qo3State().scroll[section]=scroll;el('panel').scrollTop=scroll;
}
function qo5Link(id,label='Open adventure'){
 const b=qo4Button(label,()=>{if(!qo5Open(id))toast('Adventure unavailable. Refresh the journal.')});
 b.dataset.qo5Open=id;return b;
}
function qo5Section(title){const n=qo4Node('section',undefined,'qo5-section');n.append(qo4Node('h3',title));return n}
function qo5Member(r,m,mode){
 const box=qo4Node('article',undefined,'qo5-member');
 box.append(qo4Node('b',m.name));
 const meta=[m.done?'Completed':m.known?'Accepted':'Available',m.completed===null?'Progress unavailable':m.completed+'/'+m.total+' '+m.unit+' completed',m.skipped?m.skipped+' skipped':null,m.imported?m.imported+' imported':null].filter(Boolean).join(' · ');
 box.append(qo4Node('small',meta));
 if(m.requirements)box.append(qo4Node('p',m.requirements,'qo5-requirement'));
 let steps=[],statuses=[],story='',source=null;
 if(m.family==='ordinary'){
  const q=QUESTS.find(a=>a[0]===m.name),site=q&&questSite(q);
  if(q&&site){story=q[2];steps=q[3].map(s=>({label:s[0],skill:s[1],minutes:s[2]}));const v=window.irlQF4.objectiveView(S,m.name,steps.length);statuses=v&&!(m.done&&v.skipped)?m.done?steps.map(()=> 'completed'):v.statuses:[]}
 }else if(m.family==='specialist'){
  const d=window.irlQuestSyncMC9.definitions.find(q=>q.name===m.name);
  if(d){story=d.archive?.dialogue||d.description||'';steps=d.steps.map(s=>({label:s[0],skill:s[1],minutes:s[2]}));const v=window.irlQF4.objectiveView(S,m.name,steps.length);statuses=v&&!(m.done&&v.skipped)?m.done?steps.map(()=> 'completed'):v.statuses:[];if(d.archive?.source)source={url:d.archive.source,label:d.archive.sourceLabel||'Open investigation source'}}
 }else{
  const d=qf6Spec(m.name),v=qf6Progress(S,d);
  if(d&&v){steps=d.labels.map((label,i)=>({label,skill:m.family==='media'?'Thieving':null,minutes:m.family==='media'?mobileMediaRoute[i]?.minutes:null}));statuses=v.statuses;story=m.family==='media'?'The Mentalist · canonical viewing route':'Red Dead Redemption 2 · story chronicle'}
 }
 if(story&&mode!=='archive')box.append(qo4Node('p',story));
 if(source&&mode!=='archive'){try{const url=new URL(source.url);if(url.protocol==='https:'){const a=qo4Node('a',source.label,'qo5-source');a.href=url.href;a.target='_blank';a.rel='noopener noreferrer';box.append(a)}}catch{}}
 const objectives=window.irlQO5.objectiveRows(statuses,steps,{historical:mode==='archive',hideUpcoming:m.family==='media'||m.family==='game'||!m.known});
 if(objectives.length){
  const list=qo4Node('details',undefined,'qo5-objectives');list.append(qo4Node('summary','Objective timeline · '+objectives.length));
  for(const o of objectives){const item=qo4Node('div',undefined,'qo5-objective');item.append(qo4Node('span',String(o.index+1),'qo5-index'));const text=qo4Node('div');text.append(qo4Node('b',o.label),qo4Node('small',[o.statusLabel,o.skill,o.minutes===null?null:o.minutes+' min estimated'].filter(Boolean).join(' · ')));item.append(text);list.append(item)}box.append(list);
 }
 if(mode!=='archive'&&!m.done){
  const lines=window.irlQO5.rewardLines(m.completionReward),next=window.irlQO5.rewardLines(m.next?.reward);
  if(lines.length)box.append(qo4Node('p','Completion reward: '+lines.join(' · '),'qo5-reward'));
  if(next.length)box.append(qo4Node('p','Next objective reward: '+next.join(' · '),'qo5-reward'));
 }
 if(m.done){const receipt=S.questCompletions?.[m.name];if(receipt){const earned=window.irlQO5.rewardLines({gp:receipt.gp,qp:receipt.qp,item:receipt.item,bonusXp:receipt.xp});if(earned.length)box.append(qo4Node('p','Recorded completion reward: '+earned.join(' · '),'qo5-reward'));if(receipt.t)box.append(qo4Node('small','Completed: '+historyTime(receipt.t)))}}
 return box;
}
function qo5Render(root,detail){
 const {row:r,section}=detail,owner=qo3Owner();
 if(root.querySelector('#qo5-detail'))qo5Scroll=root.scrollTop;
 let legacyBody=null;
 // Render only the selected legacy controls into the actual detail page. Their
 // existing callbacks and transaction guards are retained, not cloned.
 if(section==='active'){
  const prefs=qo4State(),previous={category:prefs.category,skill:prefs.skill,status:prefs.status,group:prefs.group};
  Object.assign(prefs,{category:'all',skill:'all',status:'all',group:'none'});
  try{qo4Active(root);const card=[...root.querySelectorAll('[data-qo4-card]')].find(x=>x.dataset.qo4Card===r.id);legacyBody=card?.querySelector('.qo4-detail')||null}finally{Object.assign(prefs,previous)}
 }
 root.replaceChildren();
 const host=qo4Node('article',undefined,'qo5-page');host.id='qo5-detail';host.dataset.qo5Id=r.id;root.append(host);
 const back=qo4Button('‹ Back to '+(section==='active'?'Active':section==='discover'?'Discover':'Archive'),qo5Close);back.id='qo5-back';host.append(back);
 const head=qo4Node('section',undefined,'qo5-head');head.append(qo4Node('small',r.category+' · '+({active:'Active',available:'Available',completed:'Completed','on-hold':'On hold',abandoned:'Abandoned',declined:'Declined'}[r.status]||r.status)),qo4Node('h2',qo4Title(r)),qo4Meter(r));
 if(r.skills.length)head.append(qo4Node('small','Skills: '+r.skills.join(' · ')));
 if(r.next&&section!=='archive'){const next=qo4Node('div',undefined,'qo5-current');next.append(qo4Node('small','NEXT OBJECTIVE'),qo4Node('b',r.next.member),qo4Node('p',r.next.label));if(r.next.minutes!==null)next.append(qo4Node('small',Math.ceil(r.next.minutes)+' min remaining estimate'));head.append(next)}
 host.append(head);
 if(section==='archive'){
  // QF5 owns all historical records and recovery. No active forms or previews.
  const history=qo5Section('Saved adventure record'),target=qo4Node('div');target.id='qo3-content';history.append(target);host.append(history);qf5Open(true,r.id);
  if(!target.childElementCount)target.append(qo4Node('p','Sync your account to view this record.'));
  root.scrollTop=qo5Scroll;return;
 }
 if(section==='active'&&legacyBody){const work=qo5Section('Continue adventure');work.append(legacyBody);host.append(work)}
 if(section==='discover'){
  const work=qo5Section('Begin adventure'),candidate=qo2Snapshot().candidates.find(c=>c.id===r.id&&c.name===r.next?.member);
  if(candidate?.kind==='ordinary'){const button=qo4Button('Meet quest keeper',()=>{if(qo3Owner()!==owner)return;const q=QUESTS.find(a=>a[0]===candidate.name);if(q&&qf2Allowed(q[0])&&mr2QuestVisible(q))showQuestConversation(questSite(q));else toast('Adventure changed.')},'mc6-primary');work.append(button)}
  else if(candidate?.kind==='specialist'){const model=nativeQuestModelsMC9().find(m=>m.name===candidate.name);if(model?.archive&&model.canAccept){const body=qo4Node('div');body.innerHTML=window.irlQuestSyncMC9.archiveControls(model,esc);work.append(body);bindArchiveVA2(body)}}
  if(work.children.length===1)work.append(qo4Node('p','Use the existing quest acceptance route. No progress is recorded from this preview.'));
  host.append(work);
 }
 const members=qo5Section('Adventure objectives & rewards');
 for(const m of r.members)members.append(qo5Member(r,m,section));
 if(r.progress.unit==='quests'&&r.progress.total>r.members.length)members.append(qo4Node('small',(r.progress.total-r.members.length)+' undiscovered or unrecorded chapters'));
 host.append(members);root.scrollTop=qo5Scroll;
}
window.irlQuestAdventureQO5={open:qo5Open,close:qo5Close};
window.addEventListener('irl-profile-change',()=>{if(qo5Detail&&qo5Detail.owner!==qo3Owner()){qo5Forget();if(tab==='Quests')renderMobileQuestsMC6()}});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace("const root=el('panel'),state=qo3State(),section=state.section;","const root=el('panel'),state=qo3State(),section=state.section;\n if(qo5Detail){const detail=qo5Detail.owner===qo3Owner()&&qo5Resolve(qo5Detail.id);if(detail&&detail.section===section){qo5Render(root,detail);qo3Header(root,section);return}qo5Forget();}");
 // The list remains compact and quick controls remain available during the
 // transition to QO6; a dedicated page link is always visible outside summary.
 replace("block.append(details);","const wrapper=qo4Node('div',undefined,'qo5-list-card');wrapper.append(details,qo5Link(r.id));block.append(wrapper);");
 replace("actions.append(clear);box.append(actions);return box;","actions.append(clear,qo5Link(r.id,'Adventure details'));box.append(actions);return box;");
 replace("}else if(candidate)card.append(qo3Button('qo3-view-'+encodeURIComponent(r.id),'View adventure',()=>{if(!qf9Focus(candidate))toast('Adventure changed. Refresh the journal.')}));","}else if(candidate)card.append(qo5Link(r.id,'View adventure'));\n  if(candidate?.kind==='specialist')card.append(qo5Link(r.id,'Adventure details'));");
 replace("function qf5Open(embedded=false){","function qf5Open(embedded=false,selectedId=null){");
 replace("const page=A.archivePage(data.rows,filter);","const page=A.archivePage(selectedId?data.rows.filter(r=>r.id===selectedId):data.rows,filter);");
 replace("card.append(node('b',r.title),node('small',labels[r.status]+' · '+r.category));","card.append(node('b',r.title),node('small',labels[r.status]+' · '+r.category));if(!selectedId)card.append(qo5Link(r.id,'Adventure details'));");
 replace("if(embedded)el('qf5-close').textContent='Back to active';paint();","if(embedded)el('qf5-close').textContent='Back to active';if(selectedId)host.classList.add('qo5-archive-single');paint();");
 // Navigation and owner guards: history stores opaque IDs only, never private content.
 replace("function qo3Navigate(section,record=true){","function qo3Navigate(section,record=true){\n if(qo5Detail){const {qo5Id,...state}=history.state||{};qo5Forget();if(record)history.replaceState(state,'',location.href)}");
 replace("if(tab==='Quests'&&root?.querySelector('#qo3-nav'))","if(tab==='Quests'&&!qo5Detail&&root?.querySelector('#qo3-nav'))");
 replace("if(p)panelScroll[tab]=p.scrollTop;if(tab==='Quests')qo3Remember();","if(p)panelScroll[tab]=p.scrollTop;if(tab==='Quests'){qo3Remember();if(n!=='Quests')qo5Forget();}");
 replace("if(section){const same=history.state?.qo3Owner===qo3Owner()||history.state?.qo3Owner===undefined;qo3Navigate(same?section:'active',false)}","if(section){const same=history.state?.qo3Owner===qo3Owner()||history.state?.qo3Owner===undefined;const detail=window.irlQO5.detailFromHistory(history.state,qo3Owner(),qo2Snapshot());qo3Navigate(same?section:'active',false);if(same&&detail&&detail.section===section){qo5Detail={id:detail.row.id,owner:qo3Owner()};renderMobileQuestsMC6()}}");
 replace("window.irlQuestNavigationQO3={open:qo3OpenAdventure,","window.irlQuestNavigationQO3={open:qo5Open,");
 replace("if(root)root.scrollTop=tab==='Quests'?qo3State().scroll[qo3State().section]||0:prior||0;","if(root)root.scrollTop=tab==='Quests'?qo5Detail?qo5Scroll:qo3State().scroll[qo3State().section]||0:prior||0;");
 replace('</head>',`<style id="qo5-style">
.qo5-page{display:flex;flex-direction:column;gap:12px;min-width:0}.qo5-page #qo5-back{align-self:flex-start;min-height:44px}
.qo5-head,.qo5-section{padding:12px;border:1px solid rgba(187,166,109,.34);border-radius:8px;background:rgba(125,148,117,.08);overflow-wrap:anywhere}
.qo5-head h2,.qo5-section h3{margin:6px 0}.qo5-current{margin-top:10px;padding:10px;border-left:3px solid #c9b47d;background:rgba(185,163,108,.12)}.qo5-current b,.qo5-current small,.qo5-member small,.qo5-member b{display:block}
.qo5-member{border-top:1px solid rgba(187,166,109,.25);padding:10px 0}.qo5-member p{margin:7px 0}.qo5-objectives summary{min-height:44px;display:flex;align-items:center;cursor:pointer}.qo5-objective{display:flex;gap:8px;padding:8px 0;border-top:1px solid rgba(187,166,109,.18)}.qo5-index{min-width:24px;color:#c9b47d}.qo5-reward{color:#d5c28a}.qo5-source{display:inline-block;padding:8px 0;overflow-wrap:anywhere}
.qo5-list-card{margin:7px 0}.qo5-list-card .qo4-card{margin:0}.qo5-list-card>[data-qo5-open]{width:100%;min-height:44px;border-top:0;border-radius:0 0 8px 8px}.qo5-page .qo4-detail{border:0;padding:0}
.qo5-archive-single>label,.qo5-archive-single>input,.qo5-archive-single>select,.qo5-archive-single>#qf5-summary,.qo5-archive-single>.row,.qo5-archive-single>#qf5-close,.qo5-archive-single>h2,.qo5-archive-single>.sub{display:none}
</style></head>`);
 return html;
}
