extends Node3D
signal sequence_started(events: Array[Dictionary])
signal spatial_cue(kind: String,position: Vector3,inside: bool,index: int)
signal sequence_cancelled
# LV2: bounded, pooled world-space presentation. No gameplay mutations.
# GPU particles on Forward+/Mobile, CPU fallback on Compatibility.
const RING_SHADER=preload("res://shaders/level_up_ring.gdshader")
const PROFILE=preload("res://level_up_profiles.gd")
const BEAM_SHADER=preload("res://shaders/level_up_mastery.gdshader")
const MAX_ROCKETS: int=5
const MAX_PENDING: int=3
const DURATION: float=7.0
const LAUNCH_AT: Array[float]=[0.35,1.55,2.95,4.0,5.1]
const BURST_AT: Array[float]=[0.88,2.18,3.65,4.75,5.88]
const GOLD=Color("#ffc96b")
const PALE=Color("#fff0b0")
const AMBER=Color("#ff9d3e")
var _gpu: bool=false
var _headless: bool=false
var _built: bool=false
var _active: bool=false
var _age: float=0.0
var _origin:=Vector3.ZERO
var _actor: Node3D
var _room_id: int=0
var _plan: Dictionary={}
var _pending: Array[Dictionary]=[]
var _launched: Array[bool]=[false,false,false,false,false]
var _burst: Array[bool]=[false,false,false,false,false]
var _signature: Dictionary={}
var _tier: String="normal"
var _beam: Node3D
var _beam_material: ShaderMaterial
var _textures: Dictionary={}
var _ramps: Dictionary={}
var _emitters: Array[GeometryInstance3D]=[]
var _ember_started: bool=false
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _light: OmniLight3D
var _rising: GeometryInstance3D
var _embers: GeometryInstance3D
var _rockets: Array[GeometryInstance3D]=[]
var _bursts: Array[GeometryInstance3D]=[]
var _heads: Array[Sprite3D]=[]
var _spark: ImageTexture
var _core: ImageTexture
var _quad: QuadMesh

static func plan(quality: String,inside: bool,reduced: bool,daylight: float,tier: String="normal") -> Dictionary:
	var high: bool=quality in ["high","ultra","cinematic"]
	var n: int=3 if high else 2
	var sparks: int=84 if high else 52
	var trails: int=30 if high else 18
	var rise: int=48 if high else 28
	var embers: int=38 if high else 22
	if quality=="classic":
		n=2; sparks=32; trails=12; rise=18; embers=14
	var rank: int=PROFILE.tier_rank(tier)
	if rank>0 and quality!="classic":
		sparks+=rank*7; rise+=rank*3; embers+=rank*4
	if tier=="mastery" and not inside:
		n=5 if high else 3
		sparks=mini(sparks,104); trails=mini(trails,32)
	if inside:
		n=2; sparks=mini(sparks,38); trails=mini(trails,12); rise=mini(rise,26); embers=mini(embers,18)
	if reduced:
		n=0; sparks=0; trails=0; rise=0; embers=0
	return {"rockets":n,"sparks":sparks,"trails":trails,"rise":rise,"embers":embers,
		"inside":inside,"reduced":reduced,"light":0.0 if reduced else (0.62 if inside else lerpf(1.30,0.45,clampf(daylight,0.0,1.0))),
		"budget":n*(sparks+trails)+rise+embers,"tier":tier,"duration":(6.5 if tier=="mastery" else 4.5) if reduced else PROFILE.duration(tier),"beam":tier=="mastery" and not reduced}

static func rocket_points(index: int,inside: bool) -> Array[Vector3]:
	var angle: float=0.35+float(index%3)*TAU/3.0+(0.76 if index>=3 else 0.0)
	var side:=Vector3(cos(angle),0,sin(angle))
	var start: Vector3=side*(0.24 if inside else 0.38)+Vector3.UP*(0.23 if inside else 0.32)
	var end: Vector3=side*(0.55 if inside else 1.48)+Vector3.UP*(1.55 if inside else 3.40+float(index%2)*0.38)
	return [start,end]

static func rocket_position(index: int,inside: bool,t: float) -> Vector3:
	var p: Array[Vector3]=rocket_points(index,inside)
	var u: float=clampf(t,0.0,1.0)
	var pos: Vector3=p[0].lerp(p[1],1.0-pow(1.0-u,1.55))
	pos.y+=sin(u*PI)*(0.08 if inside else 0.30)
	return pos

