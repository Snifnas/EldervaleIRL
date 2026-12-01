extends RefCounted
const QUEST = preload("res://quest_rules.gd")
const GEAR = preload("res://reward_gear.gd")
const SAVE = preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("questGates",[]).size()!=4 or f.get("discovery",[]).size()<5 or f.get("bonuses",[]).size()!=3:
		return "Missing browser quest and reward oracles"
	for case in f["questGates"]:
		var s: Dictionary=case["state"]
		if QUEST.chapter(c,s)!=int(case["chapter"]):
			return "Lore chapter differs"
		for name in case["expected"]:
			var entry: Dictionary=QUEST.site(c,name)
			var actual: Array=[QUEST.known(s,name),QUEST.locked(c,s,name),QUEST.visible(c,s,entry),QUEST.active(c,s,entry),QUEST.trackable(c,s,name),QUEST.trackable(c,s,name,false)]
			if actual!=case["expected"][name]:
				return "Quest predicate differs: "+name+" "+str(actual)+" vs "+str(case["expected"][name])
	for case in f["discovery"]:
		var before: Dictionary=case["state"].duplicate(true)
		var actual: Dictionary=QUEST.discover(c,case["state"],case["name"],case["stamp"]) if case["command"]=="discover" else QUEST.track(c,case["state"],case["name"],case["toggle"])
		if not SAVE.same_json(actual,case["expected"]) or not SAVE.same_json(before,case["state"]):
			return "Quest discovery/tracking mutation differs: "+case["name"]
		if case["command"]=="discover" and not QUEST.discover(c,actual,case["name"],case["stamp"]).is_empty():
			return "Duplicate discovery accepted"
		if not QUEST.discover(c,before,"unknown quest", "fixture").is_empty():
			return "Unknown quest accepted"
	for case in f["bonuses"]:
		var s: Dictionary=case["state"]
		for k in case["expected"]:
			var e: Dictionary=case["expected"][k]
			var fx: Dictionary=GEAR.effects(c,s,GEAR.skill_gear(c,s,k),k)
			if absf(GEAR.bonus(c,s,k)-float(e["bonus"]))>0.00001 or GEAR.best_tool(c,s,k).get("n","")!=e["tool"]:
				return "Reward equipment/toolbelt differs: "+k+" "+str(GEAR.bonus(c,s,k))+" vs "+str(e)
			for key in ["xp","materials","clue"]:
				if absf(float(fx.get(key,0))-float(e["effects"].get(key,0)))>0.00001:
					return "Reward equipment effect differs: "+k+" "+key
	return ""
