extends RefCounted
const S=preload("res://wayfarer_site.gd")
const A=preload("res://lantern_archive_site.gd")

static func allowed(plan: Dictionary,p: Vector2) -> bool:
	if absf(p.x)>float(plan["w"])*0.5-0.38 or absf(p.y)>float(plan["d"])*0.5-0.38: return false
	for b in plan["blocks"]:
		if absf(p.x-float(b["x"]))<float(b["w"])*0.5+0.18 and absf(p.y-float(b["z"]))<float(b["d"])*0.5+0.18: return false
	return true

static func run() -> String:
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	if not data is Dictionary or not A.install(data): return "VG3 source map"
	var count: int=data["rooms"].size()
	if not S.install(data) or S.install(data) or data["rooms"].size()!=count+1: return "VG3 plot/duplicate"
	var room: Dictionary=data["rooms"][-1]
	if Vector2(room["x"],room["z"]+room["d"]*0.5+0.6).distance_to(S.DOOR)>0.001: return "VG3 door mismatch"
	if not S.exclude_nature(S.CENTRE) or not S.exclude_nature(S.DOOR) or S.exclude_nature(Vector2(50,50)): return "VG3 nature exclusion"
	var plan: Dictionary=room["plans"][0]
	var spawn:=Vector2(plan["spawn"]["x"],plan["spawn"]["z"])
	var npc:=Vector2(plan["npc"]["x"],plan["npc"]["z"])
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-25,-20,51,41)
	grid.cell_size=Vector2(0.2,0.2)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(-25,26):
		for z in range(-20,21):
			if not allowed(plan,Vector2(x,z)*0.2): grid.set_point_solid(Vector2i(x,z))
	var targets: Array=[npc]
	for spot in plan["spots"]: targets.append(Vector2(spot["x"],spot["z"]))
	for target in targets:
		var start:=Vector2i(roundi(spawn.x*5),roundi(spawn.y*5))
		var goal:=Vector2i(roundi(target.x*5),roundi(target.y*5))
		if not allowed(plan,target) or grid.get_id_path(start,goal).is_empty(): return "VG3 inaccessible interior anchor "+str(target)
	return ""
