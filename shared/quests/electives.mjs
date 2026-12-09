// QF7: authored navigation flexibility, not mastery or reward equivalence.
export const ELECTIVE_FIELD='questElectivesV1';
export const SIMS_LINE='Sims · Lantern of the Mind';
export const SIMS_ORDER=Object.freeze(['Lantern of Attention','Waking Threshold','Memory Vault','Language of Symptoms','Art of Listening','Broken Clock','Hall of Mirrors','Unshaken Belief','Tangled Thread','Tongue of Babel','Looking Glass','Fractured Self','Distant Self',"Body's Map",'Weight of Pain','Tempest Within','Labyrinth of Fear','Will to Act','Aesthetic Cipher','Pattern of Character','Grand Formulation']);
export const SIMS_ENRICHMENT=Object.freeze(['Broken Clock','Distant Self','Weight of Pain','Aesthetic Cipher']);
export const SIMS_ALTERNATIVES=Object.freeze({
 'Broken Clock':Object.freeze({id:'temporal-comparison',step:1,text:'Construct a four-row table of original fictional temporal experiences, classifying each and explaining whether orientation or subjective time is disturbed.'}),
 'Aesthetic Cipher':Object.freeze({id:'aesthetic-appraisal',step:1,text:'Critically compare two research observations on aesthetic experience and artistic production, identifying the limitations of each observation.'})
});
const obj=x=>x!==null&&typeof x==='object'&&!Array.isArray(x)&&(Object.getPrototypeOf(x)===Object.prototype||Object.getPrototypeOf(x)===null);
const stamp=x=>typeof x==='string'&&Number.isFinite(Date.parse(x))&&new Date(x).toISOString()===x;
const own=(o,k)=>obj(o)&&Object.hasOwn(o,k)?o[k]:undefined;
const nat=x=>Number.isSafeInteger(x)&&x>=0;
export function electiveLedger(s){
 if(!obj(s))return null;if(!Object.hasOwn(s,ELECTIVE_FIELD))return {schema:1,revision:0,chapters:{}};
 const v=s[ELECTIVE_FIELD];if(!obj(v)||v.schema!==1||!nat(v.revision)||!obj(v.chapters))return null;
 for(const [name,r] of Object.entries(v.chapters))if(!SIMS_ORDER.slice(0,-1).includes(name)||!obj(r)||!['deferred','resumed'].includes(r.status)||!stamp(r.at))return null;
 return v;
}
export function simsCatalogue(quests,sites){
 if(!Array.isArray(quests)||!Array.isArray(sites))return false;
 return SIMS_ORDER.every((name,i)=>{
  const q=quests.find(q=>q[0]===name),site=sites.find(s=>s.q===name);
  return !!q&&q[3]?.length===2&&q[3][0][1]==='Magic'&&q[3][1][1]==='Runecraft'&&site?.line===SIMS_LINE&&!site.lore&&!site.personal&&!site.secretClues?.length&&Array.isArray(q[4])&&JSON.stringify(q[4])===JSON.stringify(i?[SIMS_ORDER[i-1]]:[]);
 });
}
export function chapterState(s,name,done){
 if(!SIMS_ORDER.includes(name))return 'unmanaged';if(done(name))return 'completed';const v=electiveLedger(s);return v?own(v.chapters,name)?.status??'active':'invalid';
}
// Scope exactly the authored curriculum edge. All other consumers still call genuine completion.
export function chapterPrerequisites(s,name,pre,done){
 const i=SIMS_ORDER.indexOf(name);if(i<0||JSON.stringify(pre)!==JSON.stringify(i?[SIMS_ORDER[i-1]]:[]))return null;
 if(done(name))return true;
 const v=electiveLedger(s);if(!v)return false;
 if(i===SIMS_ORDER.length-1)return SIMS_ORDER.slice(0,-1).every(done);
 return SIMS_ORDER.slice(0,i).every(n=>done(n)||!!own(v.chapters,n));
}
export function chapterAction(s,name,action,revision,at,done,started,eligible){
 const i=SIMS_ORDER.indexOf(name),v=electiveLedger(s);
 if(!v||v.revision!==revision||v.revision===Number.MAX_SAFE_INTEGER||i<0||i===SIMS_ORDER.length-1||!stamp(at)||!started||done(name)||!eligible)return null;
 const old=own(v.chapters,name);
 if(old&&at<old.at)return null;
 if(action==='defer'){if(old?.status==='deferred'||!chapterPrerequisites(s,name,i?[SIMS_ORDER[i-1]]:[],done))return null}
 else if(action==='resume'){if(old?.status!=='deferred')return null}
 else return null;
 const next={...s,[ELECTIVE_FIELD]:{schema:1,revision:v.revision+1,chapters:{...v.chapters,[name]:{status:action==='defer'?'deferred':'resumed',at}}}};
 if(action==='defer')for(const k of ['trackedQuest','followupQuest'])if(next[k]===name)next[k]=null;
 return next;
}
export function practiceAlternative(name,step,id){
 const a=own(SIMS_ALTERNATIVES,name);return a&&a.step===step&&a.id===id?a:null;
}
