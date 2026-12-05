import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const w={};for(const p of ['habits-mc1.js','habits-v60.js','mobile-skills-mc2.js','mobile-habits-mc3.js'])new Function('window',await readFile(p,'utf8'))(w);
const M=w.irlHabitsMC3,H=w.irlHabitsMC1,hs=H.catalog.habits,today='2026-12-03',s={habitCompletions:{'gym-strength':{'2026-12-02':{minutes:62,xp:150,gp:30}}}};
const v={form:null,memory:null,detail:null,offset:0,limit:8,duration:new Map(),note:new Map(),busy:null};let sync='ready';
const o={ready:()=>true,sync:()=>sync,claimed:(h,d)=>!!s.habitCompletions[h.id]?.[d],fmt:String};
let board=()=>M.markup(s,hs,today,o,v);
assert.equal(M.latestDuration(s,hs[0]),62);assert.equal((board().match(/data-mc3-row=/g)||[]).length,3);assert(!board().includes('mc3-calendar'));assert(!board().includes('type="number"'));
v.form='gym-strength';assert(board().includes('value="62"'));assert(board().includes('min="30"'));v.form=null;
s.habitCompletions['sublime-glimpse']={[today]:H.receipt(hs[1],0,'','2026-12-03T00:00:00Z')};assert(board().includes('1 / 3 done'));assert(board().includes('data-mc3-add-memory'));
v.memory='sublime-glimpse';assert(board().includes('maxlength="120"'));v.memory=null;v.detail='sublime-glimpse';assert(board().includes('mc3-calendar'));assert(board().includes('Lantern of Wonder'));assert(board().includes('1/7 moments'));assert(board().includes('The First Glimpse'));assert.equal(M.month('2024-02-20',0,new Set()).days.length,29);
s.habitCompletions['sublime-glimpse'][today].memory='<script>alert(1)</script>';assert(!board().includes('<script>'));assert(board().includes('&lt;script&gt;'));
sync='pending';assert(board().includes('Local records are awaiting cloud confirmation'));assert(!board().includes('1 / 3 done'));assert(!board().includes('data-mc3-add-memory'));
sync='conflict';assert(board().includes('Cloud conflict'));assert(board().includes('Local record'));
const html=await readFile('index.html','utf8'),cloud=await readFile('cloud-v15.js','utf8'),sw=await readFile('sw.js','utf8');for(const m of html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g))if(m[1].trim()&&!m[0].includes('type="importmap"'))new Function(m[1]);new Function(cloud);new Function(sw);assert(html.includes('claim:claimPersonalHabit'));assert(html.includes('addMemory:addHabitMemoryMC3'));assert(sw.includes('./mobile-habits-mc3.js'));console.log('MC3 quick rows, duration default, lazy detail, memory escape, pending and conflict passed.');

sync='ready';v.form='diagnostic-ritual';v.detail=null;assert(!board().includes('data-mc3-clinical'));assert(!board().includes('Actual minutes'));assert(!board().includes('https://doctordle.org/'));v.form=null;v.detail='diagnostic-ritual';assert(board().includes('https://doctordle.org/'));assert(board().includes('https://next.amboss.com/us/'));assert(board().includes('Lifetime cases'));assert(!board().includes('name="diagnosis"'));
s.habitCompletions['diagnostic-ritual']={[today]:H.receipt(hs[2],0,'',today+'T12:00:00Z'),'2026-12-02':H.receipt(hs[2],0,{diagnosis:'<script>test</script>',puzzleDone:true,reviewDone:true},'2026-12-02T12:00:00Z')};assert(board().includes('Clinical review recorded'));assert(board().includes('&lt;script&gt;test&lt;/script&gt;'));assert(!board().includes('<script>'));assert.equal(w.irlRitual60.stats(s,hs[2].id,today).n,2);console.log('DR2 compact one-tap row, detail links, mixed receipt history and escaping passed.');

// DR3: each ritual has its own vector emblem, independent of the XP skill.
for(const habit of hs){const art=w.irlSkillsMC2.habitIcon(habit.id,habit.skill);assert(art.includes('data-habit-art="'+habit.id+'"'));assert.notEqual(art,w.irlSkillsMC2.icon(habit.skill));assert(board().includes(art))}assert.equal(w.irlSkillsMC2.habitIcon('future-habit','Magic'),w.irlSkillsMC2.icon('Magic'));console.log('DR3 dedicated habit icon and future fallback passed.');
