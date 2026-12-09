import assert from 'node:assert/strict';
export function patchContextManagementQO8(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO8 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO8=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {BULK_LIMIT,managementRow,batchPlan,executeBatch}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
function qo8Row(id){return window.irlQO8.managementRow(qo2Snapshot(),id)}
function qo8Trackable(r){
 const name=r?.next?.member;if(!name||!qf2Allowed(name))return false;
 if(r.family==='ordinary')return questTrackable(name);
 if(r.family==='specialist')return !!nativeQuestModelsMC9().find(x=>x.name===name&&x.known&&x.canTrack&&!x.locked&&!x.done);
 return !!qf6Spec(name);
}
function qo8Track(id){
 const r=qo8Row(id);if(!r||r.status!=='active'||!qf3Ready())return;
 if(r.tracked||r.followup){qo4Untrack(id);renderMobileQuestsMC6();return}
 if(!qo8Trackable(r))return;
 const name=r.next.member;
 if(r.family==='ordinary'){if(setQuestTracking(name))renderMobileQuestsMC6()}
 else if(r.family==='specialist')void nativeQuestTrackMC9(name,'on');
 else if(r.family==='media')void mobileMediaCommand('track','on');
 else if(r.family==='game')void mobileGameCommandVG9({route:window.irlGamesVG9.ID,kind:'track',enabled:true});
}
function qo8Confirm(id,action){
 const owner=qo3Owner(),U=window.irlQF3,v=qf3Views()?.find(r=>r.id===id),visible=qo8Row(id);
 if(!owner||!visible||visible.archive?.consistent===false||!qf3Ready()||!U.qf3Actions(v).includes(action))return;
 const expected=v.revision;
 showDialog('<section id="qo8-confirm" class="mc4-dialog" aria-label="Confirm adventure change"></section>');
 const host=el('qo8-confirm');let busy=false;
 const live=()=>host.isConnected&&el('modal').open&&owner===qo3Owner();
 host.append(qo4Node('h2',U.QF3_LABELS[action]),qo4Node('h3',visible.title),qo4Node('p',U.QF3_CONFIRM[action]));
 const reason=qo4Node('textarea');reason.maxLength=window.irlQF8.NOTE_LIMIT;reason.rows=3;
 if(['pause','abandon','decline'].includes(action)){const label=qo4Node('label','Optional reason (saved on this device only)');label.append(reason);host.append(label)}
 const controls=qo4Node('div',undefined,'row'),cancel=qo4Button('Cancel',()=>{if(!busy)closeDialog()}),ok=qo4Button('Confirm',async()=>{
  if(!live()||busy||!qf3Ready())return;
  const fresh=qf3Views()?.find(r=>r.id===id);
  if(!fresh||fresh.revision!==expected||qo8Row(id)?.archive?.consistent===false||!U.qf3Actions(fresh).includes(action)){closeDialog();toast('Adventure changed. Review the current status.');return}
  const cmd=U.qf3Command(fresh,action,new Date().toISOString());if(!cmd)return;
  busy=true;ok.disabled=cancel.disabled=reason.disabled=true;const note=reason.value.trim();let result;
  try{result=await window.irlQuestLifecycleQF2.commit(cmd)}catch{result={status:'unavailable'}}
  if(owner!==qo3Owner())return;
  busy=false;
  if(result.status==='confirmed'){const saved=!note||qf8SaveLocal(owner,'lifecycle:'+result.revision,note);if(live()){closeDialog();qo3Navigate(action==='resume'?'active':action==='restore'?'discover':'archive')}toast(saved?'Adventure updated. Saved progress preserved.':'Adventure updated. Private reason could not be saved on this device.')}
  else if(live()){host.replaceChildren(qo4Node('h2','Change not confirmed'),qo4Node('p',result.status==='pending'?'Save pending. Sync before making another change.':result.status==='conflict'?'Another device saved first. Review current status.':'Adventure changed or unavailable.'),qo4Button('Close',closeDialog))}
 },'mc6-primary');ok.dataset.qo8Confirm=action;controls.append(cancel,ok);host.append(controls);
}
function qo8Menu(id,projection=null){
 const p=projection||qo2Snapshot(),r=window.irlQO8.managementRow(p,id),menu=qo4Node('details',undefined,'qo8-menu');menu.dataset.qo8Menu=id;
 const summary=qo4Node('summary','•••');summary.setAttribute('aria-label','Adventure options');menu.append(summary);
 if(!r)return menu;
 const owner=qo3Owner(),body=qo4Node('div',undefined,'qo8-menu-body'),safe=fn=>()=>{if(owner!==qo3Owner()||!qo8Row(id))return;menu.open=false;fn()};
 if(r.status==='active'){
  const prefs=qo4State(),M=window.irlQO4;
  if(r.tracked||r.followup||qo8Trackable(r)){const track=qo4Button(r.tracked||r.followup?'Untrack':'Track adventure',safe(()=>qo8Track(id)));track.disabled=!qf3Ready();body.append(track)}
  const pin=qo4Button(prefs.pins.includes(id)?'Unpin':'Pin',safe(()=>{qo4Prefs=M.toggleJournalPin(qo4State(),id);qo4Persist();qo4Repaint()}));pin.dataset.qo4Pin=id;body.append(pin);
  const ordered=M.orderActiveAdventures(p.active,prefs),index=ordered.findIndex(x=>x.id===id);
  for(const [direction,label] of [[-1,'Move up'],[1,'Move down']]){const move=qo4Button(label,safe(()=>{qo4Prefs=M.moveJournalAdventure(qo2Snapshot().active,qo4State(),id,direction);qo4Persist();qo4Repaint()}));move.disabled=!ordered[index+direction]||prefs.pins.includes(id)!==prefs.pins.includes(ordered[index+direction]?.id);body.append(move)}
 }
 for(const action of r.archive?.consistent===false?[]:r.actions||[]){const b=qo4Button(window.irlQF3.QF3_LABELS[action],safe(()=>qo8Confirm(id,action)));b.dataset.qo8Action=action;b.disabled=!qf3Ready();body.append(b)}
 if(['on-hold','abandoned','declined'].includes(r.status))body.append(qo4Button('Find alternatives',safe(()=>qf9Open(id))));
 if(!body.childElementCount)return qo4Node('span');
 menu.append(body);menu.ontoggle=()=>{if(menu.open)for(const other of el('panel').querySelectorAll('.qo8-menu[open]'))if(other!==menu)other.open=false};return menu;
}
function qo8Bulk(){
 const owner=qo3Owner(),p=qo2Snapshot(),M=window.irlQO8;
 if(!owner||!qf3Ready()||!p.ok)return;
 const rows=p.active.filter(r=>r.actions?.some(a=>['pause','abandon'].includes(a))),chosen=new Set();let action='pause',busy=false;
 showDialog('<section id="qo8-bulk" class="mc4-dialog" aria-label="Select adventures"></section>');
 const host=el('qo8-bulk'),live=()=>host.isConnected&&el('modal').open&&owner===qo3Owner();
 function paint(){
  if(!live()||busy)return;
  host.replaceChildren(qo4Node('h2','Select adventures'),qo4Node('p','Choose up to '+M.BULK_LIMIT+' active adventures. Earned rewards and saved objectives are kept.'));
  const select=qo4Node('select');select.id='qo8-bulk-action';for(const a of ['pause','abandon']){const o=qo4Node('option',window.irlQF3.QF3_LABELS[a]);o.value=a;select.append(o)}select.value=action;select.onchange=()=>{action=select.value};host.append(select);
  const list=qo4Node('div',undefined,'qo8-bulk-list');
  const count=qo4Node('small',chosen.size+' selected');count.id='qo8-bulk-count';
  const review=qo4Button('Review changes',()=>reviewBatch(),'mc6-primary');review.id='qo8-bulk-review';review.disabled=!chosen.size;
  for(const r of rows){const label=qo4Node('label',undefined,'qo8-check'),box=qo4Node('input');box.type='checkbox';box.value=r.id;box.checked=chosen.has(r.id);box.onchange=()=>{if(box.checked&&chosen.size>=M.BULK_LIMIT){box.checked=false;return}if(box.checked)chosen.add(r.id);else chosen.delete(r.id);count.textContent=chosen.size+' selected';review.disabled=!chosen.size};label.append(box,qo4Node('span',r.title));list.append(label)}
  host.append(list,count,review,qo4Button('Cancel',closeDialog));
 }
 function reviewBatch(){
  if(!live()||busy||!qf3Ready())return;
  const plan=M.batchPlan(rows,[...chosen],action,rows[0]?.revision);
  if(!plan){toast('Selection unavailable. Reopen management.');return}
  host.replaceChildren(qo4Node('h2',window.irlQF3.QF3_LABELS[action]+' '+plan.items.length+' adventures?'),qo4Node('p',window.irlQF3.QF3_CONFIRM[action]),qo4Node('p','Changes save one at a time. If a save fails, remaining adventures are left unchanged.'));
  for(const item of plan.items)host.append(qo4Node('p',item.title));
  const ok=qo4Button('Confirm selected changes',async()=>{
   if(!live()||busy||!qf3Ready())return;busy=true;host.replaceChildren(qo4Node('h2','Saving selected changes…'),qo4Node('p','Please do not submit again.'));
   const result=await M.executeBatch(plan,{owner,currentOwner:qo3Owner,now:()=>new Date().toISOString(),commit:cmd=>live()&&qf3Ready()?window.irlQuestLifecycleQF2.commit(cmd):Promise.resolve({status:'unavailable'})});
   if(!live())return;busy=false;
   host.replaceChildren(qo4Node('h2','Management result'),qo4Node('p',result.confirmed.length+' of '+plan.items.length+' changes confirmed.'),qo4Node('p',result.status==='confirmed'?'All selected changes saved.':'Stopped after '+result.status+'. Review the cloud save before continuing.'));
   for(const item of result.remaining)host.append(qo4Node('small','Not confirmed: '+item.title));
   host.append(qo4Button('Return to journal',()=>{closeDialog();qo3Navigate('active')}));
  },'mc6-primary');ok.id='qo8-bulk-confirm';host.append(ok,qo4Button('Back',paint));
 }
 paint();
}
window.addEventListener('irl-profile-change',()=>{if(el('qo8-confirm')||el('qo8-bulk'))closeDialog()});
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 replace("const manage=manager||qo4Button('Manage',()=>qf3Manage());manage.id='qf3-open';manage.textContent='Manage';head.append(manage);host.append(head);","const manage=qo4Button('Journal options',()=>qo8Bulk());manage.id='qf3-open';manage.disabled=!qf3Ready();head.append(manage);host.append(head);");
 const start=html.indexOf("   const pin=qo4Button(prefs.pins.includes(r.id)?'Unpin':'Pin'");
 const end=html.indexOf("body.append(actions);",start);
 assert(start>=0&&end>start,'QO8 active controls anchor missing');
 html=html.slice(0,start)+"   if(r.next){const focus=qo4Button('Focus objective',()=>qo6Open(r.id),'mc6-primary');focus.dataset.qo6Open=r.id;actions.append(focus)}\n   "+html.slice(end);
 replace("wrapper.append(details,qo5Link(r.id));","const bar=qo4Node('div',undefined,'qo8-card-bar');bar.append(qo5Link(r.id),qo8Menu(r.id,p));wrapper.append(details,bar);");
 replace("host.append(head);\n if(section==='archive')","head.append(qo8Menu(r.id));host.append(head);\n if(section==='archive')");
 replace("results.append(card)}\n  if(!page.count)","card.append(qo8Menu(r.id,p));results.append(card)}\n  if(!page.count)");
 // Keep original archive record actions accessible for compatibility, but put
 // management in the same contextual disclosure rather than standalone buttons.
 replace("};card.append(b);const alt=node('button','Find alternatives','btn');alt.type='button';alt.onclick=()=>{if(live()&&!busy)qf9Open(r.id)};card.append(alt);","};const menu=qo8Menu(r.id);if(!selectedId)card.append(menu);");
 replace('</head>',`<style id="qo8-style">
.qo8-card-bar{display:flex;align-items:flex-start;gap:6px;padding:4px 0}.qo8-card-bar>[data-qo5-open]{flex:1;min-height:44px}.qo8-menu{display:block;min-width:44px}.qo8-menu>summary{cursor:pointer;min-height:44px;min-width:44px;display:flex;align-items:center;justify-content:center;list-style:none;border:1px solid rgba(187,166,109,.34);border-radius:7px;padding:7px 10px}.qo8-menu>summary::-webkit-details-marker{display:none}.qo8-menu-body{display:flex;flex-direction:column;gap:5px;padding:5px;background:rgba(125,148,117,.08);border-radius:7px}.qo8-menu-body button{min-height:44px;white-space:normal}.qo8-bulk-list{max-height:45vh;overflow:auto}.qo8-check{display:flex;align-items:center;gap:8px;min-height:44px;padding:7px 0}.qo8-check input{width:20px;height:20px;flex-shrink:0}#qo8-bulk select{width:100%;min-height:44px}#qo8-bulk .btn{min-height:44px}
</style></head>`);
 return html;
}
