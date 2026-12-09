// QO6 is a UI session over the existing objective/route reducers, never a ledger.
export function focusTarget(projection,id){
 if(!projection?.ok)return null;
 const row=projection.active?.find(r=>r.id===id),n=row?.next;
 if(!row||row.status!=='active'||!n||typeof n.member!=='string'||!Number.isSafeInteger(n.index)||n.index<0)return null;
 return {id:row.id,title:row.title,family:row.family,member:n.member,index:n.index,stageId:n.id,label:n.label,skill:n.skill,minutes:n.minutes,revisit:!!n.revisit,reward:n.reward??null};
}
export function sameObjective(a,b){return !!a&&!!b&&a.id===b.id&&a.family===b.family&&a.member===b.member&&a.index===b.index&&a.stageId===b.stageId}
export function focusOutcome(result,partial=false){
 if(result==='confirmed'||result==='recorded')return {kind:partial?'partial':'completed',confirmed:result==='confirmed',message:partial?'Session recorded. The objective remains open.':result==='confirmed'?'Objective completion saved.':'Objective recorded on this character.'};
 if(result==='pending')return {kind:'pending',confirmed:false,message:'Save pending. Do not submit the same objective again. Sync before continuing.'};
 if(result==='conflict')return {kind:'conflict',confirmed:false,message:'Another device changed the save. Review the current objective before continuing.'};
 if(result==='duplicate')return {kind:'duplicate',confirmed:false,message:'The objective changed or was already recorded. No new reward is confirmed.'};
 return {kind:'unavailable',confirmed:false,message:'Unable to verify the save. Reconnect and review the objective.'};
}
export function rewardDelta(before,after){
 if(!before||!after)return [];
 const lines=[],positive=n=>Number.isFinite(n)&&n>0;
 for(const [skill,value] of Object.entries(after.xp||{})){const d=value-(before.xp?.[skill]||0);if(positive(d))lines.push('+'+d+' '+skill+' XP')}
 for(const [key,label] of [['coins','gp'],['qp','QP']]){const d=after[key]-before[key];if(positive(d))lines.push('+'+d+' '+label)}
 if(Array.isArray(after.collection)&&Array.isArray(before.collection))for(const item of after.collection.filter(n=>!before.collection.includes(n)))if(typeof item==='string')lines.push('Unlocked: '+item);
 return lines;
}
export function fixedRewardLines(reward,skill){
 if(!reward)return [];
 const out=[],positive=n=>Number.isFinite(n)&&n>0;
 if(positive(reward.xp))out.push(reward.xp+' '+(skill?skill+' ':'')+'XP');
 else if(reward.xp&&typeof reward.xp==='object')for(const [k,v] of Object.entries(reward.xp))if(positive(v))out.push(v+' '+k+' XP');
 if(positive(reward.gp))out.push(reward.gp+' gp');
 if(positive(reward.qp))out.push(reward.qp+' QP');
 if(typeof reward.item==='string'&&reward.item)out.push(reward.item);
 return out;
}
