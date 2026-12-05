extends SceneTree
const R=preload("res://record_player.gd")
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var result: String=await _cases()
	if not result.is_empty():
		push_error(result)
		quit(1)
		return
	print("VP1_RECORD_PLAYER_OK")
	quit(0)

func _cases() -> String:
	var catalog: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var world: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	var plan: Dictionary={}
	for room in world["rooms"]:
		if room["id"]=="player-home": plan=room["plans"][0]
	var placement: Dictionary=R.site(plan)
	if placement.is_empty(): return "VP1 no safe cottage site"
	var s: Dictionary={"name":"vp1-fixture-"+str(Time.get_ticks_usec()),"home":{"claimed":true},"quests":{}}
	var owner: String=s["name"]
	var quest: String=R.QUESTS[0]
	if not R.completed(catalog,s).is_empty(): return "VP1 incomplete quest exposed"
	s["quests"][quest]=catalog["quests"][quest]["steps"].size()
	var before: Dictionary=s.duplicate(true)
	var allowed: Array[String]=R.completed(catalog,s)
	if allowed!=[quest] or s!=before: return "VP1 completion or state mutation"
	var sample: String=OS.get_environment("ELDERVALE_VP1_MP3")
	if sample.is_empty(): return "VP1 MP3 fixture missing"
	if R.import_mp3(owner,allowed,R.QUESTS[1],sample)!="Complete this quest before importing.": return "VP1 locked import"
	if R.import_mp3(owner,allowed,quest,sample)!="Recording added.": return "VP1 valid import"
	var rows: Array[Dictionary]=R.recordings(owner,quest)
	if rows.size()!=1 or not R.recordings(owner+"-other",quest).is_empty(): return "VP1 account isolation"
	if R.import_mp3(owner,allowed,quest,sample)!="This recording is already in your collection.": return "VP1 duplicate"
	var malformed: String=sample.get_base_dir()+"/vp1-malformed.mp3"
	var file:=FileAccess.open(malformed,FileAccess.WRITE)
	file.store_string("not an mp3")
	file.close()
	if R.import_mp3(owner,allowed,quest,malformed)!="This file is not a playable MP3.": return "VP1 malformed MP3 accepted"
	DirAccess.remove_absolute(malformed)
	var deck=R.new()
	root.add_child(deck)
	deck.build(placement)
	deck.configure(catalog,s,null)
	deck.play(rows[0])
	if not deck.voice.playing: return "VP1 playback"
	deck.stop()
	if deck.voice.playing or deck.voice.stream!=null: return "VP1 stop"
	deck.queue_free()
	await process_frame
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(rows[0]["path"]))!=OK: return "VP1 removal"
	if not R.recordings(owner,quest).is_empty(): return "VP1 removal persistence"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.folder(owner,quest)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.folder(owner,quest).get_base_dir()))
	return ""
