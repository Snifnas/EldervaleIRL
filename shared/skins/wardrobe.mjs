import {isApproved,skinView,selectSkin} from "./rules.mjs";
// Pure read-only projection shared by companion preview and test fixtures.
export function wardrobeRows(catalog,state,filter="all"){
 const {owned,active}=skinView(catalog,state);
 return Object.keys(catalog?.skins??{}).filter(id=>isApproved(catalog,id)||catalog.skins[id]?.status==="candidate"&&catalog.skins[id]?.previewListed===true).map(id=>{
  const r=catalog.skins[id];return {id,status:r.status,name:r.name??id,rarity:r.rarity??"common",owned:owned.includes(id)||hasShopSkin(catalog,state,id),active:id===active,priceGP:shopPrice(catalog,id),combat:r.combat??{},boosts:r.boosts??{},perk:r.perk??null,unlock:r.unlock??{},preview:r.companionModel??null};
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
 const active=skinView(catalog,state).active;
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
export function hasShopSkin(catalog,state,id){
 const l=ledger(state);return shopPrice(catalog,id)!==null&&!!l&&Object.hasOwn(l.purchases,id);
}
export function purchaseSkin(catalog,state,id,models,expectedPrice){
 const price=shopPrice(catalog,id),l=ledger(state);
 if(price===null||price!==expectedPrice||!l||!canPreview(catalog,state,id,models)||hasShopSkin(catalog,state,id)||skinView(catalog,state).owned.includes(id)||!Number.isFinite(state?.coins)||state.coins<price||state.coins>Number.MAX_SAFE_INTEGER)return null;
 return {...state,coins:state.coins-price,companionSkinsV1:{...l,purchases:{...l.purchases,[id]:{paidGP:price}}}};
}
