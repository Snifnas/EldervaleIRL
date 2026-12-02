extends RefCounted
# HF2: shared closed, faceted chamfer meshes. Flat face normals are intentional:
# the narrow bevel catches light without rounding stone into plastic.
static func _point(axis: int, side: float, other_a: float, other_b: float) -> Vector3:
	var p:=Vector3.ZERO
	p[axis]=side
	p[(axis+1)%3]=other_a
	p[(axis+2)%3]=other_b
	return p

static func _polygon(st: SurfaceTool, points: Array[Vector3], normal: Vector3) -> void:
	var n: Vector3=normal.normalized()
	var u: Vector3=n.cross(Vector3.UP).normalized()
	if u.length_squared()<0.5: u=n.cross(Vector3.RIGHT).normalized()
	var v: Vector3=n.cross(u)
	# Godot fronts are clockwise. Emit normals explicitly, independent of winding.
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(n)>0.0:
		points.reverse()
	for i in range(1,points.size()-1):
		for index in [0,i,i+1]:
			var p: Vector3=points[index]
			st.set_normal(n)
			st.set_uv(Vector2(p.dot(u)+0.5,p.dot(v)+0.5))
			st.add_vertex(p)

static func chamfer(amount: float) -> ArrayMesh:
	var q: float=0.5-clampf(amount,0.015,0.20)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		for s in [-1.0,1.0]:
			var side: float=float(s)
			var n:=Vector3.ZERO
			n[axis]=side
			var face: Array[Vector3]=[_point(axis,side*0.5,-q,-q),_point(axis,side*0.5,q,-q),_point(axis,side*0.5,q,q),_point(axis,side*0.5,-q,q)]
			_polygon(st,face,n)
	# Twelve bevel strips.
	for axis in range(3):
		var b: int=(axis+1)%3
		var c: int=(axis+2)%3
		for sb in [-1.0,1.0]:
			for sc in [-1.0,1.0]:
				var p:=Vector3.ZERO
				p[axis]=-q
				p[b]=float(sb)*0.5
				p[c]=float(sc)*q
				var r: Vector3=p
				r[b]=float(sb)*q
				r[c]=float(sc)*0.5
				var delta:=Vector3.ZERO
				delta[axis]=2.0*q
				var edge: Array[Vector3]=[p,p+delta,r+delta,r]
				var n:=Vector3.ZERO
				n[b]=float(sb)
				n[c]=float(sc)
				_polygon(st,edge,n)
	# Eight triangular corner caps close the mesh.
	for sx in [-1.0,1.0]:
		for sy in [-1.0,1.0]:
			for sz in [-1.0,1.0]:
				var n:=Vector3(float(sx),float(sy),float(sz))
				var corner: Array[Vector3]=[n*Vector3(0.5,q,q),n*Vector3(q,0.5,q),n*Vector3(q,q,0.5)]
				_polygon(st,corner,n)
	return st.commit()

static func style(id: String) -> int:
	if id=="player-home": return 0
	return 1+posmod(id.hash(),2)
