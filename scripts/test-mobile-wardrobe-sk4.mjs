import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {wardrobeRows,localSelection,canPreview,canDisplay,displayedSkin,appearanceKey,validPreviewModel,previewModel,shopPrice,purchaseSkin,hasShopSkin,skinBoostDetails,SKIN_RARITIES,isSkinRarity,skinRarity,validateSkinRarities,filterSortSkinRarities,skinCatalogueRows,filterSkinCatalogue,skinInspection,compareSkins,skinPurchaseQuote,applySkinPurchaseQuote,confirmedSkinPurchase,collectionPreferenceKey,normalizeCollectionPreferences,updateCollectionPreferences,skinCollectionSummary,filterSkinCollection,skinLinkTarget,skinForBoss} from "../shared/skins/wardrobe.mjs";
const live=JSON.parse(readFileSync(new URL("../shared/skins/catalog-v1.json",import.meta.url)));
const cat={schema:live.schema,base:live.base,skins:{[live.base]:live.skins[live.base]}};
// Real catalogue may grow without invalidating the isolated synthetic cases.
for(const id of ["ice-warrior","ice-wolf"]){
 assert.equal(live.skins[id]?.status,"candidate");
 const row=wardrobeRows(live,{},"locked").find(r=>r.id===id);
 assert(row && !row.owned && !row.active);
 assert.equal(localSelection(live,{skinsV1:{version:1,owned:[id],active:id}},id),null);
}
for(const [id,entry] of Object.entries(live.skins)){
 if(entry.status!=="candidate")continue;
 assert.equal(wardrobeRows(live,{},"locked").some(r=>r.id===id),entry.previewListed===true);
 assert.equal(localSelection(live,{},id),null);
}
cat.skins.sentinel={id:"sentinel",name:"Sentinel",status:"approved",rarity:"rare",combat:{style:"sword"},boosts:{damage:.1},perk:"duelist",unlock:{type:"boss",id:"fixture"}};
cat.skins.candidate={id:"candidate",status:"candidate"};
const s={xp:{Attack:123},skinsV1:{version:1,owned:["sentinel","future"],active:"base-male"}};
assert.equal(wardrobeRows(cat,{},"owned").length,1);
assert.deepEqual(wardrobeRows(cat,{},"locked").map(x=>x.id),["sentinel"]);
assert.equal(wardrobeRows(cat,s).length,2);
assert.equal(localSelection(cat,{},"sentinel"),null);
const next=localSelection(cat,s,"sentinel");assert.equal(next.skinsV1.active,"sentinel");assert.equal(s.skinsV1.active,"base-male");assert.deepEqual(next.xp,s.xp);assert(next.skinsV1.owned.includes("future"));
assert.equal(localSelection(cat,s,"candidate"),null);
console.log("SK4 companion wardrobe projection passed");

const entry=id=>({file:"skin-"+id+".glb",bytes:100,sha256:"a".repeat(64),triangles:100,yaw:0});
const models={schema:1,models:{sentinel:entry("sentinel"),candidate:entry("candidate"),"ice-wolf":entry("ice-wolf"),"ice-warrior":entry("ice-warrior")}};
assert.equal(displayedSkin(cat,s,"sentinel",models),"sentinel");
assert.equal(displayedSkin(cat,{},"sentinel",models),cat.base);
assert.equal(canPreview(cat,{},"sentinel",models),true);
assert.equal(canDisplay(cat,{},"sentinel",models),false);
assert.equal(canDisplay(cat,s,"sentinel",models),true);
assert.equal(canPreview(cat,{},"candidate",models),false);
cat.skins.candidate.previewListed=true;
assert.equal(canPreview(cat,{},"candidate",models),true);
assert.equal(canDisplay(cat,{skinsV1:{version:1,owned:["candidate"],active:"candidate"}},"candidate",models),false);
assert.equal(displayedSkin(cat,{},"candidate",models),cat.base);
for(const id of ["ice-wolf","ice-warrior"]){
 assert.equal(canPreview(live,{},id,models),true);
 assert.equal(canDisplay(live,{skinsV1:{version:1,owned:[id],active:id}},id,models),false);
 assert.equal(displayedSkin(live,{},id,models),live.base);
 assert.equal(canPreview(live,{},id,{schema:1,models:{}}),false);
}
for(const bad of [{file:"../bad.glb"},{file:"https://example.com/a.glb"},{file:"skin-candidate.webp"},{bytes:21*1024*1024},{triangles:250001},{yaw:1},{sha256:"bad"}])assert.equal(validPreviewModel("candidate",{...entry("candidate"),...bad}),false);
assert.equal(previewModel(models,"__proto__"),null);
assert.equal(canPreview(cat,{},cat.base,null),true);
assert.equal(appearanceKey(null),null);
assert.notEqual(appearanceKey("owner-A"),appearanceKey("owner-B"));
assert.notEqual(appearanceKey("owner:A"),appearanceKey("owner%3AA"));
assert.equal(s.skinsV1.active,cat.base);
console.log("SK4E locked GLB manifest, ownership and budget checks passed");

