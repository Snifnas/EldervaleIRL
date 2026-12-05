extends SceneTree
const SOURCE=preload("res://source_world.gd")
const ROOM=preload("res://interior.gd")
const GRID=preload("res://ae_complete_room_grid.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("CB3: "+error)
		quit(1)
		return
	print("AE7B_CB3_OK")
	quit(0)

func check(world: Node3D) -> String:
	var art: RefCounted=world.get("annex_buildings")
	var exterior: RefCounted=art.get("complete")
	if not exterior.get("ready"): return "complete sites unavailable"
	for site in exterior.get("records").values():
		var record: Dictionary=art.call("room_record",site.room)
		if not record.get("cb3_complete",false): return "missing source room record"
		var room:=ROOM.new()
		root.add_child(room)
		room.position=Vector3(500,0,500)
		room.call("build",str(site.name),record)
		var error: String=check_room(room,site.model)
		room.free()
		if not error.is_empty(): return str(site.model)+": "+error
	return ""

static func check_room(room: Node3D,id: String) -> String:
	var data: RefCounted=room.get("complete_room")
	if data==null or not data.get("ready") or not room.get_meta("cb3_original_room",false): return "original source not constructed"
	var holder: Node3D=room.get_node_or_null("CB3_OriginalArtistInterior")
	if holder==null or holder.get_child_count()!=1 or not holder.scale.is_equal_approx(Vector3.ONE): return "source model resized or substituted"
	var grids: Array=data.get("grids")
	var counts: Array=data.get("furniture_counts")
	if id=="tavern" and (counts[0]<2 or counts[1]<1): return "tavern furnishings insufficient"
	var center: Vector2=data.get("source_center")
	var origin:=Vector2(room.global_position.x,room.global_position.z)
	var initial: Vector3=room.to_global(room.get("spawn_point"))
	if not room.call("walkable",Vector2(initial.x,initial.z)): return "ground spawn"
	if room.call("load_floor",1): return "arbitrary floor switch"
	if room.call("complete_stair",origin+Vector2(100,100),1): return "remote floor switch"
	if room.call("complete_step_allowed",Vector2(initial.x,initial.z),Vector2(initial.x+5,initial.z)): return "long jump"
	var door: Node3D=room.get_meta("iv1_exit")
	if not is_instance_valid(door) or door.find_children("IV1_ArtistDoorLeaf*","MeshInstance3D",true,false).size()!=2: return "authored exit leaves"
	for k in range(2):
		var g: Dictionary=grids[k]
		if not GRID.connected(g): return "furniture disconnected floor"
		var minimum: int=1000 if id=="tavern" and k==0 else 600 if id=="tavern" else 400 if k==0 else 150
		if GRID.count(g)<minimum: return "insufficient walkable coverage"
		var stair: Vector2=origin+g.stair-center
		if not room.call("walkable",stair) or absf(float(room.call("floor_height",stair))-(float(GRID.height(g,g.stair))/100.0+0.02))>0.001: return "stair landing height"
		for first in [false,true]:
			room.call("update_cutaway",Vector3(509,505,509),first)
			for node in data.get("roof_nodes"):
				if node.visible!=first: return "roof cutaway"
			for node in data.get("upper_nodes"):
				if node.visible!=(first or k==1): return "active floor visibility"
			if not door.is_visible_in_tree(): return "door hidden"
		var wall: Node3D=holder.find_child("WallsLevel1" if id=="tavern" else "WallsBrickLevel1",true,false)
		if wall==null or not wall.is_visible_in_tree(): return "structural wall hidden"
		# Check every cell and neighboring void/diagonal transition against the
		# exact compact mask, including all furniture exclusions.
		for z in range(int(g.depth)):
			for x in range(int(g.width)):
				var q:=Vector2i(x,z)
				var p: Vector2=origin+GRID.center(g,q)-center
				var valid: bool=GRID.value(g,q)!=GRID.VOID
				if bool(room.call("walkable",p))!=valid: return "mask mismatch"
				if not valid: continue
				for delta in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1)]:
					var v: Vector2i=q+delta
					var end: Vector2=origin+GRID.center(g,v)-center
					var allowed: bool=GRID.allowed_step(g,GRID.center(g,q),GRID.center(g,v))
					if bool(room.call("complete_step_allowed",p,end))!=allowed: return "swept movement mismatch"
		if not room.call("complete_stair",stair,1-k): return "verified stair transition"
		var arrived: Vector3=room.to_global(room.get("spawn_point"))
		var dest: Dictionary=grids[1-k]
		var expected: Vector2=origin+dest.stair-center
		if Vector2(arrived.x,arrived.z).distance_to(expected)>0.002 or absf(arrived.y-(float(GRID.height(dest,dest.stair))/100.0+0.02))>0.002: return "landing arrival mismatch"
	print("CB3 ",id," original floors, remaining cells ",GRID.count(grids[0]),"/",GRID.count(grids[1]),", artist additions ",counts)
	return ""
