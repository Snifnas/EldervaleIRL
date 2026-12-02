extends RefCounted
# Only hash-pinned, explicitly selected original models can enter the game.
# The separate candidate bank is used by the review fixture, never at runtime.
const HF=preload("res://hf_artist_models.gd")
const COLLECT=preload("res://hf1_ground_models.gd")
const ARCH=preload("res://hf2_architecture_assets.gd")
const ROOT="res://assets/hf4_special/"
const CANDIDATES="res://assets/hf4_special_candidates/"
static var selection: Dictionary={}
static var meshes: Dictionary={}
static var loaded: bool=false

static func _load() -> void:
	if loaded: return
	loaded=true
	if not FileAccess.file_exists(ROOT+"manifest.json"): return
	var m: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not m is Dictionary or m.get("schema",0)!=1: return
	for row in m.get("models",[]):
		var id: String=str(row.get("id",""))
		var uid: String=str(row.get("uid",""))
		if id.is_empty() or uid.length()!=32 or row.get("license","")!="CC-BY-4.0" or row.get("reviewed",false)!=true or str(row.get("sha256","")).length()!=64: continue
		selection[id]=row

static func flatten(packed: PackedScene,part: String="") -> ArrayMesh:
	if packed==null: return null
	var root: Node3D=packed.instantiate() as Node3D
	if root==null: return null
	var output:=ArrayMesh.new()
	if part.is_empty(): COLLECT._collect(root,root.transform,output)
	else:
		var selected: Node3D=root.find_child(part,true,false) as Node3D
		if selected!=null: COLLECT._collect(selected,Transform3D.IDENTITY,output)
	root.free()
	if output.get_surface_count()==0 or not HF.valid_box(output.get_aabb()): return null
	var textured: bool=false
	for i in range(output.get_surface_count()):
		var mat: StandardMaterial3D=output.surface_get_material(i) as StandardMaterial3D
		if mat==null: return null
		if mat.albedo_texture!=null: textured=true
	return output if textured else null

static func mesh_for(id: String) -> ArrayMesh:
	_load()
	if meshes.has(id): return meshes[id] as ArrayMesh
	if not selection.has(id): return null
	var row: Dictionary=selection[id]
	var file: String=str(row.get("file",id.replace(":","_")+".glb"))
	if not file.is_valid_filename(): return null
	var path: String=ROOT+file
	if not ResourceLoader.exists(path): return null
	var mesh: ArrayMesh=flatten(load(path) as PackedScene,str(row.get("part","")))
	if mesh!=null: meshes[id]=mesh
	return mesh

static func box(row: Dictionary) -> AABB:
	var a: Array=row.get("anchor",[])
	var s: Array=row.get("size",[])
	if a.size()!=3 or s.size()!=3: return AABB()
	var p:=Vector3(float(a[0]),float(a[1]),float(a[2]))
	var size:=Vector3(float(s[0]),float(s[1]),float(s[2]))
	return AABB(p-Vector3(size.x*0.5,0,size.z*0.5),size)

# Fit to the exact original object's local footprint, floor and rotation.
# No nonuniform scaling for individually authored objects.
static func single(row: Dictionary,mesh: ArrayMesh,min_fit: float=0.82) -> Node3D:
	if mesh==null: return null
	var target: AABB=box(row)
	if not HF.valid_box(target): return null
	var anchor: Vector3=target.get_center()
	anchor.y=target.position.y
	var local:=AABB(Vector3(-target.size.x*0.5,0,-target.size.z*0.5),target.size)
	var best: MeshInstance3D=null
	var score: float=-1.0
	for turn in [0.0,PI*0.5]:
		var part: MeshInstance3D=ARCH.fitted(mesh,local,float(turn),true)
		if part==null: continue
		var b: AABB=part.transform*mesh.get_aabb()
		var ratio: Vector3=b.size/target.size
		var fit: float=minf(ratio.x,minf(ratio.y,ratio.z))
		if fit<min_fit or fit<=score:
			part.free()
			continue
		part.position.y-=b.position.y
		if best!=null: best.free()
		best=part
		score=fit
	if best==null: return null
	var root:=Node3D.new()
	root.position=anchor
	root.rotation.y=-float(row.get("angle",0.0))
	root.add_child(best)
	root.set_meta("hf4_artist_authored",true)
	return root