const wallet={...s,coins:1500,inventory:{Sword:1},quests:{test:1},unrelated:{keep:true}};
assert.equal(shopPrice(live,"ice-wolf"),1200);
assert.equal(shopPrice(live,"ice-warrior"),null);
assert.equal(shopPrice(live,live.base),null);
assert.equal(shopPrice(live,"__proto__"),null);
assert.equal(purchaseSkin(live,wallet,"ice-warrior",models,1200),null);
assert.equal(purchaseSkin(live,{...wallet,coins:1199},"ice-wolf",models,1200),null);
assert.equal(purchaseSkin(live,wallet,"ice-wolf",models,1199),null);
assert.equal(purchaseSkin(live,wallet,"ice-wolf",null,1200),null);
assert.equal(purchaseSkin(live,{...wallet,companionSkinsV1:{version:2,purchases:{}}},"ice-wolf",models,1200),null);
assert.equal(purchaseSkin(live,{...wallet,companionSkinsV1:{version:1,purchases:{bad:{paidGP:-1}}}},"ice-wolf",models,1200),null);
const purchased=purchaseSkin(live,wallet,"ice-wolf",models,1200);
assert(purchased);
assert.equal(purchased.coins,300);
assert.equal(wallet.coins,1500);
assert.equal(wallet.companionSkinsV1,undefined);
assert.deepEqual(purchased.skinsV1,wallet.skinsV1);
assert.deepEqual(purchased.inventory,wallet.inventory);
assert.deepEqual(purchased.xp,wallet.xp);
assert.deepEqual(purchased.quests,wallet.quests);
assert.deepEqual(purchased.unrelated,wallet.unrelated);
assert.equal(purchased.companionSkinsV1.purchases["ice-wolf"].paidGP,1200);
assert.equal(purchaseSkin(live,purchased,"ice-wolf",models,1200),null);
assert(hasShopSkin(live,purchased,"ice-wolf"));
assert(canDisplay(live,purchased,"ice-wolf",models));
assert.equal(displayedSkin(live,purchased,"ice-wolf",models),"ice-wolf");
assert(wardrobeRows(live,purchased,"owned").some(r=>r.id==="ice-wolf"));
assert(!wardrobeRows(live,purchased,"locked").some(r=>r.id==="ice-wolf"));
assert.equal(localSelection(live,purchased,"ice-wolf"),null);
const paused=structuredClone(live);paused.skins["ice-wolf"].salePaused=true;
assert.equal(shopPrice(paused,"ice-wolf"),1200);
assert.equal(purchaseSkin(paused,wallet,"ice-wolf",models,1200),null);
assert(hasShopSkin(paused,purchased,"ice-wolf"));
assert(canDisplay(paused,purchased,"ice-wolf",models));
assert(wardrobeRows(paused,purchased,"owned").some(r=>r.id==="ice-wolf"&&r.salePaused));
console.log("AI7 purchase pause preserves existing entitlement and preview");
console.log("SK4F companion shop: gold debit, protected native ledger, ownership, duplicate and invalid purchase checks passed");

