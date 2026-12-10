import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { isApproved, skinView, selectSkin, activeSkin } from "../shared/skins/rules.mjs";
const catalog = JSON.parse(readFileSync(new URL("../shared/skins/catalog-v1.json",import.meta.url)));
const native=structuredClone(catalog);delete native.skins["consummate-sage"];assert.deepEqual(native,JSON.parse(readFileSync(new URL("../native/data/skins-v1.json",import.meta.url))));assert.equal(isApproved(catalog,"consummate-sage"),false);
const good = {inCombat:false,dead:false,pendingSave:false};
const legacy = {xp:{Attack:123},equip:{weapon:"Iron sword"},inventory:{"Iron sword":1},other:{unchanged:true}};
const sample = {...catalog,skins:{...catalog.skins,knight:{id:"knight",status:"approved"},candidate:{id:"candidate",status:"candidate"}}};
assert.deepEqual(skinView(catalog,legacy),{owned:["base-male"],active:"base-male"});
assert.deepEqual(selectSkin(catalog,legacy,"base-male",good).inventory,legacy.inventory);
assert.equal(selectSkin(sample,legacy,"knight",good),null);
assert.equal(selectSkin(sample,{skinsV1:{version:1,owned:["candidate"],active:"candidate"}},"candidate",good),null);
assert.equal(selectSkin(sample,{skinsV1:{version:1,owned:["knight"],active:"base-male"}},"knight",good).skinsV1.active,"knight");
for (const flag of Object.keys(good)) assert.equal(selectSkin(catalog,legacy,"base-male",{...good,[flag]:true}),null);
assert.equal(selectSkin(catalog,{skinsV1:{version:2,owned:[]}},"base-male",good),null);
assert.deepEqual(selectSkin(catalog,{skinsV1:{version:1,owned:["future"],active:"future",extra:5}},"base-male",good).skinsV1,{version:1,owned:["base-male","future"],active:"base-male",extra:5});
assert.equal(activeSkin(catalog,{skinsV1:{version:1,owned:[],active:"unknown"}}).id,"base-male");
assert.equal(isApproved(catalog,"__proto__"),false);
assert.equal(Object.hasOwn(legacy,"skinsV1"),false);
assert.equal(catalog.skins["base-male"].combat.weapon,null);
console.log("SK1 catalogue parity and ownership cases passed");

// User-provided Ice Wolf must not become selectable until full rig and release review.
assert.equal(catalog.skins["ice-wolf"].status,"candidate");
assert.equal(isApproved(catalog,"ice-wolf"),false);
const forgedWolf={skinsV1:{version:1,owned:["ice-wolf"],active:"ice-wolf"}};
assert.deepEqual(skinView(catalog,forgedWolf),{owned:["base-male"],active:"base-male"});
assert.equal(selectSkin(catalog,forgedWolf,"ice-wolf",good),null);
