extends SceneTree
# Fixed offline review fixture. No account data or network requests.
func _initialize() -> void:
	call_deferred("_render")

func _frame(path: String) -> void:
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var result: int = image.save_png(ProjectSettings.globalize_path("res://previews/"+path))
	if result!=OK: push_error("Could not save frame "+path)

func _render() -> void:
	root.size=Vector2i(1280,720)
	var gear: Dictionary = {"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"}
	var world: Node3D = load("res://landscape.tscn").instantiate()
	world.set("character_snapshot",{"username":"Preview adventurer","equipment":gear,"state":{"coins":0,"qp":0}})
	root.add_child(world)
	await process_frame
	world.set("yaw",0.0)
	world.set("zoom",3.1)
	world.set("zoom_target",3.1)
	world.set("pitch",0.25)
	world.call("_update_camera",1.0)
	await _frame("character-front.png")
	world.set("yaw",PI)
	world.call("_update_camera",1.0)
	await _frame("character-back.png")
	world.set("yaw",0.28)
	world.set("zoom",10.0)
	world.set("zoom_target",10.0)
	world.set("pitch",0.62)
	world.call("_update_camera",1.0)
	await _frame("alderwick.png")
	world.call("_open_map")
	await _frame("atlas-preview.png")
	world.call("_close_modal")
	await process_frame
	var entries: Array=world.get("entrances")
	if not entries.is_empty():
		world.call("_enter_interior",entries[0])
		await _frame("interior-preview.png")
		world.call("_leave_interior")
	print("Visual review frames saved")
	quit(0)
