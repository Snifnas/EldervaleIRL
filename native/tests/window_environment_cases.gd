extends RefCounted

static func run() -> String:
	var cache=preload("res://window_environment_cache.gd")
	if cache.capacity("classic")!=2 or cache.capacity("cinematic")!=4: return "R1.5 cache capacity invalid"
	if cache.resolution("cinematic")!=1024 or cache.resolution("balanced")!=384: return "R1.5 resolution invalid"
	var sample: Dictionary={"point":Vector3(1,2,3),"normal":Vector3.BACK}
	var p: Dictionary=cache.plan(sample)
	if p.is_empty() or not Vector3(p["origin"]).is_equal_approx(Vector3(1,2,3.36)): return "R1.5 capture position invalid"
	var t: Transform3D=p["transform"]
	if not (-t.basis.z).is_equal_approx(Vector3.BACK) or not is_equal_approx(t.basis.determinant(),1.0): return "R1.5 basis invalid"
	if not cache.matches(sample,{"point":Vector3(2,2,3),"normal":Vector3.BACK}): return "R1.5 coplanar cache match failed"
	if cache.matches(sample,{"point":Vector3(2,2,3.08),"normal":Vector3.BACK}): return "R1.5 different plane reused"
	if cache.matches(sample,{"point":Vector3(1,2,3),"normal":Vector3.FORWARD}): return "R1.5 opposite facade reused"
	if cache.matches(sample,{"point":Vector3(4,2,3),"normal":Vector3.BACK}): return "R1.5 unrelated distant pane reused"
	return ""
