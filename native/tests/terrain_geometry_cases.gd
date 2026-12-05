extends RefCounted
# Exercise the actual exported world, rather than a synthetic stand-in.
static func run(source: Node3D) -> String:
	var field: RefCounted=source.get("terrain_geometry")
	if field==null or not field.get("ready"): return "I3 height field missing"
	var data: Dictionary=source.get("data")
	var footprints=preload("res://quest_footprints.gd")
	var placed: Array=data.get("questSites",[]).filter(func(row: Dictionary): return row.get("placed",true))
	var compact: Array=footprints.unique(data.get("questSites",[]))
	if compact.is_empty() or compact.size()>=placed.size(): return "FA10 spatial deduplication missing"
	var covered: Dictionary={}
	for row in compact:
		var point:=Vector2(float(row["x"]),float(row["z"]))
		if not covered.has(point): covered[point]=[]
		var shape: Array=footprints.shape(row)
		if shape in covered[point]: return "FA10 repeated footprint"
		covered[point].append(shape)
	for row in placed:
		var point:=Vector2(float(row["x"]),float(row["z"]))
		if not footprints.shape(row) in covered.get(point,[]): return "FA10 lost original footprint"
	var sample: Array=[{"q":"A","x":1,"z":2},{"q":"B","x":1,"z":2},{"q":"C","x":1,"z":2,"r":0.0},{"q":"D","x":1,"z":2,"w":2,"d":3},{"q":"E","x":2,"z":2,"placed":false}]
	var original_sample: String=JSON.stringify(sample)
	if footprints.unique(sample).size()!=3 or footprints.unique(sample,false).size()!=4 or JSON.stringify(sample)!=original_sample: return "FA10 footprint semantics"
	print("FA10_FOOTPRINTS_OK: ",placed.size()," placed quest rows -> ",compact.size()," unique spatial footprints; every original footprint preserved")
	var river_rules=preload("res://river_hd.gd")
	for z in [-70.0,0.0,71.0]:
		if river_rules.depth(0.0,float(data["riverWidth"]),z)<0.9 or river_rules.depth(float(data["riverWidth"]),float(data["riverWidth"]),z)>0.04: return "I3 river channel or shallow shore invalid"
	var terrain_rules=preload("res://terrain_geometry.gd")
	var minimum: float=INF
	var maximum: float=-INF
	for z in range(-10,11):
		for x in range(-10,11):
			var a: float=terrain_rules.relief_detail(float(x),float(z),1.0)
			if not is_finite(a) or absf(terrain_rules.relief_detail(float(x),float(z),0.0))>0.00001: return "AAA4 relief entered road core"
			minimum=minf(minimum,a)
			maximum=maxf(maximum,a)
	if maximum-minimum<0.25: return "AAA4 insufficient terrain relief"
	var spacing: float=field.get("step")
	var size: int=field.get("size")
	if not is_equal_approx(spacing,float(data["scale"])*0.25): return "I3 wrong refinement spacing"
	if field.get("max_raise")<1.6 or field.get("max_added_grade")>0.25: return "I3 elevation too shallow or steep: "+str(field.get("max_raise"))+" / "+str(field.get("max_added_grade"))
	var delta: PackedFloat32Array=field.get("offsets")
	var mask: PackedFloat32Array=field.get("foundation_mask")
	var heights: PackedFloat32Array=field.get("heights")
	if delta.size()!=size*size or heights.size()!=delta.size(): return "I3 invalid field dimensions"
	var protected_count: int=0
	var changed_count: int=0
	for i in range(delta.size()):
		if not is_finite(delta[i]) or not is_finite(heights[i]): return "I3 nonfinite elevation"
		if mask[i]<=0.00001:
			protected_count+=1
			if absf(delta[i])>0.00001: return "I3 protected foundation moved"
		if absf(delta[i])>0.2: changed_count+=1
	if protected_count<1000 or changed_count<10000: return "I3 missing foundation or land coverage"
	for key in ["rooms","mapObjects","colliders","fountains","questSites","people"]:
		for row in data.get(key,[]):
			if not row.has("x") or not row.has("z") or (key=="questSites" and not row.get("placed",true)): continue
			var x: float=float(row["x"])
			var z: float=float(row["z"])
			var original: float=source.call("base_height",x,z)
			var new_y: float=source.call("height",x,z)
			# Triangulation differs slightly from the old bilinear sample.
			if absf(new_y-original)>0.09: return "I3 displaced authored "+key+" at "+str(Vector2(x,z))
	var bz: float=source.get("bridge_z")
	var bx: float=source.call("river_x",bz)
	var width: float=source.get("river_width")
	for x in [bx-width,bx,bx+width]:
		if not is_equal_approx(float(source.call("walk_height",Vector2(x,bz))),0.35): return "I3 bridge deck moved"
	for z in [-70.0,-12.0,12.0,71.0]:
		var river: Vector2=Vector2(source.call("river_x",z),z)
		if source.call("walkable",river) or absf(float(source.call("height",river.x,river.y))+0.16)>0.001: return "I3 river collision or surface changed"
	var meshes: int=0
	var sample_vertices: int=0
	for chunk in data["chunks"]:
		if chunk["kind"]!="ground" or not source.get("loaded").has(chunk["key"]): continue
		var node: MeshInstance3D=source.get("loaded")[chunk["key"]]["node"]
		var arrays: Array=node.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		if vertices.size()!=int(chunk["triangles"])*12 or normals.size()!=vertices.size(): return "I3 refined geometry count"
		for i in range(0,vertices.size(),13):
			var v: Vector3=vertices[i]
			var river_offset: float=absf(v.x-float(source.call("river_x",v.z)))
			if river_offset>width+0.05 and absf(v.y-float(source.call("height",v.x,v.z)))>0.001: return "I3 mesh and collision height disagree"
			if not normals[i].is_finite() or normals[i].y<=0.0: return "I3 invalid terrain normal"
			sample_vertices+=1
		meshes+=1
	if meshes==0 or sample_vertices<100: return "I3 no loaded ground mesh sampled"
	# For regular (unclipped) refined triangles, the actual rendered plane
	# must also match the query inside the face, not only on its vertices.
	for chunk in data["chunks"]:
		if chunk["kind"]!="ground" or not source.get("loaded").has(chunk["key"]): continue
		var node: MeshInstance3D=source.get("loaded")[chunk["key"]]["node"]
		var vertices: PackedVector3Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,vertices.size()-2,39):
			var midpoint: Vector3=(vertices[i]+vertices[i+1]+vertices[i+2])/3.0
			if absf(midpoint.x-float(source.call("river_x",midpoint.z)))<width+1.0: continue
			if absf(midpoint.y-float(source.call("height",midpoint.x,midpoint.z)))>0.015: return "I3 triangle interior and walk height disagree"
	var nature: Node3D=source.get("nature")
	if is_instance_valid(nature):
		var matrix: Array=[1,0,0,0,0,1,0,0,0,0,1,0,-54.0,0.42,25.0,1]
		var p: Vector3=nature.call("grounded_origin",matrix)
		if absf(p.y-(0.42+float(source.call("terrain_offset",-54.0,25.0))))>0.001: return "I3 vegetation not attached to shared terrain"
	print("I3_TERRAIN_OK: ",size,"x",size," field, ",meshes," refined chunks, ",sample_vertices," vertices, rise ",field.get("max_raise"),"m, added grade ",field.get("max_added_grade"),", build ",field.get("build_ms"),"ms")
	return ""
