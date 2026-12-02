extends SceneTree
const G=preload("res://hf1_ground_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf1_species/manifest.json"))
	if not parsed is Dictionary or parsed.get("models",[]).is_empty():
		quit(1)
		return
	for entry in parsed["models"]:
		var id: String=str(entry["name"])
		var model: ArrayMesh=G.source(id)
		if model==null or model.get_aabb().size.y<=0.001:
			push_error("Missing or invalid tree "+id)
			quit(1)
			return
		var fit: ArrayMesh=G.fit(id,AABB(Vector3(-2,0,-2),Vector3(4,5,4)))
		if fit==null or absf(fit.get_aabb().position.y)>0.001:
			push_error("Tree fit failed "+id)
			quit(1)
			return
	print("HF1_SPECIES_IMPORT_OK")
	quit(0)
