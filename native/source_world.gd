extends Node3D
# The browser's generated terrain and scenery, compiled into spatial chunks.
const SECTORS=preload("res://world_sectors.gd")
var sectors:=SECTORS.new()
const ANNEX=preload("res://ae_annex_terrain.gd")
var annex:=ANNEX.new()
const INFRASTRUCTURE=preload("res://ae_infrastructure.gd")
var infrastructure:=INFRASTRUCTURE.new()
const CIVIC=preload("res://ae_civic_spaces.gd")
var civic:=CIVIC.new()
const DISTRICT_PLAN=preload("res://ae_district_plan.gd")
var district_plan:=DISTRICT_PLAN.new()
const ANNEX_BUILDINGS=preload("res://ae_annex_buildings.gd")
var annex_buildings:=ANNEX_BUILDINGS.new()
const ANNEX_LANDSCAPE=preload("res://ae_landscape_plan.gd")
var annex_landscape:=ANNEX_LANDSCAPE.new()
const ANNEX_EXPLORATION=preload("res://ae10_exploration.gd")
var annex_exploration:=ANNEX_EXPLORATION.new()
var annex_online_ready: bool=false
var annex_practice: bool=false
var annex_people: Dictionary={}
const EXPANDED_ATLAS=preload("res://ae11_atlas.gd")
var annex_atlas:=EXPANDED_ATLAS.new()
const ANNEX_ENV=preload("res://ae12_environment.gd")
var annex_environment:=ANNEX_ENV.new()
var annex_creek_water: ShaderMaterial
var annex_creek_premium: ShaderMaterial
var annex_horizon_material: ShaderMaterial
var annex_horizon: MeshInstance3D
var annex_climate_signature: Array=[]
const ROOT="res://assets/world/"
const DATA=ROOT+"world.json"
var data: Dictionary={}
var exploration_sites: Array=[]
var exploration_collision: Dictionary={}
var exploration_cells: Dictionary={}
var heights: PackedFloat32Array
const TERRAIN=preload("res://terrain_geometry.gd")
const ARCHIVE_SITE=preload("res://lantern_archive_site.gd")
const WAYFARER_SITE=preload("res://wayfarer_site.gd")
var wayfarer_installed: bool=false
var wayfarer_exterior: Node3D
const ARCHIVE_ART=preload("res://lantern_archive_exterior.gd")
var archive_exterior: Node3D
const AAA2=preload("res://aaa2_architecture.gd")
var aaa2_architecture: Node3D
const HF4=preload("res://hf4_street.gd")
var hf4_street: Node3D
var archive_installed: bool=false
var terrain_geometry: RefCounted
static var terrain_cache: RefCounted
static var terrain_cache_key: String=""
var terrain_shadows: bool=false
const GROUND_ART=preload("res://ground_art.gd")
var ground_art: RefCounted
var collision_grid: Dictionary={}
var loaded: Dictionary={}
var queue: Array[Dictionary]=[]
const FRAME_BUDGET=preload("res://frame_budget.gd")
const AAA13=preload("res://aaa13_budget.gd")
var stream_lane: int=-1
var stream_resume_frame: int=-1
var last_effect_mode: String="off"
var last_uniform_ms: int=-1000
var defer_stream_frame: int=-1
var stream_jobs: int=0
var last_stream_ms: float=0.0
var last_stream_frame: int=-100
var peak_stream_ms: float=0.0
var outdoor_active: bool=true
var previous_uniforms: Array=[]
var uniform_updates: int=0
var stream_completed: Array[int]=[0,0,0]
var chunks_by_cell: Dictionary={}
var material: ShaderMaterial
var window_material: ShaderMaterial
const WINDOWS=preload("res://window_reflections.gd")
var window_tiles: Dictionary={}
const PLANAR=preload("res://planar_window_capture.gd")
var planar_capture: Node
const LOCAL_ENV=preload("res://window_environment_cache.gd")
var window_environment: Node
const INTERIOR_CAPTURE=preload("res://window_interior_capture.gd")
var window_interior: Node
const GLASS_CLIMATE=preload("res://window_climate.gd")
var glass_clock: float=0.0
var window_captures_enabled: bool=true
var material_atlas_ready: bool=false
var photographic_materials_ready: bool=false
const PBR=preload("res://pbr_library.gd")
var material_ids: Dictionary={}
var water: ShaderMaterial
var transparent_water: ShaderMaterial
const WATER_AAA=preload("res://aaa7_water.gd")
var riverbed_count: int=0
var river_stone_mesh: ArrayMesh
var river_stone_material: StandardMaterial3D
var water_premium: bool=false
const RIVER=preload("res://river_hd.gd")
var nature: Node3D
var features: Node3D
var trade_signs: Node3D
var regional_environment: Node3D
var navigation: AStarGrid2D
var navigation_key: String=""
const NAV_STEP: float=0.65
var valid: bool=false
var last_cell:=Vector2i(999,999)
var edge: float=98.0
var play_edge: float=93.1
var scale_factor: float=1.75
var river_width: float=5.25
var bridge_z: float=-2.625
var grid_size: int=393
var grid_step: float=0.5
var chunk_size: float=16.0
var state: Dictionary={}
var username: String=""
var gameplay_catalog: Dictionary={}
const RULES=preload("res://game_rules.gd")

