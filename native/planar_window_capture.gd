extends Node
# R1.4: two reusable buffers, at most one capture in flight.
# No rendering, allocation or readback in headless.
const GLASS_LAYER: int=128
const SIZE:=Vector2i(384,256)
const RANGE: float=10.0
const PLANE_HEIGHT: float=3.0
const FAR_DISTANCE: float=36.0
var view: SubViewport
var mirror: Camera3D
var capture_env: Environment
var material: ShaderMaterial
var pending: bool=false
var generation: int=0
var next_capture: int=0
var published: Dictionary={}
var enabled: bool=false
const POLICY=preload("res://window_capture_budget.gd")
var slots: Array[Dictionary]=[]
var front: int=-1
var writing: int=-1
var pressure: int=0
var frame_ratio: float=1.0
var budget_clock: float=0.0
var slow_windows: int=0
var fast_windows: int=0
var blocked_until: int=0
var paused: bool=false
var captures: int=0
var deferrals: int=0
var last_capture_ms: int=0
var capture_started: int=0
var last_size: Vector2i=Vector2i.ZERO
const CLIMATE=preload("res://window_climate.gd")
var current_climate: Vector4=Vector4(1,0.1,0,0)

func set_climate(value: Vector4) -> void:
	if current_climate.is_equal_approx(value): return
	current_climate=value
	if not published.is_empty():
		material.set_shader_parameter("planar_climate_weight",CLIMATE.confidence(published["climate"],value))
		if CLIMATE.refresh(published["climate"],value):
			next_capture=mini(next_capture,Time.get_ticks_msec()+100)

func configure(delta: float,target: int,blocked: bool,streaming: bool) -> void:
	paused=blocked
	if blocked:
		stop()
		return
	if streaming:
		var now: int=Time.get_ticks_msec()
		if not pending and now>=next_capture and now>=blocked_until: deferrals+=1
		blocked_until=now+120
	if delta<=0.0 or not is_finite(delta): return
	delta=minf(delta,0.25)
	var ratio: float=delta*float(clampi(target,30,144))
	frame_ratio=lerpf(frame_ratio,ratio,1.0-exp(-delta*3.0))
	budget_clock+=delta
	if budget_clock<0.65: return
	budget_clock=0.0
	slow_windows=slow_windows+1 if frame_ratio>1.15 else 0
	fast_windows=fast_windows+1 if frame_ratio<=1.05 else 0
	var next: int=POLICY.pressure_step(pressure,frame_ratio,slow_windows,fast_windows)
	if next!=pressure:
		pressure=next
		slow_windows=0
		fast_windows=0

func ready(now: int) -> bool:
	return not paused and not pending and now>=next_capture and now>=blocked_until

func metrics() -> Dictionary:
	return {"pressure":pressure,"captures":captures,"deferrals":deferrals,
		"capture_latency_ms":last_capture_ms,"width":last_size.x,"height":last_size.y,
		"active":not published.is_empty(),"buffers":slots.size(),"frame_ratio":frame_ratio}


static func plan(point: Vector3,normal: Vector3,eye: Vector3) -> Dictionary:
	var n: Vector3=normal.normalized()
	if absf(n.y)>0.30 or n.length_squared()<0.9: return {}
	var distance: float=(eye-point).dot(n)
	if distance<0.25 or distance>RANGE: return {}
	var right: Vector3=n.cross(Vector3.UP).normalized()
	var up: Vector3=right.cross(n).normalized()
	var origin: Vector3=eye-2.0*distance*n
	var near: float=distance+0.025
	var ratio: float=near/distance
	var offset:=Vector2((point-origin).dot(right),(point-origin).dot(up))*ratio
	var basis:=Basis(right,up,-n)
	return {"point":point,"normal":n,"right":right,"up":up,"eye":eye,
		"transform":Transform3D(basis,origin),"near":near,"height":PLANE_HEIGHT*ratio,"offset":offset}

static func select(samples: Array,eye: Camera3D,player: Vector3,previous: Dictionary={}) -> Dictionary:
	var best: Dictionary={}
	var score: float=-1.0
	var rect: Rect2=eye.get_viewport().get_visible_rect()
	for sample in samples:
		var point: Vector3=sample["point"]
		var normal: Vector3=sample["normal"]
		if player.distance_squared_to(point)>RANGE*RANGE: continue
		if eye.is_position_behind(point): continue
		var distance: float=eye.global_position.distance_to(point)
		var facing: float=(eye.global_position-point).normalized().dot(normal)
		if facing<0.22 or distance>RANGE: continue
		var screen: Vector2=eye.unproject_position(point)
		if not rect.grow(20.0).has_point(screen): continue
		var center_weight: float=1.0/(1.0+screen.distance_to(rect.get_center())/maxf(1.0,rect.size.y))
		var value: float=float(sample["area"])*facing*center_weight/maxf(0.25,distance*distance)
		value=POLICY.selection_weight(sample,previous,value)
		if value>score:
			score=value
			best=sample
	return best

func setup(mat: ShaderMaterial) -> void:
	material=mat

func stop() -> void:
	# Invalidate outstanding post-draw callbacks before hiding old images.
	if not enabled and not pending and published.is_empty(): return
	generation+=1
	enabled=false
	pending=false
	published.clear()
	next_capture=0
	for slot in slots:
		var target: SubViewport=slot["view"]
		if is_instance_valid(target): target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	front=-1
	writing=-1
	if material!=null: material.set_shader_parameter("planar_active",false)

