import assert from "node:assert/strict";
import {chromium,webkit} from "playwright";
for(const engine of [chromium,webkit]){
 const browser=await engine.launch({headless:true});
 try{
  const page=await browser.newPage({viewport:{width:390,height:844}});
  await page.goto("http://127.0.0.1:8765/",{waitUntil:"domcontentloaded"});
  await page.waitForFunction(()=>typeof window.irlSkinXp==="function");
  const result=await page.evaluate(async()=>{
   const c=await fetch("./shared/skins/catalog-v1.json").then(r=>r.json());
   const id="skyborn-vanguard",price=c.skins[id].unlock.priceGP;
   const equipped={companionSkinsV1:{version:1,active:id,purchases:{[id]:{paidGP:price}}}};
   const forged={companionSkinsV1:{version:1,active:id,purchases:{[id]:{paidGP:1}}}};
   const base={companionSkinsV1:{version:1,active:c.base,purchases:{}}};
   const sakura=c.skins["sakura-revolver"];
   const sakuraState={companionSkinsV1:{version:1,active:"sakura-revolver",purchases:{"sakura-revolver":{paidGP:sakura.unlock.priceGP}}}};
   return {
    agility:window.irlSkinXp(equipped,"Agility",800),
    prayer:window.irlSkinXp(equipped,"Prayer",100),
    other:window.irlSkinXp(equipped,"Magic",100),
    small:window.irlSkinXp(equipped,"Prayer",5),
    forged:window.irlSkinXp(forged,"Agility",800),
    base:window.irlSkinXp(base,"Agility",800),
    disabled:window.irlSkinXp(sakuraState,"Ranged",100),sakuraExpected:sakura.xpRewardEnabled?100+Math.floor(100*Math.round(sakura.xpBoosts.Ranged*100)/100):100
   };
  });
  assert.equal(result.agility.total,1000);
  assert.deepEqual(result.agility,{skinId:"skyborn-vanguard",base:800,bonus:200,total:1000});
  assert.equal(result.prayer.total,115);
  assert.equal(result.other.total,100);
  assert.equal(result.small.total,5);
  assert.equal(result.forged.total,800);
  assert.equal(result.base.total,800);
  assert.equal(result.disabled.total,result.sakuraExpected);
  console.log(engine.name(),"AI6 browser equipped-skin XP and entitlement gates passed");
 }finally{await browser.close()}
}
