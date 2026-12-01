extends RefCounted
# Exact old fountain disk/jet match: tagged source triangles only.
static func original_fountain_triangle(id: int,a: Vector3,b: Vector3,c: Vector3,sites: Array) -> bool:
	if id not in [21,22]: return false
	for row in sites:
		var origin:=Vector3(float(row["x"]),float(row["y"]),float(row["z"]))
		var radius: float=float(row["r"])
		var lower: bool=true
		var upper: bool=true
		var valid: bool=true
		for point in [a,b,c]:
			var q: Vector3=point-origin
			var r: float=Vector2(q.x,q.z).length()
			if id==21:
				lower=lower and absf(q.y-0.30)<0.012 and r<radius*0.95+0.01
				upper=upper and absf(q.y-0.966)<0.012 and r<0.48
			else:
				if q.y<0.93 or q.y>1.41 or r>0.45: valid=false
		if (id==21 and (lower or upper)) or (id==22 and valid): return true
	return false

static func jet_point(t: float,angle: float) -> Vector3:
	var r: float=0.065+0.34*t
	return Vector3(cos(angle)*r,1.32+0.33*t-0.695*t*t,sin(angle)*r)

static func jets() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(6):
		var angle: float=float(k)*TAU/6.0
		for j in range(28):
			var t0: float=float(j)/28.0
			var t1: float=float(j+1)/28.0
			for i in range(8):
				for pair in [Vector2(t0,float(i)),Vector2(t1,float(i)),Vector2(t0,float(i+1)),Vector2(t0,float(i+1)),Vector2(t1,float(i)),Vector2(t1,float(i+1))]:
					var t: float=pair.x
					var a: float=pair.y*TAU/8.0
					var tangent:=Vector3(cos(angle)*0.34,0.33-1.39*t,sin(angle)*0.34).normalized()
					var right:=Vector3(-sin(angle),0,cos(angle))
					var up: Vector3=tangent.cross(right).normalized()
					var radial: Vector3=right*cos(a)+up*sin(a)
					var radius: float=lerpf(0.0085,0.005,t)
					st.set_normal(radial)
					st.set_uv(Vector2(t,float(k)/6.0+pair.y/48.0))
					st.add_vertex(jet_point(t,angle)+radial*radius)
	return st.commit()
