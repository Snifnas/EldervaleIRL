extends Node
# A bounded optical portal into the actual exported room geometry. It never
# instantiates a gameplay room, NPC, save coordinator or interaction logic.
const SELECTOR=preload("res://planar_window_capture.gd")
const HD=preload("res://architecture_hd.gd")
const HOME=preload("res://home_rules.gd")
const SIZE:=Vector2i(640,448)
var material: ShaderMaterial
var view: SubViewport
var camera: Camera3D
var environment: Environment
var model: Node3D
var lamps: Array[OmniLight3D]=[]
var room_key: String=""
var pending: bool=false
var active: bool=false
var paused: bool=false
var next_capture: int=0
var generation: int=0
var previous: Dictionary={}
var published: Dictionary={}
var last_day: float=-1.0

func setup(mat: ShaderMaterial) -> void:
	material=mat

static func match_room(point: Vector3,normal: Vector3,rooms: Array) -> Dictionary:
	var best: Dictionary={}
	var score: float=INF
	for row in rooms:
		if row.get("plans",[]).is_empty() or row.get("native_archive",false): continue
		var rel:=Vector2(point.x-float(row["x"]),point.z-float(row["z"]))
		var half:=Vector2(float(row["w"]),float(row["d"]))*0.5
		if half.x<=0.1 or half.y<=0.1: continue
		var along_x: bool=absf(normal.x)>absf(normal.z)
		var outward: float=rel.x*signf(normal.x) if along_x else rel.y*signf(normal.z)
		var width: float=half.x if along_x else half.y
		var sideways: float=absf(rel.y) if along_x else absf(rel.x)
		var limit: float=half.y if along_x else half.x
		if outward<width*0.50 or absf(outward-width)>0.85 or sideways>limit+0.35: continue
		var error: float=absf(outward-width)+maxf(0.0,sideways-limit)*2.0
		if error<score:
			score=error
			best=row
	return best

static func placement(point: Vector3,normal: Vector3,eye: Vector3,row: Dictionary,plan: Dictionary,base_y: float,floor_number: int) -> Dictionary:
	var n:=Vector3(signf(normal.x),0,0) if absf(normal.x)>absf(normal.z) else Vector3(0,0,signf(normal.z))
	var right: Vector3=Vector3.UP.cross(n).normalized()
	var exterior_width: float=float(row["d"] if absf(n.x)>0.5 else row["w"])
	var interior_width: float=float(plan["d"] if absf(n.x)>0.5 else plan["w"])
	var half_depth: float=float(plan["w"] if absf(n.x)>0.5 else plan["d"])*0.5
	var scale_factor: float=clampf(interior_width/maxf(exterior_width,0.2),0.65,2.2)
	var horizontal: float=(point-Vector3(float(row["x"]),point.y,float(row["z"]))).dot(right)*scale_factor
	var local_point: Vector3=n*half_depth+right*clampf(horizontal,-interior_width*0.48,interior_width*0.48)
	local_point.y=clampf(point.y-base_y-float(floor_number)*3.2,0.45,2.55)
	var local_eye: Vector3=local_point+(eye-point)*scale_factor
	var distance: float=(local_eye-local_point).dot(n)
	if distance<0.24 or distance>24.0: return {}
	var near_clip: float=distance+0.18
	var ratio: float=near_clip/distance
	var shift:=Vector2((local_point-local_eye).dot(right),(local_point-local_eye).y)*ratio
	return {"point":point,"normal":n,"right":right,"up":Vector3.UP,"eye":eye,
		"local":local_point,"scale":scale_factor,"transform":Transform3D(Basis(right,Vector3.UP,n),local_eye),
		"near":near_clip,"height":3.8*scale_factor*ratio,"offset":shift}

func _create_view() -> void:
	view=SubViewport.new()
	view.name="ActualInteriorTransmission"
	view.size=SIZE
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.gui_disable_input=true
	view.canvas_cull_mask=0
	view.positional_shadow_atlas_size=0
	view.use_hdr_2d=true
	add_child(view)
	camera=Camera3D.new()
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	view.add_child(camera)
	camera.make_current()
	environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#151510")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#e4d8c6")
	environment.ambient_light_energy=0.28
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	camera.environment=environment

