extends SceneTree
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf_artist/manifest.json"))
	if not parsed is Dictionary or parsed.get("models",[]).size()<3:
		push_error("Missing or incomplete HF artist manifest")
		quit(1)
		return
	for entry in parsed["models"]:
		var id: String=str(entry["name"])
		var packed: PackedScene=HF.scene_for(id)
		if packed==null:
			push_error("Missing HF artist model "+id)
			quit(1)
			return
		var model: Node3D=packed.instantiate() as Node3D
		if model==null or not HF.valid_box(HF.bounds(model,true)):
			push_error("Invalid HF artist geometry "+id)
			quit(1)
			return
		var found_texture: bool=false
		for node in model.find_children("*","MeshInstance3D",true,false):
			var part: MeshInstance3D=node as MeshInstance3D
			if part.mesh==null: continue
			for i in range(part.mesh.get_surface_count()):
				var mat: Material=part.get_active_material(i)
				if mat is StandardMaterial3D and mat.albedo_texture!=null: found_texture=true
		var box: AABB=HF.bounds(model,true)
		var fit: Node3D=HF.fitted(packed,AABB(Vector3.ZERO,box.size),0.0)
		if not found_texture or fit==null:
			push_error("HF artist texture/fit invalid "+id)
			model.free()
			if fit!=null: fit.free()
			quit(1)
			return
		var fitted_box: AABB=HF.bounds(fit,true)
		if not fitted_box.position.is_equal_approx(Vector3.ZERO) or not fitted_box.size.is_equal_approx(box.size):
			push_error("HF artist anchor moved "+id)
			model.free()
			fit.free()
			quit(1)
			return
		model.free()
		fit.free()
	print("HF_ARTIST_IMPORT_OK")
	quit(0)
