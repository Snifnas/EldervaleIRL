extends RefCounted
# EC5 original, meter-scale geometry. Weapon grip at (0,0,0), blade +Y.
# Single ArrayMesh with material surfaces preserves the existing trail/IK contract.
const ART=preload("res://ec3_accessories.gd")
const PLATE=preload("res://ec4_plate.gd")
const ITEMS={
	"Rune sword":["Rune","sword"],"Dragon sword":["Dragon","sword"],
	"Dragon scimitar":["Dragon","scimitar"],
	"Rune kiteshield":["Rune","shield"],"Dragon kiteshield":["Dragon","shield"],
	"Iron axe":["Iron","axe"],"Rune axe":["Rune","axe"],"Dragon axe":["Dragon","axe"],
	"Iron pickaxe":["Iron","pick"],"Rune pickaxe":["Rune","pick"],"Dragon pickaxe":["Dragon","pick"],
	"Runewright's crystal staff":["Rune","staff"],"Resonance crystal staff":["Rune","resonance"]
}
const TROPHIES=["Animated coin chest","Cursed merchant","Clockwork spider","Clay imp","Mossling","Cutpurse"]
static var cache: Dictionary={}

static func trophy_kind(name: String) -> String:
	for n in TROPHIES:
		if name==n+" trophy" or name=="Rare "+n+" trophy": return n
	return ""

static func mat(c: String,metal: float=0.0,rough: float=0.75) -> StandardMaterial3D:
	return ART.mat(Color(c),metal,rough)

# Append a shape with a local transform; material remains a separate surface.
# Primitive meshes use indexed triangles and the outline mesh uses triangle soup.
static func add(out: ArrayMesh,mesh: Mesh,material: Material,at: Vector3=Vector3.ZERO,rotation: Vector3=Vector3.ZERO) -> void:
	var basis:=Basis.from_euler(rotation)
	for s in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(s)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: Variant=arrays[Mesh.ARRAY_NORMAL]
		for i in range(points.size()): points[i]=basis*points[i]+at
		if normals is PackedVector3Array:
			for i in range(normals.size()): normals[i]=(basis*normals[i]).normalized()
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		# Primitive tangents refer to the untransformed frame; no normal maps here.
		arrays[Mesh.ARRAY_TANGENT]=null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		out.surface_set_material(out.get_surface_count()-1,material)

static func plate(out: ArrayMesh,coords: Array,depth: float,edge: float,material: Material,at: Vector3=Vector3.ZERO) -> void:
	add(out,ART.bevel(ART.poly(coords),depth,edge),material,at)

static func box(out: ArrayMesh,size: Vector3,material: Material,at: Vector3,rotation: Vector3=Vector3.ZERO) -> void:
	var mesh:=BoxMesh.new()
	mesh.size=size
	add(out,mesh,material,at,rotation)

static func ball(out: ArrayMesh,radius: float,material: Material,at: Vector3) -> void:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.0
	mesh.radial_segments=12
	mesh.rings=6
	add(out,mesh,material,at)

static func shaft(out: ArrayMesh,radius: float,length: float,material: Material,at: Vector3,rotation: Vector3=Vector3.ZERO) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius*0.9
	mesh.height=length
	mesh.radial_segments=12
	add(out,mesh,material,at,rotation)

static func rod(out: ArrayMesh,a: Vector3,b: Vector3,r: float,m: Material) -> void:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=r
	mesh.bottom_radius=r
	mesh.height=a.distance_to(b)
	mesh.radial_segments=8
	var basis:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	add(out,mesh,m,a.lerp(b,0.5),basis.get_euler())

