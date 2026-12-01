extends RefCounted
const M=preload("res://media_quest.gd")
const I=preload("res://media_investigation.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const STAMP="2026-12-01T12:00:00.000Z"

static func run(c: Dictionary) -> String:
	var initial: Dictionary=c["base"].duplicate(true)
	initial["name"]="nuninhooo"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var accepted: Dictionary=R.apply(c,initial,{"kind":"media_accept","route":M.ROUTE,"checkpoint":"s04e11"},STAMP,unix)
	if not accepted.get("ok"): return "I11.6 accept"
	var state: Dictionary=accepted["state"]
	var cards: Array=I.evidence(M.projection(state))
	if cards.size()!=27 or cards[-1]["id"]!="s04e11" or str(cards).contains("s04e13"): return "I11.6 evidence frontier"
	var empty: Dictionary=I.read(M.record(state),M.projection(state))
	if not empty["ok"] or not empty["notes"].is_empty(): return "I11.6 old save migration"
	var add: Dictionary={"kind":"media_theory_add","route":M.ROUTE,"title":"A working hypothesis","body":"I might be wrong.","confidence":2,"links":["s04e11"]}
	var future: Dictionary=add.duplicate(true)
	future["links"]=["s04e13"]
	if R.apply(c,state,future,STAMP,unix).get("ok"): return "I11.6 future link accepted"
	var too_long: Dictionary=add.duplicate(true)
	too_long["body"]="a".repeat(I.MAX_BODY+1)
	if R.apply(c,state,too_long,STAMP,unix).get("ok"): return "I11.6 oversized theory"
	var copy: Dictionary=state.duplicate(true)
	var added: Dictionary=R.apply(c,state,add,STAMP,unix)
	if not added.get("ok") or not S.same_json(state,copy): return "I11.6 add mutated input or failed"
	var next: Dictionary=added["state"]
	for key in ["xp","coins","log","actionCount","qp","milestones"]:
		if not S.same_json(state.get(key),next.get(key)): return "I11.6 theory granted reward"
	var first: Dictionary=I.read(M.record(next),M.projection(next))["notes"][0]
	if first["frontier"]!="s04e11" or first["revision"]!="1:1": return "I11.6 original context"
	var watched: Dictionary=R.apply(c,next,{"kind":"media_complete","route":M.ROUTE,"episode":"s04e13"},STAMP,unix)
	if not watched.get("ok"): return "I11.6 episode completion"
	next=watched["state"]
	cards=I.evidence(M.projection(next))
	if cards.size()!=28 or cards[-1]["id"]!="s04e13" or str(cards).contains("s04e16"): return "I11.6 evidence unlock"
	var edit: Dictionary={"kind":"media_theory_edit","route":M.ROUTE,"id":1,"revision":first["revision"],"title":"Revised","body":"New evidence, new theory.","confidence":1,"links":["s04e11","s04e13"]}
	var edited: Dictionary=R.apply(c,next,edit,STAMP,unix)
	if not edited.get("ok"): return "I11.6 edit failed"
	next=edited["state"]
	var saved: Dictionary=I.read(M.record(next),M.projection(next))["notes"][0]
	if saved["frontier"]!=first["frontier"] or saved["created"]!=first["created"] or saved["revision"]!="1:2" or saved["original"]["body"]!=add["body"] or saved["original"]["links"]!=add["links"]: return "I11.6 edit lost origin"
	if R.apply(c,next,edit,STAMP,unix).get("ok"): return "I11.6 stale edit accepted"
	var parsed: Variant=JSON.parse_string(S.browser_json(next))
	if not parsed is Dictionary or not I.read(M.record(parsed),M.projection(parsed))["ok"]: return "I11.6 serialization"
	var deleted: Dictionary=R.apply(c,next,{"kind":"media_theory_delete","route":M.ROUTE,"id":1,"revision":"1:2"},STAMP,unix)
	if not deleted.get("ok") or not I.read(M.record(deleted["state"]),M.projection(deleted["state"]))["notes"].is_empty(): return "I11.6 delete failed"
	return ""
