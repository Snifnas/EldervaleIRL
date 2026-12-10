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
 // Completion uses the OP8 owner-bound transaction and receipt ledger.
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

 // OP8: base reward budget; one atomic receipt per explicitly completed aphorism.
 // Milestones are automatic components of that same receipt, not separate claims.
export const RECEIPTS='oracleRewardsV1',XP_CAP=200000000;
export function rewardPlan(n){
 if(!Number.isInteger(n)||n<1||n>300)return null;
 const grants=[{id:stage(n),Magic:5,Thieving:2,gp:2}];
 if(n%10===0)grants.push({id:'oracle-chapter-'+String(n/10).padStart(2,'0'),Magic:15,Thieving:8,gp:8});
 if(n%50===0)grants.push({id:'oracle-act-'+n/50,Magic:45,Thieving:25,gp:30});
 if(n===300)grants.push({id:'oracle-finale',Magic:100,Thieving:60,gp:90});
 return {grants,Magic:grants.reduce((a,g)=>a+g.Magic,0),Thieving:grants.reduce((a,g)=>a+g.Thieving,0),gp:grants.reduce((a,g)=>a+g.gp,0)};
}
const integer=n=>Number.isSafeInteger(n)&&n>=0;
export function rewardHistory(s,owner){
 const v=view(s,owner);if(v.status!=='accepted')return null;
 if(!Object.hasOwn(s,RECEIPTS))return v.completed===0?[]:null;
 const r=s[RECEIPTS];
 if(!rec(r)||!keys(r,['schema','owner','receipts'])||r.schema!==1||r.owner!==owner||!Array.isArray(r.receipts)||r.receipts.length!==v.completed)return null;
 for(let i=0;i<r.receipts.length;i++){
  const e=r.receipts[i],p=rewardPlan(i+1);
  if(!rec(e)||!keys(e,['id','at','grants','base','credited','gp'])||e.id!==stage(i+1)||e.at!==v.history[i].at||e.gp!==p.gp||!Array.isArray(e.grants)||e.grants.length!==p.grants.length||e.grants.some((g,j)=>g!==p.grants[j].id)||!rec(e.base)||!rec(e.credited)||!keys(e.base,['Magic','Thieving'])||!keys(e.credited,['Magic','Thieving']))return null;
  for(const k of ['Magic','Thieving'])if(e.base[k]!==p[k]||!integer(e.credited[k])||e.credited[k]>p[k]+Math.floor(p[k]/2))return null;
 }
 return r.receipts;
}
export function prepareClaim(s,owner,id,at,status){
 const history=rewardHistory(s,owner);if(!history||!rec(s.xp)||!integer(s.coins)||!integer(s.xp.Magic)||!integer(s.xp.Thieving)||s.xp.Magic>XP_CAP||s.xp.Thieving>XP_CAP)return null;
 const next=append(s,owner,id,at,status);if(!next)return null;
 const plan=rewardPlan(history.length+1);if(!Number.isSafeInteger(s.coins+plan.gp))return null;
 return {next,plan,history,prior:{Magic:s.xp.Magic,Thieving:s.xp.Thieving},coins:s.coins};
}
// Called after the existing game gain() has awarded both skills on a cloned draft.
export function finishClaim(draft,owner,prepared){
 if(!prepared||!rec(draft)||view(draft,owner).status!=='accepted')return null;
 const {plan,history,prior,coins}=prepared,v=view(draft,owner),n=history.length+1;
 if(v.completed!==n||draft.coins!==coins+plan.gp)return null;
 const credited={Magic:draft.xp.Magic-prior.Magic,Thieving:draft.xp.Thieving-prior.Thieving};
 for(const k of ['Magic','Thieving'])if(!integer(credited[k])||credited[k]<Math.min(plan[k],XP_CAP-prior[k])||credited[k]>Math.min(plan[k]+Math.floor(plan[k]/2),XP_CAP-prior[k]))return null;
 const receipt={id:stage(n),at:v.history.at(-1).at,grants:plan.grants.map(g=>g.id),base:{Magic:plan.Magic,Thieving:plan.Thieving},credited,gp:plan.gp};
 draft[RECEIPTS]={schema:1,owner,receipts:[...history,receipt]};
 if(!rewardHistory(draft,owner))return null;
 return receipt;
}

 // OP10: bound equipment and trophy entitlements derive from the existing receipt ledger.
export const ORACLE_GEAR=Object.freeze([
 {n:'Signet of Discernment',s:'ring',k:'Magic',l:1,r:2,c:'#b7a16b',v:0,b:0,gate:'alderwick',rewardOnly:true,design:'gemring',oracleAt:50,arena:{precision:.025}},
 {n:'Compass of Temperament',s:'tool',k:'Thieving',l:1,r:2,c:'#ad9370',v:0,b:0,gate:'alderwick',rewardOnly:true,design:'compass',oracleAt:100,arena:{stamina:.03}},
 {n:'Mask of Discretion',s:'head',k:'Magic',l:1,r:3,c:'#52486d',v:0,b:0,gate:'alderwick',rewardOnly:true,design:'openhelm',oracleAt:150,arena:{defence:.035}},
 {n:'Amulet of the Counsellor',s:'neck',k:'Magic',l:1,r:3,c:'#a989c3',v:0,b:0,gate:'alderwick',rewardOnly:true,design:'gem',oracleAt:200,arena:{damage:.035}},
 {n:'Mantle of Sovereignty',s:'cape',k:'Magic',l:1,r:4,c:'#92763f',v:0,b:0,gate:'alderwick',rewardOnly:true,design:'trimcape',oracleAt:250,arena:{hp:.04}}
].map(x=>Object.freeze({...x,arena:Object.freeze(x.arena)})));
export function oracleEarned(s,owner,n){const h=rewardHistory(s,owner);return Number.isInteger(n)&&n>=50&&n<=300&&n%50===0&&!!h&&h.length>=n&&h[n-1].grants.includes('oracle-act-'+n/50)&&(n!==300||h[n-1].grants.includes('oracle-finale'))}
export function oracleGearOwned(s,owner,item){return !!item&&ORACLE_GEAR.some(g=>g.n===item.n&&g.oracleAt===item.oracleAt&&oracleEarned(s,owner,g.oracleAt))&&Number.isSafeInteger(s.inventory?.[item.n])&&s.inventory[item.n]>0}
export function reconcileOracleGear(s,owner){
 if(!rewardHistory(s,owner)||!rec(s.inventory)||!Array.isArray(s.collection))return null;
 const earned=ORACLE_GEAR.filter(g=>oracleEarned(s,owner,g.oracleAt)),missing=earned.filter(g=>s.inventory[g.n]!==1||!s.collection.includes(g.n));
 if(!missing.length)return null;
 const inventory={...s.inventory},collection=[...s.collection];for(const g of missing){inventory[g.n]=1;if(!collection.includes(g.n))collection.push(g.n)}
 return {...s,inventory,collection};
}