func _ready() -> void:
	process_priority=65
	_headless=DisplayServer.get_name()=="headless"
	_gpu=RenderingServer.get_current_rendering_method()!="gl_compatibility"
	set_process(false)
	# Build once at world creation, but do not allocate rendering objects under
	# headless rule tests. No per-level shader or mesh construction.
	if not _headless: _build()

func _texture(streak: bool,shape: String="streak") -> ImageTexture:
	var image:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var p:=Vector2((float(x)+0.5)/32.0-1.0,(float(y)+0.5)/32.0-1.0)
			var r: float=p.length()
			var core: float=exp(-r*r*19.0)
			var halo: float=exp(-r*r*5.5)*0.35
			var ray: float=0.0
			if streak:
				match shape:
					"leaf":
						core=exp(-p.x*p.x*15.0-p.y*p.y*4.5)*0.65
						ray=exp(-p.x*p.x*125.0-p.y*p.y*4.0)*0.38
					"crystal":
						core=maxf(0.0,1.0-(absf(p.x)*1.6+absf(p.y)*0.85))*0.85
						ray=exp(-p.x*p.x*100.0-p.y*p.y*7.0)*0.25
					"droplet":
						core=exp(-p.x*p.x*17.0-p.y*p.y*7.0)*0.85
						ray=exp(-p.x*p.x*80.0-(p.y+0.20)*(p.y+0.20)*18.0)*0.25
					"star":
						ray=exp(-p.x*p.x*140.0-p.y*p.y*4.5)*0.64+exp(-p.y*p.y*140.0-p.x*p.x*4.5)*0.64
					"ember":
						ray=exp(-p.x*p.x*55.0-p.y*p.y*9.0)*0.50
					"mote": ray=0.0
					_:
						ray=exp(-p.x*p.x*145.0-p.y*p.y*5.5)*0.65
						ray+=exp(-p.y*p.y*170.0-p.x*p.x*13.0)*0.15
			var alpha: float=clampf(core+halo+ray,0.0,1.0)*(1.0-smoothstep(0.72,1.0,r))
			image.set_pixel(x,y,Color(1.0,1.0,1.0,alpha))
	return ImageTexture.create_from_image(image)

func _ramp() -> Gradient:
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.0,0.12,0.48,1.0])
	ramp.colors=PackedColorArray([Color(PALE,0.85),Color(GOLD,1.0),Color(AMBER,0.55),Color(AMBER,0.0)])
	return ramp

func _scale_curve() -> Curve:
	var curve:=Curve.new()
	curve.add_point(Vector2(0.0,0.65))
	curve.add_point(Vector2(0.12,1.0))
	curve.add_point(Vector2(0.65,0.64))
	curve.add_point(Vector2(1.0,0.08))
	return curve

func _particle_material() -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo=true
	m.albedo_texture=_spark
	m.emission_enabled=true
	m.emission=GOLD
	m.emission_energy_multiplier=0.65
	m.emission_texture=_spark
	return m

func _emitter(life: float,one_shot: bool,spread: float,velocity_min: float,velocity_max: float,gravity: Vector3,scale_min: float,scale_max: float,direction: Vector3) -> GeometryInstance3D:
	var node: GeometryInstance3D
	var ramp: Gradient=_ramp()
	var curve: Curve=_scale_curve()
	if _gpu:
		var gpu:=GPUParticles3D.new()
		gpu.draw_pass_1=_quad
		gpu.visibility_aabb=AABB(Vector3(-7,-4,-7),Vector3(14,12,14))
		var pm:=ParticleProcessMaterial.new()
		pm.direction=direction
		pm.spread=spread
		pm.gravity=gravity
		pm.initial_velocity_min=velocity_min
		pm.initial_velocity_max=velocity_max
		pm.scale_min=scale_min
		pm.scale_max=scale_max
		var gradient_texture:=GradientTexture1D.new()
		gradient_texture.gradient=ramp
		pm.color_ramp=gradient_texture
		var scale_texture:=CurveTexture.new()
		scale_texture.curve=curve
		pm.scale_curve=scale_texture
		gpu.process_material=pm
		node=gpu
	else:
		var cpu:=CPUParticles3D.new()
		cpu.mesh=_quad
		cpu.direction=direction
		cpu.spread=spread
		cpu.gravity=gravity
		cpu.initial_velocity_min=velocity_min
		cpu.initial_velocity_max=velocity_max
		cpu.scale_amount_min=scale_min
		cpu.scale_amount_max=scale_max
		cpu.color_ramp=ramp
		cpu.scale_amount_curve=curve
		node=cpu
	node.set("emitting",false)
	node.set("amount",1)
	node.set("lifetime",life)
	node.set("one_shot",one_shot)
	node.set("explosiveness",1.0 if one_shot else 0.0)
	node.set("local_coords",false)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=_particle_material()
	add_child(node)
	_ramps[node.get_instance_id()]=ramp
	_emitters.append(node)
	node.hide()
	return node

