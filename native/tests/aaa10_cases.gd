extends RefCounted
const A=preload("res://aaa10_interior.gd")
static func run() -> String:
	var a:=Vector3(0,0.8,0)
	var b:=Vector3(1,0.8,0)
	var c:=Vector3(0,0.8,1)
	if absf(A.top_at(Vector2(0.25,0.25),a,b,c)-0.8)>0.00001 or is_finite(A.top_at(Vector2(2,2),a,b,c)): return "AAA10 surface projection"
	if not A.supported([0.8,0.8,0.8,0.8,0.8]) or A.supported([0.8,0.8,1.1,0.8,0.8]) or A.supported([0.8,0.8,-INF,0.8,0.8]): return "AAA10 tabletop support contract"
	for kind in ["cup","bowl","jug"]:
		var mesh: ArrayMesh=A.lathe(kind)
		if mesh==null or mesh.get_surface_count()!=1 or mesh.get_aabb().size.y<0.05 or mesh.get_aabb().size.y>0.20 or A.lathe(kind)!=mesh: return "AAA10 ceramic geometry"
	if A.style("forge")["wall"] or not A.style("player-home")["wall"] or A.style("library")==A.style("inn"): return "AAA10 distinct room profiles"
	if A.window_energy(0.0,0.0)>0.04 or A.window_energy(1.0,0.0)<=A.window_energy(1.0,1.0) or A.window_energy(1.0,0.0)<1.0: return "AAA10 daylight fixture response"
	var candidates: Array=A._candidates({"items":[{"kind":"table","x":0.0,"z":0.0,"w":0.55,"d":0.42}]})
	for row in candidates:
		for point in row["points"]:
			if not Rect2(-0.275,-0.21,0.55,0.42).has_point(point): return "AAA10 decoration outside furniture footprint"
	return ""
