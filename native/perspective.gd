extends RefCounted
# Local presentation only; never create a second animated character.
const PATH="user://perspective.cfg"
const DEFAULTS={"first":false,"fov":90.0,"sensitivity":0.003,"bob":0.25,"action":false}
const EYE_HEIGHT=1.63
const EYE_FORWARD=0.11
const PITCH_LIMIT=1.42

static func number(raw: Variant, fallback: float, low: float, high: float) -> float:
	if not (raw is float or raw is int) or not is_finite(float(raw)): return fallback
	return clampf(float(raw),low,high)

static func validated(raw: Dictionary) -> Dictionary:
	return {"first":raw.get("first",false) == true,"fov":number(raw.get("fov"),90.0,70.0,110.0),"sensitivity":number(raw.get("sensitivity"),0.003,0.001,0.008),"bob":number(raw.get("bob"),0.25,0.0,1.0),"action":raw.get("action",false)==true}

static func load_settings() -> Dictionary:
	var config:=ConfigFile.new()
	if config.load(PATH)!=OK: return DEFAULTS.duplicate()
	var raw: Dictionary={}
	for key in DEFAULTS: raw[key]=config.get_value("camera",key,DEFAULTS[key])
	return validated(raw)

static func save_settings(raw: Dictionary) -> bool:
	var config:=ConfigFile.new()
	var values:=validated(raw)
	for key in values: config.set_value("camera",key,values[key])
	return config.save(PATH)==OK

static func forward(yaw: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,yaw)

static func body_heading(yaw: float) -> float:
	return wrapf(yaw+PI,-PI,PI)

static func look_pitch(current: float, dy: float, sensitivity: float) -> float:
	return clampf(current-dy*sensitivity,-PITCH_LIMIT,PITCH_LIMIT)

static func eye_offset(yaw: float, advance: bool, bob: float) -> Vector3:
	return Vector3.UP*(EYE_HEIGHT+bob)+(forward(yaw)*EYE_FORWARD if advance else Vector3.ZERO)

static func facing(yaw: float, origin: Vector2, target: Vector2) -> bool:
	var delta: Vector2=target-origin
	if delta.length_squared()<0.20: return true
	var direction:=forward(yaw)
	return delta.normalized().dot(Vector2(direction.x,direction.z))>=0.45

static func head_part(name: String) -> bool:
	var n:=name.to_lower()
	return n.begins_with("ev_face_") or n.begins_with("ev_hair_") or n.begins_with("ev_hood_")
