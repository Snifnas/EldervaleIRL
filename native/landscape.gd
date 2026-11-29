extends Node3D
# First walkable native district. No network or reward operations.
const MODEL = preload("res://assets/adventurer.glb")
const MODULAR = preload("res://modular_avatar.gd")
const ART = preload("res://world_art.gd")
var modular: Node3D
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
var character_snapshot: Dictionary = {}
var velocity_flat := Vector2.ZERO
var zoom_target := 10.0
var pitch := 0.63
var orbit_drag := false
var animation_clips: Dictionary = {}
var motion_label: Label
var equipment_label: Label
const PALETTE = preload("res://equipment_palette.gd")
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
	env.ambient_light_energy = 0.43
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#becdc6")
	env.fog_density = 0.006
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.18
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,-33,0)
	sun.light_color = Color("#ffe4bb")
	sun.light_energy = 0.95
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
				var col := Color("#344c28").lerp(Color("#657a39"),variation)
				col = Color("#8d7e5e").lerp(col,smoothstep(0.9,1.8,_path_distance(p.x,p.y)))
				if absf(p.x-_river_x(p.y)) < 3.2:
					col = Color("#8d8265").lerp(col,smoothstep(1.8,3.2,absf(p.x-_river_x(p.y))))
				s.set_color(col)
				s.set_uv(p*0.12)
				s.add_vertex(Vector3(p.x,h,p.y))
	s.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = s.commit()
	var detail := ShaderMaterial.new()
	detail.shader = preload("res://ground.gdshader")
	terrain.material_override = detail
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
	_place_building("Inn",-5,-4,5.6,4.7,"The Fox & Fig")
	_place_building("House_3",5,-5,4.5,4.2,"Alderwick provisioner")
	_place_building("House_4",-6,4,4.6,4.2,"The cottage")
	_place_building("Blacksmith",-11.5,10.5,6.2,5.0,"Brickwright Workshop")
	_place_building("House_3",6,-15,5.0,4.4,"Copperleaf Market")
	for i in range(4):
		var x: float = -5.0+i*2.7
		var z: float = -12.0
		ART.place(self,"MarketStand_1",Vector3(x,_height(x,z),z),2.2,0.0,Color.WHITE)
		obstacles.append(Rect2(Vector2(x-1.1,z-0.8),Vector2(2.2,1.6)))
	ART.place(self,"Well",Vector3(2.7,_height(2.7,2.4),2.4),1.9,0.3,Color.WHITE)
	obstacles.append(Rect2(Vector2(1.7,1.4),Vector2(2.0,2.0)))
	for p in [Vector2(-2.6,3.8),Vector2(3.0,4.1),Vector2(-3.2,-8.2)]:
		ART.place(self,"Bench_1",Vector3(p.x,_height(p.x,p.y),p.y),1.55,0.0,Color.WHITE)

func _place_building(asset: String,x: float,z: float,w: float,d: float,caption: String) -> void:
	var root: Node3D = ART.place(self,asset,Vector3(x,_height(x,z),z),w,0.0,Color.WHITE)
	var tag := Label3D.new()
	tag.text=caption
	tag.font_size=28
	tag.pixel_size=0.007
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(tag)
	tag.position=Vector3(0,2.8,d*0.5+0.3)
	obstacles.append(Rect2(Vector2(x-w*0.5-0.2,z-d*0.5-0.2),Vector2(w+0.4,d+0.4)))

