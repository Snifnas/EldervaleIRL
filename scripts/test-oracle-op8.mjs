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

// Exercise the actual existing CAS save implementation against a synthetic revisioned transport.
const cloud=await readFile('cloud-v15.js','utf8');
const source=cloud.slice(cloud.indexOf('let retryDelayMC8='),cloud.indexOf('function adopt(session)'));
assert(source.includes('window.irlClaimHabitMC1='));
const harness=new Function('source','O',`
let ROOT='fixture',S=O.accept({name:'nuninhooo',xp:{Magic:0,Thieving:0},coins:0},'fixture','2026-12-03T00:00:00.000Z','available'),row={state:JSON.parse(JSON.stringify(S)),updated_at:'2026-12-03T00:00:00.000Z'},revision=row.updated_at;
let user={id:'fixture'},username='nuninhooo',loaded=true,conflict=false,pending=null,saving=false,habitBusy=false,refreshBusy=false,timer=null,save=null,window={irlMobileSkills:true},navigator={onLine:true},authKnown=true,fail=false,race=false,lostAck=false,writes=0;
const copy=v=>JSON.parse(JSON.stringify(v)),base=()=>({}),valid=v=>!!v?.xp,toast=()=>{},status=()=>{},render=()=>{},setTimeout=()=>0,clearTimeout=()=>{},localStorage={setItem(){},getItem(){return null},removeItem(){}};
const sb={from(){let body=null,expected=null;const q={update(b){body=b;return q},eq(k,v){if(k==='updated_at')expected=v;return q},select(){return q},async single(){return {data:copy(row)}},async maybeSingle(){if(fail)return {error:new Error('offline')};if(race){race=false;row.updated_at='2026-12-03T00:00:01.000Z';row.state.otherReward=77;}if(expected!==row.updated_at)return {data:null};writes++;row=copy(body);if(lostAck){lostAck=false;return {error:new Error('response lost')}}return {data:{updated_at:row.updated_at}}}};return q}};
function apply(s,id){const p=O.prepareClaim(s,'fixture',id,'2026-12-03T12:00:00.000Z','active');if(!p)return null;const d=copy(p.next);d.xp.Magic+=p.plan.Magic;d.xp.Thieving+=p.plan.Thieving;d.coins+=p.plan.gp;if(!O.finishClaim(d,'fixture',p))throw Error('receipt');return d}
function claim(id='oracle-001'){return window.irlClaimHabitMC1(()=>{const d=apply(S,id);if(!d)return false;S=d;return true})}
return new Function('getContext','source','return getContext(source)')((src)=>eval(src+'\\n;({claim,flush,sync:owner=>window.irlOracleSyncOP11(owner),offline:v=>navigator.onLine=!v,inspect:()=>copy({row,S,pending,conflict,writes}),nativeClaim:()=>{row.state=apply(row.state,"oracle-001");row.updated_at="2026-12-03T00:00:02.000Z"},race:()=>race=true,fail:v=>fail=v,lostAck:()=>lostAck=true})'),source);
`);

let fixture=harness(source,O);assert.equal(await fixture.claim(),'confirmed');assert.equal(await fixture.claim(),'duplicate');assert.equal(fixture.inspect().writes,1);assert.equal(fixture.inspect().row.state.xp.Magic,5);assert.equal(fixture.inspect().row.state[O.RECEIPTS].receipts.length,1);
fixture=harness(source,O);fixture.nativeClaim();assert.equal(await fixture.claim(),'duplicate');assert.equal(fixture.inspect().writes,0);assert.equal(fixture.inspect().S.xp.Magic,5);
fixture=harness(source,O);fixture.race();assert.equal(await fixture.claim(),'conflict');assert.equal(fixture.inspect().row.state.otherReward,77);assert.equal(fixture.inspect().row.state.xp.Magic,0);assert.equal(fixture.inspect().writes,0);
fixture=harness(source,O);fixture.fail(true);assert.equal(await fixture.claim(),'pending');assert.equal(fixture.inspect().row.state.xp.Magic,0);fixture.fail(false);await fixture.flush();assert.equal(fixture.inspect().row.state.xp.Magic,5);assert.equal(fixture.inspect().writes,1);
fixture=harness(source,O);fixture.lostAck();assert.equal(await fixture.claim(),'pending');assert.equal(fixture.inspect().row.state.xp.Magic,5);await fixture.flush();assert.equal(fixture.inspect().pending,null);assert.equal(fixture.inspect().writes,1);assert.equal(await fixture.claim(),'duplicate');assert.equal(fixture.inspect().row.state[O.RECEIPTS].receipts.length,1);
console.log('OP8 real cloud claim transport: stale device, concurrent revision conflict, offline retry and lost acknowledgement passed.');

 // OP11: explicit refresh reuses the actual transport, including stale devices and unconfirmed writes.
fixture=harness(source,O);fixture.nativeClaim();assert.equal(await fixture.sync('nuninhooo'),'confirmed');assert.equal(fixture.inspect().S.xp.Magic,5);assert.equal(fixture.inspect().writes,0);
fixture=harness(source,O);assert.equal(await fixture.sync('other'),'unavailable');fixture.offline(true);assert.equal(await fixture.sync('nuninhooo'),'unavailable');assert.equal(fixture.inspect().writes,0);
fixture=harness(source,O);fixture.fail(true);assert.equal(await fixture.claim(),'pending');fixture.fail(false);assert.equal(await fixture.sync('nuninhooo'),'confirmed');assert.equal(fixture.inspect().writes,1);assert.equal(await fixture.claim(),'duplicate');
fixture=harness(source,O);fixture.race();assert.equal(await fixture.claim(),'conflict');assert.equal(await fixture.sync('nuninhooo'),'conflict');assert.equal(fixture.inspect().row.state.otherReward,77);assert.equal(fixture.inspect().writes,0);
console.log('OP11 real cloud refresh: stale device, wrong owner, offline, pending retry and conflict preservation passed.');
