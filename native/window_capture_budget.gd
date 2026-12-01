extends RefCounted
# R1.4 pure scheduling rules. Ratios compare observed frame time to the
# chosen FPS target, never to an assumed 60 Hz refresh rate.
static func tier(profile: String,pressure: int) -> Dictionary:
	var width: int=384 if profile=="high" else 480 if profile=="ultra" else 576
	if pressure==1: width=roundi(float(width)*2.0/3.0)
	if pressure>=2: width=192
	return {"size":Vector2i(width,roundi(float(width)*2.0/3.0)),
		"moving_ms":180 if pressure==0 else 350 if pressure==1 else 700,
		"idle_ms":500 if pressure==0 else 850 if pressure==1 else 1400}

static func pressure_step(current: int,ratio: float,slow: int,fast: int) -> int:
	if ratio>1.8: return mini(2,current+1)
	if slow>=2 and ratio>1.15: return mini(2,current+1)
	if fast>=4 and ratio<=1.05: return maxi(0,current-1)
	return clampi(current,0,2)

static func same_facade(a: Dictionary,b: Dictionary) -> bool:
	if a.is_empty() or b.is_empty(): return false
	var n: Vector3=a["normal"]
	var displacement: Vector3=b["point"]-a["point"]
	return n.dot(b["normal"])>0.997 and absf(displacement.dot(n))<0.018 and displacement.length()<1.1

static func selection_weight(candidate: Dictionary,previous: Dictionary,score: float) -> float:
	return score*1.35 if same_facade(candidate,previous) else score

static func interval(profile: String,pressure: int,movement: float) -> int:
	var settings: Dictionary=tier(profile,pressure)
	return int(settings["moving_ms"] if movement>0.075 else settings["idle_ms"])
