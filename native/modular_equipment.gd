extends RefCounted
# Optional appearance-only adapter for the existing animation owner.
# The build must generate an approved native manifest after real retarget/visual tests.
const MANIFEST="res://data/modular-equipment.json"
const PREFIX="res://assets/generated/equipment/"
static func _bone_name(skin: Skin, rig: Skeleton3D, index: int) -> String:
	var named: String=String(skin.get_bind_name(index))
	if not named.is_empty(): return named
	var bone: int=skin.get_bind_bone(index)
	return String(rig.get_bone_name(bone)) if bone>=0 and bone<rig.get_bone_count() else ""
static func _local_chain(node: Node3D) -> Transform3D:
	var result: Transform3D=node.transform
	var parent: Node=node.get_parent()
	while parent is Node3D:
		result=(parent as Node3D).transform*result
		parent=parent.get_parent()
	return result
static func _same_bind(base: MeshInstance3D, rig: Skeleton3D, donor: MeshInstance3D, donor_rig: Skeleton3D, bone_map: Dictionary) -> bool:
	if base.skin==null or donor.skin==null or base.skin.get_bind_count()!=donor.skin.get_bind_count(): return false
	if base.skin.get_bind_count()==0: return false
	var base_space: Transform3D=_local_chain(rig).affine_inverse()*_local_chain(base)
	var donor_space: Transform3D=_local_chain(donor_rig).affine_inverse()*_local_chain(donor)
	if not base_space.is_equal_approx(donor_space): return false
	for i in range(base.skin.get_bind_count()):
		var source: String=_bone_name(donor.skin,donor_rig,i)
		var dest: String=_bone_name(base.skin,rig,i)
		if source.is_empty() or dest.is_empty() or str(bone_map.get(source,""))!=dest: return false
		if rig.find_bone(dest)<0 or not base.skin.get_bind_pose(i).is_equal_approx(donor.skin.get_bind_pose(i)): return false
	return true
static func _masked_mesh(source: ArrayMesh, triangles: Dictionary, expected: int) -> ArrayMesh:
	if source==null or source.get_surface_count()!=1 or source.get_blend_shape_count()!=0: return null
	if source.surface_get_primitive_type(0)!=Mesh.PRIMITIVE_TRIANGLES: return null
	var arrays: Array=source.surface_get_arrays(0)
	var index: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if index.size()!=expected or index.size()%3!=0 or triangles.is_empty() or triangles.size()>=index.size()/3: return null
	var kept:=PackedInt32Array()
	for i in range(0,index.size(),3):
		if not triangles.has(i/3):
			kept.append(index[i])
			kept.append(index[i+1])
			kept.append(index[i+2])
	if kept.size()==index.size() or kept.is_empty(): return null
	arrays[Mesh.ARRAY_INDEX]=kept
	var result:=ArrayMesh.new()
	# Retain the eight-weight flag if present; let Godot infer the remaining format.
	var flags: int=source.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	result.surface_set_material(0,source.surface_get_material(0))
	return result
static func apply_equipped(model: Node3D, rig: Skeleton3D, gear: Dictionary) -> Dictionary:
	var applied: Dictionary={}
	if not FileAccess.file_exists(MANIFEST): return applied
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not raw is Dictionary or raw.get("schema")!=1 or not raw.get("items") is Dictionary: return applied
	var staged: Array[Dictionary]=[]
	var covered: Dictionary={}
	var base: MeshInstance3D=null
	var expected: int=0
	for slot in gear.keys():
		var id: String="ev:item:"+str(gear[slot]).uri_encode()
		var entry: Variant=raw["items"].get(id)
		if not entry is Dictionary or entry.get("status")!="approved" or entry.get("slot")!=slot: continue
		var file: String=str(entry.get("file",""))
		if file.is_empty() or file.get_file()!=file or file.get_extension()!="glb" or file.contains(".."): continue
		var target_node: Node=model.get_node_or_null(NodePath(str(entry.get("base_mesh",""))))
		if not target_node is MeshInstance3D: continue
		var target_mesh: MeshInstance3D=target_node as MeshInstance3D
		if target_mesh.get_node_or_null(target_mesh.skeleton)!=rig or not target_mesh.mesh is ArrayMesh: continue
		if base!=null and base!=target_mesh: continue
		var coverage: Variant=entry.get("coverage")
		if not coverage is Dictionary or not coverage.get("triangles") is Array: continue
		var count: int=int(coverage.get("index_count",0))
		if count<=0 or (expected!=0 and count!=expected): continue
		var next_mask: Dictionary=covered.duplicate()
		var valid: bool=true
		for t in coverage["triangles"]:
			if not (t is int or t is float) or float(t)!=floor(float(t)) or int(t)<0 or int(t)>=count/3:
				valid=false
				break
			next_mask[int(t)]=true
		if not valid or next_mask.is_empty() or next_mask.size()>=count/3: continue
		var packed: PackedScene=load(PREFIX+file) as PackedScene if ResourceLoader.exists(PREFIX+file) else null
		if packed==null: continue
		var source: Node=packed.instantiate()
		var meshes: Array[Node]=source.find_children("*","MeshInstance3D",true,false)
		var rigs: Array[Node]=source.find_children("*","Skeleton3D",true,false)
		if meshes.size()!=1 or rigs.size()!=1 or not entry.get("bone_map") is Dictionary:
			source.free()
			continue
		var donor: MeshInstance3D=meshes[0] as MeshInstance3D
		var donor_rig: Skeleton3D=rigs[0] as Skeleton3D
		if donor.mesh==null or not _same_bind(target_mesh,rig,donor,donor_rig,entry["bone_map"]):
			source.free()
			continue
		var piece:=MeshInstance3D.new()
		piece.name="CustomEquipment_"+str(slot)
		piece.mesh=donor.mesh
		piece.skin=target_mesh.skin
		piece.material_override=donor.material_override
		for surface in range(donor.mesh.get_surface_count()):
			piece.set_surface_override_material(surface,donor.get_surface_override_material(surface))
		piece.transform=target_mesh.transform
		piece.extra_cull_margin=0.35
		source.free()
		staged.append({"slot":slot,"piece":piece})
		base=target_mesh
		expected=count
		covered=next_mask
	if staged.is_empty(): return applied
	var masked: ArrayMesh=_masked_mesh(base.mesh as ArrayMesh,covered,expected)
	if masked==null:
		for stage in staged: stage["piece"].free()
		return applied
	# All resources and coverage are validated before modifying the avatar.
	base.mesh=masked
	for stage in staged:
		var piece: MeshInstance3D=stage["piece"]
		base.get_parent().add_child(piece)
		piece.skeleton=piece.get_path_to(rig)
		applied[stage["slot"]]=piece
	return applied