func _create_view(world: World3D) -> void:
	view=SubViewport.new()
	view.name="R1PlanarCapture"
	view.size=SIZE
	view.world_3d=world
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.transparent_bg=false
	view.gui_disable_input=true
	view.canvas_cull_mask=0
	view.use_hdr_2d=true
	view.positional_shadow_atlas_size=0
	view.mesh_lod_threshold=3.0
	add_child(view)
	mirror=Camera3D.new()
	mirror.name="ReflectedEye"
	mirror.cull_mask=1048575 & ~GLASS_LAYER
	mirror.keep_aspect=Camera3D.KEEP_HEIGHT
	view.add_child(mirror)
	mirror.make_current()
	capture_env=Environment.new()
	capture_env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	mirror.environment=capture_env
	slots.append({"view":view,"camera":mirror,"environment":capture_env})

func _acquire(world: World3D,size: Vector2i) -> void:
	writing=1 if front==0 else 0
	if slots.size()<=writing: _create_view(world)
	var slot: Dictionary=slots[writing]
	view=slot["view"]
	mirror=slot["camera"]
	capture_env=slot["environment"]
	# Only resize the unpublished buffer; the old texture stays valid.
	if view.size!=size: view.size=size


func _sync_environment(source: Environment) -> void:
	if source==null: return
	capture_env.background_mode=source.background_mode
	capture_env.background_color=source.background_color
	capture_env.sky=source.sky
	capture_env.ambient_light_source=source.ambient_light_source
	capture_env.ambient_light_color=source.ambient_light_color
	capture_env.ambient_light_energy=source.ambient_light_energy
	capture_env.ambient_light_sky_contribution=source.ambient_light_sky_contribution
	capture_env.reflected_light_source=source.reflected_light_source
	CLIMATE.copy_fog(capture_env,source)
	# SSR, SSAO, SSIL, SDFGI, glow and volumetric fog stay disabled in
	# the secondary environment. Do not mutate the primary environment.

func tick(samples: Array,eye: Camera3D,player: Vector3,quality: String) -> void:
	if quality not in ["high","ultra","cinematic"] or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus" or not is_instance_valid(eye):
		stop()
		return
	enabled=true
	var now: int=Time.get_ticks_msec()
	if not ready(now):
		deferrals+=1
		return
	var movement: float=1.0 if published.is_empty() else eye.global_position.distance_to(published["eye"])
	var interval: int=POLICY.interval(quality,pressure,movement)
	next_capture=now+interval
	var selected: Dictionary=select(samples,eye,player,published)
	if selected.is_empty():
		stop()
		# Avoid repeating the expensive selection every frame when empty.
		next_capture=now+interval
		return
	var candidate: Dictionary=plan(selected["point"],selected["normal"],eye.global_position)
	if candidate.is_empty():
		stop()
		next_capture=now+interval
		return
	var size: Vector2i=POLICY.tier(quality,pressure)["size"]
	_acquire(eye.get_world_3d(),size)
	var env: Environment=eye.environment
	if env==null: env=eye.get_world_3d().environment
	_sync_environment(env)
	mirror.global_transform=candidate["transform"]
	mirror.set_frustum(candidate["height"],candidate["offset"],candidate["near"],candidate["near"]+FAR_DISTANCE)
	# Derive the exact world-plane -> texture mapping from Godot itself,
	# rather than assuming matrix packing, Vulkan Y conventions or offset sign.
	var point: Vector3=candidate["point"]
	var origin: Vector2=mirror.unproject_position(point)/Vector2(view.size)
	if not origin.is_finite() or origin.distance_to(Vector2(0.5,0.5))>0.05:
		mirror.set_frustum(candidate["height"],-Vector2(candidate["offset"]),candidate["near"],candidate["near"]+FAR_DISTANCE)
		origin=mirror.unproject_position(point)/Vector2(view.size)
	if not origin.is_finite() or origin.distance_to(Vector2(0.5,0.5))>0.05:
		stop()
		next_capture=now+interval
		return
	candidate["uv_origin"]=origin
	candidate["uv_right"]=mirror.unproject_position(point+Vector3(candidate["right"]))/Vector2(view.size)-origin
	candidate["uv_up"]=mirror.unproject_position(point+Vector3(candidate["up"]))/Vector2(view.size)-origin
	# Keep the published buffer and its matching transform intact until the
	# new render completes. The shader handles stale camera/plane fade.
	capture_started=now
	pending=true
	generation+=1
	var ticket: int=generation
	candidate["climate"]=current_climate
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if ticket!=generation or not enabled or not is_inside_tree(): return
	pending=false
	front=writing
	writing=-1
	published=candidate
	captures+=1
	last_size=view.size
	last_capture_ms=Time.get_ticks_msec()-capture_started
	material.set_shader_parameter("planar_image",view.get_texture())
	material.set_shader_parameter("planar_point",candidate["point"])
	material.set_shader_parameter("planar_normal",candidate["normal"])
	material.set_shader_parameter("planar_right",candidate["right"])
	material.set_shader_parameter("planar_up",candidate["up"])
	material.set_shader_parameter("planar_eye",candidate["eye"])
	material.set_shader_parameter("planar_uv_origin",candidate["uv_origin"])
	material.set_shader_parameter("planar_uv_right",candidate["uv_right"])
	material.set_shader_parameter("planar_uv_up",candidate["uv_up"])
	material.set_shader_parameter("planar_climate_weight",CLIMATE.confidence(candidate["climate"],current_climate))
	material.set_shader_parameter("planar_active",true)

func _exit_tree() -> void:
	stop()
