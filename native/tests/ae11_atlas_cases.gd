extends SceneTree
const SOURCE=preload("res://source_world.gd")
const AE11=preload("res://ae11_atlas.gd")
const ART=preload("res://atlas_cartography.gd")
const NAV=preload("res://navigation_preferences.gd")
const POS=preload("res://local_position.gd")
const INFRA=preload("res://ae_infrastructure.gd")
const MAP=preload("res://map_view.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	# No credentials, account IDs, backend, or transport: actual online-mode
	# geometry configuration with an empty isolated snapshot.
	var error: String=check(world) if world.open({"practice":false}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("AE11: "+error)
		quit(1)
		return
	print("AE11_ONLINE_ATLAS_OK")
	quit(0)

static func check(world: Node3D) -> String:
	if not INFRA.release_requested_on_disk(): return "online candidate policy not enabled"
	if not world.call("ae4_live_available"): return "online candidate incomplete: landscape="+str(world.get("annex_landscape").get("errors"))+" sites="+str(world.get("annex_exploration").get("errors"))+" population="+str(world.get("annex_people").size())
	var atlas: RefCounted=world.get("annex_atlas")
	if not atlas.call("configure",world): return "atlas configuration"
	var area: float=0.0
	for key in atlas.get("tile_bounds"):
		var rect: Rect2=atlas.get("tile_bounds")[key]
		if not AE11.WEST.encloses(rect): return "tile outside annex"
		area+=rect.get_area()
	if absf(area-AE11.WEST.get_area())>0.01: return "atlas coverage"
	if atlas.get("tile_bounds").size()>AE11.MAX_TILES: return "tile cap"
	var key: Vector2i=atlas.get("tile_bounds").keys()[0]
	var tex: Texture2D=atlas.call("tile",key)
	if tex==null or atlas.call("tile",key)!=tex: return "tile cache"
	var viewport:=Vector2(1280,720)
	var p:=Vector2(-125,32)
	if ART.unproject(ART.project(p,AE11.WORLD_CENTER,viewport,720,AE11.WORLD_EDGE),AE11.WORLD_CENTER,viewport,720,AE11.WORLD_EDGE).distance_to(p)>0.001: return "projection drift"
	var infra: RefCounted=world.get("infrastructure")
	var landing: Vector2=infra.get("nodes").landing.point
	var west: Vector2=infra.get("nodes").central_west.point
	if not world.call("walkable",Vector2(-36,32.5)) or world.call("walkable",landing) or world.call("gate",landing)!="": return "legacy gate parity"
	if world.call("ae4_layer_pose","annex",landing).is_empty() or not world.call("ae4_presence_valid","annex",landing): return "online annex geometry"
	if AE11.destination(world,landing)!=landing or AE11.destination(world,Vector2.INF)!=null or AE11.destination(world,Vector2(180,0))!=null: return "destination validation"
	var path: PackedVector2Array=atlas.call("route",Vector2(-36,32.5),"legacy",landing,"annex")
	if path.size()<3 or path[0].distance_to(Vector2(-36,32.5))>0.1 or path[-1].distance_to(landing)>0.1: return "Rookgate route"
	path=atlas.call("route",landing,"annex",west,"annex")
	if path.size()<3 or path[0].distance_to(landing)>0.1 or path[-1].distance_to(west)>0.1: return "creek-connected route"
	var crosses: bool=false
	for q in path:
		if absf(q.x+157)<3 and absf(q.y)<1: crosses=true
	if not crosses: return "route did not use creek crossing"
	if not AE11.discovery_markers(world).is_empty(): return "hidden sites leaked"
	var discovery: RefCounted=world.get("annex_exploration")
	var id: String=str(discovery.get("records").keys()[0])
	discovery.call("inspect",id)
	if AE11.discovery_markers(world).size()!=1 or AE11.discovery_markers(world)[0].id!=id: return "discovery filtering"
	var old: Array=[{"point":Vector2(0,0),"name":"Old home"}]
	var expanded: Array=[{"point":landing,"name":"Landing"},{"point":Vector2(180,0),"name":"Invalid"}]
	if NAV.valid_bookmarks(old+expanded,float(world.get("play_edge"))).size()!=1 or NAV.valid_annex_bookmarks(old+expanded,world).size()!=1: return "bookmark namespace"
	var panel:=MAP.new()
	world.add_child(panel)
	panel.configure(landing,{},[],null,world,{}, {},old+expanded, null,"","annex")
	if not panel.get("expanded_map") or panel.get("district_choices").size()!=6 or panel.get("bookmarks").size()!=2: return "actual atlas panel"
	panel.free()
	return ""
