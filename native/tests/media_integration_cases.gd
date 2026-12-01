extends RefCounted
const M=preload("res://media_quest.gd")
const Q=preload("res://quest_rules.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const C=preload("res://media_collectibles.gd")
const AUDIO=preload("res://archive_projector_audio.gd")
const STAMP="2026-12-01T12:00:00.000Z"

static func run(c: Dictionary) -> String:
	var initial: Dictionary=c["base"].duplicate(true)
	initial["name"]="nuninhooo"
	initial["trackedQuest"]=null
	initial["followupQuest"]=null
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var accepted: Dictionary=R.apply(c,initial,{"kind":"media_accept","route":M.ROUTE,"checkpoint":"s04e11"},STAMP,unix)
	if not accepted.get("ok"): return "I11.8 acceptance candidate"
	var state: Dictionary=accepted["state"]
	if Q.target(c,state)!=M.NAME or not Q.known(state,M.NAME): return "I11.8 automatic tracking"
	var clear: Dictionary=R.apply(c,state,{"kind":"track","quest":M.NAME,"toggle":true},STAMP,unix)
	if not clear.get("ok") or clear["state"].get("trackedQuest")!=null: return "I11.8 clear tracking"
	var tracked: Dictionary=R.apply(c,clear["state"],{"kind":"track","quest":M.NAME,"toggle":true},STAMP,unix)
	if not tracked.get("ok") or Q.target(c,tracked["state"])!=M.NAME: return "I11.8 explicit tracking"
	state=tracked["state"]
	var result: Dictionary=R.apply(c,state,{"kind":"media_complete","route":M.ROUTE,"episode":"s04e13"},STAMP,unix)
	if not result.get("ok"): return "I11.8 completion candidate"
	var next: Dictionary=result["state"]
	var draft: Dictionary=S.prepare("fixture","revision",state,next,c["skills"])
	if draft.is_empty(): return "I11.8 transport guard rejected completion"
	if S.classify(draft,{"owner":"fixture","revision":"revision2","state":next})!="already_applied": return "I11.8 lost acknowledgement recovery"
	if S.classify(draft,{"owner":"fixture","revision":"revision","state":state})!="retry_same_revision": return "I11.8 retry recovery"
	if not S.prepare("fixture","revision2",next,state,c["skills"]).is_empty(): return "I11.8 progress rollback accepted"
	var tampered: Dictionary=next.duplicate(true)
	tampered[M.FIELD][M.ROUTE]["viewed"][0]["id"]="s04e16"
	if not S.prepare("fixture","revision2",next,tampered,c["skills"]).is_empty(): return "I11.8 invalid episode accepted"
	tampered=next.duplicate(true)
	tampered[M.FIELD][M.ROUTE][C.PREF]={"mantle":true}
	if not S.prepare("fixture","revision2",next,tampered,c["skills"]).is_empty(): return "I11.8 locked preference accepted"
	var roundtrip: Variant=JSON.parse_string(S.browser_json(next))
	if not roundtrip is Dictionary or Q.target(c,roundtrip)!=M.NAME or not S.same_json(next,roundtrip): return "I11.8 save roundtrip"
	var count: int=0
	while not M.done(next):
		var current: Dictionary=M.projection(next)["current"]
		result=R.apply(c,next,{"kind":"media_complete","route":M.ROUTE,"episode":current["id"]},STAMP,unix)
		if not result.get("ok"): return "I11.8 full route candidate"
		next=result["state"]
		count+=1
		if count>72: return "I11.8 loop"
	if count!=44 or next.get("trackedQuest")==M.NAME or Q.trackable(c,next,M.NAME) or not C.trophy(next): return "I11.8 final tracking or exhibit"
	if AUDIO.stream()!=AUDIO.stream(): return "I11.8 projector audio cache"
	return ""
