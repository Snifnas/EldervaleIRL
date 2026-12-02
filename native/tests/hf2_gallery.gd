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
	terrain.size=Vector2(54,34)
	var floor_node:=MeshInstance3D.new()
	floor_node.mesh=terrain
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#536246")
	material.roughness=0.94
	floor_node.material_override=material
	stage.add_child(floor_node)
	var rooms: Array=[{"id":"player-home","type":"player-home","w":4.3,"d":3.8,"door":1,"plans":[{},{},{}]},{"id":"brickwright","type":"brick","w":4.9,"d":3.94,"door":-1,"plans":[{}]},{"id":"fox-fig","type":"inn","w":5.6,"d":4.8,"door":1,"plans":[{},{},{}]},{"id":"keep","type":"keep","w":2.4,"d":2.1,"door":1,"plans":[{}]},{"id":"glasshouse","type":"glasshouse","w":3.8,"d":3.25,"door":1,"plans":[{}]},{"id":"tower","type":"tower","w":2.6,"d":2.4,"door":1,"plans":[{},{}]},{"id":"observatory","type":"observatory","w":3.8,"d":3.25,"door":1,"plans":[{},{}]}]
	var positions: Array[Vector3]=[Vector3(-12,0,4),Vector3(-5,0,4),Vector3(3,0,4),Vector3(11,0,4),Vector3(-9,0,-5),Vector3(0,0,-5),Vector3(9,0,-5)]
	for i in range(rooms.size()):
		var shell: Node3D=S.build(rooms[i],{})
		if shell==null:
			push_error("HF2 gallery missing "+str(rooms[i]["id"]))
			quit(1)
			return
		shell.position=positions[i]
		if i==1: shell.rotation.y=PI
		stage.add_child(shell)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,22,32)
	camera.look_at(Vector3(0,1.8,0))
	camera.fov=35.0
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
	# Inspect each actual specialty shell separately, not behind other buildings.
	# Camera distance is derived from its transformed mesh bounds.
	for child in stage.get_children():
		if child is Node3D and str(child.name).begins_with("HF2_"): child.hide()
	# The gallery instances may have automatically generated sibling names.
	for child in stage.get_children():
		if child is Node3D and child.has_meta("hf2_artist_shell"): child.hide()
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	if not data is Dictionary or data.get("rooms",[]).is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://hf2-closeups"))
	var captured: int=0
	for row in data["rooms"]:
		if str(row["type"]) not in ["keep","glasshouse","tower","observatory","arcane","library","inn","aviary","kite","museum"]: continue
		var shell: Node3D=S.build(row,data.get("hf2Inventory",{}).get(row["id"],{}))
		if shell==null:
			quit(1)
			return
		stage.add_child(shell)
		var bounds:=AABB()
		var first: bool=true
		for part in shell.find_children("*","MeshInstance3D",true,false):
			var mesh_node: MeshInstance3D=part as MeshInstance3D
			if mesh_node.mesh==null: continue
			var box: AABB=mesh_node.global_transform*mesh_node.mesh.get_aabb()
			bounds=box if first else bounds.merge(box)
			first=false
		if first or not bounds.size.is_finite() or bounds.size.length()<0.1:
			quit(1)
			return
		var center: Vector3=bounds.get_center()
		var radius: float=bounds.size.length()*0.5
		var distance: float=radius*3.6
		var file_id: String=str(row["id"]).replace(":","_")
		for view in ["day","dusk"]:
			var daylight: bool=view=="day"
			env.background_color=Color("#b7c8d6") if daylight else Color("#263d62")
			env.ambient_light_color=Color("#dce8f4") if daylight else Color("#637da5")
			env.ambient_light_energy=0.65
			sun.light_color=Color.WHITE if daylight else Color("#e2af82")
			sun.light_energy=1.25 if daylight else 0.42
			sun.rotation_degrees=Vector3(-42,-35,0) if daylight else Vector3(-14,-52,0)
			var facing: float=1.0 if int(row.get("door",1))>=0 else -1.0
			camera.position=center+Vector3(0.53 if daylight else -0.53,0.30,facing).normalized()*distance
			camera.look_at(center)
			for i in range(5): await process_frame
			await RenderingServer.frame_post_draw
			image=root.get_texture().get_image()
			if image==null or image.is_empty() or image.save_png("res://hf2-closeups/"+file_id+"-"+view+".png")!=OK:
				quit(1)
				return
		captured+=1
		shell.free()
	if captured<18:
		quit(1)
		return
	print("HF2_SPECIALTY_CLOSEUPS_OK ",captured)
	print("HF2_GALLERY_OK")
	quit(0)
