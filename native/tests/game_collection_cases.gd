extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const G=preload("res://game_collection.gd")
const A=preload("res://game_case_art.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run() -> String:
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	if not data is Dictionary: return "VG8 source world"
	var plan: Dictionary={}
	for room in data["rooms"]:
		if room["id"]=="player-home": plan=room["plans"][0]
	if plan.is_empty() or not G.clear_site(plan): return "VG8 shelf overlap"
	var obstructed: Dictionary=plan.duplicate(true)
	obstructed["blocks"].append({"x":G.CENTRE.x,"z":G.CENTRE.y,"w":0.5,"d":0.5})
	if G.clear_site(obstructed): return "VG8 shelf clearance"
	var s: Dictionary={"name":"vg8-fixture"}
	if not G.rows(s).is_empty(): return "VG8 unearned case"
	s[P.FIELD]={C.RDR2:P.fresh(C.RDR2,"vg8-fixture",7,STAMP)}
	if not P.append(s,C.RDR2,"ep2",STAMP): return "VG8 receipt"
	var rows: Array=G.rows(s)
	if rows.size()!=1 or rows[0]["gp"]!=150 or rows[0]["qp"]!=2: return "VG8 collection reward budget"
	var fixture: Array=[]
	for i in range(120): fixture.append({"id":str(i)})
	for spine in [false,true]:
		var fit: Dictionary=G.layout(fixture,spine)
		if fit["placed"].is_empty() or fit["overflow"].is_empty() or fit["placed"].size()+fit["overflow"].size()!=fixture.size(): return "VG8 shelf overflow"
		var span: float=A.DEPTH if spine else A.WIDTH
		for row in fit["placed"]:
			if absf(float(row["offset"]))+span*0.5>G.WIDTH*0.5-0.04: return "VG8 case exceeds shelf"
	var model: Node3D=G.build(rows,s)
	var ok: bool=model.has_node("RedDeadRedemption2Case")
	model.free()
	if not ok: return "VG8 missing case model"
	if A.SOURCE_URLS.size()!=2 or not A.default_path(C.RDR2,"front").begins_with("user://game-covers/defaults/"): return "VG8 artwork default"
	return ""
