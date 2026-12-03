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
	return _glimpse_case(c,f["progress"][0]["state"])

static func _glimpse_case(source: Dictionary,fixture: Dictionary) -> String:
	var g=preload("res://sublime_habit.gd")
	var c: Dictionary=source.duplicate(true)
	g.augment(c)
	g.augment(c)
	var assigned: int=0
	for habit in c["habits"]:
		if habit["id"]==g.ID: assigned+=1
	if assigned!=1: return "SU1 duplicate or absent definition"
	var s: Dictionary=fixture.duplicate(true)
	s["name"]=g.OWNER
	s["xp"]["Prayer"]=0
	s["habitCompletions"]={}
	var original: Dictionary=s.duplicate(true)
	var stamp: String="2026-12-03T12:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp.left(19)))
	var cmd: Dictionary={"kind":"habit","id":g.ID,"day":"2026-12-03"}
	var result: Dictionary=REDUCER.apply(c,s,cmd,stamp,unix)
	if not result.get("ok"): return "SU1 valid moment rejected: "+str(result)
	var after: Dictionary=result["state"]
	if not SAVE.same_json(s,original): return "SU1 mutated input"
	if after["xp"]["Prayer"]!=5 or after["coins"]!=s["coins"]: return "SU1 wrong reward"
	var rec: Dictionary=after["habitCompletions"][g.ID]["2026-12-03"]
	if rec["minutes"]!=0 or rec["xp"]!=5 or rec["gp"]!=0 or not rec["untimed"]: return "SU1 bad receipt"
	if after["log"][0]["name"]!=g.NAME or after["log"][0]["m"]!=0: return "SU1 bad log"
	if REDUCER.apply(c,after,cmd,stamp,unix).get("reason")!="already_completed": return "SU1 duplicate accepted"
	var wrong: Dictionary=cmd.duplicate(true)
	wrong["day"]="2026-12-02"
	if REDUCER.apply(c,s,wrong,stamp,unix).get("reason")!="day_changed": return "SU1 stale day accepted"
	wrong=cmd.duplicate(true)
	wrong["minutes"]=30
	if REDUCER.apply(c,s,wrong,stamp,unix).get("reason")!="invalid_minutes": return "SU1 fabricated time accepted"
	var stranger: Dictionary=s.duplicate(true)
	stranger["name"]="another_adventurer"
	if REDUCER.apply(c,stranger,cmd,stamp,unix).get("reason")!="habit_unavailable": return "SU1 unauthorized account accepted"
	cmd["day"]="2026-12-04"
	cmd["memory"]="  Light on the wall.  "
	var next: Dictionary=REDUCER.apply(c,after,cmd,"2026-12-04T12:00:00.000Z",unix+86400)
	if not next.get("ok") or next["state"]["xp"]["Prayer"]!=10: return "SU1 next day rejected"
	if rec.has("memory"): return "SU2 empty note persisted"
	var note_record: Dictionary=next["state"]["habitCompletions"][g.ID]["2026-12-04"]
	if note_record.get("memory")!="Light on the wall.": return "SU2 note not persisted or trimmed"
	if next["state"]["log"][0].has("memory"): return "SU2 note duplicated into rolling log"
	if REDUCER.apply(c,next["state"],cmd,"2026-12-04T12:00:00.000Z",unix+86400).get("reason")!="already_completed": return "SU2 duplicate note claim accepted"
	for bad in [42,"x".repeat(g.MAX_MEMORY+1),"first\nsecond","test\ttext"]:
		cmd["memory"]=bad
		if REDUCER.apply(c,after,cmd,"2026-12-04T12:00:00.000Z",unix+86400).get("reason")!="invalid_memory": return "SU2 invalid memory accepted"
	if not g.valid_memory("A luz · 雨") or not g.valid_memory("x".repeat(g.MAX_MEMORY)): return "SU2 valid memory rejected"
	var leap: int=g.month_index("2024-02-29")
	if leap<0 or g.month_length(leap)!=29 or g.month_index("2026-02-29")!=-1: return "SU2 leap calendar failed"
	if g.weekday_offset(g.month_index("2026-12-01"))!=1: return "SU2 weekday calendar failed"
	if g.month_prefix(g.month_index("2026-12-03")+1)!="2027-01": return "SU2 year rollover failed"
	if g.earliest_month({"2024-02-29":{},"bad":{}},g.month_index("2026-12-03"))!=leap: return "SU2 earliest date failed"
	return ""
