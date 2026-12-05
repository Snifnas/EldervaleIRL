extends RefCounted
const REDUCER=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("progress",[]).size()<9:
		return "Missing browser action-submit fixtures"
	var gym_fixture: bool=false
	for case in f["progress"]:
		var before: Dictionary=case["state"].duplicate(true)
		var command: Dictionary=case["command"]
		if command.get("kind")=="habit" and command.get("id")=="gym-strength": gym_fixture=true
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
	if not gym_fixture: return "Missing confirmed browser gym-habit fixture"
	var glimpse_error: String=_glimpse_case(c,f["progress"][0]["state"])
	if not glimpse_error.is_empty(): return glimpse_error
	return _diagnostic_case(c,f["progress"][0]["state"])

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
	if not after.get("milestones",{}).has(g.milestone_id(1)): return "SU3 first milestone missing"
	var rec: Dictionary=after["habitCompletions"][g.ID]["2026-12-03"]
	if rec["minutes"]!=0 or rec["xp"]!=5 or rec["gp"]!=0 or not rec["untimed"]: return "SU1 bad receipt"
	if after["log"][0]["name"]!=g.NAME or after["log"][0]["m"]!=0: return "SU1 bad log"
	if REDUCER.apply(c,after,cmd,stamp,unix).get("reason")!="already_completed": return "SU1 duplicate accepted"
	var repeat_cmd: Dictionary=cmd.duplicate(true)
	repeat_cmd["receiptKey"]="2026-12-03#000000002"
	repeat_cmd["memory"]="Second moment"
	var repeated: Dictionary=REDUCER.apply(c,after,repeat_cmd,stamp,unix)
	if not repeated.get("ok"): return "Repeat sublime rejected"
	if repeated["state"]["xp"]["Prayer"]!=10 or g.count(repeated["state"])!=2: return "Repeat sublime reward/count"
	if REDUCER.apply(c,repeated["state"],repeat_cmd,stamp,unix).get("reason")!="already_completed": return "Repeat sublime replay accepted"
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
	var historic: Dictionary=s.duplicate(true)
	var old_days: Dictionary={}
	for i in range(1,7):
		var old_day: String="2026-11-%02d" % (i*2)
		old_days[old_day]={"t":old_day+"T10:00:00.000Z","minutes":0,"xp":5,"gp":0,"untimed":true}
	old_days["2026-02-30"]={"minutes":0,"xp":5,"gp":0,"untimed":true}
	historic["habitCompletions"]={g.ID:old_days}
	historic["milestones"]={}
	if g.count(historic)!=6 or g.lantern_earned(historic): return "SU3 invalid date counted or early lantern"
	var projected: Array=g.earned_milestones(historic)
	if projected.size()!=1 or projected[0]["t"]!="2026-11-02T10:00:00.000Z" or not historic["milestones"].is_empty(): return "SU3 retrospective projection failed"
	var seventh: Dictionary=REDUCER.apply(c,historic,{"kind":"habit","id":g.ID,"day":"2026-12-03"},stamp,unix)
	if not seventh.get("ok"): return "SU3 seventh claim rejected"
	var seven: Dictionary=seventh["state"]
	if not g.lantern_earned(seven) or g.count(seven)!=7 or seven["xp"]["Prayer"]!=5 or seven["coins"]!=historic["coins"]: return "SU3 milestone awarded extra currency or XP"
	if seven["milestones"][g.milestone_id(1)]["t"]!="2026-11-02T10:00:00.000Z" or seven["milestones"][g.milestone_id(7)]["t"]!=stamp: return "SU3 milestone date not original"
	if not g.record_milestones(seven,"2026-12-03").is_empty(): return "SU3 milestone replay"
	return ""

