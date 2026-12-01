extends RefCounted
# Original procedural brick-built Japanese maple, sized as a tabletop display.
# A handful of instanced meshes share materials, not hundreds of scene nodes.
const BROWNS=[Color("#553323"),Color("#67412e"),Color("#76503a"),Color("#8c6145")]
const LEAVES=[Color("#a32623"),Color("#c64221"),Color("#e46925"),Color("#b73924"),Color("#e8a044"),Color("#863226")]
const PEBBLES=[Color("#b7a89c"),Color("#d2bca4"),Color("#776454"),Color("#e1cbb1")]
const POT=Color("#292c2e")
const RIM=Color("#3a3d3f")
const SOIL=Color("#403128")

static func _add(batch: Array,at: Vector3,size: Vector3,basis: Basis,color: Color) -> void:
	batch.append({"transform":Transform3D(basis.scaled_local(size),at),"color":color})

static func _box_mesh() -> Mesh:
	# Tiny bevels are baked into the edge silhouette, not painted on.
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float=0.5
	var bevel: float=0.055
	for axis in range(3):
		for sign_value in [-1.0,1.0]:
			var normal:=Vector3.ZERO
			normal[axis]=sign_value
			var u: Vector3=Vector3.UP if axis!=1 else Vector3.RIGHT
			var v: Vector3=normal.cross(u).normalized()
			u=v.cross(normal).normalized()
			var center: Vector3=normal*half
			var corners: Array[Vector3]=[]
			for xy in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
				corners.append(center+(u*xy.x+v*xy.y)*(half-bevel))
			for idx in [0,1,2,0,2,3]:
				mesh.set_normal(normal)
				mesh.add_vertex(corners[idx])
	# 12 chamfered edges and 8 corner triangles.
	for axis in range(3):
		var b: int=(axis+1)%3
		var c: int=(axis+2)%3
		for sb in [-1.0,1.0]:
			for sc in [-1.0,1.0]:
				var points: Array[Vector3]=[]
				for sa in [-1.0,1.0]:
					var p:=Vector3.ZERO
					p[axis]=sa*(half-bevel)
					p[b]=sb*half
					p[c]=sc*(half-bevel)
					points.append(p)
					p[b]=sb*(half-bevel)
					p[c]=sc*half
					points.append(p)
				var n:=Vector3.ZERO
				n[b]=sb
				n[c]=sc
				_triangle(mesh,points[0],points[1],points[2],n.normalized())
				_triangle(mesh,points[1],points[3],points[2],n.normalized())
	for sx in [-1.0,1.0]:
		for sy in [-1.0,1.0]:
			for sz in [-1.0,1.0]:
				var n:=Vector3(sx,sy,sz).normalized()
				var p:=Vector3(sx,sy,sz)*(half-bevel)
				_triangle(mesh,p+Vector3(sx*bevel,0,0),p+Vector3(0,sy*bevel,0),p+Vector3(0,0,sz*bevel),n)
	return mesh.commit()

static func _triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3) -> void:
	# Godot's front face is clockwise.
	var clockwise: bool=(c-a).cross(b-a).dot(n)>0.0
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b if clockwise else c)
	st.set_normal(n)
	st.add_vertex(c if clockwise else b)

static func _cylinder() -> CylinderMesh:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=0.5
	mesh.bottom_radius=0.5
	mesh.height=1.0
	mesh.radial_segments=12
	mesh.rings=1
	return mesh

