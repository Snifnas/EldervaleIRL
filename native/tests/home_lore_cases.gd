extends RefCounted
const COMMAND=preload("res://progress_commands.gd")
const LORE=preload("res://lore_rules.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("home",[]).size()<29 or f.get("lore",[]).size()!=4: return "Missing cottage/chronicle fixtures"
	for case in f["home"]:
		var actual: Dictionary=COMMAND.apply(c,case["state"],case["command"],case["stamp"],int(case["unix"]))
		if not actual.get("ok",false): return "Rejected "+str(case["command"])+" "+str(actual)
		if not SAVE.same_json(actual["state"],case["expected"]):
			for k in case["expected"]:
				if not SAVE.same_json(actual["state"].get(k),case["expected"][k]): return str(case["command"])+" differs in "+k+": "+str(actual["state"].get(k)).left(1000)+" vs "+str(case["expected"][k]).left(1000)
			return "Extra fields in "+str(case["command"])
		if not SAVE.same_json(case["state"]["xp"],actual["state"]["xp"]): return "Virtual cottage/lore action granted XP"
	for case in f["lore"]:
		var s: Dictionary=case["state"]
		var ids: Array=[]
		for clue in LORE.evidence(c,s): ids.append(clue["id"])
		if ids!=case["evidence"]: return "Chronicle evidence mismatch: missing "+str(case["evidence"].filter(func(id: String): return id not in ids))+" extra "+str(ids.filter(func(id: String): return id not in case["evidence"]))
		for gate in case["investigations"]:
			if not SAVE.same_json(LORE.investigation(c,s,gate),case["investigations"][gate]): return "Investigation differs "+gate
		for i in range(case["reputation"].size()):
			if LORE.score(c,s,i)!=int(case["reputation"][i]): return "Faction score mismatch"
	var tavern=preload("res://tavern_rules.gd")
	var winter: Dictionary=tavern.schedule(int(Time.get_unix_time_from_datetime_string("2026-11-30T06:00:00")))
	if winter["visitors"]!=["oddments","original-3"] or winter["period"]!=1: return "Original Monday winter tavern rotation mismatch"
	var summer: Dictionary=tavern.schedule(int(Time.get_unix_time_from_datetime_string("2026-07-06T05:30:00")))
	if summer["visitors"]!=winter["visitors"] or summer["hour"]!=6: return "Lisbon summer tavern rotation mismatch"
	var home=preload("res://home_rules.gd")
	for case in f["home"]:
		if case["command"]["kind"]!="home_display": continue
		var actual: Array=home.displays(c,case["expected"])
		for row in actual:
			if not row["unlocked"] and not row["trophy"].is_empty(): return "Locked trophy mount visible"
			if row["id"]==case["command"]["id"] and not str(case["command"].get("value","")).is_empty() and row["trophy"].get("id")!=case["command"]["value"]: return "Earned display not resolved"
	var pages=preload("res://chronicle_pages.gd")
	for case in f["lore"]:
		var s: Dictionary=case["state"]
		var recovered: Array=case["evidence"]
		for row in pages.museum(c,s)+pages.letters(c,s):
			if row["id"] not in recovered: return "Chronicle view leaked unrecovered evidence"
		for act in pages.timeline(c,s):
			if not act["visible"] and (act["title"]!="Unrevealed" or not act["records"].is_empty()): return "Timeline leaked future act"
			for row in act["records"]:
				if row["id"] not in recovered: return "Timeline leaked unrecovered evidence"
	var fresh: Dictionary=f["lore"][0]["state"]
	if not pages.memory(c,fresh,"crown").is_empty(): return "Locked guardian memory leaked"
	var historical: Dictionary=fresh.duplicate(true)
	historical["milestones"]={"town:fixture":{"kind":"discovery"},"combat:alderstone":{"kind":"boss"}}
	if not LORE.town(historical,"fixture") or not preload("res://quest_rules.gd").boss(historical,"alderwick"): return "Legacy object-valued milestones rejected"
	var unix: int=1796040000
	var stamp: String=Time.get_datetime_string_from_unix_time(unix)+".000Z"
	for invalid in [{"kind":"home_claim"},{"kind":"home_purchase","id":"bed","tier":1},{"kind":"home_display","id":"first","value":"quest:fake"},{"kind":"lore_review","id":"crown"},{"kind":"lore_read","id":"secret"},{"kind":"lore_cipher","id":"fake","answer":"fake"},{"kind":"lore_ending","id":"fake","confirmed":true}]:
		if COMMAND.apply(c,fresh,invalid,stamp,unix).get("ok",false): return "Unauthorized cottage/lore command accepted: "+str(invalid)
	return ""
