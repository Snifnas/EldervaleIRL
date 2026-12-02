extends SceneTree
const G=preload("res://hf1_ground_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf1_ground/manifest.json"))
	if not parsed is Dictionary:
		quit(1)
		return
	var present: Array=[]
	for entry in parsed.get("models",[]):
		var id: String=str(entry["name"])
		present.append(id)
		var model: ArrayMesh=G.source(id)
		if model==null:
			push_error("Missing or invalid authored ground source "+id)
			quit(1)
			return
		var fit: ArrayMesh=G.fit(id,AABB(Vector3(-0.5,0,-0.5),Vector3.ONE))
		if fit==null or absf(fit.get_aabb().position.y)>0.001 or fit.get_aabb().size.x>1.001 or fit.get_aabb().size.y>1.001 or fit.get_aabb().size.z>1.001:
			push_error("Authored ground fit invalid "+id)
			quit(1)
			return
	for id in G.REQUIRED:
		if id not in present:
			push_error("Required scan missing "+id)
			quit(1)
			return
	print("HF1_GROUND_IMPORT_OK")
	quit(0)
