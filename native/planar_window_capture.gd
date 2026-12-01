extends Node
# R1.3: one bounded capture, no per-pane cameras. R1.4 will add a full
# frame-budget scheduler. No rendering, allocation or readback in headless.
const GLASS_LAYER: int=128
const SIZE:=Vector2i(384,256)
const INTERVAL_MS: int=200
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

static func select(samples: Array,eye: Camera3D,player: Vector3) -> Dictionary:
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
	if is_instance_valid(view): view.render_target_update_mode=SubViewport.UPDATE_DISABLED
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
	material.set_shader_parameter("planar_image",view.get_texture())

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
	# SSR, SSAO, SSIL, SDFGI, glow and volumetric fog stay disabled in
	# the secondary environment. Do not mutate the primary environment.

func tick(samples: Array,eye: Camera3D,player: Vector3,quality: String) -> void:
	if quality not in ["high","ultra","cinematic"] or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus" or not is_instance_valid(eye):
		stop()
		return
	enabled=true
	var now: int=Time.get_ticks_msec()
	if pending or now<next_capture: return
	next_capture=now+INTERVAL_MS
	var selected: Dictionary=select(samples,eye,player)
	if selected.is_empty():
		stop()
		# Avoid repeating the expensive selection every frame when empty.
		next_capture=now+INTERVAL_MS
		return
	var candidate: Dictionary=plan(selected["point"],selected["normal"],eye.global_position)
	if candidate.is_empty():
		stop()
		next_capture=now+INTERVAL_MS
		return
	if not is_instance_valid(view): _create_view(eye.get_world_3d())
	var env: Environment=eye.environment
	if env==null: env=eye.get_world_3d().environment
	_sync_environment(env)
	mirror.global_transform=candidate["transform"]
	mirror.set_frustum(candidate["height"],candidate["offset"],candidate["near"],candidate["near"]+FAR_DISTANCE)
	# Derive the exact world-plane -> texture mapping from Godot itself,
	# rather than assuming matrix packing, Vulkan Y conventions or offset sign.
	var point: Vector3=candidate["point"]
	var origin: Vector2=mirror.unproject_position(point)/Vector2(SIZE)
	if not origin.is_finite() or origin.distance_to(Vector2(0.5,0.5))>0.05:
		mirror.set_frustum(candidate["height"],-Vector2(candidate["offset"]),candidate["near"],candidate["near"]+FAR_DISTANCE)
		origin=mirror.unproject_position(point)/Vector2(SIZE)
	if not origin.is_finite() or origin.distance_to(Vector2(0.5,0.5))>0.05:
		stop()
		next_capture=now+INTERVAL_MS
		return
	candidate["uv_origin"]=origin
	candidate["uv_right"]=mirror.unproject_position(point+Vector3(candidate["right"]))/Vector2(SIZE)-origin
	candidate["uv_up"]=mirror.unproject_position(point+Vector3(candidate["up"]))/Vector2(SIZE)-origin
	# Keep the old image only until the new render begins. Never display a
	# texture from one plane with metadata from a different one.
	material.set_shader_parameter("planar_active",false)
	pending=true
	generation+=1
	var ticket: int=generation
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if ticket!=generation or not enabled or not is_inside_tree(): return
	pending=false
	published=candidate
	material.set_shader_parameter("planar_point",candidate["point"])
	material.set_shader_parameter("planar_normal",candidate["normal"])
	material.set_shader_parameter("planar_right",candidate["right"])
	material.set_shader_parameter("planar_up",candidate["up"])
	material.set_shader_parameter("planar_eye",candidate["eye"])
	material.set_shader_parameter("planar_uv_origin",candidate["uv_origin"])
	material.set_shader_parameter("planar_uv_right",candidate["uv_right"])
	material.set_shader_parameter("planar_uv_up",candidate["uv_up"])
	material.set_shader_parameter("planar_active",true)

func _exit_tree() -> void:
	stop()
