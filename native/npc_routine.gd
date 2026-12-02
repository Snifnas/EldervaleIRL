extends RefCounted
# Deterministic local schedule. Only loaded residents walk; unloaded residents
# are initialized at their authored work anchor. No quest/account mutation.
static func hour(mode: String,clock: Dictionary) -> float:
	match mode:
		"day": return 12.0
		"dawn": return 7.0
		"dusk": return 18.5
		"night": return 23.5
	return float(clock.get("hour",12))+float(clock.get("minute",0))/60.0
static func activity(id: String,h: float) -> String:
	var shift: float=float(posmod(hash(id),60))/60.0
	if h<6.0+shift or h>=22.0+shift: return "Resting"
	if h<8.0+shift: return "Morning walk"
	if h<12.0+shift: return "Working"
	if h<14.0+shift: return "Taking a break"
	if h<18.0+shift: return "Working"
	return "Evening stroll"
static func anchor(home: Vector2,id: String,activity_name: String,allowed: Callable) -> Vector2:
	if activity_name=="Working": return home
	var radius: float=2.2 if activity_name=="Resting" else 3.8 if activity_name=="Taking a break" else 5.0
	var angle: float=float(posmod(hash(id+activity_name),628))*0.01
	for ring in [radius,radius*0.65,radius*0.35]:
		for i in range(8):
			var a: float=angle+float(i)*TAU/8.0
			var target: Vector2=home+Vector2(cos(a),sin(a))*float(ring)
			if clear(home,target,allowed): return target
	return home
static func clear(a: Vector2,b: Vector2,allowed: Callable) -> bool:
	var steps: int=maxi(1,ceili(a.distance_to(b)/0.28))
	for i in range(steps+1):
		if not bool(allowed.call(a.lerp(b,float(i)/float(steps)))): return false
	return true
static func step(point: Vector2,target: Vector2,dt: float) -> Vector2:
	return point.move_toward(target,0.82*clampf(dt,0.0,0.08))
