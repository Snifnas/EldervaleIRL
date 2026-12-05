import assert from 'node:assert/strict';import {readFile} from 'node:fs/promises';
const html=await readFile('index.html','utf8'),native=await readFile('native/adventure_board.gd','utf8');
const code=html.match(/\/\* FA10_BOARD_START \*\/([\s\S]*?)\/\* FA10_BOARD_END \*\//)[1];
const {rows,filter,tags}=new Function(code+';return {rows:fa10MobileRows,filter:fa10MobileFilter,tags:FA10_PUBLIC_TAGS}')();
assert.deepEqual(tags,JSON.parse(native.match(/const PUBLIC_TAGS=(\{[\s\S]*?\n\})/)[1]));
const quests=[['A','Novice','A story',[['First','Magic',30],['Second','Crafting',40]]],['B','Novice','B story',[['Outdoor','Magic',15]]],['Secret','Novice','Hidden',[['Secret','Magic',5]]],['Locked','Novice','Locked',[['Locked','Magic',5]]]];
const sites={A:{name:'Library',adventure:{public:true,environment:'PC',activity:'Knowledge'}},B:{name:'Park',adventure:{public:true,environment:'Outdoors',activity:'Nature'}},Secret:{name:'Unknown',adventure:{public:false,environment:'PC',activity:'Knowledge'}},Locked:{name:'Gate',adventure:{public:true,environment:'PC',activity:'Knowledge'}}};
const before=JSON.stringify({quests,sites});let calls=0;
const result=rows(quests,q=>sites[q[0]],q=>{calls++;return q[0]!=='Locked'},q=>q[0]==='A',()=>0,q=>q[0]==='A'?20:0,s=>s.name);
assert.equal(calls,3);assert.equal(result.length,2);assert.equal(result[0].minutes,10);assert.equal(result[0].total,50);
assert.deepEqual(filter(result,'PC','Knowledge',15,'library','In progress').map(r=>r.name),['A']);
assert.deepEqual(filter(result,'Outdoors','Any activity',15,'','New').map(r=>r.name),['B']);
assert.deepEqual(filter(result,'Any environment','Any activity',0,'secret','All open'),[]);
assert.equal(JSON.stringify({quests,sites}),before);
assert(html.includes('matches.slice(page*8,page*8+8)'));assert(html.includes("if(S!==owner||account!==window.irlAccountId?.()||!q||!mobileQuestEligible(q))"));assert(html.includes('el(\'fa10-board\').onclick=openMobileAdventureBoardFA10'));
console.log('FA10 mobile board: native tag parity, secret exclusion, lock checks, durations, filters, bounded cards and read-only input passed.');

assert(html.includes('qs.slice(fa10SkillPage*FA10_SKILL_PAGE_SIZE,(fa10SkillPage+1)*FA10_SKILL_PAGE_SIZE)'));assert(html.includes('const FA10_SKILL_PAGE_SIZE=12'));assert(html.includes('fa10SkillPage=Math.floor(index/FA10_SKILL_PAGE_SIZE)'));
