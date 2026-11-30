extends SceneTree
# Fixed offline review fixture. No account data or network requests.
func _initialize() -> void:
	call_deferred("_render")

func _frame(path: String,settle: int=10) -> void:
	for i in range(settle):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var result: int = image.save_png(ProjectSettings.globalize_path("res://previews/"+path))
	if result!=OK: push_error("Could not save frame "+path)

func _material_gallery() -> void:
	var pbr=preload("res://pbr_library.gd")
	var bundle: Dictionary=pbr.get_bundle()
	var stage:=Node3D.new()
	root.add_child(stage)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color("#20282c")
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#e2e8ef")
	environment.environment.ambient_light_energy=0.40
	stage.add_child(environment)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-35,-35,0)
	key.light_color=Color("#fff0db")
	key.light_energy=1.5
	stage.add_child(key)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-15,135,0)
	fill.light_color=Color("#a3c6e8")
	fill.light_energy=0.65
	stage.add_child(fill)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.4
	stage.add_child(camera)
	camera.position=Vector3(0,0,20)
	camera.look_at(Vector3.ZERO)
	camera.current=true
	for entry in bundle["manifest"]["materials"]:
		var i: int=int(entry["layer"])
		var x: float=(float(i%4)-1.5)*3.1
		var y: float=(1.5-floorf(float(i)/4.0))*2.45
		var ball:=MeshInstance3D.new()
		var sphere:=SphereMesh.new()
		sphere.radius=0.86
		sphere.height=1.72
		sphere.radial_segments=48
		sphere.rings=24
		ball.mesh=sphere
		ball.material_override=pbr.material_for(str(entry["id"]),Color.WHITE,Vector2(2,1))
		stage.add_child(ball)
		ball.position=Vector3(x,y+0.18,0)
		var label:=Label3D.new()
		label.text=str(entry["id"]).replace("_"," ").capitalize()
		label.font_size=32
		label.pixel_size=0.009
		label.modulate=Color("#eee9da")
		label.no_depth_test=true
		stage.add_child(label)
		label.position=Vector3(x,y-0.98,0.9)
	await _frame("pbr-material-gallery.png",20)
	stage.queue_free()

func _render() -> void:
	var quick: bool=OS.get_cmdline_user_args().has("--hd-quick")
	if quick and RenderingServer.get_current_rendering_method()!="forward_plus":
		push_error("Forward+ review unexpectedly fell back to another renderer")
		quit(1)
		return
	root.size=Vector2i(960,540) if quick else Vector2i(1280,720)
	var gear: Dictionary = {"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"}
	var world: Node3D = load("res://landscape.tscn").instantiate()
	world.set("character_snapshot",{"username":"Preview adventurer","equipment":gear,"state":{"coins":0,"qp":0}})
	root.add_child(world)
	await process_frame
	var source_pbr: Node3D=world.get("source_map")
	if not is_instance_valid(source_pbr) or not source_pbr.get("photographic_materials_ready"):
		push_error("HD1 photographic material bundle not active in visual review")
		quit(1)
		return
	var preview_climate: Node3D=world.get("atmosphere")
	preview_climate.set("time_mode","day")
	preview_climate.set("weather","clear")
	preview_climate.set("adaptive",false)
	preview_climate.set("profile","high")
	preview_climate.call("apply_quality")
	for i in range(25): preview_climate.call("update_frame",0.1,"alderwick",false)
	world.set("yaw",0.0)
	world.set("zoom",3.1)
	world.set("zoom_target",3.1)
	world.set("pitch",0.25)
	world.call("_update_camera",1.0)
	await _frame("forward-character.png" if quick else "character-front.png")
	world.set("yaw",PI)
	world.call("_update_camera",1.0)
	if not quick: await _frame("character-back.png")
	world.set("yaw",0.28)
	world.set("zoom",10.0)
	world.set("zoom_target",10.0)
	world.set("pitch",0.62)
	world.call("_update_camera",1.0)
	await _frame("forward-alderwick.png" if quick else "alderwick.png",24)
	if quick:
		preview_climate.set("time_mode","dusk")
		for i in range(30): preview_climate.call("update_frame",0.1,"alderwick",false)
		await _frame("forward-dusk.png",24)
		print("Forward+ review frames saved")
		quit(0)
		return
	var fixture_catalog: Dictionary=world.get("catalog")
	var fixture_state: Dictionary=fixture_catalog["base"].duplicate(true)
	world.call("apply_snapshot",{"username":"Preview adventurer","equipment":gear,"state":fixture_state,"revision":"fixture"})
	world.call("_open_journal","Skills")
	await _frame("skills-preview.png")
	world.call("_close_modal")
	await process_frame
	world.call("_open_map")
	await _frame("atlas-preview.png")
	world.call("_close_modal")
	await process_frame
	var entries: Array=world.get("entrances")
	if not entries.is_empty():
		world.call("_enter_interior",entries[0])
		await _frame("interior-preview.png")
		world.call("_leave_interior")
	var c: Dictionary=world.get("catalog")
	var source: Node3D=world.get("source_map")
	var climate: Node3D=world.get("atmosphere")
	climate.set("adaptive",false)
	climate.set("profile","high")
	climate.call("apply_quality")
	var synthetic: Dictionary=c["base"].duplicate(true)
	for skill in synthetic["xp"]: synthetic["xp"][skill]=200000000
	synthetic["qp"]=999
	synthetic["worldUnlocks"]={}
	for r in c["regions"]: synthetic["worldUnlocks"][r["id"]]=true
	world.call("apply_snapshot",{"username":"Preview adventurer","equipment":gear,"state":synthetic,"revision":"fixture"})
	for region in c["regions"]:
		var id: String=region["id"]
		var site: Dictionary={}
		for candidate in c["combat"]["sites"]:
			if candidate["gate"]==id and not candidate.get("rare",false): site=candidate; break
		if site.is_empty(): continue
		var point:=Vector2(site["x"],site["z"])
		world.get("player").position=Vector3(point.x,world.call("_walk_height",point),point.y)
		source.call("stream_at",point,true)
		world.call("_update_camera",1.0)
		climate.set("time_mode","day")
		climate.set("weather","clear")
		for i in range(30): climate.call("update_frame",0.1,id,false)
		await _frame("region-"+id+".png",36)
	climate.set("time_mode","night")
	climate.set("weather","rain")
	for i in range(40): climate.call("update_frame",0.1,"crown",false)
	await _frame("night-rain.png",30)
	climate.set("weather","snow")
	climate.set("time_mode","day")
	for i in range(40): climate.call("update_frame",0.1,"frostpine",false)
	await _frame("snow-preview.png",20)
	world.queue_free()
	await process_frame
	await _material_gallery()
	print("Visual review frames saved")
	quit(0)
