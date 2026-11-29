extends Node3D
# First walkable native district. No network or reward operations.
const MODEL = preload("res://assets/adventurer.glb")
const WATER = preload("res://water.gdshader")
const GRASS = preload("res://grass.gdshader")
var rng := RandomNumberGenerator.new()
var player: Node3D
var avatar: Node3D
var camera: Camera3D
var animation: AnimationPlayer
var yaw := 0.0
var zoom := 10.0
var obstacles: Array[Rect2] = []
var location: Label
var heading := 0.0
var ground_mat: StandardMaterial3D
var wood: StandardMaterial3D
var stone: StandardMaterial3D
var slate: StandardMaterial3D
var plaster: StandardMaterial3D
var glass: StandardMaterial3D
var paths: Array[Vector2] = [Vector2(0, -19), Vector2(0, 0), Vector2(0, 17), Vector2(15, -1.5)]
var spots := {"Alderwick square": Vector2.ZERO, "Copperleaf Market": Vector2(0,-13), "Barleyfield": Vector2(7,8), "Silverbrook Crossing": Vector2(15,-1.5), "Brickwright Workshop": Vector2(-11.5,10.5)}
func _ready() -> void:
	rng.seed = 51239
	_setup_environment()
	wood = _material("#59402b")
	stone = _material("#858578")
	slate = _material("#43565b")
	plaster = _material("#d7c3a0")
	glass = _material("#d2a35a")
	_terrain()
	_river()
	_buildings()
	_vegetation()
	_create_player()
	_hud()

func _material(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.86
	return m

func _setup_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#6287b2")
	sky_mat.sky_horizon_color = Color("#e2dfc5")
	sky_mat.ground_horizon_color = Color("#b6c4ac")
	sky_mat.ground_bottom_color = Color("#415a44")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#becdc6")
	env.fog_density = 0.006
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,-33,0)
	sun.light_color = Color("#ffe4bb")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	add_child(sun)

func _river_x(z: float) -> float:
	return 15.0 + 1.25 * sin(z * 0.105)

func _path_distance(x: float,z: float) -> float:
	var p := Vector2(x,z)
	var d := absf(x) if z > -20.0 and z < 19.0 else 20.0
	d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(15,-1.5))))
	d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2.ZERO, Vector2(-12,10.5))))
	return d

func _height(x: float,z: float) -> float:
	var h := 0.14 * sin(x*0.36)*cos(z*0.31) + 0.08*sin(x*0.74+z*0.6)
	var rim := smoothstep(13.0,35.0,Vector2(x,z).length())
	h += rim * (1.3+0.9*sin(x*0.16)*cos(z*0.13))
	var bank := smoothstep(1.7,3.8,absf(x-_river_x(z)))
	return lerpf(-0.9,h,bank)

func _terrain() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-40,40):
		for x in range(-40,40):
			var a := Vector2(x,z)
			var b := a+Vector2(1,0)
			var c := a+Vector2(0,1)
			var d := a+Vector2.ONE
			for p in [a,c,b,b,c,d]:
				var h := _height(p.x,p.y)
				var variation: float = 0.5+0.5*sin(p.x*0.91)*cos(p.y*0.67)
				var col := Color("#506a39").lerp(Color("#84934e"),variation)
				col = Color("#b2a183").lerp(col,smoothstep(0.9,1.8,_path_distance(p.x,p.y)))
				if absf(p.x-_river_x(p.y)) < 3.2:
					col = Color("#8d8265").lerp(col,smoothstep(1.8,3.2,absf(p.x-_river_x(p.y))))
				s.set_color(col)
				s.set_uv(p*0.12)
				s.add_vertex(Vector3(p.x,h,p.y))
	s.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = s.commit()
	ground_mat = _material("#ffffff")
	ground_mat.vertex_color_use_as_albedo = true
	ground_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = ground_mat
	add_child(terrain)

