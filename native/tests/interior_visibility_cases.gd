extends SceneTree
const SOURCE=preload("res://source_world.gd")
const ROOM=preload("res://interior.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error: String=check(world) if world.open({"practice":true}) else "world open failed"
	world.free()
	if not error.is_empty():
		push_error("IV1: "+error)
		quit(1)
		return
	print("IV1_INTERIOR_OK")
	quit(0)

static func check_room(room: Node3D) -> String:
	var spawn: Vector3=room.to_global(room.get("spawn_point"))
	if not room.call("walkable",Vector2(spawn.x,spawn.z)): return "spawn changed"
	var door: Variant=room.get_meta("iv1_exit",null)
	if not is_instance_valid(door) or door.find_children("IV1_ArtistDoorLeaf*","MeshInstance3D",true,false).size()!=2: return "missing artist exit"
	var groups: Array=room.get("wall_groups")
	var cut: Array=room.get("cutaway_nodes")
	var half: Vector2=room.get("half")
	for first in [false,true]:
		for angle in range(8):
			var cam: Vector3=room.global_position+Vector3(9,6,0).rotated(Vector3.UP,float(angle)*PI/4.0)
			room.call("update_cutaway",cam,first)
			if not door.is_visible_in_tree(): return "exit hidden"
			for group in groups:
				if not group.is_visible_in_tree(): return "solid wall hidden"
			for node in cut:
				var roof: bool=str(node.name).to_lower()=="ceiling" or node==room.get("frontier_ceiling")
				if node.visible!=(first or not roof): return "cutaway hides structural wall"
			var pos: Vector3=room.to_local(room.call("indoor_camera",spawn+Vector3.UP*0.9,cam))
			if not pos.is_finite() or absf(pos.x)>half.x-0.299 or absf(pos.z)>half.y-0.299 or pos.y<4.14: return "orbit not inside solid perimeter"
	for leaf in door.find_children("IV1_ArtistDoorLeaf*","MeshInstance3D",true,false):
		if leaf.mesh==null: return "missing door mesh"
		for n in range(leaf.mesh.get_surface_count()):
			var mat: Material=leaf.get_active_material(n)
			if mat is StandardMaterial3D and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and mat.cull_mode!=BaseMaterial3D.CULL_DISABLED: return "single sided exit"
	return ""

func check(world: Node3D) -> String:
	var selected: Array=[]
	var data: Dictionary=world.get("data")
	for row in data.get("rooms",[]):
		if row.id=="player-home" or row.id=="cottage:5.5:-8.6" or row.get("native_archive",false) or row.get("native_wayfarer",false):
			selected.append(row)
	if selected.size()<2: return "legacy room fixture coverage"
	for row in selected:
		var room:=ROOM.new()
		root.add_child(room)
		room.position=Vector3(500,0,500)
		room.call("build",str(row.name),row)
		var error: String=check_room(room)
		if error.is_empty() and row.id=="player-home" and room.get("source_plans").size()>1:
			if not room.call("load_floor",1): error="upper floor load"
			elif room.has_meta("iv1_exit") or room.find_child("IV1_UpperWallInfill",false,false)==null: error="upper floor fake exit"
		room.free()
		if not error.is_empty(): return str(row.id)+": "+error
	# Generated fallback has no exported door at all; must now have one.
	var fallback:=ROOM.new()
	root.add_child(fallback)
	fallback.call("build","The cottage",{})
	var error: String=check_room(fallback)
	fallback.free()
	return error
