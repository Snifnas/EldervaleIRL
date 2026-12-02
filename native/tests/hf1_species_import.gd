extends SceneTree
const G=preload("res://hf1_ground_models.gd")
const REQUIRED=["oak","birch","willow","mushroom","cone","wheat","cattail","reed","orchid","hay","feather","quartz"]
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var parsed: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/hf1_species/manifest.json"))
	if not parsed is Dictionary or parsed.get("models",[]).is_empty():
		quit(1)
		return
	var chosen: Dictionary={}
	var failures: Array=[]
	G.checked=true
	for entry in parsed["models"]:
		var id: String=str(entry["name"])
		if chosen.has(id): continue
		var candidate: String=str(entry["candidate_file"])
		G.approved[candidate]=G.SPECIES_ROOT
		var model: ArrayMesh=G.source(candidate)
		if model==null or model.get_aabb().size.y<=0.001:
			failures.append({"name":id,"candidate":candidate,"reason":"invalid imported mesh"})
			print("HF1_CANDIDATE_REJECT ",candidate)
			continue
		var fit: ArrayMesh=G.fit(candidate,AABB(Vector3(-2,0,-2),Vector3(4,5,4)))
		if fit==null or absf(fit.get_aabb().position.y)>0.001:
			failures.append({"name":id,"candidate":candidate,"reason":"fit failed"})
			print("HF1_CANDIDATE_REJECT ",candidate," fit")
			continue
		chosen[id]=entry
		print("HF1_CANDIDATE_OK ",candidate)
	var result: Dictionary={"selected":chosen.values(),"rejected":failures}
	var out:=FileAccess.open("res://candidate-review.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(result))
	out.close()
	if chosen.is_empty():
		push_error("No licensed models passed engine import")
		quit(1)
		return
	var missing: Array=[]
	for id in REQUIRED:
		if not chosen.has(id): missing.append(id)
	print("HF1_SPECIES_MISSING ",missing)
	print("HF1_SPECIES_IMPORT_OK")
	quit(0)
