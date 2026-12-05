extends SceneTree
const SOURCE=preload("res://source_world.gd")
const EX=preload("res://ae10_exploration.gd")
const HF=preload("res://hf_artist_models.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE10: "+error)
		quit(1)
		return
	print("AE10_EXPLORATION_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var plan: RefCounted=world.get("annex_exploration")
	var records: Dictionary=plan.get("records")
	var infra: RefCounted=world.get("infrastructure")
	if not plan.get("ready") or records.size()!=preload("res://ae13_catalogue.gd").discovery_count(): return "site coverage "+str(plan.get("errors"))
	var initial: Dictionary=records.duplicate(true)
	if not plan.call("configure",world) or plan.get("records")!=initial: return "nondeterministic layout"
	records=plan.get("records")
	if plan.get("discovered").size()!=0: return "nonempty initial discovery state"
	if world.call("ae4_live_available"): return "live release enabled"
	for id in records:
		var row: Dictionary=records[id]
		var path: PackedVector2Array=row.route
		if not id.begins_with("ae10:") or row.props.size()!=2 or path.size()<2: return "invalid site record"
		if path[-1]!=row.point or not plan.call("route_safe",path,row.props): return "unsafe footpath"
		var road: Dictionary=infra.get("links").get(row.road,{})
		if road.is_empty() or road.kind!="road": return "invalid road"
		var on_road: bool=false
		for i in range(road.points.size()-1):
			if Geometry2D.get_closest_point_to_segment(path[0],road.points[i],road.points[i+1]).distance_to(path[0])<0.01: on_road=true
		if not on_road: return "disconnected footpath"
		if world.gate(row.point)!="" or world.walkable(row.point): return "legacy gate mutated"
		if not plan.call("nearest",row.point,{}).is_empty(): return "unloaded site interaction"
		for prop in row.props:
			if not plan.call("blocked",prop.point) or not infra.call("layer_pose","annex",prop.point).is_empty(): return "missing unloaded obstacle"
			if world.gate(prop.point)!="": return "obstacle leaked into legacy gates"
		var key: String="ae10_"+str(id)
		world.stream_at(row.point,true)
		var found: bool=false
		for job in world.get("queue").duplicate():
			if job.key!=key: continue
			world.call("_load_chunk",job)
			found=true
			break
		if not found and not world.get("loaded").has(key): return "missing stream job"
		var entry: Dictionary=world.get("loaded").get(key,{})
		if entry.is_empty(): return "failed artist load"
		var node: Node3D=entry.node
		if node.get_child_count()!=row.props.size() or node.get_meta("ae10_site")!=id: return "site art mismatch"
		for art in node.get_children():
			if not HF.valid_box(HF.bounds(art)): return "empty artist geometry"
		if plan.call("nearest",row.point,world.get("loaded")).get("id","")!=id: return "nearby interaction"
		if not plan.call("inspect",id) or not plan.call("inspect",id): return "local inspect"
		if not plan.get("discovered").has(id): return "local discovery missing"
		world.stream_at(Vector2.ZERO,true)
		if world.get("loaded").has(key): return "site eviction"
		if not plan.get("discovered").has(id): return "discovery lost on stream eviction"
	if plan.get("discovered").size()!=records.size() or plan.call("inspect","wayfarers-cache"): return "invalid discovery namespace"
	if plan.call("trails").size()!=records.size(): return "missing visible path"
	return ""
