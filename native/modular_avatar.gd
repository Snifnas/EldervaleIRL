extends Node3D
# Layered CC0 humanoid parts share one clothing rig. The source clips are
# evaluated on their own rig and retargeted to the actual avatar.
const BASE = "res://assets/humanoid/"
const ART = "res://assets/art/"
const PALETTE = preload("res://equipment_palette.gd")
var target: Skeleton3D
var source: Skeleton3D
var controller: AnimationPlayer
var clips: Dictionary = {}
var rig_sources: Dictionary = {}
var active_mode: String = ""
var blend := 1.0
var last_pose: Array[Quaternion] = []
var gear: Dictionary = {}
var weapon: Node3D
var shield: Node3D
var cape: MeshInstance3D
var cape_mat: ShaderMaterial
var pace := 0.0
var built := false

func _first(root: Node, kind: String) -> Node:
	var children := root.find_children("*",kind,true,false)
	return children[0] if not children.is_empty() else null

func _scene(id: String) -> Node3D:
	var path: String = BASE+id+".glb"
	var packed := load(path) as PackedScene
	if packed==null:
		return null
	var root := packed.instantiate() as Node3D
	add_child(root)
	return root

func build(data: Dictionary) -> bool:
	gear=data.duplicate(true)
	var head := _scene("head")
	if head==null:
		return false
	target=_first(head,"Skeleton3D") as Skeleton3D
	if target==null:
		return false
	# Keep head and neck only; the base file contains a full nude body
	# that otherwise overlaps the garment meshes.
	for node in head.find_children("*","MeshInstance3D",true,false):
		var mesh_node := node as MeshInstance3D
		if "superhero" in str(mesh_node.name).to_lower():
			_crop_head(mesh_node)
	var ranger: bool = _is_ranger(str(gear.get("body","")))
	var body_prefix: String = "male-ranger-" if ranger else "male-peasant-"
	var legs_prefix: String = "male-ranger-" if _is_ranger(str(gear.get("legs",""))) or ranger else "male-peasant-"
	var boots: String = "male-ranger-boots" if not str(gear.get("feet","")).is_empty() else "male-peasant-feet"
	if not _part(body_prefix+"torso","body"):
		return false
	if not _part(body_prefix+"arms","hands"):
		return false
	if not _part(legs_prefix+"legs","legs"):
		return false
	if not _part(boots,"feet"):
		return false
	var head_item: String = str(gear.get("head","")).to_lower()
	if "hood" in head_item or "cowl" in head_item:
		_part("male-ranger-hood","head")
	else:
		_part("hair","")
	# Not every item has an exact model yet. These are fitted visual families.
	if ranger or "plate" in str(gear.get("body","")).to_lower():
		_part("male-ranger-pauldron","body")
	for mode in ["idle","walk","run"]:
		var id: String = "jog" if mode=="run" else str(mode)
		var root := _scene(id)
		if root==null:
			return false
		root.visible=false
		var sk := _first(root,"Skeleton3D") as Skeleton3D
		var ap := _first(root,"AnimationPlayer") as AnimationPlayer
		if sk==null or ap==null:
			return false
		var chosen: StringName = &""
		for clip in ap.get_animation_list():
			if str(clip).to_lower().contains("loop"):
				chosen=clip
				break
		if chosen==&"":
			return false
		ap.get_animation(chosen).loop_mode=Animation.LOOP_LINEAR
		rig_sources[mode]={"rig":sk,"player":ap,"clip":chosen}
	var weap: String = str(gear.get("weapon",""))
	if not weap.is_empty():
		var lower: String = weap.to_lower()
		var model_id: String = ""
		if "bow" in lower and not "crossbow" in lower: model_id="Bow_Wooden"
		elif "axe" in lower: model_id="Axe"
		elif "sword" in lower or "sabre" in lower or "cutlass" in lower: model_id="Sword"
		if not model_id.is_empty():
			weapon=_held(model_id,0.93,weap,false)
	var shield_name: String = str(gear.get("shield",""))
	if not shield_name.is_empty():
		shield=_held("Shield_Round" if "wooden" in shield_name.to_lower() or "round" in shield_name.to_lower() else "Shield_Heater",0.58,shield_name,true)
	if not str(gear.get("cape","")).is_empty():
		_make_cape(str(gear["cape"]))
	built=true
	process_priority=20
	move_animation("idle",0.0)
	return true

