extends SceneTree
# Import all genuine selected furniture before publishing the expanded bank.
const HF=preload("res://hf_artist_models.gd")
const REQUIRED=["chest","chair_b","bench","table","table_b","round_table","shelf","shelf_b","cabinet","bed"]
func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	for id in REQUIRED:
		var packed: PackedScene=HF.scene_for(id)
		if packed==null:
			push_error("Missing verified artist furniture "+id)
			quit(1)
			return
		var node: Node3D=packed.instantiate() as Node3D
		if node==null:
			quit(1)
			return
		var box: AABB=HF.bounds(node,true)
		var count: int=0
		for part in node.find_children("*","MeshInstance3D",true,false):
			if part.mesh==null: continue
			for i in range(part.mesh.get_surface_count()):
				var material: StandardMaterial3D=part.get_active_material(i) as StandardMaterial3D
				if material!=null and material.albedo_texture!=null: count+=1
		node.free()
		if not HF.valid_box(box) or count==0:
			push_error("Invalid artist furniture geometry "+id)
			quit(1)
			return
		print("AE7B_FURNITURE ",id," ",box.size)
	print("AE7B_FURNITURE_IMPORT_OK")
	quit(0)
