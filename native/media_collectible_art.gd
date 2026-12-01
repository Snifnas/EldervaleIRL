extends RefCounted
const FIT=preload("res://accessory_fit.gd")
const HD=preload("res://architecture_hd.gd")

static func material(color: String,rough: float,metallic: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=rough
	m.metallic=metallic
	return m

static func part(root: Node3D,mesh: Mesh,mat: Material,at: Vector3,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	root.add_child(node)
	node.position=at
	node.rotation=rot
	return node

static func box(root: Node3D,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	return part(root,mesh,mat,at)

static func cylinder(root: Node3D,at: Vector3,r: float,h: float,mat: Material,rotation_value: Vector3=Vector3.ZERO,upper: float=-1.0) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r if upper<0.0 else upper
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=32
	return part(root,mesh,mat,at,rotation_value)

static func ring(at: Vector3,r: float) -> PackedVector3Array:
	var points:=PackedVector3Array()
	for i in range(49):
		var a: float=TAU*float(i)/48.0
		points.append(at+Vector3(cos(a)*r,sin(a)*r,0))
	return points

static func tube(root: Node3D,paths: Array,r: float,mat: Material) -> void:
	part(root,FIT.tube(paths,r,8),mat,Vector3.ZERO)

static func monocle(width: float,depth: float) -> Node3D:
	var root:=Node3D.new()
	root.name="LensOfDiscernment"
	var w: float=clampf(width,0.75,1.3)
	var d: float=clampf(depth,0.75,1.3)
	var p:=Vector3(0.028*w,1.699,0.095*d+0.009)
	var brass: Material=FIT.metal(Color("#c5a36d"))
	var paths: Array=[ring(p,0.025),ring(p+Vector3(0,0,0.003),0.023)]
	paths.append(PackedVector3Array([p+Vector3(0.025,0,0),Vector3(0.066*w,1.704,0.045*d),Vector3(0.069*w,1.704,-0.032*d),Vector3(0.067*w,1.680,-0.046*d)]))
	tube(root,paths,0.0018,brass)
	# Subtle clear optical disc; deliberately low opacity so the eye is readable.
	var glass:=material("#94bed0",0.15,0.05)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(0.64,0.83,0.91,0.16)
	cylinder(root,p+Vector3(0,0,0.001),0.022,0.002,glass,Vector3(PI*0.5,0,0))
	return root

static func reel(root: Node3D,p: Vector3,r: float,brass: Material,steel: Material,film: Material) -> void:
	var axle:=Node3D.new()
	root.add_child(axle)
	axle.position=p
	var paths: Array=[]
	for z in [-0.015,0.015]:
		paths.append(ring(Vector3(0,0,z),r))
		paths.append(ring(Vector3(0,0,z),r*0.91))
	tube(axle,paths,0.0034,brass)
	cylinder(axle,Vector3.ZERO,r*0.73,0.023,film,Vector3(PI*0.5,0,0))
	for side in [-1.0,1.0]:
		for i in range(6):
			var a: float=TAU*float(i)/6.0
			var blade: MeshInstance3D=box(axle,Vector3(cos(a)*r*0.49,sin(a)*r*0.49,side*0.016),Vector3(r*0.85,r*0.13,0.006),brass)
			blade.rotation.z=a
		cylinder(axle,Vector3(0,0,side*0.021),r*0.21,0.011,steel,Vector3(PI*0.5,0,0))
		cylinder(axle,Vector3(0,0,side*0.029),r*0.09,0.008,brass,Vector3(PI*0.5,0,0))

static func projector() -> Node3D:
	# Compact 0.53 × 0.32 m exhibition footprint, no moving or noisy parts.
	var root:=Node3D.new()
	root.name="SilverScreenProjector"
	var brass: Material=FIT.metal(Color("#b69860"))
	var steel: Material=material("#353b3d",0.34,0.77)
	var enamel: Material=material("#24272b",0.33,0.38)
	var film: Material=material("#382c27",0.65)
	var wood: Material=HD.surface_material("timber",Color("#633c29"),0.74)
	if wood==null: wood=material("#633c29",0.72)
	var glass: Material=material("#88aeb4",0.12,0.45)
	var ink: Material=material("#302619",0.66)
	# Stepped timber plinth, chamfer-like trim and engraved brass plaque.
	box(root,Vector3(0,0.018,0),Vector3(0.52,0.036,0.31),wood)
	box(root,Vector3(0,0.040,0),Vector3(0.49,0.012,0.29),brass)
	box(root,Vector3(0,0.052,0),Vector3(0.47,0.012,0.27),wood)
	box(root,Vector3(0,0.028,0.157),Vector3(0.23,0.032,0.006),brass)
	for i in range(2):
		box(root,Vector3(0,0.032-float(i)*0.012,0.161),Vector3(0.17-float(i)*0.04,0.003,0.001),ink)
	for x in [-0.18,0.18]:
		for z in [-0.10,0.10]:
			cylinder(root,Vector3(x,0.067,z),0.027,0.024,steel)
	box(root,Vector3(-0.02,0.095,0),Vector3(0.31,0.035,0.21),steel)
	box(root,Vector3(-0.055,0.175,0),Vector3(0.22,0.14,0.15),enamel)
	box(root,Vector3(-0.055,0.251,0),Vector3(0.21,0.014,0.15),brass)
	for z in [-0.077,0.077]:
		for j in range(5):
			box(root,Vector3(-0.086+float(j)*0.017,0.18,z),Vector3(0.007,0.069,0.004),steel)
		for x in [-0.151,0.041]:
			for y in [0.122,0.228]: cylinder(root,Vector3(x,y,z),0.007,0.005,brass,Vector3(PI*0.5,0,0))
	# Projector lens points along +X, with nested barrel rings and optical disc.
	for row in [[0.073,0.052,0.060],[0.116,0.044,0.044],[0.148,0.053,0.022],[0.166,0.041,0.013]]:
		cylinder(root,Vector3(row[0],0.19,0),row[1],row[2],brass if row[0]!=0.116 else steel,Vector3(0,0,PI*0.5))
	cylinder(root,Vector3(0.175,0.19,0),0.034,0.008,glass,Vector3(0,0,PI*0.5))
	# Two film reels, real open spokes, axle caps and routed film strip.
	box(root,Vector3(-0.104,0.295,0),Vector3(0.038,0.11,0.038),steel)
	box(root,Vector3(0.085,0.274,0),Vector3(0.032,0.068,0.034),steel)
	reel(root,Vector3(-0.104,0.355,0.016),0.101,brass,steel,film)
	reel(root,Vector3(0.085,0.308,0.016),0.070,brass,steel,film)
	var strip:=PackedVector3Array([Vector3(-0.018,0.329,0.016),Vector3(-0.005,0.269,0.016),Vector3(0.032,0.258,0.016),Vector3(0.058,0.248,0.016)])
	tube(root,[strip],0.004,film)
	for i in range(5):
		box(root,Vector3(-0.009+float(i)*0.009,0.263-float(i)*0.003,0.022),Vector3(0.003,0.004,0.001),brass)
	return root

static func canister(chapter: int) -> Node3D:
	var root:=Node3D.new()
	root.name="ArchiveCanister%d" % chapter
	var palette: Array[String]=["#966b49","#547c77","#867392","#803b4d","#aa8d55","#59758c","#c5a36b"]
	var tint: Material=material(palette[clampi(chapter-1,0,6)],0.43,0.58)
	var rim: Material=FIT.metal(Color("#bda06b"))
	cylinder(root,Vector3(0,0.040,0),0.067,0.072,tint)
	for y in [0.009,0.071]: cylinder(root,Vector3(0,y,0),0.071,0.012,rim)
	var tag:=Label3D.new()
	tag.text=str(chapter)
	tag.font_size=32
	tag.pixel_size=0.0014
	tag.modulate=Color("#eee1be")
	tag.outline_size=0
	root.add_child(tag)
	tag.position=Vector3(0,0.04,0.072)
	return root
