extends SceneTree
const A=preload("res://hf2_architecture_assets.gd")
const S=preload("res://hf2_modular_architecture.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string(A.ROOT+"manifest.json"))
	if not parsed is Dictionary:
		quit(1)
		return
	var accepted: Array=[]
	var rejected: Array=[]
	for row in parsed.get("models",[]):
		var id: String=str(row["id"])
		var mesh: ArrayMesh=A.source(id)
		if mesh==null:
			rejected.append({"id":id,"reason":"invalid imported original"})
			print("HF2_SOURCE_INVALID ",id)
			continue
		accepted.append(row)
		print("HF2_SOURCE_VALID ",id," ",mesh.get_aabb()," surfaces=",mesh.get_surface_count())
	for id in ["small_housesmallwallslower","small_housesmallwallslowerbrick","medium_housemediumwallslower","medium_housemediumwallslowerbrick"]:
		print("HF2_APERTURES ",id," ",A.openings(id))
	var result: Dictionary={"accepted":accepted,"rejected":rejected}
	var file:=FileAccess.open("res://hf2-import-review.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	if accepted.is_empty():
		quit(1)
		return
	print("HF2_ORIGINAL_IMPORT_OK ",accepted.size())
	quit(0)
