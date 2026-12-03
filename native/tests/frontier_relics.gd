extends SceneTree
const RELICS=preload("res://frontier_relics.gd")
const ART=preload("res://frontier_relic_art.gd")
const H=preload("res://hidden_interiors.gd")
const P=preload("res://frontier_puzzles.gd")
const HOME=preload("res://home_rules.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	var now: int=1795996800
	var stamp: String=Time.get_datetime_string_from_unix_time(now)+".000Z"
	assert(RELICS.collection(s).is_empty() and not RELICS.complete(s))
	var count: int=0
	for room in H.ROOMS:
		var id: String=room["id"]
		var found: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":room["site"]},stamp,now)
		assert(found.get("ok",false))
		s=found["state"]
		assert(RELICS.collection(s).size()==count)
		var solved: Dictionary=PROG.apply(c,s,{"kind":"frontier_puzzle","id":id,"attempt":P.definition(id)["answer"]},stamp,now)
		assert(solved.get("ok",false))
		s=solved["state"]
		assert(RELICS.collection(s).size()==count)
		var evidence: Dictionary=PROG.apply(c,s,{"kind":"hidden_evidence","id":id,"evidence":room["evidence"]},stamp,now)
		assert(evidence.get("ok",false))
		s=evidence["state"]
		count+=2
		assert(RELICS.collection(s).size()==count)
		assert(RELICS.trophies(s).size()==count)
		assert(HOME.trophies(c,s).filter(func(t: Dictionary):return t["kind"]=="archaeology").size()==count)
		assert(not PROG.apply(c,s,{"kind":"hidden_evidence","id":id,"evidence":room["evidence"]},stamp,now).get("ok",false))
	assert(RELICS.complete(s))
	# Check standard mount entitlement, not merely the trophy list.
	var owned: Dictionary=s.duplicate(true)
	var mount_catalog: Dictionary=c.duplicate(true)
	mount_catalog["home"]["mounts"]=[["ex4-test","Archaeology mount",0]]
	owned["home"]={"claimed":true,"displays":{}}
	var missing: Dictionary=initial.duplicate(true)
	missing["home"]={"claimed":true,"displays":{}}
	for artifact in RELICS.collection(owned):
		var trophy: String=RELICS.trophy_id(artifact["id"])
		var cmd: Dictionary={"kind":"home_display","id":"ex4-test","value":trophy}
		assert(HOME.mutate(mount_catalog,missing,cmd,stamp)=="unknown_trophy")
		assert(HOME.mutate(mount_catalog,owned,cmd,stamp).is_empty())
		assert(HOME.displays(mount_catalog,owned)[0]["trophy"]["id"]==trophy)
	assert(HOME.mutate(mount_catalog,owned,{"kind":"home_display","id":"ex4-test","value":""},stamp).is_empty())
	assert(HOME.displays(mount_catalog,owned)[0]["trophy"].is_empty())
	var parent:=Node3D.new()
	root.add_child(parent)
	var seen: Dictionary={}
	for row in RELICS.collection(s):
		assert(not seen.has(row["id"]) and row["date"]==stamp)
		seen[row["id"]]=true
		if row.has("model"): assert(ResourceLoader.exists("res://assets/art/"+str(row["model"])+".glb"))
		else: assert(HF.scene_for(row["artist"])!=null)
		var model: Node3D=ART.place(parent,row["id"],Vector3.ZERO,0.4)
		assert(is_instance_valid(model) and model.get_child_count()>0 and model.get_meta("frontier_relic")==row["id"])
		var bounds: AABB=HF.bounds(model,true)
		assert(HF.valid_box(bounds) and absf(bounds.position.y)<0.002)
		assert(maxf(bounds.size.x,bounds.size.z)<0.36)
	parent.queue_free()
	var old: Dictionary=initial.duplicate(true)
	old["milestones"]={H.key(H.ROOMS[0]["id"]):{"kind":"exploration","t":stamp}}
	assert(RELICS.collection(old).size()==2)
	assert(RELICS.collection(initial).is_empty())
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	print("EX4_RELICS_OK")
	quit(0)