func _vegetation() -> void:
	var trees: Array[String] = ["CommonTree_1","BirchTree_2","Willow_3"]
	for i in range(145):
		var x := rng.randf_range(-37,37)
		var z := rng.randf_range(-37,37)
		if Vector2(x,z).length()<8 or _path_distance(x,z)<2.5 or absf(x-_river_x(z))<3.6 or _blocked(Vector2(x,z)):
			continue
		var type: String = trees[i%trees.size()]
		ART.place(self,type,Vector3(x,_height(x,z),z),rng.randf_range(3.0,5.8),rng.randf_range(0,TAU),Color.WHITE)
		obstacles.append(Rect2(Vector2(x-0.36,z-0.36),Vector2(0.72,0.72)))
	var small: Array[String] = ["Flowers","BushBerries_1","Rock_Moss_4"]
	for i in range(165):
		var x := rng.randf_range(-32,32)
		var z := rng.randf_range(-32,32)
		if _path_distance(x,z)<1.9 or absf(x-_river_x(z))<2.6 or _blocked(Vector2(x,z)):
			continue
		ART.place(self,small[i%3],Vector3(x,_height(x,z),z),rng.randf_range(0.35,0.95),rng.randf_range(0,TAU),Color.WHITE)
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-0.055,0,0),Vector3(0.055,0,0),Vector3(0.025,0.24,0.035),Vector3(-0.055,0,0),Vector3(0.025,0.24,0.035),Vector3(-0.025,0.24,0.035),Vector3(-0.025,0.24,0.035),Vector3(0.025,0.24,0.035),Vector3(0.01,0.46,0.11)]:
		blade.add_vertex(p)
	blade.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade.commit()
	mm.instance_count = 26000
	var count := 0
	for i in range(65000):
		if count >= mm.instance_count:
			break
		var x := rng.randf_range(-36,36)
		var z := rng.randf_range(-36,36)
		if _path_distance(x,z)<1.9 or absf(x-_river_x(z))<2.8 or _blocked(Vector2(x,z)):
			continue
		var sz := rng.randf_range(0.42,1.0)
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
	modular = MODULAR.new()
	player.add_child(modular)
	var ready: bool = modular.call("build",character_snapshot.get("equipment",{}))
	if ready:
		avatar=modular
	else:
		modular.queue_free()
		modular=null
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
		_configure_animation()
		_apply_equipment_tints()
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
	help.text = "WASD / arrows • Shift run • Q/E or right-drag orbit • Scroll zoom • Esc return\nOffline exploration • No progression is written"
	help.add_theme_color_override("font_shadow_color",Color.BLACK)
	overlay.add_child(help)
	var back := Button.new()
	back.text = "Return to character"
	back.position = Vector2(24,105)
	overlay.add_child(back)
	back.pressed.connect(_back)
	motion_label = Label.new()
	motion_label.position = Vector2(24,151)
	motion_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	overlay.add_child(motion_label)
	equipment_label = Label.new()
	equipment_label.position = Vector2(24,185)
	equipment_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	equipment_label.add_theme_font_size_override("font_size",15)
	overlay.add_child(equipment_label)
	var gear: Dictionary = character_snapshot.get("equipment", {})
	var lines := PackedStringArray([str(character_snapshot.get("username","Guest preview")), "EQUIPPED • cloud snapshot"])
	for slot in ["head","body","legs","feet","hands","weapon","shield","cape","tool"]:
		if not str(gear.get(slot,"")).is_empty():
			lines.append(str(slot).capitalize()+": "+str(gear[slot]))
	if gear.is_empty():
		lines.append("No equipment snapshot")
	equipment_label.text = "\n".join(lines)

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
	var input_active := movement.length_squared()>0.0
	var desired := Vector2.ZERO
	if input_active:
		var direction := Vector3(movement.normalized().x,0,movement.normalized().y).rotated(Vector3.UP,yaw)
		desired = Vector2(direction.x,direction.z)*(5.6 if running else 3.0)
	velocity_flat = velocity_flat.move_toward(desired, (20.0 if input_active else 28.0)*delta)
	var before := Vector2(player.position.x,player.position.z)
	var step := velocity_flat*minf(delta,0.05)
	var destination := before+step
	if not _walkable(destination):
		var x_only := before+Vector2(step.x,0)
		var z_only := before+Vector2(0,step.y)
		if _walkable(x_only):
			destination=x_only
		elif _walkable(z_only):
			destination=z_only
		else:
			destination=before
	var travelled := destination-before
	var actual_speed := travelled.length()/maxf(delta,0.001)
	player.position = Vector3(destination.x,_walk_height(destination),destination.y)
	if travelled.length_squared()>0.000001:
		heading=lerp_angle(heading,atan2(travelled.x,travelled.y),1.0-exp(-delta*14.0))
		player.rotation.y=heading
	var moving := actual_speed>0.15
	var mode := "run" if actual_speed>3.7 else ("walk" if moving else "idle")
	if modular != null:
		modular.call("move_animation",mode,actual_speed)
	else:
		_play_animation(mode,actual_speed)
	if motion_label != null:
		motion_label.text = mode.capitalize()+"  •  "+(str(modular.get("model_status")) if modular != null else "Legacy knight")
	zoom=lerpf(zoom,zoom_target,1.0-exp(-delta*10.0))
	_update_camera(1.0-exp(-delta*9.0))
	var best := "Alderwick outskirts"
	var distance := 10.0
	for name in spots:
		var d: float = Vector2(player.position.x,player.position.z).distance_to(spots[name])
		if d<distance:
			distance=d
			best=name
	location.text = best

