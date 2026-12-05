import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const w={};new Function('window',await readFile('mobile-games-vg9.js','utf8'))(w);
const M=w.irlGamesVG9,cat=await readFile('native/game_catalog.gd','utf8'),story=await readFile('native/rdr2_story.gd','utf8');
const route=JSON.parse(cat.slice(cat.indexOf("const ROUTES=")+13,cat.indexOf("\n\nstatic func route")).trim().replace(/RDR2/g,'"red-dead-redemption-2"'))["red-dead-redemption-2"];
assert.deepEqual(M.definitions.route,route);assert.deepEqual(M.definitions.cosmetics,JSON.parse(cat.slice(cat.indexOf("const COSMETICS=")+16).trim()));assert.deepEqual(M.definitions.stories,JSON.parse(story.slice(story.indexOf("const CONTENT=")+14,story.indexOf("\n\nstatic func missions")).trim()));
const at='2026-12-05T12:00:00.000Z',state=archive=>({name:'fixture',nativeGamesV1:{[M.ID]:{owner:'fixture',version:1,accepted_at:at,archived:archive,completed:[]}},xp:{Ranged:0,Agility:0,Thieving:0},coins:0,qp:0,log:[],milestones:{},trackedQuest:'Other quest',followupQuest:null});
const hooks=s=>({gain:(k,n)=>s.xp[k]=Math.min(200000000,s.xp[k]+n),message:()=>{},milestone:(id,kind,name,detail,t)=>s.milestones[id]={kind,name,detail,t},unlocks:()=>{},diaries:()=>{}});
const cmd=(kind,extra)=>({route:M.ID,kind,...extra});
const s=state(0),h=hooks(s);assert(M.valid(s));assert.equal(M.view({...s,name:'other'}).status,'invalid');assert(!M.card(M.view(s),true).includes('Micah'));assert(M.card(M.view(s),false).includes('disabled'));
assert.equal(M.apply(s,cmd('complete',{step:'ch2'}),at,h),null);assert.equal(M.apply(s,cmd('cosmetic',{id:'hat',enabled:true}),at,h),null);
assert(M.apply(s,cmd('track',{enabled:true}),at,h));assert(M.preserve(s,M.NAME));
assert(M.apply(s,cmd('checkpoint',{step:'ch1',id:'genesis'}),at,h));assert.equal(M.apply(s,cmd('checkpoint',{step:'ch1',id:'genesis'}),at,h),null);assert.equal(s.coins,0);assert.equal(s.log.length,0);
for(const step of route.steps){assert(M.apply(s,cmd('complete',{step:step.id,xp:99999}),at,h));assert(M.valid(s));assert.equal(M.apply(s,cmd('complete',{step:step.id}),at,h),null)}
assert.deepEqual(s.xp,{Ranged:900,Agility:450,Thieving:450});assert.equal(s.coins,500);assert.equal(s.qp,2);assert.equal(s.trackedQuest,null);assert(M.view(s).caseEarned);assert.equal(s.log.length,8);assert(s.log.every(r=>r.m===0&&r.credited===0));
assert(M.apply(s,cmd('cosmetic',{id:'hat',enabled:true}),at,h));assert(M.view(s).rewards.find(d=>d.id==='hat').enabled);
assert(M.apply(s,cmd('review',{revision:0,rating:9,text:'<script>test</script>'}),at,h));assert.equal(M.apply(s,cmd('review',{revision:0,rating:10,text:''}),at,h),null);assert(!M.card(M.view(s),true).includes('<script>test</script>'));assert(M.valid(JSON.parse(JSON.stringify(s))));
const archived=state(7);assert(M.apply(archived,cmd('complete',{step:'ep2'}),at,hooks(archived)));assert.equal(archived.coins,150);assert(M.view(archived).rewards.every(d=>!d.earned));assert.equal(archived.trackedQuest,'Other quest');
const html=await readFile('index.html','utf8'),sw=await readFile('sw.js','utf8');assert(html.includes('mountMobileGamesVG9(root,mc6Filter)'));assert(sw.includes('./mobile-games-vg9.js'));assert(html.includes('window.irlGamesVG9?.preserve'));
console.log('VG9 native catalogue parity, owner/sequence validation, exact budget, replay, review, archive and companion integration passed.');
