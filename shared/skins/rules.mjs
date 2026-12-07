// SK1 pure projection and selection. Not wired to live save or combat yet.
export function isApproved(catalog,id){return typeof id==="string"&&catalog?.schema===1&&Object.hasOwn(catalog.skins??{},id)&&catalog.skins[id]?.id===id&&catalog.skins[id]?.status==="approved"}

export function skinView(catalog,state){const base=catalog?.base;if(!isApproved(catalog,base))return {owned:[],active:null};const raw=state?.skinsV1;const list=raw?.version===1&&Array.isArray(raw.owned)?raw.owned:[];const owned=[...new Set([base,...list.filter(id=>isApproved(catalog,id))])];return {owned,active:owned.includes(raw?.active)?raw.active:base}}

export function selectSkin(catalog,state,id,context){if(!state||typeof state!=="object"||Array.isArray(state)||context?.inCombat!==false||context?.dead!==false||context?.pendingSave!==false)return null;const view=skinView(catalog,state);if(!view.owned.includes(id))return null;const raw=state.skinsV1;if(raw!==undefined&&(raw===null||raw.version!==1||!Array.isArray(raw.owned)||raw.owned.some(x=>typeof x!=="string")))return null;return {...state,skinsV1:{...raw,version:1,owned:[...new Set([catalog.base,...(raw?.owned??[])])],active:id}}}

export function activeSkin(catalog,state){const {active}=skinView(catalog,state);return active===null?null:catalog.skins[active]}
