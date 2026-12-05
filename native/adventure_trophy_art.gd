extends RefCounted
# FA8: original small-scale souvenir sculptures. Ten authored geometry families,
# unique catalogue serial (eight inlaid studs), pack-specific enamel and metal.
const FAMILIES=["record","instrument","nature","mechanism","folio","vessel","key","tablet","crystal","medallion"]
const PACK_COLORS={"FA4":"#718c67","FA5":"#a46e52","FA6":"#687fba","FA7":"#976bb1"}
static func definition(site: Dictionary) -> Dictionary:
	var meta: Variant=site.get("adventure")
	if not meta is Dictionary: return {}
	var trophy: Variant=meta.get("trophy")
	if not trophy is Dictionary or not trophy.get("model") in FAMILIES: return {}
	var mark: int=int(trophy.get("mark",0))
	if mark<1 or mark>255 or str(trophy.get("reward","")).is_empty(): return {}
	return {"family":trophy["model"],"mark":mark,"reward":trophy["reward"],"pack":meta.get("pack","")}

static func _mat(color: Color,metal: float=0.0,rough: float=0.48) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	return m

static func _mesh(root: Node3D,mesh: Mesh,p: Vector3,mat: Material,rot: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	node.position=p
	node.rotation=rot
	root.add_child(node)
	return node

static func _box(root: Node3D,size: Vector3,p: Vector3,mat: Material,rot: Vector3=Vector3.ZERO) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	_mesh(root,mesh,p,mat,rot)

static func _disc(root: Node3D,radius: float,height: float,p: Vector3,mat: Material,rot: Vector3=Vector3.ZERO,top: float=-1.0,segments: int=32) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius if top<0.0 else top
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=segments
	_mesh(root,mesh,p,mat,rot)

static func _ring(root: Node3D,radius: float,thickness: float,p: Vector3,mat: Material,rot: Vector3=Vector3.ZERO) -> void:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=radius-thickness
	mesh.outer_radius=radius
	mesh.rings=32
	mesh.ring_segments=12
	_mesh(root,mesh,p,mat,rot)

static func _gem(root: Node3D,radius: float,height: float,p: Vector3,mat: Material) -> void:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=height
	mesh.radial_segments=8
	mesh.rings=4
	_mesh(root,mesh,p,mat)

static func build(def: Dictionary) -> Node3D:
	if def.is_empty() or not def.get("family") in FAMILIES: return null
	var root:=Node3D.new()
	root.name="AdventureSouvenir"
	root.set_meta("adventure_mark",int(def["mark"]))
	root.set_meta("adventure_reward",str(def["reward"]))
	var enamel: Color=Color.from_string(str(PACK_COLORS.get(def.get("pack"),"#8b9180")),Color.WHITE)
	# Serial changes accent brightness and pattern; underlying object silhouette
	# follows the curated family. No downloaded or copyrighted mesh.
	var mark: int=int(def["mark"])
	var accent: StandardMaterial3D=_mat(enamel.lightened(float(mark%5)*0.065),0.18)
	var bronze: StandardMaterial3D=_mat(Color("#b49a65"),0.78,0.31)
	var dark: StandardMaterial3D=_mat(Color("#3a3530"),0.25,0.55)
	var pale: StandardMaterial3D=_mat(Color("#e1d4ad"),0.05,0.66)
	var upright:=Vector3(PI*0.5,0,0)
	_box(root,Vector3(0.224,0.023,0.145),Vector3(0,0.0115,0),dark)
	_box(root,Vector3(0.214,0.008,0.135),Vector3(0,0.027,0),bronze)
	# Unique 1–162 serial readable as a row of eight raised enamel/metal studs.
	for bit in range(8):
		var x: float=-0.0875+float(bit)*0.025
		_disc(root,0.006,0.006,Vector3(x,0.034,0.056),accent if (mark&(1<<bit))!=0 else dark,Vector3.ZERO,-1.0,12)
	match str(def["family"]):
		"record":
			_box(root,Vector3(0.016,0.065,0.065),Vector3(0,0.061,-0.01),bronze)
			_disc(root,0.087,0.009,Vector3(0,0.136,0),dark,upright)
			for r in [0.039,0.054,0.071,0.083]: _ring(root,r,0.002,Vector3(0,0.136,0.006),bronze,upright)
			_disc(root,0.028,0.012,Vector3(0,0.136,0),accent,upright)
			_disc(root,0.005,0.014,Vector3(0,0.136,0),pale,upright)
		"instrument":
			_disc(root,0.036,0.025,Vector3(0,0.044,0),bronze)
			_box(root,Vector3(0.013,0.079,0.013),Vector3(0,0.088,0),bronze)
			_ring(root,0.083,0.008,Vector3(0,0.15,0),bronze,upright)
			_ring(root,0.063,0.006,Vector3(0,0.15,0),accent,Vector3(0,0,PI*0.25))
			_gem(root,0.023,0.046,Vector3(0,0.15,0),accent)
			_box(root,Vector3(0.008,0.128,0.008),Vector3(0,0.15,0.013),pale,Vector3(0,0,float(mark%12)*PI/6.0))
		"nature":
			_disc(root,0.045,0.034,Vector3(0,0.049,0),dark,Vector3.ZERO,0.052)
			_box(root,Vector3(0.009,0.149,0.009),Vector3(0,0.121,0),bronze,Vector3(0,0,-0.12))
			for j in range(5):
				var side: float=-1.0 if j%2==0 else 1.0
				var leaf: MeshInstance3D=_mesh(root,SphereMesh.new(),Vector3(side*0.035,0.08+float(j)*0.026,0),accent,Vector3(0,0,side*-0.7))
				leaf.scale=Vector3(0.043,0.069,0.018)
			_gem(root,0.018,0.034,Vector3(0.01,0.211,0),pale)
		"mechanism":
			_box(root,Vector3(0.04,0.07,0.046),Vector3(0,0.064,0),dark)
			for side in [-1,1]:
				var cx: float=float(side)*0.044
				var rad: float=0.048 if side<0 else 0.036
				var h: float=0.124 if side<0 else 0.177
				_disc(root,rad,0.012,Vector3(cx,h,0),bronze,upright)
				_disc(root,rad*0.59,0.017,Vector3(cx,h,0),accent,upright)
				for k in range(10):
					var a: float=float(k)*TAU/10.0
					_box(root,Vector3(0.012,0.016,0.018),Vector3(cx+sin(a)*(rad+0.003),h+cos(a)*(rad+0.003),0),bronze,Vector3(0,0,-a))
				_disc(root,0.011,0.02,Vector3(cx,h,0),dark,upright)
		"folio":
			_box(root,Vector3(0.143,0.166,0.022),Vector3(0,0.117,-0.01),accent,Vector3(-0.13,0,0))
			_box(root,Vector3(0.127,0.151,0.023),Vector3(0.004,0.117,-0.005),pale,Vector3(-0.13,0,0))
			_box(root,Vector3(0.014,0.166,0.031),Vector3(-0.066,0.117,-0.01),bronze,Vector3(-0.13,0,0))
			for j in range(5): _box(root,Vector3(0.075-float(j%3)*0.01,0.003,0.002),Vector3(0.004,0.16-float(j)*0.021,0.009),dark)
			_disc(root,0.017,0.005,Vector3(0.037,0.072,0.016),accent,upright)
		"vessel":
			_disc(root,0.047,0.018,Vector3(0,0.042,0),bronze)
			_disc(root,0.032,0.055,Vector3(0,0.077,0),accent,Vector3.ZERO,0.054)
			_disc(root,0.054,0.061,Vector3(0,0.135,0),accent,Vector3.ZERO,0.068)
			_ring(root,0.069,0.008,Vector3(0,0.166,0),bronze)
			_disc(root,0.056,0.005,Vector3(0,0.163,0),dark)
			_ring(root,0.039,0.009,Vector3(0.063,0.124,0),bronze,upright)
		"key":
			_ring(root,0.041,0.011,Vector3(0,0.192,0),bronze,upright)
			_box(root,Vector3(0.015,0.122,0.016),Vector3(0,0.106,0),bronze)
			_box(root,Vector3(0.048,0.014,0.018),Vector3(0.017,0.058,0),bronze)
			_box(root,Vector3(0.029,0.013,0.019),Vector3(0.008,0.077,0),accent)
			_gem(root,0.016,0.032,Vector3(0,0.192,0),accent)
		"tablet":
			_box(root,Vector3(0.166,0.157,0.024),Vector3(0,0.113,0),bronze)
			_box(root,Vector3(0.145,0.135,0.009),Vector3(0,0.113,0.016),accent)
			for j in range(5):
				_box(root,Vector3(0.013,0.045,0.006),Vector3(-0.052+float(j)*0.026,0.118,0.024),pale,Vector3(0,0,(-1.0 if (mark&(1<<j))!=0 else 1.0)*0.45))
		"crystal":
			_disc(root,0.054,0.02,Vector3(0,0.044,0),bronze,Vector3.ZERO,-1,8)
			for j in range(3):
				var x: float=float(j-1)*0.045
				var h: float=0.13 if j==1 else 0.082
				_disc(root,0.025,h,Vector3(x,0.055+h*0.5,0),accent,Vector3(0,0,float(j-1)*-0.18),0.008,6)
				_gem(root,0.014,0.027,Vector3(x,0.055+h,0),pale)
		_:
			_box(root,Vector3(0.02,0.074,0.035),Vector3(0,0.071,-0.008),bronze)
			_disc(root,0.077,0.016,Vector3(0,0.145,0),bronze,upright)
			_disc(root,0.064,0.018,Vector3(0,0.145,0),accent,upright)
			_ring(root,0.05,0.005,Vector3(0,0.145,0.012),bronze,upright)
			_gem(root,0.021,0.042,Vector3(0,0.145,0.015),pale)
	return root

static func place(parent: Node3D,def: Dictionary,point: Vector3,angle: float) -> Node3D:
	var root: Node3D=build(def)
	if root==null: return null
	parent.add_child(root)
	root.position=point
	root.rotation.y=angle
	return root
