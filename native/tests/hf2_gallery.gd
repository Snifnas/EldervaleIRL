extends SceneTree
const S=preload("res://hf2_modular_architecture.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	root.size=Vector2i(1280,720)
	var stage:=Node3D.new()
	root.add_child(stage)
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#b7c8d6")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dce8f4")
	env.ambient_light_energy=0.65
	sky.environment=env
	stage.add_child(sky)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-42,-35,0)
	sun.light_energy=1.25
	sun.shadow_enabled=true
	stage.add_child(sun)
	var terrain:=PlaneMesh.new()
	terrain.size=Vector2(45,34)
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=terrain
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#536246")
	material.roughness=0.94
	floor_node.material_override=material
	stage.add_child(floor_node)
	var rooms: Array=[{"id":"player-home","type":"player-home","w":4.3,"d":3.8,"door":1,"plans":[{},{},{}]},{"id":"brickwright","type":"brick","w":4.9,"d":3.94,"door":-1,"plans":[{}]},{"id":"fox-fig","type":"inn","w":5.6,"d":4.8,"door":1,"plans":[{},{},{}]},{"id":"keep","type":"keep","w":2.4,"d":2.1,"door":1,"plans":[{}]},{"id":"glasshouse","type":"glasshouse","w":3.8,"d":3.25,"door":1,"plans":[{}]},{"id":"tower","type":"tower","w":2.6,"d":2.4,"door":1,"plans":[{},{}]},{"id":"observatory","type":"observatory","w":3.8,"d":3.25,"door":1,"plans":[{},{}]}]
	var positions: Array[Vector3]=[Vector3(-6,0,1),Vector3(-0.2,0,-2),Vector3(6,0,0),Vector3(0,0,-7),Vector3(-10,0,-6),Vector3(2,0,-8),Vector3(9,0,-7)]
	for i in range(rooms.size()):
		var shell: Node3D=S.build(rooms[i],{})
		if shell==null:
			push_warning("HF2 gallery missing "+str(rooms[i]["id"]))
			continue
		shell.position=positions[i]
		if i==1: shell.rotation.y=PI
		stage.add_child(shell)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(13,9.5,26)
	camera.look_at(Vector3(0,2.1,-0.5))
	camera.fov=50.0
	camera.current=true
	for i in range(25): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png("res://hf2-day.png")!=OK:
		quit(1)
		return
	env.background_color=Color("#263d62")
	env.ambient_light_color=Color("#637da5")
	env.ambient_light_energy=0.62
	sun.light_color=Color("#e2af82")
	sun.light_energy=0.42
	sun.rotation_degrees=Vector3(-14,-52,0)
	for i in range(25): await process_frame
	await RenderingServer.frame_post_draw
	image=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_png("res://hf2-dusk.png")!=OK:
		quit(1)
		return
	print("HF2_GALLERY_OK")
	quit(0)
