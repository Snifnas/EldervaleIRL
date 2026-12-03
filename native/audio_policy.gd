extends RefCounted
# Presentation-only audio policy: no progression or external location data.
const REWARD_PRIORITY={"action":1,"kill":2,"craft":2,"habit":3,"wonder":3,"daily":3,"bounty":3,"species":4,"achievement":4,"level":5,"rare":6,"habitMilestone":6,"unlock":7,"major":7,"quest":8,"sublime":8,"security":8,"legend":8,"boss":9}

static func gain(value: float) -> float:
	return linear_to_db(maxf(0.00001,clampf(value,0.0,1.0)))

static func smooth(dt: float,seconds: float) -> float:
	return 1.0-exp(-clampf(dt,0.0,0.25)/maxf(0.01,seconds))

static func room_profile(kind: String) -> Dictionary:
	if kind.is_empty(): return {"wet":0.0,"cutoff":20000.0,"size":0.25,"outdoor":1.0}
	if kind in ["cave","vault"]: return {"wet":0.26,"cutoff":2600.0,"size":0.83,"outdoor":0.04}
	if kind=="cinema": return {"wet":0.055,"cutoff":2900.0,"size":0.40,"outdoor":0.035}
	if kind=="inn": return {"wet":0.10,"cutoff":4200.0,"size":0.40,"outdoor":0.15}
	return {"wet":0.07,"cutoff":3600.0,"size":0.28,"outdoor":0.12}

static func ambience(gate: String,daylight: float,rain: float,wind: float,kind: String) -> Dictionary:
	var room: Dictionary=room_profile(kind)
	var exterior: float=room["outdoor"]
	var woods: bool=gate in ["briarwood","verdant","amber"]
	var cold: bool=gate in ["frostpine","crown"]
	var marsh: bool=gate in ["mossfen","eastmere","tide"]
	var day: float=smoothstep(0.12,0.55,daylight)
	var wet: float=clampf(rain,0.0,1.0)
	return {"wind":exterior*(0.14+clampf(wind,0.0,1.0)*0.46)*(1.2 if cold else 1.0),
		"rain":wet*(0.68 if kind.is_empty() else 0.27),
		"birds":exterior*day*(1.0-wet*0.8)*(0.72 if woods else 0.36 if cold else 0.50),
		"crickets":exterior*(1.0-day)*(1.0-wet*0.8)*(0.72 if marsh else 0.14 if cold else 0.46),
		"hearth":0.46 if kind in ["inn","player-home"] else 0.0,
		"cave":0.30 if kind in ["cave","vault"] else 0.0,
		"water":exterior}

static func nearest_hearth(listener: Vector3,points: PackedVector3Array,previous: Vector3=Vector3.INF) -> Vector3:
	var best: Vector3=Vector3.INF
	var distance: float=INF
	for point in points:
		var d: float=listener.distance_to(point)
		if previous.is_finite() and point.is_equal_approx(previous): d-=0.8
		if d<distance:
			distance=d
			best=point
	return best

static func surface(inside: String,bridge: bool,road_distance: float,gate: String,wetness: float) -> String:
	if inside in ["cave","vault"]: return "stone"
	if not inside.is_empty() or bridge: return "wood"
	if gate=="frostpine" and road_distance>0.4: return "snow"
	if road_distance<0.7: return "stone" if gate in ["market","brickwright","greywatch","crown"] else "dirt"
	if road_distance<1.0 and gate in ["greywatch","crown","brickwright"]: return "gravel"
	if wetness>0.65 and gate in ["mossfen","eastmere","tide"]: return "mud"
	return "grass"

static func wildlife_interval(kind: String,activity: float,roll: float) -> float:
	var base: float=lerpf(22.0,65.0,clampf(roll,0.0,1.0))
	if kind=="owl": base*=2.0
	if kind=="insects": base*=1.35
	return base/maxf(0.20,clampf(activity,0.0,1.0))

static func footstep_gain(speed: float,wetness: float,weight: float) -> float:
	return clampf(0.40+clampf((speed-1.0)/5.0,0.0,1.0)*0.18+clampf(weight,0.0,1.0)*0.05-clampf(wetness,0.0,1.0)*0.04,0.30,0.65)

static func reward(before: Dictionary,after: Dictionary,kind: String,completed: bool=false) -> String:
	if kind=="lore_ending": return "major"
	if kind=="security_claim": return "security"
	if kind=="bounty_claim": return "bounty"
	if kind in ["craft","forge","upgrade","reforge"]: return "craft"
	if kind not in ["quest","objective","daily","habit"]: return ""
	if completed: return "quest"
	if after.get("worldUnlocks",{}).size()>before.get("worldUnlocks",{}).size(): return "unlock"
	if after.get("achievements",{}).size()>before.get("achievements",{}).size(): return "achievement"
	for skill in after.get("xp",{}):
		var old: float=float(before.get("xp",{}).get(skill,0))
		var next: float=float(after["xp"][skill])
		if next>old and preload("res://game_rules.gd").level(next)>preload("res://game_rules.gd").level(old): return "level"
	return "daily" if kind=="daily" else "habit" if kind=="habit" else "action"
