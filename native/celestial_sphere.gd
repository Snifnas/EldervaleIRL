extends RefCounted
# Original armillary sculpture, not a primitive stand-in. Authored lathed
# hardwood plinth, nested smooth brass bands and batched engraved scale marks.
const C=preload("res://scholarly_library.gd")
const HEIGHT=0.323
const WIDTH=0.250
static var _cache: Dictionary={}
static var _mats: Dictionary={}

static func _mat(key: String,color: String,rough: float,metal: float) -> StandardMaterial3D:
	if not _mats.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.roughness=rough
		m.metallic=metal
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		_mats[key]=m
	return _mats[key]

static func _face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for p in [a,b,c,a,c,d]: st.add_vertex(p)

static func _lathe(key: String,profile: Array) -> ArrayMesh:
	if _cache.has(key): return _cache[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(72):
		var a: float=TAU*float(i)/72.0
		var b: float=TAU*float(i+1)/72.0
		for j in range(profile.size()-1):
			var p: Vector2=profile[j]
			var q: Vector2=profile[j+1]
			_face(st,Vector3(p.x*cos(a),p.y,p.x*sin(a)),Vector3(p.x*cos(b),p.y,p.x*sin(b)),Vector3(q.x*cos(b),q.y,q.x*sin(b)),Vector3(q.x*cos(a),q.y,q.x*sin(a)))
	st.generate_normals()
	_cache[key]=st.commit()
	return _cache[key]

static func _point(radius: float,angle: float,z: float) -> Vector3:
	return Vector3(radius*cos(angle),radius*sin(angle),z)

static func _band(radius: float,width: float,thick: float) -> ArrayMesh:
	var key: String="band:"+str(radius)
	if _cache.has(key): return _cache[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bevel: float=minf(0.001,width*0.24)
	var profile: Array=[Vector2(radius-width*0.5,-thick*0.32),Vector2(radius-width*0.5+bevel,-thick*0.5),Vector2(radius+width*0.5-bevel,-thick*0.5),Vector2(radius+width*0.5,-thick*0.32),Vector2(radius+width*0.5,thick*0.32),Vector2(radius+width*0.5-bevel,thick*0.5),Vector2(radius-width*0.5+bevel,thick*0.5),Vector2(radius-width*0.5,thick*0.32)]
	for i in range(96):
		var a: float=TAU*float(i)/96.0
		var b: float=TAU*float(i+1)/96.0
		for j in range(profile.size()):
			var p: Vector2=profile[j]
			var q: Vector2=profile[(j+1)%profile.size()]
			_face(st,_point(p.x,a,p.y),_point(q.x,a,q.y),_point(q.x,b,q.y),_point(p.x,b,p.y))
	st.generate_normals()
	_cache[key]=st.commit()
	return _cache[key]

static func _marks(radius: float,width: float,depth: float) -> ArrayMesh:
	var key: String="marks:"+str(radius)
	if _cache.has(key): return _cache[key]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(72):
		var a: float=TAU*float(i)/72.0
		var half: float=0.0045 if i%6==0 else 0.0025
		var outer: float=radius+width*0.30
		var inner: float=radius-width*(0.30 if i%6==0 else 0.04)
		for z in [-depth*0.5-0.00006,depth*0.5+0.00006]:
			_face(st,_point(inner,a-half,z),_point(outer,a-half,z),_point(outer,a+half,z),_point(inner,a+half,z))
	st.generate_normals()
	_cache[key]=st.commit()
	return _cache[key]

static func _part(root: Node3D,name: String,mesh: Mesh,material: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=name
	part.mesh=mesh
	part.material_override=material
	part.position=at
	root.add_child(part)
	return part

static func build(s: Dictionary) -> Node3D:
	var root:=Node3D.new()
	root.name="CelestialSphere"
	if not C.sphere(s): return root
	var brass: Material=_mat("brass","#ba9a5c",0.36,0.82)
	var gold: Material=_mat("gold","#d4b775",0.32,0.84)
	var ink: Material=_mat("ink","#51432f",0.64,0.35)
	var wood: Material=_mat("walnut","#523521",0.69,0.0)
	var timber: Material=preload("res://architecture_hd.gd").surface_material("timber",Color("#62422c"),0.74)
	if timber!=null: wood=timber
	_part(root,"TurnedWalnutPlinth",_lathe("wood",[Vector2(0,0),Vector2(0.079,0),Vector2(0.087,0.004),Vector2(0.087,0.013),Vector2(0.080,0.019),Vector2(0.068,0.022),Vector2(0.064,0.025),Vector2(0,0.025)]),wood)
	_part(root,"TurnedBrassPedestal",_lathe("pedestal",[Vector2(0,0.022),Vector2(0.048,0.022),Vector2(0.049,0.027),Vector2(0.033,0.033),Vector2(0.023,0.041),Vector2(0.014,0.052),Vector2(0.016,0.061),Vector2(0.025,0.069),Vector2(0.026,0.075),Vector2(0,0.075)]),brass)
	var assembly:=Node3D.new()
	assembly.name="Armillary"
	assembly.position.y=0.198
	root.add_child(assembly)
	for i in range(4):
		var pivot:=Node3D.new()
		pivot.name="Ring%d" % i
		pivot.rotation=Vector3([0.0,0.63,PI*0.5,0.38][i],[0.0,0.80,0.12,1.92][i],[0.0,0.0,0.35,-0.50][i])
		assembly.add_child(pivot)
		var radius: float=[0.119,0.103,0.087,0.071][i]
		var width: float=[0.012,0.009,0.010,0.008][i]
		var thickness: float=0.0038
		_part(pivot,"BevelledBand",_band(radius,width,thickness),gold if i==0 else brass)
		_part(pivot,"EngravedGraduations",_marks(radius,width,thickness),ink)
	# Central dark blue enamel globe, with fine brass meridians.
	if not _cache.has("globe"):
		var globe:=SphereMesh.new()
		globe.radius=0.028
		globe.height=0.056
		globe.radial_segments=40
		globe.rings=20
		_cache["globe"]=globe
	_part(assembly,"EnamelGlobe",_cache["globe"],_mat("enamel","#263f56",0.27,0.34))
	for i in range(3):
		var meridian: MeshInstance3D=_part(assembly,"Meridian%d" % i,_band(0.029,0.0015,0.0008),gold)
		meridian.rotation.y=PI*float(i)/3.0
	return root

static func inspector(parent: Control,s: Dictionary) -> void:
	if not C.sphere(s): return
	var host:=SubViewportContainer.new()
	host.custom_minimum_size=Vector2(280,280)
	host.stretch=true
	host.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(host)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.add_child(vp)
	var model: Node3D=build(s)
	vp.add_child(model)
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#24262c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e5d7bc")
	env.ambient_light_energy=0.72
	world.environment=env
	vp.add_child(world)
	var lamp:=DirectionalLight3D.new()
	lamp.light_energy=1.6
	lamp.light_color=Color("#fff0d3")
	lamp.rotation_degrees=Vector3(-42,-35,0)
	vp.add_child(lamp)
	var fill:=DirectionalLight3D.new()
	fill.light_energy=0.65
	fill.light_color=Color("#c1d5e8")
	fill.rotation_degrees=Vector3(-15,135,0)
	vp.add_child(fill)
	var camera:=Camera3D.new()
	vp.add_child(camera)
	camera.position=Vector3(0.34,0.31,0.62)
	camera.look_at(Vector3(0,HEIGHT*0.5,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=0.41
	camera.current=true
	var redraw:=func(): vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.resized.connect(redraw)
	host.visibility_changed.connect(func():
		if host.is_visible_in_tree(): redraw.call())
	var rotation:=HSlider.new()
	rotation.min_value=-180
	rotation.max_value=180
	rotation.step=1
	rotation.tooltip_text="Rotate the instrument"
	parent.add_child(rotation)
	rotation.value_changed.connect(func(value: float):
		model.rotation_degrees.y=value
		redraw.call())
	var rings:=HSlider.new()
	rings.min_value=-90
	rings.max_value=90
	rings.step=1
	rings.tooltip_text="Adjust nested armillary rings"
	parent.add_child(rings)
	var armillary: Node3D=model.get_node("Armillary")
	var a: Node3D=armillary.get_node("Ring1")
	var b: Node3D=armillary.get_node("Ring2")
	rings.value_changed.connect(func(value: float):
		a.rotation.y=0.8+deg_to_rad(value)
		b.rotation.x=PI*0.5-deg_to_rad(value)*0.45
		redraw.call())
	var turn:=Button.new()
	turn.text="Turn rings slowly"
	parent.add_child(turn)
	# User-triggered five-second animation; no world processing or idle viewport.
	var active: Array=[null]
	var stop:=func():
		if active[0] is Tween and active[0].is_valid(): active[0].kill()
		active[0]=null
		turn.disabled=false
	host.visibility_changed.connect(func():
		if not host.is_visible_in_tree(): stop.call())
	turn.pressed.connect(func():
		stop.call()
		turn.disabled=true
		var animation:=host.create_tween()
		active[0]=animation
		animation.tween_property(rings,"value",-90.0 if rings.value>0.0 else 90.0,5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		animation.finished.connect(func():
			active[0]=null
			turn.disabled=false))
