extends SceneTree
const S=preload("res://hf2_modular_architecture.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var rooms: Array=[{"id":"player-home","type":"player-home","w":4.3,"d":3.8,"door":1,"plans":[{}, {}, {}]},{"id":"brickwright","type":"brick","w":4.9,"d":3.94,"door":-1,"plans":[{}]},{"id":"fox-fig","type":"inn","w":5.6,"d":4.8,"door":1,"plans":[{},{},{}]},{"id":"test-keep","type":"keep","w":1.7,"d":1.55,"door":1,"plans":[{}]},{"id":"test-wide","type":"home","w":7.5,"d":4.5,"door":1,"plans":[{}]}]
	var missing: Array=[]
	var glazing_review: Array=[]
	var world: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	if world is Dictionary:
		rooms=world.get("rooms",[])
	for row in rooms:
		var shell: Node3D=S.build(row,{})
		if shell==null:
			missing.append(row["id"])
			continue
		root.add_child(shell)
		if row["type"]!="keep" and not bool(shell.get_meta("hf2_entry_centered",false)): missing.append(str(row["id"])+":entry not aligned")
		var count: int=0
		for node in shell.find_children("*","MeshInstance3D",true,false):
			if not node.get_meta("hf2_artist_authored",false) and not node.get_meta("real_glazing",false):
				missing.append(str(row["id"])+":legacy mesh")
			if node.get_meta("real_glazing",false): count+=1
		if count==0 and row["type"]!="keep" and not bool(shell.get_meta("hf2_glazing_review_required",false)): missing.append(str(row["id"])+":missing real glazing")
		if bool(shell.get_meta("hf2_glazing_review_required",false)): glazing_review.append(row["id"])
		shell.free()
	print("HF2_GLAZING_REVIEW ",glazing_review)
	print("HF2_COVERAGE ",rooms.size()-missing.size(),"/",rooms.size())
	print("HF2_UNCONVERTED_FIXTURES ",missing)
	if not missing.is_empty() or not glazing_review.is_empty():
		quit(1)
		return
	print("HF2_MODULAR_FIXTURES_OK")
	quit(0)
