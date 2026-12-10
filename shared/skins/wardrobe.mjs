import {oracleEarned} from '../reading/oracle-progress.mjs';
import {isApproved,skinView,selectSkin} from "./rules.mjs";
// SS2 — canonical companion skin rarity presentation, independent of economy.
const rarityDefinition=(id,label,rank,color,background,symbol)=>Object.freeze({id,label,rank,color,background,symbol});
export const SKIN_RARITIES=Object.freeze([
 rarityDefinition("common","Common",1,"#C5CDCE","#2C3535","○"),
 rarityDefinition("uncommon","Uncommon",2,"#8EDBA0","#203A2A","◇"),
 rarityDefinition("rare","Rare",3,"#87BEFF","#20354C","◆"),
 rarityDefinition("epic","Epic",4,"#D0A1FF","#3C2A4D","✦"),
 rarityDefinition("legendary","Legendary",5,"#F5C779","#493820","✶"),
 rarityDefinition("mythic","Mythic",6,"#FF8EA3","#492832","✹")
]);
const rarityById=new Map(SKIN_RARITIES.map(r=>[r.id,r]));
const unknownRarity=rarityDefinition("unknown","Unclassified",0,"#C5CDCE","#2C3535","?");
export function isSkinRarity(id){return typeof id==="string"&&rarityById.has(id);}
export function skinRarity(id){return rarityById.get(id)??unknownRarity;}
export function validateSkinRarities(catalog){
 if(!catalog?.skins||typeof catalog.skins!=="object"||Array.isArray(catalog.skins))throw Error("Missing skin catalogue");
 for(const [id,row] of Object.entries(catalog.skins))if(!isSkinRarity(row?.rarity))throw Error("Invalid skin rarity: "+id);
 return true;
}
export function filterSortSkinRarities(rows,{rarity="all",order="catalogue"}={}){
 const result=rows.filter(r=>rarity==="all"||isSkinRarity(rarity)&&r.rarity===rarity);
 if(order==="highest"||order==="lowest")result.sort((a,b)=>{
  const ar=skinRarity(a.rarity).rank,br=skinRarity(b.rarity).rank;
  if(!ar||!br)return Number(!ar)-Number(!br);
  return order==="highest"?br-ar:ar-br;
 });
 return result;
}

// Pure read-only projection shared by companion preview and test fixtures.
export function wardrobeRows(catalog,state,filter="all"){
 const {owned,active:nativeActive}=skinView(catalog,state),active=equippedCompanionSkin(catalog,state)??nativeActive;
 return Object.keys(catalog?.skins??{}).filter(id=>isApproved(catalog,id)||catalog.skins[id]?.status==="candidate"&&catalog.skins[id]?.previewListed===true).map(id=>{
  const r=catalog.skins[id];return {id,status:r.status,name:r.name??id,rarity:skinRarity(r.rarity).id,owned:owned.includes(id)||hasShopSkin(catalog,state,id)||hasBossSkin(catalog,state,id)||hasOracleSkin(catalog,state,id),active:id===active,priceGP:shopPrice(catalog,id),salePaused:r.salePaused===true,combat:r.combat??{},boosts:r.boosts??{},xpBoosts:r.xpBoosts??{},xpRewardEnabled:r.xpRewardEnabled===true,perk:r.perk??null,unlock:r.unlock??{},preview:r.companionModel??null};
 }).filter(r=>filter==="all"||filter==="owned"&&r.owned||filter==="locked"&&!r.owned);
}
export function localSelection(catalog,state,id){return selectSkin(catalog,state,id,{inCombat:false,dead:false,pendingSave:false});}

