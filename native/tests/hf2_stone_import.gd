extends SceneTree
# Original scene bank, not a whole display scene substituted for a building.
const ROOT="res://assets/hf2_stone/"
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var m: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not m is Dictionary or m.get("license","")!="CC0-1.0":
		quit(1)
		return
	var present: Dictionary={}
	for row in m.get("models",[]):
		var id: String=str(row["name"])
		var packed: PackedScene=load(ROOT+id+".glb") as PackedScene
		if packed==null:
			push_error("Missing imported architecture "+id)
			quit(1)
			return
		var node: Node3D=packed.instantiate() as Node3D
		if node==null:
			quit(1)
			return
		var parts: Array=[]
		if node is MeshInstance3D: parts.append(node)
		parts.append_array(node.find_children("*","MeshInstance3D",true,false))
		var textured: int=0
		for part in parts:
			if part.mesh==null: continue
			for i in range(part.mesh.get_surface_count()):
				var mat: StandardMaterial3D=part.get_active_material(i) as StandardMaterial3D
				if mat!=null and mat.albedo_texture!=null: textured+=1
			var a: AABB=part.get_aabb()
			print("HF2_STONE_PART ",id," ",node.get_path_to(part)," ",a," ",part.mesh.get_surface_count())
		node.free()
		if parts.is_empty() or textured==0:
			push_error("Untextured architecture "+id)
			quit(1)
			return
		present[id]=true
	if not present.has("fort") or not present.has("castle_door"):
		push_error("Required architecture original missing")
		quit(1)
		return
	print("HF2_STONE_IMPORT_OK")
	quit(0)
