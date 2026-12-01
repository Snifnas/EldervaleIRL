extends RefCounted
# Exact water triangle coverage from the original browser export. The new
# channel below the surface is presentation only, never walkable terrain.
const LEVEL: float=-0.16
static func depth(offset: float,width: float,z: float) -> float:
	var u: float=clampf(absf(offset)/maxf(width,0.01),0.0,1.0)
	# A deeper, meandering channel with shallow shelves; the original
	# water footprint and collision stay untouched.
	var thalweg: float=1.30+0.24*sin(z*0.17)+0.16*cos(z*0.43)
	var drift: float=0.18*sin(z*0.095)+0.07*cos(z*0.21)
	var center: float=clampf(absf(offset/maxf(width,0.01)-drift),0.0,1.0)
	var shelf: float=0.20*(1.0-smoothstep(0.60,1.0,u))
	var channel: float=(1.0-smoothstep(0.08,0.96,center))*(1.0-smoothstep(0.72,1.0,u))
	return 0.035+shelf+channel*thalweg
static func bed(positions: PackedVector3Array,uvs: PackedVector2Array,width: float) -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var semantic:=PackedVector2Array()
	for i in range(positions.size()):
		var p: Vector3=positions[i]
		var offset: float=uvs[i].x/0.35
		p.y=positions[i].y-depth(offset,width,p.z)
		vertices.append(p)
		var grain: float=0.5+0.5*sin(p.x*7.1+p.z*8.9)*cos(p.x*3.1-p.z*4.4)
		colors.append(Color("#777d64").lerp(Color("#b3a68a"),grain))
		semantic.append(Vector2(19,-1))
		normals.append(Vector3.UP)
	for i in range(0,vertices.size(),3):
		var n: Vector3=(vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i]).normalized()
		if n.length_squared()<0.1: n=Vector3.UP
		for j in range(i,i+3): normals[j]=n
	var arr: Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vertices
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_TEX_UV2]=semantic
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

# Deterministic stones occupy only the exported water footprint; no collision.
static func pebble_transforms(positions: PackedVector3Array,uvs: PackedVector2Array,width: float) -> Array[Transform3D]:
	var result: Array[Transform3D]=[]
	for i in range(0,positions.size(),3):
		var p: Vector3=(positions[i]+positions[i+1]+positions[i+2])/3.0
		var off: float=(uvs[i].x+uvs[i+1].x+uvs[i+2].x)/1.05
		var h: int=posmod(roundi(p.x*1024.0)*73856093 ^ roundi(p.z*1024.0)*19349663,2147483647)
		# Denser towards the bank, with occasional stones in the deep channel.
		var edge: float=clampf(absf(off)/width,0.0,1.0)
		if h%100>=5+roundi(edge*10.0): continue
		var bed_depth: float=0.0
		for j in range(i,i+3):
			bed_depth+=depth(uvs[j].x/0.35,width,positions[j].z)/3.0
		# Interpolated triangle depth keeps stones resting on the actual mesh.
		# Tiny stones near the rim must remain beneath the water surface.
		var size: float=minf(0.045+float(h%23)*0.006,bed_depth*0.86)
		if size<0.022: continue
		var surface_y: float=p.y
		p.y=minf(surface_y-bed_depth+size*0.28,surface_y-size*0.46-0.008)
		var rot:=Basis(Vector3.UP,float(h%628)*0.01)
		var scale:=Vector3(size*(1.0+float(h%9)*0.07),size*0.46,size*(0.78+float(h%7)*0.08))
		result.append(Transform3D(rot.scaled(scale),p))
		if result.size()>=256: break
	return result

static func pebble_mesh() -> ArrayMesh:
	# Hand-built low-poly rounded uneven river stone, not a cube.
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array=[]
	for j in range(5):
		var angle: float=PI*float(j)/4.0
		var ring: Array[Vector3]=[]
		for i in range(10):
			var phi: float=TAU*float(i)/10.0
			var radius: float=sin(angle)*(1.0+0.09*sin(phi*3.0+j*1.7))
			ring.append(Vector3(cos(phi)*radius,cos(angle),sin(phi)*radius))
		rings.append(ring)
	for j in range(4):
		for i in range(10):
			var next: int=(i+1)%10
			var a: Vector3=rings[j][i]
			var b: Vector3=rings[j][next]
			var c: Vector3=rings[j+1][i]
			var d: Vector3=rings[j+1][next]
			var faces: Array=[]
			if j>0: faces.append([a,c,b])
			if j<3: faces.append([b,c,d])
			for face in faces:
				for point in face:
					tool.set_normal(point.normalized())
					tool.set_color(Color.WHITE)
					tool.add_vertex(point)
	return tool.commit()