static func _leaf() -> Mesh:
	# A moulded five-lobed maple element with a raised spine and thickness.
	# Normalized coordinates: tip points along -Z; underside remains visible.
	var outline: Array[Vector2]=[Vector2(0,-0.56),Vector2(0.13,-0.16),Vector2(0.46,-0.33),Vector2(0.34,0.02),Vector2(0.51,0.18),Vector2(0.18,0.28),Vector2(0.06,0.45),Vector2(-0.06,0.45),Vector2(-0.18,0.28),Vector2(-0.51,0.18),Vector2(-0.34,0.02),Vector2(-0.46,-0.33),Vector2(-0.13,-0.16)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(outline.size()):
		var a: Vector2=outline[i]
		var b: Vector2=outline[(i+1)%outline.size()]
		var x:=Vector3(a.x,0.04,a.y)
		var y:=Vector3(b.x,0.04,b.y)
		var x_low:=Vector3(a.x,-0.06,a.y)
		var y_low:=Vector3(b.x,-0.06,b.y)
		var peak:=Vector3(0,0.15,0.06)
		_triangle(st,peak,x,y,(y-peak).cross(x-peak).normalized() if (y-peak).cross(x-peak).y>0.0 else (x-peak).cross(y-peak).normalized())
		_triangle(st,Vector3(0,-0.06,0.06),x_low,y_low,Vector3.DOWN)
		var edge: Vector3=(y-x).cross(Vector3.UP).normalized()
		if edge.dot((x+y)*0.5)<0.0: edge=-edge
		_triangle(st,x,x_low,y,edge)
		_triangle(st,y,x_low,y_low,edge)
	return st.commit()

static func _batch(root: Node3D,name: String,mesh: Mesh,rows: Array,roughness: float) -> void:
	if rows.is_empty(): return
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=roughness
	mat.metallic=0.0
	mat.metallic_specular=0.5
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=rows.size()
	for i in range(rows.size()):
		mm.set_instance_transform(i,rows[i]["transform"])
		mm.set_instance_color(i,rows[i]["color"])
	var node:=MultiMeshInstance3D.new()
	node.name=name
	node.multimesh=mm
	node.material_override=mat
	root.add_child(node)

static func _rod(batch: Array,a: Vector3,b: Vector3,radius: float,color: Color) -> void:
	var delta: Vector3=b-a
	if delta.length()<0.0001: return
	var y: Vector3=delta.normalized()
	var ref: Vector3=Vector3.FORWARD if absf(y.dot(Vector3.FORWARD))<0.92 else Vector3.RIGHT
	var x: Vector3=y.cross(ref).normalized()
	var z: Vector3=x.cross(y).normalized()
	_add(batch,(a+b)*0.5,Vector3(radius*2.0,delta.length(),radius*2.0),Basis(x,y,z),color)

static func _branch(rods: Array,studs: Array,points: Array[Vector3],radius: float,seed: int) -> void:
	for i in range(points.size()-1):
		var a: Vector3=points[i]
		var b: Vector3=points[i+1]
		var r: float=radius*lerpf(1.0,0.55,float(i)/float(points.size()-1))
		_rod(rods,a,b,r,BROWNS[(i+seed)%BROWNS.size()])
		# Visible round connector collars interrupt the otherwise smooth branch.
		var dir: Vector3=(b-a).normalized()
		_rod(studs,a-dir*0.003,a+dir*0.004,r*1.12,BROWNS[(i+seed+1)%BROWNS.size()])

static func build() -> Node3D:
	var root:=Node3D.new()
	root.name="BrickBotanical"
	var blocks: Array=[]
	var studs: Array=[]
	var branches: Array=[]
	var leaves: Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=210364
	# Slatted display stand, stepped dark pot, staggered brick courses.
	for i in range(8):
		var x: float=(float(i)-3.5)*0.047
		_add(blocks,Vector3(x,0.012,0),Vector3(0.045,0.024,0.237),Basis.IDENTITY,BROWNS[i%4])
	for z in [-0.080,0.080]:
		_add(blocks,Vector3(0,0.005,z),Vector3(0.34,0.010,0.029),Basis.IDENTITY,BROWNS[0])
	_add(blocks,Vector3(0,0.037,0),Vector3(0.29,0.025,0.17),Basis.IDENTITY,POT)
	for course in range(3):
		var y: float=0.059+float(course)*0.021
		var width: float=0.30+float(course)*0.013
		var depth: float=0.184+float(course)*0.009
		for side in [-1.0,1.0]:
			for i in range(6):
				var x: float=-width*0.5+width*(float(i)+0.5)/6.0
				_add(blocks,Vector3(x,y,side*depth*0.5),Vector3(width/6.0-0.0015,0.020,0.021),Basis.IDENTITY,POT.lerp(RIM,float((i+course)%3)*0.12))
			for i in range(4):
				var z: float=-depth*0.5+depth*(float(i)+0.5)/4.0
				_add(blocks,Vector3(side*width*0.5,y,z),Vector3(0.021,0.020,depth/4.0-0.0015),Basis.IDENTITY,POT)
	for side in [-1.0,1.0]:
		_add(blocks,Vector3(0,0.117,side*0.105),Vector3(0.35,0.016,0.028),Basis.IDENTITY,RIM)
		_add(blocks,Vector3(side*0.166,0.117,0),Vector3(0.023,0.016,0.19),Basis.IDENTITY,RIM)
	_add(blocks,Vector3(0,0.102,0),Vector3(0.305,0.015,0.18),Basis.IDENTITY,SOIL)
	# Loose round one-stud plates in the planter, not a continuous gravel texture.
	for i in range(115):
		var x: float=rng.randf_range(-0.142,0.142)
		var z: float=rng.randf_range(-0.082,0.082)
		if Vector2(x,z).length()<0.036: continue
		var r: float=rng.randf_range(0.008,0.013)
		_add(studs,Vector3(x,0.114+rng.randf_range(0.0,0.006),z),Vector3(r,0.006,r),Basis.IDENTITY,PEBBLES[i%4])
	# Trunk uses stacked rounded brick cylinders and angular connection collars.
	var trunk: Array[Vector3]=[Vector3(0,0.113,0),Vector3(-0.022,0.155,0.005),Vector3(-0.038,0.208,-0.008),Vector3(-0.018,0.257,-0.014),Vector3(0.025,0.300,-0.009),Vector3(0.044,0.351,0.005),Vector3(0.025,0.399,0.014)]
	_branch(branches,studs,trunk,0.026,0)
	var tips: Array[Vector3]=[Vector3(-0.168,0.292,0.025),Vector3(-0.122,0.363,-0.067),Vector3(0.156,0.320,-0.061),Vector3(0.141,0.385,0.063),Vector3(0.012,0.444,-0.022),Vector3(-0.076,0.411,0.068),Vector3(0.092,0.425,-0.055)]
	for i in range(tips.size()):
		var start: Vector3=trunk[mini(2+floori(float(i)*0.5),trunk.size()-2)]
		var tip: Vector3=tips[i]
		var mid: Vector3=start.lerp(tip,0.52)+Vector3(0,-0.022,0.012)
		_branch(branches,studs,[start,mid,tip],0.014,i)
		for j in range(3):
			var angle: float=float(j)*TAU/3.0+float(i)*0.71
			var cluster: Vector3=tip+Vector3(cos(angle)*0.039,rng.randf_range(-0.010,0.029),sin(angle)*0.035)
			_branch(branches,studs,[tip,tip.lerp(cluster,0.6)+Vector3.UP*0.009,cluster],0.0065,i+j)
			# Each crown fan has individual moulded maple leaves and round studs.
			for k in range(9):
				var yaw: float=float(k)*TAU/9.0+angle
				var radius: float=rng.randf_range(0.008,0.037)
				var at: Vector3=cluster+Vector3(sin(yaw)*radius,rng.randf_range(0.004,0.030),-cos(yaw)*radius)
				var scale: float=rng.randf_range(0.041,0.064)
				var basis:=Basis.from_euler(Vector3(rng.randf_range(-0.36,0.45),yaw,rng.randf_range(-0.28,0.28)))
				_add(leaves,at,Vector3(scale,scale*0.52,scale),basis,LEAVES[rng.randi_range(0,LEAVES.size()-1)])
				_add(studs,at+Vector3.UP*0.005,Vector3(0.0065,0.004,0.0065),basis,LEAVES[(i+j)%LEAVES.size()])
	# Exposed root sections and tiny connector studs at the trunk foot.
	for i in range(5):
		var a: float=float(i)*TAU/5.0
		_rod(branches,Vector3(0,0.136,0),Vector3(cos(a)*0.055,0.120,sin(a)*0.041),0.009,BROWNS[i%4])
	_batch(root,"BevelledBrickPotAndStand",_box_mesh(),blocks,0.29)
	_batch(root,"StudsAndConnectorPlates",_cylinder(),studs,0.32)
	_batch(root,"SegmentedBranches",_cylinder(),branches,0.30)
	_batch(root,"MouldedMapleLeaves",_leaf(),leaves,0.33)
	return root
