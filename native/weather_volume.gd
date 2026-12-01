extends Node3D
# A small player-centred world-space precipitation volume. It never writes
# gameplay state and stops immediately indoors or with reduced motion.
var rain: GPUParticles3D
var snow: GPUParticles3D
var active_kind: String=""
var last_position:=Vector3.INF
var last_wind:=Vector2(INF,INF)
static func amount_for(quality: String,snowing: bool) -> int:
	match quality:
		"high": return 550 if snowing else 950
		"ultra": return 850 if snowing else 1500
		"cinematic": return 1200 if snowing else 2200
		_: return 0

func _ready() -> void:
	rain=_make(false)
	snow=_make(true)

func _make(snowing: bool) -> GPUParticles3D:
	var node:=GPUParticles3D.new()
	node.name="SnowVolume" if snowing else "RainVolume"
	node.amount=amount_for("cinematic",snowing)
	node.lifetime=6.0 if snowing else 1.05
	node.local_coords=false
	node.fixed_fps=30
	node.visibility_aabb=AABB(Vector3(-24,-18,-24),Vector3(48,40,48))
	node.emitting=false
	var process:=ParticleProcessMaterial.new()
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(13,2.0,13)
	process.direction=Vector3.DOWN
	process.spread=12.0 if snowing else 2.0
	process.initial_velocity_min=0.75 if snowing else 13.0
	process.initial_velocity_max=1.6 if snowing else 19.0
	process.gravity=Vector3(0,-0.18 if snowing else -3.2,0)
	process.scale_min=0.65
	process.scale_max=1.35
	node.process_material=process
	var quad:=QuadMesh.new()
	quad.size=Vector2(0.072,0.072) if snowing else Vector2(0.018,0.29)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://weather_particle.gdshader")
	mat.set_shader_parameter("snow",snowing)
	quad.material=mat
	node.draw_pass_1=quad
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.hide()
	return node

func present(position: Vector3,amount: float,kind: String,wind: Vector2,quality: String,reduced: bool,inside: bool,daylight: float=1.0) -> bool:
	var enabled: bool=amount_for(quality,kind=="snow")>0 and not reduced and not inside and kind in ["rain","snow"]
	var next_kind: String=kind if enabled and amount>0.02 else ""
	var teleported: bool=last_position.is_finite() and last_position.distance_to(position)>20.0
	last_position=position
	global_position=position+Vector3(0,5.8 if kind=="snow" else 8.0,0)
	if teleported and not active_kind.is_empty() and next_kind==active_kind:
		var active: GPUParticles3D=rain if active_kind=="rain" else snow
		active.restart()
	if next_kind!=active_kind:
		active_kind=next_kind
		for node in [rain,snow]:
			node.emitting=(node==rain and active_kind=="rain") or (node==snow and active_kind=="snow")
			node.visible=node.emitting
			if node.emitting: node.restart()
	if not active_kind.is_empty():
		var node: GPUParticles3D=rain if active_kind=="rain" else snow
		var budget: float=float(amount_for(quality,active_kind=="snow"))/float(node.amount)
		node.amount_ratio=clampf(amount*budget,0.0,1.0)
		if not last_wind.is_finite() or last_wind.distance_to(wind)>0.04:
			last_wind=wind
			var rain_process: ParticleProcessMaterial=rain.process_material as ParticleProcessMaterial
			var snow_process: ParticleProcessMaterial=snow.process_material as ParticleProcessMaterial
			rain_process.direction=Vector3(wind.x*0.13,-1,wind.y*0.13).normalized()
			snow_process.direction=Vector3(wind.x*0.8,-1,wind.y*0.8).normalized()
		var quad: QuadMesh=node.draw_pass_1 as QuadMesh
		var mat: ShaderMaterial=quad.material as ShaderMaterial
		mat.set_shader_parameter("wind",wind)
		mat.set_shader_parameter("strength",amount)
		mat.set_shader_parameter("daylight",daylight)
	return enabled
