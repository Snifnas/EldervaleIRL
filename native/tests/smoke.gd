extends SceneTree
func _initialize() -> void:
	call_deferred("_test")

func _require(condition: bool,message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _test() -> void:
	var model: Node3D = load("res://modular_avatar.gd").new()
	root.add_child(model)
	var equipment: Dictionary = {"head":"Iron full helm","body":"Iron platebody","legs":"Iron platelegs","feet":"Iron boots","weapon":"Iron sword","shield":"Iron kiteshield","cape":"Black cape","tool":"Moonpaper quill"}
	var ok: bool = model.call("build",equipment)
	await process_frame
	if not _require(ok and str(model.get("model_status")).begins_with("Modular"),"Converted modular avatar failed to initialise"): return
	for key in ["weapon","shield","cape","helmet","cuirass"]:
		if not _require(model.get(key)!=null,"Missing visual: "+key): return
	for mode in ["idle","walk","run"]:
		model.call("move_animation",mode,3.0)
		await process_frame
	model.queue_free()
	await process_frame
	var state: Dictionary = {"xp":{"Attack":120,"Strength":450,"Magic":0},"coins":111,"qp":3,"equip":equipment,"inventory":{"Iron sword":1},"quests":{"Cook's Assistant":1},"discoveredQuests":{"Cook's Assistant":true},"questCompletions":{},"milestones":{},"log":[{"name":"Cook","k":"Cooking","m":15,"xp":45,"t":"2026-11-29T12:00:00Z"}],"daily66":{"days":{"2026-11-29":[{"id":1,"name":"Read a chapter","k":"Magic","min":10}]}},"daily":{},"habitCompletions":{},"worldUnlocks":{}}
	var snapshot: Dictionary = {"username":"smoke_test","equipment":equipment,"state":state,"revision":"fixture"}
	var journal: Control = load("res://journal.gd").new()
	root.add_child(journal)
	journal.call("open_snapshot",snapshot,"Quests")
	await process_frame
	if not _require(journal.get("quest_keys").size()==1,"Known quest was not displayed"): return
	journal.queue_free()
	await process_frame
	var world: Node3D = load("res://landscape.tscn").instantiate()
	world.set("character_snapshot",snapshot)
	root.add_child(world)
	await process_frame
	if not _require(world.get("player")!=null,"World did not initialise"): return
	if not _require(world.get("soundscape").get("playlist").size()==8,"Native soundtrack missing"): return
	world.call("_open_audio")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Audio controls missing"): return
	world.call("_close_modal")
	await process_frame
	if not _require(world.get("npc_entries").size()>=5,"NPC previews did not initialise"): return
	world.call("_open_journal","Skills")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Journal did not open"): return
	world.call("_close_modal")
	await process_frame
	world.call("_open_map")
	await process_frame
	if not _require(is_instance_valid(world.get("modal")),"Map did not open"): return
	world.call("_set_waypoint",Vector2(1,1))
	await process_frame
	if not _require(is_instance_valid(world.get("marker")),"Waypoint was not created"): return
	world.call("_close_modal")
	world.queue_free()
	await process_frame
	print("Avatar, equipment, quest journal, village, NPC and map smoke tests passed")
	quit(0)