func _glb(path: String) -> Node3D:
	if not FileAccess.file_exists(path): return null
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(path).decompress_dynamic(100*1024*1024,FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty(): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	return doc.generate_scene(state) as Node3D

func _clear_model() -> void:
	if is_instance_valid(model):
		view.remove_child(model)
		model.queue_free()
	model=null
	lamps.clear()
	room_key=""
	last_day=-1.0

func _home_slots(root: Node3D,tier: int,groups: Dictionary) -> void:
	for node in root.find_children("*","Node3D",true,false):
		var name_key: String=str(node.name).to_lower().replace("_","-")
		if not name_key.begins_with("home-slot-"): continue
		var key: String=name_key.trim_prefix("home-slot-")
		if not groups.has(key): groups[key]={}
		groups[key][tier]=node

func _load_room(row: Dictionary,plan: Dictionary,floor_number: int,catalog: Dictionary,state: Dictionary,key: String) -> bool:
	if not is_instance_valid(view): _create_view()
	_clear_model()
	var file: String="res://assets/world/"+str(plan.get("file",""))
	var variants: Dictionary=catalog.get("home",{}).get("variants",{})
	var floors: Array=variants.get("floors",[])
	var files: Array=[]
	if row.get("type")=="player-home" and variants.get("room")==row.get("id") and floor_number<floors.size():
		files=floors[floor_number]
		if files.size()==4: file="res://data/"+str(files[0]["file"])
	var root: Node3D=_glb(file)
	if root==null: return false
	model=Node3D.new()
	view.add_child(model)
	model.add_child(root)
	HD.dress_interior(root)
	if files.size()==4:
		var groups: Dictionary={}
		_home_slots(root,0,groups)
		var equipped: Dictionary=HOME.state(catalog,state).get("equipped",{})
		var tiers: Dictionary={}
		for slot in groups:
			var tier: int=clampi(int(equipped.get(slot,0)),0,3)
			if tier>0: tiers[tier]=true
		for tier in tiers:
			var variant: Node3D=_glb("res://data/"+str(files[int(tier)]["file"]))
			if variant==null: continue
			model.add_child(variant)
			HD.dress_interior(variant)
			_home_slots(variant,int(tier),groups)
		for slot in groups:
			var desired: int=clampi(int(equipped.get(slot,0)),0,3)
			if not groups[slot].has(desired): desired=0
			for tier in groups[slot]: groups[slot][tier].visible=int(tier)==desired
	var profile: Dictionary=HD.room_profile(str(row.get("type","home")))
	for entry in plan.get("lights",[]):
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(float(entry["x"]),float(entry["y"]),float(entry["z"]))
		lamp.light_color=Color(profile["warm"])
		lamp.omni_range=float(profile["range"])
		lamp.light_energy=float(profile["lamp"])*0.6
		lamp.shadow_enabled=false
		model.add_child(lamp)
		lamps.append(lamp)
	room_key=key
	return true

func stop() -> void:
	generation+=1
	active=false
	pending=false
	previous.clear()
	published.clear()
	if is_instance_valid(view): view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if material!=null: material.set_shader_parameter("interior_active",false)

func tick(samples: Array,eye: Camera3D,player: Vector3,world: Node3D,quality: String,day: float) -> void:
	if paused or pending or not is_instance_valid(eye): return
	var now: int=Time.get_ticks_msec()
	if now<next_capture: return
	next_capture=now+(380 if quality in ["high","ultra","cinematic"] else 650)
	var selected: Dictionary=SELECTOR.select(samples,eye,player,previous)
	if selected.is_empty():
		stop()
		return
	var point: Vector3=selected["point"]
	var rooms: Array=world.get("data").get("rooms",[])
	var row: Dictionary=match_room(point,selected["normal"],rooms)
	if row.is_empty():
		stop()
		return
	var ground: float=float(world.call("height",float(row["x"]),float(row["z"])))
	var plans: Array=row["plans"]
	var floor_number: int=clampi(floori(maxf(0.0,point.y-ground)/3.2),0,plans.size()-1)
	var plan: Dictionary=plans[floor_number]
	var candidate: Dictionary=placement(point,selected["normal"],eye.global_position,row,plan,ground,floor_number)
	if candidate.is_empty():
		stop()
		return
	var catalog: Dictionary=world.get("gameplay_catalog")
	var state: Dictionary=world.get("state")
	var home_key: String=""
	if row.get("type")=="player-home": home_key=str(HOME.state(catalog,state).get("equipped",{}))
	var key: String=str(row["id"])+":"+str(floor_number)+":"+home_key
	if key!=room_key:
		stop()
		if not _load_room(row,plan,floor_number,catalog,state,key): return
	# Keep the real room model cached while moving along a facade.
	if absf(day-last_day)>0.04:
		last_day=day
		environment.ambient_light_energy=lerpf(0.22,0.42,day)
		for lamp in lamps: lamp.light_energy=lerpf(1.05,0.42,day)
	if not published.is_empty() and eye.global_position.distance_to(published["eye"])<0.055 and point.distance_to(published["point"])<0.08 and absf(day-float(published["day"]))<0.04:
		return
	camera.global_transform=candidate["transform"]
	camera.set_frustum(candidate["height"],candidate["offset"],candidate["near"],candidate["near"]+30.0)
	var local: Vector3=candidate["local"]
	var uv: Vector2=camera.unproject_position(local)/Vector2(view.size)
	if not uv.is_finite() or uv.distance_to(Vector2(0.5,0.5))>0.055:
		camera.set_frustum(candidate["height"],-Vector2(candidate["offset"]),candidate["near"],candidate["near"]+30.0)
		uv=camera.unproject_position(local)/Vector2(view.size)
	if not uv.is_finite() or uv.distance_to(Vector2(0.5,0.5))>0.055:
		stop()
		return
	var unit: float=candidate["scale"]
	var uv_right: Vector2=camera.unproject_position(local+Vector3(candidate["right"])*unit)/Vector2(view.size)-uv
	var uv_up: Vector2=camera.unproject_position(local+Vector3.UP*unit)/Vector2(view.size)-uv
	previous=selected
	candidate["day"]=day
	candidate["uv"]=uv
	candidate["uv_right"]=uv_right
	candidate["uv_up"]=uv_up
	pending=true
	generation+=1
	var ticket: int=generation
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	RenderingServer.frame_post_draw.connect(func(): _publish(ticket,candidate),CONNECT_ONE_SHOT)

func _publish(ticket: int,candidate: Dictionary) -> void:
	if ticket!=generation or not is_inside_tree() or not pending: return
	pending=false
	active=true
	published=candidate
	material.set_shader_parameter("interior_image",view.get_texture())
	material.set_shader_parameter("interior_point",candidate["point"])
	material.set_shader_parameter("interior_normal",candidate["normal"])
	material.set_shader_parameter("interior_right",candidate["right"])
	material.set_shader_parameter("interior_eye",candidate["eye"])
	material.set_shader_parameter("interior_uv",candidate["uv"])
	material.set_shader_parameter("interior_uv_right",candidate["uv_right"])
	material.set_shader_parameter("interior_uv_up",candidate["uv_up"])
	material.set_shader_parameter("interior_active",true)