func open(snapshot: Dictionary) -> bool:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not parsed is Dictionary: return false
	data=parsed
	if not sectors.configure(data): return false
	var gameplay: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if gameplay is Dictionary: gameplay_catalog=gameplay
	edge=float(data["edge"])
	play_edge=float(data["playEdge"])
	scale_factor=float(data["scale"])
	river_width=float(data["riverWidth"])
	bridge_z=float(data["bridgeZ"])
	grid_size=int(data["gridSize"])
	grid_step=float(data["gridStep"])
	chunk_size=float(data["chunkSize"])
	var raw:=FileAccess.get_file_as_bytes(ROOT+"world.heights.gz").decompress_dynamic(8*1024*1024,FileAccess.COMPRESSION_GZIP)
	heights=raw.to_float32_array()
	if heights.size()!=grid_size*grid_size: return false
	archive_installed=ARCHIVE_SITE.install(data)
	wayfarer_installed=WAYFARER_SITE.install(data)
	var terrain_key: String=sectors.revision_key+":"+str(data.get("sourceRevision",""))+":"+str(data.get("exportVersion",0))+":"+str(grid_size)+":"+str(scale_factor)+":archive-i113:"+str(archive_installed)+":wayfarer-vg3:"+str(wayfarer_installed)
	if terrain_cache==null or terrain_cache_key!=terrain_key:
		var field: RefCounted=TERRAIN.new()
		if not field.call("build",data,heights,gameplay_catalog): return false
		terrain_cache=field
		terrain_cache_key=terrain_key
	terrain_geometry=terrain_cache
	var annex_manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(SECTORS.MANIFEST))
	if annex_manifest is Dictionary:
		for sector in annex_manifest.get("sectors",[]):
			if sector.get("id")=="western_annex":
				if not annex.configure(terrain_geometry,sector): push_warning("AE3 reserved annex terrain unavailable")
				break
	for o in data["colliders"]:
		var x: float=float(o["x"])
		var z: float=float(o["z"])
		var rx: float=float(o.get("r",o.get("w",0)))
		var rz: float=float(o.get("r",o.get("d",0)))
		for i in range(floori((x-rx-0.3)/4),floori((x+rx+0.3)/4)+1):
			for j in range(floori((z-rz-0.3)/4),floori((z+rz+0.3)/4)+1):
				var key:=Vector2i(i,j)
				if not collision_grid.has(key): collision_grid[key]=[]
				collision_grid[key].append(o)
	if not civic.configure(self): push_warning("AE5 civic plan unavailable; original ground retained")
	for chunk in data["chunks"]:
		var cell:=Vector2i(int(chunk["x"]),int(chunk["z"]))
		if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
		chunks_by_cell[cell].append(chunk)
	for chunk in annex.chunk_records():
		var cell:=Vector2i(int(chunk["x"]),int(chunk["z"]))
		if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
		chunks_by_cell[cell].append(chunk)
	# The unvalidated structures have no legacy surface collision. Render
	# them only in explicit local Practice, not in authenticated play.
	var practice: bool=bool(snapshot.get("practice",false))
	annex_practice=practice
	annex_online_ready=false
	annex_people.clear()
	var requested: bool=INFRASTRUCTURE.release_requested_on_disk()
	if (practice or requested) and infrastructure.configure(self,annex) and (practice or infrastructure.live_available()):
		if not district_plan.configure(annex,infrastructure): push_warning("AE6 district plan unavailable: "+str(district_plan.errors))
		if district_plan.ready and annex_buildings.configure(annex,district_plan,infrastructure,practice or requested):
			for chunk in annex_buildings.chunk_records():
				var cell:=Vector2i(int(chunk["x"]),int(chunk["z"]))
				if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
				chunks_by_cell[cell].append(chunk)
		elif district_plan.ready: push_warning("AE7 annex architecture unavailable")
		for chunk in infrastructure.chunk_records():
			var cell:=Vector2i(int(chunk["x"]),int(chunk["z"]))
			if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
			chunks_by_cell[cell].append(chunk)
	elif practice or requested: push_warning("AE4 infrastructure unavailable; legacy world retained")
	material=ShaderMaterial.new()
	material.shader=preload("res://source_world.gdshader")
	window_material=ShaderMaterial.new()
	window_material.shader=preload("res://architectural_glass.gdshader")
	window_material.set_shader_parameter("reflection_debug",0)
	planar_capture=PLANAR.new()
	add_child(planar_capture)
	planar_capture.call("setup",window_material)
	window_environment=LOCAL_ENV.new()
	add_child(window_environment)
	window_environment.call("setup",window_material)
	window_interior=INTERIOR_CAPTURE.new()
	add_child(window_interior)
	window_interior.call("setup",window_material)
	# Explicit launch argument only. No recurring work or settings changes.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window-reflection-debug="):
			var mode: String=arg.trim_prefix("--window-reflection-debug=")
			var modes: Dictionary={"normal":1,"coverage":2,"atlas":3,"direction":4,"scenery":5,"faces":6,"planar":7,"environment":8,"wet":9,"glow":10,"interior":11}
			if modes.has(mode):
				window_material.set_shader_parameter("reflection_debug",int(modes[mode]))
				print("R1_GLASS_DEBUG: ",mode)
			else:
				push_warning("Unknown window reflection debug mode: "+mode)
	var tiles: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/reflections/tiles.json"))
	if tiles is Dictionary:
		window_tiles=tiles
		window_material.set_shader_parameter("street_atlas",preload("res://assets/reflections/streets.png"))
	var basic: Texture2D=_surface_texture("surface_materials.png")
	var architecture: Texture2D=_surface_texture("surface_architecture.png")
	material_atlas_ready=basic!=null and architecture!=null
	if material_atlas_ready:
		material.set_shader_parameter("surface_atlas",basic)
		material.set_shader_parameter("architecture_atlas",architecture)
	material.set_shader_parameter("has_atlases",material_atlas_ready)
	photographic_materials_ready=PBR.apply(material)
	if not photographic_materials_ready: print("PBR library not imported; using original material fallback")
	water=ShaderMaterial.new()
	water.shader=preload("res://water.gdshader")
	water.set_shader_parameter("water_width",river_width)
	transparent_water=ShaderMaterial.new()
	transparent_water.shader=preload("res://river_surface.gdshader")
	transparent_water.set_shader_parameter("water_width",river_width)
	water_premium=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	if data.has("natureCells"):
		nature=preload("res://source_nature.gd").new()
		add_child(nature)
		nature.set("ground_offset",Callable(self,"terrain_offset"))
		nature.set("civic_exclusion",Callable(civic,"suppress_nature"))
		if archive_installed: nature.set("native_archive_exclusion",true)
		if wayfarer_installed: nature.set("native_wayfarer_exclusion",true)
		nature.call("open",data["natureCells"])
		nature.set("managed_streaming",true)
		if (practice or requested) and district_plan.ready and infrastructure.ready and annex_buildings.ready:
			if annex_landscape.configure(annex,district_plan,infrastructure,nature.get("hf1")):
				nature.call("install_annex",annex_landscape)
				if annex_exploration.configure(self):
					for chunk in annex_exploration.chunk_records():
						var cell:=Vector2i(int(chunk.x),int(chunk.z))
						if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
						chunks_by_cell[cell].append(chunk)
				if not annex_exploration.errors.is_empty(): push_warning("AE10: "+str(annex_exploration.errors))
			else: push_warning("AE8 artist landscape unavailable: "+str(annex_landscape.errors))
	if annex_landscape.ready and annex_exploration.ready:
		if annex_environment.configure(self):
			for chunk in annex_environment.chunk_records():
				var cell:=Vector2i(int(chunk.x),int(chunk.z))
				if not chunks_by_cell.has(cell): chunks_by_cell[cell]=[]
				chunks_by_cell[cell].append(chunk)
			annex_creek_water=water.duplicate() as ShaderMaterial
			annex_creek_premium=transparent_water.duplicate() as ShaderMaterial
			for mat in [annex_creek_water,annex_creek_premium]: mat.set_shader_parameter("water_width",2.0)
			annex_horizon_material=ShaderMaterial.new()
			annex_horizon_material.shader=preload("res://ae12_horizon.gdshader")
			annex_horizon=MeshInstance3D.new()
			annex_horizon.name="AE12DistantTerrain"
			annex_horizon.mesh=annex_environment.horizon_mesh()
			annex_horizon.material_override=annex_horizon_material
			annex_horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(annex_horizon)
		else: push_warning("AE12 creek survey unavailable")
		var population: Node3D=preload("res://ae9_population.gd").new()
		if population.call("configure",self):
			annex_people=population.get("records").duplicate(true)
		var complete_population: bool=not annex_people.is_empty() and annex_people.size()==preload("res://ae13_catalogue.gd").resident_count()
		population.free()
		var complete_rooms: bool=annex_buildings.complete.ready
		if complete_rooms:
			for record in annex_buildings.complete.records.values():
				if not record.get("entry_ready",false): complete_rooms=false
		annex_online_ready=not practice and infrastructure.live_available() and complete_rooms and complete_population and annex_environment.ready and annex_exploration.records.size()==preload("res://ae13_catalogue.gd").discovery_count()
		if requested and not practice and not annex_online_ready: push_warning("AE online candidate incomplete; legacy travel remains active.")
	features=preload("res://source_features.gd").new()
	add_child(features)
	features.call("build",self,data)
	trade_signs=preload("res://alderwick_signs.gd").new()
	add_child(trade_signs)
	trade_signs.call("build",self,data.get("rooms",[]))
	regional_environment=preload("res://region_environment.gd").new()
	add_child(regional_environment)
	regional_environment.call("open",self,data)
	regional_environment.set("managed_streaming",true)
	if bool(regional_environment.get("ready_for_detail")):
		material.set_shader_parameter("biome_field",regional_environment.get("field"))
		material.set_shader_parameter("biome_edge",edge)
		material.set_shader_parameter("has_biome_field",true)
		if is_instance_valid(nature): nature.call("set_regional_field",regional_environment.get("canopy_field"),edge)
	ground_art=GROUND_ART.new()
	var biome: Texture2D=regional_environment.get("field")
	ground_art.call("open",self,biome,PBR.get_bundle())
	if infrastructure.ready:
		var extra_paths: Array=district_plan.access.duplicate() if district_plan.ready else []
		extra_paths.append_array(annex_exploration.trails())
		var road_field: ImageTexture=infrastructure.road_texture(extra_paths)
		var land_material: ShaderMaterial=ground_art.get("land_material")
		if road_field!=null and land_material!=null:
			land_material.set_shader_parameter("annex_road_field",road_field)
			land_material.set_shader_parameter("has_annex_roads",true)
	if is_instance_valid(nature):
		nature.set("grass_height_query",Callable(ground_art,"grass_height"))
		nature.set("root_builder",Callable(ground_art,"build_roots"))
	if archive_installed:
		archive_exterior=ARCHIVE_ART.new()
		add_child(archive_exterior)
		archive_exterior.call("build",self)
	if wayfarer_installed:
		wayfarer_exterior=preload("res://wayfarer_exterior.gd").new()
		add_child(wayfarer_exterior)
		wayfarer_exterior.call("build",self)
	update_state(snapshot)
	aaa2_architecture=AAA2.new()
	add_child(aaa2_architecture)
	aaa2_architecture.call("build",self,data,gameplay_catalog,state)
	hf4_street=HF4.new()
	add_child(hf4_street)
	hf4_street.call("build",data)
	valid=true
	return true

