extends RefCounted
const FIT=preload("res://accessory_fit.gd")

static func disc(root: Node3D,at: Vector3,radius: float,depth: float,mat: Material) -> MeshInstance3D:
	var shape:=CylinderMesh.new()
	shape.top_radius=radius
	shape.bottom_radius=radius
	shape.height=depth
	shape.radial_segments=24
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.material_override=mat
	root.add_child(node)
	node.position=at
	node.rotation.x=PI*0.5
	return node

static func watch(vertices: PackedVector3Array,plated: bool=false) -> Node3D:
	var root:=Node3D.new()
	root.name="VossPocketWatch"
	var brass: StandardMaterial3D=FIT.metal(Color("#ba985d"))
	var face:=StandardMaterial3D.new()
	face.albedo_color=Color("#e4d8b8")
	face.roughness=0.42
	var ink:=StandardMaterial3D.new()
	ink.albedo_color=Color("#332921")
	ink.roughness=0.6
	var paths: Array=[]
	var chain:=PackedVector3Array()
	for i in range(25):
		var t: float=float(i)/24.0
		var x: float=lerpf(-0.035,0.083,t)
		var y: float=lerpf(1.245,1.105,t)-0.025*sin(t*PI)
		chain.append(Vector3(x,y,FIT.chest_depth(vertices,x,y,0.11,plated)+0.005))
	paths.append(chain)
	var case_at: Vector3=chain[chain.size()-1]+Vector3(0,-0.019,0.007)
	var bail:=PackedVector3Array()
	for i in range(17):
		var a: float=TAU*float(i)/16.0
		bail.append(case_at+Vector3(cos(a)*0.004,0.019+sin(a)*0.005,0))
	paths.append(bail)
	var wire:=MeshInstance3D.new()
	wire.mesh=FIT.tube(paths,0.0016,7)
	wire.material_override=brass
	root.add_child(wire)
	disc(root,case_at,0.018,0.007,brass)
	disc(root,case_at+Vector3(0,0,0.0042),0.0145,0.0016,face)
	var marks: Array=[]
	for i in range(12):
		var a: float=TAU*float(i)/12.0
		var v:=Vector3(sin(a),cos(a),0)
		marks.append(PackedVector3Array([case_at+v*0.0105+Vector3(0,0,0.0053),case_at+v*0.0127+Vector3(0,0,0.0053)]))
	marks.append(PackedVector3Array([case_at+Vector3(-0.006,0.004,0.0055),case_at+Vector3(0,0,0.0055),case_at+Vector3(0.003,0.009,0.0055)]))
	var dial:=MeshInstance3D.new()
	dial.mesh=FIT.tube(marks,0.00055,5)
	dial.material_override=ink
	root.add_child(dial)
	return root
