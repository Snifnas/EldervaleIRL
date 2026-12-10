// OP11: presentation-only reading status and confirmed milestone summaries.
export function readingStatus({online=true,sync='unknown',ready=false,lifecycle=null,completed=null,busy=false,blocked=false}={}){
 const count=Number.isInteger(completed)&&completed>=0&&completed<=300?completed:null;
 const base={count,chapter:count===null?null:Math.floor(count/10),act:count===null?null:Math.floor(count/50),next:count===null||count===300?null:count+1};
 const row=(kind,label,detail,refresh=false,claim=false)=>({...base,kind,label,detail,refresh,claim});
 if(busy)return row('saving','Saving reading','Do not submit another completion while the save is being confirmed.');
 if(sync==='conflict')return row('conflict','Cloud conflict','Review the cloud save from Account. Your local draft has not been overwritten.');
 if(!online)return row('offline','Offline · reading only','Your imported book and cached commentary remain available. No new rewards can be recorded.');
 if(sync==='pending'||blocked)return row('pending','Confirmation required','Refresh the cloud save before recording another objective.',true);
 if(count===null)return row('unavailable','Reference mode','No authenticated reading progress is available. Commentary browsing grants nothing.');
 if(!ready||sync!=='ready')return row('checking','Cloud confirmation unavailable','Refresh the cloud save to verify your current objective.',true);
 if(count===300)return row('complete','Book completed','All 300 aphorisms are recorded. Revisit your notes and syntheses.',true);
 if(lifecycle!=='active')return row('inactive','Reading only','Resume the adventure in the quest journal to record more objectives.',true);
 return row('ready','Cloud ready','Confirm only after reading. Rewards are saved to your account.',true,true);
}
export function completionNotice(receipt){
 if(!receipt||typeof receipt.id!=='string'||!/^oracle-(00[1-9]|0[1-9]\d|[12]\d\d|300)$/.test(receipt.id)||!Array.isArray(receipt.grants)||receipt.grants[0]!==receipt.id)return null;
 const n=Number(receipt.id.slice(-3)),milestones=[];
 if(n%10===0&&receipt.grants.includes('oracle-chapter-'+String(n/10).padStart(2,'0')))milestones.push('Chapter '+n/10+' complete');
 if(n%50===0&&receipt.grants.includes('oracle-act-'+n/50))milestones.push('Act '+n/50+' complete');
 if(n===300&&receipt.grants.includes('oracle-finale'))milestones.push('The Oracle of Prudence complete');
 const gear=['Signet of Discernment','Compass of Temperament','Mask of Discretion','Amulet of the Counsellor','Mantle of Sovereignty'];
 const unlocks=n%50===0&&milestones.some(x=>x.startsWith('Act '))?(n===300&&milestones.includes('The Oracle of Prudence complete')?['Consummate Sage','The Pocket Oracle and Art of Prudence · cottage exhibit']:n<300?[gear[n/50-1]]:[]):[];
 return {n,title:milestones.at(-1)??'Aphorism '+String(n).padStart(3,'0')+' recorded',milestones,unlocks,final:n===300&&unlocks.length===2,kind:unlocks.length?'unlock':milestones.length?'milestone':'reading'};
}
