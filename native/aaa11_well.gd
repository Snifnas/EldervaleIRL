extends RefCounted
# The original Alderwick well is authored at (-4.3, 2.9) before expansion.
# Match only its original tagged horizontal disk, never vertical glazing.
static func site(scale_value: float) -> Vector2:
	return Vector2(-4.3,2.9)*scale_value

static func is_water(tag: int,a: Vector3,b: Vector3,c: Vector3,scale_value: float) -> bool:
	if tag!=14 or scale_value<=0.0: return false
	var center: Vector2=site(scale_value)
	var near_center: bool=false
	for v in [a,b,c]:
		var radius: float=Vector2(v.x,v.z).distance_to(center)
		if radius>0.58*scale_value+0.009: return false
		if radius<0.012: near_center=true
	if not near_center: return false
	var low: float=minf(a.y,minf(b.y,c.y))
	var high: float=maxf(a.y,maxf(b.y,c.y))
	return high-low<0.009
