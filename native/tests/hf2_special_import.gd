extends SceneTree
# Candidates are quarantined. Import validates geometry and records object
# names and materials for visual selection; no automatic role substitution.
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var m: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf2_special_candidates/manifest.json"))
	if not m is Dictionary:
		quit(1)
		return
	var accepted: Array=[]
	for row in m.get("models",[]):
		var id: String=str(row["candidate_file"])
		var packed: PackedScene=load("res://assets/hf2_special_candidates/"+id+".glb") as PackedScene
		if packed==null: continue
		var node: Node3D=packed.instantiate() as Node3D
		if node==null: continue
		var parts: Array=[]
		if node is MeshInstance3D: parts.append(node)
		parts.append_array(node.find_children("*","MeshInstance3D",true,false))
		var okay: bool=false
		for part in parts:
			if not part.mesh is ArrayMesh: continue
			var box: AABB=part.get_aabb()
			if not box.size.is_finite() or not box.position.is_finite(): continue
			var materials: Array=[]
			for i in range(part.mesh.get_surface_count()):
				var mat: StandardMaterial3D=part.get_active_material(i) as StandardMaterial3D
				if mat==null: continue
				materials.append({"name":mat.resource_name,"textured":mat.albedo_texture!=null,"alpha":mat.albedo_color.a,"transparency":mat.transparency})
				okay=true
			print("HF2_SPECIAL_PART ",id," ",node.get_path_to(part)," ",box," ",materials)
		node.free()
		if okay: accepted.append(row)
	var file:=FileAccess.open("res://hf2-special-review.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"accepted":accepted}))
	file.close()
	print("HF2_SPECIAL_CANDIDATES_OK ",accepted.size())
	quit(0 if not accepted.is_empty() else 1)
