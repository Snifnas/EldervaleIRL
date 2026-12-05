extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const N=preload("res://wayfarer_chronicler.gd")
const STORY=preload("res://rdr2_story.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run(c: Dictionary) -> String:
	var before: Dictionary=c["base"].duplicate(true)
	before["name"]="vg-test"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var route: String=C.RDR2
	var started: Dictionary=R.apply(c,before,{"kind":"game_accept","route":route,"archived":1,"confirm_archive":true},STAMP,unix)
	if not started.get("ok"): return "VG4 resume"
	var state: Dictionary=started["state"]
	var v: Dictionary=P.projection(state,route)
	if not v["steps"][0].has("story") or v["steps"][1]["story"].has("recap") or v["steps"][2].has("story"): return "VG4 spoilers"
	if str(N.conversation(state)).contains("Micah's betrayal"): return "VG4 dialogue leak"
	var command: Dictionary={"kind":"game_checkpoint","route":route,"step":"ch2","marker":"fisher","xp":9999}
	var marked: Dictionary=R.apply(c,state,command,STAMP,unix)
	if not marked.get("ok"): return "VG4 mark"
	var next: Dictionary=marked["state"]
	for key in ["xp","coins","qp","log","inventory","actionCount"]:
		if not S.same_json(state.get(key),next.get(key)): return "VG4 reward leak "+key
	if R.apply(c,next,command,STAMP,unix).get("ok"): return "VG4 duplicate"
	if R.apply(c,next,{"kind":"game_checkpoint","route":route,"step":"ch3","marker":"south"},STAMP,unix).get("ok"): return "VG4 future"
	if R.apply(c,next,{"kind":"game_checkpoint","route":route,"step":"ch1","marker":"genesis"},STAMP,unix).get("ok"): return "VG4 archived"
	var second: Dictionary=R.apply(c,next,{"kind":"game_checkpoint","route":route,"step":"ch2","marker":"valentine"},STAMP,unix)
	if not second.get("ok"): return "VG4 flexible mission order"
	var forged: Dictionary=next.duplicate(true)
	forged["coins"]+=1
	if not S.prepare("fixture","revision",state,forged,c["skills"]).is_empty(): return "VG4 forged reward"
	var complete: Dictionary=R.apply(c,second["state"],{"kind":"game_complete","route":route,"step":"ch2"},STAMP,unix)
	if not complete.get("ok"): return "VG4 optional completion"
	var final: Dictionary=complete["state"]
	v=P.projection(final,route)
	if v["steps"][1]["checkpoints"].size()!=2 or not v["steps"][1]["story"].has("recap") or v["current"]["id"]!="ch3": return "VG4 retained history"
	var parsed: Variant=JSON.parse_string(S.browser_json(final))
	if not parsed is Dictionary or not P.valid(parsed,route): return "VG4 roundtrip"
	var altered: Dictionary=final.duplicate(true)
	altered[P.FIELD][route]["checkpoints"].pop_back()
	if not S.prepare("fixture","revision",final,altered,c["skills"]).is_empty(): return "VG4 erase history"
	var count: int=0
	for step in C.route(route)["steps"]:
		if STORY.covered(step["id"]).is_empty() or STORY.missions(step["id"]).is_empty(): return "VG4 catalogue incomplete"
		count+=STORY.missions(step["id"]).size()
	if count!=21: return "VG4 landmark count"
	return ""