// The generated preview manifest is display-only, never an entitlement.
export function validPreviewModel(id,entry){
 return typeof id==="string"&&/^[a-z0-9][a-z0-9-]*$/.test(id)&&!!entry&&entry.file==="skin-"+id+".glb"&&Number.isSafeInteger(entry.bytes)&&entry.bytes>20&&entry.bytes<=20*1024*1024&&/^[0-9a-f]{64}$/.test(entry.sha256||"")&&Number.isSafeInteger(entry.triangles)&&entry.triangles>0&&entry.triangles<=250000&&[0,90,180,270].includes(entry.yaw);
}
export function previewModel(models,id){const entry=models?.schema===1&&models.models&&Object.hasOwn(models.models,id)?models.models[id]:null;return validPreviewModel(id,entry)?entry:null;}
export function canPreview(catalog,state,id,models){
 return wardrobeRows(catalog,state,"all").some(r=>r.id===id)&&(id===catalog.base||!!previewModel(models,id));
}
export function canDisplay(catalog,state,id,models){
 return wardrobeRows(catalog,state,"owned").some(r=>r.id===id)&&canPreview(catalog,state,id,models);
}
export function displayedSkin(catalog,state,preference,models){
 const active=equippedCompanionSkin(catalog,state)??skinView(catalog,state).active;
 return canDisplay(catalog,state,preference,models)?preference:canDisplay(catalog,state,active,models)?active:canDisplay(catalog,state,catalog.base,models)?catalog.base:null;
}
export function appearanceKey(owner){
 return typeof owner==="string"&&owner.length>0&&owner.length<=256?"irl:companion-skin:v1:"+encodeURIComponent(owner):null;
}

// Companion cosmetic ledger is separate from native skinsV1, until native cutover.
export function shopPrice(catalog,id){
 if(typeof id!=="string"||!Object.hasOwn(catalog?.skins??{},id)||id===catalog.base)return null;
 const r=catalog.skins[id],p=r.unlock?.priceGP;
 return catalog.schema===1&&r.id===id&&r.companionShop===true&&r.unlock?.type==="shop"&&(isApproved(catalog,id)||r.status==="candidate"&&r.previewListed===true)&&Number.isSafeInteger(p)&&p>0&&p<=100000000?p:null;
}
function ledger(state){
 const l=state?.companionSkinsV1;
 if(l===undefined)return {version:1,purchases:{}};
 if(!l||l.version!==1||!l.purchases||typeof l.purchases!=="object"||Array.isArray(l.purchases))return null;
 for(const [id,p] of Object.entries(l.purchases))if(!/^[a-z0-9][a-z0-9-]*$/.test(id)||!p||!Number.isSafeInteger(p.paidGP)||p.paidGP<=0)return null;
 return l;
}
export function hasOracleSkin(catalog,state,id){const r=catalog?.skins?.[id];return id==='consummate-sage'&&r?.unlock?.type==='quest'&&r.unlock.id==='oracle-finale'&&oracleEarned(state,state?.name,300)}
export function hasBossSkin(catalog,state,id){
 const r=catalog?.skins?.[id];return id==="ice-warrior"&&r?.id===id&&r.previewListed===true&&r.unlock?.type==="boss"&&r.unlock.id==="frostpine-boss"&&state?.bossVictories?.[r.unlock.id]===true;
}
export function hasShopSkin(catalog,state,id){
 const l=ledger(state);const price=shopPrice(catalog,id);return price!==null&&!!l&&Object.hasOwn(l.purchases,id)&&l.purchases[id].paidGP===price;
}
export function purchaseSkin(catalog,state,id,models,expectedPrice){
 const price=shopPrice(catalog,id),l=ledger(state);
 if(price===null||catalog.skins[id]?.salePaused===true||price!==expectedPrice||!l||!canPreview(catalog,state,id,models)||Object.hasOwn(l.purchases,id)||skinView(catalog,state).owned.includes(id)||!Number.isFinite(state?.coins)||state.coins<price||state.coins>Number.MAX_SAFE_INTEGER)return null;
 return {...state,coins:state.coins-price,companionSkinsV1:{...l,purchases:{...l.purchases,[id]:{paidGP:price}}}};
}

