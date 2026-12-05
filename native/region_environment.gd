extends Node3D
# Presentation-only decorations; the browser is still authoritative for all
# gameplay positions, doors, collision, quest anchors and region gating.
const BOTANY=preload("res://region_botany.gd")
const HF_GROUND=preload("res://hf1_ground_models.gd")
const HF1=preload("res://hf1_trees.gd")
var authored=HF1.new()
const HF1_NATURAL=["daisy","sorrel","wheat","stubble","mushroom","fern","reed","shell","cattail","moss","frostfern","pinecone","rubble","lichen","shavings","autumn","quartz","alpine","driftwood","orchid"]
var hf1_missing: Dictionary={}
var hf1_seen: Dictionary={}
const STEP: float=3.0
const FIELD_RES: int=128
var world: Node3D
var profiles: Dictionary={}
var protected_points: Dictionary={}
var plans: Dictionary={}
var cells: Dictionary={}
var meshes: Dictionary={}
var plant_material: ShaderMaterial
var rigid_material: ShaderMaterial
var ready_for_detail: bool=false
var field: ImageTexture
var canopy_field: ImageTexture
const COMPACT=["brickwright","greywatch","market","barleyfield"]
const CELL_LIMIT: int=36
var focus:=Vector2(INF,INF)
var focus_cell:=Vector2i(999,999)
var pending: Array[Vector2i]=[]
var managed_streaming: bool=false
var uniform_signature: Array=[]
var last_quality: String=""
var landmarks: Dictionary={}
var anchor_points: Dictionary={}
var region_coverage: Dictionary={}
var max_instance_count: int=0

static func read_profiles() -> Dictionary:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/region_environment.json"))
	return parsed if parsed is Dictionary else {}

static func hash_point(x: int,z: int,salt: int=0) -> int:
	return posmod((x*73856093)^(z*19349663)^(salt*83492791),2147483647)

func open(source: Node3D,data: Dictionary) -> void:
	world=source
	profiles=read_profiles()
	if profiles.size()!=13 or not profiles.has("alderwick"):
		push_warning("HD7 regional profiles unavailable; retaining original scenery")
		return
	for row in data.get("landmarks",[]):
		if row.size()>=3: landmarks[str(row[0])]=Vector2(float(row[1]),float(row[2]))
	for id in profiles:
		anchor_points[id]=[]
		for name in profiles[id]["anchors"]:
			if landmarks.has(name): anchor_points[id].append(landmarks[name])
	for list in [data.get("people",[]),preload("res://quest_footprints.gd").unique(data.get("questSites",[]),false),data.get("curiosities",[]),data.get("rooms",[]),data.get("frontierLandmarks",[]),world.get("gameplay_catalog").get("combat",{}).get("sites",[])]:
		for item in list:
			if item is Dictionary and item.has("x") and item.has("z"):
				var radius: float=1.5
				if item.has("w") and item.has("d"): radius=maxf(float(item["w"]),float(item["d"]))*0.5+0.7
				if item.has("gate") and item.has("rare"): radius=2.0
				_protect(Vector2(float(item["x"]),float(item["z"])),radius)
	for item in data.get("mapObjects",[]):
		if item.has("x") and item.has("z"):
			var radius: float=float(item.get("r",maxf(float(item.get("w",0)),float(item.get("d",0)))*0.5))
			_protect(Vector2(float(item["x"]),float(item["z"])),radius+0.35)
	for gate in data.get("accessGates",[]):
		if gate.size()>2: _protect(Vector2(float(gate[1]),float(gate[2])),2.6)
	for fountain in data.get("fountains",[]):
		_protect(Vector2(float(fountain["x"]),float(fountain["z"])),float(fountain.get("r",0.5))+0.55)
	var boss: Dictionary=data.get("boss",{})
	if boss.has("x") and boss.has("z"): _protect(Vector2(float(boss["x"]),float(boss["z"])),2.0)
	plant_material=ShaderMaterial.new()
	plant_material.shader=preload("res://region_detail.gdshader")
	plant_material.set_shader_parameter("plant",true)
	rigid_material=plant_material.duplicate() as ShaderMaterial
	rigid_material.set_shader_parameter("plant",false)
	_build_fields()
	ready_for_detail=true

