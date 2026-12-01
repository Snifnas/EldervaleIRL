extends RefCounted
const A=preload("res://aaa12_camera.gd")
static func run() -> String:
	if A.look_name("invalid")!="natural" or A.grade("neutral",0.0,1.0,true,1.1)!=Vector3.ONE: return "AAA12 grade validation"
	for look in A.LOOKS:
		for day in [0.0,0.5,1.0]:
			var g: Vector3=A.grade(look,day,0.9,false,1.04)
			if not g.is_finite() or minf(g.x,minf(g.y,g.z))<0.8 or maxf(g.x,maxf(g.y,g.z))>1.15: return "AAA12 grade bounds"
	if A.lead(Vector2(20,0),false,false,true).length()>0.651 or A.lead(Vector2.ONE,true,false,true)!=Vector3.ZERO or A.lead(Vector2.ONE,false,true,true)!=Vector3.ZERO: return "AAA12 lead bounds"
	if A.approach(Vector3.INF,Vector3.ONE,0.5,false)!=Vector3.ONE or A.approach(Vector3.ZERO,Vector3.ONE,0.5,false)!=Vector3.ONE*0.5: return "AAA12 camera interpolation"
	if A.terrain_clearance(0.0,2.0)!=3.2 or A.photo_offset(PI*0.5,Vector2(1,0)).distance_to(Vector3(0,0,-1))>0.001: return "AAA12 framing geometry"
	for shot in A.SHOTS.values():
		if float(shot["fov"])<32.0 or float(shot["fov"])>82.0 or float(shot["zoom"])<3.1 or float(shot["zoom"])>18.0: return "AAA12 shot bounds"
	return ""
