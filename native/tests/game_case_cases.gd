extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const A=preload("res://game_case_art.gd")
const STAMP="2026-12-05T02:00:00.000Z"

static func run() -> String:
	var s: Dictionary={"name":"vg7-fixture"}
	var id: String=C.RDR2
	var locked: Node3D=A.build(s,id)
	var blocked: bool=locked.get_child_count()==0 and A.face_path(s,id,"front").is_empty()
	locked.free()
	if not blocked: return "VG7 locked case"
	s[P.FIELD]={id:P.fresh(id,"vg7-fixture",7,STAMP)}
	if not P.append(s,id,"ep2",STAMP) or not A.earned(s,id): return "VG7 entitlement"
	if A.face_path(s,id,"../front")!="" or not A.face_path(s,id,"front").begins_with("user://game-covers/"): return "VG7 local artwork path"
	var other: Dictionary=s.duplicate(true)
	other["name"]="another"
	if not A.owner_folder(other,id).is_empty(): return "VG7 owner isolation"
	var im:=Image.create(570,340,false,Image.FORMAT_RGB8)
	im.fill(Color.RED)
	var split: Dictionary=A.split_wrap(im)
	if split.size()!=3 or split["front"].get_width()!=270 or split["spine"].get_width()!=30 or split["back"].get_width()!=270: return "VG7 sleeve split"
	for face in A.FACE_NAMES:
		if not A.valid_image(split[face],face): return "VG7 sleeve ratio"
	if not A.split_wrap(Image.create(100,300,false,Image.FORMAT_RGB8)).is_empty(): return "VG7 invalid wrap"
	var mesh: ArrayMesh=A.shell_mesh()
	var bounds: AABB=mesh.get_aabb()
	if not bounds.size.is_equal_approx(A.dimensions()) or absf(bounds.position.y)>0.0001: return "VG7 real scale"
	var model: Node3D=A.build(s,id)
	var ok: bool=model.has_node("MouldedShell") and model.has_node("FrontSleeve") and model.has_node("SpineSleeve") and model.has_node("BackSleeve")
	model.free()
	return "" if ok else "VG7 geometry"
