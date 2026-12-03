extends SceneTree
const P=preload("res://frontier_puzzles.gd")
const H=preload("res://hidden_interiors.gd")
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
	for row in H.ROOMS:
		var id: String=row["id"]
		var p: Dictionary=P.definition(id)
		var answer: Array=p["answer"]
		var command: Dictionary={"kind":"frontier_puzzle","id":id,"attempt":answer}
		assert(not PROG.apply(c,s,command,stamp,now).get("ok",false))
		var found: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":row["site"]},stamp,now)
		assert(found.get("ok",false))
		s=found["state"]
		for wrong in [[],[true,0,1],[0.1,1,2],["0",1,2],[-1,-1,-1],[0,0,0],null]:
			assert(not P.correct(id,wrong))
			assert(not PROG.apply(c,s,{"kind":"frontier_puzzle","id":id,"attempt":wrong},stamp,now).get("ok",false))
		var interior: Node3D=preload("res://interior.gd").new()
		root.add_child(interior)
		interior.call("configure_home",c,s)
		interior.call("build",row["name"],H.room_record(row))
		var evidence: Node3D=interior.get("frontier_evidence_prop")
		assert(is_instance_valid(evidence) and not evidence.visible)
		for spot in P.spots(id):
			var point:=Vector2(float(spot["x"]),float(spot["z"]))
			assert(interior.call("walkable",point))
			assert(interior.call("nearest_detail",point).get("action")==spot["action"])
		var before: Dictionary=s.duplicate(true)
		var result: Dictionary=PROG.apply(c,s,command,stamp,now)
		assert(result.get("ok",false) and SAVE.same_json(before,s))
		s=result["state"]
		assert(P.solved(s,id) and P.released(s,id))
		interior.call("refresh_home",s)
		assert(evidence.visible)
		assert(not PROG.apply(c,s,command,stamp,now).get("ok",false))
		var legacy: Dictionary=before.duplicate(true)
		legacy["milestones"][H.key(id)]={"kind":"exploration"}
		assert(P.released(legacy,id) and not P.solved(legacy,id))
		interior.queue_free()
		await process_frame
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	print("EX3_PUZZLES_OK")
	quit(0)
