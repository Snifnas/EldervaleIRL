import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import * as O from '../shared/reading/oracle-progress.mjs';
import {milestones,aphorismId} from '../shared/reading/oracle.mjs';
import {equippedXpReward} from '../shared/skins/xp.mjs';
import {projectQuestlines,lifecycleView,transitionLifecycle} from '../shared/quests/lifecycle.mjs';
const owner='oracle-test',at='2026-12-10T12:00:00.000Z';
const start=(Magic=0,Thieving=0,coins=0)=>O.accept({xp:{Magic,Thieving,Prayer:9},coins,inventory:{other:1},nativeMediaV1:{opaque:true}},owner,at,'available');
const descriptor=s=>projectQuestlines({snapshot:s,routes:[O.descriptor(s,owner)]})[0];
const status=s=>lifecycleView(s,descriptor(s)).status;
const cat={schema:1,skins:{test:{id:'test',status:'approved',companionShop:true,xpRewardEnabled:true,unlock:{type:'shop',priceGP:1},xpBoosts:{Magic:0.5,Thieving:0.5}}}};
function claim(s,id,options={}){
 const p=O.prepareClaim(s,owner,id,at,options.status??status(s));if(!p)return null;
 const draft=structuredClone(p.next);
 for(const k of ['Magic','Thieving'])draft.xp[k]=Math.min(O.XP_CAP,draft.xp[k]+equippedXpReward(cat,draft,k,p.plan[k]).total);
 draft.coins+=p.plan.gp;
 const receipt=O.finishClaim(draft,owner,p);assert(receipt);return {draft,receipt};
}
let s=start();assert.equal(O.rewardHistory(s,owner).length,0);
assert.equal(claim(s,'oracle-002'),null);assert.equal(O.prepareClaim(s,'other','oracle-001',at,'active'),null);assert.equal(claim(s,'oracle-001',{status:'on-hold'}),null);
const grantIds=new Set(),budget={Magic:0,Thieving:0,gp:0};
for(let n=1;n<=300;n++){
 const id=aphorismId(n),p=O.rewardPlan(n),old=structuredClone(s),r=claim(s,id);assert(r);
 assert.deepEqual(s,old,'must not mutate original');s=r.draft;
 assert.equal(r.receipt.id,id);assert.equal(r.receipt.gp,p.gp);assert.deepEqual(r.receipt.credited,r.receipt.base);
 for(const g of r.receipt.grants){assert(!grantIds.has(g));grantIds.add(g)}
 for(const k of Object.keys(budget))budget[k]+=p[k];
 assert.equal(claim(s,id),null);assert.equal(O.rewardHistory(s,owner).length,n);
 if(n===10||n===50||n===300)assert.deepEqual(r.receipt.grants,[id,...milestones.filter(m=>m.last===n).map(m=>m.id)]);
 if(n===50){const pause=transitionLifecycle(s,[descriptor(s)],{id:O.ID,action:'pause',at,expectedRevision:0});assert(pause.ok);assert.equal(claim(pause.snapshot,aphorismId(n+1)),null);const resume=transitionLifecycle(pause.snapshot,[descriptor(pause.snapshot)],{id:O.ID,action:'resume',at,expectedRevision:1});assert(resume.ok);s=resume.snapshot;assert.equal(O.rewardHistory(s,owner).length,50)}
}
assert.deepEqual(budget,{Magic:2320,Thieving:1050,gp:1110});
assert.equal(grantIds.size,337);assert.equal(status(s),'completed');assert.equal(O.rewardHistory(JSON.parse(JSON.stringify(s)),owner).length,300);
assert.deepEqual(s.xp,{Magic:2320,Thieving:1050,Prayer:9});assert.equal(s.coins,1110);assert.deepEqual(s.inventory,{other:1});assert.deepEqual(s.nativeMediaV1,{opaque:true});
for(const mutate of [s=>delete s[O.RECEIPTS],s=>s[O.RECEIPTS].receipts[0].gp++,s=>s[O.RECEIPTS].receipts[0].grants.push('oracle-finale'),s=>s[O.RECEIPTS].receipts[0].credited.Magic=999,s=>s[O.RECEIPTS].owner='other']){const broken=structuredClone(s);mutate(broken);assert.equal(O.rewardHistory(broken,owner),null)}
let capped=start(O.XP_CAP-1,O.XP_CAP,3);let r=claim(capped,'oracle-001');assert.deepEqual(r.receipt.credited,{Magic:1,Thieving:0});assert.equal(r.draft.coins,5);
let boosted=start();boosted.companionSkinsV1={version:1,active:'test',purchases:{test:{paidGP:1}}};r=claim(boosted,'oracle-001');assert.deepEqual(r.receipt.credited,{Magic:7,Thieving:3});assert.deepEqual(r.receipt.base,{Magic:5,Thieving:2});
const invalid=O.append(start(),owner,'oracle-001',at,'active');assert.equal(O.rewardHistory(invalid,owner),null);assert.equal(claim(invalid,'oracle-002'),null);
const p=O.prepareClaim(start(),owner,'oracle-001',at,'active'),d=structuredClone(p.next);d.xp.Magic=100;d.xp.Thieving=2;d.coins=2;assert.equal(O.finishClaim(d,owner,p),null);
for(const n of [0,301,1.5,'1',NaN])assert.equal(O.rewardPlan(n),null);
const html=await readFile('index.html','utf8'),curve=html.match(/const X=\[0,0\];for\(let l=2;l<=99;l\+\+\)\{[^}]+\}/)?.[0];assert(curve);
const X=new Function(curve+';return X')(),level=x=>{let l=1;while(l<99&&x>=X[l+1])l++;return l};
console.log('OP8 complete 300-objective simulation',JSON.stringify({budget,levelFromZero:{Magic:level(budget.Magic),Thieving:level(budget.Thieving)},levelsFrom5000:{Magic:level(5000+budget.Magic),Thieving:level(5000+budget.Thieving)},xpPerEstimatedMinute:(budget.Magic+budget.Thieving)/900,uniqueGrants:grantIds.size}));
console.log('OP8 sequential, pause/resume, duplicate, cap, skin boost, tamper, receipt roundtrip and economy isolation passed');
