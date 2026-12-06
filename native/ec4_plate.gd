extends RefCounted
# EC4 original plate geometry, meter-scale, right handed, +Z front.
# All overlays have rigid articulation; the original skinned outfit remains as lining.
const PROFILES={
	"Iron":{"color":"#858b91","roughness":0.55,"shoulder":0.96,"ridge":0.006,"peak":0.0,"lames":2},
	"Rune":{"color":"#656599","roughness":0.30,"shoulder":1.12,"ridge":0.023,"peak":0.018,"lames":3},
	"Dragon":{"color":"#a43d3c","roughness":0.38,"shoulder":1.23,"ridge":0.035,"peak":0.045,"lames":3}
}
const SUFFIX={"head":"full helm","body":"platebody","legs":"platelegs","feet":"boots"}
static var meshes: Dictionary={}
static var materials: Dictionary={}

static func profile(name: String,slot: String) -> String:
	for family in PROFILES:
		if name==family+" "+str(SUFFIX.get(slot,"")): return family
	return ""

static func finish(family: String,dye: String="",trim: bool=false) -> StandardMaterial3D:
	var key: String=family+":"+dye+":"+str(trim)
	if materials.has(key): return materials[key]
	var p: Dictionary=PROFILES[family]
	var m:=StandardMaterial3D.new()
	var base: Color=Color.from_string(dye,Color(p["color"])) if not dye.is_empty() else Color(p["color"])
	m.albedo_color=base.lightened(0.23) if trim else base
	m.metallic=0.86
	m.roughness=float(p["roughness"])+(0.04 if trim else 0.0)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if materials.size()>=48: materials.erase(materials.keys()[0])
	materials[key]=m
	return m

static func lining() -> StandardMaterial3D:
	if materials.has("lining"): return materials["lining"]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color("#29252d")
	m.roughness=0.87
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	materials["lining"]=m
	return m

static func part(root: Node3D,mesh: Mesh,material: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	node.position=at
	node.extra_cull_margin=0.15
	root.add_child(node)
	return node

# A continuous sheet of sculpted cross-sections, with a returned rim at both
# ends. Vector4 = half width, height, front depth, back depth. Angles from +Z.
# Family-specific central fluting and shoulder profile alter real vertices.
static func shell(rows: Array,span: float,ridge: float=0.0,segments: int=28,visor: bool=false) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rows.size()-1):
		for i in range(segments):
			var a: float=-span+2.0*span*float(i)/float(segments)
			var b: float=-span+2.0*span*float(i+1)/float(segments)
			var middle: float=(a+b)*0.5
			if visor and row==2 and absf(middle)<0.98: continue
			var p0: Vector3=point(rows[row],a,ridge)
			var p1: Vector3=point(rows[row],b,ridge)
			var p2: Vector3=point(rows[row+1],a,ridge)
			var p3: Vector3=point(rows[row+1],b,ridge)
			for p in [p0,p2,p1,p1,p2,p3]: st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func point(r: Vector4,a: float,ridge: float) -> Vector3:
	var z: float=cos(a)
	var front: float=maxf(0.0,z)
	var flute: float=pow(front,8.0)*ridge+pow(maxf(0.0,cos(a*5.0)),5.0)*front*ridge*0.18
	return Vector3(sin(a)*r.x,r.y,z*(r.z if z>=0.0 else r.w)+flute)

static func cached(key: String,rows: Array,span: float,ridge: float=0.0,segments: int=28,visor: bool=false) -> ArrayMesh:
	if not meshes.has(key):
		if meshes.size()>=96: meshes.erase(meshes.keys()[0])
		meshes[key]=shell(rows,span,ridge,segments,visor)
	return meshes[key]

