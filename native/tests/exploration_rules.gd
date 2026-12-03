extends SceneTree
const EXP=preload("res://exploration_rules.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	var now: int=1795996800
	var stamp: String=Time.get_datetime_string_from_unix_time(now)+".000Z"
	assert(not PROG.apply(c,s,{"kind":"exploration","id":"fake"},stamp,now).get("ok",false))
	var ids: Array=[]
	for site in EXP.SITES:
		var id: String=site["id"]
		assert(not ids.has(id) and not EXP.discovered(s,id))
		ids.append(id)
		if site["region"]!="alderwick": continue
		assert(EXP.available(c,s,site))
		var before: Dictionary=s.duplicate(true)
		var r: Dictionary=PROG.apply(c,s,{"kind":"exploration","id":id},stamp,now)
		assert(r.get("ok",false) and SAVE.same_json(before,s))
		s=r["state"]
		assert(EXP.discovered(s,id))
		assert(not PROG.apply(c,s,{"kind":"exploration","id":id},stamp,now).get("ok",false))
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	var history: Array=preload("res://life_chronicle.gd").project(c,s)
	for site in EXP.SITES:
		if site["region"]=="alderwick": assert(history.any(func(row: Dictionary):return row.get("id")=="milestone:"+EXP.key(site["id"])))
	print("EX1_DISCOVERY_OK")
	quit(0)
