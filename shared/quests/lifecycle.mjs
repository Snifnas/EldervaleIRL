// QF1: pure lifecycle domain. No production mutations until QF2.
export const FIELD='questLifecycleV1';
export const STATUSES=Object.freeze(['available','active','on-hold','abandoned','declined','completed']);
const allowed=new Set(STATUSES.filter(s=>s!=='completed'));
const record=x=>x!==null&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const own=(o,k)=>record(o)&&Object.hasOwn(o,k)?o[k]:undefined;
const int=n=>Number.isSafeInteger(n)&&n>=0;
const date=x=>typeof x==='string'&&/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/.test(x)&&Number.isFinite(Date.parse(x))&&new Date(x).toISOString()===x;
const label=x=>typeof x==='string'&&x.length>0&&x.length<=256&&x.trim()===x;
const idValid=x=>typeof x==='string'&&x.length<=4096&&/^(ordinary|specialist|media|game|reading):(line|quest|route):[^\s]+$/.test(x);
export function questId(family,kind,key){
 if(!['ordinary','specialist','media','game','reading'].includes(family)||!['line','quest','route'].includes(kind)||!label(key))throw new TypeError('Invalid lifecycle identity');
 const id=family+':'+kind+':'+encodeURIComponent(key);if(!idValid(id))throw new TypeError('Invalid lifecycle identity');return id;
}
const fail=reason=>({ok:false,reason});
export function migrateLifecycle(snapshot){
 if(!record(snapshot))return fail('invalid-snapshot');
 if(!Object.hasOwn(snapshot,FIELD))return {ok:true,sidecar:{schema:1,revision:0,rows:{}},legacy:true};
 const s=snapshot[FIELD];
 if(!record(s)||s.schema!==1)return fail('unsupported-schema');
 if(!int(s.revision)||!record(s.rows)||Object.keys(s.rows).length>4096||Object.keys(s).some(k=>!['schema','revision','rows'].includes(k)))return fail('invalid-sidecar');
 const rows={};
 for(const [id,r] of Object.entries(s.rows)){
  if(!idValid(id)||!record(r)||!allowed.has(r.status)||!date(r.at)||Object.keys(r).some(k=>!['status','at'].includes(k)))return fail('invalid-row');
  rows[id]={status:r.status,at:r.at};
 }
 return {ok:true,sidecar:{schema:1,revision:s.revision,rows},legacy:false};
}
function validDescriptor(d){
 return record(d)&&idValid(d.id)&&label(d.title)&&Array.isArray(d.members)&&d.members.length>0&&d.members.every(label)&&new Set(d.members).size===d.members.length&&['accepted','completed','eligible'].every(k=>typeof d[k]==='boolean')&&(!d.completed||d.accepted);
}
function resolved(sidecar,d){
 if(!validDescriptor(d))return fail('invalid-descriptor');
 const row=own(sidecar.rows,d.id);
 if(d.completed)return {ok:true,status:'completed',revision:sidecar.revision,lastChanged:row?.at??null,eligible:d.eligible};
 if(row?.status==='declined'&&d.accepted||['on-hold','abandoned','active'].includes(row?.status)&&!d.accepted)return fail('inconsistent-progress');
 const status=['on-hold','abandoned','declined'].includes(row?.status)?row.status:d.accepted?'active':'available';
 return {ok:true,status,revision:sidecar.revision,lastChanged:row?.at??null,eligible:d.eligible};
}
export function lifecycleView(snapshot,descriptor){
 const m=migrateLifecycle(snapshot);return m.ok?resolved(m.sidecar,descriptor):m;
}
// Caller must freshly derive trusted descriptors from authoritative state.
// The reducer does not accept or complete quests, increment counters or award anything.
export function transitionLifecycle(snapshot,catalog,command){
 const m=migrateLifecycle(snapshot);if(!m.ok)return m;
 if(!record(command)||!idValid(command.id)||typeof command.action!=='string'||!date(command.at)||!int(command.expectedRevision)||Object.keys(command).some(k=>!['id','action','at','expectedRevision'].includes(k)))return fail('invalid-command');
 if(m.sidecar.revision!==command.expectedRevision)return fail('stale-revision');
 if(!Array.isArray(catalog)||!catalog.every(validDescriptor)||new Set(catalog.map(d=>d.id)).size!==catalog.length)return fail('invalid-catalog');
 const d=catalog.find(d=>d.id===command.id);if(!d)return fail('unknown-questline');
 const v=resolved(m.sidecar,d);if(!v.ok)return v;
 const transitions={active:{pause:'on-hold',abandon:'abandoned'},'on-hold':{resume:'active',abandon:'abandoned'},abandoned:{resume:'active'},available:{decline:'declined'},declined:{restore:'available'},completed:{}};
 const status=own(transitions[v.status],command.action);
 if(!status||command.action==='decline'&&!d.eligible)return fail('invalid-transition');
 if(m.sidecar.revision===Number.MAX_SAFE_INTEGER||!Object.hasOwn(m.sidecar.rows,d.id)&&Object.keys(m.sidecar.rows).length>=4096)return fail('capacity');
 if(v.lastChanged&&command.at<v.lastChanged)return fail('stale-time');
 const sidecar={schema:1,revision:m.sidecar.revision+1,rows:{...m.sidecar.rows,[d.id]:{status,at:command.at}}};
 return {ok:true,status,sidecar,snapshot:{...snapshot,[FIELD]:sidecar}};
}
// Projection adapter for ordinary tuples, existing MC9 models and validated media/game views.
export function projectQuestlines({snapshot,quests=[],sites=[],specialistModels=[],routes=[],ordinaryEligible=()=>false}){
 if(!record(snapshot)||![quests,sites,specialistModels,routes].every(Array.isArray)||typeof ordinaryEligible!=='function')throw new TypeError('Invalid projection input');
 const groups=new Map(),seen=new Set(),siteByName=new Map();
 for(const site of sites){
  if(!record(site)||!label(site.q))continue;
  if(!siteByName.has(site.q))siteByName.set(site.q,site);
  else if((siteByName.get(site.q).line||'')!==(site.line||''))throw new TypeError('Conflicting quest grouping');
 }
 function add(family,name,line,accepted,completed,eligible){
  if(!label(name)||![accepted,completed,eligible].every(x=>typeof x==='boolean'))throw new TypeError('Invalid quest facts');
  const memberId=family+':'+name;if(seen.has(memberId))throw new TypeError('Duplicate quest identity');seen.add(memberId);
  const grouped=label(line),title=grouped?line:name,id=questId(family,grouped?'line':'quest',title);
  let g=groups.get(id);if(!g){g={id,title,members:[],accepted:false,completed:true,eligible:false};groups.set(id,g)}
  g.members.push(name);g.accepted||=accepted||completed;g.completed&&=completed;g.eligible||=eligible;
 }
 for(const q of quests){
  if(!Array.isArray(q)||!label(q[0])||!Array.isArray(q[3])||!q[3].length)throw new TypeError('Invalid ordinary quest');
  const name=q[0],site=siteByName.get(name);if(!site)continue;
  const raw=own(snapshot.quests,name),count=raw===undefined?0:raw;if(!int(count))throw new TypeError('Invalid ordinary quest progress');
  const done=count>=q[3].length,known=own(snapshot.discoveredQuests,name)===true||count>0||done;
  add('ordinary',name,site.line,known,done,!!ordinaryEligible(q,site));
 }
 const ordinaryNames=new Set(quests.map(q=>q[0]));
 for(const m of specialistModels){
  if(!record(m)||!label(m.name)||ordinaryNames.has(m.name)||!int(m.total)||m.total===0)continue;
  add('specialist',m.name,m.line==='Other native quests'?null:m.line,m.known===true,m.done===true,m.locked===false);
 }
 for(const r of routes){
  if(!record(r)||!['media','game','reading'].includes(r.family)||!label(r.key)||!label(r.title)||!record(r.view)||!['accepted','unaccepted'].includes(r.view.status))continue;
  const id=questId(r.family,'route',r.key),accepted=r.view.status==='accepted';
  if(groups.has(id))throw new TypeError('Duplicate route identity');
  groups.set(id,{id,title:r.title,members:[r.title],accepted,completed:accepted&&r.view.done===true,eligible:r.eligible===true});
 }
 const result=[...groups.values()];if(!result.every(validDescriptor))throw new TypeError('Invalid projected catalogue');return result;
}
