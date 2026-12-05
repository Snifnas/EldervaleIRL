extends SceneTree
const SOURCE=preload("res://source_world.gd")
const EXTERIOR=preload("res://ae_complete_exteriors.gd")
const SURVEY=preload("res://ae_complete_precincts.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("CB2: "+error)
		quit(1)
		return
	print("AE7B_CB2_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var art: RefCounted=world.get("annex_buildings")
	var exterior: RefCounted=art.get("complete")
	if not exterior.get("ready"): return "complete exterior validation failed "+str(exterior.get("errors"))
	var records: Dictionary=exterior.get("records")
	var plots: Dictionary=world.get("district_plan").get("plots")
	if records.size()!=2 or plots.size()!=35 or art.get("records").has("ae7:eastbank_02") or not art.get("records").has("ae7:artisans_hollow_01"): return "stable identities or old inn/music studio"
	var infra: RefCounted=world.get("infrastructure")
	for record in records.values():
		if plots[record.id].state!="precinct" or plots[record.id].point!=record.point: return "precinct not adopted"
		if not record.entry_ready or not art.call("room_record",record.room).get("cb3_complete",false): return "authored room unavailable"
		var chunk: Dictionary={}
		for row in art.call("chunk_records"):
			if row.id==record.room: chunk=row;break
		if chunk.is_empty(): return "missing exterior streaming chunk"
		world.call("_load_chunk",chunk)
		var loaded: Dictionary=world.get("loaded")
		if not loaded.has(chunk.key): return "original exterior not loaded "+str(record.room)
		var node: Node3D=loaded[chunk.key].node
		var holder: Node3D=node.get_node_or_null("CB2_OriginalArtistScene")
		if not node.get_meta("cb2_complete_artist",false) or holder==null or holder.get_child_count()!=1: return "placeholder exterior"
		if not holder.transform.basis.get_scale().is_equal_approx(Vector3.ONE) or holder.transform.basis.determinant()<0.999: return "source model resized or mirrored"
		if node.get_node_or_null("CB2_ArtistFootprintFoundation")==null or node.get_node_or_null("CB2_GradeAdaptedApproach")==null: return "missing shaped foundation or approach"
		var approach: Vector2=record.approach_entry
		var start: Vector2=record.frontage
		var pose: Dictionary=infra.call("layer_pose","annex",start)
		if pose.is_empty() or art.call("blocked",approach): return "approach start/entry blocked"
		var distance: float=record.approach_length-0.50
		var count: int=ceili(distance/0.18)
		for j in range(1,count+1):
			var q: Vector2=EXTERIOR._path_point(record,record.approach_length-distance*float(j)/count)
			var step: Dictionary=infra.call("preview_step","annex",pose.position,q)
			if step.is_empty() or step.layer!="annex": return "approach traversal "+str(record.model)+" "+str(q)
			pose=step
		if Vector2(pose.position.x,pose.position.z).distance_to(approach)>0.04: return "entry pose mismatch"
		if not art.call("pending_entry",approach,loaded).is_empty() or art.call("nearest",approach,loaded).get("room",{}).get("id")!=record.room: return "CB3 authored entry contract"
		var blocked_count: int=0
		for polygon in record.supports:
			var center:=Vector2.ZERO
			for q in polygon: center+=q
			center/=polygon.size()
			if Geometry2D.is_point_in_polygon(center,polygon) and art.call("blocked",SURVEY.source_point(record,center)): blocked_count+=1
		if blocked_count<2: return "source footprint collision not installed"
		if world.gate(record.point)!="" or world.walkable(record.point): return "legacy gate unlocked"
		print("CB2 ",record.name," original model, ",record.profile.points.size()," ramp samples")
	world.stream_at(Vector2.ZERO,true)
	for chunk in exterior.call("chunk_records"):
		if world.get("loaded").has(chunk.key): return "exterior not evicted"
	return ""
