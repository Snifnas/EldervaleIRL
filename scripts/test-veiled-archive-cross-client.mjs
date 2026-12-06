import assert from 'node:assert/strict';
import {readFile,writeFile} from 'node:fs/promises';
// VA9: actual JSON handoff between the companion and Godot's command reducer.
const w={};
for(const p of ['mobile-quest-sync-mc9.js','mobile-archive-va7.js','mobile-archive-va4.js','mobile-archive-va5.js','mobile-archive-va6.js'])
 new Function('window',await readFile(p,'utf8'))(w);
const M=w.irlQuestSyncMC9,defs=M.definitions.filter(q=>q.archive&&!q.archive.branch);
const stamp='2026-12-06T15:00:00.000Z',path=process.argv[3]||'/tmp/eldervale-va9.json';
const hooks=s=>({gain:(k,x)=>s.xp[k]+=x,message:()=>{},grant:n=>{s.inventory[n]=(s.inventory[n]||0)+1;if(!s.collection.includes(n))s.collection.push(n)},milestone:(id,kind,name,detail,t)=>s.milestones[id]={kind,name,detail,t},objective:()=>{throw Error('Archive must not issue generic crafting materials')}});
if(process.argv[2]==='prepare'){
 const cat=JSON.parse(await readFile('native/data/catalog.json','utf8')),s=structuredClone(cat.base);
 Object.assign(s,{name:'nuninhooo',version:1,season:15,discoveryEpoch:16,rewardEpoch:18,rewardRepairEpoch:18,quests:{},discoveredQuests:{},questMinutes:{},questCompletions:{},trackedQuest:null,followupQuest:null,milestones:{},veiledArchiveV1:{futureField:{keep:true}}});
 const initial=structuredClone(s);
 assert(M.setArchivePosition(s,1872,0));
 assert(M.editDossier(s,{kind:'note',revision:0,stamp,quest:defs[0].name,body:'VA9 private fixture observation.'}));
 assert(M.graphEdit(s,{kind:'concept',revision:0,stamp,title:'VA9 private fixture',note:'Not public.'}));
 assert(M.acceptArchive(s,defs[0].name,stamp));
 const partial=M.prepareArchive(s,defs[0].name,10,false,stamp);
 assert.equal(partial.record.xp,0);assert(M.applyArchive(s,partial,hooks(s)));assert.equal(M.applyArchive(s,partial,hooks(s)),null);
 const queued=M.prepareArchive(s,defs[0].name,30,true,stamp);
 await writeFile(path,JSON.stringify({initial,state:s,queued,stamp}));
 console.log('VA9_MOBILE_HANDOFF_OK');
}else if(process.argv[2]==='verify'){
 const fixture=JSON.parse(await readFile(path,'utf8')),s=fixture.native,initial=fixture.initial;
 assert.deepEqual(s.veiledArchiveV1,fixture.state.veiledArchiveV1);
 assert.equal(s.questMinutes[defs[0].name][0],40);
 assert.equal(s.questMinutes[defs[1].name][0],10);
 assert.equal(s.xp.Magic-initial.xp.Magic,90);
 assert.equal(s.boundRewards[defs[0].archive.reward],1);
 assert.equal(s.milestones['archive:jung:initiated'].detail,'Title unlocked: Initiate of the Archive');
 assert.equal(M.applyArchive(s,fixture.queued,hooks(s)),null);
 const command=M.prepareArchive(s,defs[1].name,30,true,stamp);
 assert(command);assert(M.applyArchive(s,command,hooks(s)).finished);
 assert.equal(s.xp.Magic-initial.xp.Magic,180);
 assert.equal(s.coins-initial.coins,70);
 assert.equal(s.questMinutes[defs[1].name][0],40);
 assert.equal(s.boundRewards[defs[1].archive.reward],1);
 assert.equal(M.applyArchive(s,command,hooks(s)),null);
 assert.deepEqual(s.veiledArchiveV1,fixture.state.veiledArchiveV1);
 for(const n of ['Masterwork Seal','Artisan Mark','Reclaimed Alloy','Ward Essence','Relic Fragment'])assert.equal(s.inventory[n]||0,initial.inventory[n]||0,n);
 console.log('VA9_CROSS_CLIENT_OK');
}else throw Error('Expected prepare or verify');
