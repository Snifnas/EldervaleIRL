// QF5: read-only archive projection. No new progression, rewards or history writes.
import {migrateLifecycle} from './lifecycle.mjs';
import {objectiveView} from './objectives.mjs';
export const QF5_PAGE_SIZE=8;
export const QF5_STATUSES=Object.freeze(['completed','on-hold','abandoned','declined']);
const own=(o,k)=>o&&typeof o==='object'&&Object.hasOwn(o,k)?o[k]:undefined;
const nat=n=>Number.isSafeInteger(n)&&n>=0;
const time=t=>typeof t==='string'&&Number.isFinite(Date.parse(t))?new Date(t).toISOString():null;
const latest=times=>times.map(time).filter(Boolean).sort().at(-1)??null;
const unique=values=>[...new Set(values.filter(x=>typeof x==='string'&&x.length>0))];
export function archiveQuestFact(s,{name,total,known,done,skills=[],category='Quest',steps=[]}){
 if(typeof name!=='string'||!nat(total)||total<1||total>512||!known&&!done)return null;
 const receipt=own(s.questCompletions,name);
 const ledger=objectiveView(s,name,total);
 const prefix=own(s.quests,name)??0;
 // A legacy receipt can establish completion, but not override a contradictory QF4 ledger.
 const consistent=!!ledger&&!(done&&ledger.skipped>0);
 const completed=consistent?(done?total:ledger.completed):null;
 const skipped=consistent?ledger.skipped:null;
 const minutes=own(s.questMinutes,name);
 const credited=minutes&&typeof minutes==='object'?Object.values(minutes).filter(n=>Number.isFinite(n)&&n>=0).reduce((a,b)=>a+b,0):null;
 const history=consistent&&ledger.hasLedger?ledger.statuses.flatMap((status,i)=>status==='skipped'?[{label:typeof steps[i]==='string'?steps[i]:'Objective '+(i+1),status:'skipped',at:null}]:[]):[];
 return {name,total,completed,skipped,credited,done:consistent&&done===true,skills:unique(skills),category,at:time(receipt?.t),history,consistent};
}
export function archiveRouteFact({id,name,category,total,covered,archived,history=[],skills=[],progress=null,stageLabels=[]}){
 if(typeof id!=='string'||typeof name!=='string'||!nat(total)||total<1||!nat(covered)||!nat(archived)||archived>covered||covered>total)return null;
 const entries=(progress?progress.history.map(h=>({label:stageLabels[h.index]??history.find(e=>e.id===h.id)?.label??h.id.toUpperCase(),status:h.status,at:h.at})):history).filter(h=>h&&typeof h.label==='string'&&['archived','completed','skipped'].includes(h.status)).slice(0,512).map(h=>({label:h.label,status:h.status,at:time(h.at)}));
 return {id,name,category,total,completed:progress?.completed??covered-archived,skipped:progress?.skipped??0,archived,credited:null,skills:unique(skills),done:covered===total,at:latest(entries.filter(h=>h.status==='completed').map(h=>h.at)),history:entries,consistent:true};
}
export function buildAdventureArchive(s,views,facts,routes=[]){
 const migration=migrateLifecycle(s);if(!migration.ok)return {ok:false,rows:[],unavailable:0};
 if(!Array.isArray(views)||!Array.isArray(facts)||!Array.isArray(routes))return {ok:false,rows:[],unavailable:0};
 const byName=new Map(facts.filter(Boolean).map(f=>[f.name,f])),byId=new Map(routes.filter(Boolean).map(r=>[r.id,r]));
 const seen=new Set(),rows=[];
 let unavailable=0;
 for(const v of views){
  if(!v||typeof v.id!=='string'||seen.has(v.id))continue;
  seen.add(v.id);
  if(!v.ok){if(Object.hasOwn(migration.sidecar.rows,v.id))unavailable++;continue}
  if(!QF5_STATUSES.includes(v.status))continue;
  const route=byId.get(v.id),members=route?[route]:v.members.map(n=>byName.get(n)).filter(Boolean);
  const known=members.length,consistent=members.every(m=>m.consistent===true);
  const total=route?route.total:v.members.length;
  const completed=route?route.completed:members.filter(m=>m.done).length;
  const category=route?.category??(members.length&&members.every(m=>m.category===members[0].category)?members[0].category:v.id.startsWith('specialist:')?'Specialist':'Quest');
  const completionAt=latest(members.map(m=>m.at));
  const statusAt=v.status==='completed'?null:time(v.lastChanged);
  rows.push({id:v.id,title:v.title,status:v.status,revision:v.revision,category,skills:unique(members.flatMap(m=>m.skills)),route:!!route,total,completed:consistent?completed:null,archived:route?.archived??0,known,consistent,
   skipped:consistent?members.reduce((n,m)=>n+m.skipped,0):null,
   credited:members.some(m=>m.credited!==null)?members.reduce((n,m)=>n+(m.credited??0),0):null,
   at:statusAt??completionAt,statusAt,completionAt,members,
   action:consistent?(v.status==='declined'?'restore':['on-hold','abandoned'].includes(v.status)?'resume':null):null});
 }
 // Preserve orphaned sidecar rows, but never invent titles or permit unsafe restoration.
 unavailable+=Object.entries(migration.sidecar.rows).filter(([id,r])=>!seen.has(id)&&QF5_STATUSES.includes(r.status)).length;
 return {ok:true,rows,unavailable};
}
export function archivePage(rows,{status='all',category='all',skill='all',query='',page=0,sort='recent'}={}){
 const needle=String(query).trim().toLowerCase();
 const found=rows.filter(r=>(status==='all'||r.status===status)&&(category==='all'||r.category===category)&&(skill==='all'||r.skills.includes(skill))&&(!needle||[r.title,...r.members.map(m=>m.name)].some(t=>t.toLowerCase().includes(needle))));
 found.sort((a,b)=>(sort==='recent'?(b.at??'').localeCompare(a.at??''):0)||a.title.localeCompare(b.title)||a.id.localeCompare(b.id));
 const pages=Math.max(1,Math.ceil(found.length/QF5_PAGE_SIZE)),current=Math.max(0,Math.min(pages-1,Number.isInteger(page)?page:0));
 return {rows:found.slice(current*QF5_PAGE_SIZE,(current+1)*QF5_PAGE_SIZE),total:found.length,page:current,pages};
}
export function archiveCommand(row,at){
 if(!row?.consistent||!nat(row.revision)||!time(at)||!row.action)return null;
 if(row.action==='resume'&&!['on-hold','abandoned'].includes(row.status)||row.action==='restore'&&row.status!=='declined'||!['resume','restore'].includes(row.action))return null;
 return {id:row.id,action:row.action,expectedRevision:row.revision,at:time(at)};
}
