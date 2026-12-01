extends RefCounted
const A=preload("res://aaa13_budget.gd")
static func run() -> String:
	for name in A.MODES:
		if A.permitted(name,"classic",true)!="off" or A.permitted(name,"high",false)!="off" or A.permitted(name,"high",true)!=name: return "AAA13 isolated effect policy"
	if A.mode("all")!="off" or A.mode(true)!="off": return "AAA13 legacy aggregate switch"
	if A.atlas(8192)!=4096 or A.scale(1.1)!=1.0: return "AAA13 GPU bounds"
	if A.stream_pause(0)!=0 or A.stream_pause(200)!=3: return "AAA13 streaming cooldown"
	if not A.hero_allowed(4,4) or A.hero_allowed(5,12) or A.hero_allowed(3,2) or A.hero_allowed(0,12): return "AAA13 hero instance budget"
	var pressure: float=0.0
	for i in range(10): pressure=A.overload_score(pressure,0.20)
	if pressure>=A.OVERLOAD_LIMIT or pressure<1.9: return "AAA13 premature overload rollback"
	for i in range(10): pressure=A.overload_score(pressure,0.20)
	if pressure<A.OVERLOAD_LIMIT: return "AAA13 sustained overload did not trigger"
	if A.overload_score(pressure,0.016)>=pressure: return "AAA13 overload recovery"
	return ""