const details=id=>skinBoostDetails(wardrobeRows(live,{}).find(r=>r.id===id));
assert.deepEqual(details("base-male"),{boosts:[],xpBoosts:[],perk:null,weapon:null});
assert.deepEqual(details("ice-wolf"),{boosts:[{key:"defence",label:"Defence",percent:4},{key:"damage",label:"Damage",percent:4}],xpBoosts:[{key:"Agility",label:"Agility XP",percent:12},{key:"Hunter",label:"Hunter XP",percent:8}],perk:{name:"Swiftstep",effects:[{key:"dodge",label:"Dodge",percent:10},{key:"stamina",label:"Stamina",percent:5}]},weapon:null});
assert.deepEqual(details("ice-warrior"),{boosts:[{key:"hp",label:"Max HP",percent:6},{key:"defence",label:"Defence",percent:10},{key:"damage",label:"Damage",percent:5}],xpBoosts:[{key:"Strength",label:"Strength XP",percent:10},{key:"Defence",label:"Defence XP",percent:20}],perk:{name:"Frostbound",effects:[{key:"ward",label:"Ward",percent:25},{key:"guard",label:"Guard",percent:10}]},weapon:"Frostblade"});
assert.deepEqual(skinBoostDetails({boosts:{hp:9,damage:-1,defence:"0.1",xp:9,ward:.30,guard:.25,precision:NaN},perk:"frostbound"}),{boosts:[{key:"hp",label:"Max HP",percent:10},{key:"guard",label:"Guard",percent:25},{key:"ward",label:"Ward",percent:30}],xpBoosts:[],perk:{name:"Frostbound",effects:[{key:"ward",label:"Ward",percent:5}]},weapon:null});
assert.deepEqual(skinBoostDetails({perk:"__proto__"}),{boosts:[],xpBoosts:[],perk:null,weapon:null});
console.log("SK4G skin boost and passive projection passed");

assert.deepEqual(skinBoostDetails({xpBoosts:{Agility:.9,Hunter:.03,Magic:-1,Prayer:"0.02",Cooking:NaN,All:1,Unknown:.04}}).xpBoosts,[{key:"Agility",label:"Agility XP",percent:50},{key:"Hunter",label:"Hunter XP",percent:3}]);
assert.deepEqual(skinBoostDetails({xpBoosts:Object.create({Agility:.05})}).xpBoosts,[]);
console.log("SK4H Ice Wolf balance and bounded skill XP display passed");


// SK4I: actual source reconstruction, shop price, entitlement and bonus projection.
const {readSkinSource,previewTriangles}=await import("./publish-skin-previews.mjs");
const {createHash}=await import("node:crypto");
const samurai="cybernetic-samurai",sam=live.skins[samurai],samModels={schema:1,models:{[samurai]:entry(samurai)}};
assert.equal(sam.status,"candidate");assert.equal(sam.companionSource.parts,17);
const realBytes=await readSkinSource("assets/skins/source/"+samurai+".glb",sam.companionSource);
assert.equal(realBytes.length,6314916);
assert.equal(createHash("sha256").update(realBytes).digest("hex"),"213f1596539587eb5e45e0eb6f083c67913cc6273579de9aa5a7728d06a3a381");
assert.equal(previewTriangles(realBytes),109999);
assert.equal(shopPrice(live,samurai),1500);
assert.equal(purchaseSkin(live,{...wallet,coins:1499},samurai,samModels,1500),null);
assert.equal(purchaseSkin(live,wallet,samurai,null,1500),null);
assert.equal(purchaseSkin(live,wallet,samurai,samModels,1499),null);
const samOwned=purchaseSkin(live,{...wallet,coins:2000},samurai,samModels,1500);
assert.equal(samOwned.coins,500);assert.deepEqual(samOwned.xp,wallet.xp);
assert.equal(samOwned.companionSkinsV1.purchases[samurai].paidGP,1500);
assert.equal(purchaseSkin(live,samOwned,samurai,samModels,1500),null);
assert.equal(canDisplay(live,samOwned,samurai,samModels),true);
assert.equal(localSelection(live,samOwned,samurai),null);
assert.deepEqual(details(samurai),{boosts:[{key:"damage",label:"Damage",percent:5},{key:"precision",label:"Accuracy",percent:4}],xpBoosts:[{key:"Attack",label:"Attack XP",percent:12},{key:"Smithing",label:"Smithing XP",percent:8}],perk:{name:"Duelist",effects:[{key:"riposte",label:"Riposte",percent:8}]},weapon:"Cybernetic Katana"});
console.log("SK4I Samurai exact GLB source, companion purchase and planned boost projection passed");

