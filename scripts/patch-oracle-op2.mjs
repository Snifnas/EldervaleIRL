import assert from 'node:assert/strict';
export function patchOracleOP2(html,core){
 const replace=(a,b)=>{assert(html.includes(a),'OP2 anchor missing: '+a.slice(0,100));html=html.replace(a,b)};
 const boot=';window.irlOracleOP2=(()=>{'+core.replace(/^export /gm,'')+'\nreturn {FIELD,NAME,KEY,ID,KEEPER,INTRO,view,descriptor,fact,candidate,accept,archiveFact,rewardPlan,rewardHistory,prepareClaim,finishClaim}})();';
 replace("window.irlCompanionRelease='MC10';","window.irlCompanionRelease='MC10';"+boot);
 const bridge=[
 'function op2Owner(){return window.irlAccountId?.()||null}',
 'function op2View(){return window.irlOracleOP2.view(S,op2Owner())}',
 'function op2Descriptors(){const d=window.irlOracleOP2.descriptor(S,op2Owner());return d?[d]:[]}',
 'function op2Lifecycle(){return qf3Views()?.find(r=>r.id===window.irlOracleOP2.ID&&r.ok)||null}',
 'async function op2Accept(owner){',
 ' if(!owner||op2Owner()!==owner||!qf3Ready()||op2Lifecycle()?.status!=="available")return "unavailable";',
 ' let result;try{result=await window.irlClaimHabitMC1(()=>{if(op2Owner()!==owner)return false;const M=window.irlOracleOP2,next=M.accept(S,owner,new Date().toISOString(),op2Lifecycle()?.status);if(!next)return false;S=next;return true})}catch{result="unavailable"}',
 ' if(op2Owner()!==owner)return "unavailable";',
 ' if(result==="confirmed"){qo5Close();qo3Navigate("active");renderMobileQuestsMC6()}',
 ' return result;',
 '}',
 'function op8Ready(owner){return !!owner&&op2Owner()===owner&&qf3Ready()&&op2Lifecycle()?.status==="active"&&!!window.irlOracleOP2.rewardHistory(S,owner)}',
 'async function op8Complete(owner,id){',
 ' const M=window.irlOracleOP2;if(!op8Ready(owner))return {status:"unavailable"};let receipt,before,result;',
 ' try{result=await window.irlClaimHabitMC1(()=>{',
 ' if(op2Owner()!==owner)return false;const prepared=M.prepareClaim(S,owner,id,new Date().toISOString(),op2Lifecycle()?.status);if(!prepared)return false;',
 ' before=snapshotProgress();const old=S;S=JSON.parse(JSON.stringify(prepared.next));rewardBatch=true;try{',
 ' const p=prepared.plan;gain("Magic",p.Magic,true);gain("Thieving",p.Thieving,true);S.coins+=p.gp;',
 ' receipt=M.finishClaim(S,owner,prepared);if(!receipt)throw Error("Invalid Oracle reward receipt");',
 ' const label=M.NAME+" · Aphorism "+id.slice(-3);S.log.unshift({k:"Magic",name:label,m:0,credited:0,estimatedMinutes:3,xp:receipt.credited.Magic,gp:p.gp,t:receipt.at,rewardEpoch:18,effort:1,oracle:id,skillXp:receipt.credited});S.log=S.log.slice(0,500);S.actionCount=Math.max(S.log.length,(S.actionCount||0)+1);',
 ' for(const g of p.grants.slice(1)){const name=g.id==="oracle-finale"?"Oracle of Prudence complete":g.id.includes("chapter")?"Oracle · Chapter "+Number(g.id.slice(-2)):"Oracle · Act "+g.id.slice(-1);recordMilestone(g.id,"reading",name,"Reading milestone completed",receipt.at)}',
 ' if(M.view(S,owner).done){if(S.trackedQuest===M.NAME)S.trackedQuest=null;if(S.followupQuest===M.NAME)S.followupQuest=null}',
 ' msg(label+" recorded. +"+receipt.credited.Magic+" Magic XP, +"+receipt.credited.Thieving+" Thieving XP, +"+receipt.gp+" gp.","system");checkUnlocks();updateDiaries();return true;',
 ' }catch(e){S=old;throw e}finally{rewardBatch=false}',
 ' })}catch{result="unavailable"}',
 ' if(op2Owner()!==owner)return {status:"unavailable"};try{render()}catch(e){console.warn("Oracle reward saved; view refresh failed",e)}',
 ' if(result==="confirmed"&&receipt){const milestone=receipt.grants.length>1,finished=receipt.id==="oracle-300";try{progressSummary(before,{xp:receipt.credited.Magic,gp:receipt.gp,credited:0,drop:null},"Magic",{archiveQuest:finished?M.NAME:undefined,habitMilestone:milestone?receipt.grants.slice(1).map(g=>({name:g==="oracle-finale"?"Book complete":g.includes("chapter")?"Chapter "+Number(g.slice(-2)):"Act "+g.slice(-1)})):[]});window.irlRefreshObjectives?.()}catch{}return {status:"confirmed",receipt}}',
 ' return {status:result||"unavailable"};',
 '}',
 'function op2Panel(row){',
 ' const M=window.irlOracleOP2,owner=op2Owner(),v=op2View(),host=qo5Section(M.KEEPER);host.dataset.op2Route=M.ID;',
 ' host.append(qo4Node("p",M.INTRO),qo4Node("small","Baltasar Gracián · The Pocket Oracle and Art of Prudence"),qo4Node("p",v.completed+"/300 aphorisms · "+v.chapters+"/30 chapters · "+v.acts+"/6 acts"));',
 ' if(row.status==="available"){const button=qo4Button("Accept from the Silent Counsellor",async()=>{if(!host.isConnected||op2Owner()!==owner)return;button.disabled=true;const result=await op2Accept(owner);if(host.isConnected&&op2Owner()===owner){host.append(qo4Node("p",result==="pending"?"Save pending. Sync before continuing.":result==="confirmed"?"Adventure accepted.":"Acceptance not confirmed. Reopen after syncing."));button.disabled=true}},"mc6-primary");button.dataset.op2Accept="";button.disabled=!qf3Ready();host.append(button)}',
 ' else if(row.status==="active"){host.append(qo4Node("b","Next: Aphorism "+String(v.next).padStart(3,"0")),qo4Node("p","The integrated reader is being prepared. No reading completion or reward can be claimed in this release."));const reward=M.rewardPlan(v.next);if(reward)host.append(qo4Node("p","Next objective base: +"+reward.Magic+" Magic XP · +"+reward.Thieving+" Thieving XP · +"+reward.gp+" gp"));const earned=M.rewardHistory(S,owner);if(earned&&earned.length){const totals=earned.reduce((a,r)=>({Magic:a.Magic+r.credited.Magic,Thieving:a.Thieving+r.credited.Thieving,gp:a.gp+r.gp}),{Magic:0,Thieving:0,gp:0});host.append(qo4Node("p",(qf3Ready()?"Recorded rewards: ":"Local recorded rewards · sync required: ")+totals.Magic+" Magic XP · "+totals.Thieving+" Thieving XP · "+totals.gp+" gp"))}const milestones=qo4Node("details");milestones.append(qo4Node("summary","Chapter and act milestones"));for(let i=1;i<=6;i++){milestones.append(qo4Button("Act "+i+" synthesis · "+Math.min(50,Math.max(0,v.completed-(i-1)*50))+"/50",()=>op3Open("oracle-act-"+i)));for(let j=1;j<=5;j++){const c=(i-1)*5+j;milestones.append(qo4Button("Chapter "+c+" synthesis · "+Math.min(10,Math.max(0,v.completed-(c-1)*10))+"/10",()=>op3Open("oracle-chapter-"+String(c).padStart(2,"0"))))}}milestones.append(qo4Button("Final synthesis · "+v.completed+"/300",()=>op3Open("oracle-finale")));host.append(milestones)}',
 ' return host;',
 '}'
 ].join('\n');
 replace('function qf2Id(name){',bridge+'\nfunction qf2Id(name){\n if(name===window.irlOracleOP2.NAME)return window.irlOracleOP2.ID;');
 replace("routes:[{family:'media',key:mobileMediaID","routes:[...op2Descriptors(),{family:'media',key:mobileMediaID");
 replace('const projected=M.projectAdventurePresentation({views,facts,candidates,archive,','const ov=views.find(v=>v.id===window.irlOracleOP2.ID&&v.ok);if(ov){const O=window.irlOracleOP2,of=O.fact(S,op2Owner()),oc=O.candidate(S,op2Owner(),ov.status);if(of)facts.push(of);if(oc)candidates.push(oc)}\n const projected=M.projectAdventurePresentation({views,facts,candidates,archive,');
 replace('const data=A.buildAdventureArchive(S,views,facts,routes),M=window.irlQF7;','const oracle=window.irlOracleOP2.archiveFact(S,op2Owner());if(oracle)routes.push(A.archiveRouteFact(oracle));\n const data=A.buildAdventureArchive(S,views,facts,routes),M=window.irlQF7;');
 replace('return window.irlQO7.discoverRows(p,metadata);','metadata.push({name:window.irlOracleOP2.NAME,keeper:window.irlOracleOP2.KEEPER,environment:"Flexible"});\n return window.irlQO7.discoverRows(p,metadata);');
 replace('function qo9Primary(r){','function qo9Primary(r){\n if(r.id===window.irlOracleOP2.ID){const b=qo4Button("View reading adventure",()=>qo5Open(r.id),"mc6-primary");b.dataset.op2Continue=r.id;return b}');
 replace('function qo6Open(id,start=false){','function qo6Open(id,start=false){\n if(id===window.irlOracleOP2.ID)return qo5Open(id);');
 // Dedicated OP2 detail instead of a generic empty execution form. Archive retains normal recovery.
 replace('host.append(head);\n if(section===\'archive\'){','host.append(head);\n if(r.id===window.irlOracleOP2.ID&&section!=="archive"){host.append(op2Panel(r));const tools=qo5Section("Adventure management");tools.append(qo4Button("Manage adventure",()=>qf3Manage(r.id)));host.append(tools);root.scrollTop=qo5Scroll;return}\n if(section===\'archive\'){');
 return html;
}
