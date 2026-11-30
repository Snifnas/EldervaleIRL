extends RefCounted
const COMBAT=preload("res://combat_rules.gd")
const SAVE=preload("res://save_contract.gd")

static func equal(a: Variant,b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int): return absf(float(a)-float(b))<0.000001
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size(): return false
		for k in a:
			if not b.has(k) or not equal(a[k],b[k]): return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size(): return false
		for i in range(a.size()):
			if not equal(a[i],b[i]): return false
		return true
	return a==b

static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("combat",[]).size()!=455 or f.get("combatStats",[]).size()!=2: return "Missing combat fixtures"
	for sample in f["combatStats"]:
		var actual: Dictionary=COMBAT.stats(c,sample["state"])
		for key in sample["stats"]:
			if key=="fx": continue
			if not equal(actual.get(key),sample["stats"][key]): return "Combat stat "+key+" "+str(actual.get(key))+" vs "+str(sample["stats"][key])
	var stats: Dictionary=f["combatStats"][0]["stats"]
	for sample in f["combat"]:
		var initial: Dictionary=sample["initial"]
		var e: Dictionary=COMBAT.new_enemy(initial["def"],initial["mode"],initial["rare"])
		e["x"]=0;e["z"]=0
		if not equal(e,initial): return "Enemy initialization differs "+str(initial["def"]["id"])
		for round_data in sample["rounds"]:
			e=round_data["before"].duplicate(true)
			var a: Dictionary=COMBAT.begin(c,e,Vector2.ZERO)
			if not equal(a,round_data["a"]): return "Intent differs "+str(initial["def"]["id"])+" "+str(a)
			var hit: Dictionary=COMBAT.strike(e,stats,round_data["action"],0.1,0.5)
			if not equal(hit,round_data["hit"]) or not equal(e,round_data["afterStrike"]): return "Strike differs "+str(initial["def"]["id"])+" "+str(round_data["action"])
			if e["state"]=="windup":
				var p: Dictionary=round_data["p"]
				var impact: Dictionary=COMBAT.resolve(e,stats,Vector2(p["x"],p["z"]),round_data["guard"],round_data["prayer"],round_data["dodge"])
				if not equal(impact,round_data["impact"]): return "Incoming damage differs "+str(initial["def"]["id"])
			if not equal(e,round_data["after"]): return "Combat transition differs "+str(initial["def"]["id"])
	return ""
