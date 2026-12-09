// QF4: separate objective ledger; legacy counters represent contiguous genuine completion.
export const OBJECTIVE_FIELD='questObjectivesV1';
const obj=x=>x&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const own=(x,k)=>obj(x)&&Object.hasOwn(x,k)?x[k]:undefined;
const nat=x=>Number.isSafeInteger(x)&&x>=0;
const stamp=x=>typeof x==='string'&&Number.isFinite(Date.parse(x))&&new Date(x).toISOString()===x;
const validName=x=>typeof x==='string'&&x.length>0&&x.length<=256;
const key=name=>'quest:'+encodeURIComponent(name);
export function objectiveLedger(s){
 if(!obj(s))return null;
 if(!Object.hasOwn(s,OBJECTIVE_FIELD))return {schema:1,revision:0,quests:{}};
 const v=s[OBJECTIVE_FIELD];if(!obj(v)||v.schema!==1||!nat(v.revision)||!obj(v.quests)||Object.keys(v.quests).length>4096)return null;
 for(const [k,q] of Object.entries(v.quests)){
  if(!k.startsWith('quest:')||!obj(q)||!nat(q.total)||q.total<2||q.total>512||!obj(q.steps))return null;
  for(const [j,r] of Object.entries(q.steps)){
   if(!/^(0|[1-9][0-9]*)$/.test(j)||Number(j)>=q.total||!obj(r)||!['skipped','completed'].includes(r.status)||!stamp(r.at))return null;
  }
 }
 return v;
}
export function objectiveView(s,name,total){
 if(!validName(name)||!nat(total)||total<1||total>512)return null;
 const v=objectiveLedger(s),prefix=own(s.quests,name)??0;if(!v||!nat(prefix)||prefix>total)return null;
 const row=own(v.quests,key(name));if(row&&row.total!==total)return null;
 const steps=row?.steps??{};
 for(const [j,r] of Object.entries(steps))if(Number(j)<prefix&&r.status==='skipped')return null;
 if(prefix<total&&own(steps,String(prefix))?.status==='completed')return null;
 let frontier=prefix;
 while(frontier<total&&own(steps,String(frontier)))frontier++;
 // Reject unreachable out-of-order records rather than silently accepting fabricated gaps.
 for(const j of Object.keys(steps))if(Number(j)>frontier)return null;
 const statuses=Array.from({length:total},(_,i)=>i<prefix?'completed':own(steps,String(i))?.status??(i===frontier?'available':'locked'));
 return {prefix,frontier,statuses,revision:v.revision,hasLedger:!!row,completed:statuses.filter(x=>x==='completed').length,skipped:statuses.filter(x=>x==='skipped').length};
}
export function canWork(s,name,total,step){
 const v=objectiveView(s,name,total);return !!v&&nat(step)&&step<total&&['available','skipped'].includes(v.statuses[step]);
}
export function canSkip(s,name,total,step){
 const v=objectiveView(s,name,total);return !!v&&total>1&&nat(step)&&step===v.frontier&&step<total-1&&v.statuses[step]==='available';
}
function put(s,name,total,step,status,at){
 const v=objectiveLedger(s),id=key(name),prior=own(v?.quests,id);if(!v||v.revision===Number.MAX_SAFE_INTEGER||!stamp(at)||!prior&&Object.keys(v.quests).length>=4096)return null;
 return {schema:1,revision:v.revision+1,quests:{...v.quests,[id]:{total,steps:{...(prior?.steps||{}),[step]:{status,at}}}}};
}
export function skipObjective(s,name,total,step,revision,at){
 const v=objectiveView(s,name,total);if(!v||v.revision!==revision||!canSkip(s,name,total,step))return null;
 const next=put(s,name,total,step,'skipped',at);return next?{...s,quests:{...s.quests},[OBJECTIVE_FIELD]:next}:null;
}
// Called only within the genuine reward transaction. Never awards anything itself.
export function finishObjective(s,name,total,step,at){
 const v=objectiveView(s,name,total);if(!v||!canWork(s,name,total,step)||!stamp(at)||!obj(s.quests))return false;
 if(!v.hasLedger&&step===v.prefix){s.quests={...s.quests,[name]:step+1};return true}
 const next=put(s,name,total,step,'completed',at);if(!next)return false;
 const rows=next.quests[key(name)].steps;let prefix=v.prefix;
 while(prefix<total&&own(rows,String(prefix))?.status==='completed')prefix++;
 s[OBJECTIVE_FIELD]=next;s.quests={...s.quests,[name]:prefix};return true;
}