static func helmet(family: String,dye: String="") -> Node3D:
	var p: Dictionary=PROFILES[family]
	var root:=Node3D.new()
	root.name="EC4"+family+"Helm"
	var metal: Material=finish(family,dye)
	var edge: Material=finish(family,dye,true)
	var peak: float=float(p["peak"])
	var ridge: float=float(p["ridge"])
	# Face-relative local shape, sized against the actual hidden face AABB.
	var rows: Array=[Vector4(0.084,-0.116,0.091,0.084),Vector4(0.101,-0.078,0.110,0.096),Vector4(0.106,-0.020,0.119,0.099),Vector4(0.106,0.042,0.115,0.100),Vector4(0.099,0.091,0.105,0.096),Vector4(0.074,0.126+peak*0.3,0.075,0.071),Vector4(0.030,0.143+peak,0.037,0.032),Vector4(0.001,0.149+peak,0.001,0.001)]
	part(root,cached(family+":helmet",rows,PI,ridge*0.32,40,true),metal)
	# Recessed face inside real visor opening; not a painted-on grille.
	var dark:=SphereMesh.new()
	dark.radius=0.085
	dark.height=0.20
	dark.radial_segments=24
	dark.rings=10
	part(root,dark,lining(),Vector3(0,0.005,-0.012))
	var bar_count: int=5 if family=="Rune" else 3 if family=="Iron" else 7
	for i in range(bar_count):
		var x: float=lerpf(-0.064,0.064,float(i)/float(bar_count-1))
		var z: float=0.123-absf(x)*0.33
		var bar:=BoxMesh.new()
		bar.size=Vector3(0.009 if family=="Rune" else 0.011,0.071,0.013)
		var bar_node: MeshInstance3D=part(root,bar,edge,Vector3(x,0.010,z))
		bar_node.rotation.z=-x*2.0 if family=="Dragon" else 0.0
	for y in [-0.031,0.046]:
		var brim: Array=[Vector4(0.104,y-0.007,0.118,0.101),Vector4(0.111,y,0.125,0.104),Vector4(0.106,y+0.006,0.117,0.100)]
		part(root,cached(family+":visor:"+str(y),brim,1.30,ridge*0.18,20),edge)
	if family!="Iron":
		# Distinct crest: Rune rounded comb; Dragon raised angular spine.
		var crest: Array=[Vector4(0.017,0.100,0.092,0.095),Vector4(0.021,0.137,0.077,0.087),Vector4(0.013,0.155+peak,0.034,0.074),Vector4(0.001,0.163+peak,0.001,0.036)]
		part(root,cached(family+":crest",crest,PI,0,20),edge)
	return root

static func torso(family: String,dye: String="") -> Node3D:
	var p: Dictionary=PROFILES[family]
	var ridge: float=float(p["ridge"])
	var root:=Node3D.new()
	root.name="EC4"+family+"Cuirass"
	var metal: Material=finish(family,dye)
	var edge: Material=finish(family,dye,true)
	# Open shoulder/armpit envelope; front/back fit independently, lining retained.
	var front: Array=[Vector4(0.142,-0.22,0.103,0.100),Vector4(0.167,-0.15,0.127,0.120),Vector4(0.180,-0.06,0.149,0.130),Vector4(0.187,0.045,0.154,0.132),Vector4(0.164,0.128,0.122,0.116),Vector4(0.105,0.185,0.082,0.081)]
	part(root,cached(family+":torso",front,1.38,ridge,28),metal)
	var back: Array=[Vector4(0.142,-0.22,0.10,0.105),Vector4(0.169,-0.14,0.12,0.127),Vector4(0.183,0.04,0.13,0.140),Vector4(0.161,0.128,0.11,0.122),Vector4(0.104,0.185,0.08,0.083)]
	part(root,cached(family+":back",back,1.38,ridge*0.18,28),metal).rotation.y=PI
	# Overlapping waist lames, actual silhouette changes per family.
	for i in range(int(p["lames"])):
		var y: float=-0.245+float(i)*0.043
		var w: float=0.162+float(i)*0.007
		var rows: Array=[Vector4(w,y,0.130+i*0.004,0.123),Vector4(w+0.008,y+0.014,0.143+i*0.004,0.135),Vector4(w-0.004,y+0.047,0.134+i*0.004,0.127)]
		part(root,cached(family+":lame:"+str(i),rows,PI,ridge*0.4,32),edge if i==0 else metal)
	return root