// SK4J: candidate registration must not sell absent artwork or grant native ownership.
const sakura="sakura-revolver", sak=live.skins[sakura];
assert.equal(sak.status,"candidate");assert.equal(shopPrice(live,sakura),2400);
const sakWallet={...wallet,coins:3000};
assert.equal(canPreview(live,sakWallet,sakura,{schema:1,models:{}}),false);
assert.equal(purchaseSkin(live,sakWallet,sakura,null,2400),null);
assert.equal(localSelection(live,{skinsV1:{version:1,owned:[sakura],active:sakura}},sakura),null);
assert.deepEqual(details(sakura),{boosts:[{key:"damage",label:"Damage",percent:6},{key:"precision",label:"Accuracy",percent:5},{key:"special",label:"Special attacks",percent:4}],xpBoosts:[{key:"Ranged",label:"Ranged XP",percent:20},{key:"Fletching",label:"Fletching XP",percent:10}],perk:null,weapon:null});
const sakBytes=await readSkinSource("assets/skins/source/"+sakura+".glb",sak.companionSource);
assert(sakBytes,"Sakura reviewed preview must exist");assert.equal(sak.companionSource.parts,25);assert.equal(sakBytes.length,9541792);assert.equal(createHash("sha256").update(sakBytes).digest("hex"),"01936e582d043856fd427525504d3a4dc8f9ef0b63dc0c105e294f6bb8cbf7d6");assert.equal(previewTriangles(sakBytes),107784);assert.equal(sak.xpRewardEnabled,true);
const sakModels={schema:1,models:{[sakura]:{file:"skin-"+sakura+".glb",sha256:sak.companionSource.sha256,bytes:sakBytes.length,triangles:previewTriangles(sakBytes),yaw:sak.companionSource.yaw}}};
assert(canPreview(live,sakWallet,sakura,sakModels));assert.equal(purchaseSkin(live,{...sakWallet,coins:2399},sakura,sakModels,2400),null);
const sakOwned=purchaseSkin(live,sakWallet,sakura,sakModels,2400);assert.equal(sakOwned.coins,600);assert.deepEqual(sakOwned.xp,sakWallet.xp);assert.equal(purchaseSkin(live,sakOwned,sakura,sakModels,2400),null);assert(canDisplay(live,sakOwned,sakura,sakModels));
console.log("Sakura actual reconstructed preview, purchase and native candidate isolation passed");
console.log("SK4J candidate metadata and missing-preview purchase guard passed");

assert.equal(shopPrice(live,"skyborn-vanguard"),2400);
assert.equal(purchaseSkin(live,{...wallet,coins:3000},"skyborn-vanguard",null,2400),null);
assert.deepEqual(details("skyborn-vanguard").xpBoosts,[{key:"Prayer",label:"Prayer XP",percent:15},{key:"Agility",label:"Agility XP",percent:25}]);

const skyId="skyborn-vanguard",sky=live.skins[skyId];
assert.equal(sky.companionSource.parts,20);
const skyBytes=await readSkinSource("assets/skins/source/"+skyId+".glb",sky.companionSource);
assert.equal(skyBytes.length,7734500);
assert.equal(createHash("sha256").update(skyBytes).digest("hex"),sky.companionSource.sha256);
assert.equal(previewTriangles(skyBytes),20979);
const skyModels={schema:1,models:{[skyId]:entry(skyId)}};
const skyPurchased=purchaseSkin(live,{...wallet,coins:3000},skyId,skyModels,2400);
assert.equal(skyPurchased.coins,600);
assert.equal(purchaseSkin(live,skyPurchased,skyId,skyModels,2400),null);
assert(canDisplay(live,skyPurchased,skyId,skyModels));
console.log("SK7 Skyborn exact original GLB and shop entitlement passed");


// Crystalor: exact reconstructed real model, purchase and native candidate isolation.
const crystalId="crystalor",crystal=live.skins[crystalId];
assert.equal(crystal.companionSource.parts,17);
const crystalBytes=await readSkinSource("assets/skins/source/"+crystalId+".glb",crystal.companionSource);
assert.equal(crystalBytes.length,6404936);
assert.equal(createHash("sha256").update(crystalBytes).digest("hex"),crystal.companionSource.sha256);
assert.equal(previewTriangles(crystalBytes),109999);
const crystalModels={schema:1,models:{[crystalId]:entry(crystalId)}};
assert.equal(purchaseSkin(live,{...wallet,coins:3000},crystalId,null,2400),null);
const crystalBought=purchaseSkin(live,{...wallet,coins:3000},crystalId,crystalModels,2400);
assert.equal(crystalBought.coins,600);
assert.equal(purchaseSkin(live,crystalBought,crystalId,crystalModels,2400),null);
assert(canDisplay(live,crystalBought,crystalId,crystalModels));
assert.equal(localSelection(live,crystalBought,crystalId),null);
console.log("Crystalor exact model reconstruction, companion purchase and native isolation passed");