func _is_ranger(name: String) -> bool:
	var lower: String = name.to_lower()
	return not lower.is_empty() and not ("peasant" in lower or "novice" in lower or "linen" in lower)

func _crop_head(node: MeshInstance3D) -> void:
	if node.mesh==null:
		return
	var original: Mesh = node.mesh
	var new_mesh := ArrayMesh.new()
	for i in range(original.get_surface_count()):
		var arrays: Array = original.surface_get_arrays(i)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			for j in range(verts.size()):
				indices.append(j)
		var kept := PackedInt32Array()
		for j in range(0,indices.size()-2,3):
			var a: int = indices[j]
			var b: int = indices[j+1]
			var c: int = indices[j+2]
			if minf(verts[a].y,minf(verts[b].y,verts[c].y))>1.49:
				kept.append_array(PackedInt32Array([a,b,c]))
		if not kept.is_empty():
			arrays[Mesh.ARRAY_INDEX]=kept
			new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			new_mesh.surface_set_material(new_mesh.get_surface_count()-1,original.surface_get_material(i))
	if new_mesh.get_surface_count()>0:
		node.mesh=new_mesh
	else:
		node.hide()

func _part(id: String,slot: String) -> bool:
	var root := _scene(id)
	if root==null:
		return false
	var donor := _first(root,"Skeleton3D") as Skeleton3D
	if donor==null:
		root.queue_free()
		return false
	var meshes := root.find_children("*","MeshInstance3D",true,false)
	if meshes.is_empty():
		root.queue_free()
		return false
	for node in meshes:
		var part := node as MeshInstance3D
		if part.skin!=null:
			var skin := part.skin.duplicate() as Skin
			for i in range(skin.get_bind_count()):
				var bone_name: StringName = skin.get_bind_name(i)
				if bone_name==&"":
					var old: int = skin.get_bind_bone(i)
					if old>=0 and old<donor.get_bone_count():
						bone_name=donor.get_bone_name(old)
				var idx: int = target.find_bone(bone_name)
				if idx>=0:
					skin.set_bind_bone(i,idx)
					skin.set_bind_name(i,bone_name)
			part.skin=skin
		part.reparent(self,true)
		part.skeleton=part.get_path_to(target)
		_tint(part,str(gear.get(slot,"")),slot)
	root.queue_free()
	return true

func _item_color(name: String) -> Color:
	if PALETTE.COLORS.has(name):
		return Color(str(PALETTE.COLORS[name]))
	var lower: String = name.to_lower()
	if "archivist" in lower: return Color("#385a83")
	if "sentinel" in lower: return Color("#4c545b")
	if "harvest" in lower: return Color("#647b42")
	if "wayfarer" in lower: return Color("#526b42")
	if "astral" in lower: return Color("#655681")
	return Color.WHITE

func _tint(mesh: MeshInstance3D,name: String,slot: String) -> void:
	if name.is_empty() or mesh.mesh==null:
		return
	var tint: Color = _item_color(name)
	if tint==Color.WHITE:
		return
	for i in range(mesh.mesh.get_surface_count()):
		var mat: Material = mesh.get_active_material(i)
		if not mat is StandardMaterial3D:
			continue
		var copy := mat.duplicate() as StandardMaterial3D
		var material_name: String = copy.resource_name.to_lower()
		if "skin" in material_name or "hand" in material_name or "eye" in material_name:
			continue
		copy.albedo_color=Color.WHITE.lerp(tint,0.65)
		if slot=="body" and "plate" in name.to_lower():
			copy.metallic=0.35
		mesh.set_surface_override_material(i,copy)