func _mesh(parent: Node3D, shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = mat
	parent.add_child(n)
	n.position = pos
	return n

func _box(parent: Node3D,pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mesh(parent,m,pos,mat)

func _beam(parent: Node3D,a: Vector3,b: Vector3,width: float,mat: Material) -> void:
	var n := _box(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),mat)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _river() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-40,40):
		for p in [Vector2(-1.85,z),Vector2(-1.85,z+1),Vector2(1.85,z),Vector2(1.85,z),Vector2(-1.85,z+1),Vector2(1.85,z+1)]:
			s.set_uv(Vector2(p.x,p.y)*0.35)
			s.add_vertex(Vector3(_river_x(p.y)+p.x,-0.36,p.y))
	s.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = WATER
	_mesh(self,s.commit(),Vector3.ZERO,m)
	var center := _river_x(-1.5)
	for i in range(23):
		_box(self,Vector3(center-3.1+i*0.28,0.27,-1.5),Vector3(0.27,0.14,2.4),wood)
	for z in [-2.7,-0.3]:
		_beam(self,Vector3(center-3.3,1.0,z),Vector3(center+3.3,1.0,z),0.11,wood)
		for x in [-3.1,-1.5,0.0,1.5,3.1]:
			_beam(self,Vector3(center+x,0.2,z),Vector3(center+x,1.1,z),0.14,wood)