func _surface_texture(file: String) -> Texture2D:
	var path: String=ROOT+file
	if ResourceLoader.exists(path): return load(path) as Texture2D
	return null

# v2 chunks already retained explicit material tags. Classify untagged surfaces.
static func surface_id(tag: int,ground: bool,c: Color,up: float) -> int:
	if tag>0 and tag<=25: return tag
	if ground: return 1 if up>0.45 and c.r>c.g*1.05 and c.r>c.b*1.25 else 0
	if c.g>c.r*1.08 and c.g>c.b*1.18: return 5
	if c.r>c.g*1.13 and c.g>c.b*1.12: return 3
	if maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b))<0.17: return 2
	return 4

func update_state(snapshot: Dictionary) -> void:
	state=snapshot.get("state",{})
	username=str(snapshot.get("username",""))
	var gates:=PackedStringArray()
	for r in data.get("regions",[]):
		if unlocked(r["id"]): gates.append(r["id"])
	gates.sort()
	var key: String=",".join(gates)
	if key!=navigation_key:
		navigation_key=key
		navigation=null
	if is_instance_valid(features):
		features.call("refresh_gates")
		features.call("refresh_restorations")

func ae4_live_available() -> bool:
	return annex_online_ready

func ae4_layer_pose(layer: String,p: Vector2) -> Dictionary:
	if not ae4_live_available() or layer not in ["annex","rookgate_walk","creek_walk"]: return {}
	return infrastructure.layer_pose(layer,p)

func ae4_presence_valid(layer: String,p: Vector2) -> bool:
	return not ae4_layer_pose(layer,p).is_empty()

func ae4_prepare_resume(layer: String,p: Vector2) -> bool:
	if ae4_layer_pose(layer,p).is_empty(): return false
	stream_at(p,true)
	var cell:=Vector2i(floori(p.x/chunk_size),floori(p.y/chunk_size))
	var prefix: String="ae3_west_" if layer=="annex" else "ae4_crossing_"
	var key: String=prefix+"%d_%d"%[cell.x,cell.y]
	if not loaded.has(key):
		for chunk in chunks_by_cell.get(cell,[]):
			if chunk.get("key")==key:
				_load_chunk(chunk)
				break
	return loaded.has(key)

func height(x: float,z: float) -> float:
	if terrain_geometry!=null: return float(terrain_geometry.call("height",x,z))
	return base_height(x,z)

func terrain_offset(x: float,z: float) -> float:
	return height(x,z)-base_height(x,z)

func walk_height(p: Vector2) -> float:
	if not sectors.contains_rendered(p): return NAN
	return 0.35 if bridge(p) else height(p.x,p.y)

func base_height(x: float,z: float) -> float:
	var u: float=clampf((x+edge)/grid_step,0,grid_size-1.001)
	var v: float=clampf((z+edge)/grid_step,0,grid_size-1.001)
	var i: int=floori(u)
	var j: int=floori(v)
	return lerpf(lerpf(heights[j*grid_size+i],heights[j*grid_size+i+1],u-i),lerpf(heights[(j+1)*grid_size+i],heights[(j+1)*grid_size+i+1],u-i),v-j)

func river_x(z: float) -> float:
	return scale_factor*(15.0+1.25*sin(z/scale_factor*0.105))

func bridge(p: Vector2) -> bool:
	return absf(p.y-bridge_z)<1.5*scale_factor and absf(p.x-river_x(bridge_z))<4.2*scale_factor

