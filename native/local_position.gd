extends RefCounted
const LOCAL_IO=preload("res://local_preference_io.gd")
# Local display/navigation preference, not gameplay state or an auth credential.
# No position records for anonymous or practice sessions.
static func path(owner: String) -> String:
	return "user://position-"+owner.sha256_text()+".cfg"

static func expanded_path(owner: String) -> String:
	return "user://position-ae4-"+owner.sha256_text()+".cfg"

static func valid(data: Dictionary,world: Node) -> bool:
	if not is_instance_valid(world) or data.get("version") not in [1,2]: return false
	for k in ["x","z","yaw","heading","pitch","zoom"]:
		var value: Variant=data.get(k)
		if not (value is float or value is int) or not is_finite(float(value)): return false
	if absf(float(data["yaw"]))>TAU*2 or absf(float(data["heading"]))>TAU*2 or float(data["pitch"])<0.26 or float(data["pitch"])>1.15 or float(data["zoom"])<4.5 or float(data["zoom"])>18: return false
	var point:=Vector2(data["x"],data["z"])
	if data.get("version")==1: return not data.has("layer") and bool(world.call("walkable",point))
	var layer: Variant=data.get("layer")
	return layer is String and layer in ["annex","rookgate_walk","creek_walk"] and world.has_method("ae4_layer_pose") and not world.call("ae4_layer_pose",layer,point).is_empty()

static func load_for(owner: String,practice: bool,world: Node) -> Dictionary:
	if owner.is_empty() or practice: return {}
	var config:=ConfigFile.new()
	# Legacy fallback is never overwritten by an expanded position. On an
	# older build or disabled release, load the last valid legacy position.
	if world.has_method("ae4_live_available") and world.call("ae4_live_available") and config.load(expanded_path(owner))==OK:
		var expanded: Variant=config.get_value("position","value",{})
		if expanded is Dictionary and expanded.get("version")==2 and valid(expanded,world): return expanded
	return load_legacy(owner,practice,world)

static func load_legacy(owner: String,practice: bool,world: Node) -> Dictionary:
	if owner.is_empty() or practice: return {}
	var config:=ConfigFile.new()
	if config.load(path(owner))!=OK: return {}
	var data: Variant=config.get_value("position","value",{})
	if not data is Dictionary or data.get("version")!=1 or not valid(data,world): return {}
	return data

static func save_for(owner: String,practice: bool,world: Node,data: Dictionary) -> bool:
	if owner.is_empty() or practice or not valid(data,world): return false
	var config:=ConfigFile.new()
	config.set_value("position","value",data)
	if data.get("version")==2: return LOCAL_IO.replace_config(config,expanded_path(owner))
	if not LOCAL_IO.replace_config(config,path(owner)): return false
	# Returning to legacy invalidates the expanded preference after the
	# legacy record is successfully written.
	if FileAccess.file_exists(expanded_path(owner)): DirAccess.remove_absolute(ProjectSettings.globalize_path(expanded_path(owner)))
	return true
