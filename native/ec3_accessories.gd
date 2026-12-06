extends RefCounted
# EC3: original authored small accessory geometry, in meters; no gameplay or animation loop.
const FIT=preload("res://accessory_fit.gd")
const NECK=["Brickwright's mosaic pendant","Copperleaf amulet"]
const RINGS=["Mossbound ring","Ring of Waking Threshold"]
const WAIST=["Cutpurse buckle","Merchant’s coin purse"]
const HEAD="Dustgroove headphones"

static func mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metallic
	m.roughness=roughness
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

static func part(root: Node3D,shape: Mesh,material: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=material
	n.position=at
	root.add_child(n)
	return n

# Convex hand-authored outline with bevel rings, solid rear and faceted front.
# Points lie in XY; +Z is the visible front. All dimensions in meters.
static func bevel(outline: PackedVector2Array,depth: float,bevel_width: float) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=Vector2.ZERO
	for p in outline: center+=p
	center/=float(outline.size())
	var layers: Array[PackedVector3Array]=[]
	for i in range(4):
		var ring:=PackedVector3Array()
		for p in outline:
			var q: Vector2=p if i==1 or i==2 else p.move_toward(center,bevel_width)
			var z: float=[-depth*0.5,-depth*0.5+bevel_width,depth*0.5-bevel_width,depth*0.5][i]
			ring.append(Vector3(q.x,q.y,z))
		layers.append(ring)
	for j in range(3):
		for i in range(outline.size()):
			var k: int=(i+1)%outline.size()
			st.set_smooth_group(-1)
			for p in [layers[j][i],layers[j+1][i],layers[j][k],layers[j][k],layers[j+1][i],layers[j+1][k]]: st.add_vertex(p)
	for i in range(outline.size()):
		var k: int=(i+1)%outline.size()
		for p in [Vector3(center.x,center.y,-depth*0.5),layers[0][i],layers[0][k],Vector3(center.x,center.y,depth*0.5),layers[3][k],layers[3][i]]: st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func oval(rx: float,ry: float,count: int=20) -> PackedVector2Array:
	var p:=PackedVector2Array()
	for i in range(count):
		var a: float=TAU*float(i)/float(count)
		p.append(Vector2(cos(a)*rx,sin(a)*ry))
	return p

static func poly(coords: Array) -> PackedVector2Array:
	var p:=PackedVector2Array()
	for xy in coords: p.append(Vector2(float(xy[0]),float(xy[1])))
	return p

static func necklace(name: String,vertices: PackedVector3Array,color: Color,plated: bool) -> Node3D:
	if name not in NECK: return null
	var root: Node3D=FIT.necklace(vertices,color,plated)
	root.name="EC3MosaicPendant" if name==NECK[0] else "EC3CopperleafAmulet"
	var mount: MeshInstance3D=root.get_child(1) as MeshInstance3D
	var stone: MeshInstance3D=root.get_child(2) as MeshInstance3D
	var at: Vector3=mount.position
	root.remove_child(mount)
	mount.free()
	root.remove_child(stone)
	stone.free()
	var brass: Material=mat(Color("#b18a4f") if name==NECK[0] else Color("#bc7948"),0.84,0.38)
	if name==NECK[0]:
		var border:=poly([[0,-0.025],[0.021,-0.012],[0.025,0.006],[0,0.022],[-0.025,0.006],[-0.021,-0.012]])
		part(root,bevel(border,0.009,0.0015),brass,at)
		var tiles: Array=[[[0,0.016],[-0.018,0.005],[-0.003,0.001]],[[0,0.016],[0.003,0.001],[0.018,0.005]],[[-0.018,0.003],[-0.003,-0.002],[-0.003,-0.017],[-0.015,-0.010]],[[0.003,-0.002],[0.018,0.003],[0.015,-0.010],[0.003,-0.017]]]
		var shades: Array[Color]=[Color("#b7d8d6"),color,Color("#4c8795"),Color("#779caa")]
		for i in range(tiles.size()): part(root,bevel(poly(tiles[i]),0.004,0.0007),mat(shades[i],0.1,0.3),at+Vector3(0,0,0.005))
	else:
		var leaf:=poly([[0,-0.024],[0.018,-0.014],[0.025,0.004],[0.021,0.022],[0.005,0.023],[-0.015,0.015],[-0.022,-0.004],[-0.014,-0.018]])
		part(root,bevel(leaf,0.009,0.0015),brass,at)
		var inset:=PackedVector2Array()
		for p in leaf: inset.append(p*0.8)
		part(root,bevel(inset,0.004,0.0008),mat(Color("#638455").lerp(color,0.3),0.38,0.45),at+Vector3(0,0,0.005))
		var veins: Array=[PackedVector3Array([Vector3(-0.013,-0.017,0.008),Vector3(0,0,0.008),Vector3(0.016,0.018,0.008)]),PackedVector3Array([Vector3(-0.012,0.007,0.008),Vector3(0,0,0.008),Vector3(0.012,-0.008,0.008)]),PackedVector3Array([Vector3(0.001,0.015,0.008),Vector3(0.008,0.009,0.008),Vector3(0.018,0.007,0.008)])]
		part(root,FIT.tube(veins,0.0008,6),brass,at)
	return root

# Ring center is at origin; finger axis +Y, jewel faces local +Z.
static func ring(name: String,color: Color,radius: float) -> Node3D:
	if name not in RINGS: return null
	var r: float=clampf(radius,0.008,0.014)
	var moss: bool=name==RINGS[0]
	var root:=Node3D.new()
	root.name="EC3MossboundRing" if moss else "EC3ThresholdRing"
	var paths: Array=[]
	for strand in range(2 if moss else 1):
		var band:=PackedVector3Array()
		for i in range(49):
			var a: float=TAU*float(i)/48.0
			var wave: float=sin(a*3.0+PI*strand)*0.0014 if moss else 0.0
			band.append(Vector3(cos(a)*(r+0.0015),wave,sin(a)*(r+0.0015)))
		paths.append(band)
	var metal: Material=mat(Color("#748555") if moss else Color("#8585a0"),0.55 if moss else 0.85,0.47 if moss else 0.29)
	part(root,FIT.tube(paths,0.0019 if moss else 0.0025,8),metal)
	var outline: PackedVector2Array=poly([[0,-0.009],[0.009,-0.004],[0.010,0.004],[0,0.009],[-0.010,0.004],[-0.009,-0.004]])
	var at:=Vector3(0,0,r+0.004)
	part(root,bevel(outline,0.004,0.0008),metal,at)
	var inset:=PackedVector2Array()
	for p in outline: inset.append(p*0.68)
	part(root,bevel(inset,0.005,0.0012),mat(color,0.12,0.21),at+Vector3(0,0,0.003))
	if not moss:
		var engraving: Array=[PackedVector3Array([Vector3(-0.005,0,0),Vector3(0,0.005,0),Vector3(0.005,0,0),Vector3(0,-0.005,0),Vector3(-0.005,0,0)])]
		part(root,FIT.tube(engraving,0.00045,6),mat(Color("#d4c7ee"),0.65,0.35),at+Vector3(0,0,0.006))
	return root

# Waist accessories keep their original gameplay ring slot.
static func waist(name: String,vertices: PackedVector3Array,plated: bool) -> Node3D:
	if name not in WAIST: return null
	var root:=Node3D.new()
	var purse: bool=name==WAIST[1]
	root.name="EC3MerchantPurse" if purse else "EC3CutpurseBuckle"
	var x: float=0.105 if purse else 0.0
	var y: float=1.00
	var z: float=FIT.chest_depth(vertices,x,y,0.12,plated)+0.014
	var at:=Vector3(x,y,z)
	var brass: Material=mat(Color("#b58c50"),0.82,0.39)
	var leather: Material=mat(Color("#755036"),0.0,0.83)
	if purse:
		# Rounded, asymmetric sewn pouch, wider at its base.
		var outline:=poly([[0,-0.070],[0.037,-0.055],[0.043,-0.018],[0.021,0.013],[0.016,0.032],[-0.017,0.032],[-0.021,0.013],[-0.042,-0.022],[-0.035,-0.057]])
		part(root,bevel(outline,0.042,0.012),leather,at+Vector3(0,-0.012,0.020))
		var tie:=PackedVector3Array([Vector3(-0.019,0.014,0.023),Vector3(0,0.008,0.045),Vector3(0.019,0.014,0.023),Vector3(0,0.018,0.006),Vector3(-0.019,0.014,0.023)])
		var seam:=PackedVector3Array([Vector3(-0.029,-0.025,0.042),Vector3(-0.022,-0.052,0.042),Vector3(0,-0.061,0.042),Vector3(0.025,-0.049,0.042),Vector3(0.031,-0.025,0.042)])
		part(root,FIT.tube([tie,seam],0.002,6),mat(Color("#c49b71"),0.0,0.78),at)
		part(root,bevel(oval(0.013,0.013),0.003,0.0007),brass,at+Vector3(0.007,0.028,0.032)).rotation.x=-0.42
	else:
		var outline:=poly([[-0.035,-0.022],[0.035,-0.026],[0.043,0.018],[0.025,0.028],[-0.036,0.024],[-0.043,0.006]])
		part(root,bevel(outline,0.012,0.002),brass,at)
		part(root,bevel(poly([[-0.026,-0.014],[0.025,-0.016],[0.032,0.013],[-0.026,0.014]]),0.004,0.001),leather,at+Vector3(0,0,0.007))
		part(root,bevel(poly([[-0.032,-0.003],[0.030,-0.005],[0.037,0.002],[0.018,0.007],[-0.032,0.005]]),0.006,0.001),mat(Color("#bec4c8"),0.88,0.32),at+Vector3(0,0,0.011))
	return root

static func headphones(width: float,depth: float,color: Color) -> Node3D:
	var root:=Node3D.new()
	root.name="EC3DustgrooveHeadphones"
	var w: float=clampf(width,0.8,1.25)
	var d: float=clampf(depth,0.8,1.25)
	var band:=PackedVector3Array()
	for i in range(33):
		var a: float=PI*float(i)/32.0
		band.append(Vector3(cos(a)*0.090*w,1.67+sin(a)*0.135,-0.012*d))
	part(root,FIT.tube([band],0.007,10),mat(color,0.35,0.43))
	var inner:=PackedVector3Array()
	for p in band: inner.append(p-Vector3(0,0.006,0))
	part(root,FIT.tube([inner],0.005,8),mat(Color("#40323e"),0,0.84))
	for sign_x in [-1.0,1.0]:
		var at:=Vector3(sign_x*0.093*w,1.666,-0.012*d)
		var cup: MeshInstance3D=part(root,bevel(oval(0.033,0.043),0.025,0.005),mat(color,0.55,0.34),at)
		cup.rotation.y=sign_x*PI*0.5
		var cushion: MeshInstance3D=part(root,bevel(oval(0.030,0.038),0.013,0.003),mat(Color("#382d32"),0,0.88),at-Vector3(sign_x*0.014,0,0))
		cushion.rotation.y=sign_x*PI*0.5
		var accent: MeshInstance3D=part(root,bevel(oval(0.023,0.030),0.003,0.0007),mat(Color("#bc9a58"),0.85,0.32),at+Vector3(sign_x*0.014,0,0))
		accent.rotation.y=sign_x*PI*0.5
	return root