static func vertical_hit(mesh: ArrayMesh,xf: Transform3D,x: float,z: float,from_y: float,to_y: float) -> Variant:
	var faces: PackedVector3Array=mesh.get_faces()
	var inverse: Transform3D=xf.affine_inverse()
	var a: Vector3=inverse*Vector3(x,from_y,z)
	var b: Vector3=inverse*Vector3(x,to_y,z)
	var top: float=-INF
	for i in range(0,faces.size(),3):
		var p: Variant=Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])
		if p!=null: top=maxf(top,(xf*Vector3(p)).y)
	return top if is_finite(top) else null

# Counter must support the existing authored goods. Probe the actual mesh
# from above the counter but below the canopy; reject holes or wrong heights.
static func stall(row: Dictionary,mesh: ArrayMesh) -> Node3D:
	var root: Node3D=single(row,mesh,0.87)
	if root==null: return null
	var part: MeshInstance3D=root.get_child(0) as MeshInstance3D
	var b: AABB=box(row)
	var level: float=float(row.get("counter",0.0))+float(row.get("base",b.position.y))-b.position.y
	if level<0.35 or level>1.3:
		root.free()
		return null
	for x in [-0.32,0.0,0.32]:
		for z in [-0.20,0.0,0.20]:
			var y: Variant=vertical_hit(mesh,part.transform,float(x)*b.size.x,float(z)*b.size.z,level+0.12,level-0.09)
			if y==null or absf(float(y)-level)>0.055:
				root.free()
				return null
	return root

# A reviewed profile must match the original simulation. Water is technical
# geometry, not an opaque artist material. Do not mask an incompatible basin.
static func water(row: Dictionary,mesh: ArrayMesh,kind: String,profile: Dictionary) -> Node3D:
	if profile.get("compatible_original_water",false)!=true: return null
	var root: Node3D=single(row,mesh,0.90)
	if root==null: return null
	var part: MeshInstance3D=root.get_child(0) as MeshInstance3D
	var b: AABB=box(row)
	var base: float=float(row.get("base",b.position.y))-b.position.y
	var pools: Array=[[0.18,0.50]] if kind=="well" else [[base+0.303,float(row.get("radius",0))*0.80],[base+0.969,0.33]]
	for pool in pools:
		var level: float=float(pool[0])
		var radius: float=float(pool[1])
		if radius<=0.01:
			root.free()
			return null
		for i in range(8):
			var angle: float=TAU*float(i)/8.0
			var x: float=cos(angle)*radius
			var z: float=sin(angle)*radius
			# No source cap/opaque water plane at the simulated surface.
			if vertical_hit(mesh,part.transform,x,z,level+0.045,level-0.025)!=null or vertical_hit(mesh,part.transform,x,z,level-0.025,level-0.45)==null:
				root.free()
				return null
	root.set_meta("hf4_water_compatible",true)
	return root

