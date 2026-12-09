import assert from 'node:assert/strict';
import {focusTarget,sameObjective,focusOutcome,rewardDelta,fixedRewardLines} from '../shared/quests/focused-execution.mjs';
const a={id:'a',title:'Book',family:'specialist',status:'active',next:{member:'Chapter',index:0,id:'0',label:'Read',skill:'Magic',minutes:30,reward:{xp:70}}};
const p={ok:true,active:[a,{...a,id:'b',status:'abandoned'},{...a,id:'c',next:null}],discover:[{...a,id:'d'}],archive:[{...a,id:'e'}]};
const before=JSON.stringify(p),t=focusTarget(p,'a');
assert.equal(t.member,'Chapter');assert.equal(t.index,0);assert.equal(t.reward.xp,70);
assert.equal(focusTarget(p,'b'),null);assert.equal(focusTarget(p,'c'),null);assert.equal(focusTarget(p,'d'),null);assert.equal(focusTarget(p,'e'),null);assert.equal(focusTarget({...p,ok:false},'a'),null);
assert(sameObjective(t,{...t,minutes:12}));assert(!sameObjective(t,{...t,index:1}));assert(!sameObjective(t,{...t,stageId:'other'}));assert(!sameObjective(t,{...t,member:'new'}));assert(!sameObjective(t,null));
assert.equal(focusOutcome('confirmed').kind,'completed');assert.equal(focusOutcome('confirmed').confirmed,true);assert.equal(focusOutcome('confirmed',true).kind,'partial');assert.equal(focusOutcome('recorded').confirmed,false);
for(const result of ['pending','conflict','duplicate','unavailable']){const o=focusOutcome(result);assert.equal(o.kind,result);assert.equal(o.confirmed,false)}
assert.equal(focusOutcome(undefined).kind,'unavailable');
assert.deepEqual(rewardDelta({xp:{Magic:100,Prayer:10},coins:15,qp:1,collection:['Old']},{xp:{Magic:175,Prayer:10},coins:25,qp:2,collection:['Old','Book']}),['+75 Magic XP','+10 gp','+1 QP','Unlocked: Book']);
assert.deepEqual(rewardDelta({xp:{Magic:100},coins:15,qp:1},{xp:{Magic:10},coins:10,qp:0}),[]);
assert.deepEqual(fixedRewardLines({xp:{Ranged:80,Agility:40},gp:30},null),['80 Ranged XP','40 Agility XP','30 gp']);
assert.deepEqual(fixedRewardLines({xp:32,gp:10},'Thieving'),['32 Thieving XP','10 gp']);
assert.deepEqual(fixedRewardLines({xp:-1,gp:'10',qp:0},'Magic'),[]);
assert.equal(JSON.stringify(p),before);
console.log('QO6 focus: active-only targets, stale objective identity, save outcome handling and exact reward deltas passed');
