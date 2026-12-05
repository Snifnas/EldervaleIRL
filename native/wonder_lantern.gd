extends RefCounted
# Original compact lathed brass / walnut lantern. Static resources shared across
# world and inspector; only the per-exhibit instance visibility count changes.
const G=preload("res://sublime_habit.gd")
const LATHE=preload("res://celestial_sphere.gd")
const WIDTH=0.16
const HEIGHT=0.235
const STAR_CAP=1000
static var _star_mesh: SphereMesh
static var _star_transforms: Array[Transform3D]=[]
static var _star_colors: PackedColorArray=PackedColorArray()
static var _glass: ShaderMaterial
static var _star_mat: StandardMaterial3D

static func _metal() -> Material:
	return LATHE._mat("wonder-brass","#b99a61",0.30,0.83)

static func _glazing() -> ShaderMaterial:
	if _glass!=null: return _glass
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode cull_back, shadows_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.8);
	ALBEDO = vec3(0.44, 0.57, 0.65);
	METALLIC = 0.15;
	ROUGHNESS = 0.13;
	ALPHA = 0.025 + rim * 0.23;
	EMISSION = vec3(0.11, 0.17, 0.22) * rim * 0.28;
}"""
	_glass=ShaderMaterial.new()
	_glass.shader=shader
	return _glass

static func _prepare_stars() -> void:
	if _star_mesh!=null: return
	_star_mat=StandardMaterial3D.new()
	_star_mat.vertex_color_use_as_albedo=true
	_star_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.emission_enabled=true
	_star_mat.emission=Color("#b28a52")
	_star_mat.emission_energy_multiplier=0.45
	var point:=SphereMesh.new()
	point.radius=1.0
	point.height=2.0
	point.radial_segments=5
	point.rings=2
	point.material=_star_mat
	_star_mesh=point
	var rng:=RandomNumberGenerator.new()
	rng.seed=60312026
	for i in range(STAR_CAP):
		# Stable, uniformly distributed positions inside the glass; early stars
		# are larger and remain in place when new moments are revealed.
		var y: float=rng.randf_range(-1.0,1.0)
		var a: float=rng.randf_range(0.0,TAU)
		var r: float=pow(rng.randf(),1.0/3.0)*0.057
		var side: float=sqrt(maxf(0.0,1.0-y*y))
		var p:=Vector3(cos(a)*side,y,sin(a)*side)*r
		p.y=p.y*1.12+0.128
		var size: float=rng.randf_range(0.0010,0.0017) if i<30 else rng.randf_range(0.00055,0.0010)
		_star_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p))
		_star_colors.append(Color("#ffe0a2") if i%5!=0 else Color("#b7dbf1"))

static func _stars() -> MultiMesh:
	_prepare_stars()
	# Explicit resource construction avoids Godot duplicate() copying an empty
	# dummy-renderer buffer into a populated MultiMesh in headless validation.
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=_star_mesh
	batch.instance_count=STAR_CAP
	for i in range(STAR_CAP):
		batch.set_instance_transform(i,_star_transforms[i])
		batch.set_instance_color(i,_star_colors[i])
	batch.custom_aabb=AABB(Vector3(-0.063,0.057,-0.063),Vector3(0.126,0.142,0.126))
	return batch

static func visible_count(total: int) -> int:
	return clampi(total,0,STAR_CAP)

static func update_count(root: Node3D,total: int) -> void:
	if not is_instance_valid(root): return
	var stars:=root.get_node_or_null("Constellation") as MultiMeshInstance3D
	if stars==null: return
	var n: int=visible_count(total)
	if stars.multimesh.visible_instance_count!=n: stars.multimesh.visible_instance_count=n
	root.set_meta("moments",total)

static func build(total: int) -> Node3D:
	var root:=Node3D.new()
	root.name="LanternOfWonder"
	if total<7: return root
	var wood: Material=LATHE._mat("wonder-walnut","#513321",0.68,0.0)
	var brass: Material=_metal()
	LATHE._part(root,"TurnedWalnut",LATHE._lathe("wonder-base",[Vector2(0,0),Vector2(0.077,0),Vector2(0.080,0.004),Vector2(0.080,0.012),Vector2(0.074,0.016),Vector2(0.060,0.020),Vector2(0,0.020)]),wood)
	LATHE._part(root,"BevelledFoot",LATHE._lathe("wonder-foot",[Vector2(0,0.019),Vector2(0.066,0.019),Vector2(0.070,0.024),Vector2(0.069,0.029),Vector2(0.060,0.035),Vector2(0.059,0.044),Vector2(0.064,0.049),Vector2(0.067,0.054),Vector2(0,0.054)]),brass)
	LATHE._part(root,"Finial",LATHE._lathe("wonder-finial",[Vector2(0,0.198),Vector2(0.040,0.198),Vector2(0.044,0.202),Vector2(0.039,0.207),Vector2(0.022,0.211),Vector2(0.012,0.216),Vector2(0.009,0.222),Vector2(0.015,0.227),Vector2(0.009,0.233),Vector2(0,0.235)]),brass)
	var dome: MeshInstance3D=LATHE._part(root,"BlownGlass",LATHE._lathe("wonder-glass",[Vector2(0.057,0.052),Vector2(0.065,0.063),Vector2(0.069,0.085),Vector2(0.071,0.114),Vector2(0.069,0.146),Vector2(0.060,0.174),Vector2(0.045,0.192),Vector2(0.033,0.201)]),_glazing())
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stars:=MultiMeshInstance3D.new()
	stars.name="Constellation"
	stars.multimesh=_stars()
	stars.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stars)
	update_count(root,total)
	return root

static func inspector(parent: Control,total: int) -> void:
	if total<7: return
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(250,260)
	host.stretch=true
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var model: Node3D=build(total)
	vp.add_child(model)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#25232a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#efdfc4")
	env.ambient_light_energy=0.85
	world.environment=env
	vp.add_child(world)
	var lamp:=DirectionalLight3D.new()
	lamp.light_energy=1.35
	lamp.rotation_degrees=Vector3(-42,-35,0)
	vp.add_child(lamp)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0.28,0.20,0.5)
	camera.look_at(Vector3(0,HEIGHT*0.5,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.32
	camera.current=true
	var redraw: Callable=preload("res://scholarly_render.gd").attach(host,vp)
	var turn:=HSlider.new()
	turn.min_value=-180
	turn.max_value=180
	turn.step=1
	turn.tooltip_text="Turn the lantern"
	parent.add_child(turn)
	turn.value_changed.connect(func(value: float):
		model.rotation_degrees.y=value
		redraw.call())
