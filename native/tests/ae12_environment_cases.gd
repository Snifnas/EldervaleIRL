extends SceneTree
const SOURCE=preload("res://source_world.gd")
const ENV=preload("res://ae12_environment.gd")
const TERRAIN=preload("res://ae_annex_terrain.gd")
const SEASON=preload("res://seasonal_foliage.gd")
const AMBIENT=preload("res://ambient_field.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE12: "+error)
		quit(1)
		return
	print("AE12_ENVIRONMENT_OK")
	quit(0)

static func check(world: Node3D) -> String:
	var env: RefCounted=world.get("annex_environment")
	var land: RefCounted=world.get("annex")
	var infra: RefCounted=world.get("infrastructure")
	if not env.get("ready"): return "creek or upstream catalogue unavailable"
	var rows: Array=env.get("rows")
	if rows.size()!=TERRAIN.NZ+1: return "creek lattice coverage"
	for row in rows:
		var p:=Vector2(row.x,row.z)
		if absf(float(land.call("height",p))+ENV.CREEK_DEPTH-float(row.y))>0.001: return "water height"
		if row.left>=row.x or row.right<=row.x or row.right-row.left>9.0: return "invalid banks"
		if not env.call("wet_surface",p): return "missing creek collision"
		if not infra.call("layer_pose","annex",p).is_empty(): return "creek ground traversal"
		if world.call("gate",p)!="": return "legacy region leak"
	var covered: Dictionary={}
	for job in env.call("chunk_records"):
		for i in job.segments:
			if covered.has(i): return "duplicate creek segment"
			covered[i]=true
		var mesh: ArrayMesh=env.call("creek_mesh",job)
		if mesh==null or mesh.get_surface_count()!=1: return "water mesh"
		var arrays: Array=mesh.surface_get_arrays(0)
		var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		if verts.size()!=job.segments.size()*6: return "water vertex count"
		for v in verts:
			var row: Dictionary=env.call("cross_section",v.z)
			if not v.is_finite() or absf(v.y-float(row.y))>0.001: return "water mesh/query seam"
	if covered.size()!=TERRAIN.NZ: return "missing creek segments"
	var crossing: Dictionary=infra.get("links").creek_walk
	for end in [crossing.a,crossing.b]:
		var node: Dictionary=infra.get("nodes")[end]
		if infra.call("layer_pose","annex",node.point).is_empty(): return "creek portal obstructed"
	var p: Vector2=crossing.points[0].lerp(crossing.points[-1],0.5)
	if infra.call("layer_pose","creek_walk",p).is_empty(): return "deck unavailable"
	var horizon: MeshInstance3D=world.get("annex_horizon")
	if not is_instance_valid(horizon) or horizon.mesh==null or horizon.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: return "horizon render object"
	var arrays: Array=horizon.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	if positions.size()>12000: return "horizon vertex budget"
	var seam: Dictionary={}
	for v in positions:
		if not v.is_finite(): return "nonfinite horizon"
		if absf(v.x-TERRAIN.MIN_X)<0.001 and absf(v.z)<=98.0:
			seam[roundi(v.z/TERRAIN.STEP)]=true
			if absf(v.y-float(land.call("height",Vector2(v.x,v.z))))>0.001: return "west seam height"
	if seam.size()!=TERRAIN.NZ+1: return "missing west seam vertices"
	var winter: Vector4=SEASON.sample_date("2026-12-15")
	var summer: Vector4=SEASON.sample_date("2026-07-15")
	if winter.z<=summer.z or winter.y>=summer.y: return "season source"
	var center:=Vector2(-178,-47)
	var cold: Vector3=env.call("district_mix",center,winter)
	var warm: Vector3=env.call("district_mix",center,summer)
	if cold.y>=warm.y or cold.z>=warm.z: return "winter fauna reduction"
	if env.call("district_mix",Vector2(-90,0),winter)!=Vector3.ONE: return "legacy audio change"
	var old:=Vector3(0,0,0)
	var creek: Vector3=env.call("water_anchor",Vector3(-157,2,0),old)
	if absf(creek.x-float(land.call("creek_x",0.0)))>0.01: return "creek audio anchor"
	if env.call("water_anchor",Vector3(0,2,0),old)!=old: return "legacy audio recovery"
	if env.call("surface",Vector2(-125,0),0.0,0.0)!="dirt": return "road footstep"
	var nature: Node3D=world.get("nature")
	nature.call("set_season_preview","2026-12-15")
	nature.call("presentation",Vector3(-125,2,0),true,"high")
	world.call("_ae12_climate",0.65,0.35)
	var material: ShaderMaterial=world.get("annex_horizon_material")
	if absf(float(material.get_shader_parameter("snow_cover"))-0.35)>0.001 or absf(float(material.get_shader_parameter("wetness"))-0.65)>0.001: return "horizon climate uniforms"
	if float(material.get_shader_parameter("seasonal_dryness"))<0.7: return "horizon seasonal dryness"
	var job: Dictionary=env.call("chunk_records")[0]
	world.call("_load_chunk",job)
	var loaded: Dictionary=world.get("loaded")
	if not loaded.has(job.key): return "creek chunk stream"
	world.stream_at(Vector2.ZERO,true)
	if world.get("loaded").has(job.key): return "creek chunk eviction"
	world.call("set_outdoor_active",false)
	if world.visible: return "indoor exterior visibility"
	return ""
