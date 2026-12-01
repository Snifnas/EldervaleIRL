extends RefCounted
const A=preload("res://aaa13_budget.gd")
static func run() -> String:
	for name in A.MODES:
		if A.permitted(name,"classic",true)!="off" or A.permitted(name,"high",false)!="off" or A.permitted(name,"high",true)!=name: return "AAA13 isolated effect policy"
	if A.mode("all")!="off" or A.mode(true)!="off": return "AAA13 legacy aggregate switch"
	if A.atlas(8192)!=4096 or A.scale(1.1)!=1.0: return "AAA13 GPU bounds"
	if A.stream_pause(0)!=0 or A.stream_pause(200)!=3: return "AAA13 streaming cooldown"
	return ""