func _protect(p: Vector2,radius: float) -> void:
	if not p.is_finite(): return
	for z in range(floori((p.y-radius)/4.0),floori((p.y+radius)/4.0)+1):
		for x in range(floori((p.x-radius)/4.0),floori((p.x+radius)/4.0)+1):
			var key:=Vector2i(x,z)
			if not protected_points.has(key): protected_points[key]=[]
			protected_points[key].append([p,radius])

func _build_fields() -> void:
	var image:=Image.create_empty(FIELD_RES,FIELD_RES,false,Image.FORMAT_RGBA8)
	var palette:=Image.create_empty(FIELD_RES,FIELD_RES,false,Image.FORMAT_RGB8)
	var edge: float=float(world.get("edge"))
	for z in range(FIELD_RES):
		for x in range(FIELD_RES):
			var p:=Vector2((float(x)+0.5)/FIELD_RES*2.0-1.0,(float(z)+0.5)/FIELD_RES*2.0-1.0)*edge
			var id: String=world.call("gate",p)
			var style: Dictionary=profiles.get(id,profiles["alderwick"])
			var weights: Array=style["blend"]
			var tint: Array=style["canopy"]
			image.set_pixel(x,z,Color(float(weights[0]),float(weights[1]),float(weights[2]),float(weights[3])))
			palette.set_pixel(x,z,Color(float(tint[0])*0.5,float(tint[1])*0.5,float(tint[2])*0.5))
	field=ImageTexture.create_from_image(image)
	canopy_field=ImageTexture.create_from_image(palette)

func safe(p: Vector2) -> bool:
	if maxf(absf(p.x),absf(p.y))>float(world.get("play_edge"))-0.9: return false
	if absf(p.x-float(world.call("river_x",p.y)))<float(world.get("river_width"))+0.65: return false
	if bool(world.call("bridge",p)) or float(world.call("road_distance",p.x,p.y))<0.7: return false
	for offset in [Vector2.ZERO,Vector2(0.34,0),Vector2(-0.34,0),Vector2(0,0.34),Vector2(0,-0.34)]:
		if bool(world.call("blocked",p+offset)): return false
	var key:=Vector2i(floori(p.x/4.0),floori(p.y/4.0))
	for item in protected_points.get(key,[]):
		if p.distance_to(item[0])<float(item[1]): return false
	var y: float=float(world.call("height",p.x,p.y))
	for offset in [Vector2(0.22,0),Vector2(-0.22,0),Vector2(0,0.22),Vector2(0,-0.22)]:
		if absf(float(world.call("height",p.x+offset.x,p.y+offset.y))-y)>0.11: return false
	return true

func points_for(cell: Vector2i) -> Array:
	if not ready_for_detail: return []
	if not plans.has(cell): plans[cell]=plan_cell(cell)
	return plans[cell]