// SS2 canonical tiers, fail-closed validation and stable non-mutating sorting.
assert.deepEqual(SKIN_RARITIES.map(r=>r.id),["common","uncommon","rare","epic","legendary","mythic"]);
assert.deepEqual(SKIN_RARITIES.map(r=>r.rank),[1,2,3,4,5,6]);
assert(Object.isFrozen(SKIN_RARITIES)&&SKIN_RARITIES.every(Object.isFrozen));
assert.equal(new Set(SKIN_RARITIES.map(r=>r.symbol)).size,6);
assert.equal(new Set(SKIN_RARITIES.map(r=>r.color)).size,6);
for(const value of [undefined,null,"","constructor","__proto__","Rare",3,{}]){assert(!isSkinRarity(value));assert.equal(skinRarity(value).id,"unknown")}
assert(validateSkinRarities(live));
assert.throws(()=>validateSkinRarities({skins:{bad:{rarity:"myth"}}}),/Invalid skin rarity/);
const rarityFixture=[{id:"r1",rarity:"rare"},{id:"x",rarity:"unknown"},{id:"e1",rarity:"epic"},{id:"r2",rarity:"rare"},{id:"m1",rarity:"mythic"}];
const rarityIds=rows=>rows.map(r=>r.id);
assert.deepEqual(rarityIds(filterSortSkinRarities(rarityFixture,{order:"highest"})),["m1","e1","r1","r2","x"]);
assert.deepEqual(rarityIds(filterSortSkinRarities(rarityFixture,{order:"lowest"})),["r1","r2","e1","m1","x"]);
assert.deepEqual(rarityIds(filterSortSkinRarities(rarityFixture,{rarity:"rare"})),["r1","r2"]);
assert.deepEqual(rarityIds(rarityFixture),["r1","x","e1","r2","m1"]);
const luminance=hex=>{const c=hex.slice(1).match(/../g).map(x=>parseInt(x,16)/255).map(v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4);return .2126*c[0]+.7152*c[1]+.0722*c[2]};
for(const r of SKIN_RARITIES)assert((luminance(r.color)+.05)/(luminance(r.background)+.05)>=4.5,r.id+" contrast");
console.log("SS2 rarity validation, sorting/filtering and contrast passed");

// SS3 fixture: catalogue grouping, active/locked/price separation, search and read-only state.
const ss3Models={schema:1,models:{"ice-wolf":entry("ice-wolf"),"cybernetic-samurai":entry("cybernetic-samurai"),"ice-warrior":entry("ice-warrior")}};
const ss3State={coins:1300},ss3Before=JSON.stringify(ss3State);
const ss3Rows=skinCatalogueRows(live,ss3State,ss3Models,{owner:"fixture",canBuy:true,active:"base-male"});
const ss3Find=id=>ss3Rows.find(r=>r.id===id);
assert.equal(ss3Find("ice-wolf").availability,"purchasable");
assert.equal(ss3Find("cybernetic-samurai").availability,"unaffordable");
assert.equal(ss3Find("cybernetic-samurai").missingGP,200);
assert.equal(ss3Find("ice-warrior").availability,"earnable");
assert.equal(ss3Find("base-male").availability,"equipped");
assert.equal(ss3Find("skyborn-vanguard").availability,"unavailable");
assert.deepEqual(filterSkinCatalogue(ss3Rows,{category:"earnable"}).map(r=>r.id),["ice-warrior","consummate-sage"]);
assert.deepEqual(filterSkinCatalogue(ss3Rows,{category:"shop",affordability:"affordable"}).map(r=>r.id),["ice-wolf"]);
assert.deepEqual(filterSkinCatalogue(ss3Rows,{category:"shop",query:"wolf agility",skill:"Agility",rarity:"rare",style:"unarmed",ownership:"unowned"}).map(r=>r.id),["ice-wolf"]);
assert.deepEqual(filterSkinCatalogue(ss3Rows,{category:"shop",order:"price-low"}).map(r=>r.priceGP),[1200,1500,1500,2400,2400,2400]);
assert.deepEqual(filterSkinCatalogue(ss3Rows,{query:"does not exist"}),[]);
assert.equal(skinCatalogueRows(live,ss3State,ss3Models).find(r=>r.id==="ice-wolf").availability,"sign-in");
assert.equal(skinCatalogueRows(live,ss3State,ss3Models,{owner:"fixture"}).find(r=>r.id==="ice-wolf").availability,"sync-required");
assert.equal(skinCatalogueRows(paused,ss3State,ss3Models,{owner:"fixture",canBuy:true}).find(r=>r.id==="ice-wolf").availability,"paused");
assert.equal(JSON.stringify(ss3State),ss3Before);
console.log("SS3 catalogue grouping, availability and filters passed");