func _on_bridge(p: Vector2) -> bool:
	return absf(p.y+1.5)<1.03 and absf(p.x-_river_x(-1.5))<3.35

func _walkable(p: Vector2) -> bool:
	return p.length()<36.0 and not _blocked(p) and (_on_bridge(p) or absf(p.x-_river_x(p.y))>2.05)

func _walk_height(p: Vector2) -> float:
	return 0.35 if _on_bridge(p) else _height(p.x,p.y)

func _configure_animation() -> void:
	if animation == null:
		return
	# Original GLB contains Idle, Walking and Run plus combat variants.
	# Select the exact ordinary locomotion suffix, never an attack clip.
	for clip in animation.get_animation_list():
		var lower: String = str(clip).to_lower().replace("|","_").replace("/","_")
		for mode in ["idle","walk","run"]:
			var suffix: String = "walking" if mode=="walk" else str(mode)
			if lower==suffix or lower.ends_with("_"+suffix):
				animation_clips[mode] = clip
				var anim: Animation = animation.get_animation(clip)
				if anim != null:
					anim.loop_mode=Animation.LOOP_LINEAR
	_play_animation("idle",0.0)

func _play_animation(wanted: String, speed: float) -> void:
	if animation == null:
		return
	var clip: StringName = animation_clips.get(wanted, &"")
	if clip == &"":
		clip=animation_clips.get("idle",&"")
	if clip == &"":
		return
	if animation.current_animation != clip or not animation.is_playing():
		animation.play(clip,0.18)
	animation.speed_scale=clampf(speed/(5.6 if wanted=="run" else 3.0),0.55,1.35) if wanted!="idle" and animation_clips.has(wanted) else 1.0

func _apply_equipment_tints() -> void:
	var gear: Dictionary = character_snapshot.get("equipment",{})
	for node in avatar.find_children("*","MeshInstance3D",true,false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for surface in range(mesh_node.mesh.get_surface_count()):
			var mat: Material = mesh_node.get_active_material(surface)
			if not mat is StandardMaterial3D:
				continue
			var key: String = mat.resource_name.to_lower()
			var slot: String = "body" if "armor" in key else ("feet" if "boots" in key else "")
			if slot.is_empty():
				continue
			var item_name: String = str(gear.get(slot,""))
			if not PALETTE.COLORS.has(item_name):
				continue
			var copy := mat.duplicate() as StandardMaterial3D
			copy.albedo_color=Color(str(PALETTE.COLORS[item_name]))
			mesh_node.set_surface_override_material(surface,copy)

func _update_camera(weight: float) -> void:
	var offset := Vector3(0,zoom*pitch,zoom).rotated(Vector3.UP,yaw)
	var target := player.position+Vector3.UP*0.9
	camera.position = camera.position.lerp(target+offset,weight)
	camera.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			orbit_drag=event.pressed
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_target=maxf(4.5,zoom_target-1.0)
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_target=minf(18.0,zoom_target+1.0)
	if event is InputEventMouseMotion and orbit_drag:
		yaw-=event.relative.x*0.007
		pitch=clampf(pitch+event.relative.y*0.003,0.26,1.15)

func _back() -> void:
	queue_free()
