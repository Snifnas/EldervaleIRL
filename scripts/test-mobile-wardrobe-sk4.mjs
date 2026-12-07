import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {wardrobeRows,localSelection,canPreview,canDisplay,displayedSkin,appearanceKey} from "../shared/skins/wardrobe.mjs";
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

cat.skins.sentinel.companionModel="assets/skins/sentinel.webp";
assert.equal(displayedSkin(cat,s,"sentinel"),"sentinel");
assert.equal(displayedSkin(cat,{},"sentinel"),cat.base);
assert.equal(displayedSkin(live,{skinsV1:{version:1,owned:["ice-wolf"],active:"ice-wolf"}},"ice-wolf"),live.base);
assert.equal(canDisplay(cat,s,"sentinel"),true);
assert.equal(canDisplay(cat,{},"sentinel"),false);
assert.equal(appearanceKey(null),null);
assert.notEqual(appearanceKey("owner-A"),appearanceKey("owner-B"));
assert.notEqual(appearanceKey("owner:A"),appearanceKey("owner%3AA"));
cat.skins.sentinel.companionModel="../bad.webp";
assert.equal(displayedSkin(cat,s,"sentinel"),cat.base);
assert.equal(s.skinsV1.active,cat.base);

assert.equal(canPreview(cat,{},cat.base),true);
assert.equal(canPreview(cat,s,"sentinel"),false); // rejected traversal path
cat.skins.sentinel.companionModel="assets/skins/sentinel.webp";
assert.equal(canPreview(cat,{},"sentinel"),true);
assert.equal(canDisplay(cat,{},"sentinel"),false);
cat.skins.candidate.companionModel="assets/skins/candidate.webp";
assert.equal(canPreview(cat,{},"candidate"),false); // not preview-listed
cat.skins.candidate.previewListed=true;
assert.equal(canPreview(cat,{},"candidate"),true);
assert.equal(canDisplay(cat,{skinsV1:{version:1,owned:["candidate"],active:"candidate"}},"candidate"),false);
assert.equal(displayedSkin(cat,{},"candidate"),cat.base);
assert.equal(canPreview(cat,{},"unknown"),false);
assert.equal(canPreview(cat,{},"__proto__"),false);
for(const invalid of ["https://example.com/a.webp","assets/skins/../bad.webp","assets/skins/test.webp?x","assets/skins/test.glb"]){
 cat.skins.candidate.companionModel=invalid;
 assert.equal(canPreview(cat,{},"candidate"),false);
}
console.log("SK4D locked preview, ownership isolation and asset paths passed");
