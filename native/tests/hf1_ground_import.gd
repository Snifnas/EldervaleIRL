extends SceneTree
const G=preload("res://hf1_ground_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	for id in G.NAMES:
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
	print("HF1_GROUND_IMPORT_OK")
	quit(0)
