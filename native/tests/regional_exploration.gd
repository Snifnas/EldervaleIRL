extends SceneTree
const EXP=preload("res://exploration_rules.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
const RULES=preload("res://game_rules.gd")
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var now: int=1795996800
	var stamp: String=Time.get_datetime_string_from_unix_time(now)+".000Z"
	var regions: Dictionary={}
	var ids: Dictionary={}
	for row in EXP.SITES:
		assert(not ids.has(row["id"]))
		ids[row["id"]]=true
		regions[row["region"]]=int(regions.get(row["region"],0))+1
		assert(ResourceLoader.exists("res://assets/art/"+str(row["model"])+".glb"))
		if row["region"]!="alderwick":
			assert(not EXP.available(c,s,row))
			assert(not PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now).get("ok",false))
	assert(regions.size()==13 and ids.size()==15)
	s["worldUnlocks"]={}
	for region in c["regions"]:
		assert(regions.has(region["id"]))
		s["worldUnlocks"][region["id"]]=true
	var initial: Dictionary=s.duplicate(true)
	for row in EXP.SITES:
		assert(EXP.available(c,s,row))
		var result: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now)
		assert(result.get("ok",false))
		s=result["state"]
		assert(EXP.discovered(s,row["id"]))
		assert(not PROG.apply(c,s,{"kind":"exploration","id":row["id"]},stamp,now).get("ok",false))
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65","worldUnlocks"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	print("EX5_REGIONS_OK")
	quit(0)
