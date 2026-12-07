import {isApproved,skinView,selectSkin} from "./rules.mjs";
// Companion migration projection only. Never submits a cloud mutation.
export function migrateSkins(catalog,state){
 if(!state||typeof state!=="object"||Array.isArray(state)||!isApproved(catalog,catalog.base))return null;
 if(Object.hasOwn(state,"skinsV1")){
  const x=state.skinsV1;
  if(!x||x.version!==1||!Array.isArray(x.owned)||x.owned.some(id=>typeof id!=="string")||typeof x.active!=="string")return null;
  return structuredClone(state);
 }
 return {...structuredClone(state),skinsV1:{version:1,owned:[catalog.base],active:catalog.base}};
}
export function legacySidecarPreserved(before,after){
 if(Object.hasOwn(before,"skinsV1")!==Object.hasOwn(after,"skinsV1"))return false;
 const stable=v=>v===null||typeof v!=="object"?JSON.stringify(v):Array.isArray(v)?"["+v.map(stable).join(",")+"]":"{"+Object.keys(v).sort().map(k=>JSON.stringify(k)+":"+stable(v[k])).join(",")+"}";
 return stable(before.skinsV1)===stable(after.skinsV1);
}
export function publicSkinId(catalog,state){return skinView(catalog,state).active;}