func plan_cell(cell: Vector2i) -> Array:
	var result: Array=[]
	var compact_fallback: Dictionary={}
	var selected: Dictionary={}
	var size: float=float(world.get("chunk_size"))
	# A second fine lattice is limited to the four compact districts.
	# Each candidate is assigned to its actual cell after deterministic jitter.
	for spacing in [STEP,1.0]:
		var step: float=float(spacing)
		var compact: bool=step<STEP
		var first:=Vector2i(floori(float(cell.x)*size/step)-1,floori(float(cell.y)*size/step)-1)
		var last:=Vector2i(ceili(float(cell.x+1)*size/step),ceili(float(cell.y+1)*size/step))
		for z in range(first.y,last.y):
			for x in range(first.x,last.x):
				var h: int=hash_point(x,z,7)
				var jitter:=Vector2(0.06+float(h%100)*0.0045,0.06+float(int(h/100)%100)*0.0045)*step
				var point:=Vector2(float(x)*step,float(z)*step)+jitter
				if Vector2i(floori(point.x/size),floori(point.y/size))!=cell: continue
				var id: String=world.call("gate",point)
				if not profiles.has(id) or (id in COMPACT)!=compact: continue
				var style: Dictionary=profiles[id]
				var chance: float=float(style["density"])*(0.31 if compact else 0.56)
				for anchor in anchor_points.get(id,[]):
					if point.distance_to(anchor)<12.0:
						chance=minf(0.95,chance+(0.35 if compact else 0.28))
						break
				var chosen: bool=float(hash_point(x,z,3)%1000)/1000.0<=chance
				if not chosen and not compact: continue
				if not safe(point): continue
				var variant: int=hash_point(x,z,12)%2
				var scale: float=0.78+float(hash_point(x,z,19)%41)*0.01
				if compact: scale*=0.78
				var yaw: float=float(hash_point(x,z,21)%628)*0.01
				var detail: Dictionary={"region":id,"motif":variant,"point":point,"scale":scale,"yaw":yaw,"rank":hash_point(x,z,29)}
				var family: String=id+":"+str(variant)
				if chosen:
					result.append(detail)
					selected[family]=true
				elif not compact_fallback.has(family) or int(detail["rank"])<int(compact_fallback[family]["rank"]):
					compact_fallback[family]=detail
	for family in compact_fallback:
		if not selected.has(family): result.append(compact_fallback[family])
	# Brickwright is an unusually constrained workshop plot. Try a finer
	# half-metre grid only if the normal pass found no safe brick detail.
	var has_brick: bool=false
	for detail in result:
		if detail["region"]=="brickwright": has_brick=true;break
	if not has_brick:
		for anchor in anchor_points.get("brickwright",[]):
			var origin: Vector2=anchor
			if Vector2((cell.x+0.5)*size,(cell.y+0.5)*size).distance_to(origin)>size+6.0: continue
			for z in range(-10,11):
				for x in range(-10,11):
					var point: Vector2=origin+Vector2(x,z)*0.5
					if Vector2i(floori(point.x/size),floori(point.y/size))!=cell or world.call("gate",point)!="brickwright" or not safe(point): continue
					result.append({"region":"brickwright","motif":hash_point(x,z,12)%2,"point":point,"scale":0.62,"yaw":float(hash_point(x,z,21)%628)*0.01,"rank":hash_point(x,z,29)})
					break
				if not result.is_empty() and result[-1]["region"]=="brickwright": break
	# Cap batches deterministically, without clipping a region's only samples.
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["rank"])<int(b["rank"]))
	if result.size()>CELL_LIMIT:
		var retained: Array=[]
		var seen: Dictionary={}
		for detail in result:
			var key: String=str(detail["region"])+":"+str(detail["motif"])
			if not seen.has(key):
				seen[key]=true
				retained.append(detail)
		for detail in result:
			if retained.size()>=CELL_LIMIT: break
			if not retained.has(detail): retained.append(detail)
		return retained
	return result

func _mesh_for(id: String,motif: int) -> ArrayMesh:
	var key: String=id+":"+str(motif)
	if meshes.has(key): return meshes[key]
	var style: Dictionary=profiles[id]
	var kind: String=str(style["motifs"][motif])
	var mesh: ArrayMesh=BOTANY.make(kind,Color(style["colors"][motif]),motif)
	var approved: ArrayMesh=null
	var scan_id: String=str({"orchid":"orchid","mushroom":"mushroom","pinecone":"cone","wheat":"wheat","stubble":"wheat","reed":"reed","cattail":"cattail","shell":"shell","quartz":"quartz","daisy":"white_flower"}.get(kind,""))
	if not scan_id.is_empty(): approved=HF_GROUND.fit(scan_id,mesh.get_aabb())
	if approved==null and kind=="reed": approved=HF_GROUND.fit("cattail",mesh.get_aabb())
	if approved!=null:
		meshes[key]=approved
		hf1_seen[kind]=true
		return approved
	var source_key: String=str({"daisy":"flowers","alpine":"flowers","orchid":"flowers","fern":"fern","frostfern":"fern","sorrel":"bush"}.get(kind,""))
	if not source_key.is_empty():
		var artist_key: String=source_key+":"+str(motif%2)+":near"
		if authored.eligible(artist_key): approved=authored.fit(artist_key,[mesh],true)
	else:
		var scan: String=str({"moss":"moss","lichen":"moss","rubble":"boulder","driftwood":"log","shavings":"bark_debris","autumn":"leaf","quartz":"stone_set"}.get(kind,""))
		if not scan.is_empty(): approved=HF_GROUND.fit(scan,mesh.get_aabb())
	if approved!=null:
		meshes[key]=approved
		hf1_seen[kind]=true
		return approved
	if kind in HF1_NATURAL:
		if not hf1_missing.has(kind):
			hf1_missing[kind]=true
			push_warning("HF1 missing regional artist model: "+kind)
		return null
	mesh.surface_set_material(0,plant_material if BOTANY.is_plant(kind) else rigid_material)
	meshes[key]=mesh
	return mesh