func gate(p: Vector2) -> String:
	return sectors.gate_at(p)

func unlocked(id: String) -> bool:
	if not sectors.gate_ids.has(id): return false
	if not gameplay_catalog.is_empty() and gameplay_catalog.has("brickwrightQuest"):
		return RULES.region(gameplay_catalog,state,id)
	# Older checked-in bundles are read-only and use the exact source's default gate policy.
	if id=="alderwick": return true
	if bool(state.get("worldUnlocks",{}).get(id,false)): return true
	if id=="brickwright": return float(state.get("quests",{}).get("The Brickwright's Legacy",0))>=3
	for r in data["regions"]:
		if r["id"]!=id: continue
		var parent_id: String=str(r.get("parent",""))
		if r.get("parent")!=null and not parent_id.is_empty() and not unlocked(parent_id): return false
		if float(state.get("qp",0))<float(r.get("qp",0)): return false
		for skill in r.get("levels",{}):
			if RULES.level(float(state.get("xp",{}).get(skill,0)))<int(r["levels"][skill]): return false
		return true
	return false

func region_name(id: String) -> String:
	for r in data["regions"]:
		if r["id"]==id: return str(r["name"])
	return id.capitalize()

func blocked(p: Vector2) -> bool:
	var key:=Vector2i(floori(p.x/4),floori(p.y/4))
	for o in collision_grid.get(key,[]):
		var dx: float=absf(p.x-float(o["x"]))
		var dz: float=absf(p.y-float(o["z"]))
		if o.has("r"):
			if Vector2(dx,dz).length()<float(o["r"])+0.19: return true
		elif dx<float(o["w"])+0.19 and dz<float(o["d"])+0.19: return true
	return false

func physical_walkable(p: Vector2) -> bool:
	return sectors.contains_playable(p) and (absf(p.x-river_x(p.y))>river_width+0.18 or bridge(p)) and not blocked(p)

func walkable(p: Vector2) -> bool:
	if not unlocked(gate(p)) or not physical_walkable(p): return false
	# EX10: only inspect obstacles overlapping this four-metre grid cell.
	var cell:=Vector2i(floori(p.x/4.0),floori(p.y/4.0))
	for obstacle in exploration_collision.get(cell,[]):
		if p.distance_squared_to(obstacle["point"])<float(obstacle["radius2"]): return false
	return true

func install_exploration_sites(sites: Array) -> void:
	exploration_sites=sites
	exploration_collision.clear()
	exploration_cells.clear()
	navigation=null
	for site in sites:
		var p: Vector2=site["point"]
		var cell:=Vector2i(floori(p.x/8.0),floori(p.y/8.0))
		if not exploration_cells.has(cell): exploration_cells[cell]=[]
		exploration_cells[cell].append(site)
		if not site.get("forgotten",false): continue
		for prop in site.get("dressing",[]):
			var q: Vector2=prop["point"]
			var radius: float=float(prop["width"])*0.72+0.15
			var obstacle: Dictionary={"point":q,"radius2":radius*radius}
			for x in range(floori((q.x-radius)/4.0),floori((q.x+radius)/4.0)+1):
				for z in range(floori((q.y-radius)/4.0),floori((q.y+radius)/4.0)+1):
					var key:=Vector2i(x,z)
					if not exploration_collision.has(key): exploration_collision[key]=[]
					exploration_collision[key].append(obstacle)

func nearby_exploration(p: Vector2,radius: float) -> Array:
	var result: Array=[]
	if not p.is_finite() or not is_finite(radius) or radius<0.0: return result
	var lo:=Vector2i(floori((p.x-radius)/8.0),floori((p.y-radius)/8.0))
	var hi:=Vector2i(floori((p.x+radius)/8.0),floori((p.y+radius)/8.0))
	var radius2: float=radius*radius
	# Large minimap zooms cover many empty cells; use a bounded direct scan
	# rather than performing more hash lookups than there are authored sites.
	if (hi.x-lo.x+1)*(hi.y-lo.y+1)>=exploration_sites.size():
		for site in exploration_sites:
			if p.distance_squared_to(site["point"])<=radius2: result.append(site)
		return result
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			for site in exploration_cells.get(Vector2i(x,z),[]):
				if p.distance_squared_to(site["point"])<=radius2: result.append(site)
	return result

func road_distance(x: float,z: float) -> float:
	var u: float=x/scale_factor
	var v: float=z/scale_factor
	var outer: bool=maxf(absf(u),absf(v))>35
	var d: float=minf(absf(u)-(1.9 if outer else 1.8),absf(v+1.5)-(1.6 if outer else 1.4))
	if outer: d=minf(d,minf(absf(absf(u)-47)-1.1,absf(absf(v)-47)-1.1))
	else:
		for a in [[u,v+9,-15,8,1.15],[v,u+11,-56,-8,1.2],[u,v-12,-13,12,1],[v,u+15.2,-18.7,17.5,0.60],[u,v+16.8,-15.2,10.8,0.65],[u,v-16.5,-15.2,8.5,0.65],[v,u-10.7,-16.8,3,0.52],[v,u+20.1,5.5,19,0.55],[u,v-9.2,-24.5,-15.2,0.55],[u,v+12.6,-24.5,-15.2,0.55],[v,u+16.9,16.5,23.7,0.55],[u,v-22.9,-17,-9.7,0.55],[v,u-5.8,-24.6,-16.8,0.55]]:
			d=minf(d,maxf(absf(float(a[1]))-float(a[4]),maxf(float(a[2])-float(a[0]),float(a[0])-float(a[3]))))
	d*=scale_factor
	var p:=Vector2(x,z)
	for link in data.get("groundLinks",[]):
		if x<float(link["minX"]) or x>float(link["maxX"]) or z<float(link["minZ"]) or z>float(link["maxZ"]): continue
		d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(link["ax"],link["az"]),Vector2(link["bx"],link["bz"])))-float(link["width"]))
	return d