func _house(x: float,z: float,w: float,d: float,h: float,roof_color: String,wall_color: String,caption: String) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(x,_height(x,z),z)
	var wall := _material(wall_color)
	var roof := _material(roof_color)
	_box(root,Vector3(0,0.25,0),Vector3(w+0.25,0.5,d+0.25),stone)
	_box(root,Vector3(0,h*0.5+0.35,0),Vector3(w,h,d),wall)
	var pitch := 1.4
	var slope := sqrt(pow(w*0.5+0.35,2)+pitch*pitch)
	for side in [-1,1]:
		var panel := _box(root,Vector3(side*(w*0.25+0.17),h+0.35+pitch*0.5,0),Vector3(slope,0.18,d+0.65),roof)
		panel.rotation.z = -side*atan2(pitch,w*0.5+0.35)
		for k in range(1,6):
			var t := float(k)/6.0
			var px: float = float(side)*t*(w*0.5+0.35)
			_box(root,Vector3(px,h+0.35+pitch*(1.0-t)+0.13,0),Vector3(0.055,0.08,d+0.7),roof)
	_box(root,Vector3(0,h+0.35+pitch,0),Vector3(0.18,0.17,d+0.75),wood)
	for side in [-1,1]:
		var zz: float = float(side)*(d*0.5+0.035)
		var gable := SurfaceTool.new()
		gable.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector3(-w*0.5,h+0.35,zz),Vector3(w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz)]:
			gable.add_vertex(p)
		gable.generate_normals()
		var gm := _material(wall_color)
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh(root,gable.commit(),Vector3.ZERO,gm)
		_beam(root,Vector3(-w*0.5,0.4,zz),Vector3(-w*0.5,h+0.35,zz),0.13,wood)
		_beam(root,Vector3(w*0.5,0.4,zz),Vector3(w*0.5,h+0.35,zz),0.13,wood)
		_beam(root,Vector3(-w*0.5,h+0.35,zz),Vector3(w*0.5,h+0.35,zz),0.15,wood)
		_beam(root,Vector3(0,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.12,wood)
		_beam(root,Vector3(-w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.13,wood)
		_beam(root,Vector3(w*0.5,h+0.35,zz),Vector3(0,h+0.35+pitch,zz),0.13,wood)
		for u in [-0.32,0.32]:
			var wx: float = w*float(u)
			_box(root,Vector3(wx,1.65,zz),Vector3(0.74,0.85,0.13),wood)
			_box(root,Vector3(wx,1.65,zz+side*0.08),Vector3(0.57,0.66,0.07),glass)
			_box(root,Vector3(wx,1.65,zz+side*0.13),Vector3(0.07,0.71,0.05),wood)
			_box(root,Vector3(wx,1.65,zz+side*0.13),Vector3(0.62,0.07,0.05),wood)
	_box(root,Vector3(0,0.96,d*0.5+0.08),Vector3(0.86,1.65,0.18),wood)
	_box(root,Vector3(w*0.26,h+1.02,-d*0.24),Vector3(0.56,2.0,0.57),stone)
	var tag := Label3D.new()
	tag.text = caption
	tag.font_size = 30
	tag.pixel_size = 0.008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(tag)
	tag.position = Vector3(0,2.7,d*0.5+0.25)
	obstacles.append(Rect2(Vector2(x-w*0.5-0.45,z-d*0.5-0.45),Vector2(w+0.9,d+0.9)))

func _buildings() -> void:
	_house(-5,-4,4.7,4.2,3.0,"#785044","#d4b68f","The Fox & Fig")
	_house(5,-5,4.0,3.6,2.7,"#4c646a","#c9c0a8","Alderwick provisioner")
	_house(-6,4,4.3,3.8,2.8,"#62674e","#d6bf94","The cottage")
	_house(-11.5,10.5,5.6,4.0,3.1,"#685344","#b4a28a","Brickwright Workshop")
	_house(6,-15,4.7,4.0,3.2,"#6b4d43","#d1c3a6","Copperleaf Market")
	for i in range(5):
		var x := -4.8+i*2.35
		var z := -12.0
		var y := _height(x,z)
		var cloth := _material(["#9d573e","#6c8580","#ae8f55"][i%3])
		_box(self,Vector3(x,y+0.7,z),Vector3(1.8,0.16,0.8),wood)
		for side in [-1,1]:
			for depth in [-1,1]:
				_beam(self,Vector3(x+side*0.82,y,z+depth*0.52),Vector3(x+side*0.82,y+2.05,z+depth*0.52),0.09,wood)
		var canopy := _box(self,Vector3(x,y+2.05,z),Vector3(2.0,0.09,1.45),cloth)
		canopy.rotation.x = 0.13
		obstacles.append(Rect2(Vector2(x-1,z-0.65),Vector2(2,1.3)))

func _vegetation() -> void:
	var bark := _material("#594935")
	var leaves := [_material("#49683d"),_material("#65814b"),_material("#879854")]
	for i in range(100):
		var x := rng.randf_range(-37,37)
		var z := rng.randf_range(-37,37)
		if Vector2(x,z).length()<11 or _path_distance(x,z)<2.6 or absf(x-_river_x(z))<4 or _blocked(Vector2(x,z)):
			continue
		var y := _height(x,z)
		var scale_factor := rng.randf_range(0.75,1.4)
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.11*scale_factor
		trunk.bottom_radius = 0.28*scale_factor
		trunk.height = 3.4*scale_factor
		trunk.radial_segments = 8
		_mesh(self,trunk,Vector3(x,y+1.7*scale_factor,z),bark)
		for j in range(5):
			var angle := j*TAU/5.0
			var crown := SphereMesh.new()
			crown.radius = 1.25*scale_factor
			crown.height = 2.8*scale_factor
			crown.radial_segments = 9
			crown.rings = 5
			_mesh(self,crown,Vector3(x+cos(angle)*0.8*scale_factor,y+(3.2+0.28*sin(angle*2))*scale_factor,z+sin(angle)*0.8*scale_factor),leaves[j%3])
		obstacles.append(Rect2(Vector2(x-0.32,z-0.32),Vector2(0.64,0.64)))
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-0.055,0,0),Vector3(0.055,0,0),Vector3(0.025,0.24,0.035),Vector3(-0.055,0,0),Vector3(0.025,0.24,0.035),Vector3(-0.025,0.24,0.035),Vector3(-0.025,0.24,0.035),Vector3(0.025,0.24,0.035),Vector3(0.01,0.46,0.11)]:
		blade.add_vertex(p)
	blade.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade.commit()
	mm.instance_count = 5000
	var count := 0
	for i in range(19000):
		if count >= mm.instance_count:
			break
		var x := rng.randf_range(-36,36)
		var z := rng.randf_range(-36,36)
		if _path_distance(x,z)<1.9 or absf(x-_river_x(z))<2.8 or _blocked(Vector2(x,z)):
			continue
		var sz := rng.randf_range(0.55,1.35)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*sz)
		mm.set_instance_transform(count,Transform3D(basis,Vector3(x,_height(x,z),z)))
		count += 1
	mm.visible_instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = GRASS
	node.material_override = mat
	add_child(node)

