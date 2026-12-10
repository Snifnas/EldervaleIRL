import assert from 'node:assert/strict';
import {readingStatus,completionNotice} from '../shared/reading/oracle-experience.mjs';
import {rewardPlan} from '../shared/reading/oracle-progress.mjs';
const ready={online:true,sync:'ready',ready:true,lifecycle:'active',completed:49};
assert.deepEqual(readingStatus(ready),{count:49,chapter:4,act:0,next:50,kind:'ready',label:'Cloud ready',detail:'Confirm only after reading. Rewards are saved to your account.',refresh:true,claim:true});
for(const [override,kind] of [[{online:false},'offline'],[{sync:'conflict'},'conflict'],[{sync:'pending'},'pending'],[{blocked:true},'pending'],[{busy:true},'saving'],[{ready:false},'checking'],[{sync:'unknown'},'checking'],[{lifecycle:'on-hold'},'inactive'],[{lifecycle:'abandoned'},'inactive'],[{completed:300},'complete'],[{completed:null},'unavailable'],[{completed:301},'unavailable']]){
 const s=readingStatus({...ready,...override});assert.equal(s.kind,kind);assert.equal(s.claim,false);
}
assert.equal(readingStatus({...ready,online:false,sync:'conflict'}).kind,'conflict');
assert.equal(readingStatus({...ready,completed:300}).next,null);
let milestone=0,unlocks=0,final=0;
for(let n=1;n<=300;n++){
 const p=rewardPlan(n),r={id:p.grants[0].id,grants:p.grants.map(g=>g.id)},notice=completionNotice(r);assert.equal(notice.n,n);
 if(notice.milestones.length)milestone++;unlocks+=notice.unlocks.length;if(notice.final)final++;
 assert.equal(notice.kind,n%50===0?'unlock':n%10===0?'milestone':'reading');
}
assert.equal(milestone,30);assert.equal(unlocks,7);assert.equal(final,1);
assert.equal(completionNotice({id:'oracle-300',grants:['oracle-001','oracle-finale']}),null);
assert.equal(completionNotice({id:'oracle-300',grants:['oracle-300']}).unlocks.length,0);
console.log('OP11 all status gates and 300 receipt notifications passed; 30 milestone notices, seven unlocks, one finale.');
