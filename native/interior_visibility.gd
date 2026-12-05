extends RefCounted
## IV1: permanent solid room shell. Exit is a presentation of the existing
## Enter return action, not an additional collision, door state or save path.
const A=preload("res://hf2_architecture_assets.gd")
const HD=preload("res://architecture_hd.gd")
const WALL_HEIGHT: float=3.5
const OPENING: float=1.30
static var opaque_materials: Dictionary={}

static func _opaque(mesh: MeshInstance3D) -> void:
	if mesh.mesh==null: return
	if mesh.material_override is StandardMaterial3D:
		var material: StandardMaterial3D=mesh.material_override
		var copy: Material=_two_sided(material)
		if copy!=material: mesh.material_override=copy
		return
	if mesh.material_override!=null: return
	for surface in range(mesh.mesh.get_surface_count()):
		var material: Material=mesh.get_active_material(surface)
		if material is StandardMaterial3D:
			var copy: Material=_two_sided(material)
			if copy!=material: mesh.set_surface_override_material(surface,copy)

static func _two_sided(material: StandardMaterial3D) -> Material:
	# Leave glazing, cutout leaves, emissive effects and alpha textures alone.
	if material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or material.cull_mode==BaseMaterial3D.CULL_DISABLED: return material
	var key: int=material.get_instance_id()
	if opaque_materials.has(key):
		var row: Array=opaque_materials[key]
		if row[0].get_ref()==material: return row[1]
	var result: StandardMaterial3D=material.duplicate() as StandardMaterial3D
	result.cull_mode=BaseMaterial3D.CULL_DISABLED
	if opaque_materials.size()>=256: opaque_materials.erase(opaque_materials.keys()[0])
	opaque_materials[key]=[weakref(material),result]
	return result

static func prepare(room: Node3D) -> void:
	var groups: Array=[]
	groups.append_array(room.get("wall_groups"))
	groups.append_array(room.get("cutaway_nodes"))
	for group in groups:
		if not is_instance_valid(group): continue
		if group is MeshInstance3D: _opaque(group)
		for mesh in group.find_children("*","MeshInstance3D",true,false): _opaque(mesh)
	var source: Dictionary=room.get("room_source")
	if source.get("frontier_passage",false) or source.get("type","")=="cave": return
	# Imported upper floors also contain the ground-floor south aperture.
	# Infill it rather than invent an upstairs exterior exit.
	var half: Vector2=room.get("half")
	if int(room.get("floor_index"))!=0:
		var mat: Material=HD.surface_material("timber",Color("#76583d"),0.90)
		if mat!=null:
			var panel: MeshInstance3D=room.call("_box",room,Vector3(0,1.14,half.y),Vector3(OPENING,2.28,0.17),mat)
			panel.name="IV1_UpperWallInfill"
		return
	var existing: Node3D=room.find_child("IV1_AuthoredExit",true,false) as Node3D
	if existing==null:
		existing=Node3D.new()
		existing.name="IV1_AuthoredExit"
		room.add_child(existing)
		existing.position=Vector3(0,0,half.y-0.085)
		# Imported floors already have original aperture jambs. Native rooms
		# have actual split south walls, so the same leaves fit both.
		var frame: MeshInstance3D=A.fitted(A.source("castle_door","large_castle_door_frame"),AABB(Vector3(-0.74,0,-0.16),Vector3(1.48,2.38,0.29)))
		if frame!=null: existing.add_child(frame)
		for k in range(2):
			var id: String="large_castle_door_left" if k==0 else "large_castle_door_right"
			var leaf: MeshInstance3D=A.fitted(A.source("castle_door",id),AABB(Vector3(-0.64+float(k)*0.64,0.03,-0.08),Vector3(0.64,2.22,0.13)))
			if leaf!=null:
				leaf.name="IV1_ArtistDoorLeaf_"+str(k)
				existing.add_child(leaf)
		if existing.get_child_count()<3:
			push_warning("IV1 original exit geometry unavailable")
	# Artist doors from AE7 already belong to a real doorway; keep their
	# transform and reuse them. No second door or duplicate collision.
	for mesh in existing.find_children("*","MeshInstance3D",true,false): _opaque(mesh)
	room.set_meta("iv1_exit",existing)
	var label:=Label3D.new()
	label.name="IV1_ExitLabel"
	label.text="Exit"
	label.font_size=28
	label.pixel_size=0.004
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate=Color("#e6d3ac")
	label.outline_size=5
	room.add_child(label)
	var point: Vector3=room.to_local(existing.global_position)
	label.position=point+Vector3(0,2.54,-0.15)