# Cross-section strips follow a curved centerline, with a pronounced central
# ridge and physically thin cutting edges. No overlapping blade segments.
static func blade(rows: Array) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array]=[]
	for row in rows:
		var x: float=row.x
		var y: float=row.y
		var w: float=row.z
		var d: float=row.w
		rings.append(PackedVector3Array([Vector3(x-w,y,0),Vector3(x,y,d),Vector3(x+w,y,0),Vector3(x,y,-d)]))
	for j in range(rings.size()-1):
		for k in range(4):
			var n: int=(k+1)%4
			st.set_smooth_group(-1)
			for p in [rings[j][k],rings[j+1][k],rings[j][n],rings[j][n],rings[j+1][k],rings[j+1][n]]: st.add_vertex(p)
	for k in range(4):
		var n: int=(k+1)%4
		for p in [Vector3(rows[0].x,rows[0].y,0),rings[0][k],rings[0][n],Vector3(rows[-1].x,rows[-1].y,0),rings[-1][n],rings[-1][k]]: st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func gear_mesh(name: String,dye: String="") -> ArrayMesh:
	if not ITEMS.has(name): return null
	var key: String=name+":"+dye
	if cache.has(key): return cache[key]
	var spec: Array=ITEMS[name]
	var family: String=spec[0]
	var kind: String=spec[1]
	var metal: Material=PLATE.finish(family,dye)
	var edge: Material=PLATE.finish(family,dye,true)
	var leather: Material=mat("#49332c",0,0.86)
	var wood: Material=mat("#765238",0,0.85)
	var gold: Material=mat("#ba9459",0.82,0.37)
	var out:=ArrayMesh.new()
	match kind:
		"sword","scimitar":
			shaft(out,0.018,0.145,leather,Vector3(0,-0.009,0))
			for j in range(5): shaft(out,0.019,0.009,wood,Vector3(0,-0.065+j*0.027,0))
			ball(out,0.027,gold,Vector3(0,-0.10,0))
			plate(out,[[-0.112,0.077],[-0.086,0.113],[0.086,0.113],[0.112,0.077],[0.07,0.067],[-0.07,0.067]],0.035,0.007,gold)
			var rows: Array=[Vector4(0,0.106,0.043,0.013),Vector4(0,0.18,0.049,0.018),Vector4(0,0.52,0.041,0.014),Vector4(0,0.77,0.029,0.009),Vector4(0,0.90,0.001,0.001)]
			if family=="Dragon": rows=[Vector4(0,0.106,0.048,0.015),Vector4(0,0.19,0.060,0.020),Vector4(0,0.55,0.045,0.016),Vector4(0,0.78,0.036,0.012),Vector4(0,0.93,0.001,0.001)]
			if kind=="scimitar": rows=[Vector4(0,0.106,0.035,0.012),Vector4(0.012,0.22,0.042,0.014),Vector4(0.045,0.45,0.055,0.016),Vector4(0.115,0.66,0.068,0.016),Vector4(0.235,0.82,0.001,0.001)]
			add(out,blade(rows),metal)
			# Narrow bevel-highlighted fuller for straight blades; curved blade keeps a clean silhouette.
			if kind=="sword": plate(out,[[-0.004,0.20],[0.004,0.20],[0.003,0.60],[0,0.68],[-0.003,0.60]],0.003,0.0007,edge,Vector3(0,0,0.017))
		"shield":
			var outline: Array=[[-0.20,0.25],[0.20,0.25],[0.22,0.08],[0.16,-0.13],[0,-0.32],[-0.16,-0.13],[-0.22,0.08]]
			if family=="Dragon": outline=[[-0.23,0.29],[0,0.21],[0.23,0.29],[0.22,0.02],[0.14,-0.16],[0,-0.35],[-0.14,-0.16],[-0.22,0.02]]
			# Convex frame and inset, plus a raised central spine. Dragon's
			# concave top is split into two convex crest panels.
			var base: Array=[[-0.20,0.22],[0.20,0.22],[0.22,0.08],[0.16,-0.13],[0,-0.32],[-0.16,-0.13],[-0.22,0.08]]
			plate(out,base,0.060,0.012,edge)
			var inset: Array=[]
			for p in base: inset.append([p[0]*0.89,p[1]*0.89])
			plate(out,inset,0.032,0.008,metal,Vector3(0,0,0.033))
			plate(out,[[0,-0.27],[0.046,0.05],[0,0.20],[-0.046,0.05]],0.030,0.006,edge,Vector3(0,0,0.050))
			if family=="Dragon":
				for side in [-1,1]:
					plate(out,[[0,0.18],[0.10*side,0.14],[0.22*side,0.29],[0.18*side,0.06]],0.035,0.006,metal,Vector3(0,0,0.02))
			for x in [-0.13,0.13]:
				for y in [-0.08,0.15]: ball(out,0.012,gold,Vector3(x,y,0.054))
			# Rear forearm straps and handle, visible during inspection.
			for y in [-0.085,0.095]: box(out,Vector3(0.19,0.034,0.015),leather,Vector3(0,y,-0.045))
			shaft(out,0.018,0.13,leather,Vector3(-0.045,0,-0.071))
		"axe","pick":
			# Existing tool slot is back-carried; original exporter uses +Y.
			shaft(out,0.021,0.62,wood,Vector3(0,0.02,0))
			shaft(out,0.025,0.14,leather,Vector3(0,-0.21,0))
			shaft(out,0.034,0.10,edge,Vector3(0,0.29,0))
			if kind=="axe":
				var head: Array=[[-0.035,0.30],[0.085,0.37],[0.19,0.39],[0.22,0.28],[0.17,0.18],[0.06,0.22],[-0.035,0.24]]
				if family=="Dragon": head=[[-0.04,0.32],[0.09,0.40],[0.23,0.45],[0.24,0.30],[0.18,0.16],[0.06,0.23],[-0.04,0.24]]
				plate(out,head,0.038,0.009,metal)
				plate(out,[[0.17,0.18],[0.22,0.28],[0.19,0.39],[0.17,0.36],[0.19,0.28],[0.15,0.20]],0.012,0.002,edge,Vector3(0,0,0.018))
			else:
				plate(out,[[-0.24,0.25],[-0.13,0.34],[0,0.37],[0.14,0.34],[0.23,0.22],[0.08,0.28],[-0.08,0.29]],0.040,0.007,metal)
				plate(out,[[0.05,0.30],[0.13,0.35],[0.23,0.22],[0.13,0.25]],0.021,0.004,edge)
		"staff","resonance":
			shaft(out,0.022,1.10,wood,Vector3(0,0.30,0))
			shaft(out,0.025,0.18,leather,Vector3(0,0,0))
			for y in [0.11,0.72,0.81]: shaft(out,0.032,0.035,gold,Vector3(0,y,0))
			var jewel: Material=mat("#75b5c8" if kind=="staff" else "#a17fc0",0.17,0.24)
			add(out,blade([Vector4(0,0.83,0.001,0.001),Vector4(0,0.94,0.069,0.052),Vector4(0,1.08,0.001,0.001)]),jewel)
			for side in [-1.0,1.0]:
				rod(out,Vector3(0,0.78,0),Vector3(side*0.075,0.88,0),0.012,gold)
				rod(out,Vector3(side*0.075,0.88,0),Vector3(side*0.082,1.04,0),0.010,gold)
			if kind=="resonance":
				var ring:=TorusMesh.new()
				ring.inner_radius=0.091
				ring.outer_radius=0.104
				ring.rings=24
				ring.ring_segments=12
				add(out,ring,gold,Vector3(0,0.96,0),Vector3(PI*0.5,0,0))
	if out.get_surface_count()==0: return null
	if cache.size()>=64: cache.erase(cache.keys()[0])
	cache[key]=out
	return out

