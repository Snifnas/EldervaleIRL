extends SceneTree
func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	var model: Node3D = load("res://modular_avatar.gd").new()
	root.add_child(model)
	var ok: bool = model.call("build",{"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"})
	await process_frame
	if not ok or not str(model.get("model_status")).begins_with("Modular"):
		push_error("Converted modular avatar failed to initialise")
		quit(1)
		return
	for key in ["weapon","shield","cape","helmet"]:
		if model.get(key)==null:
			push_error("Missing visual: "+key)
			quit(1)
			return
	for mode in ["idle","walk","run"]:
		model.call("move_animation",mode,3.0)
		await process_frame
	print("Avatar and equipped-item smoke test passed")
	quit(0)