# Repeat a selected single fence/railing panel along its owned span. Uniform
# scaling and slope rotation, with a seam check; never stretch wood grain.
static func run(row: Dictionary,mesh: ArrayMesh,points: Array=[]) -> Node3D:
	if mesh==null: return null
	var b: AABB=box(row)
	if not HF.valid_box(b): return null
	var n: int=int(row.get("segments",0))
	if n<=0 or n>100: return null
	if row.get("kind")=="fence" and points.size()!=n+1: return null
	var angle: float=float(row.get("angle",0.0))
	var length: float=b.size.x
	var raw: AABB=mesh.get_aabb()
	var turn: float=0.0 if raw.size.x>=raw.size.z else PI*0.5
	var rotated: AABB=Transform3D(Basis(Vector3.UP,turn),Vector3.ZERO)*raw
	var pitch: float=length/float(n)
	var factor: float=pitch/rotated.size.x
	if factor<0.02 or factor>20.0: return null
	if rotated.size.z*factor>b.size.z*1.25 or rotated.size.y*factor<0.58 or rotated.size.y*factor>b.size.y+0.12: return null
	var root:=Node3D.new()
	root.position=b.get_center()
	root.position.y=b.position.y
	root.rotation.y=-angle
	for i in range(n):
		var node:=MeshInstance3D.new()
		node.mesh=mesh
		var first: float=float(points[i]) if points.size()==n+1 else 0.0
		var last: float=float(points[i+1]) if points.size()==n+1 else first
		var slope: float=atan2(last-first,pitch)
		if absf(slope)>0.30:
			root.free()
			return null
		var basis: Basis=Basis(Vector3.FORWARD,-slope)*Basis(Vector3.UP,turn).scaled(Vector3.ONE*factor)
		var bounds: AABB=Transform3D(basis,Vector3.ZERO)*raw
		node.transform=Transform3D(basis,Vector3(-length*0.5+(float(i)+0.5)*pitch-bounds.get_center().x,minf(first,last)-bounds.position.y,-bounds.get_center().z))
		root.add_child(node,true)
	root.set_meta("hf4_artist_authored",true)
	return root

# Reuse an existing original artist-made castle door, with no new asset
# download. The puzzle's three locks and stone surround stay in place.
static func door_leaf(row: Dictionary) -> Node3D:
	var mesh: ArrayMesh=ARCH.source("castle_door","large_castle_door_left")
	if mesh==null: return null
	var b: AABB=box(row)
	if not HF.valid_box(b): return null
	var local:=AABB(Vector3(-b.size.x*0.5,0,-b.size.z*0.5),b.size)
	var part: MeshInstance3D=ARCH.fitted(mesh,local,0.0,true)
	if part==null: return null
	var fit: AABB=part.transform*mesh.get_aabb()
	if fit.size.x<b.size.x*0.85 or fit.size.y<b.size.y*0.85:
		part.free()
		return null
	part.position.y-=fit.position.y
	part.position.z+=local.end.z-fit.end.z
	var root:=Node3D.new()
	root.position=b.get_center()
	root.position.y=b.position.y
	root.rotation.y=-float(row.get("angle",0.0))
	root.add_child(part)
	root.set_meta("hf4_artist_authored",true)
	root.set_meta("hf4_model","castle_door:large_castle_door_left")
	return root

static func build(row: Dictionary) -> Node3D:
	if row.get("kind")=="curiosity_door_leaf": return door_leaf(row)
	_load()
	var kind: String=str(row.get("kind",""))
	var subtype: String=str(row.get("subtype",""))
	var id: String={"well":"well","fountain_shell":"fountain","stall_shell":"stall","fence":"fence","bridge_rail_run":"rail","curiosity_model":subtype}.get(kind,"")
	# Individual curiosity IDs may have distinct approved compositions.
	var exact: String=id+":"+str(row.get("site",""))
	if selection.has(exact): id=exact
	if not selection.has(id): return null
	var profile: Dictionary=selection[id]
	var mesh: ArrayMesh=mesh_for(id)
	var root: Node3D=null
	match kind:
		"well","fountain_shell": root=water(row,mesh,kind,profile)
		"stall_shell": root=stall(row,mesh) if profile.get("empty_structure",false) and profile.get("awning_compatible",false) else null
		"fence","bridge_rail_run": root=run(row,mesh,row.get("ground",[])) if profile.get("single_module",false) else null
		"curiosity_model":
			# Complete identity required: never replace a council of three
			# cats with a single cat, or an archive chest with a closed box.
			if profile.get("complete_assembly",false) and (subtype not in ["clock","orrery","vane","kite"] or profile.get("motion_compatible",false)): root=single(row,mesh)
	if root!=null: root.set_meta("hf4_model",id)
	return root
