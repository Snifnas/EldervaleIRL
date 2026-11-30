extends RefCounted
const COMMAND=preload("res://progress_commands.gd")
const ECONOMY=preload("res://economy_commands.gd")
const GEAR=preload("res://reward_gear.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("economy",[]).size()<c.get("relics",{}).get("recipes",[]).size()+10:
		return "Incomplete economy oracle"
	for case in f["economy"]:
		var s: Dictionary=case["state"].duplicate(true)
		var actual: Dictionary=COMMAND.apply(c,s,case["command"],case["stamp"],int(case["unix"]))
		if not actual.get("ok",false):
			return "Rejected "+str(case["command"])+" "+str(actual)
		if not SAVE.same_json(s,case["state"]):
			return "Input mutation"
		if not SAVE.same_json(actual["state"],case["expected"]):
			var keys: Dictionary={}
			for k in actual["state"]: keys[k]=true
			for k in case["expected"]: keys[k]=true
			for k in keys:
				if not SAVE.same_json(actual["state"].get(k),case["expected"].get(k)) or actual["state"].has(k)!=case["expected"].has(k):
					return str(case["command"])+" differs in "+str(k)+": actual "+str(actual["state"].get(k)).left(1000)+" expected "+str(case["expected"].get(k)).left(1000)
		var next: Dictionary=actual["state"]
		if not SAVE.same_json(ECONOMY.visual(c,next),case["visual"]):
			return "Cosmetic gear differs "+str(case["command"])
		var fx: Dictionary=GEAR.effects(c,next,GEAR.equipped(c,next,next["equip"]),"")
		for key in GEAR.EFFECT_CAPS:
			if absf(float(fx.get(key,0))-float(case["effects"].get(key,0)))>0.00001:
				return "Effect differs "+key+" "+str(case["command"])
		for count in next["inventory"].values():
			if float(count)<0: return "Negative inventory"
		if not SAVE.same_json(next["xp"],s["xp"]):
			return "Virtual transaction granted skill XP"
		for invalid in [{"kind":"equip","item":"not real"},{"kind":"buy","merchant":"invalid","item":"Bronze sword"},{"kind":"craft","id":-1},{"kind":"socket","item":"Bronze sword","index":999,"rune":"invalid"},{"kind":"sell","item":"not real"}]:
			if COMMAND.apply(c,s,invalid,case["stamp"],int(case["unix"])).get("ok",false):
				return "Invalid command accepted "+str(invalid)
	return ""
