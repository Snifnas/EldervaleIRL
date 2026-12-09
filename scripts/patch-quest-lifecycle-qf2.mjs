// QF2 companion-only publication patches. Keep archived index/native source unchanged.
import assert from 'node:assert/strict';
export function patchQuestLifecycle(html,core,tx){
 const replace=(a,b)=>{assert(html.includes(a),'QF2 anchor missing: '+a.slice(0,100));html=html.replace(a,b)};
 const boot=';window.irlQF2=(()=>{'+core.replace(/^export /gm,'')+'\n'+tx.replace(/^import .*;\n/gm,'').replace(/^export /gm,'')+'\nreturn {questId,projectQuestlines,lifecycleView,migrateLifecycle,memberLifecycleId,permitsQuest,commitQuestLifecycle}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=`
function qf2Id(name){
 const M=window.irlQF2;
 if(name===mobileMediaName)return M.questId('media','route',mobileMediaID);
 if(name===window.irlGamesVG9?.NAME)return M.questId('game','route',window.irlGamesVG9.ID);
 const q=QUESTS.find(a=>a[0]===name);
 if(q)return M.memberLifecycleId('ordinary',name,questSite(q)?.line);
 const d=window.irlQuestSyncMC9?.definitions.find(a=>a.name===name);
 return d?M.memberLifecycleId('specialist',name,d.line):null;
}
function qf2Allowed(name){if(!Object.hasOwn(S,'questLifecycleV1'))return true;try{return window.irlQF2.permitsQuest(S,qf2Id(name))}catch{return false}}
function qf2Catalog(){
 const M=window.irlQF2,G=window.irlGamesVG9;
 const sites=QUEST_SITES.filter(s=>!s.personal||personalUser());
 return M.projectQuestlines({snapshot:S,quests:QUESTS,sites,
 specialistModels:window.irlQuestSyncMC9.models(S,new Set(QUESTS.map(q=>q[0]))),
 ordinaryEligible:(q,s)=>siteVisible(s)&&regionUnlocked(s.gate)&&!questIsLocked(q),
 routes:[{family:'media',key:mobileMediaID,title:mobileMediaName,view:mobileMediaView(S),eligible:false},...(G?[{family:'game',key:G.ID,title:G.NAME,view:G.view(S),eligible:false}]:[])]});
}
window.irlQuestLifecycleQF2={
 views:()=>{const M=window.irlQF2;return qf2Catalog().map(d=>({...d,...M.lifecycleView(S,d)}))},
 commit:async command=>{
  const owner=window.irlAccountId?.();if(!owner||!window.irlProgressReady?.())return {status:'unavailable'};
  try{const r=await window.irlQF2.commitQuestLifecycle({owner,currentOwner:()=>window.irlAccountId?.(),claim:window.irlClaimHabitMC1,read:()=>S,catalog:qf2Catalog,write:next=>{S=next},command});if(window.irlAccountId?.()===owner){render();window.irlRefreshObjectives?.()}return r}catch{return {status:'unavailable'}}
 }
};
`;
 replace('function nativeQuestModelsMC9(){',bridge+'\nfunction nativeQuestModelsMC9(){');
 // Ordinary gating leaves the actual prerequisite/completion functions untouched.
 replace('function activeSite(s){if(!siteVisible(s))','function activeSite(s){if(!qf2Allowed(s?.q)||!siteVisible(s))');
 replace('return !!(q&&s&&siteVisible(s)&&regionUnlocked(s.gate)&&(!known||questKnown(q))','return !!(q&&s&&qf2Allowed(name)&&siteVisible(s)&&regionUnlocked(s.gate)&&(!known||questKnown(q))');
 replace('return !!(site&&step&&(!site.personal||personalUser())&&!complete(q)','return !!(site&&step&&qf2Allowed(q[0])&&(!site.personal||personalUser())&&!complete(q)');
 replace('function questFinish(q){if(!complete(q)','function questFinish(q){if(!qf2Allowed(q[0])||!complete(q)');
 replace('if(!q||!Number.isInteger(j)||!step||!questKnown(q)','if(!q||!qf2Allowed(q[0])||!Number.isInteger(j)||!step||!questKnown(q)');
 replace('if(q&&(!questKnown(q)||questIsLocked(q)||complete(q)||(S.quests[q[0]]||0)!==opts.step))','if(q&&(!qf2Allowed(q[0])||!questKnown(q)||questIsLocked(q)||complete(q)||(S.quests[q[0]]||0)!==opts.step))');
 // Ordinary quest claims now run through the same fresh-read, owner and CAS path as specialist claims.
 replace('el(\'actform\').onsubmit=e=>{','el(\'actform\').onsubmit=async e=>{');
 replace("let remaining=q?Math.max(0,Math.ceil(opts.min*1.5)-questStepMinutes(q,opts.step)):cap;", "let before,r;const expectedMinutes=q?questStepMinutes(q,opts.step):0;const applyQF2=()=>{if(q&&(!qf2Allowed(q[0])||!questKnown(q)||questIsLocked(q)||complete(q)||(S.quests[q[0]]||0)!==opts.step||questStepMinutes(q,opts.step)!==expectedMinutes))return false;let remaining=q?Math.max(0,Math.ceil(opts.min*1.5)-questStepMinutes(q,opts.step)):cap;");
 replace("if(q&&!finish&&remaining<=0){toast('XP cap reached. Complete the objective before advancing.');return}el('claim-action').disabled=true;let before=snapshotProgress();rewardBatch=true;let r=reward(","if(q&&!finish&&remaining<=0){toast('XP cap reached. Complete the objective before advancing.');return false}before=snapshotProgress();rewardBatch=true;try{r=reward(");
 replace("checkUnlocks();closeDialog();save();render();rewardBatch=false;progressSummary(before,r,k,{...opts,partial:q&&!finish});window.irlRefreshObjectives?.()}}","checkUnlocks();return true}finally{rewardBatch=false}};el('claim-action').disabled=true;if(q&&profile){let status=await window.irlClaimHabitMC1?.(()=>window.irlAccountId?.()===profile&&applyQF2());if(window.irlAccountId?.()!==profile)return;closeDialog();render();if(status==='confirmed'&&r)progressSummary(before,r,k,{...opts,partial:!finish});else toast(status==='pending'?'Quest save pending.':status==='conflict'?'Another device saved first. Review the cloud save.':'Quest changed or is unavailable. Reopen the current objective.');window.irlRefreshObjectives?.();return}if(!applyQF2()){el('claim-action').disabled=false;return}closeDialog();save();render();progressSummary(before,r,k,{...opts,partial:q&&!finish});window.irlRefreshObjectives?.()}}");
 // Specialist actions are checked INSIDE their existing fresh transaction callbacks.
 replace("if(!q?.canTrack||!['on','off'].includes(mode))","if(!q?.canTrack||!['on','off'].includes(mode)||mode==='on'&&!qf2Allowed(name))");
 replace("const command=M.prepareReading(S,name,step,minutes,new Date().toISOString());","if(!qf2Allowed(name)){toast('Questline is inactive.');return}const command=M.prepareReading(S,name,step,minutes,new Date().toISOString());");
 replace("if(window.irlAccountId?.()!==owner)return false;\n  before=snapshotProgress();rewardBatch=true;\n  try{reward=M.applyReading","if(window.irlAccountId?.()!==owner||!qf2Allowed(name))return false;\n  before=snapshotProgress();rewardBatch=true;\n  try{reward=M.applyReading");
 replace("if(action==='accept')return M.acceptArchive(S,name,stamp);","if(!qf2Allowed(name))return false;if(action==='accept')return M.acceptArchive(S,name,stamp);");
 replace("const v=mobileMediaView(S);if(v.status!=='accepted'||!v.current)return false;","const v=mobileMediaView(S);if(v.status!=='accepted'||!v.current||!(kind==='track'&&id==='off')&&!qf2Allowed(mobileMediaName))return false;");
 replace("try{reward=M.apply(S,cmd,new Date().toISOString(),","try{if((cmd.kind==='complete'||cmd.kind==='checkpoint'||cmd.kind==='track'&&cmd.enabled)&&!qf2Allowed(M.NAME))return false;reward=M.apply(S,cmd,new Date().toISOString(),");
 return html;
}