func stream_at(p: Vector2,immediate: bool=false) -> void:
	if is_instance_valid(features): features.call("set_focus",p)
	if is_instance_valid(regional_environment): regional_environment.call("stream_at",p,immediate)
	var cell:=Vector2i(floori(p.x/chunk_size),floori(p.y/chunk_size))
	if cell==last_cell and not immediate: return
	last_cell=cell
	if is_instance_valid(nature): nature.call("stream_at",cell,immediate)
	queue.clear()
	for key in loaded.keys():
		var entry: Dictionary=loaded[key]
		var at: Vector2i=entry["cell"]
		if maxi(absi(at.x-cell.x),absi(at.y-cell.y))>2:
			entry["node"].hide()
			entry["node"].queue_free()
			if is_instance_valid(entry.get("bed")): riverbed_count-=1
			loaded.erase(key)
	for radius in range(3):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z))!=radius: continue
				for chunk in chunks_by_cell.get(cell+Vector2i(x,z),[]):
					if not loaded.has(chunk["key"]):
						if immediate and radius<=1 and not chunk.get("annex",false) and not chunk.get("ae4",false) and not chunk.get("ae7",false) and not chunk.get("ae10",false) and not chunk.get("ae12_creek",false): _load_chunk(chunk)
						else: queue.append(chunk)
	# Order only on cell changes: surface/bridge jobs before decorative jobs
	# in the same Chebyshev ring. Keep deterministic key ordering for ties.
	queue.sort_custom(func(a: Dictionary,b: Dictionary):
		var da: int=maxi(absi(int(a.x)-cell.x),absi(int(a.z)-cell.y))
		var db: int=maxi(absi(int(b.x)-cell.x),absi(int(b.z)-cell.y))
		if da!=db: return da<db
		var pa: int=_ae15_stream_priority(a)
		var pb: int=_ae15_stream_priority(b)
		return pa<pb if pa!=pb else str(a.key)<str(b.key))

static func _ae15_stream_priority(row: Dictionary) -> int:
	if row.get("ae4",false) or row.get("kind")=="ground": return 0
	if row.get("kind")=="water" or row.get("ae12_creek",false): return 1
	return 2

func ae15_metrics() -> Dictionary:
	return {"terrain_cache_hits":annex.cache_hits,"terrain_cache_misses":annex.cache_misses,"terrain_cache_bytes":annex.height_cache.size()*8+annex.height_valid.size(),"annex_residents":annex_people.size(),"atlas_tiles":annex_atlas.tiles.size(),"atlas_graph_nodes":annex_atlas.graph.get_point_count(),"loaded_chunks":loaded.size(),"pending_chunks":queue.size()}

func set_outdoor_active(active: bool) -> void:
	if outdoor_active==active: return
	outdoor_active=active
	visible=active
	if active:
		previous_uniforms.clear()
	elif is_instance_valid(planar_capture):
		planar_capture.call("stop")
	if not active and is_instance_valid(window_environment): window_environment.call("stop")
	if not active and is_instance_valid(window_interior): window_interior.call("stop")
	if is_instance_valid(features): features.set_process(active)
	if is_instance_valid(nature):
		nature.set_process(active)
		nature.call("set_season_outdoor_active",active)
	if is_instance_valid(regional_environment): regional_environment.set_process(active)

func pending_jobs() -> int:
	return queue.size()+(nature.get("pending").size() if is_instance_valid(nature) else 0)+(regional_environment.get("pending").size() if is_instance_valid(regional_environment) else 0)

func _process(_delta: float) -> void:
	if not outdoor_active or defer_stream_frame==Engine.get_process_frames(): return
	var urgent: bool=false
	if not queue.is_empty():
		var cell:=Vector2i(int(queue[0]["x"]),int(queue[0]["z"]))
		urgent=maxi(absi(cell.x-last_cell.x),absi(cell.y-last_cell.y))<=1 and _ae15_stream_priority(queue[0])==0
	var available: Array=[not queue.is_empty(),is_instance_valid(nature) and not nature.get("pending").is_empty(),is_instance_valid(regional_environment) and not regional_environment.get("pending").is_empty()]
	if Engine.get_process_frames()<stream_resume_frame:
		# Only the player cell can override recovery after an expensive job.
		if not urgent or Vector2i(int(queue[0].x),int(queue[0].z))!=last_cell: return
	var lane: int=FRAME_BUDGET.next_lane(available,stream_lane,urgent)
	if lane<0: return
	var began: int=Time.get_ticks_usec()
	match lane:
		0: _load_chunk(queue.pop_front())
		1: nature.call("stream_one")
		2: regional_environment.call("stream_one")
	stream_lane=lane
	stream_jobs+=1
	stream_completed[lane]+=1
	last_stream_ms=float(Time.get_ticks_usec()-began)/1000.0
	last_stream_frame=Engine.get_process_frames()
	stream_resume_frame=last_stream_frame+1+AAA13.stream_pause(last_stream_ms)
	peak_stream_ms=maxf(peak_stream_ms,last_stream_ms)

