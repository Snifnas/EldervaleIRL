extends RefCounted
const P=preload("res://perspective.gd")
static func run() -> String:
	var safe: Dictionary=P.validated({"first":true,"fov":300.0,"sensitivity":-1.0,"bob":"invalid"})
	if safe["fov"]!=110.0 or safe["sensitivity"]!=0.001 or safe["bob"]!=0.25 or not safe["first"]: return "PC preferences validation"
	if P.validated({"fov":INF})["fov"]!=90.0: return "PC nonfinite value"
	if P.forward(0.0)!=Vector3.FORWARD: return "PC forward convention"
	if Vector3.BACK.rotated(Vector3.UP,P.body_heading(0.0)).distance_to(Vector3.FORWARD)>0.001: return "PC body heading"
	if not P.facing(0.0,Vector2.ZERO,Vector2(0,-2)) or P.facing(0.0,Vector2.ZERO,Vector2(0,2)): return "PC interaction cone"
	if P.look_pitch(0.0,10000.0,0.003)!=-P.PITCH_LIMIT: return "PC pitch limits"
	if P.eye_offset(0.0,false,0.0).distance_to(Vector3.UP*P.EYE_HEIGHT)>0.001: return "PC wall clearance"
	if not P.head_part("EV_FACE_superhero") or not P.head_part("ev_hood_ranger") or P.head_part("ev_arms_ranger"): return "PC local body mask"
	return ""
