import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import * as O from '../shared/reading/oracle-progress.mjs';
import {hasOracleSkin,wardrobeRows,equipCompanionSkin,equippedCompanionSkin,shopPrice,purchaseSkin} from '../shared/skins/wardrobe.mjs';
import {makeOracleSage} from './oracle-sage-model.mjs';
import {previewTriangles} from './publish-skin-previews.mjs';
const catalog=JSON.parse(await readFile('shared/skins/catalog-v1.json','utf8')),owner='fixture',at='2026-12-10T12:00:00.000Z',id='consummate-sage';
const models={schema:1,models:{[id]:{file:'skin-'+id+'.glb',bytes:100,sha256:'a'.repeat(64),triangles:20,yaw:0}}};
let s=O.accept({name:owner,xp:{Magic:0,Thieving:0},coins:0,inventory:{'Bronze sword':1},collection:['Bronze sword'],equip:{weapon:'Bronze sword'}},owner,at,'available');
assert.equal(O.ORACLE_GEAR.length,5);assert.equal(new Set(O.ORACLE_GEAR.map(g=>g.s)).size,5);
assert(!hasOracleSkin(catalog,s,id));assert.equal(equipCompanionSkin(catalog,s,id,models),null);assert.equal(shopPrice(catalog,id),null);assert.equal(purchaseSkin(catalog,s,id,models,0),null);
for(let n=1;n<=300;n++){
 const p=O.prepareClaim(s,owner,'oracle-'+String(n).padStart(3,'0'),at,'active');assert(p);
 const d=structuredClone(p.next);d.xp.Magic+=p.plan.Magic;d.xp.Thieving+=p.plan.Thieving;d.coins+=p.plan.gp;assert(O.finishClaim(d,owner,p));s=O.reconcileOracleGear(d,owner)??d;
 for(const g of O.ORACLE_GEAR){assert.equal(O.oracleEarned(s,owner,g.oracleAt),n>=g.oracleAt);assert.equal(O.oracleGearOwned(s,owner,g),n>=g.oracleAt);assert.equal(s.inventory[g.n]??0,n>=g.oracleAt?1:0)}
 assert.equal(O.reconcileOracleGear(s,owner),null);assert.equal(hasOracleSkin(catalog,s,id),n===300);
}
assert.deepEqual(s.xp,{Magic:2320,Thieving:1050});assert.equal(s.coins,1110);assert.equal(s.collection.length,6);assert.deepEqual(s.equip,{weapon:'Bronze sword'});
const equipped=equipCompanionSkin(catalog,s,id,models);assert(equipped);assert.equal(equippedCompanionSkin(catalog,equipped),id);assert(wardrobeRows(catalog,equipped,'owned').some(x=>x.id===id&&x.active));
const missing=structuredClone(s);delete missing.inventory[O.ORACLE_GEAR[0].n];const restored=O.reconcileOracleGear(missing,owner);assert(restored);assert.equal(restored.inventory[O.ORACLE_GEAR[0].n],1);assert.deepEqual(restored.xp,s.xp);assert.equal(restored.coins,s.coins);assert.equal(O.reconcileOracleGear(restored,owner),null);
const fake={...s,oracleRewardsV1:undefined,skinsV1:{version:1,owned:[id],active:id}};assert(!hasOracleSkin(catalog,fake,id));assert(!O.oracleGearOwned(fake,owner,O.ORACLE_GEAR[0]));assert.equal(O.reconcileOracleGear(fake,owner),null);assert.equal(equipCompanionSkin(catalog,fake,id,models),null);
assert(!O.oracleEarned(s,'other',300));assert(!hasOracleSkin(catalog,{...s,name:'other'},id));assert(!O.oracleGearOwned({...s,inventory:{...s.inventory,[O.ORACLE_GEAR[0].n]:2}},owner,O.ORACLE_GEAR[0]));
const bytes=makeOracleSage(),again=makeOracleSage(),triangles=previewTriangles(bytes);assert(bytes.equals(again));assert(triangles>10000&&triangles<250000);assert(bytes.length<20*1024*1024);
const sql=await readFile('scripts/op10-oracle-combat.sql','utf8'),rows=JSON.parse(sql.match(/\$json\$([\s\S]+?)\$json\$/)[1]);assert.deepEqual(rows[id].boosts,catalog.skins[id].boosts);assert.deepEqual(rows[id].unlock,catalog.skins[id].unlock);
for(const g of O.ORACLE_GEAR){assert(sql.includes("'"+g.s+"','"+g.n+"',"+g.oracleAt));assert(g.rewardOnly&&g.b===0)}
console.log('OP10 300 objectives, 5 unique bound items, exact finale skin gate, no extra XP/GP, restoration, model '+triangles+' triangles '+bytes.length+' bytes '+createHash('sha256').update(bytes).digest('hex')+' and SQL parity passed');