// SS5: comparison must account for losses, passive caps, and disabled/rounded XP.
const ss5=wardrobeRows(live,{}),wolf5=ss5.find(r=>r.id==="ice-wolf"),sky5=ss5.find(r=>r.id==="skyborn-vanguard");
const comp5=compareSkins(sky5,wolf5);
assert.deepEqual(comp5.xp.find(r=>r.key==="Agility"),{key:"Agility",label:"Agility XP",selected:25,current:12,delta:13});
assert.deepEqual(comp5.xp.find(r=>r.key==="Hunter"),{key:"Hunter",label:"Hunter XP",selected:0,current:8,delta:-8});
assert.equal(comp5.combat.find(r=>r.key==="dodge").delta,0);
assert.equal(comp5.combat.find(r=>r.key==="defence").delta,-4);
assert.equal(comp5.combat.find(r=>r.key==="hp").delta,4);
const capped5=skinInspection({id:"fixture",name:"Fixture",rarity:"rare",boosts:{ward:.30,guard:.24},perk:"frostbound",xpBoosts:{Agility:.126,Hunter:.99},xpRewardEnabled:true});
assert.equal(capped5.combat.find(r=>r.key==="ward").percent,35);
assert.equal(capped5.combat.find(r=>r.key==="guard").percent,25);
assert.equal(capped5.xp.find(r=>r.key==="Agility").exampleXP,113);
assert.equal(capped5.xp.find(r=>r.key==="Hunter").exampleXP,150);
assert.equal(skinInspection({...wolf5,xpBoosts:{Agility:.12499}}).xp[0].percent,12);
assert.equal(skinInspection({...wolf5,xpRewardEnabled:false}).xp[0].percent,0);
assert.equal(compareSkins(wolf5,wolf5).same,true);
assert(compareSkins(wolf5,wolf5).xp.every(r=>r.delta===0));
assert.equal(compareSkins(wolf5,null),null);
console.log("SS5 capped comparison, lost bonuses, XP rounding and inactive bonuses passed");

// SS6 quote, exact balance revalidation, replay and positive receipt checks.
const q6=skinPurchaseQuote(live,wallet,"ice-wolf",models);
assert.deepEqual(q6,{id:"ice-wolf",price:1200,balance:1500,remaining:300});
assert(Object.isFrozen(q6));
assert.equal(skinPurchaseQuote(live,{...wallet,coins:1500.5},"ice-wolf",models),null);
assert.equal(skinPurchaseQuote(paused,wallet,"ice-wolf",models),null);
assert.equal(applySkinPurchaseQuote(live,{...wallet,coins:1499},models,q6),null);
assert.equal(applySkinPurchaseQuote(live,{...wallet,coins:1501},models,q6),null);
const purchase6=applySkinPurchaseQuote(live,wallet,models,q6);
assert.equal(purchase6.coins,300);
assert.equal(purchase6.companionSkinsV1.active,undefined);
assert.equal(applySkinPurchaseQuote(live,purchase6,models,q6),null);
assert.equal(confirmedSkinPurchase(live,{status:"confirmed",state:purchase6},q6),true);
for(const status of ["pending","conflict","duplicate","unavailable"])assert.equal(confirmedSkinPurchase(live,{status,state:purchase6},q6),false);
assert.equal(confirmedSkinPurchase(live,{status:"confirmed",state:wallet},q6),false);
assert.equal(confirmedSkinPurchase(live,{status:"confirmed",state:{...purchase6,coins:301}},q6),false);
console.log("SS6 exact quote, replay and confirmed receipt checks passed");

