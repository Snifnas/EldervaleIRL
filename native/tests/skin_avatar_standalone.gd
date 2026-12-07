extends SceneTree
const LOADER=preload("res://skin_avatar.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run() -> void:
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_file("res://avatar.glb",state) != OK:
		_fail("Base avatar GLB import failed")
		return
	var model: Node=doc.generate_scene(state)
	if not model is Node3D:
		_fail("Base avatar scene unavailable")
		return
	var node: Node3D=model as Node3D
	root.add_child(node)
	# Base is a legacy multipart source, not a new complete skin. This tests rig and clips only.
	var result: Dictionary=LOADER.inspect_scene(node,{"style":"unarmed","weapon":null,"shield":null},false)
	if result.is_empty():
		node.free()
		_fail("Base rig or unarmed animations not accepted")
		return
	var rig: Skeleton3D=result["rig"]
	var player: AnimationPlayer=result["player"]
	# Synthetic attachment witnesses on the actual imported skeleton.
	var mount:=BoneAttachment3D.new()
	rig.add_child(mount)
	mount.bone_name="hand_r"
	var blade:=MeshInstance3D.new()
	blade.name="SkinWeapon"
	blade.mesh=BoxMesh.new()
	mount.add_child(blade)
	var guard_mount:=BoneAttachment3D.new()
	rig.add_child(guard_mount)
	guard_mount.bone_name="lowerarm_l"
	var guard:=MeshInstance3D.new()
	guard.name="SkinShield"
	guard.mesh=BoxMesh.new()
	guard_mount.add_child(guard)
	var armed: Dictionary={"style":"sword","weapon":"fixture-sword","shield":"fixture-shield"}
	var checked: Dictionary=LOADER.inspect_scene(node,armed)
	if checked.is_empty() or checked["weapon"]!=blade or checked["shield"]!=guard:
		node.free()
		_fail("Full-skin kit rejected correct hand bindings")
		return
	mount.bone_name="hand_l"
	if not LOADER.inspect_scene(node,armed).is_empty():
		node.free()
		_fail("Wrong hand accepted")
		return
	mount.bone_name="hand_r"
	if not LOADER.inspect_scene(node,{"style":"unarmed","weapon":null,"shield":null}).is_empty():
		node.free()
		_fail("Unarmed skin accepted undeclared kit")
		return
	var walk: StringName=&""
	for clip in player.get_animation_list():
		if str(clip).to_lower().ends_with("walk"):
			walk=clip
			break
	if walk==&"":
		node.free()
		_fail("No walk clip")
		return
	player.play(walk)
	player.advance(0.2)
	rig.force_update_all_bone_transforms()
	node.free()
	print("SK2_BASE_RIG_AND_KIT_OK")
	quit(0)