func _held(id: String,length: float,name: String,is_shield: bool) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var packed := load(ART+id+".glb") as PackedScene
	if packed==null:
		return root
	var model := packed.instantiate() as Node3D
	root.add_child(model)
	var bounds := AABB()
	var found := false
	for node in model.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		var box: AABB = (root.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
		# Preserve original wood and leather textures. Tint only recognizable metal surfaces.
		for i in range(part.mesh.get_surface_count()):
			var mat: Material = part.get_active_material(i)
			if mat is StandardMaterial3D and ("blade" in mat.resource_name.to_lower() or "metal" in mat.resource_name.to_lower()):
				var copy := mat.duplicate() as StandardMaterial3D
				copy.albedo_color=_item_color(name)
				part.set_surface_override_material(i,copy)
	if found:
		var factor: float = length/maxf(maxf(bounds.size.x,bounds.size.y),maxf(bounds.size.z,0.001))
		model.scale*=factor
		var center: Vector3 = bounds.get_center()
		if not is_shield and id=="Sword":
			center.y=bounds.position.y+bounds.size.y*0.16
		model.position=-center*factor
	return root

func _bone_position(name: String) -> Vector3:
	var idx: int = target.find_bone(name)
	if idx<0:
		return Vector3.ZERO
	return to_local(target.to_global(target.get_bone_global_pose(idx).origin))

func move_animation(mode: String,speed: float) -> void:
	pace=speed
	if not built or not rig_sources.has(mode):
		return
	if active_mode!=mode:
		last_pose.clear()
		for i in range(target.get_bone_count()):
			last_pose.append(target.get_bone_pose_rotation(i))
		blend=0.0
		if controller!=null: controller.stop()
		var entry: Dictionary = rig_sources[mode]
		source=entry["rig"] as Skeleton3D
		controller=entry["player"] as AnimationPlayer
		controller.play(entry["clip"])
		active_mode=mode
	if controller!=null:
		controller.speed_scale=1.0 if mode=="idle" else clampf(speed/(5.6 if mode=="run" else 3.0),0.55,1.4)

func _process(delta: float) -> void:
	if not built or source==null or target==null:
		return
	blend=minf(blend+delta*6.0,1.0)
	for i in range(target.get_bone_count()):
		var bone_name: StringName = target.get_bone_name(i)
		var j: int = source.find_bone(bone_name)
		if j<0 or bone_name==&"root":
			continue
		var sr: Quaternion = source.get_bone_rest(j).basis.get_rotation_quaternion()
		var tr: Quaternion = target.get_bone_rest(i).basis.get_rotation_quaternion()
		var animated: Quaternion = (tr*sr.inverse()*source.get_bone_pose_rotation(j)).normalized()
		if i<last_pose.size():
			animated=last_pose[i].slerp(animated,blend)
		target.set_bone_pose_rotation(i,animated)
	if weapon!=null:
		weapon.position=_bone_position("hand_r")
		weapon.rotation=Vector3(-0.9,0,0.2)
	if shield!=null:
		shield.position=_bone_position("lowerarm_l").lerp(_bone_position("hand_l"),0.65)+Vector3(-0.10,0,0.03)
		shield.rotation=Vector3(0,-0.65,0.1)
	if cape!=null:
		cape.position=_bone_position("spine_03")+Vector3(0,0.10,-0.14)
		cape_mat.set_shader_parameter("pace",pace)

func _make_cape(name: String) -> void:
	cape=MeshInstance3D.new()
	add_child(cape)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(12):
		for col in range(12):
			var a := Vector2(float(col)/12.0,float(row)/12.0)
			var b := a+Vector2(1.0/12.0,0)
			var c := a+Vector2(0,1.0/12.0)
			var d := a+Vector2(1.0/12.0,1.0/12.0)
			for uv in [a,b,c,b,d,c]:
				s.set_uv(uv)
				s.add_vertex(Vector3((uv.x-0.5)*lerpf(0.48,0.8,uv.y),-uv.y*0.92,-0.045-uv.y*0.11))
	s.generate_normals()
	cape.mesh=s.commit()
	cape_mat=ShaderMaterial.new()
	cape_mat.shader=preload("res://cape.gdshader")
	var color: Color = _item_color(name)
	cape_mat.set_shader_parameter("cloth",Color("#526946") if color==Color.WHITE else color)
	cape.material_override=cape_mat
