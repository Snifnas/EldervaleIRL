extends SceneTree
# Import the actual bespoke centaur candidate, without changing production approval.
const SKIN=preload("res://skin_avatar.gd")
func _initialize() -> void:
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if args.size()!=1:
		quit(1)
		return
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_file(args[0],state)!=OK:
		push_error("Crystalor GLB import failed")
		quit(1)
		return
	var scene: Node=doc.generate_scene(state)
	if not scene is Node3D:
		if scene!=null: scene.free()
		quit(1)
		return
	var result: Dictionary=SKIN.inspect_scene(scene,{"style":"sword","weapon":"Crystal Greatsword","shield":null})
	if result.is_empty():
		push_error("Crystalor failed native rig/kit/animation contract")
		scene.free()
		quit(1)
		return
	var rig: Skeleton3D=result["rig"]
	for name in ["hind_thigh_l","hind_shin_l","hind_cannon_l","hind_hoof_l","hind_thigh_r","hind_shin_r","hind_cannon_r","hind_hoof_r"]:
		if rig.find_bone(name)<0:
			push_error("Crystalor missing hind leg bone: "+name)
			scene.free()
			quit(1)
			return
	var player: AnimationPlayer=result["player"]
	root.add_child(scene)
	for animation in player.get_animation_list():
		player.play(animation)
		player.advance(player.get_animation(animation).length*0.5)
	scene.queue_free()
	print("CRYSTALOR_NATIVE_IMPORT_OK")
	quit(0)
