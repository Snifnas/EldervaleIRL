extends RefCounted
const SESSION=preload("res://combat_session.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary) -> String:
	var before: Dictionary=c["base"].duplicate(true)
	for skill in before["xp"]: before["xp"][skill]=200000000
	var session: RefCounted=SESSION.new()
	if not session.call("start",c,before,"alderwick-0","story",1796040000000,"practice:0",1234): return "Tactical encounter unavailable"
	var steps: int=0
	while session.get("outcome")=="" and steps<20:
		if not session.call("turn","attack",1796040001000+steps*1000): return "Tactical action rejected"
		steps+=1
	if session.get("outcome")!="Victory": return "High-level fixture failed to win"
	var s: Dictionary=session.call("snapshot")
	if not SAVE.same_json(s["xp"],before["xp"]) or s["combatV56"]["ledger"].size()!=1 or before.has("combatV56"): return "Tactical isolation or victory failed"
	if session.call("turn","attack",1796040090000): return "Completed encounter accepted further input"
	var rematch: RefCounted=SESSION.new()
	if not rematch.call("start",c,s,"alderwick-0","story",1796040020000,"practice:1",1234): return "Rematch unavailable"
	steps=0
	while rematch.get("outcome")=="" and steps<20:
		rematch.call("turn","attack",1796040021000+steps*1000)
		steps+=1
	var next: Dictionary=rematch.call("snapshot")
	if rematch.get("outcome")!="Victory" or next["coins"]!=s["coins"] or not SAVE.same_json(next["inventory"],s["inventory"]): return "Rematch granted repeated loot"
	var sealed: RefCounted=SESSION.new()
	if sealed.call("start",c,before,"alderstone","normal",1796040000000,"practice:0",123): return "Locked boss opened"
	var unlocked: Dictionary=before.duplicate(true)
	unlocked["worldUnlocks"]={}
	for region in c["regions"]: unlocked["worldUnlocks"][region["id"]]=true
	var checked: int=0
	for site in c["combat"]["sites"]:
		var definition: Dictionary=preload("res://combat_rules.gd").definition(c,site["def"])
		if definition.is_empty() or definition.get("boss",false) or site.get("rare",false) or site.get("observe",false): continue
		var ordinary: RefCounted=SESSION.new()
		if not ordinary.call("start",c,unlocked,site["id"],"normal",1796040000000,"fixture",123): return "Ordinary creature incorrectly locked: "+str(site["id"])+" · "+str(ordinary.get("start_error"))
		checked+=1
	if checked<13: return "Ordinary creature coverage incomplete"
	var skins: Dictionary=preload("res://skin_rules.gd").load_catalog()
	var test: RefCounted=SESSION.new()
	if test.call("start_skin_fixture",c,before,"alderwick-0","story",1796040000000,"cloud:1",1234,skins): return "Skin fixture accepted cloud revision"
	if not test.call("start_skin_fixture",c,before,"alderwick-0","story",1796040000000,"skin-fixture:0",1234,skins): return "Skin fixture encounter unavailable"
	if test.get("stats").get("type")!="unarmed": return "Skin encounter not unarmed"
	steps=0
	while test.get("outcome")=="" and steps<20:
		if not test.call("turn","attack",1796040001000+steps*1000): return "Skin tactical action rejected"
		steps+=1
	if test.get("outcome")!="Victory": return "Skin fixture failed to win"
	if not test.call("snapshot").is_empty(): return "Skin fixture escaped into ordinary snapshot"
	var isolated: Dictionary=test.call("fixture_snapshot")
	if isolated.is_empty() or not SAVE.same_json(isolated["xp"],before["xp"]) or isolated["combatV56"]["ledger"].size()!=1 or before.has("combatV56"): return "Skin fixture isolation or victory failed"
	return ""