// Display-only projection of native SK3 boost allowlist and caps. Keep aligned
// with native/skin_combat.gd and native/reward_gear.gd; never apply these to saves.
const boostInfo={hp:["Max HP",.10],defence:["Defence",.15],damage:["Damage",.15],precision:["Accuracy",.12],stamina:["Stamina",.15],guard:["Guard",.25],dodge:["Dodge",.20],ward:["Ward",.35],resist:["Resistance",.30],heal:["Healing",.15],heavy:["Heavy attacks",.15],special:["Special attacks",.15],riposte:["Riposte",.15],combo:["Combo",.15],break:["Guard break",.35],guardHeal:["Guard healing",.04]};
const perks={fortitude:["Fortitude",{guard:.12,ward:.10}],duelist:["Duelist",{riposte:.08}],relentless:["Relentless",{combo:.08}],swiftstep:["Swiftstep",{dodge:.10,stamina:.05}],shieldbreaker:["Shieldbreaker",{break:.20}],arcane_focus:["Arcane Focus",{precision:.06,resist:.10}],steadfast:["Steadfast",{guardHeal:.02}],frostbound:["Frostbound",{ward:.25,guard:.10}]};
// Exact existing skill IDs; no global or arbitrary reward multipliers.
const xpSkills=["Attack","Strength","Defence","Hitpoints","Ranged","Prayer","Magic","Cooking","Woodcutting","Fletching","Fishing","Firemaking","Crafting","Smithing","Mining","Herblore","Agility","Thieving","Slayer","Farming","Runecraft","Hunter","Construction","Sailing"];
export function skinBoostDetails(row){
 const direct=[],passive=[],raw=row?.boosts;
 const p=typeof row?.perk==="string"&&Object.hasOwn(perks,row.perk)?perks[row.perk]:null;
 const value=(n,cap)=>typeof n==="number"&&Number.isFinite(n)?Math.min(cap,Math.max(0,n)):0;
 const line=(key,label,n)=>({key,label,percent:Math.round(n*10000)/100});
 for(const [key,[label,cap]] of Object.entries(boostInfo)){
  const base=value(raw&&Object.hasOwn(raw,key)?raw[key]:null,cap);
  if(base>0)direct.push(line(key,label,base));
 }
 if(p)for(const [key,n] of Object.entries(p[1])){
  const [label,cap]=boostInfo[key],base=value(raw&&Object.hasOwn(raw,key)?raw[key]:null,cap);
  const added=value(n,cap-base);if(added>0)passive.push(line(key,label,added));
 }
 const xp=[];
 for(const skill of xpSkills){const n=value(row?.xpBoosts&&Object.hasOwn(row.xpBoosts,skill)?row.xpBoosts[skill]:null,.50);if(n>0)xp.push(line(skill,skill+" XP",n));}
 return {boosts:direct,xpBoosts:xp,perk:p?{name:p[0],effects:passive}:null,weapon:typeof row?.combat?.weapon==="string"?row.combat.weapon:null};
}

// Explicit account-scoped equip. Previewing a skin never changes reward authority.
export function equippedCompanionSkin(catalog,state){
 const l=ledger(state),id=l?.active;
 if(typeof id!=="string")return null;
 return id===catalog.base||hasShopSkin(catalog,state,id)||hasBossSkin(catalog,state,id)||hasOracleSkin(catalog,state,id)?id:null;
}
export function equipCompanionSkin(catalog,state,id,models){
 const l=ledger(state);
 if(!l||!canDisplay(catalog,state,id,models))return null;
 if(id!==catalog.base&&!hasShopSkin(catalog,state,id)&&!hasBossSkin(catalog,state,id)&&!hasOracleSkin(catalog,state,id))return null;
 if(l.active===id)return null;
 return {...state,companionSkinsV1:{...l,active:id}};
}

