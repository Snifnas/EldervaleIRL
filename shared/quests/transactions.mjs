import {FIELD,questId,migrateLifecycle,transitionLifecycle} from './lifecycle.mjs';
// Fail closed for malformed snapshots; absent legacy sidecar is normal.
export function permitsQuest(snapshot,id){
 if(!Object.hasOwn(snapshot,FIELD))return true;
 const m=migrateLifecycle(snapshot);if(!m.ok||typeof id!=='string')return false;
 return !['on-hold','abandoned','declined'].includes(Object.hasOwn(m.sidecar.rows,id)?m.sidecar.rows[id].status:null);
}
export function memberLifecycleId(family,name,line){
 return questId(family,typeof line==='string'&&line.trim()&&line!=='Other native quests'?'line':'quest',typeof line==='string'&&line.trim()&&line!=='Other native quests'?line:name);
}
export function applyQuestLifecycle(snapshot,catalog,command){
 const next=transitionLifecycle(snapshot,catalog,command);if(!next.ok)return next;
 const members=new Set(catalog.find(d=>d.id===command.id).members),s=next.snapshot;
 if(['on-hold','abandoned','declined'].includes(next.status)){
  for(const key of ['trackedQuest','followupQuest'])if(members.has(s[key]))s[key]=null;
 }
 return next;
}
// Fresh snapshot + owner guard is supplied by the existing authenticated CAS transaction.
export async function commitQuestLifecycle({owner,currentOwner,claim,read,catalog,write,command}){
 if(!owner||currentOwner()!==owner||typeof claim!=='function')return {status:'unavailable'};
 let outcome=null;
 const status=await claim(()=>{
  if(currentOwner()!==owner)return false;
  const snapshot=read();outcome=applyQuestLifecycle(snapshot,catalog(snapshot),command);
  if(!outcome.ok)return false;
  write(outcome.snapshot);return true;
 });
 if(currentOwner()!==owner)return {status:'unavailable'};
 return {status,reason:outcome?.reason??null,...(status==='confirmed'&&outcome?.ok?{lifecycle:outcome.status,revision:outcome.sidecar.revision}:{})};
}
