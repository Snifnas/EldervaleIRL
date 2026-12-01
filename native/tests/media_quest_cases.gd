extends RefCounted
const M=preload("res://media_quest.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const NOTES=preload("res://media_recaps.gd")
const STAMP="2026-12-01T12:00:00.000Z"

static func run(c: Dictionary) -> String:
	var before: Dictionary=c["base"].duplicate(true)
	before["name"]="nuninhooo"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var accept: Dictionary={"kind":"media_accept","route":M.ROUTE,"checkpoint":"s04e11"}
	var snapshot: Dictionary=before.duplicate(true)
	var started: Dictionary=R.apply(c,before,accept,STAMP,unix)
	if not started.get("ok") or not S.same_json(before,snapshot): return "I11.5 accept failed or mutated input"
	var state: Dictionary=started["state"]
	if not S.same_json(before["xp"],state["xp"]) or before["coins"]!=state["coins"] or not S.same_json(before["log"],state["log"]): return "I11.5 retroactive reward"
	var view: Dictionary=M.projection(state)
	if view["current"]["id"]!="s04e13" or view["archived"]!=27: return "I11.5 owner checkpoint"
	if NOTES.skipped_before_current(view).size()!=1 or NOTES.skipped_before_current(view)[0]["id"]!="s04e12": return "I11.5 skipped notes frontier"
	if R.apply(c,state,accept,STAMP,unix).get("ok"): return "I11.5 duplicate acceptance"
	var other: Dictionary=before.duplicate(true)
	other["name"]="another"
	if R.apply(c,other,accept,STAMP,unix).get("ok"): return "I11.5 foreign checkpoint"
	var bad: Dictionary={"kind":"media_complete","route":M.ROUTE,"episode":"s04e16"}
	if R.apply(c,state,bad,STAMP,unix).get("ok"): return "I11.5 out-of-order completion"
	var command: Dictionary={"kind":"media_complete","route":M.ROUTE,"episode":"s04e13","minutes":720,"effort":3,"xp":999999}
	var completed: Dictionary=R.apply(c,state,command,STAMP,unix)
	if not completed.get("ok") or completed["reward"]["xp"]!=M.XP or completed["reward"]["gp"]!=M.GP: return "I11.5 fixed reward"
	var next: Dictionary=completed["state"]
	if next["coins"]-state["coins"]!=M.GP or next["xp"][M.SKILL]-state["xp"][M.SKILL]!=M.XP: return "I11.5 reward mismatch"
	if R.apply(c,next,command,STAMP,unix).get("ok"): return "I11.5 duplicate completion"
	var parsed: Variant=JSON.parse_string(S.browser_json(next))
	if not parsed is Dictionary or not M.valid_record(parsed) or M.projection(parsed)["current"]["id"]!="s04e16": return "I11.5 JSON roundtrip"
	var corrupt: Dictionary=next.duplicate(true)
	corrupt[M.FIELD][M.ROUTE]["owner"]="other"
	if M.valid_record(corrupt) or R.apply(c,corrupt,bad,STAMP,unix).get("ok"): return "I11.5 corrupt owner accepted"
	if str(M.projection(next)).contains("Cheap Burgundy"): return "I11.5 future objective leak"
	var remaining: int=0
	while not M.done(next):
		var current: Dictionary=M.projection(next)["current"]
		var follow: Dictionary=R.apply(c,next,{"kind":"media_complete","route":M.ROUTE,"episode":current["id"]},STAMP,unix)
		if not follow.get("ok"): return "I11.5 route traversal failed"
		next=follow["state"]
		remaining+=1
		if remaining>72: return "I11.5 infinite route"
	if remaining!=44 or not next.get("milestones",{}).has("media:"+M.ROUTE+":finished"): return "I11.5 final milestone"
	if R.apply(c,next,{"kind":"media_complete","route":M.ROUTE,"episode":"s07e13"},STAMP,unix).get("ok"): return "I11.5 repeated finale"
	return ""
