extends SceneTree
const CASES=preload("res://regional_incidents.gd")
const CAL=preload("res://world_event_calendar.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
func _apply(c: Dictionary,s: Dictionary,id: String,action: String,source: String,now: int) -> Dictionary:
	return PROG.apply(c,s,{"kind":"incident","id":id,"action":action,"source":source},Time.get_datetime_string_from_unix_time(now)+".000Z",now)
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	assert(CASES.rumor(c,s,CAL.EPOCH).is_empty())
	assert(CASES.rumor(c,s,CAL.EPOCH+3*CAL.DAY).contains("Tavi"))
	var world: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	assert(world is Dictionary)
	for i in range(CASES.CASES.size()):
		var d: Dictionary=CASES.CASES[i]
		var id: String=d["id"]
		var hub: String=d["hub"]
		var start: int=CAL.EPOCH+(3+i*7)*CAL.DAY
		assert(not CASES.introduced(d,start-1) and CASES.introduced(d,start))
		assert(not _apply(c,s,id,"accept",hub,start-1).get("ok",false))
		assert(not _apply(c,s,id,"inspect",d["sites"][0],start).get("ok",false))
		assert(not _apply(c,s,id,"accept","wrong",start).get("ok",false))
		assert(world["people"].any(func(p: Dictionary):return p.get("id")==hub))
		for site in d["sites"]:
			assert(world["curiosities"].any(func(p: Dictionary):return p.get("id")==site and p.get("placed",false)))
		var r: Dictionary=_apply(c,s,id,"accept",hub,start)
		assert(r.get("ok",false))
		s=r["state"]
		assert(CASES.stage(s,id)==1 and CASES.at_site(c,s,d["sites"][0],start).size()==1)
		assert(not _apply(c,s,id,"accept",hub,start).get("ok",false))
		assert(not _apply(c,s,id,"inspect",d["sites"][1],start).get("ok",false))
		assert(not _apply(c,s,id,"resolve",hub,start).get("ok",false))
		var later: int=start+28*CAL.DAY
		for site in d["sites"]:
			r=_apply(c,s,id,"inspect",site,later)
			assert(r.get("ok",false))
			s=r["state"]
			assert(not _apply(c,s,id,"inspect",site,later).get("ok",false))
		assert(CASES.stage(s,id)==3)
		r=_apply(c,s,id,"resolve",hub,later)
		assert(r.get("ok",false))
		s=r["state"]
		assert(CASES.stage(s,id)==4 and not _apply(c,s,id,"resolve",hub,later).get("ok",false))
		assert(CASES.for_witness(c,s,hub,later).size()==1)
	assert(CASES.rumor(c,s,CAL.EPOCH+60*CAL.DAY).is_empty())
	var history: Array=preload("res://life_chronicle.gd").project(c,s)
	for d in CASES.CASES:
		var history_key: String="milestone:"+CASES.key(d["id"],3)
		assert(history.any(func(row: Dictionary): return row.get("id")==history_key))
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	print("WE3_INCIDENTS_OK")
	quit(0)
