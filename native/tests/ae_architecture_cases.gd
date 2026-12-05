extends SceneTree
const SOURCE=preload("res://source_world.gd")
const INTERIOR=preload("res://interior.gd")
const IV1_CASES=preload("res://tests/interior_visibility_cases.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE7: "+error)
		quit(1)
		return
	print("AE7_ARCHITECTURE_OK")
	quit(0)

func check(world: Node3D) -> String:
	var art: RefCounted=world.get("annex_buildings")
	if art==null or not art.get("ready"): return "building plan unavailable"
	var records: Dictionary=art.get("records")
	if records.size()!=(5 if art.get("complete").ready else 6): return "district coverage"
	var districts: Dictionary={}
	var sources: Dictionary={}
	for record in records.values():
		if districts.has(record.district): return "duplicate district"
		districts[record.district]=true
		if not art.call("blocked",record.point) or art.call("blocked",record.entry): return "footprint/entry collision"
		if absf(float(record.base)-float(record.ramp_end_y))/float(record.ramp_length)>0.30: return "ramp grade"
		var chunks: Array=art.call("chunk_records")
		var chunk: Dictionary={}
		for candidate in chunks:
			if candidate.id==record.id: chunk=candidate;break
		if chunk.is_empty(): return "building chunk missing"
		world.call("_load_chunk",chunk)
		var loaded: Dictionary=world.get("loaded")
		if not loaded.has(chunk.key): return "artist shell not streamed "+str(record.id)
		var node: Node3D=loaded[chunk.key].node
		if not node.get_meta("ae7_artist",false): return "placeholder shell"
		var shell: Node3D=node.get_child(0)
		if not shell.get_meta("hf2_artist_shell",false): return "not an artist shell"
		sources[str(shell.get_meta("hf2_wall_source",""))]=true
		if record.id=="ae7:scholars_rise_01":
			if not shell.get_meta("ae7b_masonry",false) or shell.get_meta("hf2_wall_source","")!="ae7b:stone_hall_kit": return "Collegium reused a cottage shell"
			if shell.find_children("AE7B_Masonry*","MeshInstance3D",true,false).size()<8: return "original masonry missing"
		if art.call("nearest",record.entry,loaded).get("room",{}).get("id")!=record.id: return "entrance binding"
		var pose: Dictionary=world.get("infrastructure").call("layer_pose","annex",record.entry)
		if pose.is_empty() or absf(float(pose.position.y)-float(art.call("surface_height",record.entry)))>0.001: return "entry height"
		if not world.get("infrastructure").call("layer_pose","annex",record.point).is_empty(): return "building collision bypass"
		var infra: RefCounted=world.get("infrastructure")
		var start: Vector2=record.ramp_end+record.facing*0.10
		var walk_pose: Dictionary=infra.call("layer_pose","annex",start)
		if walk_pose.is_empty(): return "ramp approach blocked"
		var steps: int=ceili(start.distance_to(record.entry)/0.18)
		for j in range(1,steps+1):
			var next: Dictionary=infra.call("preview_step","annex",walk_pose.position,start.lerp(record.entry,float(j)/steps))
			if next.is_empty() or next.layer!="annex": return "ramp traversal blocked"
			walk_pose=next
		var room:=INTERIOR.new()
		root.add_child(room)
		room.position=Vector3(500,0,500)
		var entry: Dictionary=art.call("room_record",record.id)
		room.call("build",record.name,entry)
		if not room.get_meta("ae7_furnished",false) or room.get("plan").is_empty():
			room.free()
			return "artist room construction "+str(record.id)
		if record.id=="ae7:scholars_rise_01" and (not room.get_meta("ae7b_masonry_interior",false) or room.get("plan").blocks.size()!=8):
			room.free()
			return "Collegium interior architectural/furnishing coverage"
		var visibility_error: String=IV1_CASES.check_room(room)
		if not visibility_error.is_empty():
			room.free()
			return "IV1 "+visibility_error+" "+str(record.id)
		var spawn: Vector3=room.to_global(room.get("spawn_point"))
		if not room.call("walkable",Vector2(spawn.x,spawn.z)):
			room.free()
			return "interior spawn blocked"
		for prop in room.get("plan").blocks:
			if room.call("walkable",Vector2(500+prop.x,500+prop.z)):
				room.free()
				return "furniture collision bypass"
		for z in range(-4,5):
			if not room.call("walkable",Vector2(500,500+float(z)*0.22)):
				room.free()
				return "central aisle obstructed"
		room.free()
	if sources.size()<3: return "insufficient architectural variety"
	world.stream_at(Vector2.ZERO,true)
	for chunk in art.call("chunk_records"):
		if world.get("loaded").has(chunk.key): return "annex building not evicted"
	print("AE7 ",records.size()," prototype shells, ",sources.size()," artist wall sources, furnished rooms, streamed lifecycle")
	return ""
