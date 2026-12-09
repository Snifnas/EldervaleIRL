import assert from 'node:assert/strict';
export function patchQuestPresentationQO2(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'QO2 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 const boot=';window.irlQO2=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {projectAdventurePresentation,objectivePresentation}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 // Preserve existing adapters and make their raw data inputs to one projection.
 replace('function qf9Candidates(){','function qf9CandidatesRawQO2(){');
 replace('function qf5Data(){','function qf5RawDataQO2(views){');
 replace('const A=window.irlQF5,views=qf3Views();if(!views)','const A=window.irlQF5;if(!views)');
 const bridge=`
function qo2Category(name,site){
 if(typeof writingQuests!=='undefined'&&writingQuests.has?.(name))return 'Writing';
 if(window.irlPhotoAlbum?.TITLES?.includes(name))return 'Photography';
 if(typeof SIMS_CURRICULUM!=='undefined'&&SIMS_CURRICULUM[name])return 'Reading';
 return site?.lore?'Main lore':site?.adventure?.activity||FA10_PUBLIC_TAGS[name]?.[1]||'Quest';
}
function qo2Build(){
 const M=window.irlQO2,views=qf3Views();
 if(!views)return M.projectAdventurePresentation({});
 const archive=qf5RawDataQO2(views),candidates=qf9CandidatesRawQO2(),candidateKeys=new Set(candidates.map(c=>c.id+'|'+c.name)),facts=[];
 const hasCandidate=(id,name)=>candidateKeys.has(id+'|'+name);
 const objective=(name,steps,done,work,logged,extra=[])=>{
  const v=window.irlQF4.objectiveView(S,name,steps.length);
  if(!v||done&&v.skipped)return {total:steps.length,completed:null,skipped:null,imported:0,next:null};
  const status=done?steps.map(()=> 'completed'):v.statuses;
  return M.objectivePresentation({statuses:status,steps:steps.map((s,i)=>({label:s[0],skill:s[1],minutes:s[2],reward:extra[i]??null})),logged,canWork:work});
 };
 for(const q of QUESTS){
  const name=q[0],id=qf2Id(name),site=questSite(q);
  if(!site||site.personal&&!personalUser())continue;
  const known=questKnown(q)||window.irlQuestSyncMC9.known(S,name),done=complete(q)||Object.hasOwn(S.questCompletions||{},name),eligible=hasCandidate(id,name);
  if(!known&&!done&&!eligible)continue;
  const m=mc6QuestModel(q),p=objective(name,q[3],done,i=>eligible&&(qf4Definition(name)?known?qf4CanWork(q,i):i===m.p:i===m.p),i=>questStepMinutes(q,i));
  facts.push({id,name,family:'ordinary',category:qo2Category(name,site),known:known||done,done,unit:'objectives',skills:[...new Set(q[3].map(s=>s[1]))],region:site.gate||null,requirements:known||eligible?m.requirements:'',...p,completionReward:{gp:q[6],qp:q[5],item:q[7],bonusXp:questBonus(q)}});
 }
 const Sync=window.irlQuestSyncMC9,ordinary=new Set(QUESTS.map(q=>q[0]));
 for(const m of Sync.models(S,ordinary)){
  const d=Sync.definitions.find(q=>q.name===m.name),id=qf2Id(m.name);
  if(!d||!id||!m.known&&!m.done&&!hasCandidate(id,m.name))continue;
  const eligible=hasCandidate(id,m.name),reward=d.archive?[{xp:d.archive.xp,gp:d.archive.gp,qp:d.archive.qp,item:d.archive.reward}]:d.reading?d.steps.map((s,i)=>({xp:d.reading.xp[i]})):[];
  const p=objective(m.name,d.steps,m.done,i=>eligible&&(d.reading&&qf4Definition(m.name)?window.irlQF4.canWork(S,m.name,d.steps.length,i):i===m.p),i=>Number(S.questMinutes?.[m.name]?.[i])||0,reward);
  facts.push({id,name:m.name,family:'specialist',category:d.archive?'Investigation':d.reading||d.line.startsWith('Shea')?'Reading':'Specialist',known:m.known||m.done,done:m.done,unit:'objectives',skills:[...new Set(d.steps.map(s=>s[1]))],requirements:m.requirements,...p,completionReward:null});
 }
 for(const [name,family,category,unit,skill] of [[mobileMediaName,'media','Series','episodes','Thieving'],[window.irlGamesVG9?.NAME,'game','Videogames','stages','Ranged']]){
  if(!name)continue;const d=qf6Spec(name),v=d&&qf6Progress(S,d);if(!v)continue;
  const id=qf2Id(name),eligible=hasCandidate(id,name),G=window.irlGamesVG9;
  const steps=d.ids.map((id,i)=>({id,label:family==='media'?id.toUpperCase():d.labels[i],skill,minutes:family==='media'?mobileMediaRoute[i].minutes:null,reward:family==='game'?G.budget(i):null}));
  const p=M.objectivePresentation({statuses:v.statuses,steps,canWork:i=>eligible&&window.irlQF6.routeCanWork(v,i)});
  facts.push({id,name,family,category,known:true,done:d.v.done,unit,skills:family==='game'?['Ranged','Agility','Thieving']:[skill],requirements:'',...p,completionReward:null});
 }
 const projected=M.projectAdventurePresentation({views,facts,candidates,archive,tracked:S.trackedQuest,followup:S.followupQuest,actionsFor:window.irlQF3.qf3Actions});
 return {...projected,archiveData:archive};
}
function qo2Snapshot(){try{return qo2Build()}catch{return window.irlQO2.projectAdventurePresentation({})}}
function qf9Candidates(){return qo2Snapshot().candidates}
function qf5Data(){const p=qo2Snapshot();return p.ok?p.archiveData:{ok:false,rows:[],unavailable:p.unavailable}}
window.irlQuestPresentationQO2={view:()=>qo2Snapshot()};
`;
 replace('function renderMobileQuestsMC6(){',bridge+'\nfunction renderMobileQuestsMC6(){');
 // Reuse projection membership in the existing journal without redesigning it.
 // Keep legacy unknown synced rows visible (no invented objectives or actions).
 replace('const native=nativeQuestModelsMC9();known.push(...native);root.innerHTML=',"const presentation=qo2Snapshot(),journalNames=new Set(presentation.journalNames);const native=nativeQuestModelsMC9().filter(q=>!qf2Id(q.name)||journalNames.has(q.name));if(presentation.ok){for(let i=known.length-1;i>=0;i--)if(!journalNames.has(known[i].name))known.splice(i,1)}known.push(...native);root.innerHTML=");
 return html;
}
