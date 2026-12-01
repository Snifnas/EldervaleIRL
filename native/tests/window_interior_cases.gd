extends RefCounted
const PORTAL=preload("res://window_interior_capture.gd")
static func run() -> String:
	var room: Dictionary={"id":"test","x":0.0,"z":0.0,"w":4.0,"d":6.0,"plans":[{"w":8.0,"d":10.0}]}
	var point:=Vector3(0.5,1.4,3.0)
	var eye:=Vector3(1.2,2.0,7.0)
	if PORTAL.match_room(point,Vector3.BACK,[room]).get("id")!="test": return "matching facade"
	if not PORTAL.match_room(point,Vector3.FORWARD,[room]).is_empty(): return "opposite facade"
	var pose: Dictionary=PORTAL.placement(point,Vector3.BACK,eye,room,room["plans"][0],0.0,0)
	if pose.is_empty() or absf(Vector3(pose["local"]).z-5.0)>0.001: return "local wall"
	if float(pose["near"])<=4.0 or not Vector2(pose["offset"]).is_finite(): return "frustum"
	if not PORTAL.placement(point,Vector3.BACK,Vector3(0,1.4,2.0),room,room["plans"][0],0.0,0).is_empty(): return "behind wall"
	return ""
