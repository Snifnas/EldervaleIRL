import assert from 'node:assert/strict';
import {start,step,intent,available,retreat,opponents,actions} from '../mobile-combat-fc1.mjs';
import {readFile} from 'node:fs/promises';
assert.equal(start('__proto__'),null);assert.equal(start('sentinel',NaN),null);
const s=start('sentinel');assert.equal(intent(s),'strike');assert.equal(step(s,'__proto__'),null);assert.equal(step(s,'riposte'),null);
const g=step(s,'guard');assert.equal(g.hp,77);assert(g.opening);assert.equal(s.hp,80);assert.equal(intent(g),'heavy');const d=step(g,'evade');assert.equal(d.hp,77);assert(d.opening);assert(available(d,'riposte'));assert.equal(step(d,'riposte').enemyHp,32);
assert.equal(step(start('sentinel',2),'light').enemyHp,53);assert.equal(step(start('sentinel',2),'heavy').enemyHp,37);
assert.equal(step(start('stalker',1),'evade').hp,69);
assert.equal(step({...s,stamina:0},'heavy'),null);assert.equal(step({...s,stamina:0},'rest').stamina,4);
assert.equal(step({...s,hp:1},'light').status,'defeat');assert.equal(step({...s,enemyHp:1},'light').status,'victory');
assert.equal(step(retreat(s),'light'),null);assert.equal(step({...s,turn:29},'guard').status,'draw');
assert.equal(intent({...start('warden'),enemyHp:48}),'heavy');
for(const id of Object.keys(opponents))for(let seed=0;seed<5;seed++){let a=start(id,seed),b=start(id,seed);for(let n=0;n<30&&a.status==='active';n++){const choice=Object.keys(actions).filter(x=>available(a,x))[n%Object.keys(actions).filter(x=>available(a,x)).length];a=step(a,choice);b=step(b,choice);assert.deepEqual(a,b);assert(a.hp>=0&&a.enemyHp>=0&&a.stamina>=0&&a.stamina<=6);}assert.notEqual(a.status,'active');}
const publisher=await readFile('scripts/publish-companion.mjs','utf8'),nav=await readFile('mobile-nav-mc4.js','utf8');assert(publisher.includes('mobile-combat-fc1.mjs')&&publisher.includes('CombatArena:ss1RenderRoute')&&nav.includes('data-combat-arena-open')&&publisher.includes('-fc1'));
console.log('FC1 arena deterministic reducer and publisher integration passed.');
