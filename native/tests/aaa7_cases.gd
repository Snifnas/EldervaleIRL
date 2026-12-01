extends RefCounted
const WATER=preload("res://aaa7_water.gd")
static func run() -> String:
	var sites: Array=[{"x":5.0,"y":1.0,"z":2.0,"r":1.4}]
	var a:=Vector3(5,1.3,2)
	var b:=Vector3(5.5,1.3,2)
	var c:=Vector3(5,1.3,2.5)
	if not WATER.original_fountain_triangle(21,a,b,c,sites): return "AAA7 fountain disk identification"
	if WATER.original_fountain_triangle(19,a,b,c,sites) or WATER.original_fountain_triangle(21,a,b,c+Vector3(0,0.1,0),sites): return "AAA7 deleted stone or nearby ornament"
	if WATER.original_fountain_triangle(21,a,b,Vector3(5,1.966,2),sites): return "AAA7 cross-basin triangle removed"
	var jet: ArrayMesh=WATER.jets()
	if jet==null or jet.get_surface_count()!=1 or jet.surface_get_array_len(0)!=6*28*8*6: return "AAA7 continuous jet geometry"
	if absf(WATER.jet_point(1.0,0.0).y-0.955)>0.001: return "AAA7 jet landing"
	if jet.get_aabb().size.y<0.30 or jet.get_aabb().size.x>0.9: return "AAA7 jet bounds"
	return ""
