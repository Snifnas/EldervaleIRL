extends SceneTree
const HF=preload("res://hf_artist_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf_artist/manifest.json"))
	if not parsed is Dictionary or parsed.get("models",[]).size()!=HF.NAMES.size():
		push_error("Missing or incomplete HF artist manifest")
		quit(1)
		return
	var seen: Dictionary={}
	for entry in parsed["models"]:
		var id: String=str(entry["name"])
		if seen.has(id) or id not in HF.NAMES or entry.get("quality","")!="original-2k" or entry.get("textureDimensions",[]).is_empty() or int(entry.get("triangles",0))!=int(entry.get("sourceTriangles",-1)):
			push_error("HF3 missing original geometry/texture provenance "+id)
			quit(1)
			return
		seen[id]=true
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
	var source: PackedScene=HF.scene_for("chair")
	var reference: Node3D=source.instantiate() as Node3D
	var target: AABB=HF.bounds(reference,true)
	reference.free()
	var scene:=Node3D.new()
	var owned:=Node3D.new()
	owned.name="hf-artist-chair-0-0"
	scene.add_child(owned)
	var dummy:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=target.size
	dummy.mesh=box
	dummy.position=target.get_center()
	owned.add_child(dummy)
	var neighbor:=Node3D.new()
	neighbor.name="KeepDecoration"
	scene.add_child(neighbor)
	var report: Dictionary=HF.replace_tagged_report(scene)
	if report["replaced"]!=1 or owned.get_child_count()!=1 or not owned.has_node("HFArtistReplacement") or not is_instance_valid(neighbor):
		scene.free()
		push_error("HF3 exact section replacement failed")
		quit(1)
		return
	var again: Dictionary=HF.replace_tagged_report(scene)
	if again["already"]!=1 or again["replaced"]!=0:
		scene.free()
		push_error("HF3 replacement is not idempotent")
		quit(1)
		return
	scene.free()
	print("HF_ARTIST_IMPORT_OK")
	quit(0)
