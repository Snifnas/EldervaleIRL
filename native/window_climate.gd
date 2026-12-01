extends RefCounted
# Compact capture signature: no dependence on animation time or frame rate.
static func state(day: float,wet: float,rain: float,sky: Dictionary) -> Vector4:
	return Vector4(clampf(day,0.0,1.0),clampf(float(sky.get("cloud",0.1)),0.0,1.0),clampf(wet,0.0,1.0),clampf(maxf(rain,float(sky.get("snow",0.0))),0.0,1.0))

static func mismatch(a: Vector4,b: Vector4) -> float:
	var d: Vector4=(a-b).abs()
	return maxf(maxf(d.x*2.0,d.y),maxf(d.z*0.7,d.w))

static func refresh(a: Vector4,b: Vector4) -> bool:
	return mismatch(a,b)>0.12

static func confidence(a: Vector4,b: Vector4) -> float:
	return 1.0-smoothstep(0.10,0.45,mismatch(a,b))

static func copy_fog(target: Environment,source: Environment) -> void:
	if source==null: return
	target.fog_enabled=source.fog_enabled
	target.fog_light_color=source.fog_light_color
	target.fog_density=source.fog_density
	target.fog_sky_affect=source.fog_sky_affect
	target.fog_sun_scatter=source.fog_sun_scatter
	target.fog_height=source.fog_height
	target.fog_height_density=source.fog_height_density
	# Volumetric fog is deliberately not duplicated in secondary viewports.
