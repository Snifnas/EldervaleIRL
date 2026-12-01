extends Node
# R1.5: local, textured environment views. Unlike the baked triangle-colour
# atlas, these render the native world with its actual materials. Each view
# is an outward wide-angle capture with bounded box-projected parallax.
const MAX_SLOTS: int=4
const GLASS_LAYER: int=128
const FOV: float=116.0
const OFFSET: float=0.36
const BOX: float=10.0
const MAX_AGE_MS: int=22000
var material: ShaderMaterial
var slots: Array[Dictionary]=[]
var pending: bool=false
var generation: int=0
var next_capture: int=0
var captures: int=0
var paused: bool=false
var stream_block_until: int=0
const CLIMATE=preload("res://window_climate.gd")
var current_climate: Vector4=Vector4(1,0.1,0,0)

func set_climate(value: Vector4) -> void:
	if current_climate.is_equal_approx(value): return
	current_climate=value
	for i in range(slots.size()):
		var slot: Dictionary=slots[i]
		if not slot["sample"].is_empty():
			material.set_shader_parameter("env_climate_"+str(i),CLIMATE.confidence(slot["climate"],value))

static func capacity(quality: String) -> int:
	return 2 if quality=="classic" else 3 if quality=="balanced" else MAX_SLOTS

static func resolution(quality: String) -> int:
	return 256 if quality=="classic" else 384 if quality=="balanced" else 512 if quality=="high" else 768 if quality=="ultra" else 1024

static func plan(sample: Dictionary) -> Dictionary:
	var n: Vector3=sample["normal"]
	n=n.normalized()
	var p: Vector3=sample["point"]
	if absf(n.y)>0.30 or n.length_squared()<0.9: return {}
	var r: Vector3=n.cross(Vector3.UP).normalized()
	var u: Vector3=r.cross(n).normalized()
	var origin: Vector3=p+n*OFFSET
	return {"point":p,"normal":n,"origin":origin,"right":r,"up":u,
		"transform":Transform3D(Basis(r,u,-n),origin)}

static func matches(a: Dictionary,b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty(): return false
	var n: Vector3=a["normal"]
	var displacement: Vector3=b["point"]-a["point"]
	return n.dot(b["normal"])>0.997 and absf(displacement.dot(n))<0.035 and displacement.length()<2.4

static func rank(samples: Array,eye: Camera3D,player: Vector3,limit: int) -> Array:
	var candidates: Array=[]
	var rect: Rect2=eye.get_viewport().get_visible_rect()
	for sample in samples:
		var p: Vector3=sample["point"]
		var n: Vector3=sample["normal"]
		if player.distance_squared_to(p)>24.0*24.0 or eye.is_position_behind(p): continue
		var distance: float=eye.global_position.distance_to(p)
		var facing: float=(eye.global_position-p).normalized().dot(n)
		if facing<0.18 or distance>28.0: continue
		var screen: Vector2=eye.unproject_position(p)
		if not rect.grow(80.0).has_point(screen): continue
		var score: float=float(sample["area"])*facing/maxf(1.0,distance*distance)
		score/=1.0+screen.distance_to(rect.get_center())/maxf(1.0,rect.size.y)
		candidates.append({"sample":sample,"score":score})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["score"])>float(b["score"]))
	var result: Array=[]
	for candidate in candidates:
		var sample: Dictionary=candidate["sample"]
		var duplicate: bool=false
		for previous in result:
			if matches(previous,sample):
				duplicate=true
				break
		if not duplicate: result.append(sample)
		if result.size()>=limit: break
	return result

func setup(mat: ShaderMaterial) -> void:
	material=mat

func _publish_flag(index: int,active: bool) -> void:
	if material!=null: material.set_shader_parameter("env_active_"+str(index),active)

func stop() -> void:
	generation+=1
	pending=false
	next_capture=0
	for i in range(slots.size()):
		var slot: Dictionary=slots[i]
		var viewport: SubViewport=slot["view"]
		if is_instance_valid(viewport): viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		slot["sample"]={}
		_publish_flag(i,false)

func set_paused(value: bool) -> void:
	# Menus and focus changes freeze valid views instead of rebaking the
	# entire cache on resume. Interior transitions call stop explicitly.
	if value and not paused and pending:
		generation+=1
		pending=false
		for slot in slots:
			var viewport: SubViewport=slot["view"]
			viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	paused=value

func defer_streaming(now: int) -> void:
	stream_block_until=now+120

func ready(now: int) -> bool:
	return not paused and not pending and now>=next_capture and now>=stream_block_until

