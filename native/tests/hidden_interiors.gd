extends SceneTree
const HIDDEN=preload("res://hidden_interiors.gd")
const EXP=preload("res://exploration_rules.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	var now: int=1795996800
	var stamp: String=Time.get_datetime_string_from_unix_time(now)+".000Z"
	for row in HIDDEN.ROOMS:
		var id: String=row["id"]
		var cmd: Dictionary={"kind":"hidden_evidence","id":id,"evidence":row["evidence"]}
		assert(not HIDDEN.accessible(c,s,row))
		assert(not PROG.apply(c,s,cmd,stamp,now).get("ok",false))
		var discovered: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":row["site"]},stamp,now)
		assert(discovered.get("ok",false))
		s=discovered["state"]
		assert(HIDDEN.accessible(c,s,row))
		assert(not PROG.apply(c,s,{"kind":"hidden_evidence","id":id,"evidence":"invalid"},stamp,now).get("ok",false))
		var interior: Node3D=preload("res://interior.gd").new()
		root.add_child(interior)
		interior.call("build",row["name"],HIDDEN.room_record(row))
		assert(interior.get("plan").get("name")==row["name"] and interior.get("wall_groups").size()==4)
		var roof: MeshInstance3D=interior.get("frontier_ceiling")
		assert(is_instance_valid(roof) and not roof.visible)
		interior.call("update_cutaway",Vector3.ZERO,true)
		assert(roof.visible)
		interior.call("update_cutaway",Vector3(0,6,9),false)
		assert(not roof.visible)
		var spawn: Vector3=interior.get("spawn_point")
		assert(interior.call("walkable",Vector2(spawn.x,spawn.z)))
		var evidence: Vector2=Vector2(float(row["spot"][0]),float(row["spot"][1]))
		assert(interior.call("walkable",evidence))
		assert(interior.call("nearest_detail",evidence).get("action")=="frontier_evidence")
		var delta: Vector2=evidence-Vector2(spawn.x,spawn.z)
		for j in range(21):
			assert(interior.call("walkable",Vector2(spawn.x,spawn.z)+delta*float(j)/20.0))
		interior.queue_free()
		await process_frame
		assert(not PROG.apply(c,s,cmd,stamp,now).get("ok",false))
		var puzzle: Dictionary=preload("res://frontier_puzzles.gd").definition(id)
		var solved: Dictionary=PROG.apply(c,s,{"kind":"frontier_puzzle","id":id,"attempt":puzzle["answer"]},stamp,now)
		assert(solved.get("ok",false))
		s=solved["state"]
		var result: Dictionary=PROG.apply(c,s,cmd,stamp,now)
		assert(result.get("ok",false))
		s=result["state"]
		assert(HIDDEN.recorded(s,id))
		assert(not PROG.apply(c,s,cmd,stamp,now).get("ok",false))
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	print("EX2_INTERIORS_OK")
	quit(0)
