extends RefCounted
# Optional artist-model bank. Fail closed to source templates if incomplete.
const ROOT="res://assets/hf1/"
const MAX_TRIS: int=18000
const MAX_INSTANCES: int=24
const MAX_GROUP: int=8
var sources: Dictionary={}
var fitted: Dictionary={}
var failed: Dictionary={}
var manifest: Dictionary={}
var checked: bool=false

static func variant(key: String) -> String:
	var species: String=key.get_slice(":",0)
	if species=="pine": return "fir"
	if species=="oak": return "maple"+str(posmod(int(key.get_slice(":",1)),2))
	return ""

static func allowed(count: int,remaining: int,meters: float,active: bool,quality: String) -> bool:
	return quality!="classic" and count>0 and count<=MAX_GROUP and count<=remaining and meters<(26.0 if active else 22.0)

func available() -> bool:
	if checked: return not manifest.is_empty()
	checked=true
	if not FileAccess.file_exists(ROOT+"manifest.json"): return false
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	if not data is Dictionary or data.get("schema")!=1 or data.get("license")!="CC-BY-4.0": return false
	if data.get("revision")!="c2f13cace6397595146c72a340b08616740c8a64": return false
	for name in ["maple0","maple1","fir"]:
		var row: Dictionary=data.get("models",{}).get(name,{})
		if int(row.get("triangles",0))<1 or int(row.get("triangles",0))>MAX_TRIS or int(row.get("bytes",0))>8*1024*1024: return false
		if not ResourceLoader.exists(ROOT+name+".glb"): return false
	manifest=data
	print("HF1 trees: Maple trees pack by LOLIPOP (https://skfb.ly/p9tGx); Fir tree by Georgeous (https://skfb.ly/pA8TG). CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. Modified from mcfletch/openglcontext-forest.")
	return true

func source(name: String) -> ArrayMesh:
	if sources.has(name): return sources[name]
	if failed.has(name) or not available() or name not in ["maple0","maple1","fir"]: return null
	var packed: PackedScene=load(ROOT+name+".glb") as PackedScene
	if packed==null:
		failed[name]=true
		return null
	var root: Node=packed.instantiate()
	var model: MeshInstance3D=root as MeshInstance3D
	if model==null:
		var children: Array[Node]=root.find_children("*","MeshInstance3D",true,false)
		if children.size()==1: model=children[0] as MeshInstance3D
	var mesh: ArrayMesh=model.mesh as ArrayMesh if model!=null else null
	var valid: bool=mesh!=null and mesh.get_surface_count()==2 and absf(mesh.get_aabb().size.y-1.0)<0.02
	if valid:
		for i in range(2):
			var mat: StandardMaterial3D=mesh.surface_get_material(i) as StandardMaterial3D
			if mat==null or mat.albedo_texture==null: valid=false
	root.free()
	if not valid:
		failed[name]=true
		return null
	sources[name]=mesh
	return mesh

func fit(key: String,original: Array) -> ArrayMesh:
	if fitted.has(key): return fitted[key]
	var name: String=variant(key)
	if name.is_empty() or original.is_empty(): return null
	var mesh: ArrayMesh=source(name)
	if mesh==null: return null
	var bounds: AABB=original[0].get_aabb()
	for part in original: bounds=bounds.merge(part.get_aabb())
	var original_height: float=bounds.size.y
	if original_height<0.3 or original_height>12.0: return null
	var imported: AABB=mesh.get_aabb()
	# Match the authored height, preserve the original trunk centre and
	# prevent an unusually wide imported crown from obscuring adjacent paths.
	var s:=Vector3(minf(original_height,bounds.size.x*1.12/maxf(imported.size.x,0.01)),original_height,minf(original_height,bounds.size.z*1.12/maxf(imported.size.z,0.01)))
	var result:=ArrayMesh.new()
	for i in range(2):
		var arrays: Array=mesh.surface_get_arrays(i)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for j in range(points.size()):
			points[j]=points[j]*s+Vector3.UP*bounds.position.y
			normals[j]=(normals[j]/s).normalized()
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TANGENT]=null
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var imported_mat: StandardMaterial3D=mesh.surface_get_material(i)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://hf1_tree.gdshader")
		mat.set_shader_parameter("diffuse_tex",imported_mat.albedo_texture)
		mat.set_shader_parameter("leaves",i==1)
		mat.set_shader_parameter("tree_height",original_height)
		result.surface_set_material(i,mat)
	fitted[key]=result
	return result

func climate(wind: Vector2,reduce: bool,wet: float,snow: float) -> void:
	for mesh in fitted.values():
		for i in range(mesh.get_surface_count()):
			var mat: ShaderMaterial=mesh.surface_get_material(i)
			mat.set_shader_parameter("wind_vector",wind)
			mat.set_shader_parameter("motion_scale",0.0 if reduce else 1.0)
			mat.set_shader_parameter("wetness",wet)
			mat.set_shader_parameter("snow_cover",snow)
