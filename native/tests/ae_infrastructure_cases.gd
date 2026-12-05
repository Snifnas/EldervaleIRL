extends SceneTree
const SOURCE=preload("res://source_world.gd")
const INFRA=preload("res://ae_infrastructure.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String = check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE4: "+error)
		quit(1)
		return
	print("AE4_INFRASTRUCTURE_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var infra: RefCounted = world.get("infrastructure")
	if infra==null or not infra.get("ready"): return "reserved graph unavailable"
	var nodes: Dictionary = infra.get("nodes")
	var links: Dictionary = infra.get("links")
	if nodes.size()!=16 or links.size()!=15: return "graph coverage"
	for id in nodes:
		if id=="rookgate": continue
		var route: Array = infra.call("route_between","rookgate",id)
		if route.is_empty() or route[0].link!="rookgate_walk" or route[-1].to!=id: return "disconnected node "+str(id)
		for i in range(route.size()-1):
			if route[i].to!=route[i+1].from: return "route continuity"
		var back: Array = infra.call("route_between",id,"rookgate")
		if back.is_empty() or back[-1].to!="rookgate": return "reverse route"
	if not infra.call("route_between","invalid","landing").is_empty(): return "unknown route accepted"
	for id in ["rookgate_walk","creek_walk"]:
		var row: Dictionary=links[id]
		var prior: Dictionary={}
		for sample in row.samples:
			var p: Vector2=sample.p
			var pose: Dictionary=infra.call("deck_pose",id,p)
			if pose.is_empty() or absf(float(pose.height)-float(sample.height))>0.001: return "deck mesh/query height"
			if not prior.is_empty() and absf(float(sample.height)-float(prior.height))/(float(sample.s)-float(prior.s))>INFRA.MAX_GRADE: return "deck grade"
			if infra.call("portal_transition",row.a,id,nodes[row.a].layer,id,p) and p.distance_to(nodes[row.a].point)>0.55: return "non-portal transition"
			if infra.call("portal_transition",row.a,id,"invented",id,p): return "unknown layer"
			prior=sample
		if infra.call("deck_pose",id,Vector2.INF).size()!=0: return "nonfinite deck position"
		print("AE4 staged profile ",id,": ",infra.get("diagnostics")[id])
	if infra.call("preview_available"):
		var row: Dictionary=links.rookgate_walk
		var start: Vector2=nodes.rookgate.point
		var pose := Vector3(start.x,float(world.walk_height(start)),start.y)
		var layer: String="legacy"
		for i in range(row.samples.size()-1):
			var a: Vector2=row.samples[i].p
			var b: Vector2=row.samples[i+1].p
			for fraction in [0.5,1.0]:
				var next: Dictionary=infra.call("preview_step",layer,pose,a.lerp(b,fraction))
				if next.is_empty(): return "preview cannot traverse surveyed deck"
				pose=next.position
				layer=next.layer
				if layer!="rookgate_walk": return "unexpected preview layer"
		var landing: Vector2=nodes.landing.point
		var outward: Vector2=(landing-row.samples[-2].p).normalized()
		var result: Dictionary=infra.call("preview_step",layer,pose,landing+outward*0.2)
		if result.is_empty() or result.layer!="annex": return "preview cannot exit at landing"
		var mid: Dictionary=row.samples[floori(float(row.samples.size())*0.5)]
		var edge: Vector2=mid.p+mid.side*0.65
		var side: Vector2=mid.p+mid.side*1.05
		var edge_pose: Dictionary=infra.call("deck_pose","rookgate_walk",edge)
		if edge_pose.is_empty(): return "inner deck edge unavailable"
		if not infra.call("preview_step","rookgate_walk",Vector3(edge.x,float(edge_pose.height),edge.y),edge.lerp(side,0.75)).is_empty(): return "deck railing traversal"
		if not infra.call("preview_step","legacy",Vector3(mid.p.x,float(mid.height),mid.p.y),mid.p+mid.side*0.1).is_empty(): return "side entry into deck"
		# Return through the same endpoint, then back down the raised layer.
		pose=result.position
		result=infra.call("preview_step","annex",pose,landing)
		if result.is_empty() or result.layer!="rookgate_walk": return "return portal unavailable"
		pose=result.position
		for i in range(row.samples.size()-2,-1,-1):
			var a: Vector2=row.samples[i+1].p
			var b: Vector2=row.samples[i].p
			for fraction in [0.5,1.0]:
				var next: Dictionary=infra.call("preview_step","rookgate_walk",pose,a.lerp(b,fraction))
				if next.is_empty() or next.layer!="rookgate_walk": return "return deck traversal"
				pose=next.position
		var east: Vector2=(start-row.samples[1].p).normalized()
		result=infra.call("preview_step","rookgate_walk",pose,start+east*0.2)
		if result.is_empty() or result.layer!="legacy": return "return to Old Alderwick failed"
	# Every legacy collider is screened against the surveyed Rookgate
	# width. This is a horizontal footprint test, not 3D asset clearance.
	for sample in links.rookgate_walk.samples:
		for o in world.get("data").colliders:
			var delta: Vector2=(sample.p-Vector2(o.x,o.z)).abs()
			if o.has("r"):
				if delta.length()<float(o.r)+1.2: return "crossing overlaps legacy footprint"
			elif delta.x<float(o.w)+1.2 and delta.y<float(o.d)+1.2: return "crossing overlaps legacy footprint"
	for point in [Vector2(-110,32.5),Vector2(-125,0),Vector2(-174,0)]:
		if world.walkable(point) or world.physical_walkable(point) or world.gate(point)!="" or not is_nan(world.walk_height(point)): return "reserved land exposed"
	if not world.route(Vector2(0,-3.5),Vector2(-110,32.5)).is_empty(): return "legacy path enters reserved land"
	var chunks: Array = infra.call("chunk_records")
	if chunks.is_empty(): return "no crossing chunks"
	var pieces: int=0
	for record in chunks:
		var mesh: ArrayMesh=infra.call("mesh_for",record)
		if mesh==null or mesh.get_surface_count()!=1: return "crossing mesh missing"
		var arrays: Array=mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		if vertices.size()>18000: return "crossing chunk vertex budget"
		for v in vertices:
			if not v.is_finite(): return "nonfinite crossing mesh"
		pieces+=record.pieces.size()
	if pieces!=links.rookgate_walk.samples.size()+links.creek_walk.samples.size()-2: return "crossing piece coverage"
	world.stream_at(Vector2(-36,32.5),true)
	var queued: Dictionary={}
	for row in world.get("queue"):
		if row.get("ae4",false): queued=row;break
	if queued.is_empty(): return "crossing not streamed"
	world.call("_load_chunk",queued)
	if not world.get("loaded").has(queued.key): return "crossing mesh not loaded"
	world.stream_at(Vector2.ZERO,true)
	if world.get("loaded").has(queued.key): return "crossing mesh not evicted"
	print("AE4 graph: ",nodes.size()," nodes, ",links.size()," links, ",chunks.size()," streamed chunks, ",pieces," deck pieces")
	return ""
