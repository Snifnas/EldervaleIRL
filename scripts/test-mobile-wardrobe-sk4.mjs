import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {wardrobeRows,localSelection,canPreview,canDisplay,displayedSkin,appearanceKey,validPreviewModel,previewModel} from "../shared/skins/wardrobe.mjs";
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
