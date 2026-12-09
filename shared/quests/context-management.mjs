// QO8: contextual UI and bounded sequential batches over the existing CAS API.
export const BULK_LIMIT=20;
export function managementRow(projection,id){
 if(!projection?.ok)return null;
 for(const section of ['active','discover','archive']){
  const row=projection[section]?.find(r=>r.id===id);if(row)return {...row,section};
 }
 return null;
}
export function batchPlan(rows,ids,action,revision){
 if(!Array.isArray(rows)||!Array.isArray(ids)||!ids.length||ids.length>BULK_LIMIT||new Set(ids).size!==ids.length||!['pause','abandon'].includes(action)||!Number.isSafeInteger(revision)||revision<0)return null;
 const chosen=ids.map(id=>rows.find(r=>r.id===id));
 if(chosen.some(r=>!r||r.status!=='active'||r.revision!==revision||!r.actions?.includes(action)))return null;
 return {action,revision,items:chosen.map(r=>({id:r.id,title:r.title}))};
}
export async function executeBatch(plan,{currentOwner,owner,commit,now,onResult=()=>{}}){
 if(!plan||!owner||typeof commit!=='function')return {confirmed:[],remaining:plan?.items||[],status:'unavailable'};
 const confirmed=[];let revision=plan.revision,status='confirmed';
 for(const item of plan.items){
  if(currentOwner()!==owner){status='unavailable';break}
  let result;try{result=await commit({id:item.id,action:plan.action,expectedRevision:revision,at:now()})}catch{result={status:'unavailable'}}
  if(currentOwner()!==owner){status='unavailable';break}
  if(result?.status!=='confirmed'){status=result?.status||'unavailable';break}
  confirmed.push(item);onResult(item,result);
  if(result.revision!==revision+1){status='unavailable';break}
  revision=result.revision;
 }
 return {confirmed,remaining:plan.items.slice(confirmed.length),status};
}
