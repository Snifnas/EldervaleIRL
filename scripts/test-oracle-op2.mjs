import assert from 'node:assert/strict';
import * as O from '../shared/reading/oracle-progress.mjs';
import {projectQuestlines,lifecycleView,transitionLifecycle} from '../shared/quests/lifecycle.mjs';
import {projectAdventurePresentation} from '../shared/quests/presentation.mjs';
import {archiveRouteFact,buildAdventureArchive} from '../shared/quests/archive.mjs';
const a='2026-12-10T12:00:00.000Z',b='2026-12-10T12:01:00.000Z',owner='fixture-account';
const initial={xp:{Magic:200,Thieving:10},coins:91,inventory:{},quests:{Other:1},trackedQuest:'Other',nativeMediaV1:{opaque:true}};
const descriptor=s=>projectQuestlines({snapshot:s,routes:[O.descriptor(s,owner)]})[0];
const status=s=>lifecycleView(s,descriptor(s)).status;
assert.equal(status(initial),'available');
assert.equal(O.accept(initial,owner,a,'declined'),null);
let s=O.accept(initial,owner,a,status(initial));assert(s);assert.equal(status(s),'active');assert.equal(O.accept(s,owner,a,'available'),null);
assert.equal(O.view(s,'other').status,'invalid');assert.equal(O.append(s,'other','oracle-001',b,'active'),null);
assert.equal(O.append(s,owner,'oracle-002',b,'active'),null);assert.equal(O.append(s,owner,'oracle-001',b,'on-hold'),null);
for(let n=1;n<=300;n++){
 const id='oracle-'+String(n).padStart(3,'0');
 s=O.append(s,owner,id,b,'active');assert(s);
 assert.equal(O.append(s,owner,id,b,'active'),null);
 if(n===10||n===50||n===299||n===300){const v=O.view(s,owner);assert.equal(v.completed,n);assert.equal(v.chapters,Math.floor(n/10));assert.equal(v.acts,Math.floor(n/50))}
 if(n===50){
  const cmd={id:O.ID,action:'pause',at:b,expectedRevision:0};
  const paused=transitionLifecycle(s,[descriptor(s)],cmd);assert(paused.ok);assert.equal(status(paused.snapshot),'on-hold');
  assert.equal(O.candidate(paused.snapshot,owner,'on-hold'),null);
  const views=[{...descriptor(paused.snapshot),...lifecycleView(paused.snapshot,descriptor(paused.snapshot))}];
  const archive=buildAdventureArchive(paused.snapshot,views,[],[archiveRouteFact(O.archiveFact(paused.snapshot,owner))]);
  assert.equal(archive.rows[0].completed,50);assert.equal(archive.rows[0].action,'resume');
  const resumed=transitionLifecycle(paused.snapshot,[descriptor(paused.snapshot)],{...cmd,action:'resume',expectedRevision:1});
  assert(resumed.ok);s=resumed.snapshot;assert.equal(status(s),'active');
 }
}
assert.equal(status(s),'completed');assert.equal(O.view(s,owner).next,null);assert.equal(O.candidate(s,owner,'active'),null);
for(const k of Object.keys(initial))assert.deepEqual(s[k],initial[k]);
assert.deepEqual(O.view(JSON.parse(JSON.stringify(s)),owner),O.view(s,owner));
const broken=structuredClone(s);broken[O.FIELD].completed[2].id='oracle-002';assert.equal(O.view(broken,owner).status,'invalid');
for(const state of [initial,O.accept(initial,owner,a,'available'),s]){
 const d=descriptor(state),v={...d,...lifecycleView(state,d)},c=O.candidate(state,owner,v.status);
 const archive=buildAdventureArchive(state,[v],[],[archiveRouteFact(O.archiveFact(state,owner))]);
 const p=projectAdventurePresentation({views:[v],facts:[O.fact(state,owner)],candidates:c?[c]:[],archive});
 assert(p.ok);const row=p.adventures[0];assert.equal(row.progress.unit,'aphorisms');assert.equal(row.progress.total,300);
 assert.equal(row.status,v.status);
}
console.log('OP2 reading lifecycle, owner, sequential records, milestones, archive, projection and economy isolation passed');
