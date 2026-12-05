extends SceneTree
# Frozen spatial oracle from da24d48. Keep independent of the sector manifest.
static func legacy_gate(p: Vector2) -> String:
	var x: float=p.x/1.75
	var z: float=p.y/1.75
	if (x>=-25 and x< -19 and ((z>=5.5 and z<=19) or (z>=-17 and z<=-8))) or (z>18 and z<=24 and x>=-19 and x<=-9.5) or (z< -20 and z>=-25 and x>=5 and x<=10): return "alderwick"
	if maxf(absf(x),absf(z))>=35.2:
		if absf(x)>absf(z): return "amber" if x<0 else "tide"
		return "crown" if z<0 else "verdant"
	if x< -19: return "briarwood"
	if x> -19 and x< -4 and z< -20: return "greywatch"
	if x>15+1.25*sin(z*0.105)-3.4: return "eastmere"
	if z< -20: return "frostpine"
	if z>18: return "mossfen"
	if x>2.7 and x<11.5 and z>4 and z<12: return "barleyfield"
	if z< -10 and z> -15.8 and x> -6.7 and x<6.7: return "market"
	if x> -13.5 and x< -9.4 and z>8.3 and z<12.5: return "brickwright"
	return "alderwick"


const SOURCE=preload("res://source_world.gd")
const PRESENCE=preload("res://live_presence.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var world:=SOURCE.new()
	root.add_child(world)
	var error:=check_world(world) if world.open({}) else "Native world failed to open"
	world.free()
	if not error.is_empty():
		push_error(error)
		quit(1)
		return
	print("AE2_SECTOR_PARITY_OK")
	quit(0)

static func check_world(world: Node3D) -> String:
	if not is_instance_valid(world) or not world.valid: return "Full native world failed to open"
	var inventory: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/ae1_baseline_inventory.json"))
	for j in range(-931,931):
		for i in range(-931,931):
			var p:=Vector2((i+0.5)/10.0,(j+0.5)/10.0)
			if world.gate(p)!=legacy_gate(p): return "Gate mismatch at "+str(p)
	# Exact cuts, diagonal ties and adjacent representable metre offsets.
	for x in [-53.2,-35.2,-25.0,-19.0,-13.5,-9.5,-9.4,-6.7,-4.0,2.7,5.0,6.7,10.0,11.5,35.2,53.2]:
		for z in [-53.2,-35.2,-25.0,-20.0,-17.0,-15.8,-10.0,-8.0,4.0,5.5,8.3,12.0,12.5,18.0,19.0,24.0,35.2,53.2]:
			for dx in [-0.00001,0,0.00001]:
				for dz in [-0.00001,0,0.00001]:
					var p:=Vector2(x*1.75+dx,z*1.75+dz)
					if world.gate(p)!=legacy_gate(p): return "Boundary mismatch at "+str(p)
	for j in range(-930,931):
		var z:=j/10.0
		for offset in [-0.00001,0,0.00001]:
			var p:=Vector2(1.75*(15+1.25*sin(z/1.75*0.105)-3.4)+offset,z)
			if world.gate(p)!=legacy_gate(p): return "River boundary mismatch at "+str(p)
	for row in inventory.people:
		if world.gate(Vector2(row.x,row.z))!=row.gate: return "NPC gate changed for "+str(row.id)
	var all: Dictionary={}
	for region in inventory.regions: all[region.id]=true
	for state in [{},{"worldUnlocks":all}]:
		world.update_state({"state":state})
		for crossing in inventory.accessGates:
			for dx in [-0.3,0,0.3]:
				for dz in [-0.3,0,0.3]:
					var p:=Vector2(crossing[1]+dx,crossing[2]+dz)
					var allowed: bool=world.physical_walkable(p) and world.unlocked(legacy_gate(p))
					if world.walkable(p)!=allowed: return "Access mismatch at "+str(crossing)
		for p in [Vector2(-110,32.5),Vector2(105,0),Vector2(INF,0),Vector2(0,NAN)]:
			if world.gate(p)!="" or world.physical_walkable(p) or world.walkable(p) or not is_nan(world.walk_height(p)): return "Unauthored ground accepted at "+str(p)
	world.update_state({"state":{"worldUnlocks":{"":true,"invented":true}}})
	if world.unlocked("") or world.unlocked("invented"): return "Unknown gate unlocked"
	var sender:=PRESENCE.new()
	if sender.valid_room(null,Vector2(-110,32.5)) or not sender.valid_room(null,Vector2.ZERO): return "Layout 29 bounds changed"
	# The entire old perimeter belongs to a locked frontier. An at-grade exit
	# preserving every gate classification is impossible for a new account.
	for i in range(-930,931):
		var v:=i/10.0
		for p in [Vector2(v,-93),Vector2(v,93),Vector2(-93,v),Vector2(93,v)]:
			if world.unlocked(world.gate(p)): return "Starter escape at "+str(p)
	var approach: PackedVector2Array=world.route(Vector2(0,-3.5),Vector2(-36,32.5))
	if approach.is_empty() or approach[-1].distance_to(Vector2(-36,32.5))>0.8: return "Rookgate approach unreachable from Hearthcross"
	for p in approach:
		if not world.walkable(p): return "Approach crosses locked ground"
	print("AE2 compared 3467044 legacy midpoints, 85 NPCs, eight crossings and two account states; Rookgate approach points ",approach.size())
	return ""