func _load(cell: Vector2i) -> void:
	if cells.has(cell) or not ready_for_detail: return
	var root:=Node3D.new()
	add_child(root)
	cells[cell]=root
	var groups: Dictionary={}
	var points: Array=points_for(cell)
	for entry in points:
		var key: String=str(entry["region"])+":"+str(entry["motif"])
		if not groups.has(key): groups[key]=[]
		groups[key].append(entry)
	for key in groups:
		var id: String=key.get_slice(":",0)
		var motif: int=int(key.get_slice(":",1))
		var entries: Array=groups[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var chosen: ArrayMesh=_mesh_for(id,motif)
		if chosen==null: continue
		mm.mesh=chosen
		mm.instance_count=entries.size()
		for i in range(entries.size()):
			var e: Dictionary=entries[i]
			var p: Vector2=e["point"]
			var y: float=float(world.call("height",p.x,p.y))
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,float(e["yaw"])).scaled(Vector3.ONE*float(e["scale"])),Vector3(p.x,y+0.012,p.y)))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=0.4
		node.set_meta("region",id)
		node.set_meta("count",entries.size())
		root.add_child(node)
		region_coverage[id]=int(region_coverage.get(id,0))+entries.size()
		if not last_quality.is_empty(): _quality(node,last_quality)
	if not last_quality.is_empty():
		root.visible=last_quality!="classic" and maxi(absi(cell.x-focus_cell.x),absi(cell.y-focus_cell.y))<=(1 if last_quality=="balanced" else 2)
	max_instance_count=maxi(max_instance_count,points.size())

func _quality(node: MultiMeshInstance3D,quality: String) -> void:
	var count: int=int(node.get_meta("count"))
	node.multimesh.visible_instance_count=ceili(count*(0.55 if quality=="balanced" else 1.0))
	node.visible=quality!="classic"

func stream_at(p: Vector2,immediate: bool=false) -> void:
	if not ready_for_detail: return
	var size: float=float(world.get("chunk_size"))
	var cell:=Vector2i(floori(p.x/size),floori(p.y/size))
	if cell==focus_cell and not immediate: return
	focus_cell=cell
	focus=Vector2(INF,INF)
	pending.clear()
	for key in cells.keys():
		if maxi(absi(key.x-cell.x),absi(key.y-cell.y))>2:
			for node in cells[key].get_children():
				var id: String=str(node.get_meta("region"))
				region_coverage[id]=maxi(0,int(region_coverage.get(id,0))-int(node.get_meta("count")))
			cells[key].hide()
			cells[key].queue_free()
			cells.erase(key)
	for r in range(3):
		for z in range(-r,r+1):
			for x in range(-r,r+1):
				if maxi(absi(x),absi(z))!=r: continue
				var key:=cell+Vector2i(x,z)
				if cells.has(key): continue
				if absf(float(key.x)*size)>float(world.get("edge"))+size or absf(float(key.y)*size)>float(world.get("edge"))+size: continue
				if immediate and r==0: _load(key)
				else: pending.append(key)

func _process(_dt: float) -> void:
	if not managed_streaming: stream_one()

func stream_one() -> void:
	if not pending.is_empty(): _load(pending.pop_front())

func presentation(p: Vector3,quality: String,wind: Vector2,reduce: bool,wet: float,snow: float) -> void:
	if not ready_for_detail: return
	var signature: Array=[wind.snapped(Vector2.ONE*0.02),reduce,roundi(wet*100.0),roundi(snow*100.0)]
	if signature!=uniform_signature:
		uniform_signature=signature
		authored.climate(wind,reduce,wet,snow)
		plant_material.set_shader_parameter("wind",wind)
		plant_material.set_shader_parameter("motion",0.0 if reduce else 1.0)
		for mat in [plant_material,rigid_material]:
			mat.set_shader_parameter("wet",wet)
			mat.set_shader_parameter("snow",snow)
	if quality!=last_quality:
		last_quality=quality
		focus=Vector2(INF,INF)
		for cell in cells.values():
			for node in cell.get_children(): _quality(node,quality)
	if focus.is_finite() and focus.distance_to(Vector2(p.x,p.z))<2.0: return
	focus=Vector2(p.x,p.z)
	for key in cells:
		var distance: int=maxi(absi(key.x-focus_cell.x),absi(key.y-focus_cell.y))
		cells[key].visible=distance<= (1 if quality=="balanced" else 2) and quality!="classic"
