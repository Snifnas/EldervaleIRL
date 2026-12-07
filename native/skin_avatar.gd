extends RefCounted
# Full-skin model staging. Existing player/NPC paths are unchanged until explicit cutover.
const PREFIX = "res://assets/generated/skins/"
const CORE_BONES = ["root","pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","hand_l","hand_r","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"]
const STYLES = {"unarmed":"Unarmed","sword":"Sword","bow":"Bow","staff":"Cast","dagger":"Dagger","axe":"Axe","greatsword":"Greatsword","hammer":"Hammer","polearm":"Polearm","crossbow":"Crossbow","scythe":"Scythe"}

static func _has_clip(player: AnimationPlayer, wanted: String) -> bool:
	for clip in player.get_animation_list():
		var key: String = str(clip).to_lower().replace("|","_").replace("/","_")
		if key == wanted.to_lower() or key.ends_with("_"+wanted.to_lower()):
			var anim: Animation = player.get_animation(clip)
			return anim != null and anim.length > 0.0 and anim.get_track_count() > 0
	return false

static func _attachment(root: Node3D, rig: Skeleton3D, name: String, allowed: Array) -> MeshInstance3D:
	var matches: Array[Node] = root.find_children(name,"MeshInstance3D",true,false)
	if matches.size() != 1:
		return null
	var mesh: MeshInstance3D = matches[0] as MeshInstance3D
	if mesh.mesh == null or mesh.skin != null:
		return null
	var parent: Node = mesh.get_parent()
	while parent != null and parent != root:
		if parent is BoneAttachment3D:
			var joint: BoneAttachment3D = parent as BoneAttachment3D
			if joint.get_parent() == rig and str(joint.bone_name) in allowed and rig.find_bone(str(joint.bone_name)) >= 0:
				return mesh
			return null
		parent = parent.get_parent()
	return null

# Pure scene inspection; callers own the root and must discard on failure.
static func inspect_scene(root: Node3D, combat: Dictionary, check_kit: bool = true) -> Dictionary:
	if root == null:
		return {}
	var rigs: Array[Node] = root.find_children("*","Skeleton3D",true,false)
	var players: Array[Node] = root.find_children("*","AnimationPlayer",true,false)
	if rigs.size() != 1 or players.size() != 1:
		return {}
	var rig: Skeleton3D = rigs[0] as Skeleton3D
	var player: AnimationPlayer = players[0] as AnimationPlayer
	for bone in CORE_BONES:
		if rig.find_bone(bone) < 0:
			return {}
	var style: String = str(combat.get("style",""))
	if not STYLES.has(style):
		return {}
	var attack: String = STYLES[style]
	var roles: Array = ["Idle","Walk","Run","Guard","Dodge","Hit",attack,attack+"_Special","Heavy" if style == "sword" else attack+"_Heavy"]
	for role in roles:
		if not _has_clip(player,role):
			return {}
	var body_count: int = 0
	for child in root.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh.mesh != null and mesh.skin != null and mesh.skin.get_bind_count() > 0 and mesh.get_node_or_null(mesh.skeleton) == rig:
			body_count += 1
	if body_count == 0:
		return {}
	var weapon: MeshInstance3D = null
	var shield: MeshInstance3D = null
	if check_kit:
		if not combat.has("weapon") or not combat.has("shield"):
			return {}
		var weapon_nodes: Array[Node] = root.find_children("SkinWeapon","MeshInstance3D",true,false)
		var shield_nodes: Array[Node] = root.find_children("SkinShield","MeshInstance3D",true,false)
		if combat["weapon"] != null:
			weapon = _attachment(root,rig,"SkinWeapon",["hand_l"] if style == "bow" else ["hand_r"])
			if weapon == null or style == "unarmed":
				return {}
		elif not weapon_nodes.is_empty() or style != "unarmed":
			return {}
		if combat["shield"] != null:
			shield = _attachment(root,rig,"SkinShield",["lowerarm_l","hand_l"])
			if shield == null:
				return {}
		elif not shield_nodes.is_empty():
			return {}
	return {"root":root,"rig":rig,"player":player,"weapon":weapon,"shield":shield,"body_count":body_count}

# Runtime loader accepts trusted catalogue entries only. Never fetch a player-provided URL.
static func stage(record: Dictionary) -> Dictionary:
	if record.get("status") != "approved" or not record.get("combat") is Dictionary:
		return {}
	var path: String = str(record.get("nativeModel",""))
	if not path.begins_with(PREFIX) or not path.ends_with(".glb") or path.contains("..") or path.get_base_dir() != PREFIX.trim_suffix("/"):
		return {}
	if not ResourceLoader.exists(path):
		return {}
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return {}
	var instance: Node = scene.instantiate()
	if not instance is Node3D:
		instance.free()
		return {}
	var result: Dictionary = inspect_scene(instance as Node3D,record["combat"])
	if result.is_empty():
		instance.free()
	return result
