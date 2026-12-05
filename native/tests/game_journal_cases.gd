extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const R=preload("res://progress_commands.gd")
const Q=preload("res://quest_rules.gd")
const S=preload("res://save_contract.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run(c: Dictionary) -> String:
	var before: Dictionary=c["base"].duplicate(true)
	before["name"]="vg-test"
	before["trackedQuest"]=null
	before["followupQuest"]=null
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var id: String=C.RDR2
	var name: String=C.route(id)["quest"]
	var accepted: Dictionary=R.apply(c,before,{"kind":"game_accept","route":id,"archived":7,"confirm_archive":true},STAMP,unix)
	if not accepted.get("ok"): return "VG5 acceptance"
	var state: Dictionary=accepted["state"]
	if not Q.known(state,name) or Q.target(c,state)!=name: return "VG5 automatic tracking"
	var early: Dictionary={"kind":"game_review","route":id,"rating":9,"text":"fixture","revision":0}
	if R.apply(c,state,early,STAMP,unix).get("ok"): return "VG5 premature review"
	var cleared: Dictionary=R.apply(c,state,{"kind":"track","quest":name,"toggle":true},STAMP,unix)
	if not cleared.get("ok") or not Q.target(c,cleared["state"]).is_empty(): return "VG5 clear"
	var tracked: Dictionary=R.apply(c,cleared["state"],{"kind":"track","quest":name},STAMP,unix)
	if not tracked.get("ok") or Q.target(c,tracked["state"])!=name: return "VG5 re-track"
	var done: Dictionary=R.apply(c,tracked["state"],{"kind":"game_complete","route":id,"step":"ep2"},STAMP,unix)
	if not done.get("ok"): return "VG5 completion"
	state=done["state"]
	if not Q.target(c,state).is_empty() or not Q.known(state,name) or Q.trackable(c,state,name): return "VG5 completed tracker"
	var reviewed: Dictionary=R.apply(c,state,early,STAMP,unix)
	if not reviewed.get("ok"): return "VG5 review"
	var next: Dictionary=reviewed["state"]
	for key in ["xp","coins","qp","log","inventory","actionCount","trackedQuest"]:
		if not S.same_json(state.get(key),next.get(key)): return "VG5 review changed economy/tracker"
	if P.projection(next,id)["review"]["rating"]!=9: return "VG5 review projection"
	if R.apply(c,next,early,STAMP,unix).get("ok"): return "VG5 stale review"
	var edit: Dictionary=early.duplicate()
	edit["revision"]=1
	edit["rating"]=10
	var edited: Dictionary=R.apply(c,next,edit,STAMP,unix)
	if not edited.get("ok"): return "VG5 edit"
	var parsed: Variant=JSON.parse_string(S.browser_json(edited["state"]))
	if not parsed is Dictionary or not P.valid(parsed,id) or P.projection(parsed,id)["review"]["revision"]!=2: return "VG5 roundtrip"
	var forged: Dictionary=edited["state"].duplicate(true)
	forged["coins"]+=1
	if not S.prepare("fixture","revision",next,forged,c["skills"]).is_empty(): return "VG5 forged review reward"
	return ""
