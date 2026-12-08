import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {appearanceKey} from '../shared/skins/wardrobe.mjs';
import {bestiaryProgress,encounterHint,arenaRows,arenaStatus,arenaDifficulty,arenaPreferenceKey} from '../mobile-combat-fc2.mjs';
const sql=await readFile('scripts/fc2-combat-schema.sql','utf8');
const rows=JSON.parse(sql.match(/\$json\$([\s\S]+?)\$json\$/)[1]);
assert.equal(rows.length,52);assert.equal(new Set(rows.map(r=>r.id)).size,52);
assert.equal(rows.reduce((n,e)=>n+(e.id==='alderstone'?180:e.boss?100+12*e.level:8+2*e.level),0),8186);
assert.deepEqual(bestiaryProgress(rows.map((r,i)=>({...r,won:i<4}))),{won:4,total:52,bosses:1,bossTotal:13});
assert.equal(encounterHint({allowed:true,level:75},{levels:{Attack:1,Strength:1}}),'Challenging for your current combat skills');
assert.equal(encounterHint({allowed:false,level:75},{levels:{Attack:1}}),'');
// Model of FC3/FC5 base-male rules, with a reproducible pseudo-random roll
// in place of server session UUID hashing. The SQL FC6 fixture separately
// exercises the actual authoritative reducer on all 52 creatures.
function simulate(e,L,seed,rollSeed){
 let hp=80+Math.floor((L-1)*.8),eh=e.hp,sta=6+(L-1)*.04,cap=sta,op=false,t=0;
 const chance=Math.min(.99,.9+(L-1)*.0008),mit=Math.min(.35,(L-1)*.004),mult=1+Math.min(.15,(L-1)*.0015);
 let rng=rollSeed;
 for(;t<30&&hp>0&&eh>0;t++){
  const i=(e.boss&&eh*2<=e.hp?e.phase:e.pattern)[(t+seed)%5];
  const a=i==='guard'||i==='recover'?(op&&sta>=2?'riposte':sta>=3?'heavy':'light'):i==='heavy'&&sta>=2?'evade':op&&sta>=2?'riposte':i==='feint'?'guard':sta>=3?'heavy':'light';
  sta=Math.round((sta-({heavy:3,evade:2,riposte:2}[a]||0))*100)/100;op=false;
  let hit=Math.round(({light:9+(L-1)*.15,heavy:19+(L-1)*.30,riposte:24+(L-1)*.35}[a]||0)*mult);
  rng=(Math.imul(rng,1664525)+1013904223)>>>0;
  if(hit&&rng/4294967296>chance)hit=Math.max(1,Math.round(hit*.6));
  if(i==='guard'&&hit){if(a==='heavy'||a==='riposte')op=true;else hit=Math.max(1,Math.round(hit/3))}
  if(i==='recover'&&hit)hit+=4;eh=Math.max(0,eh-hit);
  if(eh===0)return {win:true,turns:t+1,hp};
  let hurt={strike:e.power,heavy:e.power+7,feint:e.power-2}[i]||0;
  if(a==='evade'&&i!=='feint'&&hurt){hurt=0;op=true}
  else if(a==='guard'&&hurt){hurt=Math.ceil(hurt*(i==='heavy'?.45:.25));if(i!=='heavy')op=true}
  if(hurt)hp=Math.max(0,hp-Math.max(1,Math.round(hurt*(1-mit))));
  sta=Math.min(cap,Math.round((sta+1)*100)/100);
  assert(sta>=0&&sta<=cap&&hp>=0&&eh>=0);
 }
 return {win:false,turns:t,hp};
}
const rate=(e,L)=>{let wins=0,turns=0;for(let seed=0;seed<5;seed++)for(let n=1;n<=20;n++){const r=simulate(e,L,seed,n*12345);wins+=Number(r.win);turns+=r.turns;}return {wins,avgTurns:turns/100}};
let simulations=0;
for(const e of rows){const beginner=rate(e,1),matched=rate(e,e.level);simulations+=200;assert(matched.wins>=90,e.id+' level-appropriate win rate');assert(matched.avgTurns<=15,e.id+' excessive turns');if(e.id==='alderstone')assert(beginner.wins>=80);if(e.id==='crown-boss')assert(beginner.wins<=25);if(e.boss)console.log(e.id,beginner,matched);}
console.log('FC6 '+simulations+' deterministic model simulations, reward budget and completion UI passed.');

// SS8 lobby projections never change eligibility or the canonical catalogue.
const ss8Rows=rows.map((r,i)=>({...r,allowed:i<4,won:i===0}));
assert.equal(arenaRows(ss8Rows,{category:"regional"}).length,39);
assert.equal(arenaRows(ss8Rows,{category:"bosses"}).length,13);
assert.equal(arenaRows(ss8Rows,{category:"records"}).length,1);
assert.equal(arenaRows(ss8Rows,{category:"regional",region:ss8Rows[0].region}).length,3);
assert.equal(arenaRows(ss8Rows,{category:"regional",status:"available"}).length,ss8Rows.filter(r=>r.allowed&&!r.boss).length);
assert.equal(arenaRows(ss8Rows,{category:"regional",search:"no such enemy"}).length,0);
assert.equal(arenaStatus({allowed:false,won:true}),"locked");
assert.equal(arenaStatus({allowed:true,won:true}),"rematch");
assert.equal(arenaDifficulty({allowed:true,level:75},{levels:{Attack:1,Strength:1}}),"Challenging");
assert.equal(arenaDifficulty({allowed:false,level:75},{levels:{Attack:1}}),null);
assert.equal(arenaPreferenceKey(null),null);
assert.notEqual(arenaPreferenceKey("first"),arenaPreferenceKey("second"));
assert.notEqual(arenaPreferenceKey("first"),appearanceKey("first"));
console.log("SS8 canonical arena categories, eligibility, loadout preference isolation passed");
