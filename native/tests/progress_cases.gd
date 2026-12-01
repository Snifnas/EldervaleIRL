extends RefCounted
const REDUCER=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("progress",[]).size()<9:
		return "Missing browser action-submit fixtures"
	for case in f["progress"]:
		var before: Dictionary=case["state"].duplicate(true)
		var command: Dictionary=case["command"]
		var actual: Dictionary=REDUCER.apply(c,before,command,case["stamp"],int(case["unix"]),float(case["roll"]),float(case["pick"]))
		if not actual.get("ok",false):
			return "Valid browser command rejected: "+str(command)+" "+str(actual)
		if not SAVE.same_json(before,case["state"]):
			return "Reducer mutated input"
		if not SAVE.same_json(actual["state"],case["expected"]):
			var keys: Dictionary={}
			for k in actual["state"]:
				keys[k]=true
			for k in case["expected"]:
				keys[k]=true
			for k in keys:
				if not SAVE.same_json(actual["state"].get(k),case["expected"].get(k)) or actual["state"].has(k)!=case["expected"].has(k):
					return "Action "+str(command)+" differs in "+str(k)+": actual "+str(actual["state"].get(k)).left(1000)+" expected "+str(case["expected"].get(k)).left(1000)
		if command["kind"] in ["daily","habit"] or (command["kind"]=="quest" and command["finish"]):
			if REDUCER.apply(c,actual["state"],command,case["stamp"],int(case["unix"])).get("ok",false):
				return "Duplicate completed action accepted"
		var wrong: Dictionary=command.duplicate(true)
		wrong["minutes"]=721
		if REDUCER.apply(c,before,wrong,case["stamp"],int(case["unix"])).get("ok",false):
			return "Impossible duration accepted"
		if command["kind"] in ["daily","habit"]:
			wrong=command.duplicate(true)
			wrong["day"]="2026-11-29"
			if REDUCER.apply(c,before,wrong,case["stamp"],int(case["unix"])).get("ok",false):
				return "Stale Lisbon day accepted"
		var unknown: Dictionary={"kind":"grant_xp","skill":"Magic","minutes":100}
		if REDUCER.apply(c,before,unknown,case["stamp"],int(case["unix"])).get("ok",false):
			return "Arbitrary skill XP accepted"
	return ""