// SS7 preferences are a read-only projection of genuine ownership, never grants.
const state7={coins:300,companionSkinsV1:{version:1,active:"ice-wolf",purchases:{"ice-wolf":{paidGP:1200}}},bossVictories:{"frostpine-boss":true}};
const before7=JSON.stringify(state7),rows7=wardrobeRows(live,state7);
const summary7=skinCollectionSummary(rows7,"ice-wolf");
assert.equal(summary7.owned,3);assert.equal(summary7.equipped.id,"ice-wolf");
assert.equal(summary7.total,rows7.length);
assert.equal(summary7.tiers.find(t=>t.id==="rare").owned,1);
assert.equal(summary7.tiers.find(t=>t.id==="mythic").percent,null);
assert.equal(collectionPreferenceKey(null),null);assert.notEqual(collectionPreferenceKey("first"),collectionPreferenceKey("second"));
const dirty7={version:1,favourites:["ice-wolf","ice-wolf","skyborn-vanguard","__proto__"],recent:["ice-warrior","fake","ice-wolf"]};
const clean7=normalizeCollectionPreferences(rows7,dirty7);
assert.deepEqual(clean7,{version:1,favourites:["ice-wolf"],recent:["ice-warrior","ice-wolf"]});
assert.deepEqual(updateCollectionPreferences(rows7,clean7,"ice-wolf","favourite").favourites,[]);
assert.deepEqual(updateCollectionPreferences(rows7,clean7,"skyborn-vanguard","favourite"),clean7);
const fresh7=updateCollectionPreferences(rows7,clean7,"ice-wolf","acquired");
assert.deepEqual(fresh7.recent,["ice-wolf","ice-warrior"]);
assert.deepEqual(filterSkinCollection(rows7,fresh7,"recent").map(r=>r.id),["ice-wolf","ice-warrior"]);
assert.deepEqual(filterSkinCollection(rows7,fresh7,"favourites").map(r=>r.id),["ice-wolf"]);
assert.equal(JSON.stringify(state7),before7);
assert.equal(skinCollectionSummary([],null).percent,0);
console.log("SS7 collection totals, account preferences, stale IDs and read-only ownership passed");

assert.deepEqual(skinLinkTarget(live,"ice-warrior",null),{category:"all",skin:"ice-warrior",skill:"all"});
assert.deepEqual(skinLinkTarget(live,"unknown","Agility"),{category:"all",skin:null,skill:"Agility"});
assert.deepEqual(skinLinkTarget(live,"__proto__","fake"),{category:"shop",skin:null,skill:"all"});
assert.equal(skinForBoss(live,"frostpine-boss"),"ice-warrior");assert.equal(skinForBoss(live,"fake"),null);
console.log("SS9 validated read-only skin navigation targets passed");

// Lebanese Warrior: real source reconstruction, shop gate and native fail-closed selection.
const lwId="lebanese-warrior",lw=live.skins[lwId];
assert.equal(lw.status,"candidate");assert.equal(lw.rarity,"rare");assert.equal(shopPrice(live,lwId),1500);assert.equal(lw.companionSource.parts,12);
const lwBytes=await readSkinSource("assets/skins/source/"+lwId+".glb",lw.companionSource);
assert.equal(lwBytes.length,4541900);assert.equal(createHash("sha256").update(lwBytes).digest("hex"),"b3528d0d81bbd7fc83ca5bbee5ce0dc8ac4cca42ec5cf3c34063b24929f7f9d4");assert.equal(previewTriangles(lwBytes),109998);
const lwModels={schema:1,models:{[lwId]:{file:"skin-"+lwId+".glb",sha256:lw.companionSource.sha256,bytes:lwBytes.length,triangles:109998,yaw:0}}};
const lwWallet={coins:3000,xp:{Strength:100},other:{preserve:true}};
assert(canPreview(live,lwWallet,lwId,lwModels));assert.equal(purchaseSkin(live,lwWallet,lwId,null,1500),null);assert.equal(purchaseSkin(live,{...lwWallet,coins:1499},lwId,lwModels,1500),null);assert.equal(purchaseSkin(live,lwWallet,lwId,lwModels,1499),null);
const lwOwned=purchaseSkin(live,lwWallet,lwId,lwModels,1500);assert(lwOwned);assert.equal(lwOwned.coins,1500);assert.deepEqual(lwOwned.xp,lwWallet.xp);assert.deepEqual(lwOwned.other,lwWallet.other);assert(canDisplay(live,lwOwned,lwId,lwModels));assert.equal(purchaseSkin(live,lwOwned,lwId,lwModels,1500),null);assert.equal(localSelection(live,{skinsV1:{version:1,owned:[lwId],active:lwId}},lwId),null);
console.log("Lebanese Warrior exact preview source and purchase gates passed");
