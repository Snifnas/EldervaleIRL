extends SceneTree
const POSITION=preload("res://local_position.gd")
const PRESENCE=preload("res://live_presence.gd")

# Disposable geometry oracle for protocol/persistence tests, not a production
# world or a claim that the actual crossing passed its clearance inspection.
class TestWorld extends Node:
	var released: bool=false
	func walkable(p: Vector2) -> bool:
		return p.is_finite() and absf(p.x)<90 and absf(p.y)<90
	func ae4_live_available() -> bool:
		return released
	func ae4_layer_pose(layer: String,p: Vector2) -> Dictionary:
		if not released or not p.is_finite(): return {}
		if layer=="annex" and p.x>=-190 and p.x< -98 and absf(p.y)<97:
			return {"layer":layer,"position":Vector3(p.x,1.8,p.y)}
		if layer=="rookgate_walk" and p.x>=-110 and p.x<=-36 and absf(p.y-32.5)<0.7:
			return {"layer":layer,"position":Vector3(p.x,3.0,p.y)}
		return {}
	func ae4_presence_valid(layer: String,p: Vector2) -> bool:
		return not ae4_layer_pose(layer,p).is_empty()

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=TestWorld.new()
	root.add_child(world)
	var owner: String="ae4-fixture-"+str(Time.get_ticks_usec())
	var error: String=check(world,owner)
	for path in [POSITION.path(owner),POSITION.expanded_path(owner)]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	world.free()
	if not error.is_empty():
		push_error("AE4B: "+error)
		quit(1)
		return
	print("AE4B_CONTRACT_OK")
	quit(0)

static func check(world: TestWorld,owner: String) -> String:
	var old: Dictionary={"version":1,"x":1.0,"z":2.0,"yaw":0.0,"heading":0.0,"pitch":0.5,"zoom":8.0}
	var next: Dictionary=old.duplicate()
	next.merge({"version":2,"x":-110.0,"z":32.5,"layer":"annex"},true)
	if not POSITION.save_for(owner,false,world,old): return "legacy save"
	if POSITION.valid(next,world) or POSITION.save_for(owner,false,world,next): return "disabled release accepted position"
	world.released=true
	if not POSITION.save_for(owner,false,world,next) or POSITION.load_for(owner,false,world)!=next: return "expanded position round trip"
	if not POSITION.load_for(owner,true,world).is_empty() or not POSITION.load_for(owner+"-other",false,world).is_empty(): return "account isolation"
	var bad: Dictionary=next.duplicate()
	bad["layer"]="legacy"
	if POSITION.valid(bad,world): return "invalid layer"
	bad["layer"]="rookgate_walk"
	bad["z"]=0.0
	if POSITION.valid(bad,world): return "invalid deck point"
	world.released=false
	if POSITION.load_for(owner,false,world)!=old: return "legacy rollback fallback"
	world.released=true
	if not POSITION.save_for(owner,false,world,old) or POSITION.load_for(owner,false,world)!=old: return "returned to legacy"
	var sender:=PRESENCE.new()
	sender.configure({},{},"sender","sender_fixture")
	var receiver:=PRESENCE.new()
	receiver.configure({},{},"receiver","receiver_fixture")
	receiver.presence_state({"sender":{"metas":[{"id":"sender","name":"sender_fixture"}]}})
	var q:=Vector2(-110,32.5)
	if not sender.outgoing(q,0.0,false,false,{},"ae4:annex").is_empty(): return "unconfigured expanded sender"
	sender.configure_layers(Callable(world,"ae4_presence_valid"))
	var packet: Dictionary=sender.outgoing(q,0.0,false,false,{},"ae4:annex")
	if packet.get("layout")!=30 or packet.size()!=10 or receiver.accept(packet,100): return "layout separation"
	receiver.configure_layers(Callable(world,"ae4_presence_valid"))
	var expanded_wire: Variant=JSON.parse_string(JSON.stringify(packet))
	if not receiver.accept(expanded_wire,100): return "expanded JSON packet rejected"
	var peer: Dictionary=receiver.advance(0.1,100)[0]
	if peer.room!="ae4:annex" or peer.display!=q: return "expanded room isolation"
	var wrong: Dictionary=packet.duplicate()
	wrong["layout"]=29
	if receiver.accept(wrong,101): return "legacy spoof"
	wrong["layout"]=30
	wrong["room"]="ae4:invented"
	if receiver.accept(wrong,101): return "unknown layer"
	wrong["room"]="ae4:rookgate_walk"
	wrong["z"]=0.0
	if receiver.accept(wrong,101): return "off-deck peer"
	var legacy: Dictionary=sender.outgoing(Vector2(1,2),0.0,false,false,{},null)
	var legacy_wire: Variant=JSON.parse_string(JSON.stringify(legacy))
	if legacy.get("layout")!=29 or legacy.size()!=10 or not receiver.accept(legacy_wire,200): return "legacy JSON wire compatibility"
	peer=receiver.advance(0.1,200)[0]
	if peer.room!=null or peer.display!=Vector2(1,2): return "layer change interpolated through locked land"
	world.released=false
	if receiver.accept(packet,300): return "disabled release accepted peer"
	return ""
