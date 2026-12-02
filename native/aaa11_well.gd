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
		if radius>0.58+0.009: return false
		if radius<0.012: near_center=true
	if not near_center: return false
	var low: float=minf(a.y,minf(b.y,c.y))
	var high: float=maxf(a.y,maxf(b.y,c.y))
	return high-low<0.009

# A continuous inside wall conceals gaps between the original decorative
# masonry blocks. The actual existing water height anchors the lining.
static func lining(scale_value: float) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if scale_value<=0.0: return null
	# preserveObject(well) translates the site, but does NOT scale its masonry.
	# Taper the liner to overlap the original 0.56 m disk and tuck behind the rim.
	for i in range(48):
		for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			var a: float=(float(i)+uv.x)*TAU/48.0
			var radial:=Vector3(cos(a),0,sin(a))
			st.set_normal(-radial)
			st.set_uv(Vector2((float(i)+uv.x)/48.0,uv.y))
			var radius: float=lerpf(0.552,0.603,uv.y)
			st.add_vertex(radial*radius+Vector3.UP*(-0.025+uv.y*0.445))
	return st.commit()
