extends RefCounted
# Presentation only. No physics, extra viewport or GPU history.
const LOOKS=["natural","filmic","neutral"]
const LOOK_NAMES={"natural":"Natural","filmic":"Filmic","neutral":"Neutral"}
const SHOTS={
	"portrait":{"fov":38.0,"pitch":0.30,"zoom":3.6,"height":1.15},
	"adventure":{"fov":52.0,"pitch":0.58,"zoom":8.0,"height":0.95},
	"landscape":{"fov":66.0,"pitch":0.38,"zoom":15.0,"height":1.05},
	"overhead":{"fov":48.0,"pitch":1.15,"zoom":13.0,"height":0.90}
}
static func look_name(value: Variant) -> String:
	var name: String=str(value)
	return name if name in LOOKS else "natural"

static func grade(look: String,day: float,cloud: float,inside: bool,base_sat: float) -> Vector3:
	var d: float=clampf(day,0.0,1.0)
	var c: float=clampf(cloud,0.0,1.0)
	var saturation: float=clampf(base_sat,0.90,1.14)
	match look_name(look):
		"neutral": return Vector3(1.0,1.0,1.0)
		"filmic": return Vector3(1.035 if inside else lerpf(1.04,1.0,d),lerpf(1.045,1.105,d),clampf(saturation*(0.91-c*0.055),0.83,1.04))
	return Vector3(1.025 if inside else lerpf(1.035,1.0,d),lerpf(1.015,1.065,d),clampf(saturation*(1.0-c*0.035),0.90,1.12))

static func lead(velocity: Vector2,inside: bool,blocked: bool,enabled: bool) -> Vector3:
	if inside or blocked or not enabled: return Vector3.ZERO
	var v: Vector2=(velocity*0.17).limit_length(0.65)
	return Vector3(v.x,0.0,v.y)

static func approach(current: Vector3,wanted: Vector3,weight: float,snap: bool) -> Vector3:
	if snap or not current.is_finite(): return wanted
	return current.lerp(wanted,clampf(weight,0.0,1.0))

static func photo_offset(yaw: float,pan: Vector2) -> Vector3:
	return Vector3(clampf(pan.x,-1.2,1.2),clampf(pan.y,-0.5,0.8),0).rotated(Vector3.UP,yaw)

static func terrain_clearance(y: float,ground_y: float) -> float:
	return maxf(y,ground_y+1.2) if is_finite(ground_y) else y