static func show_shell(room: Node3D,first_person: bool) -> void:
	for group in room.get("wall_groups"):
		if is_instance_valid(group) and not group.visible: group.show()
	for node in room.get("cutaway_nodes"):
		if not is_instance_valid(node): continue
		var key: String=str(node.name).to_lower().replace("_","-")
		var roof: bool=key=="ceiling" or node==room.get("frontier_ceiling")
		var wanted: bool=first_person or not roof
		if node.visible!=wanted: node.visible=wanted
	var ceiling: Node3D=room.get("frontier_ceiling")
	if is_instance_valid(ceiling) and ceiling.visible!=first_person: ceiling.visible=first_person
	if room.has_meta("iv1_exit"):
		var door: Variant=room.get_meta("iv1_exit")
		if is_instance_valid(door) and not door.visible: door.show()

static func orbit(room: Node3D,world_target: Vector3,desired: Vector3) -> Vector3:
	# Keep the entire camera-to-player ray inside the room's outer walls.
	# Roof-only cutaway makes this a conventional elevated indoor orbit.
	var target: Vector3=room.to_local(world_target)
	var camera: Vector3=room.to_local(desired)
	var half: Vector2=room.get("half")
	var margin: float=0.30
	var delta:=Vector2(camera.x-target.x,camera.z-target.z)
	var origin:=Vector2(target.x,target.z)
	var factor: float=1.0
	for axis in range(2):
		if absf(delta[axis])<0.00001: continue
		var edge: float=(half[axis]-margin)*signf(delta[axis])
		factor=minf(factor,maxf(0.0,(edge-origin[axis])/delta[axis]))
	# Imported partitions have real rectangular collision footprints. If a
	# partition would occlude the viewer, shorten the horizontal orbit before
	# it instead of hiding the partition or its door.
	var plan: Dictionary=room.get("plan")
	for wall in plan.get("walls",[]):
		var center:=Vector2(float(wall.x),float(wall.z))
		var extent:=Vector2(float(wall.w),float(wall.d))*0.5+Vector2.ONE*0.12
		var lo: float=0.0
		var hi: float=factor
		var hit: bool=true
		for axis in range(2):
			if absf(delta[axis])<0.00001:
				if absf(origin[axis]-center[axis])>extent[axis]: hit=false
				continue
			var a: float=(center[axis]-extent[axis]-origin[axis])/delta[axis]
			var b: float=(center[axis]+extent[axis]-origin[axis])/delta[axis]
			lo=maxf(lo,minf(a,b))
			hi=minf(hi,maxf(a,b))
		if hit and hi>=lo and lo>0.0:
			factor=maxf(0.0,minf(factor,lo-0.015))
	var p: Vector2=origin+delta*clampf(factor,0.0,1.0)
	# Avoid a perfectly vertical look-at (up vector parallel to sightline).
	if p.distance_squared_to(origin)<0.01:
		var centerward: Vector2=(-origin).normalized()
		if centerward.length_squared()<0.5: centerward=Vector2(0,-1)
		p=origin+centerward*0.12
	p=p.clamp(-half+Vector2.ONE*margin,half-Vector2.ONE*margin)
	var y: float=maxf(WALL_HEIGHT+0.65,maxf(camera.y,target.y+3.1))
	return room.to_global(Vector3(p.x,y,p.y))
