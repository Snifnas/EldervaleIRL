extends RefCounted
const M=preload("res://media_quest.gd")
const C=preload("res://media_collectibles.gd")
const ART=preload("res://media_collectible_art.gd")
const R=preload("res://progress_commands.gd")
const S=preload("res://save_contract.gd")
const E=preload("res://economy_commands.gd")
const HOME=preload("res://home_rules.gd")
const STAMP="2026-12-01T12:00:00.000Z"

static func run(c: Dictionary) -> String:
	var initial: Dictionary=c["base"].duplicate(true)
	initial["name"]="nuninhooo"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var accepted: Dictionary=R.apply(c,initial,{"kind":"media_accept","route":M.ROUTE,"checkpoint":"s04e11"},STAMP,unix)
	if not accepted.get("ok"): return "I11.7 accept failed"
	var state: Dictionary=accepted["state"]
	if not C.earned_chapters(state).is_empty() or C.trophy(state): return "I11.7 archived reward"
	var toggle: Dictionary={"kind":"media_cosmetic","route":M.ROUTE,"id":"timepiece","enabled":true}
	if R.apply(c,state,toggle,STAMP,unix).get("ok"): return "I11.7 locked cosmetic"
	while not M.done(state):
		var current: Dictionary=M.projection(state)["current"]
		var next: Dictionary=R.apply(c,state,{"kind":"media_complete","route":M.ROUTE,"episode":current["id"]},STAMP,unix)
		if not next.get("ok"): return "I11.7 progression failure"
		state=next["state"]
		if C.earned_chapters(state).has(4) and not C.active(state,"timepiece"):
			var equipped: Dictionary=R.apply(c,state,toggle,STAMP,unix)
			if not equipped.get("ok"): return "I11.7 unlocked cosmetic failed"
			for field in ["xp","coins","equip","inventory","collection","log"]:
				if not S.same_json(state.get(field),equipped["state"].get(field)): return "I11.7 cosmetic changed stats or inventory"
			state=equipped["state"]
			if not E.visual(c,state).get("_media_watch",false): return "I11.7 visual watch missing"
	if C.earned_chapters(state)!=[4,5,6,7] or C.earned(state).size()!=3 or not C.trophy(state): return "I11.7 final entitlements"
	for id in ["lens","mantle"]:
		var equipped: Dictionary=R.apply(c,state,{"kind":"media_cosmetic","route":M.ROUTE,"id":id,"enabled":true},STAMP,unix)
		if not equipped.get("ok"): return "I11.7 final cosmetic equip"
		state=equipped["state"]
	var visual: Dictionary=E.visual(c,state)
	if visual.get("head")!=C.LENS or visual.get("cape")!=C.MANTLE: return "I11.7 cosmetic override"
	state["home"]={"claimed":true}
	if HOME.media_exhibit(c,state).is_empty(): return "I11.7 projector not derived"
	var parsed: Variant=JSON.parse_string(S.browser_json(state))
	if not parsed is Dictionary or not C.trophy(parsed) or not C.active(parsed,"lens"): return "I11.7 save roundtrip"
	var forged: Dictionary=initial.duplicate(true)
	forged[C.FIELD]={C.ROUTE:state[C.FIELD][C.ROUTE].duplicate(true)}
	forged["name"]="different"
	if C.trophy(forged) or not C.earned(forged).is_empty(): return "I11.7 cross-account entitlement"
	var removed: Dictionary=R.apply(c,state,{"kind":"media_cosmetic","route":M.ROUTE,"id":"lens","enabled":false},STAMP,unix)
	if not removed.get("ok") or C.active(removed["state"],"lens") or E.visual(c,removed["state"]).get("head")==C.LENS: return "I11.7 cosmetic removal"
	var model: Node3D=ART.projector()
	var lens: Node3D=ART.monocle(1.0,1.0)
	var canister: Node3D=ART.canister(4)
	var good: bool=model.get_child_count()>20 and lens.get_child_count()==2 and canister.get_child_count()==4
	model.free()
	lens.free()
	canister.free()
	if not good: return "I11.7 collectible model construction"
	return ""
