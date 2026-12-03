extends SceneTree
const LIGHTS=preload("res://distant_lights.gd")
const CAL=preload("res://world_event_calendar.gd")
const PROG=preload("res://progress_commands.gd")
const SAVE=preload("res://save_contract.gd")
func _apply(c: Dictionary,s: Dictionary,action: String,source: String,now: int) -> Dictionary:
	return PROG.apply(c,s,{"kind":"phenomenon","action":action,"source":source},Time.get_datetime_string_from_unix_time(now)+".000Z",now)
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	var start: int=CAL.EPOCH+12*CAL.DAY
	assert(LIGHTS.active(start-1).is_empty() and not LIGHTS.active(start).is_empty())
	assert(LIGHTS.active(start+2*CAL.DAY).is_empty())
	assert(not LIGHTS.active(start+28*CAL.DAY).is_empty())
	assert(not LIGHTS.available(c,s,start-1) and LIGHTS.available(c,s,start+14*CAL.DAY))
	assert(not _apply(c,s,"accept","star-watch",start-1).get("ok",false))
	assert(not _apply(c,s,"resolve","star-watch",start).get("ok",false))
	var world: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	assert(world is Dictionary)
	for i in range(LIGHTS.STEPS.size()):
		var row: Array=LIGHTS.STEPS[i]
		var source: String=row[1]
		if row[0]=="inspect": assert(world["curiosities"].any(func(site: Dictionary):return site.get("id")==source and site.get("placed",false)))
		else: assert(world["people"].any(func(person: Dictionary):return person.get("id")==source and person.get("gate")=="alderwick"))
		assert(not _apply(c,s,row[0],"wrong",start).get("ok",false))
		var now: int=start+14*CAL.DAY+i
		var r: Dictionary=_apply(c,s,row[0],source,now)
		assert(r.get("ok",false))
		s=r["state"]
		assert(LIGHTS.stage(s)==i+1)
		assert(not _apply(c,s,row[0],source,now).get("ok",false))
	assert(LIGHTS.stage(s)==5)
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	var history: Array=preload("res://life_chronicle.gd").project(c,s)
	assert(history.any(func(row: Dictionary):return row.get("id")=="milestone:"+LIGHTS.key(4)))
	var effect: Node3D=preload("res://distant_lights_art.gd").build()
	assert(effect.get_child_count()==3)
	assert(effect.get_child(0).mesh==effect.get_child(2).mesh)
	for mote in effect.get_children():
		assert(mote.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var mesh: Mesh=effect.get_child(0).mesh
	effect.free()
	var reload: Node3D=preload("res://distant_lights_art.gd").build()
	assert(reload.get_child(0).mesh==mesh)
	reload.free()
	print("WE5_PHENOMENON_OK")
	quit(0)
