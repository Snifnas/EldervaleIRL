extends SceneTree
# Validate actual Godot scene import and animation/attachment contract for each
# explicitly reviewed native candidate; no account or live world interaction.
const SKIN=preload("res://skin_avatar.gd")
func _initialize() -> void:
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("AI7 workspace required")
		quit(1)
		return
	var root: String=args[0]
	var count: int=0
	var folder: String=root.path_join("native/asset-intake/releases")
	if DirAccess.dir_exists_absolute(folder):
		for name in DirAccess.get_files_at(folder):
			var record: Variant=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(name)))
			if not record is Dictionary:
				push_error("AI7 invalid release record")
				quit(1)
				return
			if record.get("scope")!="companion-native-candidate": continue
			var kit: Variant=JSON.parse_string(FileAccess.get_file_as_string(root.path_join("native/asset-intake/rig-kits").path_join(name)))
			if not kit is Dictionary or not kit.get("combat") is Dictionary:
				push_error("AI7 missing native kit")
				quit(1)
				return
			var outputs: Array=record.get("outputs",[])
			if outputs.size()!=4:
				push_error("AI7 missing native LODs")
				quit(1)
				return
			for i in range(1,4):
				var document:=GLTFDocument.new()
				var state:=GLTFState.new()
				var path: String=root.path_join(str(outputs[i].get("file","")))
				if document.append_from_file(path,state)!=OK:
					push_error("AI7 Godot GLB import failed")
					quit(1)
					return
				var scene: Node=document.generate_scene(state)
				if not scene is Node3D:
					if scene!=null: scene.free()
					push_error("AI7 no native candidate scene")
					quit(1)
					return
				var result: Dictionary=SKIN.inspect_scene(scene,kit["combat"])
				scene.free()
				if result.is_empty():
					push_error("AI7 Godot candidate rig/kit/animation check failed")
					quit(1)
					return
				count+=1
	print("AI7_GODOT_CANDIDATE_IMPORT_OK ",count)
	quit(0)