func _build() -> void:
	if _built: return
	_built=true
	_spark=_texture(true)
	_core=_texture(false)
	_textures["streak"]=_spark
	for shape in ["leaf","crystal","droplet","star","ember","mote"]:
		_textures[shape]=_texture(true,shape)
	_quad=QuadMesh.new()
	_quad.size=Vector2(0.15,0.15)
	_ring=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.0,2.0)
	_ring.mesh=plane
	_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_mat=ShaderMaterial.new()
	_ring_mat.shader=RING_SHADER
	_ring.material_override=_ring_mat
	add_child(_ring)
	_ring.hide()
	_beam=Node3D.new()
	add_child(_beam)
	_beam_material=ShaderMaterial.new()
	_beam_material.shader=BEAM_SHADER
	var beam_mesh:=QuadMesh.new()
	beam_mesh.size=Vector2(1.0,1.0)
	for i in range(3):
		var ribbon:=MeshInstance3D.new()
		ribbon.mesh=beam_mesh
		ribbon.material_override=_beam_material
		ribbon.rotation.y=float(i)*PI/3.0
		ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.add_child(ribbon)
	_beam.hide()
	_light=OmniLight3D.new()
	_light.light_color=GOLD
	_light.light_energy=0.0
	_light.omni_range=4.2
	_light.shadow_enabled=false
	_light.light_volumetric_fog_energy=0.0
	add_child(_light)
	_light.hide()
	_rising=_emitter(1.15,false,38.0,0.6,1.55,Vector3(0,0.20,0),0.38,0.88,Vector3.UP)
	_embers=_emitter(3.2,true,145.0,0.45,1.05,Vector3(0,-0.6,0),0.25,0.70,Vector3.UP)
	if _gpu:
		_rising.set("amount",60)
		_embers.set("amount",54)
	for i in range(MAX_ROCKETS):
		_rockets.append(_emitter(0.48,false,32.0,0.05,0.32,Vector3(0,-0.65,0),0.34,0.85,Vector3.DOWN))
		_bursts.append(_emitter(3.2,true,180.0,1.1,2.75,Vector3(0,-1.15,0),0.30,1.0,Vector3.UP))
		if _gpu:
			_rockets[i].set("amount",32)
			_bursts[i].set("amount",112)
		var head:=Sprite3D.new()
		head.texture=_core
		head.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		head.shaded=false
		head.pixel_size=0.0038
		head.modulate=PALE
		head.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(head)
		head.hide()
		_heads.append(head)

func _apply_signature(events: Array[Dictionary]) -> void:
	var lead: Dictionary=PROFILE.lead(events)
	_signature=PROFILE.skill(str(lead.get("skill","")))
	var primary: Color=_signature["primary"]
	var accent: Color=_signature["accent"]
	var mastery: bool=_tier=="mastery"
	var ring_tint: Color=GOLD if mastery else GOLD.lerp(primary,0.58)
	_ring_mat.set_shader_parameter("tint",ring_tint)
	_ring_mat.set_shader_parameter("marks_count",float(_signature["marks"]))
	_ring_mat.set_shader_parameter("ornament",float(PROFILE.tier_rank(_tier)))
	_light.light_color=ring_tint
	_beam_material.set_shader_parameter("tint",GOLD.lerp(primary,0.20))
	for node in _emitters:
		var ramp: Gradient=_ramps[node.get_instance_id()]
		ramp.colors=PackedColorArray([Color(PALE.lerp(primary,0.32),0.85),Color(primary,1.0),Color(accent,0.78),Color(accent,0.0)])
		var mat: StandardMaterial3D=node.material_override as StandardMaterial3D
		mat.albedo_texture=_textures.get(_signature["shape"],_spark)
		mat.emission_texture=mat.albedo_texture
		mat.emission=primary
	for i in range(MAX_ROCKETS):
		var node: GeometryInstance3D=_bursts[i]
		var gravity:=Vector3(0,minf(float(_signature["gravity"])*0.10,0.0) if _plan["inside"] else float(_signature["gravity"])*0.32,0)
		var spread: float=float(_signature["spread"])
		if node is GPUParticles3D:
			var pm: ParticleProcessMaterial=(node as GPUParticles3D).process_material as ParticleProcessMaterial
			pm.spread=spread
			pm.gravity=gravity
		elif node is CPUParticles3D:
			var cpu: CPUParticles3D=node as CPUParticles3D
			cpu.spread=spread
			cpu.gravity=gravity
		_heads[i].modulate=PALE.lerp(primary,0.45)

