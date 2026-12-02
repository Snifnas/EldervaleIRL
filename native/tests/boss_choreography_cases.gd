extends RefCounted
const B=preload("res://boss_choreography.gd")
const R=preload("res://combat_rules.gd")
static func run() -> String:
	if B.PROFILES.size()!=R.PATTERNS.size(): return "PC9 regional profile coverage"
	for gate in R.PATTERNS:
		if not B.PROFILES.has(gate): return "PC9 missing region "+gate
		for key in R.PATTERNS[gate]:
			if B.candidates(gate,key,key).is_empty(): return "PC9 missing choreography "+gate+"/"+key
	var point:=Vector2(4,3)
	var intent={"kind":"stars","x":1.0,"z":2.0}
	if B.center(intent,point)!=Vector2(1,2) or B.center({"kind":"sweep"},point)!=point: return "PC9 danger area disagrees with combat"
	for phase in [1,2,3]:
		if not is_equal_approx(B.wind_phase(0.0,1.3,0.56,phase),0.56) or B.wind_phase(1.3,1.3,0.56,phase)!=0.0: return "PC9 contact timing"
		var prev: float=0.0
		for i in range(1,31):
			var value: float=B.wind_phase(1.3*(1.0-float(i)/30.0),1.3,0.56,phase)
			if value<prev: return "PC9 nonmonotonic windup"
			prev=value
	if not is_equal_approx(B.recovery_phase(1.0,0.56),0.56) or B.recovery_phase(0.0,0.56)!=1.0: return "PC9 recovery timing"
	return ""
