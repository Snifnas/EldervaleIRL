extends RefCounted
const A=preload("res://aaa11_motion.gd")
const W=preload("res://aaa11_well.gd")
static func run() -> String:
	if A.mode(0.0,"run")!="idle" or A.mode(3.7,"run")!="run" or A.mode(3.7,"walk")!="walk": return "AAA11 locomotion hysteresis"
	if A.rate(0.3,"walk")>=0.3 or A.rate(5.6,"run")!=1.0: return "AAA11 cadence"
	if A.approach(0.2,1.0,0.016)<=0.2 or A.approach(0.2,1.0,0.016)>=1.0: return "AAA11 rate interpolation"
	var point:=Vector3(0,0.1,0)
	var goal: Vector3=A.planted_goal(point,Vector3(2,8,2),1.0)
	if goal.distance_to(point)>0.0851 or goal.y!=point.y: return "AAA11 horizontal foot correction bound"
	if A.stance_weight(0.2,3.0)!=0.0 or A.stance_weight(0,0)!=0.0: return "AAA11 foot release"
	var center: Vector2=W.site(2.0)
	var a:=Vector3(center.x,0.18,center.y)
	var b:=a+Vector3(0.56,0,0)
	var c:=a+Vector3(0,0,0.56)
	if not W.is_water(14,a,b,c,2.0) or W.is_water(14,a,b,c+Vector3.UP,2.0) or W.is_water(11,a,b,c,2.0): return "AAA11 well classification"
	if W.is_water(14,a,a+Vector3(1.12,0,0),c,2.0): return "AAA14 preserved well radius"
	var liner: ArrayMesh=W.lining(2.0)
	if liner==null or liner.surface_get_array_len(0)!=48*6 or absf(liner.get_aabb().size.y-0.445)>0.001 or absf(liner.get_aabb().size.x-1.206)>0.002: return "AAA11 well lining geometry"
	return ""
