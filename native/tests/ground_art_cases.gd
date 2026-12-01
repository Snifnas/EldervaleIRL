extends RefCounted
static func run(source: Node3D) -> String:
	var art: RefCounted=source.get("ground_art")
	if art==null or not art.get("ready"): return "I4 art field missing"
	var field: ImageTexture=art.get("field")
	if field==null or field.get_width()!=384 or field.get_height()!=384: return "I4 field dimensions"
	var shader: ShaderMaterial=art.get("land_material")
	if shader==null or shader.shader==null or not shader.shader.resource_path.ends_with("ground_surface.gdshader"): return "I4 dedicated shader missing"
	var rules=preload("res://ground_art.gd")
	if rules.road_strength(-1.0)!=1.0 or rules.road_strength(1.0)!=0.0 or rules.road_strength(0.0)<=0.0 or rules.road_strength(0.0)>=1.0: return "I4 path transition invalid"
	var road: Color=art.call("field_at",Vector2.ZERO)
	if road.r>=0.25 or road.g<0.9: return "I4 Alderwick paved road lost"
	var river_z: float=12.0
	var river:=Vector2(float(source.call("river_x",river_z))+float(source.get("river_width"))+0.65,river_z)
	var shore: Color=art.call("field_at",river)
	if shore.b<0.35 or shore.a<0.35: return "I4 shoreline mask lost"
	var coverage: Dictionary={}
	var kinds: Dictionary={}
	var count: int=0
	for z in range(-5,6):
		for x in range(-5,6):
			var cell:=Vector2i(x,z)
			var points: Array=art.call("plan",cell)
			if points.size()>rules.MAX_DETAILS or points!=art.call("plan",cell): return "I4 scatter budget or determinism"
			for row in points:
				var p: Vector2=row["point"]
				var kind: String=row["kind"]
				if not art.call("safe",p,kind) or Vector2i(floori(p.x/16.0),floori(p.y/16.0))!=cell: return "I4 unsafe or duplicate cell placement"
				coverage[row["region"]]=true
				kinds[kind]=true
				count+=1
	if coverage.size()<10 or kinds.size()!=rules.KINDS.size() or count<250: return "I4 insufficient biome or prop coverage: "+str(coverage.keys())+" / "+str(kinds.keys())
	for kind in rules.KINDS:
		var mesh: ArrayMesh=art.call("mesh_for",kind)
		if mesh==null or mesh.get_surface_count()!=1 or not mesh.get_aabb().size.is_finite() or mesh.surface_get_array_len(0)>8000: return "I4 invalid prop "+kind
	var chunks: int=0
	for entry in source.get("loaded").values():
		if entry["kind"]!="ground": continue
		var node: MeshInstance3D=entry["node"]
		var holder: Node3D=entry.get("ground_details")
		if node.material_override!=shader or not is_instance_valid(holder): return "I4 ground material not assigned"
		var instances: int=0
		for batch in holder.get_children():
			var mm: MultiMesh=batch.multimesh
			instances+=mm.instance_count
			for i in range(mm.instance_count):
				var p: Vector3=mm.get_instance_transform(i).origin
				if absf(p.y-float(source.call("height",p.x,p.z))-0.007)>0.001: return "I4 detail floating"
		if instances>rules.MAX_DETAILS: return "I4 live budget exceeded"
		chunks+=1
	if chunks==0: return "I4 no loaded detail chunks"
	print("I4_GROUND_ART_OK: ",count," deterministic details, ",coverage.size()," regions, ",kinds.size()," mesh families, ",chunks," loaded land chunks")
	return ""
