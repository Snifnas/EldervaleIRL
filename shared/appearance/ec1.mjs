// EC1: engine-neutral, read-only projection of the native item catalogue.
export function buildAppearance(c){
 const visible=new Set(["head","cape","neck","weapon","body","shield","hands","legs","ring","tool","feet","ammo"]);
 if(!c||!c.items||Array.isArray(c.items))throw Error("Expected native catalogue items dictionary");
 const items=Object.create(null), families=Object.create(null), meshes=Object.create(null), atlas=Object.create(null), counts=Object.create(null);
 const anchors={head:"head",cape:"upper_back",neck:"neck",weapon:"right_hand",body:"torso",shield:"left_forearm",hands:"hands",legs:"legs",ring:"finger",tool:"right_hand",feet:"feet",ammo:"quiver"};
 for(const name of Object.keys(c.items).sort()){
  const i=c.items[name];if(!name||i.n!==name||typeof i.slot!=="string")throw Error("Invalid canonical item "+name);
  const id="ev:item:"+encodeURIComponent(name),slot=i.slot,design=typeof i.design==="string"?i.design:"unspecified";
  const family=slot+":"+design, g=c.sourceGear?.[name], rect=c.itemIcons?.[name], custom=i.iconPath??i.icon??null;
  const mesh=g&&typeof g==="object"?{slot:g.slot,offset:g.offset,length:g.length,count:g.count,design:g.design}:null;
  if(mesh&&(!Number.isInteger(mesh.offset)||mesh.offset<0||!Number.isInteger(mesh.length)||mesh.length<=0))throw Error("Invalid source geometry "+name);
  const icon=Array.isArray(rect)&&rect.length===4&&rect.every(Number.isInteger)?{atlasRect:rect.slice()}:null;
  items[id]={legacyKey:name,slot,rarity:i.rarity??i.r??null,family,anchor:anchors[slot]??null,legacyIcon:icon,legacyGeometry:mesh,customIconHint:typeof custom==="string"?custom:null,artStatus:"unreviewed",assets:null};
  (families[family]??=[]).push(id);if(mesh)(meshes[mesh.slot+":"+mesh.offset+":"+mesh.length]??=[]).push(id);if(icon)(atlas[icon.atlasRect.join(",")]??=[]).push(id);
  counts[slot]=(counts[slot]??0)+1;
 }
 const shared=o=>Object.fromEntries(Object.entries(o).filter(([,v])=>v.length>1).sort((a,b)=>b[1].length-a[1].length||(a[0]<b[0]?-1:1)));
 const missingGeometry=Object.entries(items).filter(([,i])=>visible.has(i.slot)&&!i.legacyGeometry).map(([id])=>id);
 const missingAtlas=Object.entries(items).filter(([,i])=>!i.legacyIcon).map(([id])=>id);
 return {schemaVersion:1,sourceRevision:c.sourceRevision??null,identity:"canonical exact save key; preserve on rename using explicit future alias migration",coordinateContract:{units:"meters",handedness:"right",up:"+Y",forward:"+Z",rotation:"quaternion xyzw",attachment:"semantic anchor; adapter maps to actual rig; transforms pending"},items,audit:{total:Object.keys(items).length,counts,legacyGeometryCount:Object.keys(items).length-Object.values(items).filter(i=>!i.legacyGeometry).length,legacyAtlasCount:Object.keys(items).length-missingAtlas.length,sharedDesignFamilies:shared(families),sharedGeometryRanges:shared(meshes),sharedAtlasRects:shared(atlas),wearableWithoutSourceGeometry:missingGeometry,missingAtlas}};
}
