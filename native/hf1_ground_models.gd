extends RefCounted
# Scan-based object geometry, preserving source materials and mesh transforms.
const ROOT="res://assets/hf1_ground/"
const MAP={"rock":"boulder","pebbles":"stone_set","microstone":"stone_set","stump":"stump","log":"log","root":"root","twig":"bark_debris","moss":"moss","clover":"weed","litter":"leaf","planter":"planter","oak":"oak","birch":"birch","willow":"willow","mushrooms":"mushroom","cone":"cone","crop":"wheat","reed":"reed","hay":"hay","straw":"hay","feather":"feather","shell":"shell","woodpile":"log"}
const NAMES=["boulder","root","log","stump","moss","weed","leaf","bark_debris","stone_set","planter","white_flower","oak","birch","willow","mushroom","cone","wheat","cattail","reed","orchid","hay","feather","quartz","shell","pine_original","pine_sapling"]
const REQUIRED=["boulder","root","log","stump","moss","weed"]
const SPECIES_ROOT="res://assets/hf1_species/"
static var checked: bool=false
static var approved: Dictionary={}
static var color_materials: Dictionary={}
static var meshes: Dictionary={}
static var fits: Dictionary={}
static func load_manifest() -> void:
	if checked: return
	checked=true
	for bank in [ROOT,SPECIES_ROOT]:
		if not FileAccess.file_exists(bank+"manifest.json"): continue
		var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(bank+"manifest.json"))
		if not data is Dictionary or data.get("schema",0)!=1: continue
		if bank==ROOT and data.get("license","")!="CC0-1.0": continue
		if bank==SPECIES_ROOT and data.get("license","") not in ["CC-BY-4.0","mixed-CC"]: continue
		for entry in data.get("models",[]):
			var id: String=str(entry.get("name",""))
			if id not in NAMES or str(entry.get("sha256","")).length()!=64: continue
			if entry.get("quality","")!=("original-1k" if bank==ROOT else "artist-original"): continue
			if bank==SPECIES_ROOT and entry.get("license","CC-BY-4.0") not in ["CC-BY-4.0","CC-BY-SA-4.0"]: continue
			approved[id]=bank
			if bool(entry.get("allow_color_materials",false)): color_materials[id]=true
			if bank==SPECIES_ROOT: print("HF1 "+str(entry.get("license","CC-BY-4.0"))+": "+str(entry.get("author",""))+" "+str(entry.get("source",""))+" "+str(entry.get("original_credit",""))+"; imported and fitted for Eldervale.")

static func _collect(node: Node3D, xf: Transform3D, dest: ArrayMesh) -> void:
	if node is MeshInstance3D:
		var part: MeshInstance3D=node as MeshInstance3D
		if part.mesh is ArrayMesh:
			var source: ArrayMesh=part.mesh as ArrayMesh
			for i in range(source.get_surface_count()):
				if source.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES: continue
				var arrays: Array=source.surface_get_arrays(i)
				var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
				if points.is_empty() or normals.size()!=points.size(): continue
				var normal_xf: Basis=xf.basis.inverse().transposed()
				for j in range(points.size()):
					points[j]=xf*points[j]
					normals[j]=(normal_xf*normals[j]).normalized()
				arrays[Mesh.ARRAY_VERTEX]=points
				arrays[Mesh.ARRAY_NORMAL]=normals
				var tangents: PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
				if tangents.size()==points.size()*4:
					for j in range(points.size()):
						var t: Vector3=(xf.basis*Vector3(tangents[j*4],tangents[j*4+1],tangents[j*4+2])).normalized()
						tangents[j*4]=t.x
						tangents[j*4+1]=t.y
						tangents[j*4+2]=t.z
						if xf.basis.determinant()<0.0: tangents[j*4+3]*=-1.0
					arrays[Mesh.ARRAY_TANGENT]=tangents
				if xf.basis.determinant()<0.0:
					var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
					if indices.is_empty():
						indices.resize(points.size())
						for j in range(points.size()): indices[j]=j
					for j in range(0,indices.size(),3):
						var tmp: int=indices[j+1]
						indices[j+1]=indices[j+2]
						indices[j+2]=tmp
					arrays[Mesh.ARRAY_INDEX]=indices
				dest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				dest.surface_set_material(dest.get_surface_count()-1,part.get_active_material(i))
	for child in node.get_children():
		if child is Node3D:
			var n: Node3D=child as Node3D
			_collect(n,xf*n.transform,dest)

