extends SceneTree
const SOURCE=preload("res://source_world.gd")
const POP=preload("res://ae9_population.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE9: "+error)
		quit(1)
		return
	print("AE9_POPULATION_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var pop:=POP.new()
	var again:=POP.new()
	world.add_child(pop)
	world.add_child(again)
	if not pop.configure(world): return "configuration failed "+str(pop.errors)
	if pop.records.size()!=preload("res://ae13_catalogue.gd").resident_count(): return "missing resident "+str(pop.errors)
	if not again.configure(world) or again.records!=pop.records: return "nondeterministic residents"
	var districts: Dictionary={}
	for id in pop.records:
		var row: Dictionary=pop.records[id]
		if not id.begins_with("ae9:") or row.data.id!=id or row.data.has("quest"): return "unstable ID or quest mutation"
		if world.get("annex_buildings").call("room_record",row.building).is_empty(): return "invalid building assignment"
		districts[row.district]=true
		if not pop.nearby(row.home,1.0).has(id): return "spatial index missing resident"
		if pop.nearby(Vector2.ZERO,1.0).has(id): return "cross-layer resident"
		for i in range(11):
			var p: Vector2=row.home.lerp(row.rest,float(i)/10.0)
			if not pop.geometry_safe(p): return "unsafe resident path"
			if world.gate(p)!="" or world.walkable(p): return "legacy gate changed"
		if row.home.distance_to(row.rest)>1.251: return "routine length"
	if districts.size()!=6: return "district coverage"
	var first: Dictionary=pop.records.values()[0]
	var chunk: Vector2i=POP.cell(first.home)
	world.stream_at(first.home,true)
	# Annex jobs intentionally remain asynchronous even on immediate stream_at.
	var terrain_key: String="ae3_west_%d_%d"%[chunk.x,chunk.y]
	for job in world.get("queue").duplicate():
		if job.key==terrain_key:
			world.call("_load_chunk",job)
			break
	if not world.get("loaded").has(terrain_key): return "resident terrain not loaded"
	var catalog: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	pop._spawn(first.id,catalog)
	if pop.active.size()!=1 or pop.active.size()>POP.MAX_ACTIVE: return "avatar spawn"
	if pop.nearest(first.home).get("id","")!=first.id: return "interaction"
	pop.tick(first.home+Vector2(100,0),0.05,12,catalog,"high",false,false)
	if not pop.active.is_empty(): return "actor eviction"
	pop.clear_actors()
	if not pop.active.is_empty(): return "layer cleanup"
	return ""
