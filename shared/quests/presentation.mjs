// QO2: read-only presentation projection. Existing QF lifecycle, objective,
// route and receipt adapters remain authoritative. No new account fields.
const inactive=new Set(['on-hold','abandoned','declined','completed']);
const live=new Set(['active','available']);
const nat=x=>Number.isSafeInteger(x)&&x>=0;
const unique=xs=>[...new Set(xs.filter(x=>typeof x==='string'&&x.length))];
export function projectAdventurePresentation({views,facts,candidates,archive,tracked=null,followup=null,actionsFor=()=>[]}){
 if(!Array.isArray(views)||!Array.isArray(facts)||!Array.isArray(candidates)||!archive?.ok)return {ok:false,adventures:[],active:[],discover:[],archive:[],candidates:[],journalNames:[],tracked:null,followup:null,unavailable:archive?.unavailable??0};
 const byId=new Map(),factMap=new Map(),candidateMap=new Map(),archiveMap=new Map(archive.rows.map(r=>[r.id,r]));
 for(const v of views){if(!v||typeof v.id!=='string'||byId.has(v.id))return projectAdventurePresentation({});byId.set(v.id,v)}
 for(const f of facts){if(!f||typeof f.id!=='string'||typeof f.name!=='string')continue;const key=f.id+'\u0000'+f.name;if(factMap.has(key))return projectAdventurePresentation({});factMap.set(key,f)}
 for(const c of candidates){const v=byId.get(c.id);if(!v?.ok||!live.has(v.status)||!v.members.includes(c.name)||!c.allowed||!c.eligible||!c.visible||c.completed)continue;const key=c.id+'\u0000'+c.name;if(factMap.get(key)?.next)candidateMap.set(key,c)}
 const adventures=[],journalNames=[],safeCandidates=[];
 for(const v of views){
  if(!v.ok||!live.has(v.status)&&!inactive.has(v.status))continue;
  const historical=archiveMap.get(v.id);
  // Raw descriptors contain undiscovered members; never return those names.
  const members=v.members.map(name=>factMap.get(v.id+'\u0000'+name)).filter(f=>f&&(f.known||live.has(v.status)&&candidateMap.has(v.id+'\u0000'+f.name)));
  if(!members.length&&!historical)continue;
  const actionable=live.has(v.status)?members.filter(f=>candidateMap.has(v.id+'\u0000'+f.name)&&f.next):[];
  const current=actionable.find(f=>f.name===tracked)||actionable.find(f=>f.name===followup)||actionable.find(f=>f.known)||actionable[0]||null;
  const route=members.length===1&&['media','game'].includes(members[0].family);
  const singleton=v.members.length===1&&members.length===1;
  const single=route||singleton?members[0]:null;
  const progress=single?{unit:single.unit,total:single.total,completed:single.completed,skipped:single.skipped,imported:single.imported}:historical?.consistent===false?{unit:'quests',total:v.members.length,completed:null,skipped:null,imported:0}:{unit:'quests',total:v.members.length,completed:members.filter(f=>f.done).length,skipped:null,imported:0};
  const category=unique(members.map(f=>f.category)),skills=unique(members.flatMap(f=>f.skills));
  const row={id:v.id,title:v.title,family:v.id.split(':')[0],status:v.status,revision:v.revision,category:category.length===1?category[0]:historical?.category||'Quest',skills,progress,known:members.filter(f=>f.known).length,eligible:actionable.length>0,blocked:v.status==='active'&&!current,tracked:!!current&&current.name===tracked,followup:!!current&&current.name===followup,next:current?{member:current.name,...current.next}:null,members:members.map(f=>({...f,next:live.has(v.status)?f.next:null})),actions:actionsFor(v).slice(),archive:historical||null};
  adventures.push(row);
  if(live.has(v.status)||v.status==='completed')for(const f of members)journalNames.push(f.name);
  for(const f of actionable){const c=candidateMap.get(v.id+'\u0000'+f.name);safeCandidates.push({...c,skill:f.next.skill||c.skill,minutes:f.next.minutes,activity:f.category})}
 }
 const active=adventures.filter(r=>r.status==='active'),discover=adventures.filter(r=>r.status==='available'&&r.eligible),archived=adventures.filter(r=>inactive.has(r.status));
 return {ok:true,adventures,active,discover,archive:archived,candidates:safeCandidates,journalNames:unique(journalNames),tracked:active.find(r=>r.tracked)?.id??null,followup:active.find(r=>r.followup)?.id??null,unavailable:archive.unavailable??0};
}
export function objectivePresentation({statuses,steps,logged=()=>0,canWork=()=>false}){
 if(!Array.isArray(statuses)||!Array.isArray(steps)||statuses.length!==steps.length||!steps.length||!statuses.every(s=>['completed','skipped','available','locked','archived'].includes(s)))return null;
 const completed=statuses.filter(s=>s==='completed').length,skipped=statuses.filter(s=>s==='skipped').length,imported=statuses.filter(s=>s==='archived').length;
 const i=statuses.findIndex((s,j)=>s==='available'&&canWork(j)),revisit=i<0?statuses.findIndex((s,j)=>s==='skipped'&&canWork(j)):i;
 const step=steps[revisit],minutes=step?.minutes;
 return {total:steps.length,completed,skipped,imported,next:step?{index:revisit,id:step.id??String(revisit),label:step.label,skill:step.skill??null,minutes:nat(minutes)?Math.max(0,minutes-(Number.isFinite(logged(revisit))?Math.max(0,logged(revisit)):0)):null,revisit:statuses[revisit]==='skipped',reward:step.reward??null}:null};
}
