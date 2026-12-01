extends RefCounted

static func run() -> String:
	var engine=preload("res://planar_window_capture.gd")
	var point:=Vector3(2,1,-1)
	var n:=Vector3.BACK
	var eye:=Vector3(3,2,2)
	var p: Dictionary=engine.plan(point,n,eye)
	if p.is_empty(): return "R1.3 valid reflection plane rejected"
	var t: Transform3D=p["transform"]
	if not t.origin.is_equal_approx(Vector3(3,2,-4)): return "R1.3 reflected eye is incorrect"
	if not (-t.basis.z).is_equal_approx(n) or not is_equal_approx(t.basis.determinant(),1.0): return "R1.3 camera basis invalid"
	if not is_equal_approx(float(p["near"]),3.025): return "R1.3 clipping plane incorrect"
	var v: Vector3=point-t.origin
	var ratio: float=float(p["near"])/3.0
	var offset:=Vector2(v.dot(t.basis.x),v.dot(t.basis.y))*ratio
	if not offset.is_equal_approx(p["offset"]): return "R1.3 off-axis projection incorrect"
	# Reflect a second cardinal orientation and a diagonal facade.
	for normal in [Vector3.RIGHT,Vector3.FORWARD,Vector3(-1,0,1).normalized()]:
		var viewer: Vector3=point+normal*4.0+Vector3.UP
		var plan: Dictionary=engine.plan(point,normal,viewer)
		if plan.is_empty(): return "R1.3 cardinal or diagonal plane rejected"
		var reflected: Transform3D=plan["transform"]
		if not is_equal_approx((reflected.origin-point).dot(normal),-4.0): return "R1.3 signed reflection distance incorrect"
		if not is_equal_approx(reflected.basis.determinant(),1.0): return "R1.3 reflected basis not right handed"
	if not engine.plan(point,n,point-n).is_empty(): return "R1.3 back-facing surface accepted"
	if not engine.plan(point,n,point+n*0.1).is_empty(): return "R1.3 near-degenerate plane accepted"
	if not engine.plan(point,Vector3.UP,eye).is_empty(): return "R1.3 horizontal plane accepted"
	return ""
