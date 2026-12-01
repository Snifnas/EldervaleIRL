extends RefCounted
# Local display/navigation preference, not gameplay state or an auth credential.
# No position records for anonymous or practice sessions.
static func path(owner: String) -> String:
	return "user://position-"+owner.sha256_text()+".cfg"

static func valid(data: Dictionary,world: Node) -> bool:
	if not is_instance_valid(world) or data.get("version")!=1: return false
	for k in ["x","z","yaw","heading","pitch","zoom"]:
		var value: Variant=data.get(k)
		if not (value is float or value is int) or not is_finite(float(value)): return false
	if absf(float(data["yaw"]))>TAU*2 or absf(float(data["heading"]))>TAU*2 or float(data["pitch"])<0.26 or float(data["pitch"])>1.15 or float(data["zoom"])<4.5 or float(data["zoom"])>18: return false
	return world.call("walkable",Vector2(data["x"],data["z"]))

static func load_for(owner: String,practice: bool,world: Node) -> Dictionary:
	if owner.is_empty() or practice: return {}
	var config:=ConfigFile.new()
	if config.load(path(owner))!=OK: return {}
	var data: Variant=config.get_value("position","value",{})
	if not data is Dictionary or not valid(data,world): return {}
	return data

static func save_for(owner: String,practice: bool,world: Node,data: Dictionary) -> bool:
	if owner.is_empty() or practice or not valid(data,world): return false
	var config:=ConfigFile.new()
	config.set_value("position","value",data)
	return config.save(path(owner))==OK