func _load_chunk(chunk: Dictionary) -> void:
	var key: String=str(chunk["key"])
	if loaded.has(key): return
	if chunk.get("ae12_creek",false):
		var mesh: ArrayMesh=annex_environment.creek_mesh(chunk)
		if mesh==null: return
		var creek:=MeshInstance3D.new()
		creek.name="AE12Creek"
		creek.mesh=mesh
		creek.material_override=annex_creek_premium if water_premium else annex_creek_water
		creek.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(creek)
		loaded[key]={"node":creek,"cell":Vector2i(int(chunk.x),int(chunk.z)),"kind":"annex_creek"}
		return
	if chunk.get("ae10",false):
		var discovery: Node3D=annex_exploration.build(str(chunk.id))
		if discovery!=null:
			add_child(discovery)
			loaded[key]={"node":discovery,"cell":Vector2i(int(chunk.x),int(chunk.z)),"kind":"annex_exploration"}
		else: push_warning("AE10 artist discovery failed: "+str(chunk.id))
		return
	if chunk.get("ae7",false):
		var building: Node3D=annex_buildings.build(str(chunk.id))
		if building!=null:
			add_child(building)
			loaded[key]={"node":building,"cell":Vector2i(int(chunk.x),int(chunk.z)),"kind":"annex_building"}
		else: push_warning("AE7 artist building failed: "+str(chunk.id))
		return
	if chunk.get("ae4",false):
		_load_infrastructure_chunk(chunk)
		return
	if chunk.get("annex",false):
		_load_annex_chunk(chunk)
		return
	var bytes:=FileAccess.get_file_as_bytes(ROOT+"chunk_"+key+".bin.gz").decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP)
	var count: int=int(chunk["triangles"])*3
	if bytes.size()!=count*10:
		push_error("Missing or corrupt world chunk "+key)
		return
	var positions:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var semantic:=PackedVector2Array()
	semantic.resize(count)
	var well_y: float=-INF
	positions.resize(count)
	colors.resize(count)
	normals.resize(count)
	uvs.resize(count)
	for i in range(count):
		# Three exports CCW; Godot considers clockwise front-facing.
		var src: int=i+1 if i%3==1 else i-1 if i%3==2 else i
		var off: int=src*10
		var v:=Vector3(bytes.decode_s16(off),bytes.decode_s16(off+2),bytes.decode_s16(off+4))/256.0
		positions[i]=v
		colors[i]=Color8(bytes[off+6],bytes[off+7],bytes[off+8])
		uvs[i]=Vector2((v.x-river_x(v.z))*0.35,v.z*0.35)
	for i in range(0,count,3):
		var n: Vector3=(positions[i+2]-positions[i]).cross(positions[i+1]-positions[i]).normalized()
		if n.length_squared()<0.1: n=Vector3.UP
		var ground: bool=chunk["kind"]=="ground"
		var id: int=surface_id(int(bytes[i*10+9]),ground,colors[i],absf(n.y))
		if chunk["kind"]=="objects" and preload("res://aaa11_well.gd").is_water(id,positions[i],positions[i+1],positions[i+2],scale_factor):
			id=26
			well_y=maxf(well_y,positions[i].y)
		material_ids[id]=true
		for j in range(i,i+3):
			var v: Vector3=positions[j]
			var normal: Vector3=n
			if ground and terrain_geometry==null and n.y>0.8 and absf(v.y-height(v.x,v.z))<0.10:
				var dx: float=height(v.x+0.25,v.z)-height(v.x-0.25,v.z)
				var dz: float=height(v.x,v.z+0.25)-height(v.x,v.z-0.25)
				normal=Vector3(-dx,0.5,-dz).normalized()
			normals[j]=normal
			semantic[j]=Vector2(float(id),1.0 if ground else 0.0)
	if chunk["kind"]=="ground" and terrain_geometry!=null:
		var refined: Dictionary=terrain_geometry.call("refine",positions,colors,semantic)
		positions=refined["positions"]
		normals=refined["normals"]
		colors=refined["colors"]
		uvs=refined["uvs"]
		semantic=refined["semantic"]
	# Old source geometry is removed only for successfully built replacements.
	if chunk["kind"]=="objects" and is_instance_valid(aaa2_architecture):
		var mask: PackedByteArray=AAA2.removal_mask(chunk,aaa2_architecture.get("buildings"))
		if is_instance_valid(hf4_street):
			mask=HF4.combine_masks(mask,HF4.removal_mask(chunk,hf4_street.get("installed")))
		if not mask.is_empty():
			var keep: int=0
			for i in range(0,positions.size(),3):
				if mask[int(i/3)]!=0 and int(semantic[i].x)!=26: continue
				for j in range(i,i+3):
					positions[keep]=positions[j]
					normals[keep]=normals[j]
					colors[keep]=colors[j]
					uvs[keep]=uvs[j]
					semantic[keep]=semantic[j]
					keep+=1
			positions.resize(keep)
			normals.resize(keep)
			colors.resize(keep)
			uvs.resize(keep)
			semantic.resize(keep)
	# Replace only the explicitly tagged, geometrically matched fountain
	# disks and jets; all neighbouring masonry and decorations are retained.
	if chunk["kind"]=="objects":
		var sites: Array=data.get("fountains",[])
		if not sites.is_empty():
			var kept: int=0
			for i in range(0,positions.size(),3):
				var id: int=int(semantic[i].x)
				if id in [21,22] and WATER_AAA.original_fountain_triangle(id,positions[i],positions[i+1],positions[i+2],sites): continue
				for j in range(i,i+3):
					positions[kept]=positions[j]
					normals[kept]=normals[j]
					colors[kept]=colors[j]
					uvs[kept]=uvs[j]
					semantic[kept]=semantic[j]
					kept+=1
			positions.resize(kept)
			normals.resize(kept)
			colors.resize(kept)
			uvs.resize(kept)
			semantic.resize(kept)
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_TEX_UV2]=semantic
	var panes: Dictionary=WINDOWS.partition(arrays,window_tiles) if chunk["kind"]=="objects" else {}
	var mesh:=ArrayMesh.new()
	if panes.is_empty():
		if not positions.is_empty(): mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	elif not panes["opaque"].is_empty():
		arrays[Mesh.ARRAY_INDEX]=panes["opaque"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.name="WorldChunk_"+key
	node.material_override=(transparent_water if water_premium else water) if chunk["kind"]=="water" else ground_art.get("land_material") if chunk["kind"]=="ground" and ground_art!=null else material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if chunk["kind"]=="objects" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON if chunk["kind"]=="ground" and terrain_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	if is_finite(well_y) and (not is_instance_valid(hf4_street) or not bool(hf4_street.get("well_installed"))):
		var well_center: Vector2=preload("res://aaa11_well.gd").site(scale_factor)
		# The disk is centred in a single cell; only that cell owns the lining.
		if Vector2i(floori(well_center.x/chunk_size),floori(well_center.y/chunk_size))==Vector2i(int(chunk["x"]),int(chunk["z"])):
			var lining:=MeshInstance3D.new()
			lining.name="AAA11WellLining"
			lining.mesh=preload("res://aaa11_well.gd").lining(scale_factor)
			var damp_stone:=ShaderMaterial.new()
			damp_stone.shader=preload("res://aaa11_well_lining.gdshader")
			lining.material_override=damp_stone
			lining.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(lining)
			lining.position=Vector3(well_center.x,well_y,well_center.y)
	var entry: Dictionary={"node":node,"cell":Vector2i(int(chunk["x"]),int(chunk["z"])),"kind":chunk["kind"]}
	if not panes.is_empty():
		var glass_mesh:=ArrayMesh.new()
		glass_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,panes["glass"])
		var glass_node:=MeshInstance3D.new()
		glass_node.name="ArchitecturalGlass"
		glass_node.mesh=glass_mesh
		glass_node.material_override=window_material
		glass_node.layers=WINDOWS.GLASS_LAYER
		glass_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(glass_node)
		entry["window_samples"]=panes["samples"]
	if chunk["kind"]=="ground" and ground_art!=null:
		entry["ground_details"]=ground_art.call("populate",node,entry["cell"])
	if chunk["kind"]=="water":
		var bed:=MeshInstance3D.new()
		bed.name="Riverbed"
		bed.mesh=RIVER.bed(positions,uvs,river_width)
		bed.material_override=material
		bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(bed)
		_add_river_stones(bed,positions,uvs)
		entry["bed"]=bed
		riverbed_count+=1
	loaded[key]=entry

func _load_infrastructure_chunk(chunk: Dictionary) -> void:
	if not infrastructure.ready: return
	var mesh: ArrayMesh=infrastructure.mesh_for(chunk)
	if mesh==null: return
	var node:=MeshInstance3D.new()
	node.name="WorldChunk_"+str(chunk["key"])
	node.mesh=mesh
	node.material_override=infrastructure.material()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if terrain_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	loaded[chunk["key"]]={"node":node,"cell":Vector2i(int(chunk["x"]),int(chunk["z"])),"kind":"infrastructure","ae4":true}

