// SK7: pure equipped-skin XP contract; no save mutation or localStorage authority.
export function equippedXpReward(c,s,k,n){
 const base=Number.isSafeInteger(n)&&n>=0?n:0;
 const neutral={skinId:null,base,bonus:0,total:base};
 const known=["Attack","Strength","Defence","Hitpoints","Ranged","Prayer","Magic","Cooking","Woodcutting","Fletching","Fishing","Firemaking","Crafting","Smithing","Mining","Herblore","Agility","Thieving","Slayer","Farming","Runecraft","Hunter","Construction","Sailing"];
 if(c?.schema!==1||!known.includes(k)||!base)return neutral;
 const ledger=s?.companionSkinsV1;
 const object=v=>!!v&&typeof v==="object"&&!Array.isArray(v);
 if(!object(ledger)||ledger.version!==1||!object(ledger.purchases))return neutral;
 const id=ledger.active;
 if(typeof id!=="string"||!Object.hasOwn(c.skins??{},id))return neutral;
 const r=c.skins[id];
 if(r?.id!==id||r.xpRewardEnabled!==true||!(r.status==="approved"||r.status==="candidate"&&r.previewListed===true))return neutral;
 const u=r.unlock;let owned=false;
 if(u?.type==="shop"&&r.companionShop===true&&Number.isSafeInteger(u.priceGP)&&u.priceGP>0&&Object.hasOwn(ledger.purchases,id))owned=ledger.purchases[id]?.paidGP===u.priceGP;
 if(u?.type==="boss"&&typeof u.id==="string"&&Object.hasOwn(s.bossVictories??{},u.id))owned=s.bossVictories[u.id]===true;
 if(!owned)return neutral;
 const rate=r.xpBoosts&&Object.hasOwn(r.xpBoosts,k)?r.xpBoosts[k]:null;
 if(typeof rate!=="number"||!Number.isFinite(rate)||rate<=0)return neutral;
 const pct=Math.min(50,Math.round(rate*100)),bonus=Math.floor(base*pct/100);
 return {skinId:id,base,bonus,total:base+bonus};
}
