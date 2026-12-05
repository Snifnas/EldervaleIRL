extends SceneTree
const FIELD=preload("res://ae14_field_archive.gd")
const POSITION=preload("res://local_position.gd")
const NAV=preload("res://navigation_preferences.gd")
const PRESENCE=preload("res://live_presence.gd")
const SAVE=preload("res://save_contract.gd")
const LANDSCAPE=preload("res://landscape.gd")

class Geometry extends RefCounted:
	func layer_pose(layer: String,p: Vector2) -> Dictionary:
		if layer!="annex" or not p.is_finite() or p.x>=-98 or p.x< -191 or absf(p.y)>=98 or absf(p.x+150)<0.6: return {}
		return {"position":Vector3(p.x,2,p.y),"layer":layer}

class World extends Node:
	var released: bool=true
	var annex_practice: bool=false
	var infrastructure:=Geometry.new()
	func walkable(p: Vector2) -> bool:
		return p.is_finite() and absf(p.x)<90 and absf(p.y)<90
	func ae4_live_available() -> bool:
		return released
	func ae4_layer_pose(layer: String,p: Vector2) -> Dictionary:
		return infrastructure.layer_pose(layer,p) if released else {}
	func ae4_presence_valid(layer: String,p: Vector2) -> bool:
		return not ae4_layer_pose(layer,p).is_empty()

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=World.new()
	root.add_child(world)
	var account: String="ae14-fixture-"+str(Time.get_ticks_usec())
	var error: String=check(world,account)
	for path in [FIELD.path(account),FIELD.path(account)+".tmp",POSITION.path(account),POSITION.expanded_path(account),NAV.path(account),NAV.annex_path(account)]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	world.free()
	if not error.is_empty():
		push_error("AE14: "+error)
		quit(1)
		return
	print("AE14_PERSISTENCE_OK")
	quit(0)

static func check(world: World,account: String) -> String:
	var sites: Dictionary={"ae10:test":{},"ae10:second":{}}
	var people: Dictionary={"ae9:test":{}}
	var archive:=FIELD.new()
	archive.configure(account,false,sites,people)
	if not archive.record_site("ae10:test") or not archive.record_person("ae9:test") or archive.record_site("legacy:fake"): return "record validation"
	var next:=FIELD.new()
	next.configure(account,false,sites,people)
	if next.sites.size()!=1 or next.people.size()!=1 or not next.sites.has("ae10:test"): return "local round trip"
	var untouched: String=FileAccess.get_file_as_string(FIELD.path(account))
	next.configure(account,true,sites,people)
	if not next.sites.is_empty() or not next.people.is_empty(): return "practice loaded account archive"
	next.record_site("ae10:second")
	if FileAccess.get_file_as_string(FIELD.path(account))!=untouched: return "practice wrote archive"
	next.configure(account+"-other",false,sites,people)
	if not next.sites.is_empty() or not next.people.is_empty(): return "cross-account notes"
	var file:=FileAccess.open(FIELD.path(account),FileAccess.WRITE)
	if file==null: return "fixture archive unavailable"
	file.store_string("invalid json")
	file.close()
	next.configure(account,false,sites,people)
	next.record_site("ae10:second")
	if next.writable or FileAccess.get_file_as_string(FIELD.path(account))!="invalid json": return "corrupt archive overwritten"
	var old: Dictionary={"version":1,"x":1.0,"z":2.0,"yaw":0.0,"heading":0.0,"pitch":0.5,"zoom":8.0}
	var expanded: Dictionary=old.duplicate()
	expanded.merge({"version":2,"x":-110.0,"z":32.5,"layer":"annex"},true)
	if not POSITION.save_for(account,false,world,old) or not POSITION.save_for(account,false,world,expanded): return "position saves"
	if POSITION.load_for(account,false,world)!=expanded or POSITION.load_legacy(account,false,world)!=old: return "resume fallback"
	var legacy_book: Array=[{"point":Vector2(1,2),"name":"Legacy"}]
	var west: Array=[{"point":Vector2(-110,32.5),"name":"Annex"},{"point":Vector2(-150,0),"name":"Creek"}]
	if not NAV.save_bookmarks(account,false,90.0,legacy_book) or not NAV.save_annex_bookmarks(account,false,world,west): return "bookmark saves"
	if NAV.load_annex_bookmarks(account,false,world).size()!=1 or NAV.load_bookmarks(account,false,90.0)!=legacy_book: return "bookmark namespace"
	var west_file: String=FileAccess.get_file_as_string(NAV.annex_path(account))
	world.released=false
	if POSITION.load_for(account,false,world)!=old or not NAV.load_annex_bookmarks(account,false,world).is_empty(): return "release rollback"
	if NAV.save_annex_bookmarks(account,false,world,[]) or FileAccess.get_file_as_string(NAV.annex_path(account))!=west_file: return "rollback deleted expanded bookmarks"
	world.released=true
	if NAV.load_annex_bookmarks(account,true,world).size()!=0: return "practice bookmark leak"
	var sender:=PRESENCE.new()
	var receiver:=PRESENCE.new()
	var catalog: Dictionary={"items":{"test-sword":{"slot":"weapon"},"test-cape":{"slot":"cape"}}}
	sender.configure(catalog,{},"sender","sender_fixture")
	receiver.configure(catalog,{},"receiver","receiver_fixture")
	sender.configure_layers(Callable(world,"ae4_presence_valid"))
	receiver.configure_layers(Callable(world,"ae4_presence_valid"))
	receiver.presence_state({"sender":{"metas":[{"id":"sender","name":"sender_fixture"}]}})
	var equip: Dictionary={"weapon":"test-sword","cape":"~65:blue:test-cape","body":"test-sword","secret":"not-public"}
	var packet: Dictionary=sender.outgoing(Vector2(-152,0),0.0,true,false,equip,"ae4:annex")
	if packet.get("equip")!={"weapon":"test-sword","cape":"test-cape"} or packet.size()!=10: return "equipment privacy"
	if not sender.outgoing(Vector2.ZERO,0.0,false,false,equip,"private-home").is_empty(): return "private room coordinates"
	if not receiver.accept(packet,100): return "expanded peer"
	packet=sender.outgoing(Vector2(-148,0),0.0,true,false,equip,"ae4:annex")
	if not receiver.accept(packet,200): return "second peer position"
	var shown: Array=receiver.advance(0.1,200)
	if shown.size()!=1 or not world.ae4_presence_valid("annex",shown[0].display): return "interpolated invalid geometry"
	world.released=false
	if not receiver.advance(0.1,300).is_empty(): return "disabled peer retained"
	var scene:=LANDSCAPE.new()
	scene.set("practice_mode",true)
	var snapshot: Dictionary={"username":"fixture","state":{"name":"fixture","xp":{"Strength":500},"quests":{"existing":2},"equip":{"weapon":"test-sword"},"worldUnlocks":{"alderwick":true},"customUnknown":{"keep":true}},"revision":"fixture:1","practice":true}
	scene.set("character_snapshot",snapshot.duplicate(true))
	scene.set("ae4_layer","annex")
	if scene.call("_can_progress"): 
		scene.free()
		return "annex command gate"
	scene.call("_practice_command",{"kind":"quest","_revision":"fixture:1"})
	if not SAVE.same_json(snapshot,scene.get("character_snapshot")):
		scene.free()
		return "annex command changed state"
	scene.set("ae4_layer","legacy")
	if not scene.call("_can_progress"):
		scene.free()
		return "legacy practice gate"
	scene.free()
	return ""
