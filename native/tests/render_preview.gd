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
	print("Visual review frames saved")
	quit(0)
