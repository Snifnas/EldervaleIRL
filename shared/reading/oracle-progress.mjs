// OP2: reading ledger, no reward logic. Account ID supplied by authenticated caller.
export const FIELD='oracleReadingV1', NAME='The Oracle of Prudence', KEY='oracle-of-prudence', ID='reading:route:oracle-of-prudence';
export const KEEPER='The Silent Counsellor';
export const INTRO='A book of three hundred observations on prudence, character and human conduct. Read each in order; the task is judgement, not memorisation.';
const rec=x=>!!x&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const ownerOK=o=>typeof o==='string'&&o.trim()===o&&o.length>0&&o.length<=256;
const stamp=t=>typeof t==='string'&&/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(t)&&Number.isFinite(Date.parse(t))&&new Date(t).toISOString()===t;
const keys=(o,ks)=>Object.keys(o).length===ks.length&&ks.every(k=>Object.hasOwn(o,k));
const stage=n=>'oracle-'+String(n).padStart(3,'0');
export function view(s,owner){
 if(!rec(s)||!ownerOK(owner))return {status:'invalid'};
 if(!Object.hasOwn(s,FIELD))return {status:'unaccepted',done:false,completed:0,next:1,chapters:0,acts:0,history:[]};
 const r=s[FIELD];
 if(!rec(r)||!keys(r,['schema','owner','acceptedAt','completed'])||r.schema!==1||r.owner!==owner||!stamp(r.acceptedAt)||!Array.isArray(r.completed)||r.completed.length>300)return {status:'invalid'};
 let previous=r.acceptedAt;
 for(let i=0;i<r.completed.length;i++){const e=r.completed[i];if(!rec(e)||!keys(e,['id','at'])||e.id!==stage(i+1)||!stamp(e.at)||e.at<previous)return {status:'invalid'};previous=e.at}
 const n=r.completed.length;
 return {status:'accepted',done:n===300,completed:n,next:n===300?null:n+1,chapters:Math.floor(n/10),acts:Math.floor(n/50),history:r.completed.map((e,i)=>({id:e.id,label:'Aphorism '+String(i+1).padStart(3,'0'),status:'completed',at:e.at})),acceptedAt:r.acceptedAt};
}
export function descriptor(s,owner){
 const v=view(s,owner);if(v.status==='invalid')return null;
 return {family:'reading',key:KEY,title:NAME,view:v,eligible:v.status==='unaccepted'};
}
export function fact(s,owner){
 const v=view(s,owner);if(v.status==='invalid')return null;
 return {id:ID,name:NAME,family:'reading',category:'Reading',known:v.status==='accepted',done:v.done,unit:'aphorisms',skills:['Magic','Thieving'],total:300,completed:v.completed,skipped:0,imported:0,requirements:'',completionReward:null,next:v.done?null:{index:v.completed,id:stage(v.next),label:'Aphorism '+String(v.next).padStart(3,'0'),skill:'Magic',minutes:3,revisit:false,reward:null}};
}
export function candidate(s,owner,status){
 const v=view(s,owner);
 if(v.status==='invalid'||v.done||!['active','available'].includes(status)||status==='active'&&v.status!=='accepted'||status==='available'&&v.status!=='unaccepted')return null;
 // Acceptance is actionable; completion is intentionally dormant until reader/reward integration.
 return {id:ID,name:NAME,title:NAME,kind:'reading',skill:'Magic',activity:'Reading',minutes:3,known:v.status==='accepted',progress:v.completed>0,allowed:true,eligible:true,visible:true,completed:false};
}
export function accept(s,owner,at,status){
 if(!stamp(at)||status!=='available'||view(s,owner).status!=='unaccepted')return null;
 return {...s,[FIELD]:{schema:1,owner,acceptedAt:at,completed:[]}};
}
// Pure staged reducer for future OP8 atomic reward integration. No production completion entry point in OP2.
export function append(s,owner,id,at,status){
 const v=view(s,owner);if(status!=='active'||v.status!=='accepted'||v.done||id!==stage(v.next)||!stamp(at)||at<(v.history.at(-1)?.at??v.acceptedAt))return null;
 const r=s[FIELD];return {...s,[FIELD]:{...r,completed:[...r.completed,{id,at}]}};
}
export function archiveFact(s,owner){
 const v=view(s,owner);if(v.status==='invalid')return null;
 return {id:ID,name:NAME,category:'Reading',total:300,covered:v.completed,archived:0,skills:['Magic','Thieving'],history:v.history};
}
