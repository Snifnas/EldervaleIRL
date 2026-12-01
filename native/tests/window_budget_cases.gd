extends RefCounted

static func run() -> String:
	var p=preload("res://window_capture_budget.gd")
	if p.tier("high",0)["size"]!=Vector2i(384,256): return "R1.4 high tier changed"
	if p.tier("cinematic",0)["size"]!=Vector2i(576,384): return "R1.4 cinematic tier incorrect"
	if p.tier("ultra",2)["size"]!=Vector2i(192,128): return "R1.4 severe pressure resolution incorrect"
	if p.interval("high",0,0.0)<=p.interval("high",0,0.5): return "R1.4 stationary cadence too fast"
	if p.interval("high",2,0.5)<=p.interval("high",0,0.5): return "R1.4 pressure does not reduce capture cadence"
	if p.pressure_step(0,1.3,1,0)!=0 or p.pressure_step(0,1.3,2,0)!=1: return "R1.4 slowdown hysteresis invalid"
	if p.pressure_step(2,1.0,0,3)!=2 or p.pressure_step(2,1.0,0,4)!=1: return "R1.4 recovery hysteresis invalid"
	var a: Dictionary={"point":Vector3.ZERO,"normal":Vector3.BACK}
	var b: Dictionary={"point":Vector3(0.5,0,0.0),"normal":Vector3.BACK}
	var c: Dictionary={"point":Vector3(0.5,0,0.04),"normal":Vector3.BACK}
	var d: Dictionary={"point":Vector3.ZERO,"normal":Vector3.FORWARD}
	if not p.same_facade(a,b) or p.same_facade(a,c) or p.same_facade(a,d): return "R1.4 facade identity invalid"
	if p.selection_weight(b,a,1.0)<=p.selection_weight(c,a,1.0): return "R1.4 facade hysteresis absent"
	return ""
