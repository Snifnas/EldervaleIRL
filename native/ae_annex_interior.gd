extends RefCounted
## Artist floor and furniture, structural walls with actual PBR materials.
## No substitute props; fail closed if a selected source model is missing.
const A=preload("res://hf2_architecture_assets.gd")
const HF=preload("res://hf_artist_models.gd")
const HD=preload("res://architecture_hd.gd")

static func furnish(room: Node3D,record: Dictionary,plan: Dictionary) -> bool:
	var half:=Vector2(float(plan.w),float(plan.d))*0.5
	var floor_id: String="medium_housemediumfloor" if record.get("large",false) else "small_housesmallfloor"
	var floor: MeshInstance3D=A.fitted(A.source(floor_id),AABB(Vector3(-half.x,-0.13,-half.y),Vector3(half.x*2.0,0.13,half.y*2.0)))
	if floor==null: return false
	room.add_child(floor)
	var type: String=str(record.type)
	var stone: Material=HD.surface_material("stone_wall",Color("#827b6e"),0.94)
	var plaster: Material=HD.surface_material("plaster",Color("#c1b19a"),0.91)
	var timber: Material=HD.surface_material("timber",Color("#75583e"),0.86)
	if stone==null or plaster==null or timber==null: return false
	var wall: Material=stone if type in ["observatory","musicroom","library"] else plaster
	var groups: Array[Node3D]=[]
	for i in range(4):
		var group:=Node3D.new()
		room.add_child(group)
		groups.append(group)
		var along_x: bool=i<2
		var length: float=half.x*2.0 if along_x else half.y*2.0
		group.position=Vector3(0,0,-half.y if i==0 else half.y) if along_x else Vector3(-half.x if i==2 else half.x,0,0)
		if not along_x: group.rotation.y=PI*0.5
		# South wall has a real visual doorway and structural lintel.
		if i==1:
			var span: float=(length-1.10)*0.5
			for side in [-1.0,1.0]:
				room.call("_box",group,Vector3(float(side)*(0.55+span*0.5),1.25,0),Vector3(span,2.5,0.20),wall)
			room.call("_box",group,Vector3(0,2.38,0),Vector3(1.10,0.24,0.22),timber)
		else: room.call("_box",group,Vector3(0,1.25,0),Vector3(length,2.5,0.20),wall)
		room.call("_box",group,Vector3(0,2.52,0),Vector3(length,0.15,0.25),timber)
		for side in [-1.0,1.0]:
			room.call("_box",group,Vector3(float(side)*(length*0.5-0.10),1.24,0),Vector3(0.18,2.48,0.26),timber)
	var existing: Array=room.get("wall_groups")
	existing.assign(groups)
	# Keep a generous central aisle. Each furnished object uses its exact
	# artist mesh proportions and measured transformed collision footprint.
	var names: Array=record.get("artist_furnishings",[])
	if names.size()!=4: return false
	var positions: Array[Vector2]=[Vector2(-half.x+0.78,-half.y+0.76),Vector2(half.x-0.78,-half.y+0.76),Vector2(-half.x+0.78,half.y*0.34),Vector2(half.x-0.78,half.y*0.34)]
	for i in range(names.size()):
		var packed: PackedScene=HF.scene_for(str(names[i]))
		if packed==null: return false
		var model: Node3D=packed.instantiate() as Node3D
		if model==null: return false
		var bounds: AABB=HF.bounds(model,true)
		if not HF.valid_box(bounds):
			model.free()
			return false
		var cap:=Vector3(1.30,1.98,1.06)
		if str(names[i])=="bed": cap=Vector3(1.20,1.40,1.65)
		var factor: float=minf(cap.x/bounds.size.x,minf(cap.y/bounds.size.y,cap.z/bounds.size.z))
		if factor<=0.0 or not is_finite(factor):
			model.free()
			return false
		var wrapper:=Node3D.new()
		wrapper.name="AE7_Artist_"+str(names[i])
		var q: Vector2=positions[i]
		var center: Vector3=bounds.get_center()*factor
		wrapper.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),Vector3(q.x-center.x,-bounds.position.y*factor,q.y-center.z))
		wrapper.add_child(model)
		room.add_child(wrapper,true)
		var fit: AABB=HF.bounds(wrapper,true)
		if not HF.valid_box(fit) or absf(fit.get_center().x)+fit.size.x*0.5>half.x-0.09 or absf(fit.get_center().z)+fit.size.z*0.5>half.y-0.09: return false
		plan.blocks.append({"x":fit.get_center().x,"z":fit.get_center().z,"w":fit.size.x,"d":fit.size.z})
		wrapper.set_meta("ae7_artist_furniture",true)
	room.call("_lamp",Vector3(0,2.25,-half.y*0.45),Color("#ffe0b4"),0.95,5.0)
	room.call("_lamp",Vector3(0,2.25,half.y*0.55),Color("#ffe9cb"),0.70,4.0)
	room.set_meta("ae7_furnished",true)
	return true
