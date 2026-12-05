extends RefCounted
const A=preload("res://game_case_art.gd")
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run() -> String:
	var s: Dictionary={"name":"vg10-performance-fixture"}
	s[P.FIELD]={C.RDR2:P.fresh(C.RDR2,s["name"],7,STAMP)}
	if P.case_earned(s,C.RDR2) or P.completed_count(s,C.RDR2)!=0: return "VG10 locked entitlement"
	if not P.append(s,C.RDR2,"ep2",STAMP) or not P.case_earned(s,C.RDR2) or P.completed_count(s,C.RDR2)!=1: return "VG10 receipt entitlement"
	if A.limit("front",true)!=512 or A.limit("back",true)!=512 or A.limit("spine",true)!=384 or A.limit("front",false)<1024: return "VG10 texture budgets"
	var shelf: Node3D=A.build(s,C.RDR2,true)
	var inspect: Node3D=A.build(s,C.RDR2,false)
	var valid: bool=shelf.get_node("MouldedShell").mesh==inspect.get_node("MouldedShell").mesh and shelf.get_node("FrontSleeve").material_override!=inspect.get_node("FrontSleeve").material_override
	for child in shelf.get_children():
		if child is GeometryInstance3D and child.name!="MouldedShell" and child.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: valid=false
	if shelf.find_children("*","Light3D",true,false).size()!=0 or shelf.find_children("*","SubViewport",true,false).size()!=0: valid=false
	A.release_inspection()
	valid=valid and A.materials.has("face:display:front") and not A.materials.has("face:inspect:front")
	shelf.free()
	inspect.free()
	return "" if valid else "VG10 resource sharing, texture tiers or display shadow budget"