func _set_speed(node: GeometryInstance3D,minimum: float,maximum: float) -> void:
	if node is GPUParticles3D:
		var pm: ParticleProcessMaterial=(node as GPUParticles3D).process_material as ParticleProcessMaterial
		pm.initial_velocity_min=minimum
		pm.initial_velocity_max=maximum
	elif node is CPUParticles3D:
		var cpu: CPUParticles3D=node as CPUParticles3D
		cpu.initial_velocity_min=minimum
		cpu.initial_velocity_max=maximum

func _emit(node: GeometryInstance3D,p: Vector3,count: int) -> void:
	if count<=0: return
	node.global_position=p
	if node is GPUParticles3D:
		var gpu: GPUParticles3D=node as GPUParticles3D
		gpu.amount_ratio=clampf(float(count)/float(gpu.amount),0.0,1.0)
	elif int(node.get("amount"))!=count: node.set("amount",count)
	node.show()
	node.call("restart")
	node.set("emitting",true)

func _stop(node: GeometryInstance3D) -> void:
	node.set("emitting",false)

func _hide_emitter(node: GeometryInstance3D) -> void:
	_stop(node)
	node.hide()

func _clear_visuals() -> void:
	if not _built: return
	_hide_emitter(_rising)
	_hide_emitter(_embers)
	for i in range(MAX_ROCKETS):
		_hide_emitter(_rockets[i])
		_hide_emitter(_bursts[i])
		_heads[i].hide()
	_ring.hide()
	_beam.hide()
	_light.light_energy=0.0
	_light.hide()

func active() -> bool:
	return _active

func cancel() -> void:
	if _active: sequence_cancelled.emit()
	_pending.clear()
	_active=false
	_clear_visuals()
	_actor=null
	set_process(false)

func celebrate(events: Array[Dictionary],actor: Node3D,quality: String,room_id: int,reduced: bool,daylight: float) -> void:
	if events.is_empty() or not is_instance_valid(actor) or not actor.global_position.is_finite(): return
	if _headless or not _built: return
	var request: Dictionary={"actor":actor,"quality":quality,"room_id":room_id,"reduced":reduced,"daylight":daylight,"events":events.duplicate(true)}
	if _active:
		if _pending.size()<MAX_PENDING: _pending.append(request)
		return
	_start(request)

func _start(request: Dictionary) -> void:
	var actor: Node3D=request.get("actor")
	if not is_instance_valid(actor) or not actor.global_position.is_finite(): return
	_clear_visuals()
	_actor=actor
	_room_id=int(request["room_id"])
	_origin=actor.global_position
	var events: Array[Dictionary]=request["events"]
	_tier=PROFILE.tier(events)
	_plan=plan(str(request["quality"]),_room_id!=0,bool(request["reduced"]),float(request["daylight"]),_tier)
	_apply_signature(events)
	_age=0.0
	_launched.fill(false)
	_burst.fill(false)
	_ember_started=false
	_active=true
	_ring.global_position=_origin+Vector3.UP*0.045
	_ring.scale=Vector3(0.65,1.0,0.65)
	_ring_mat.set_shader_parameter("strength",0.0)
	_ring.show()
	if not _plan["reduced"]:
		_set_speed(_rising,0.22 if _plan["inside"] else 0.6,0.55 if _plan["inside"] else 1.55)
		_set_speed(_embers,0.18 if _plan["inside"] else 0.45,0.40 if _plan["inside"] else 1.05)
		_light.global_position=_origin+Vector3.UP*0.8
		_light.omni_range=2.3 if _plan["inside"] else 4.2
		_light.show()
		_emit(_rising,_origin+Vector3.UP*0.12,int(_plan["rise"]))
	set_process(true)
	sequence_started.emit(request["events"])

