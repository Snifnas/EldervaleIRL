extends SceneTree
# One clean, real game-engine render, no account, gameplay HUD or overhead text.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	root.borderless=true
	root.size=Vector2i(1920,1080)
	AudioServer.set_bus_mute(0,true)
	var world: Node3D=preload("res://landscape.tscn").instantiate()
	world.set("character_snapshot",{"username":"Title render","equipment":{"body":"Iron platebody","weapon":"Iron sword","cape":"Black cape"},"state":{"coins":0,"qp":0}})
	root.add_child(world)
	await process_frame
	if not is_instance_valid(world.get("source_map")):
		push_error("Cannot capture title without native world")
		quit(1)
		return
	# A static title screenshot does not need live reflection refreshes.
	var source: Node3D=world.get("source_map")
	source.set("window_captures_enabled",false)
	var climate: Node3D=world.get("atmosphere")
	climate.set("time_mode","day")
	climate.set("weather","clear")
	climate.set("adaptive",false)
	climate.set("profile","high")
	climate.call("apply_quality")
	for i in range(25): climate.call("update_frame",0.1,"alderwick",false)
	world.set("yaw",0.28)
	world.set("zoom",11.5)
	world.set("zoom_target",11.5)
	world.set("pitch",0.55)
	world.call("_update_camera",1.0)
	world.get("hud_root").hide()
	for i in range(12): await process_frame
	world.set_process(false)
	var layer: CanvasLayer=world.get("overlay")
	layer.hide()
	# Freeze the settled game presentation before hiding all labels. No UI
	# pixels can be introduced between the final frame and the texture read.
	for label in world.find_children("*","Label3D",true,false): label.hide()
	for i in range(2): await process_frame
	await RenderingServer.frame_post_draw
	var frame: Image=root.get_texture().get_image()
	if frame==null or frame.get_width()<1920 or frame.get_height()<1080:
		push_error("Title render is not full HD")
		quit(1)
		return
	var destination: String=ProjectSettings.globalize_path("res://assets/launcher/clean_landscape.png")
	if frame.save_png(destination)!=OK:
		push_error("Title render save failed")
		quit(1)
		return
	print("TITLE_RENDER_OK ",frame.get_size())
	world.queue_free()
	await process_frame
	quit(0)
