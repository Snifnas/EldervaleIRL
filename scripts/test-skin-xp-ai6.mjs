import assert from "node:assert/strict";
import {readFile} from "node:fs/promises";
const html=await readFile(new URL("../dist/index.html",import.meta.url),"utf8");
for(const token of [
 "function gain(k,n,eligible=false)",
 "gain(k,xp,!!(meta.quest||meta.daily))",
 "gain('Thieving',32,true)",
 "gain(h.skill,h.xp,true)",
 "let before,earned=[],creditedXp=0,baseXp=0,skinBonusXp=0;",
 "creditedXp=gain(h.skill,h.xp,true);baseXp=",
 "gain(k,rewards[k],true)",
 "creditedXp:actualRewards",
 "skinBonusXp:skinBonuses",
 "skinBonusXp"
])assert(html.includes(token),"Built companion is missing "+token);
assert(!html.includes("gain('Thieving',32,false)"),"The Mentalist quest must be XP eligible");
console.log("AI6 built companion XP eligibility and receipts passed");