# Called by the world on live settings and room changes. Do not teleport an
# existing firework pool from outdoors into a room or keep flashing in low motion.
func context(room_id: int,reduced: bool) -> void:
	if _active and (room_id!=_room_id or (reduced and not _plan["reduced"])): cancel()

func _finish() -> void:
	_active=false
	_clear_visuals()
	while not _pending.is_empty():
		var request: Dictionary=_pending.pop_front()
		if is_instance_valid(request.get("actor")):
			_start(request)
			if _active: return
	_actor=null
	set_process(false)

func _process(delta: float) -> void:
	if not _active: return
	if not is_instance_valid(_actor) or _actor.global_position.distance_to(_origin)>9.0:
		cancel()
		return
	_age+=maxf(delta,0.0)
	var reduced: bool=bool(_plan["reduced"])
	var inside: bool=bool(_plan["inside"])
	var duration: float=float(_plan["duration"])
	if _age>=duration:
		_finish()
		return
	var grow: float=smoothstep(0.0,0.75,_age)
	var mastery: bool=_tier=="mastery"
	var rank: int=PROFILE.tier_rank(_tier)
	var fade: float=1.0-smoothstep(0.70,2.0 if reduced else (8.7 if mastery else 6.2),_age)
	var radius: float=0.85 if reduced else lerpf(0.55,1.15 if inside else 1.70+float(rank)*0.14,grow)
	_ring.scale=Vector3(radius,1.0,radius)
	_ring_mat.set_shader_parameter("phase",0.45 if reduced else grow)
	_ring_mat.set_shader_parameter("strength",smoothstep(0.0,0.26,_age)*fade*(0.32 if reduced else 0.88))
	if reduced:
		if _age>=2.0: _ring.hide()
		return
	if mastery:
		var beam_alpha: float=smoothstep(0.72,1.05,_age)*(1.0-smoothstep(6.0,8.7,_age))
		var height: float=1.55 if inside else 4.4
		_beam.global_position=_origin+Vector3.UP*height*0.5
		_beam.scale=Vector3(0.85 if inside else 1.25,height,0.85 if inside else 1.25)
		_beam_material.set_shader_parameter("strength",beam_alpha*0.82)
		_beam_material.set_shader_parameter("phase",_age)
		_beam.visible=beam_alpha>0.001
	if _age>=0.68: _stop(_rising)
	else:
		var spiral: float=_age*TAU*float(_signature["twist"])
		var orbit: float=0.28 if inside else 0.46
		_rising.global_position=_origin+Vector3(cos(spiral)*orbit,0.12+_age*0.68,sin(spiral)*orbit)
	var glow: float=0.23*smoothstep(0.0,0.4,_age)
	for i in range(int(_plan["rockets"])):
		var launch: float=LAUNCH_AT[i]
		var burst_at: float=BURST_AT[i]
		if _age>=launch and _age<burst_at:
			var p: Vector3=_origin+rocket_position(i,inside,(_age-launch)/(burst_at-launch))
			if not _launched[i]:
				_launched[i]=true
				_emit(_rockets[i],p,int(_plan["trails"]))
				_heads[i].show()
				spatial_cue.emit("launch",p,inside,i)
			_rockets[i].global_position=p
			_heads[i].global_position=p
		if _age>=burst_at and not _burst[i]:
			_burst[i]=true
			_stop(_rockets[i])
			_heads[i].hide()
			var end: Vector3=_origin+rocket_position(i,inside,1.0)
			_set_speed(_bursts[i],0.12 if inside else 0.65,0.30 if inside else 1.75)
			# Skip stale explosions after a long frame.
			if _age-burst_at<0.35:
				_emit(_bursts[i],end,int(_plan["sparks"]))
				spatial_cue.emit("burst",end,inside,i)
		if _age>=burst_at:
			glow+=exp(-(_age-burst_at)*5.5)*0.55
	if _age>=3.65 and not _ember_started:
		_ember_started=true
		if _age<4.0: _emit(_embers,_origin+Vector3.UP*(0.78 if inside else 2.70),int(_plan["embers"]))
	_light.light_energy=minf(1.0,glow)*float(_plan["light"])*(1.0-smoothstep(7.5 if mastery else 5.0,9.0 if mastery else 6.5,_age))
