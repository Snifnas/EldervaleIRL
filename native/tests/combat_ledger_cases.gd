extends RefCounted
const COMBAT=preload("res://combat_progress.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("combatLedger",[]).size()!=52: return "Missing combat ledger fixtures"
	for sample in f["combatLedger"]:
		var s: Dictionary=sample["before"].duplicate(true)
		var run: Dictionary=COMBAT.allocate(c,s,sample["site"],sample["mode"],int(sample["now"]))
		if not SAVE.same_json(run,sample["run"]) or not SAVE.same_json(s,sample["allocated"]): return "Encounter allocation differs "+str(sample["site"]["id"])
		var e: Dictionary=sample["enemy"].duplicate(true)
		var now: int=int(sample["now"])+12000
		var result: Dictionary=COMBAT.finish(c,s,e,run,now,0.1,0.1)
		if not SAVE.same_json(result,sample["result"]) or not SAVE.same_json(s,sample["expected"]):
			for k in sample["expected"]:
				if not SAVE.same_json(s.get(k),sample["expected"][k]): return "Combat persistence "+str(sample["site"]["id"])+" differs in "+k+": "+str(s.get(k)).left(1000)+" vs "+str(sample["expected"][k]).left(1000)
			return "Combat victory result differs "+str(sample["site"]["id"])
		if not SAVE.same_json(s["xp"],sample["before"]["xp"]): return "Virtual combat granted skill XP"
		if not COMBAT.finish(c,s,e,run,now,0.1,0.1).is_empty(): return "Duplicate victory accepted"
		var fresh: Dictionary=c["base"].duplicate(true)
		if e["def"]["boss"] and not COMBAT.allocate(c,fresh,sample["site"],sample["mode"],now).is_empty(): return "Boss gate bypassed"
	return ""
