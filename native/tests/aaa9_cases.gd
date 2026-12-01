extends RefCounted
const A=preload("res://aaa9_lighting.gd")
static func run() -> String:
	if A.ORDER.size()!=5 or A.budget("classic")["gi"] or not A.budget("ultra")["gi"]: return "AAA9 quality policy"
	if A.budget("cinematic")["lamp_shadows"]!=2 or A.budget("classic")["lamp_shadows"]!=0: return "AAA9 light budget"
	if A.sun_energy(1.0,0.1,45.0)<=A.sun_energy(1.0,0.9,45.0) or A.sun_energy(1.0,0.0,-5.0)!=0.0: return "AAA9 direct illumination"
	if A.sun_radius(0.9)<=A.sun_radius(0.1): return "AAA9 overcast penumbra"
	if A.ambient_energy("ultra",0.0,0.0,false,true)<0.20 or A.ambient_energy("ultra",1.0,0.0,false,true)>=A.ambient_energy("high",1.0,0.0,false,true): return "AAA9 ambient energy"
	if A.tree_shadow("classic",0,true,true,true) or not A.tree_shadow("high",0,false,true,false) or A.tree_shadow("high",2,true,false,false): return "AAA9 canopy shadow policy"
	return ""
