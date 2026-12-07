import {isApproved,skinView,selectSkin} from "./rules.mjs";
// Pure read-only projection shared by companion preview and test fixtures.
export function wardrobeRows(catalog,state,filter="all"){
 const {owned,active}=skinView(catalog,state);
 return Object.keys(catalog?.skins??{}).filter(id=>isApproved(catalog,id)||catalog.skins[id]?.status==="candidate"&&catalog.skins[id]?.previewListed===true).map(id=>{
  const r=catalog.skins[id];return {id,status:r.status,name:r.name??id,rarity:r.rarity??"common",owned:owned.includes(id),active:id===active,combat:r.combat??{},boosts:r.boosts??{},perk:r.perk??null,unlock:r.unlock??{},preview:r.companionModel??null};
 }).filter(r=>filter==="all"||filter==="owned"&&r.owned||filter==="locked"&&!r.owned);
}
export function localSelection(catalog,state,id){return selectSkin(catalog,state,id,{inCombat:false,dead:false,pendingSave:false});}

// Public preview access is independent of ownership.
export function canPreview(catalog,state,id){
 const row=wardrobeRows(catalog,state,"all").find(r=>r.id===id);
 return !!row&&(id===catalog.base||typeof row.preview==="string"&&/^assets\/skins\/[a-z0-9-]+\.webp$/.test(row.preview));
}
// Device-local display preference only; never a source of ownership or combat state.
export function canDisplay(catalog,state,id){
 return wardrobeRows(catalog,state,"owned").some(r=>r.id===id)&&canPreview(catalog,state,id);
}
export function displayedSkin(catalog,state,preference){
 const active=skinView(catalog,state).active;
 return canDisplay(catalog,state,preference)?preference:canDisplay(catalog,state,active)?active:canDisplay(catalog,state,catalog.base)?catalog.base:null;
}
export function appearanceKey(owner){
 return typeof owner==="string"&&owner.length>0&&owner.length<=256?"irl:companion-skin:v1:"+encodeURIComponent(owner):null;
}