static func _diagnostic_case(source: Dictionary,fixture: Dictionary) -> String:
	var d=preload("res://diagnostic_habit.gd")
	var c: Dictionary=source.duplicate(true)
	preload("res://sublime_habit.gd").augment(c)
	var s: Dictionary=fixture.duplicate(true)
	s["name"]=d.OWNER
	s["xp"]["Magic"]=0
	s["habitCompletions"]={}
	var original: Dictionary=s.duplicate(true)
	var stamp: String="2026-12-03T12:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp.left(19)))
	var cmd: Dictionary={"kind":"habit","id":d.ID,"day":"2026-12-03"}
	var legacy: Dictionary=cmd.duplicate(true)
	legacy["clinical"]={"diagnosis":"  Example diagnosis  ","puzzleDone":true,"reviewDone":true}
	var bad: Dictionary=legacy.duplicate(true)
	bad["clinical"]["reviewDone"]=false
	if REDUCER.apply(c,s,bad,stamp,unix).get("reason")!="incomplete_clinical_review": return "DR1 partial review accepted"
	bad=legacy.duplicate(true)
	bad["clinical"]["diagnosis"]=" "
	if REDUCER.apply(c,s,bad,stamp,unix).get("ok"): return "DR1 blank diagnosis accepted"
	bad=cmd.duplicate(true)
	bad["day"]="2026-12-02"
	if REDUCER.apply(c,s,bad,stamp,unix).get("reason")!="day_changed": return "DR1 stale day accepted"
	var result: Dictionary=REDUCER.apply(c,s,cmd,stamp,unix)
	if not result.get("ok"): return "DR1 valid claim rejected: "+str(result)
	var after: Dictionary=result["state"]
	if not SAVE.same_json(s,original): return "DR1 reducer mutated input"
	if after["xp"]["Magic"]!=30 or after["coins"]!=s["coins"]: return "DR1 reward mismatch"
	var rec: Dictionary=after["habitCompletions"][d.ID]["2026-12-03"]
	if not d.valid_receipt(rec) or rec.has("diagnosis") or rec.has("puzzleDone"): return "DR2 quick receipt mismatch"
	var old_result: Dictionary=REDUCER.apply(c,s,legacy,stamp,unix)
	if not old_result.get("ok"): return "DR2 old client rejected"
	var old_record: Dictionary=old_result["state"]["habitCompletions"][d.ID]["2026-12-03"]
	if not d.valid_receipt(old_record) or old_record.get("diagnosis")!="Example diagnosis": return "DR2 old receipt mismatch"
	var tomorrow: Dictionary=cmd.duplicate(true)
	tomorrow["day"]="2026-12-04"
	var mixed: Dictionary=REDUCER.apply(c,old_result["state"],tomorrow,"2026-12-04T12:00:00.000Z",unix+86400)
	if not mixed.get("ok"): return "DR2 next day rejected"
	var mixed_state: Dictionary=mixed["state"]
	if mixed_state["xp"]["Magic"]!=60 or d.dates(mixed_state["habitCompletions"][d.ID]).size()!=2 or not SAVE.same_json(old_record,mixed_state["habitCompletions"][d.ID]["2026-12-03"]): return "DR2 old/new history or XP mismatch"
	if REDUCER.apply(c,old_result["state"],cmd,stamp,unix).get("reason")!="already_completed": return "DR2 old/new duplicate accepted"
	if not after.get("milestones",{}).has("habit:"+d.ID+":1"): return "DR1 milestone absent"
	if REDUCER.apply(c,after,cmd,stamp,unix).get("reason")!="already_completed": return "DR1 duplicate accepted"
	var repeat_cmd: Dictionary=cmd.duplicate(true)
	repeat_cmd["receiptKey"]="2026-12-03#000000002"
	var repeated: Dictionary=REDUCER.apply(c,after,repeat_cmd,stamp,unix)
	if not repeated.get("ok"): return "Repeat diagnostic rejected"
	if repeated["state"]["xp"]["Magic"]!=60 or d.dates(repeated["state"]["habitCompletions"][d.ID]).size()!=2: return "Repeat diagnostic reward/count"
	if REDUCER.apply(c,repeated["state"],repeat_cmd,stamp,unix).get("reason")!="already_completed": return "Repeat diagnostic replay accepted"
	var stranger: Dictionary=s.duplicate(true)
	stranger["name"]="another_adventurer"
	if REDUCER.apply(c,stranger,cmd,stamp,unix).get("reason")!="habit_unavailable": return "DR1 foreign account accepted"
	bad=cmd.duplicate(true)
	bad["minutes"]=30
	if REDUCER.apply(c,s,bad,stamp,unix).get("reason")!="invalid_minutes": return "DR1 fabricated time accepted"
	var note_cmd: Dictionary={"kind":"habit_note","id":d.ID,"day":"2026-12-03","memory":"  Clinical takeaway  "}
	if REDUCER.apply(c,s,note_cmd,stamp,unix).get("ok"): return "DR4 note before completion"
	var noted: Dictionary=REDUCER.apply(c,after,note_cmd,stamp,unix)
	if not noted.get("ok"): return "DR4 valid note rejected"
	var expected: Dictionary=after.duplicate(true)
	expected["habitCompletions"][d.ID]["2026-12-03"]["memory"]="Clinical takeaway"
	if not SAVE.same_json(noted["state"],expected): return "DR4 note modified unrelated progress"
	if REDUCER.apply(c,noted["state"],note_cmd,stamp,unix).get("ok"): return "DR4 note overwritten"
	if REDUCER.apply(c,after,note_cmd,"2026-12-04T12:00:00.000Z",unix+86400).get("ok"): return "DR4 stale day accepted"
	var invalid: Dictionary=note_cmd.duplicate(true)
	for value in [" ","x".repeat(121),"a\nb"]:
		invalid["memory"]=value
		if REDUCER.apply(c,after,invalid,stamp,unix).get("ok"): return "DR4 invalid note accepted"
	var legacy_note: Dictionary=REDUCER.apply(c,old_result["state"],note_cmd,stamp,unix)
	if not legacy_note.get("ok") or legacy_note["state"]["habitCompletions"][d.ID]["2026-12-03"].get("diagnosis")!="Example diagnosis": return "DR4 legacy diagnosis lost"
	var chronicle=preload("res://life_chronicle.gd")
	for row in chronicle.archive_rows([{"id":"habit:"+d.ID+":2026-12-03","detail":"Private note"}]):
		if row["detail"]!="Clinical review": return "DR4 private note leaked into archive"
	return ""
