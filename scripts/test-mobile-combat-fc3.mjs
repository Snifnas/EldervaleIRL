import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {actionReady,actionCost,actionHelp,chooseProfile,commandArgs} from '../mobile-combat-fc2.mjs';
import {hasBossSkin,wardrobeRows} from '../shared/skins/wardrobe.mjs';
const catalog=JSON.parse(await readFile('shared/skins/catalog-v1.json','utf8')),sql=await readFile('scripts/fc3-combat-skins.sql','utf8');
const records=JSON.parse(sql.match(/\$json\$([\s\S]+?)\$json\$/)[1]);
for(const [id,r] of Object.entries(records)){const c=catalog.skins[id];assert.equal(r.name,c.name);assert.deepEqual(r.boosts,c.boosts);assert.deepEqual(r.unlock,c.unlock);assert.equal(r.perk,c.perk);}
const base={skinId:'base-male'},wolf={skinId:'ice-wolf',evadeCost:1.8,regen:1.05,light:9.36,heavy:19.76,riposte:24.96},s={status:'active',stamina:1.8,profile:wolf};
assert.equal(chooseProfile([base,wolf],'ice-wolf'),wolf);assert.equal(chooseProfile([base,wolf],'locked'),base);assert.equal(chooseProfile([],null),null);
assert(actionReady(s,'evade'));assert(!actionReady({...s,stamina:1.79},'evade'));assert.equal(actionCost(s,'evade'),1.8);assert.equal(actionCost({},'evade'),2);assert(actionHelp(s,'rest').includes('4.05'));assert(actionHelp(s,'light').includes('9.36'));assert.equal(commandArgs('start',null,'alderwick-0','ice-wolf','id').p_action,'ice-wolf');
assert(!hasBossSkin(catalog,{},'ice-warrior'));assert(!hasBossSkin(catalog,{bossVictories:{'frostpine-boss':'true'}},'ice-warrior'));assert(hasBossSkin(catalog,{bossVictories:{'frostpine-boss':true}},'ice-warrior'));assert(wardrobeRows(catalog,{bossVictories:{'frostpine-boss':true}},'owned').some(x=>x.id==='ice-warrior'));
assert(!/update public\.adventurers/i.test(sql));assert(sql.includes('profile=excluded.profile')&&sql.includes('fc2_private.owns_skin')&&sql.includes('security definer'));
console.log('FC3 skin catalogue parity, ownership projection and fractional action UI passed.');

assert.deepEqual(records['lebanese-warrior'].boosts,{damage:.04,defence:.06});assert.equal(records['lebanese-warrior'].unlock.priceGP,1500);assert.equal(records['lebanese-warrior'].style,'sword');
