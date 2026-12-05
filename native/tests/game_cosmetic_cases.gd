extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const R=preload("res://progress_commands.gd")
const E=preload("res://economy_commands.gd")
const S=preload("res://save_contract.gd")
const G=preload("res://game_collectibles.gd")
const ART=preload("res://frontier_cosmetic_art.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run(c: Dictionary) -> String:
	var initial: Dictionary=c["base"].duplicate(true)
	initial["name"]="vg-test"
	var unix: int=int(Time.get_unix_time_from_datetime_string(STAMP))
	var route: String=C.RDR2
	var result: Dictionary=R.apply(c,initial,{"kind":"game_accept","route":route,"archived":1,"confirm_archive":true},STAMP,unix)
	if not result.get("ok"): return "VG6 accept"
	var state: Dictionary=result["state"]
	var cmd: Dictionary={"kind":"game_cosmetic","route":route,"id":"hat","enabled":true}
	if R.apply(c,state,cmd,STAMP,unix).get("ok"): return "VG6 early equip"
	for chapter in ["ch2","ch3","ch4","ch5","ch6"]:
		result=R.apply(c,state,{"kind":"game_complete","route":route,"step":chapter},STAMP,unix)
		if not result.get("ok"): return "VG6 progression "+chapter
		state=result["state"]
		for entry in G.entries(state,route):
			if entry["step"]!=chapter: continue
			cmd["id"]=entry["id"]
			var equipped: Dictionary=R.apply(c,state,cmd,STAMP,unix)
			if not equipped.get("ok"): return "VG6 equip "+chapter
			for key in ["xp","coins","qp","equip","inventory","collection","log","trackedQuest"]:
				if not S.same_json(state.get(key),equipped["state"].get(key)): return "VG6 changed stats "+key
			state=equipped["state"]
			if R.apply(c,state,cmd,STAMP,unix).get("ok"): return "VG6 duplicate"
	var visual: Dictionary=E.visual(c,state)
	if visual.get("head")!=G.HAT or visual.get("cape")!=G.MANTLE or not visual.get("_frontier_buckle"): return "VG6 overlay"
	var forged: Dictionary=state.duplicate(true)
	forged[P.FIELD][route]["cosmetics"]["hat"]=false
	forged[P.FIELD][route]["cosmetics"]["mantle"]=false
	if not S.prepare("fixture","revision",state,forged,c["skills"]).is_empty(): return "VG6 multi toggle"
	cmd["id"]="hat"
	cmd["enabled"]=false
	result=R.apply(c,state,cmd,STAMP,unix)
	if not result.get("ok") or E.visual(c,result["state"]).get("head")==G.HAT: return "VG6 restore underlying equipment"
	var archived: Dictionary=R.apply(c,initial,{"kind":"game_accept","route":route,"archived":6,"confirm_archive":true},STAMP,unix)
	if not archived.get("ok"): return "VG6 archived fixture"
	for entry in G.entries(archived["state"],route):
		if entry["earned"]: return "VG6 archived reward"
	var hat: Node3D=ART.hat()
	var buckle: Node3D=ART.buckle(PackedVector3Array(),false)
	var ok: bool=hat.get_child_count()==4 and buckle.get_child_count()==3
	hat.free()
	buckle.free()
	return "" if ok else "VG6 accessory geometry"
