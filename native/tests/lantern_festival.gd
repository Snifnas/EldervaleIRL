extends SceneTree
const FEST=preload("res://lantern_festival.gd")
const CAL=preload("res://world_event_calendar.gd")
const PROG=preload("res://progress_commands.gd")
const HOME=preload("res://home_rules.gd")
const SAVE=preload("res://save_contract.gd")
func _apply(c: Dictionary,s: Dictionary,action: String,source: String,now: int) -> Dictionary:
	return PROG.apply(c,s,{"kind":"festival","action":action,"source":source},Time.get_datetime_string_from_unix_time(now)+".000Z",now)
func _initialize() -> void:
	var c: Dictionary=preload("res://scholar_catalog.gd").load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	var initial: Dictionary=s.duplicate(true)
	var start: int=CAL.EPOCH+7*CAL.DAY
	assert(FEST.active(start-1).is_empty() and not FEST.active(start).is_empty())
	assert(FEST.active(start+7*CAL.DAY).is_empty())
	assert(not FEST.active(start+28*CAL.DAY).is_empty())
	assert(not FEST.available(c,s,start-1) and FEST.available(c,s,start+14*CAL.DAY))
	assert(not _apply(c,s,"accept","fox-fig",start-1).get("ok",false))
	assert(not _apply(c,s,"finish","fox-fig",start).get("ok",false))
	assert(not HOME.trophies(c,s).any(func(t: Dictionary):return t["id"]==FEST.TROPHY_ID))
	for i in range(FEST.STEPS.size()):
		var step: Array=FEST.STEPS[i]
		assert(not _apply(c,s,step[0],"wrong",start).get("ok",false))
		var now: int=start+14*CAL.DAY+i
		var r: Dictionary=_apply(c,s,step[0],step[1],now)
		assert(r.get("ok",false))
		s=r["state"]
		assert(FEST.stage(s)==i+1)
		assert(not _apply(c,s,step[0],step[1],now).get("ok",false))
	assert(FEST.earned(s))
	assert(HOME.trophies(c,s).filter(func(t: Dictionary):return t["id"]==FEST.TROPHY_ID).size()==1)
	for field in ["xp","coins","qp","inventory","equip","collection","relicsV65"]:
		assert(SAVE.same_json(s.get(field),initial.get(field)))
	var tracks: Array=[{"id":"lanterns"},{"id":"home"},{"id":"boss"},{"id":"victories"}]
	assert(FEST.playlist(tracks,["lanterns"]).size()==2)
	assert(FEST.playlist([{"id":"boss"}],[]).size()==1)
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/manifest.json"))
	assert(manifest is Dictionary)
	for id in FEST.MUSIC:
		assert(manifest["tracks"].any(func(track: Dictionary):return track.get("id")==id and track.get("kind")=="world" and ResourceLoader.exists("res://assets/audio/"+str(track.get("file","")))))
	var history: Array=preload("res://life_chronicle.gd").project(c,s)
	assert(history.any(func(row: Dictionary):return row.get("id")=="milestone:"+FEST.key(3)))
	for path in ["MarketStand_1","Flowers","Parchment"]:
		assert(ResourceLoader.exists("res://assets/art/"+path+".glb"))
	print("WE4_FESTIVAL_OK")
	quit(0)