func _blocked(p: Vector2) -> bool:
	for rect in obstacles:
		if rect.has_point(p):
			return true
	return false

func _create_player() -> void:
	player = Node3D.new()
	add_child(player)
	player.position = Vector3(0,_height(0,0),0)
	avatar = MODEL.instantiate()
	player.add_child(avatar)
	var bounds := AABB()
	var found := false
	for node in avatar.find_children("*","MeshInstance3D",true,false):
		var mesh_node := node as MeshInstance3D
		var box: AABB = (avatar.global_transform.affine_inverse() * mesh_node.global_transform) * mesh_node.get_aabb()
		bounds = bounds.merge(box) if found else box
		found = true
	if found and bounds.size.y > 0.01:
		var factor := 1.72/bounds.size.y
		avatar.scale = Vector3.ONE*factor
		avatar.position = Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-bounds.get_center().z*factor)
	for node in avatar.find_children("*","AnimationPlayer",true,false):
		animation = node as AnimationPlayer
		break
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 52.0
	_update_camera(1.0)

func _hud() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	location = Label.new()
	location.position = Vector2(24,18)
	location.add_theme_font_size_override("font_size",24)
	location.add_theme_color_override("font_shadow_color",Color.BLACK)
	location.add_theme_constant_override("shadow_offset_x",2)
	location.add_theme_constant_override("shadow_offset_y",2)
	overlay.add_child(location)
	var help := Label.new()
	help.position = Vector2(24,55)
	help.text = "WASD / arrows • Shift run • Q/E orbit • Scroll zoom • Esc return\nOffline exploration • No progression is written"
	help.add_theme_color_override("font_shadow_color",Color.BLACK)
	overlay.add_child(help)
	var back := Button.new()
	back.text = "Return to character"
	back.position = Vector2(24,105)
	overlay.add_child(back)
	back.pressed.connect(_back)

func _process(delta: float) -> void:
	if player == null:
		return
	var movement := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): movement.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): movement.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): movement.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): movement.x += 1
	if Input.is_physical_key_pressed(KEY_Q): yaw -= delta*1.6
	if Input.is_physical_key_pressed(KEY_E): yaw += delta*1.6
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	var moving := movement.length_squared()>0.0
	if moving:
		var direction := Vector3(movement.normalized().x,0,movement.normalized().y).rotated(Vector3.UP,yaw)
		var next := player.position+direction*(5.6 if running else 3.0)*delta
		var p := Vector2(next.x,next.z)
		var bridge := absf(next.z+1.5)<1.03 and absf(next.x-_river_x(-1.5))<3.35
		if p.length()<36 and not _blocked(p) and (bridge or absf(next.x-_river_x(next.z))>2.05):
			next.y = 0.35 if bridge else _height(next.x,next.z)
			player.position = next
		heading = lerp_angle(heading,atan2(direction.x,direction.z),minf(delta*12,1))
		player.rotation.y = heading
	_play_animation("run" if running and moving else ("walk" if moving else "idle"))
	_update_camera(minf(delta*7,1))
	var best := "Alderwick outskirts"
	var distance := 10.0
	for name in spots:
		var d: float = Vector2(player.position.x,player.position.z).distance_to(spots[name])
		if d<distance:
			distance=d
			best=name
	location.text = best

func _play_animation(wanted: String) -> void:
	if animation == null:
		return
	for clip in animation.get_animation_list():
		if wanted in clip.to_lower() or (wanted=="run" and "jog" in clip.to_lower()):
			if animation.current_animation != clip:
				animation.play(clip,0.2)
			return

func _update_camera(weight: float) -> void:
	var offset := Vector3(0,zoom*0.63,zoom).rotated(Vector3.UP,yaw)
	var target := player.position+Vector3.UP*0.9
	camera.position = camera.position.lerp(target+offset,weight)
	camera.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(4.5,zoom-1.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(18.0,zoom+1.0)

func _back() -> void:
	queue_free()
