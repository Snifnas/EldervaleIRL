extends SceneTree
const G=preload("res://hf1_ground_models.gd")
func _initialize() -> void:
	call_deferred("_run")
func _lod_indices_valid() -> bool:
	var helper=preload("res://fitted_mesh_lods.gd")
	var small:=PackedByteArray()
	small.resize(6)
	small.encode_u16(0,0)
	small.encode_u16(2,65535)
	small.encode_u16(4,17)
	var large:=PackedInt32Array([0,65536,17]).to_byte_array()
	for data in [{"vertex_count":65536,"lods":[2.0,small]},{"vertex_count":65537,"lods":[2.0,large]}]:
		var mirrored: Dictionary=helper.transformed(data,0.5,true)
		if mirrored.get(1.0)!=PackedInt32Array([0,17,int(data.vertex_count)-1]): return false
	return true

func _run() -> void:
	if not _lod_indices_valid():
		push_error("Mirrored LOD winding, index width or fitted distance is incorrect")
		quit(1)
		return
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
		if id=="boulder":
			var levels: Array=fit.get("_surfaces")[0].get("lods",[])
			if levels.is_empty() or levels.size()!=model.get("_surfaces")[0].get("lods",[]).size():
				push_error("Boulder lost its imported distance geometry during fitting")
				quit(1)
				return
	for id in G.REQUIRED:
		if id not in present:
			push_error("Required scan missing "+id)
			quit(1)
			return
	print("HF1_GROUND_IMPORT_OK")
	quit(0)
