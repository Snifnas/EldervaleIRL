import assert from 'node:assert/strict';
export function patchFocusedExecutionQO6(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO6 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO6=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {focusTarget,sameObjective,focusOutcome,rewardDelta,fixedRewardLines}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
let qo6Focus=null;
function qo6Forget(){qo6Focus=null}
function qo6Current(id){return window.irlQO6.focusTarget(qo2Snapshot(),id)}
function qo6Live(f){return !!f&&qo6Focus===f&&f.owner===qo3Owner()&&tab==='Quests'&&qo3State().section==='active'}
function qo6Open(id,start=false){
 const target=qo6Current(id);if(!target||!qf2Allowed(target.member))return false;
 if(!qo5Open(id))return false;
 qo6Focus={owner:qo3Owner(),target,busy:false,outcome:null,lines:[]};
 renderMobileQuestsMC6();el('panel').scrollTop=0;
 if(start&&target.family==='ordinary')qo6StartOrdinary(qo6Focus);
 return true;
}
function qo6Back(){
 const id=qo6Focus?.target.id;qo6Forget();
 if(id&&qo5Resolve(id)){qo5Open(id);return}
 qo5Close();
}
function qo6Fresh(f){
 const t=qo6Live(f)&&qo6Current(f.target.id);
 return t&&window.irlQO6.sameObjective(f.target,t)&&qf2Allowed(t.member)?t:null;
}
function qo6Finish(f,result,before,partial=false){
 if(!qo6Live(f))return;
 f.busy=false;f.outcome=window.irlQO6.focusOutcome(result,partial);\n if(partial&&(result==='confirmed'||result==='recorded')){const fresh=qo6Fresh(f);if(fresh)f.target=fresh}
 f.lines=(result==='confirmed'||result==='recorded')&&before?window.irlQO6.rewardDelta(before,snapshotProgress()):[];
 renderMobileQuestsMC6();
}
function qo6OrdinaryRecorded(before,opts){
 const f=qo6Focus;
 if(!qo6Live(f)||f.target.family!=='ordinary'||opts?.quest!==f.target.member||opts?.step!==f.target.index)return;
 // Ordinary actions use the existing character save path, not the specialist
 // CAS result. Do not label this an acknowledged cloud transaction.
 qo6Finish(f,'recorded',before,!!opts.partial);
}
function qo6StartOrdinary(f){
 const t=qo6Fresh(f);if(!t||f.busy||t.family!=='ordinary')return;
 const q=QUESTS.find(a=>a[0]===t.member);
 if(!q||!mobileQuestEligible(q)||!mr2QuestVisible(q))return;
 if(!questKnown(q)){showQuestConversation(questSite(q));return}
 if(!qf4CanWork(q,t.index))return;
 const step=q[3][t.index];if(!step)return;
 action(step[1],step[0],{quest:t.member,step:t.index,min:step[2]});
 const dialog=el('modal');if(dialog.open&&dialog.querySelector('#actform')){
  const heading=dialog.querySelector('h2');if(heading)heading.textContent='Record objective';
  const context=qo4Node('p',t.title+' · '+t.member,'qo6-modal-context');heading?.after(context);
 }
}
async function qo6Submit(f,minutes,partial=false){
 const t=qo6Fresh(f);if(!t||f.busy||!qf3Ready()||f.outcome?.kind==='pending')return;
 let submit=null;
 if(t.family==='specialist'){
  const d=window.irlQuestSyncMC9.definitions.find(q=>q.name===t.member),m=nativeQuestModelsMC9().find(x=>x.name===t.member);
  if(!d||!m?.known||m.done||m.locked||!Number.isInteger(minutes)||minutes<1||minutes>720)return;
  if(d.reading&&!partial&&qf4Eligible(qf4Definition(t.member))&&window.irlQF4.canWork(S,t.member,d.steps.length,t.index))submit=()=>nativeReadingCompleteMC9(t.member,t.index,minutes);
  if(d.archive&&t.index===0&&m.canLog)submit=()=>archiveActionVA2('session',t.member,minutes,!partial);
 }else if(t.family==='media'||t.family==='game'){
  const d=qf6Spec(t.member),v=qf6Progress(S,d);
  if(!d||d.ids[t.index]!==t.stageId||!window.irlQF6.routeCanWork(v,t.index)||partial)return;
  submit=t.family==='media'?()=>mobileMediaCommand('complete',d.ids[t.index]):()=>mobileGameCommandVG9({route:window.irlGamesVG9.ID,kind:'complete',step:d.ids[t.index]});
 }
 if(!submit){toast('Objective changed or unavailable. Review the adventure.');return}
 if(!partial&&!confirm('Confirm that you actually completed this objective?'))return;
 const before=snapshotProgress();f.busy=true;f.outcome=null;f.lines=[];renderMobileQuestsMC6();
 let result;try{result=await submit()}catch{result='unavailable'}
 qo6Finish(f,result,before,partial);
}
function qo6Resources(host,t){
 const section=qo5Section('Resources & task notes');
 if(t.family==='specialist'){
  const d=window.irlQuestSyncMC9.definitions.find(x=>x.name===t.member);
  if(d?.archive?.source){try{const url=new URL(d.archive.source);if(url.protocol==='https:'){const a=qo4Node('a',d.archive.sourceLabel||'Open investigation source','qo5-source');a.href=url.href;a.target='_blank';a.rel='noopener noreferrer';section.append(a)}}catch{}}
  if(d?.reading?.book)section.append(qo4Node('p',d.reading.book+' · Use the assigned pages listed in the objective.'));
 }
 if(t.family==='media'){const e=mobileMediaRoute[t.index];if(e?.id===t.stageId)section.append(qo4Node('p','The Mentalist · '+e.id.toUpperCase()+' · '+e.title))}
 if(t.family==='game'){const v=window.irlGamesVG9?.view(S),e=v?.current;if(e?.id===t.stageId){if(e.intro)section.append(qo4Node('p',e.intro));for(const m of e.markers||[])section.append(qo4Node('small',(m.recorded?'Recorded · ':'Story marker · ')+m.title))}}
 if(section.children.length>1)host.append(section);
}
function qo6Render(root,f){
 const t=f.target,M=window.irlQO6,fresh=qo6Fresh(f),latest=qo6Current(t.id);
 root.replaceChildren();
 const host=qo4Node('article',undefined,'qo5-page qo6-page');host.id='qo6-focus';host.dataset.qo6Id=t.id;host.dataset.qo6Member=t.member;host.dataset.qo6Index=String(t.index);root.append(host);
 const back=qo4Button('‹ Adventure details',qo6Back);back.id='qo6-back';back.disabled=f.busy;host.append(back);
 const head=qo5Section(t.title);head.classList.add('qo6-task');head.append(qo4Node('small',t.revisit?'REVISIT OBJECTIVE':'CURRENT OBJECTIVE'),qo4Node('h2',t.member),qo4Node('p',t.label),qo4Node('small',[t.skill,t.minutes===null?null:Math.ceil(t.minutes)+' min remaining estimate'].filter(Boolean).join(' · ')));host.append(head);
 if(f.outcome){
  const result=qo5Section(f.outcome.kind==='completed'?'Objective recorded':f.outcome.kind==='partial'?'Session recorded':'Save status');result.id='qo6-result';result.dataset.qo6Outcome=f.outcome.kind;result.setAttribute('role','status');result.append(qo4Node('p',f.outcome.message));
  for(const line of f.lines)result.append(qo4Node('b',line,'qo6-earned'));
  if(f.outcome.kind==='completed'){
   if(latest&&!M.sameObjective(t,latest)){result.append(qo4Node('small','UP NEXT'),qo4Node('b',latest.member),qo4Node('p',latest.label));const next=qo4Button('Next objective',()=>qo6Open(t.id),'mc6-primary');next.id='qo6-next';result.append(next)}
   else {const done=qo5Resolve(t.id);result.append(qo4Node('p',done?.section==='archive'?'Adventure complete. Your record is in the Archive.':'No new objective is currently available.'));result.append(qo4Button(done?.section==='archive'?'View adventure record':'Adventure details',qo6Back))}
   host.append(result);return;
  }
  if(['pending','conflict','duplicate','unavailable'].includes(f.outcome.kind)){result.append(qo4Button('Review current adventure',qo6Back));host.append(result);return}
  host.append(result);
 }
 if(f.busy){const wait=qo4Node('p','Saving objective…','mc6-hint');wait.setAttribute('role','status');host.append(wait);return}
 if(!fresh){host.append(qo4Node('p','The current objective has changed. Review the adventure before recording anything.','mc6-hint'));host.append(qo4Button('Review adventure',qo6Back));return}
 qo6Resources(host,fresh);
 const rewards=qo5Section('Reward preview');
 if(t.family==='ordinary')rewards.append(qo4Node('p','The existing action form calculates XP and gold from actual credited minutes, effort and equipped bonuses. No reward is granted for opening this screen.'));
 else{
  const fixed=t.family==='media'?{xp:32,gp:10}:fresh.reward;
  for(const line of M.fixedRewardLines(fixed,t.skill))rewards.append(qo4Node('b',line,'qo5-reward'));
  if(rewards.children.length===1)rewards.append(qo4Node('p','Rewards are calculated by the existing completion handler.'));
  else rewards.append(qo4Node('small','Authored base reward. Actual grants and any completion bonuses appear after saving.'));
 }
 host.append(rewards);
 const controls=qo5Section('Record progress');
 if(t.family==='ordinary'){
  const q=QUESTS.find(a=>a[0]===t.member),b=qo4Button(q&&questKnown(q)?'Log session or complete':'Meet quest keeper',()=>qo6StartOrdinary(f),'mc6-primary');b.id='qo6-log';controls.append(b);
  if(QUESTS.find(a=>a[0]===t.member)&&qf4Eligible(qf4Definition(t.member)))controls.append(qo4Button('Choose or revisit objective',()=>qf4Manage(t.member)));
 }else if(t.family==='specialist'){
  const d=window.irlQuestSyncMC9.definitions.find(x=>x.name===t.member);
  if(d?.reading||d?.archive){
   const form=qo4Node('form');form.id='qo6-form';const label=qo4Node('label','Actual minutes worked');label.htmlFor='qo6-minutes';const input=qo4Node('input');input.id='qo6-minutes';input.type='number';input.inputMode='numeric';input.min='1';input.max='720';input.step='1';input.required=true;input.placeholder=String(Math.max(1,Math.ceil(fresh.minutes||1)));form.append(label,input);
   const button=qo4Button(d.reading?'Finish chapter':'Complete investigation',()=>{},'mc6-primary');button.type='submit';button.onclick=null;button.value='finish';button.disabled=!qf3Ready();form.append(button);
   if(d.archive){const partial=qo4Button('Save partial session',()=>{});partial.type='submit';partial.onclick=null;partial.value='partial';partial.disabled=!qf3Ready()||!window.irlQuestSyncMC9.prepareArchive(S,t.member,1,false,new Date().toISOString());form.append(partial,qo4Node('small','Partial investigation sessions earn no XP.'))}
   form.onsubmit=e=>{e.preventDefault();void qo6Submit(f,Number(input.value),e.submitter?.value==='partial')};controls.append(form);
   if(d.reading&&qf4Eligible(qf4Definition(t.member)))controls.append(qo4Button('Choose or revisit chapter',()=>qf4Manage(t.member)));
  }else controls.append(qo4Node('p','This objective uses its original adventure controls.'),qo4Button('Open adventure controls',qo6Back));
 }else{
  const b=qo4Button(t.family==='media'?'Confirm episode watched':'Confirm stage completed',()=>void qo6Submit(f,null),'mc6-primary');b.id='qo6-confirm';b.disabled=!qf3Ready();controls.append(b,qo4Button('Choose or revisit stage',()=>qf6Open(t.member)));
 }
 if(!qf3Ready()&&t.family!=='ordinary')controls.append(qo4Node('small','Sync your character before recording progress.'));
 const r=qo4Fresh(t.id);if(r?.tracked||r?.followup){const untrack=qo4Button('Untrack',()=>{qo6Forget();qo5Close();qo4Untrack(t.id);renderMobileQuestsMC6()});untrack.dataset.mc6Clear='';controls.append(untrack)}
 host.append(controls);
}
window.irlQuestFocusQO6={open:qo6Open};
window.addEventListener('irl-profile-change',()=>{if(qo6Focus&&qo6Focus.owner!==qo3Owner())qo6Forget()});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace("const root=el('panel'),state=qo3State(),section=state.section;\n if(qo5Detail)","const root=el('panel'),state=qo3State(),section=state.section;\n if(qo6Focus){if(qo6Live(qo6Focus)){qo6Render(root,qo6Focus);return}qo6Forget()}\n if(qo5Detail)");
 replace("function qo5Forget(){qo5Detail=null;qo5Scroll=0}","function qo5Forget(){qo6Forget();qo5Detail=null;qo5Scroll=0}");
 replace("function qo5Open(id){","function qo5Open(id){\n qo6Forget();");
 replace("function qo4Continue(id){","function qo4Continue(id){\n if(qo6Open(id,true))return;");
 replace("if(section==='active'&&legacyBody){const work=qo5Section('Continue adventure');work.append(legacyBody);host.append(work)}","if(section==='active'){const work=qo5Section('Continue adventure');if(r.next){const b=qo4Button('Focus on next objective',()=>qo6Open(r.id),'mc6-primary');b.id='qo6-open';work.append(b)}if(legacyBody){const tools=qo4Node('details',undefined,'qo6-legacy');tools.append(qo4Node('summary','Other objectives & specialist tools'),legacyBody);work.append(tools)}host.append(work)}");
 replace("const manageLine=qo4Button('Manage',()=>qf3Manage(r.id));","if(r.next){const focus=qo4Button('Focus objective',()=>qo6Open(r.id),'mc6-primary');focus.dataset.qo6Open=r.id;actions.append(focus)}\n   const manageLine=qo4Button('Manage',()=>qf3Manage(r.id));");
 // Existing handlers return their authoritative result after normal feedback.
 replace("Reading save unavailable. Reconnect and try again.');\n}","Reading save unavailable. Reconnect and try again.');\n return result;\n}");
 replace("Archive save unavailable. Reconnect and try again.');\n}","Archive save unavailable. Reconnect and try again.');\n return result;\n}");
 replace("Archive unavailable. Reconnect and try again.');\n}","Archive unavailable. Reconnect and try again.');\n return result;\n}");
 replace("Gaming save unavailable. Reconnect and try again.');\n}","Gaming save unavailable. Reconnect and try again.');\n return result;\n}");
 replace("function progressSummary(before,r,k,opts){","function progressSummary(before,r,k,opts){if(mobileSkillsOnly)qo6OrdinaryRecorded(before,opts);");
 replace('</head>',`<style id="qo6-style">
.qo6-page{padding-bottom:18px}.qo6-task p{font-size:1.04rem;line-height:1.6;white-space:pre-line}.qo6-task h2{margin:8px 0}.qo6-task h3{font-size:.92rem;color:#c9b47d}.qo6-page .qo5-section button,.qo6-page form button{min-height:44px;width:100%;margin:5px 0}.qo6-page form{display:flex;flex-direction:column;gap:7px}.qo6-page input{min-height:44px}.qo6-page small,.qo6-page .qo5-reward,.qo6-earned{display:block}.qo6-earned{color:#d5c28a;margin:5px 0}.qo6-legacy summary{min-height:44px;display:flex;align-items:center;cursor:pointer}.qo6-modal-context{color:#c9b47d}.qo6-page #qo6-back{min-height:44px;align-self:flex-start}#qo6-result[data-qo6-outcome="completed"]{border-color:#b9a36c}
</style></head>`);
 return html;
}
