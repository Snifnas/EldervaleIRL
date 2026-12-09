// QO5: select only an already-visible adventure; never query hidden catalogue IDs.
const statusLabels={completed:'Completed',skipped:'Skipped · revisit',available:'Available',locked:'Upcoming',archived:'Imported · no new reward'};
export function adventureDetail(projection,id){
 if(!projection?.ok||typeof id!=='string')return null;
 for(const section of ['active','discover','archive']){
  const row=projection[section]?.find(r=>r.id===id);if(!row)continue;
  return {section,row,canWork:section==='active',canAccept:section==='discover',historical:section==='archive'};
 }
 return null;
}
export function objectiveRows(statuses,steps,{historical=false,hideUpcoming=false}={}){
 if(!Array.isArray(statuses)||!Array.isArray(steps)||statuses.length!==steps.length)return [];
 return statuses.flatMap((status,index)=>{
  if(!Object.hasOwn(statusLabels,status)||historical&&!['completed','skipped','archived'].includes(status)||hideUpcoming&&status==='locked')return [];
  const step=steps[index];if(!step||typeof step.label!=='string')return [];
  return [{index,status,statusLabel:statusLabels[status],label:step.label,skill:typeof step.skill==='string'?step.skill:null,minutes:Number.isFinite(step.minutes)&&step.minutes>=0?step.minutes:null}];
 });
}
export function rewardLines(reward){
 if(!reward||typeof reward!=='object')return [];
 const lines=[],valid=n=>typeof n==='number'&&Number.isFinite(n)&&n>=0;
 if(valid(reward.xp))lines.push(reward.xp+' XP');
 if(valid(reward.gp))lines.push(reward.gp+' gp');
 if(valid(reward.qp))lines.push(reward.qp+' QP');
 if(typeof reward.item==='string'&&reward.item)lines.push(reward.item);
 if(reward.bonusXp&&typeof reward.bonusXp==='object')for(const [skill,xp] of Object.entries(reward.bonusXp))if(valid(xp)&&xp>0)lines.push(xp+' '+skill+' bonus XP');
 return lines;
}
export function detailHistoryState(prior,owner,id){return {...prior,ss1Tab:'Quests',qo3Owner:owner,qo5Id:id}}
export function detailFromHistory(state,owner,projection){return state?.qo3Owner===owner&&typeof state.qo5Id==='string'?adventureDetail(projection,state.qo5Id):null}