func _create_slot(world: World3D) -> void:
	var viewport:=SubViewport.new()
	viewport.name="R1Environment"+str(slots.size())
	viewport.size=Vector2i(256,256)
	viewport.world_3d=world
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.canvas_cull_mask=0
	viewport.gui_disable_input=true
	viewport.use_hdr_2d=RenderingServer.get_current_rendering_method()=="forward_plus"
	viewport.positional_shadow_atlas_size=0
	viewport.mesh_lod_threshold=1.5
	add_child(viewport)
	var camera:=Camera3D.new()
	camera.cull_mask=1048575 & ~GLASS_LAYER
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	viewport.add_child(camera)
	camera.make_current()
	var env:=Environment.new()
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	camera.environment=env
	slots.append({"view":viewport,"camera":camera,"environment":env,"sample":{},"stamp":0,"size":0,"light":-1.0,"climate":current_climate})

func _copy_environment(target: Environment,source: Environment) -> void:
	if source==null: return
	target.background_mode=source.background_mode
	target.background_color=source.background_color
	target.sky=source.sky
	target.ambient_light_source=source.ambient_light_source
	target.ambient_light_color=source.ambient_light_color
	target.ambient_light_energy=source.ambient_light_energy
	target.ambient_light_sky_contribution=source.ambient_light_sky_contribution
	target.reflected_light_source=source.reflected_light_source
	CLIMATE.copy_fog(target,source)

func tick(samples: Array,eye: Camera3D,player: Vector3,quality: String,daylight: float) -> void:
	if not is_instance_valid(eye) or DisplayServer.get_name()=="headless": return
	var now: int=Time.get_ticks_msec()
	if not ready(now): return
	next_capture=now+320
	var limit: int=capacity(quality)
	for i in range(limit,slots.size()):
		_publish_flag(i,false)
		slots[i]["sample"]={}
	var desired: Array=rank(samples,eye,player,limit)
	if desired.is_empty(): return
	var target: Dictionary={}
	var target_index: int=-1
	var target_size: int=resolution(quality)
	# First fill visible missing facades. Preserve valid slots still wanted.
	for sample in desired:
		var found: int=-1
		for i in range(mini(limit,slots.size())):
			if matches(slots[i]["sample"],sample):
				found=i
				break
		if found<0:
			target=sample
			break
	# Then refresh lighting and quality changes, or expired views.
	if target.is_empty():
		for sample in desired:
			for i in range(mini(limit,slots.size())):
				var slot: Dictionary=slots[i]
				if matches(slot["sample"],sample) and (now-int(slot["stamp"])>MAX_AGE_MS or CLIMATE.refresh(slot["climate"],current_climate) or int(slot["size"])!=target_size):
					target=sample
					target_index=i
					break
			if not target.is_empty(): break
	if target.is_empty(): return
	if target_index<0:
		for i in range(mini(limit,slots.size())):
			var slot: Dictionary=slots[i]
			var wanted: bool=false
			for sample in desired:
				if matches(slot["sample"],sample):
					wanted=true
					break
			if not wanted:
				target_index=i
				break
		if target_index<0 and slots.size()<limit:
			_create_slot(eye.get_world_3d())
			target_index=slots.size()-1
	if target_index<0: return
	var capture: Dictionary=plan(target)
	if capture.is_empty(): return
	var slot: Dictionary=slots[target_index]
	var viewport: SubViewport=slot["view"]
	var camera: Camera3D=slot["camera"]
	var env: Environment=eye.environment
	if env==null: env=eye.get_world_3d().environment
	_copy_environment(slot["environment"],env)
	_publish_flag(target_index,false)
	slot["sample"]={}
	var size:=Vector2i(target_size,target_size)
	if viewport.size!=size: viewport.size=size
	camera.global_transform=capture["transform"]
	camera.set_perspective(FOV,0.06,56.0)
	pending=true
	generation+=1
	var ticket: int=generation
	var captured_climate: Vector4=current_climate
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if ticket!=generation or not is_inside_tree() or paused: return
	pending=false
	slot["sample"]=capture
	slot["stamp"]=Time.get_ticks_msec()
	slot["light"]=daylight
	slot["climate"]=captured_climate
	slot["size"]=target_size
	var suffix: String=str(target_index)
	material.set_shader_parameter("env_image_"+suffix,viewport.get_texture())
	material.set_shader_parameter("env_point_"+suffix,capture["point"])
	material.set_shader_parameter("env_normal_"+suffix,capture["normal"])
	material.set_shader_parameter("env_origin_"+suffix,capture["origin"])
	material.set_shader_parameter("env_climate_"+suffix,CLIMATE.confidence(captured_climate,current_climate))
	_publish_flag(target_index,true)
	captures+=1

func metrics() -> Dictionary:
	var active: int=0
	for slot in slots:
		if not slot["sample"].is_empty(): active+=1
	return {"environment_slots":slots.size(),"environment_active":active,"environment_captures":captures}

func _exit_tree() -> void:
	stop()
