extends SceneTree
const SOURCE = preload("res://source_world.gd")
const ANNEX = preload("res://ae_annex_terrain.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world := SOURCE.new()
	root.add_child(world)
	var error: String = check(world) if world.open({}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE3: "+error)
		quit(1)
		return
	print("AE3_TERRAIN_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var annex: RefCounted = world.get("annex")
	var legacy: RefCounted = world.get("terrain_geometry")
	if annex == null or not annex.get("ready"): return "annex unavailable"
	var cells: Array = annex.call("chunk_records")
	var seen: Dictionary = {}
	var triangles: int = 0
	var seams: Dictionary = {}
	for row in cells:
		var arrays: Array = annex.call("mesh_arrays",row)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if vertices.size()>1600 or indices.size()!=int(row.triangles)*3: return "mesh budget or triangle count"
		triangles += int(row.triangles)
		for j in range(row.j0,row.j1):
			for i in range(row.i0,row.i1):
				var q := Vector2i(i,j)
				if seen.has(q): return "duplicate terrain quad"
				seen[q] = true
		for i in range(vertices.size()):
			var v: Vector3 = vertices[i]
			var p := Vector2(v.x,v.z)
			if not v.is_finite() or not normals[i].is_finite() or normals[i].y<=0.0: return "invalid terrain sample"
			if absf(v.y-float(annex.call("height",p)))>0.001: return "vertex height mismatch"
			if seams.has(p):
				var prior: Array = seams[p]
				if prior[0].distance_to(v)>0.00001 or prior[1].distance_to(normals[i])>0.00001: return "internal seam mismatch"
			# Only retain boundary samples, not the entire terrain.
			var width: int = int(row.i1)-int(row.i0)+1
			if i%width==0 or i%width==width-1 or i<width or i>=vertices.size()-width:
				seams[p] = [v,normals[i]]
			if p.x==ANNEX.MAX_X:
				if absf(v.y-float(legacy.call("height",p.x,p.y)))>0.00001 or normals[i].distance_to(legacy.call("normal_at",p.x,p.y))>0.00001: return "legacy seam mismatch"
		for k in range(0,indices.size(),39):
			var a: Vector3 = vertices[indices[k]]
			var b: Vector3 = vertices[indices[k+1]]
			var c: Vector3 = vertices[indices[k+2]]
			var p: Vector3 = (a+b+c)/3.0
			if (c-a).cross(b-a).y<=0.0 or absf(p.y-float(annex.call("height",Vector2(p.x,p.z))))>0.001: return "winding or triangle interior mismatch"
	if seen.size()!=ANNEX.NX*ANNEX.NZ or triangles!=ANNEX.NX*ANNEX.NZ*2: return "annex coverage"
	var area: float = seen.size()*ANNEX.STEP*ANNEX.STEP
	if area<18000.0 or area>19000.0: return "area target"
	var samples: int = 0
	var walkable: int = 0
	var eligible: Dictionary = {}
	var min_y: float = INF
	var max_y: float = -INF
	for z in range(-97,98):
		for x in range(-191,-98):
			var p := Vector2(x,z)
			var y: float = annex.call("height",p)
			min_y = minf(min_y,y)
			max_y = maxf(max_y,y)
			samples += 1
			if annex.call("candidate_walkable",p):
				walkable += 1
				eligible[Vector2i(x,z)] = true
			if world.walkable(p) or world.physical_walkable(p) or world.gate(p)!="" or not is_nan(world.walk_height(p)): return "reserved land exposed"
	if max_y-min_y<5.0 or float(walkable)/samples<0.7: return "relief or prospective walkability target"
	for dz in range(-3,4):
		for dx in range(-3,4):
			var p: Vector2 = ANNEX.LANDING+Vector2(dx,dz)
			if Vector2(dx,dz).length()>3.0: continue
			if absf(float(annex.call("height",p))-ANNEX.PAD_Y)>0.001 or not annex.call("candidate_walkable",p): return "landing pad"
	# A coarse connectivity survey, not a released route or navigation mesh.
	var start := Vector2i(-110,33)
	if not eligible.has(start): return "landing has no candidate connection"
	var reached: Dictionary = {start:true}
	var pending: Array[Vector2i] = [start]
	var cursor: int = 0
	while cursor<pending.size():
		var p: Vector2i = pending[cursor]
		cursor += 1
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = p+direction
			if reached.has(next) or not eligible.has(next): continue
			var clear: bool = true
			for fraction in [0.25,0.5,0.75]:
				if not annex.call("candidate_walkable",Vector2(p).lerp(Vector2(next),fraction)):
					clear = false
					break
			if clear:
				reached[next] = true
				pending.append(next)
	if float(reached.size())/walkable<0.7: return "landing isolated from candidate terrain"
	var all: Dictionary = {}
	for region in world.get("data").regions: all[region.id]=true
	world.update_state({"state":{"worldUnlocks":all}})
	if world.walkable(ANNEX.LANDING) or not is_nan(world.walk_height(ANNEX.LANDING)): return "progressed account entered reserved land"
	# Exercise the real world streaming path, not a separate renderer.
	world.stream_at(Vector2(-90,32),true)
	# Compare against the actual loaded legacy west-edge mesh, not just its oracle.
	var edge_samples: int = 0
	for entry in world.get("loaded").values():
		if entry.get("kind")!="ground" or entry.get("annex",false): continue
		var legacy_node: MeshInstance3D = entry.node
		if legacy_node.mesh==null or legacy_node.mesh.get_surface_count()==0: continue
		var legacy_arrays: Array = legacy_node.mesh.surface_get_arrays(0)
		var legacy_vertices: PackedVector3Array = legacy_arrays[Mesh.ARRAY_VERTEX]
		var legacy_normals: PackedVector3Array = legacy_arrays[Mesh.ARRAY_NORMAL]
		for k in range(legacy_vertices.size()):
			var vertex: Vector3 = legacy_vertices[k]
			if absf(vertex.x-ANNEX.MAX_X)>0.00001: continue
			if absf(vertex.y-float(annex.call("height",Vector2(vertex.x,vertex.z))))>0.001: return "actual legacy mesh seam height"
			var j: int = roundi((vertex.z-ANNEX.MIN_Z)/ANNEX.STEP)
			if absf(ANNEX.MIN_Z+j*ANNEX.STEP-vertex.z)>0.00001: return "legacy seam lattice alignment"
			if legacy_normals[k].distance_to(annex.call("normal_at",ANNEX.NX,j))>0.001: return "actual legacy mesh seam normal"
			edge_samples += 1
	if edge_samples==0: return "no actual legacy edge sampled"
	var queued: Dictionary = {}
	for row in world.get("queue"):
		if row.get("annex",false): queued[row.key]=row
	if queued.is_empty(): return "annex not scheduled near edge"
	var record: Dictionary = queued.values()[0]
	world.call("_load_chunk",record)
	if not world.get("loaded").has(record.key): return "annex mesh not loaded"
	var entry: Dictionary = world.get("loaded")[record.key]
	var node: MeshInstance3D = entry.node
	if not is_instance_valid(node) or node.mesh==null or node.mesh.get_surface_count()!=1: return "annex mesh invalid"
	world.stream_at(Vector2.ZERO,true)
	if world.get("loaded").has(record.key): return "annex not evicted"
	print("AE3 area ",area,"m2, ",cells.size()," chunks, relief ",min_y," to ",max_y,", candidate walkability ",float(walkable)/samples,", connected ",reached.size(),", legacy mesh seam samples ",edge_samples)
	return ""
