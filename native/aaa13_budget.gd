extends RefCounted
# Experimental effects are mutually exclusive. No saved opt-in or combined
# mode: the next launch always starts on the stable rendering path.
const MODES=["off","clouds","water","trees","terrain","window","fog","ssil","ssr","gi"]
const LABELS={"off":"Off (stable)","clouds":"3D clouds","water":"Water refraction","trees":"Detailed trees","terrain":"Extra terrain textures","window":"Isolated window interiors","fog":"Volumetric fog and smoke","ssil":"Screen-space indirect light","ssr":"Screen-space reflections","gi":"SDFGI (high GPU cost)"}
const WAIT_SECONDS: float=1.5
const HERO_INSTANCES: int=12
const OVERLOAD_LIMIT: float=3.0
static func overload_score(previous: float,dt: float) -> float:
	if not is_finite(dt) or dt<=0.0: return previous
	# Accumulate only sustained >100 ms frames. Single stalls are tolerated.
	return clampf(previous+(minf(dt,0.25) if dt>0.10 else -minf(dt,0.1)*0.75),0.0,OVERLOAD_LIMIT)
static func hero_allowed(count: int,remaining: int) -> bool:
	return count>0 and count<=4 and count<=remaining
static func mode(value: Variant) -> String:
	var name: String=str(value)
	return name if name in MODES else "off"
static func permitted(value: Variant,quality: String,forward: bool) -> String:
	if not forward or quality not in ["high","ultra","cinematic"]: return "off"
	return mode(value)
static func atlas(requested: int) -> int:
	return clampi(requested,2048,4096)
static func scale(requested: float) -> float:
	return clampf(requested,0.70,1.0)
static func stream_pause(last_ms: float) -> int:
	return clampi(ceili(maxf(0.0,last_ms-5.0)/8.0),0,3)