func _load_annex_chunk(chunk: Dictionary) -> void:
	if not annex.ready: return
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,annex.mesh_arrays(chunk))
	var node:=MeshInstance3D.new()
	node.name="WorldChunk_"+str(chunk["key"])
	node.mesh=mesh
	node.material_override=ground_art.get("land_material") if ground_art!=null else material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if terrain_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	loaded[chunk["key"]]={"node":node,"cell":Vector2i(int(chunk["x"]),int(chunk["z"])),"kind":"ground","annex":true}

func _add_river_stones(parent: Node3D,positions: PackedVector3Array,uvs: PackedVector2Array) -> void:
	var transforms: Array[Transform3D]=RIVER.pebble_transforms(positions,uvs,river_width)
	if transforms.is_empty(): return
	if river_stone_mesh==null:
		river_stone_mesh=RIVER.pebble_mesh()
		river_stone_material=StandardMaterial3D.new()
		river_stone_material.vertex_color_use_as_albedo=true
		river_stone_material.vertex_color_is_srgb=true
		river_stone_material.roughness=0.82
		river_stone_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=river_stone_mesh
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,Color("#8b8b77").lerp(Color("#b4a58c"),float(i%7)/6.0))
	var node:=MultiMeshInstance3D.new()
	node.name="RiverStones"
	node.multimesh=mm
	node.material_override=river_stone_material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func route(start: Vector2,goal: Vector2) -> PackedVector2Array:
	if navigation==null:
		navigation=AStarGrid2D.new()
		var extent: int=ceili(play_edge/NAV_STEP)
		navigation.region=Rect2i(-extent,-extent,extent*2+1,extent*2+1)
		navigation.cell_size=Vector2.ONE*NAV_STEP
		navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		navigation.update()
		for z in range(-extent,extent+1):
			for x in range(-extent,extent+1):
				var i:=Vector2i(x,z)
				if not walkable(Vector2(i)*NAV_STEP): navigation.set_point_solid(i)
	var a: Vector2i=_nav_point(start)
	var b: Vector2i=_nav_point(goal)
	if a==Vector2i(9999,9999) or b==Vector2i(9999,9999): return PackedVector2Array()
	var raw: PackedVector2Array=navigation.get_point_path(a,b)
	if raw.is_empty(): return raw
	# Every straight segment, including the off-grid start and goal, must
	# pass the exact same collision predicate as player movement.
	var points:=PackedVector2Array([start])
	for point in raw:
		if points[-1].distance_to(point)>0.001: points.append(point)
	if points[-1].distance_to(goal)>0.001: points.append(goal)
	for i in range(1,points.size()):
		if not _route_clear(points[i-1],points[i]): return PackedVector2Array()
	var result:=PackedVector2Array([start])
	var anchor: int=0
	while anchor<points.size()-1:
		var candidate: int=anchor+1
		for i in range(anchor+2,points.size()):
			if not _route_clear(points[anchor],points[i]): break
			candidate=i
		result.append(points[candidate])
		anchor=candidate
	return result

func _nav_point(p: Vector2) -> Vector2i:
	var i:=Vector2i(roundi(p.x/NAV_STEP),roundi(p.y/NAV_STEP))
	for r in range(4):
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				var q:=i+Vector2i(x,z)
				if navigation.is_in_boundsv(q) and not navigation.is_point_solid(q) and _route_clear(p,Vector2(q)*NAV_STEP): return q
	return Vector2i(9999,9999)

func _route_clear(a: Vector2,b: Vector2) -> bool:
	var steps: int=maxi(1,ceili(a.distance_to(b)/0.22))
	for i in range(steps+1):
		if not walkable(a.lerp(b,float(i)/steps)): return false
	return true

func configure_window_budget(delta: float,target: int,blocked: bool) -> void:
	if not is_instance_valid(planar_capture): return
	var urgent: bool=false
	if not queue.is_empty():
		var cell:=Vector2i(int(queue[0]["x"]),int(queue[0]["z"]))
		urgent=maxi(absi(cell.x-last_cell.x),absi(cell.y-last_cell.y))<=1
	var recent_heavy: bool=Engine.get_process_frames()-last_stream_frame<=1 and last_stream_ms>3.0
	planar_capture.call("configure",delta,target,blocked or not outdoor_active,urgent or recent_heavy)
	if is_instance_valid(window_interior):
		window_interior.set("paused",blocked or not outdoor_active or urgent or recent_heavy)
		if blocked: window_interior.call("stop")
	if is_instance_valid(window_environment):
		window_environment.call("set_paused",blocked or not outdoor_active)
		if urgent or recent_heavy: window_environment.call("defer_streaming",Time.get_ticks_msec())

func window_budget_metrics() -> Dictionary:
	var result: Dictionary=planar_capture.call("metrics") if is_instance_valid(planar_capture) else {}
	if is_instance_valid(window_environment): result.merge(window_environment.call("metrics"),true)
	return result