// SS3 read-only catalogue projection. Entitlements and transactions remain SK4 authority.
export function skinCatalogueRows(catalog,state,models,{owner=null,canBuy=false,active=null}={}){
 const coins=Number.isSafeInteger(state?.coins)&&state.coins>=0?state.coins:null;
 return wardrobeRows(catalog,state).map(row=>{
  const previewReady=row.id===catalog.base||!!previewModel(models,row.id);
  const acquisition=row.priceGP!==null?"shop":row.unlock.type==="starter"?"starter":row.unlock.type==="boss"?"boss":row.unlock.type==="quest"?"quest":"other";
  const equipped=row.owned&&row.id===active;
  const missingGP=row.priceGP!==null&&coins!==null?Math.max(0,row.priceGP-coins):null;
  const affordable=row.priceGP!==null&&!row.owned&&missingGP===0;
  let availability;
  if(equipped)availability="equipped";
  else if(row.owned)availability=previewReady?"owned":"owned-unavailable";
  else if(acquisition==="shop")availability=row.salePaused?"paused":!previewReady?"unavailable":!owner?"sign-in":!canBuy||coins===null?"sync-required":affordable?"purchasable":"unaffordable";
  else availability=acquisition==="boss"||acquisition==="quest"?"earnable":"locked";
  return {...row,previewReady,acquisition,equipped,missingGP,affordable,availability,details:skinBoostDetails(row)};
 });
}
export function filterSkinCatalogue(rows,{category="all",rarity="all",query="",skill="all",style="all",ownership="all",affordability="all",order="catalogue"}={}){
 const normalized=String(query??"").trim().toLowerCase().split(/\s+/).filter(Boolean);
 const result=filterSortSkinRarities(rows.filter(r=>{
  if(category==="shop"&&r.acquisition!=="shop"||category==="earnable"&&!["boss","quest"].includes(r.acquisition)||category==="owned"&&!r.owned||category==="locked"&&r.owned)return false;
  if(skill!=="all"&&(!r.xpRewardEnabled||!r.details.xpBoosts.some(x=>x.key===skill)))return false;
  if(style!=="all"&&r.combat.style!==style)return false;
  if(ownership==="owned"&&!r.owned||ownership==="unowned"&&r.owned)return false;
  if(affordability==="affordable"&&r.availability!=="purchasable"||affordability==="unaffordable"&&r.availability!=="unaffordable")return false;
  const hay=[r.name,r.rarity,r.combat.style,r.details.weapon,r.details.perk?.name,r.unlock.label,...r.details.xpBoosts.map(x=>x.label)].filter(Boolean).join(" ").toLowerCase();
  return normalized.every(word=>hay.includes(word));
 }),{rarity,order});
 if(order==="name")result.sort((a,b)=>a.name.localeCompare(b.name,"en"));
 if(order==="price-low"||order==="price-high")result.sort((a,b)=>{
  if(a.priceGP===null||b.priceGP===null)return Number(a.priceGP===null)-Number(b.priceGP===null);
  return order==="price-low"?a.priceGP-b.priceGP:b.priceGP-a.priceGP;
 });
 return result;
}

// SS4: content-addressed, same-origin portrait manifest; never grants ownership.
export function skinThumbnail(manifest,id,models,baseId){
 if(typeof id!=="string"||! /^[a-z0-9][a-z0-9-]*$/.test(id)||manifest?.schema!==1||!Object.hasOwn(manifest.thumbnails??{},id))return null;
 const r=manifest.thumbnails[id];
 if(!r||! /^[a-f0-9]{64}$/.test(r.sha256??"")||! /^[a-f0-9]{64}$/.test(r.sourceSha256??"")||r.file!=="skin-"+id+"-"+r.sha256.slice(0,12)+".webp"||r.width!==384||r.height!==384||!Number.isSafeInteger(r.bytes)||r.bytes<100||r.bytes>180000)return null;
 if(id!==baseId&&previewModel(models,id)?.sha256!==r.sourceSha256)return null;
 return r;
}

// SS5: read-only hypothetical modifiers, not server combat profiles or entitlement.
// XP uses the same whole-percent rounding and 50% ceiling as SK7 rewards.
export function skinInspection(row){
 if(!row)return null;
 const info=skinBoostDetails(row),round=n=>Math.round(n*100)/100;
 const combat=new Map();
 for(const x of info.boosts)combat.set(x.key,{...x,direct:x.percent,passive:0});
 for(const x of info.perk?.effects??[]){
  const p=combat.get(x.key)??{key:x.key,label:x.label,direct:0,passive:0};
  p.passive=x.percent;p.percent=round(p.direct+p.passive);combat.set(x.key,p);
 }
 const xp=info.xpBoosts.map(x=>({...x,listed:x.percent,percent:row.xpRewardEnabled===true?Math.min(50,Math.round(row.xpBoosts[x.key]*100)):0})).map(x=>({...x,exampleXP:100+x.percent}));
 return {id:row.id,name:row.name,rarity:skinRarity(row.rarity),style:row.combat?.style??null,weapon:info.weapon,shield:row.combat?.shield??null,perk:info.perk?.name??null,combat:[...combat.values()],xp};
}
export function compareSkins(candidate,equipped){
 const a=skinInspection(candidate),b=skinInspection(equipped);if(!a||!b)return null;
 const compare=(left,right)=>[...new Set([...left.map(x=>x.key),...right.map(x=>x.key)])].map(key=>{
  const x=left.find(x=>x.key===key),y=right.find(x=>x.key===key),selected=x?.percent??0,current=y?.percent??0;
  return {key,label:x?.label??y.label,selected,current,delta:Math.round((selected-current)*100)/100};
 });
 return {selected:a,equipped:b,same:a.id===b.id,combat:compare(a.combat,b.combat),xp:compare(a.xp,b.xp)};
}

