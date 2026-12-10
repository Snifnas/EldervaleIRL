import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {equippedXpReward as award} from "../shared/skins/xp.mjs";
import {equipCompanionSkin, equippedCompanionSkin, purchaseSkin} from "../shared/skins/wardrobe.mjs";
const c=JSON.parse(readFileSync(new URL("../shared/skins/catalog-v1.json",import.meta.url)));
const native=structuredClone(c);delete native.skins["consummate-sage"];assert.deepEqual(native,JSON.parse(readFileSync(new URL("../native/data/skins-v1.json",import.meta.url))));assert.equal(c.skins["consummate-sage"].nativeModel,null);assert.equal(c.skins["consummate-sage"].xpRewardEnabled,false);
const model=id=>({file:"skin-"+id+".glb",bytes:100,sha256:"a".repeat(64),triangles:100,yaw:0});
const models={schema:1,models:{"skyborn-vanguard":model("skyborn-vanguard")}};
const before={coins:3000,xp:{Agility:100},other:{preserve:true}};
assert.equal(equipCompanionSkin(c,before,"skyborn-vanguard",models),null);
const purchased=purchaseSkin(c,before,"skyborn-vanguard",models,2400);assert(purchased);
assert.equal(award(c,purchased,"Agility",800).total,800);
const equipped=equipCompanionSkin(c,purchased,"skyborn-vanguard",models);assert(equipped);
assert.equal(equippedCompanionSkin(c,equipped),"skyborn-vanguard");
assert.deepEqual(equipped.xp,before.xp);assert.equal(equipped.coins,600);assert.deepEqual(equipped.other,before.other);
assert.deepEqual(award(c,equipped,"Agility",800),{skinId:"skyborn-vanguard",base:800,bonus:200,total:1000});
assert.equal(award(c,equipped,"Prayer",100).total,115);assert.equal(award(c,equipped,"Magic",100).total,100);assert.equal(award(c,equipped,"Prayer",5).total,5);
assert.equal(award(c,equipCompanionSkin(c,equipped,"base-male",models),"Agility",800).total,800);
const forged={companionSkinsV1:{version:1,active:"skyborn-vanguard",purchases:{"skyborn-vanguard":{paidGP:1}}}};
assert.equal(award(c,forged,"Agility",800).total,800);assert.equal(equipCompanionSkin(c,forged,"skyborn-vanguard",models),null);assert.equal(purchaseSkin(c,{...forged,coins:3000},"skyborn-vanguard",models,2400),null);
const disabled=structuredClone(c);disabled.skins["sakura-revolver"].xpRewardEnabled=false;
assert.equal(award(disabled,{companionSkinsV1:{version:1,active:"sakura-revolver",purchases:{"sakura-revolver":{paidGP:2400}}}},"Ranged",100).total,100);
const paused=structuredClone(c);paused.skins["skyborn-vanguard"].salePaused=true;assert.equal(award(paused,equipped,"Agility",800).total,1000);
const over=structuredClone(c);over.skins["skyborn-vanguard"].xpBoosts.Agility=2;assert.equal(award(over,equipped,"Agility",800).total,1200);
console.log("SK7 bounded ownership, equip and XP calculations passed");

const sid="sakura-revolver",smodels={schema:1,models:{[sid]:{file:"skin-sakura-revolver.glb",bytes:9541792,sha256:"01936e582d043856fd427525504d3a4dc8f9ef0b63dc0c105e294f6bb8cbf7d6",triangles:107784,yaw:0}}};
assert.equal(c.skins[sid].xpRewardEnabled,true);assert.equal(equipCompanionSkin(c,before,sid,smodels),null);const sp=purchaseSkin(c,before,sid,smodels,2400);assert(sp);assert.equal(award(c,sp,"Ranged",800).total,800);const se=equipCompanionSkin(c,sp,sid,smodels);assert(se);assert.deepEqual(award(c,se,"Ranged",800),{skinId:sid,base:800,bonus:160,total:960});assert.deepEqual(award(c,se,"Fletching",800),{skinId:sid,base:800,bonus:80,total:880});assert.equal(award(c,se,"Magic",800).total,800);assert.equal(award(c,equipCompanionSkin(c,se,"base-male",smodels),"Ranged",800).total,800);console.log("Sakura equipped-only XP passed");

const lwId="lebanese-warrior",lwModels={schema:1,models:{[lwId]:{file:"skin-lebanese-warrior.glb",bytes:4541900,sha256:"b3528d0d81bbd7fc83ca5bbee5ce0dc8ac4cca42ec5cf3c34063b24929f7f9d4",triangles:109998,yaw:0}}};
assert.equal(c.skins[lwId].xpRewardEnabled,true);assert.equal(equipCompanionSkin(c,before,lwId,lwModels),null);const lwp=purchaseSkin(c,before,lwId,lwModels,1500);assert(lwp);assert.equal(lwp.coins,1500);assert.equal(award(c,lwp,"Strength",800).total,800);const lwe=equipCompanionSkin(c,lwp,lwId,lwModels);assert(lwe);assert.deepEqual(award(c,lwe,"Strength",800),{skinId:lwId,base:800,bonus:96,total:896});assert.deepEqual(award(c,lwe,"Defence",800),{skinId:lwId,base:800,bonus:64,total:864});assert.equal(award(c,lwe,"Magic",800).total,800);assert.equal(award(c,equipCompanionSkin(c,lwe,"base-male",lwModels),"Strength",800).total,800);console.log("Lebanese Warrior equipped-only XP passed");

const crId="crystalor",crModels={schema:1,models:{[crId]:{file:"skin-crystalor.glb",bytes:6404936,sha256:"9cc2b4390a81a71ce2e01581f561c24346e92f113c4631d8e4375b792ea2feff",triangles:109999,yaw:0}}};
assert.equal(c.skins[crId].xpRewardEnabled,true);assert.equal(equipCompanionSkin(c,before,crId,crModels),null);const crp=purchaseSkin(c,before,crId,crModels,2400);assert(crp);assert.equal(crp.coins,600);assert.equal(award(c,crp,"Mining",800).total,800);const cre=equipCompanionSkin(c,crp,crId,crModels);assert(cre);assert.deepEqual(award(c,cre,"Mining",800),{skinId:crId,base:800,bonus:120,total:920});assert.deepEqual(award(c,cre,"Smithing",800),{skinId:crId,base:800,bonus:80,total:880});assert.equal(award(c,cre,"Magic",800).total,800);assert.equal(award(c,equipCompanionSkin(c,cre,"base-male",crModels),"Mining",800).total,800);console.log("Crystalor equipped-only XP passed");
