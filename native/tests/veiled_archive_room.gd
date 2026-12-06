extends SceneTree
# VA8: actual room construction, navigation, refresh and cottage entitlement smoke test.
const C=preload("res://veiled_archive_catalog.gd")
const ART=preload("res://veiled_archive_art.gd")
const ROOM=preload("res://interior.gd")
const HOME=preload("res://home_rules.gd")
const LIBRARY=preload("res://scholarly_library.gd")
const SAVE=preload("res://save_contract.gd")

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool,reason: String) -> bool:
	if not ok:
		push_error("VA8: "+reason)
		quit(1)
	return ok

func _run() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=C.OWNER
	s["home"]={"claimed":true}
	s["quests"]={}
	s["questCompletions"]={}
	if not require(ART.records(s).is_empty() and ART.cottage_book(s,"veiled:folio")==null,"unearned display"): return
	var room: Node3D=ROOM.new()
	root.add_child(room)
	room.position=Vector3(500,0,500)
	room.call("configure_home",c,s)
	room.call("build",ART.TITLE,ART.room_record(Vector2.ZERO))
	var plan: Dictionary=room.get("plan")
	if not require(not plan.is_empty() and room.get("room_source").get("native_veiled",false),"room plan unavailable"): return
	var spawn: Vector3=room.get("spawn_point")
	var start:=Vector2i(roundi(spawn.x*10),roundi(spawn.z*10))
	var reachable: Dictionary={}
	reachable[start]=true
	var queue: Array[Vector2i]=[start]
	var cursor: int=0
	while cursor<queue.size():
		var point: Vector2i=queue[cursor]
		cursor+=1
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i=point+dir
			if reachable.has(next): continue
			var world: Vector2=Vector2(500,500)+Vector2(next)*0.1
			if not room.call("walkable",world): continue
			reachable[next]=true
			queue.append(next)
	if not require(queue.size()>1000,"walkable floor too small"): return
	for spot in plan["spots"]+[plan["npc"],plan["spawn"]]:
		var cell:=Vector2i(roundi(float(spot["x"])*10),roundi(float(spot["z"])*10))
		if not require(reachable.has(cell),"unreachable approach "+str(spot)): return
	if not require(room.get("veiled_exhibits").get_child_count()==0,"locked artefacts visible"): return
	var stamp: String="2026-12-06T15:00:00.000Z"
	for row in C.ROWS:
		s["quests"][row[0]]=1
		s["questCompletions"][row[0]]={"item":row[5],"t":stamp,"gp":row[3],"qp":row[4]}
	for row in C.BRANCH_ROWS:
		s["quests"][row[2]]=1
		s["questCompletions"][row[2]]={"item":row[6],"t":stamp,"gp":row[5],"qp":0}
	var original: Dictionary=s.duplicate(true)
	room.call("refresh_home",s)
	var display: Node3D=room.get("veiled_exhibits")
	if not require(ART.records(s).size()==20 and display.get_child_count()==27,"incomplete display collection"): return
	room.call("refresh_home",s)
	if not require(room.get("veiled_exhibits")==display and SAVE.same_json(s,original),"unchanged refresh rebuilt or changed save"): return
	var volumes: Array=HOME.library(c,s)
	if not require(volumes.size()==2 and LIBRARY.layout(volumes,1.42)["placed"].size()==2,"cottage shelf fit"): return
	for id in ["veiled:folio","veiled:codex"]:
		var model: Node3D=ART.cottage_book(s,id)
		if not require(model!=null and model.get_child_count()>5,"book mesh unavailable"): return
		model.free()
	var other: Dictionary=s.duplicate(true)
	other["name"]="another_player"
	room.call("refresh_home",other)
	if not require(ART.records(other).is_empty() and room.get("veiled_exhibits").get_child_count()==0 and HOME.library(c,other).is_empty(),"foreign account display"): return
	s["home"]["claimed"]=false
	if not require(HOME.library(c,s).is_empty(),"unclaimed cottage library"): return
	room.queue_free()
	await process_frame
	print("VA8_ROOM_OK")
	quit()