static func trophy_mesh(name: String) -> ArrayMesh:
	var kind: String=trophy_kind(name)
	if kind.is_empty(): return null
	if cache.has(name): return cache[name]
	var rare: bool=name.begins_with("Rare ")
	var out:=ArrayMesh.new()
	var brass: Material=mat("#ba9255",0.82,0.37)
	var wood: Material=mat("#755038")
	var steel: Material=mat("#747c85",0.80,0.42)
	var leaf: Material=mat("#55764c",0.05,0.83)
	var clay: Material=mat("#b26e50",0,0.76)
	var dark: Material=mat("#3b3540",0,0.78)
	var violet: Material=mat("#746397",0.20,0.50)
	box(out,Vector3(0.20,0.026,0.14),brass if rare else wood,Vector3(0,0.013,0))
	if rare: ball(out,0.012,mat("#86c6d5",0.1,0.25),Vector3(0,0.02,0.077))
	match kind:
		"Animated coin chest":
			box(out,Vector3(0.15,0.083,0.105),wood,Vector3(0,0.069,0))
			box(out,Vector3(0.158,0.039,0.113),wood,Vector3(0,0.129,0))
			for x in [-0.052,0.052]: box(out,Vector3(0.013,0.12,0.116),brass,Vector3(x,0.088,0))
			box(out,Vector3(0.031,0.029,0.014),brass,Vector3(0,0.095,0.063))
		"Clockwork spider":
			ball(out,0.043,brass,Vector3(0,0.083,-0.012))
			ball(out,0.027,steel,Vector3(0,0.083,0.047))
			for side in [-1.0,1.0]:
				for i in range(4):
					var z: float=-0.047+i*0.028
					var a:=Vector3(side*0.025,0.082,z)
					var b:=Vector3(side*(0.059+0.006*sin(i)),0.105,z)
					var c:=Vector3(side*0.085,0.032,z+0.011)
					rod(out,a,b,0.006,brass)
					rod(out,b,c,0.005,steel)
		"Cursed merchant","Cutpurse":
			var merchant: bool=kind=="Cursed merchant"
			plate(out,[[-0.070,0.030],[0.070,0.030],[0.046,0.105],[0.024,0.115],[-0.024,0.115],[-0.046,0.105]],0.061,0.010,violet if merchant else dark)
			ball(out,0.041,mat("#a3947c"),Vector3(0,0.137,0.008))
			if merchant:
				shaft(out,0.060,0.016,wood,Vector3(0,0.166,0.008))
				shaft(out,0.036,0.041,wood,Vector3(0,0.187,0.008))
			else:
				plate(out,[[-0.043,0.117],[0.043,0.117],[0.035,0.146],[-0.035,0.146]],0.024,0.005,dark,Vector3(0,0,0.040))
				rod(out,Vector3(-0.063,0.037,0.048),Vector3(0.053,0.116,0.048),0.006,steel)
			for x in [-0.014,0.014]: ball(out,0.005,brass,Vector3(x,0.148,0.046))
		"Clay imp","Mossling":
			var moss: bool=kind=="Mossling"
			var body: Material=leaf if moss else clay
			plate(out,[[-0.045,0.033],[0.045,0.033],[0.049,0.083],[0.032,0.12],[-0.032,0.12],[-0.049,0.083]],0.070,0.012,body)
			ball(out,0.043,body,Vector3(0,0.137,0))
			for side in [-1.0,1.0]:
				rod(out,Vector3(side*0.030,0.151,0),Vector3(side*0.055,0.190 if moss else 0.178,0),0.009,body)
				rod(out,Vector3(side*0.035,0.09,0),Vector3(side*0.073,0.043,0),0.012,body)
				ball(out,0.007,brass,Vector3(side*0.016,0.145,0.038))
			if moss:
				for x in [-0.022,0.0,0.022]: ball(out,0.015,leaf,Vector3(x,0.177,0.006))
	if cache.size()>=64: cache.erase(cache.keys()[0])
	cache[name]=out
	return out

static func build(name: String,dye: String="") -> MeshInstance3D:
	var mesh: ArrayMesh=gear_mesh(name,dye) if ITEMS.has(name) else trophy_mesh(name)
	if mesh==null: return null
	var node:=MeshInstance3D.new()
	node.name="EC5_"+name.validate_node_name()
	node.mesh=mesh
	return node
