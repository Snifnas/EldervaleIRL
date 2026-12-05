extends RefCounted
# Small authored accessories in bone-local/rest coordinates, with no simulation.
const FIT=preload("res://accessory_fit.gd")
static var hat_meshes: Dictionary={}
static var buckle_mesh: ArrayMesh
static var fixed_meshes: Dictionary={}
static var fixed_materials: Dictionary={}

static func material(color: String,roughness: float) -> StandardMaterial3D:
	var key: String=color+":"+str(roughness)
	if not fixed_materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.roughness=roughness
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		fixed_materials[key]=m
	return fixed_materials[key]

static func metal(color: String) -> Material:
	if not fixed_materials.has(color): fixed_materials[color]=FIT.metal(Color(color))
	return fixed_materials[color]

static func mesh_node(root: Node3D,mesh: Mesh,mat: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat
	n.position=at
	root.add_child(n)
	return n

static func lathe(rings: Array,brim: bool=false) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size()-1):
		for i in range(48):
			for corner in [[row,i],[row+1,i],[row+1,i+1],[row,i],[row+1,i+1],[row,i+1]]:
				var r: Vector3=rings[corner[0]]
				var a: float=TAU*float(corner[1])/48.0
				var y: float=r.y
				if brim: y+=0.038*pow(absf(sin(a)),3.0)*clampf((r.x-0.10)/0.12,0,1)-0.011*cos(a)*clampf((r.z-0.12)/0.12,0,1)
				else: y-=0.018*pow(absf(cos(a)),3.0)*clampf((y-0.12)/0.07,0,1)
				st.set_uv(Vector2(float(corner[1])/48.0,float(corner[0])/float(rings.size()-1)))
				st.add_vertex(Vector3(sin(a)*r.x,y,cos(a)*r.z))
	st.generate_normals()
	return st.commit()

static func hat() -> Node3D:
	var root:=Node3D.new()
	root.name="FrontierWandererHat"
	if hat_meshes.is_empty():
		hat_meshes["brim"]=lathe([Vector3(0.10,0.008,0.115),Vector3(0.145,0.003,0.16),Vector3(0.217,0.002,0.243),Vector3(0.221,0.008,0.247),Vector3(0.217,0.015,0.243),Vector3(0.10,0.017,0.115)],true)
		hat_meshes["crown"]=lathe([Vector3(0.108,0.008,0.12),Vector3(0.118,0.025,0.137),Vector3(0.111,0.112,0.122),Vector3(0.094,0.153,0.109),Vector3(0.048,0.164,0.065),Vector3(0.002,0.165,0.002)])
		hat_meshes["band"]=lathe([Vector3(0.119,0.026,0.138),Vector3(0.119,0.048,0.138)])
	var felt: Material=material("#68533e",0.92)
	mesh_node(root,hat_meshes["brim"],felt)
	mesh_node(root,hat_meshes["crown"],felt)
	mesh_node(root,hat_meshes["band"],material("#493326",0.75))
	if not fixed_meshes.has("clasp"):
		var clasp:=BoxMesh.new()
		clasp.size=Vector3(0.026,0.021,0.008)
		fixed_meshes["clasp"]=clasp
	mesh_node(root,fixed_meshes["clasp"],metal("#9b8455"),Vector3(0.041,0.037,0.133))
	return root

static func buckle(vertices: PackedVector3Array,plated: bool) -> Node3D:
	var root:=Node3D.new()
	root.name="WayfarerBuckle"
	var y: float=0.98
	var depth: float=FIT.chest_depth(vertices,0.0,y,0.12,plated)+0.012
	var center:=Vector3(0,y,depth)
	var brass: Material=metal("#ad8950")
	var iron: Material=metal("#59493b")
	if not fixed_meshes.has("plate"):
		var plate:=CylinderMesh.new()
		plate.top_radius=0.042
		plate.bottom_radius=0.042
		plate.height=0.010
		plate.radial_segments=32
		fixed_meshes["plate"]=plate
		var inset:=CylinderMesh.new()
		inset.top_radius=0.033
		inset.bottom_radius=0.033
		inset.height=0.004
		inset.radial_segments=32
		fixed_meshes["inset"]=inset
	mesh_node(root,fixed_meshes["plate"],brass,center).rotation.x=PI*0.5
	mesh_node(root,fixed_meshes["inset"],iron,center+Vector3(0,0,0.006)).rotation.x=PI*0.5
	if buckle_mesh==null:
		var paths: Array=[]
		var ring:=PackedVector3Array()
		for i in range(33):
			var a: float=TAU*float(i)/32.0
			ring.append(Vector3(cos(a)*0.035,sin(a)*0.035,0))
		paths.append(ring)
		for i in range(4):
			var a: float=TAU*float(i)/4.0
			var d:=Vector3(cos(a),sin(a),0)
			var n:=Vector3(-sin(a),cos(a),0)*0.007
			paths.append(PackedVector3Array([n,d*(0.027 if i==1 else 0.021),-n,Vector3.ZERO,n]))
		buckle_mesh=FIT.tube(paths,0.0014,6)
	mesh_node(root,buckle_mesh,brass,center+Vector3(0,0,0.009))
	return root
