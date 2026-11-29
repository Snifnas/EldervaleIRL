import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const [code,world]=await Promise.all(['interior-v54.js','world-v8.js'].map(x=>readFile(x,'utf8')));
new Function(world);let window={};new Function('window',code)(window);
let E=window.irlInteriorPlan,n=0,items=0,min=Infinity;
for(let type of ['home','player-home','inn','library','tower','arcane','observatory','forge','workshop','brick','keep','herbal','glasshouse','infirmary','music','musicroom','clothier','detective','post','museum','laboratory','salvage','maproom','shrine','aviary','kite','guild','other'])for(let j=0;j<4;j++){let r={type,id:type+j,w:1.8+j*1.5,d:1.6+j*1.4};for(let f=0;f<E.bounds(r).floors;f++){let p=E.plan(r,f,5),a=E.validate(p);assert(a.spawn&&a.npc&&!a.unreachable.length,JSON.stringify({type,f,a}));n++;items+=p.items.length;min=Math.min(min,p.items.length);assert(p.w>=6.5&&p.d>=6.1);assert(!E.allowed(p,p.w,0));for(let s of [p.stair,p.down].filter(Boolean)){assert(Math.abs(E.height(p,s.x,s.top)-(s.up?3.1:0))<.01);assert(Math.abs(E.height(p,s.x,s.bottom)-(s.up?0:-3.1))<.01);}for(let b of p.blocks)assert(!E.allowed(p,b.x,b.z));}}
console.log('Living interiors validated:',n,'floor plans,',items,'furniture placements, minimum',min,'per floor. All spawn, NPC, stair and interaction approaches reachable.');