# Local +Y along segment toward distal bone, front +Z. Open rear on limb
# shells preserves flexion and reduces overlap with underlying skinned cloth.
static func limb(family: String,kind: String,length: float,dye: String="") -> Node3D:
	var root:=Node3D.new()
	root.name="EC4"+family+kind
	var p: Dictionary=PROFILES[family]
	var ridge: float=float(p["ridge"])
	var metal: Material=finish(family,dye)
	var edge: Material=finish(family,dye,true)
	var l: float=clampf(length,0.07,0.48)
	var q: int=roundi(l*1000.0)
	var prefix: String=family+":"+kind+":"+str(q)
	match kind:
		"Pauldron":
			var w: float=0.106*float(p["shoulder"])
			var rows: Array=[Vector4(w*0.48,-0.033-float(p["peak"]),0.050,0.060),Vector4(w*0.93,0.005,0.088,0.081),Vector4(w,0.046,0.101,0.092),Vector4(w*0.75,0.092,0.088,0.081)]
			part(root,cached(prefix,rows,2.1,ridge*0.48,24),metal)
			for i in range(2 if family=="Iron" else 3):
				var y: float=0.067+float(i)*0.028
				var x: float=w*(0.78-float(i)*0.095)
				part(root,cached(prefix+":"+str(i),[Vector4(x,y,0.073-i*0.007,0.066),Vector4(x+0.008,y+0.013,0.081-i*0.007,0.073),Vector4(x-0.004,y+0.033,0.070-i*0.007,0.063)],1.9,ridge*0.2,20),edge if i==0 else metal)
		"Vambrace","Cuisses","Greave":
			var w: float=0.055 if kind=="Vambrace" else 0.100 if kind=="Cuisses" else 0.072
			var start: float=l*(0.20 if kind=="Vambrace" else 0.14)
			var end: float=l*0.83
			var rows: Array=[Vector4(w*1.03,start,w*0.86,w*0.65),Vector4(w*1.09,start+l*0.11,w*0.96,w*0.67),Vector4(w*0.87,end-l*0.06,w*0.83,w*0.55),Vector4(w*0.73,end,w*0.69,w*0.48)]
			part(root,cached(prefix,rows,1.70,ridge*0.45,22),metal)
			var lip: Array=[Vector4(w*0.78,end-0.018,w*0.74,w*0.51),Vector4(w*0.82,end-0.008,w*0.80,w*0.56),Vector4(w*0.73,end,w*0.69,w*0.48)]
			part(root,cached(prefix+":lip",lip,1.72,ridge*0.25,22),edge)
		"Knee":
			var w: float=0.081
			var rows: Array=[Vector4(w*0.66,-0.064,0.050,0.036),Vector4(w,-0.024,0.082,0.050),Vector4(w,0.026,0.084,0.050),Vector4(w*0.64,0.065,0.051,0.038)]
			part(root,cached(prefix,rows,1.55,ridge*0.65,24),metal)
			part(root,cached(prefix+":rim",[Vector4(w*0.85,0.035,0.068,0.040),Vector4(w*0.74,0.057,0.059,0.039),Vector4(w*0.64,0.065,0.051,0.038)],1.55,ridge*0.4,20),edge)
		"Boot":
			# Foot local rest frame: +Z along toe, +Y up, fitted to original shoe.
			var rows: Array=[Vector4(0.064,-0.043,0.142,0.064),Vector4(0.068,-0.020,0.151,0.071),Vector4(0.056,0.017,0.121,0.067),Vector4(0.051,0.048,0.059,0.059)]
			part(root,cached(prefix,rows,PI,ridge*0.12,28),metal)
			for i in range(2):
				var y: float=-0.027+float(i)*0.019
				part(root,cached(prefix+":boot:"+str(i),[Vector4(0.067-i*0.004,y,0.150-i*0.016,0.069),Vector4(0.069-i*0.004,y+0.007,0.155-i*0.016,0.071),Vector4(0.063-i*0.004,y+0.013,0.140-i*0.016,0.067)],1.5,0,24),edge)
	return root