func presentation(p: Vector3,wet: float,reduce: bool,quality: String,wind: Vector2=Vector2(0.35,0.12),daylight: float=1.0,rain_amount: float=-1.0,sky: Dictionary={}) -> void:
	if not outdoor_active: return
	var effect: String=str(sky.get("effect_mode","off"))
	if is_instance_valid(aaa2_architecture): aaa2_architecture.call("presentation",p,daylight,quality)
	var climate: Vector4=GLASS_CLIMATE.state(daylight,wet,rain_amount,sky)
	if window_material!=null and not reduce and wet>0.01:
		glass_clock=fmod(glass_clock+minf(get_process_delta_time(),0.1),3600.0)
		window_material.set_shader_parameter("glass_clock",glass_clock)
	# Shared-world capture paths are quarantined. Stop only on transition,
	# not every frame: stopping an environment cache rewrites its uniforms.
	if last_effect_mode!=effect:
		if is_instance_valid(planar_capture): planar_capture.call("stop")
		if is_instance_valid(window_environment): window_environment.call("stop")
		if is_instance_valid(window_interior): window_interior.call("stop")
		last_effect_mode=effect
	var now: int=Time.get_ticks_msec()
	if is_instance_valid(window_interior):
		var allowed: bool=window_captures_enabled and effect=="window" and not reduce and quality!="classic" and DisplayServer.get_name()!="headless"
		if not allowed:
			if bool(window_interior.get("active")) or bool(window_interior.get("pending")): window_interior.call("stop")
		elif not bool(window_interior.get("paused")) and not bool(window_interior.get("pending")) and now>=int(window_interior.get("next_capture")) and Engine.get_process_frames()!=last_stream_frame:
			var room_samples: Array=[]
			for entry in loaded.values():
				if entry.has("window_samples"): room_samples.append_array(entry["window_samples"])
			window_interior.call("tick",room_samples,get_viewport().get_camera_3d(),p,self,quality,daylight)
	if is_instance_valid(archive_exterior): archive_exterior.call("presentation",p,daylight,quality,reduce,get_process_delta_time())
	if is_instance_valid(trade_signs): trade_signs.call("update_focus",Vector2(p.x,p.z))
	if is_instance_valid(regional_environment): regional_environment.call("presentation",p,quality,wind,reduce,wet,float(sky.get("snow",0.0)))
	if ground_art!=null: ground_art.call("set_premium_maps",effect=="terrain" and quality in ["high","ultra","cinematic"],false,Engine.get_process_frames()!=last_stream_frame)
	if ground_art!=null and ground_art.call("presentation",p,quality,wind,reduce,wet,float(sky.get("snow",0.0))):
		for entry in loaded.values():
			if is_instance_valid(entry.get("ground_details")): ground_art.call("quality_detail",entry["ground_details"],entry["cell"])
	var signature: Array=[quality,effect,reduce,roundi(wet*100.0),roundi(daylight*100.0),roundi(rain_amount*100.0),roundi(float(sky.get("snow",0.0))*100.0),wind.snapped(Vector2.ONE*0.02),sky.get("sun_dir",Vector3.UP),roundi(float(sky.get("cloud",0.1))*100.0),Color(sky.get("zenith",Color("#397cb9"))).to_html(),Color(sky.get("horizon",Color("#b8d7e9"))).to_html(),sky.get("moon_dir",Vector3.UP),Color(sky.get("sun_color",Color.WHITE)).to_html(),Color(sky.get("moon_color",Color.WHITE)).to_html(),roundi(float(sky.get("fog",0.0))*10000.0)]
	var urgent_uniforms: bool=previous_uniforms.size()<3 or previous_uniforms.slice(0,3)!=signature.slice(0,3)
	var changed: bool=signature!=previous_uniforms and (urgent_uniforms or now-last_uniform_ms>=100)
	if changed:
		previous_uniforms=signature
		last_uniform_ms=now
		uniform_updates+=1
		var cast_terrain: bool=quality in ["high","ultra","cinematic"]
		if cast_terrain!=terrain_shadows:
			terrain_shadows=cast_terrain
			for entry in loaded.values():
				if entry.get("kind")=="ground": entry["node"].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if terrain_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if window_material!=null and changed:
		window_material.set_shader_parameter("sky_horizon",sky.get("horizon",Color("#b8d7e9")))
		window_material.set_shader_parameter("sky_zenith",sky.get("zenith",Color("#397cb9")))
		window_material.set_shader_parameter("daylight",daylight)
		window_material.set_shader_parameter("wetness",wet)
		window_material.set_shader_parameter("rain",maxf(0.0,rain_amount))
		window_material.set_shader_parameter("snow",float(sky.get("snow",0.0)))
		window_material.set_shader_parameter("cloud",float(sky.get("cloud",0.1)))
		window_material.set_shader_parameter("fog_density",float(sky.get("fog",0.0)))
		window_material.set_shader_parameter("glass_wind",wind)
		window_material.set_shader_parameter("sun_dir",sky.get("sun_dir",Vector3.UP))
		window_material.set_shader_parameter("moon_dir",sky.get("moon_dir",Vector3.UP))
		window_material.set_shader_parameter("sun_color",sky.get("sun_color",Color("#fff4e5")))
		window_material.set_shader_parameter("moon_color",sky.get("moon_color",Color("#9eb8ef")))
	if material!=null and changed:
		material.set_shader_parameter("wetness",wet)
		material.set_shader_parameter("relief_strength",0.0 if quality=="classic" else 0.38 if quality=="balanced" else 0.70)
		material.set_shader_parameter("daylight",daylight)
		material.set_shader_parameter("photo_strength",0.0 if quality=="classic" else 0.55 if quality=="balanced" else 0.88 if quality=="high" else 1.0)
		material.set_shader_parameter("architecture_detail",0.0 if quality=="classic" else 0.55 if quality=="balanced" else 1.0)
		material.set_shader_parameter("terrain_detail",0.0 if quality=="classic" else 0.5 if quality=="balanced" else 1.0)
		material.set_shader_parameter("river_motion",0.0 if reduce else 1.0)
		material.set_shader_parameter("snow_cover",float(sky.get("snow",0.0)))
	if water!=null and changed:
		var premium: bool=effect=="water" and quality in ["high","ultra","cinematic"] and RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
		if premium!=water_premium:
			water_premium=premium
			for key in loaded:
				if loaded[key].get("kind")=="water":
					loaded[key]["node"].material_override=transparent_water if premium else water
				elif loaded[key].get("kind")=="annex_creek":
					loaded[key]["node"].material_override=annex_creek_premium if premium else annex_creek_water
		var water_materials: Array=[water,transparent_water]
		if annex_creek_water!=null: water_materials.append_array([annex_creek_water,annex_creek_premium])
		for mat in water_materials:
			mat.set_shader_parameter("motion_scale",0.0 if reduce else 1.0)
			mat.set_shader_parameter("rain",wet if rain_amount<0.0 else rain_amount)
			mat.set_shader_parameter("wind",wind)
			mat.set_shader_parameter("daylight",daylight)
		transparent_water.set_shader_parameter("water_detail",0.65 if quality=="high" else 1.0)
		if annex_creek_premium!=null: annex_creek_premium.set_shader_parameter("water_detail",0.65 if quality=="high" else 1.0)
		for mat in water_materials:
			mat.set_shader_parameter("sky_zenith",sky.get("zenith",Color("#397cb9")))
			mat.set_shader_parameter("sky_horizon",sky.get("horizon",Color("#b8d7e9")))
			mat.set_shader_parameter("sun_dir",sky.get("sun_dir",Vector3.UP))
			mat.set_shader_parameter("cloud_cover",float(sky.get("cloud",0.1)))
	if is_instance_valid(nature): nature.call("presentation",p,reduce,quality,wind,wet,float(sky.get("snow",0.0)),bool(sky.get("artist_vegetation",true)))
	if annex_environment.ready: _ae12_climate(wet,float(sky.get("snow",0.0)))

func _ae12_climate(wet: float,snow: float) -> void:
	var season: Vector4=nature.get("season_state") if is_instance_valid(nature) else Vector4(0,1,0,0)
	var signature: Array=[roundi(season.z*100.0),roundi(wet*100.0),roundi(snow*100.0)]
	if signature==annex_climate_signature: return
	annex_climate_signature=signature
	if ground_art!=null and ground_art.get("land_material")!=null:
		ground_art.get("land_material").set_shader_parameter("annex_dryness",season.z)
	if annex_horizon_material!=null:
		annex_horizon_material.set_shader_parameter("seasonal_dryness",season.z)
		annex_horizon_material.set_shader_parameter("wetness",wet)
		annex_horizon_material.set_shader_parameter("snow_cover",snow)