// SS6: quote exact displayed balance; a fresh snapshot must still match it.
// Existing revision-guarded cloud transaction is the sole persistence authority.
export function skinPurchaseQuote(catalog,state,id,models){
 const price=shopPrice(catalog,id),balance=state?.coins;
 if(!Number.isSafeInteger(balance)||balance<0||price===null||!purchaseSkin(catalog,state,id,models,price))return null;
 return Object.freeze({id,price,balance,remaining:balance-price});
}
export function applySkinPurchaseQuote(catalog,fresh,models,quote){
 if(!quote||!Number.isSafeInteger(quote.balance)||fresh?.coins!==quote.balance||quote.remaining!==quote.balance-quote.price)return null;
 return purchaseSkin(catalog,fresh,quote.id,models,quote.price);
}
export function confirmedSkinPurchase(catalog,result,quote){
 return !!quote&&result?.status==="confirmed"&&result.state?.coins===quote.remaining&&shopPrice(catalog,quote.id)===quote.price&&hasShopSkin(catalog,result.state,quote.id);
}

// SS7: local presentation preferences only. Never consulted by entitlement,
// equip, purchase, XP or combat rules. Recent acquisition is device-observed,
// not fabricated from old purchase records that contain no timestamps.
export function collectionPreferenceKey(owner){
 return appearanceKey(owner)?.replace("companion-skin:v1:","skin-collection:v1:")??null;
}
export function normalizeCollectionPreferences(rows,raw){
 const owned=new Set(rows.filter(r=>r.owned).map(r=>r.id));
 const clean=v=>Array.isArray(v)?[...new Set(v.filter(x=>typeof x==="string"&&owned.has(x)))].slice(0,100):[];
 return {version:1,favourites:clean(raw?.version===1?raw.favourites:null),recent:clean(raw?.version===1?raw.recent:null)};
}
export function updateCollectionPreferences(rows,raw,id,action){
 const p=normalizeCollectionPreferences(rows,raw);
 if(!rows.some(r=>r.id===id&&r.owned))return p;
 if(action==="favourite")p.favourites=p.favourites.includes(id)?p.favourites.filter(x=>x!==id):[id,...p.favourites].slice(0,100);
 if(action==="acquired")p.recent=[id,...p.recent.filter(x=>x!==id)].slice(0,100);
 return p;
}
export function skinCollectionSummary(rows,equippedId){
 const owned=rows.filter(r=>r.owned),tiers=SKIN_RARITIES.map(t=>{
  const matching=rows.filter(r=>r.rarity===t.id),count=matching.filter(r=>r.owned).length;
  return {id:t.id,label:t.label,owned:count,total:matching.length,percent:matching.length?Math.round(count/matching.length*100):null};
 });
 return {owned:owned.length,total:rows.length,percent:rows.length?Math.round(owned.length/rows.length*100):0,equipped:owned.find(r=>r.id===equippedId)??null,tiers};
}
export function filterSkinCollection(rows,preferences,mode="all"){
 const p=normalizeCollectionPreferences(rows,preferences);
 if(mode==="favourites")return rows.filter(r=>r.owned&&p.favourites.includes(r.id));
 if(mode==="recent")return p.recent.map(id=>rows.find(r=>r.owned&&r.id===id)).filter(Boolean);
 return rows.slice();
}

// SS9: presentation-only targets, validated against listed skins and skills.
export function skinLinkTarget(catalog,skinId,skill){
 const rows=wardrobeRows(catalog,{});
 if(typeof skinId==="string"&&rows.some(r=>r.id===skinId))return {category:"all",skin:skinId,skill:"all"};
 if(typeof skill==="string"&&xpSkills.includes(skill))return {category:"all",skin:null,skill};
 return {category:"shop",skin:null,skill:"all"};
}
export function skinForBoss(catalog,bossId){
 return wardrobeRows(catalog,{}).find(r=>r.unlock.type==="boss"&&r.unlock.id===bossId)?.id??null;
}
