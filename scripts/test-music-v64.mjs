import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';import '../music-catalog-v64.js';import '../music-score-v64.js';
const C=globalThis.irlMusicCatalog64,S=globalThis.irlMusicScore64,world=C.tracks.filter(t=>t.kind==='world'),boss=C.tracks.filter(t=>t.kind==='boss');assert.equal(world.length,24);assert.equal(boss.length,13);assert.equal(C.tracks.filter(t=>t.kind==='combat').length,2);assert.equal(C.choose(C.tracks,{combat:true,boss:false,gate:'alderwick',tags:[]},[],()=>.1).kind,'combat');assert.equal(C.tracks.filter(t=>t.kind==='rare').length,6);assert.equal(C.tracks.filter(t=>t.kind==='story').length,4);assert.equal(new Set(C.tracks.map(t=>t.id)).size,C.tracks.length);assert.equal(new Set(boss.map(t=>t.gate)).size,13);assert(world.reduce((s,t)=>s+t.duration,0)>5400);
for(let t of C.tracks.filter(t=>t.kind!=='recording')){let a=S.compose(t);assert(a.duration>100&&a.events.length>100);assert(a.events.every(e=>Number.isFinite(e.at)&&e.at>=0&&e.at<a.duration&&Number.isFinite(e.pitch)&&e.amp>0));let b=S.render(t,4000,5);assert(b.samples.every(v=>Number.isFinite(v)&&Math.abs(v)<=.681));assert(b.samples.some(v=>Math.abs(v)>.02));assert(Math.abs(b.samples.at(-1))<.001)}
for(let gate of C.gates)assert.equal(C.choose(C.tracks,{combat:true,boss:true,gate,tags:[]},[],()=>.1).gate,gate);assert(!C.choose(C.tracks,{tags:['focus']},[],()=>.9).unlock);let recent=world.slice(0,8).map(t=>t.id);assert(!recent.includes(C.choose(world,{tags:['day']},recent,()=>0).id));assert(C.tags({hour:23,rain:true,gate:'briarwood'}).includes('night'));assert(C.unlocked(C.byId['secret-midnight'],{hour:0}));assert(!C.unlocked(C.byId['secret-midnight'],{hour:12}));assert(C.unlocked(C.byId['story-oath'],{}, {quest:true}));
for(let file of ['index.html','world-v8.js','combat-world-v56.js','sw.js','music-engine-v64.js']){let s=await readFile(file,'utf8');if(file==='index.html'){for(let m of s.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g))if(m[1].trim())new Function(m[1]);assert(s.includes("Music:showMusic64"));assert(s.includes("MOBILE_TABS=['Skills','Quests','Habits','Daily','Log','Bank']"));assert(s.includes('music64()?.event(event,played)'));}else new Function(s)}

// The companion must not instantiate a player, even through reward or focus hooks.
const html=await readFile('index.html','utf8'),engine=await readFile('music-engine-v64.js','utf8');
const factory=html.match(/let musicDirector64=null;function music64\(\)\{[^\n]*?\}\s*(?=function showMusic64)/)?.[0];
assert(factory,'Music factory missing');
let mounts=0;const stub={irlMusic64:{mount:()=>{mounts++;return {}}}};
const mobileFactory=new Function('mobileSkillsOnly','window',factory+';return music64')(true,stub);
assert.equal(mobileFactory(),null);assert.equal(mobileFactory(),null);assert.equal(mounts,0);
const desktopFactory=new Function('mobileSkillsOnly','window',factory+';return music64')(false,stub);
assert.equal(desktopFactory(),desktopFactory());assert.equal(mounts,1);
const mobileWindow={irlMobileSkills:true};new Function('window',engine)(mobileWindow);
assert.equal(mobileWindow.irlMusic64.mount({}),null);

console.log('Echoes: 24 world scores, 13 boss scores, 10 unlockable scores; waveform bounds, contextual selection, repeat protection, syntax and integration hooks.');
