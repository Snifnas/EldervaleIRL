extends SceneTree
const SOURCE=preload("res://source_world.gd")
const CIVIC=preload("res://ae_civic_spaces.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE5: "+error)
		quit(1)
		return
	print("AE5_CIVIC_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var civic: RefCounted=world.get("civic")
	if civic==null or not civic.get("ready"): return "civic manifest unavailable"
	var areas: Array=civic.get("areas")
	# Individual sites may be omitted if the native survey finds a protected
	# footprint or steep ground; do not make room by moving content.
	if areas.size()<4 or float(civic.call("area_m2"))<24.0: return "insufficient validated pedestrian area"
	var ground: RefCounted=world.get("ground_art")
	var seen: Dictionary={}
	var total: float=0.0
	for area in areas:
		var p: Vector2=area.point
		var r: float=area.radius
		if seen.has(area.id): return "duplicate civic ID"
		seen[area.id]=true
		total+=PI*r*r
		if not civic.call("clear_area",world,p,r,false): return "invalid civic clearance"
		if not world.walkable(p) or world.gate(p)!="alderwick": return "court not accessible"
		if float(world.call("road_distance",p.x,p.y))>r-0.2: return "isolated court"
		var field: Color=ground.call("field_at",p)
		if field.r>0.35: return "civic court not painted into material field"
		if area.surface=="cobble" and field.g<0.7: return "cobble court material"
		for kind in ["grass","flowers"]:
			if not civic.call("suppress_nature",kind,p): return "pedestrian core clutter"
		for kind in ["oak","pine","birch","willow","sapling","rock","bush"]:
			if civic.call("suppress_nature",kind,p): return "protected artist vegetation removed"
		if civic.call("suppress_detail","grass",p)!=true: return "I4 clutter filter"
		for other in areas:
			if area.id!=other.id and p.distance_to(other.point)<r+float(other.radius): return "overlapping civic courts"
	if absf(total-float(civic.call("area_m2")))>0.001: return "court area accounting"
	# Check the actual ground detail planner in affected cells.
	var checked: Dictionary={}
	for area in areas:
		var cell:=Vector2i((area.point/float(world.get("chunk_size"))).floor())
		if checked.has(cell): continue
		checked[cell]=true
		for item in ground.call("plan",cell):
			if civic.call("suppress_detail",item.kind,item.point): return "civic detail exclusion bypassed"
	var second:=CIVIC.new()
	if not second.configure(world) or second.get("revision_key")!=civic.get("revision_key"): return "nondeterministic civic plan"
	for point in [Vector2(-110,32.5),Vector2(-80,0),Vector2(0,80),Vector2.INF]:
		if not civic.call("at",point).is_empty() or civic.call("suppress_nature","grass",point): return "unrelated terrain changed"
	# Legacy baseline protected positions remain exact: native-only additions
	# are permitted but the original quest/NPC/building records cannot move.
	var baseline: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/ae1_baseline_inventory.json"))
	var current: Dictionary=world.get("data")
	for key in ["rooms","people","questSites"]:
		for row in baseline.get(key,[]):
			var found: bool=false
			for now in current.get(key,[]):
				if now.get("id")==row.get("id") and now.get("q")==row.get("q") and now.get("x")==row.get("x") and now.get("z")==row.get("z"):
					found=true
					break
			if not found: return "legacy anchor moved: "+key+" "+str(row.get("id",row.get("q","")))
	print("AE5 validated ",areas.size()," courts, ",civic.call("area_m2")," m2; rejected ",civic.get("rejected"))
	return ""
