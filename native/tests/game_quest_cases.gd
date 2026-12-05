extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run(c: Dictionary) -> String:
	var before: Dictionary=c["base"].duplicate(true)
	before["name"]="vg-test"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var id: String=C.RDR2
	var accept: Dictionary={"kind":"game_accept","route":id}
	var original: Dictionary=before.duplicate(true)
	var started: Dictionary=R.apply(c,before,accept,STAMP,unix)
	if not started.get("ok") or not S.same_json(before,original): return "VG1 acceptance or input mutation"
	var state: Dictionary=started["state"]
	if not S.same_json(state["xp"],before["xp"]) or state["coins"]!=before["coins"] or state["qp"]!=before["qp"]: return "VG1 accept reward"
	if R.apply(c,state,accept,STAMP,unix).get("ok"): return "VG1 duplicate accept"
	if R.apply(c,before,{"kind":"game_accept","route":"fake"},STAMP,unix).get("ok"): return "VG1 unknown route"
	if R.apply(c,before,{"kind":"game_accept","route":id,"archived":3},STAMP,unix).get("ok"): return "VG1 unconfirmed archive"
	if R.apply(c,before,{"kind":"game_accept","route":id,"archived":8,"confirm_archive":true},STAMP,unix).get("ok"): return "VG1 archive-only case"
	var resumed: Dictionary=R.apply(c,before,{"kind":"game_accept","route":id,"archived":3,"confirm_archive":true},STAMP,unix)
	if not resumed.get("ok") or P.projection(resumed["state"],id)["current"]["id"]!="ch4" or not S.same_json(resumed["state"]["xp"],before["xp"]): return "VG1 resume"
	if P.case_earned(state,id) or P.projection(state,id)["steps"][1].has("label"): return "VG1 future projection"
	if R.apply(c,state,{"kind":"game_complete","route":id,"step":"ch2"},STAMP,unix).get("ok"): return "VG1 out-of-order"
	var corrupt: Dictionary=state.duplicate(true)
	corrupt[P.FIELD][id]["owner"]="other"
	if P.valid(corrupt,id): return "VG1 foreign owner"
	var total: int=0
	var gp: int=0
	var previous: Dictionary={}
	for i in range(8):
		var current: Dictionary=P.projection(state,id)["current"]
		var command: Dictionary={"kind":"game_complete","route":id,"step":current["id"],"xp":999999,"minutes":900,"effort":3}
		previous=state
		var result: Dictionary=R.apply(c,state,command,STAMP,unix)
		if not result.get("ok"): return "VG1 completion "+str(i)+": "+str(result)
		state=result["state"]
		total+=int(result["reward"]["xp"])
		gp+=int(result["reward"]["gp"])
		if R.apply(c,state,command,STAMP,unix).get("ok"): return "VG1 duplicate completion"
		if state["log"][0]["credited"]!=0: return "VG1 invented duration"
		if S.prepare("fixture","revision",previous,state,c["skills"]).is_empty(): return "VG1 save rejected"
		var parsed: Variant=JSON.parse_string(S.browser_json(state))
		if not parsed is Dictionary or not P.valid(parsed,id): return "VG1 JSON roundtrip"
		state=parsed
		if P.case_earned(state,id)!=(i==7): return "VG1 case entitlement"
	if total!=1800 or gp!=500 or state["qp"]-before["qp"]!=2: return "VG1 total budget"
	for pair in [["Ranged",900],["Agility",450],["Thieving",450]]:
		if state["xp"][pair[0]]-before["xp"][pair[0]]!=pair[1]: return "VG1 skill budget"
	var forged: Dictionary=state.duplicate(true)
	forged["coins"]+=1
	if not S.prepare("fixture","revision",previous,forged,c["skills"]).is_empty(): return "VG1 forged reward"
	var rewind: Dictionary=state.duplicate(true)
	rewind[P.FIELD][id]["completed"].pop_back()
	if not S.prepare("fixture","revision",state,rewind,c["skills"]).is_empty(): return "VG1 rewind"
	var edited: Dictionary=state.duplicate(true)
	edited[P.FIELD][id]["archived"]=1
	if not S.prepare("fixture","revision",state,edited,c["skills"]).is_empty(): return "VG1 archive rewrite"
	return ""
