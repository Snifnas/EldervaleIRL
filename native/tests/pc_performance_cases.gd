extends RefCounted
const P=preload("res://pc_performance.gd")
static func run() -> String:
	if P.actor_rate(5.0,30,false)!=0 or P.actor_rate(13.0,0,false)!=30 or P.actor_rate(24.0,30,false)!=15: return "PC10 LOD distance bands"
	if P.actor_rate(10.0,0,false)!=0 or P.actor_rate(10.0,30,false)!=30: return "PC10 near hysteresis"
	if P.actor_rate(16.0,15,false)!=15 or P.actor_rate(16.0,30,false)!=30: return "PC10 far hysteresis"
	if P.actor_rate(40.0,15,true)!=0: return "PC10 priority actor throttled"
	if P.actor_rate(10.0,0,false,true)!=0: return "PC10 cinematic near band"
	for profile in ["classic","balanced","high","ultra","cinematic"]:
		if P.effect_limit(profile)<24 or P.effect_limit(profile)>64 or P.trail_rate(profile)<30.0 or P.trail_rate(profile)>60.0: return "PC10 invalid visual budget"
		if P.impact_count(profile,false)>P.impact_count(profile,true): return "PC10 impact budget"
	return ""
