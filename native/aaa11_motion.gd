extends RefCounted
# Small deterministic presentation policy; movement speed and combat timing
# remain authoritative in landscape/combat_timing.
static func mode(speed: float,previous: String) -> String:
	if speed<0.09 or (previous=="idle" and speed<0.18): return "idle"
	if speed>4.05 or (previous=="run" and speed>3.45): return "run"
	return "walk"

static func rate(speed: float,kind: String) -> float:
	if kind=="idle": return 1.0
	return clampf(speed/(5.6 if kind=="run" else 3.0),0.18,1.42)

static func approach(current: float,wanted: float,dt: float) -> float:
	return lerpf(current,wanted,1.0-exp(-clampf(dt,0.0,0.10)*15.0))

static func blend_time(old: String,next: String) -> float:
	if next=="idle": return 0.18
	if old=="idle": return 0.16
	return 0.22

static func stance_weight(relative: float,speed: float) -> float:
	return (1.0-smoothstep(0.018,0.105,relative))*smoothstep(0.12,0.65,speed)

static func planted_goal(point: Vector3,anchor: Vector3,weight: float) -> Vector3:
	var d:=Vector3(anchor.x-point.x,0.0,anchor.z-point.z)
	return point+d.limit_length(0.085)*clampf(weight,0.0,1.0)