static func source(id: String) -> ArrayMesh:
	load_manifest()
	if meshes.has(id): return meshes[id] as ArrayMesh
	if not approved.has(id): return null
	var path: String=str(approved[id])+id+".glb"
	if not ResourceLoader.exists(path): return null
	var packed: PackedScene=load(path) as PackedScene
	if packed==null: return null
	var node: Node3D=packed.instantiate() as Node3D
	if node==null: return null
	var mesh:=ArrayMesh.new()
	_collect(node,node.transform,mesh)
	node.free()
	if mesh.get_surface_count()==0:
		print("HF1_SOURCE_REJECT no surfaces ",id)
		return null
	var size: Vector3=mesh.get_aabb().size
	if not size.is_finite() or minf(size.x,minf(size.y,size.z))<=0.001:
		print("HF1_SOURCE_REJECT invalid bounds ",id," ",size)
		return null
	for i in range(mesh.get_surface_count()):
		var mat: StandardMaterial3D=mesh.surface_get_material(i) as StandardMaterial3D
		if mat==null:
			print("HF1_SOURCE_REJECT missing material ",id," ",i)
			return null
	var textured: bool=false
	for i in range(mesh.get_surface_count()):
		var mat: StandardMaterial3D=mesh.surface_get_material(i) as StandardMaterial3D
		if mat!=null and mat.albedo_texture!=null: textured=true
	if not textured and not color_materials.has(id):
		print("HF1_SOURCE_REJECT missing texture ",id)
		return null
	meshes[id]=mesh
	return mesh

static func has_living_crown(mesh: ArrayMesh) -> bool:
	var bounds: AABB=mesh.get_aabb()
	var upper_min:=Vector3(INF,INF,INF)
	var upper_max:=Vector3(-INF,-INF,-INF)
	var upper_count: int=0
	for i in range(mesh.get_surface_count()):
		var points: PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for point in points:
			if point.y<bounds.position.y+bounds.size.y*0.48: continue
			upper_min=upper_min.min(point)
			upper_max=upper_max.max(point)
			upper_count+=1
	var span: Vector3=upper_max-upper_min
	return upper_count>100 and minf(span.x,span.z)>bounds.size.y*0.19

static func fit(id: String,target: AABB) -> ArrayMesh:
	var key: String=id+":"+str(target)
	if fits.has(key): return fits[key] as ArrayMesh
	var model: ArrayMesh=source(id)
	if model==null or not target.size.is_finite() or minf(target.size.x,minf(target.size.y,target.size.z))<=0.001: return null
	var box: AABB=model.get_aabb()
	var ratios: Vector3=target.size/box.size
	var factor: float=minf(ratios.x,minf(ratios.y,ratios.z))
	if not is_finite(factor) or factor<=0.0: return null
	var shift: Vector3=target.get_center()-box.get_center()*factor
	shift.y=target.position.y-box.position.y*factor
	var mesh:=ArrayMesh.new()
	for i in range(model.get_surface_count()):
		var arrays: Array=model.surface_get_arrays(i)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for j in range(points.size()): points[j]=points[j]*factor+shift
		arrays[Mesh.ARRAY_VERTEX]=points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(i,model.surface_get_material(i))
	fits[key]=mesh
	return mesh

static func fit_template(key: String,defs: Array) -> ArrayMesh:
	var id: String=str(MAP.get(key.get_slice(":",0),""))
	if id.is_empty() or defs.is_empty(): return null
	var bounds: AABB=defs[0].get_aabb()
	for part in defs: bounds=bounds.merge(part.get_aabb())
	var fitted: ArrayMesh=fit(id,bounds)
	if fitted==null and id=="stone_set": fitted=fit("boulder",bounds)
	if fitted==null and id=="bark_debris": fitted=fit("log",bounds)
	return fitted
