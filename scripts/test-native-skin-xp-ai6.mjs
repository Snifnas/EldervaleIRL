import assert from "node:assert/strict";
import {readFile} from "node:fs/promises";
const read=async p=>readFile(new URL("../"+p,import.meta.url),"utf8");
const [combat,skin,rewards,commands,game,media,session,guard,migration,wardrobe,mobile,publisher]=await Promise.all([
 read("native/combat_rules.gd"),read("native/skin_combat.gd"),read("native/progress_rewards.gd"),read("native/progress_commands.gd"),
 read("native/game_quest.gd"),read("native/media_quest.gd"),read("native/combat_session.gd"),read("native/save_contract.gd"),
 read("native/skin_migration.gd"),read("native/skin_wardrobe.gd"),read("mobile-wardrobe-sk4.mjs"),read("scripts/publish-companion.mjs")
]);
assert.match(skin,/static func has_valid_equipped/);
assert.match(skin,/static func xp_award/);
assert.match(skin,/record\.get\("xpRewardEnabled"\)!=true/);
assert.match(skin,/SKINS\.is_approved\(catalogue,raw\["active"\]\)/);
assert.match(skin,/static func cap_xp_award/);
assert.match(combat,/SKIN_COMBAT\.has_valid_equipped\(native_skins,s\)/);
assert.match(rewards,/static func gain\([^)]*eligible: bool=false/);
assert.match(rewards,/SKIN_COMBAT\.xp_award/);
assert.match(rewards,/SKIN_COMBAT\.cap_xp_award/);
assert.match(rewards,/gain\(c,s,skill,int\(result\["xp"\]\),stamp,true,skin_catalogue\)/);
assert.match(rewards,/gain\(c,s,skill,xp,stamp,true,skin_catalogue\)/);
for(const [name,source] of [["progress_commands",commands],["game_quest",game],["media_quest",media]]){
 const calls=source.split("\n").filter(line=>line.includes("REWARD.gain("));
 assert(calls.length>0,name+" has no eligible XP path");
 for(const line of calls)assert.match(line,/REWARD\.gain\(.*,\s*true\s*,/,name+" has an implicit/non-eligible reward call: "+line);
}
assert.match(commands,/GAMES\.mutate\(c,s,command,stamp,skins\)/);
assert.match(commands,/MEDIA\.mutate\(c,s,command,stamp,skins\)/);
assert.match(game,/REWARD\.gain\(c,s,skill,int\(budget\["xp"\]\[skill\]\),stamp,true,skin_catalogue\)/);
assert.match(media,/REWARD\.gain\(c,s,SKILL,XP,stamp,true,skin_catalogue\)/);
assert.match(session,/RULES\.stats\(c,s,skin_fixture_catalogue\)/);
assert.doesNotMatch(session,/REWARD\.gain\(/,"Combat must not award IRL skill XP");
assert.match(guard,/if previous\.has\("skinsV1"\) != next\.has\("skinsV1"\) or not same_json\(previous\.get\("skinsV1"\),next\.get\("skinsV1"\)\): return \{\}/);
assert.match(migration,/ordinary save contract still blocks all sidecar changes/);
assert.match(wardrobe,/Listed skill XP bonuses are not enabled for rewards yet/);
assert.match(mobile,/row\.xpRewardEnabled/);
assert.match(publisher,/function gain\(k,n,eligible=false\)/);
assert.match(publisher,/gain\(k,xp,!!\(meta\.quest\|\|meta\.daily\)\)/);
assert.match(publisher,/gain\('Thieving',32,true\)/);
assert.match(publisher,/gain\(h\.skill,h\.xp,true\)/);
assert.match(publisher,/gain\(k,rewards\[k\],true\)/);
assert.doesNotMatch(publisher,/gain\('Thieving',32,false\)/);
console.log("AI6 native reward eligibility, native combat gate and companion callsite wiring passed");
