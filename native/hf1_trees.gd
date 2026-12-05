extends RefCounted
const FITTED_LODS=preload("res://fitted_mesh_lods.gd")
# Authored vegetation bank. Once a family is installed, all its visible LODs remain authored.
const ROOT="res://assets/hf1/"
const MAX_TRIS: int=18000
const MAX_INSTANCES: int=24
const MAX_GROUP: int=8
const MAX_PLANTS: int=32
const MAX_PLANT_GROUP: int=16
var failed_fits: Dictionary={}
var sources: Dictionary={}
var fitted: Dictionary={}
var failed: Dictionary={}
var manifest: Dictionary={}
var checked: bool=false

static func variant(key: String) -> String:
	var species: String=key.get_slice(":",0)
	if species=="pine": return "noel"
	if species=="oak": return "maple"+str(posmod(int(key.get_slice(":",1)),2))
	if species=="fern": return "fern_02"
	if species in ["bush","shrub"]: return "shrub_04"
	if species=="grass": return ["grass_a","grass_c","grass_d"][posmod(int(key.get_slice(":",1)),3)]
	if species=="flowers": return ["flower_a","flower_b"][posmod(int(key.get_slice(":",1)),2)]
	return ""

static func plant(name: String) -> bool:
	return name.begins_with("fern_") or name.begins_with("shrub_") or name.begins_with("grass_") or name.begins_with("flower_") or name.begins_with("nettle_")

static func allowed(count: int,remaining: int,meters: float,active: bool,quality: String,is_plant: bool=false) -> bool:
	return quality!="classic" and count>0 and count<=(MAX_PLANT_GROUP if is_plant else MAX_GROUP) and count<=remaining and meters<((17.0 if active else 13.0) if is_plant else (26.0 if active else 22.0))

func eligible(key: String) -> bool:
	var name: String=variant(key)
	if name.is_empty() or failed_fits.has(key) or failed.has(name) or not available(): return false
	if plant(name):
		var row: Dictionary=manifest.get("plants",{}).get(name,{})
		return not row.is_empty() and ResourceLoader.exists(ROOT+str(row.get("file",name))+".glb")
	return manifest.get("models",{}).has(name) and ResourceLoader.exists(ROOT+name+".glb")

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
	print("HF1 trees: Maple trees pack by LOLIPOP (https://skfb.ly/p9tGx); Fir tree by Georgeous (https://skfb.ly/pA8TG). CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. Modified from mcfletch/openglcontext-forest. Noel Pine Tree by 3D Error 404 (https://skfb.ly/6XHoJ), CC BY 4.0.")
	return true

func source(name: String) -> ArrayMesh:
	if sources.has(name): return sources[name]
	if failed.has(name) or not available(): return null
	if not manifest.get("models",{}).has(name) and not manifest.get("plants",{}).has(name): return null
	var is_plant: bool=plant(name)
	if is_plant and not manifest.get("plants",{}).has(name): return null
	var file: String=str(manifest.get("plants",{}).get(name,{}).get("file",name)) if is_plant else name
	var packed: PackedScene=load(ROOT+file+".glb") as PackedScene
	if packed==null:
		failed[name]=true
		return null
	var root: Node=packed.instantiate()
	var model: MeshInstance3D=root as MeshInstance3D
	if is_plant:
		model=null
		var target: String=str(manifest["plants"][name]["mesh"])
		for child in root.find_children("*","MeshInstance3D",true,false):
			var candidate: MeshInstance3D=child as MeshInstance3D
			if candidate.mesh!=null and (str(candidate.name)==target or candidate.mesh.resource_name==target):
				model=candidate
				break
	elif model==null:
		var children: Array[Node]=root.find_children("*","MeshInstance3D",true,false)
		if children.size()==1: model=children[0] as MeshInstance3D
	var mesh: ArrayMesh=model.mesh as ArrayMesh if model!=null else null
	var valid: bool=mesh!=null and (mesh.get_surface_count()==1 if is_plant else mesh.get_surface_count()==2 and absf(mesh.get_aabb().size.y-1.0)<0.02)
	if valid:
		var tris: int=0
		for i in range(mesh.get_surface_count()):
			var mat: StandardMaterial3D=mesh.surface_get_material(i) as StandardMaterial3D
			if mat==null or mat.albedo_texture==null: valid=false
			var index_count: int=mesh.surface_get_array_index_len(i)
			tris+=int((index_count if index_count>0 else mesh.surface_get_array_len(i))/3)
		if tris<=0 or tris>(6000 if is_plant else MAX_TRIS): valid=false
	root.free()
	if not valid:
		failed[name]=true
		return null
	sources[name]=mesh
	return mesh

func fit(key: String,original: Array,far: bool=false) -> ArrayMesh:
	var cache_key: String=key+(":artist_far" if far else ":artist_near")
	if fitted.has(cache_key): return fitted[cache_key]
	if failed_fits.has(key): return null
	var name: String=variant(key)
	var is_plant: bool=plant(name)
	if name.is_empty() or original.is_empty():
		failed_fits[key]=true
		return null
	var mesh: ArrayMesh=source(name+"_far") if far and plant(name) else null
	if mesh==null: mesh=source(name)
	if mesh==null: return null
	var bounds: AABB=original[0].get_aabb()
	for part in original: bounds=bounds.merge(part.get_aabb())
	var original_height: float=bounds.size.y
	if original_height<(0.06 if is_plant else 0.3) or original_height>12.0 or bounds.size.x<0.015 or bounds.size.z<0.015:
		failed_fits[key]=true
		return null
	var imported: AABB=mesh.get_aabb()
	if imported.size.y<0.03:
		failed_fits[key]=true
		return null
	# Match the authored height, preserve the original trunk centre and
	# prevent an unusually wide imported crown from obscuring adjacent paths.
	var factor: float=original_height/imported.size.y
	var s:=Vector3(minf(factor,bounds.size.x*1.12/maxf(imported.size.x,0.01)),factor,minf(factor,bounds.size.z*1.12/maxf(imported.size.z,0.01)))
	var anchor:=Vector3(0,imported.position.y,0)
	if is_plant: anchor=Vector3(imported.get_center().x,imported.position.y,imported.get_center().z)
	var surfaces: Array=mesh.get("_surfaces")
	var result:=ArrayMesh.new()
	for i in range(mesh.get_surface_count()):
		var arrays: Array=mesh.surface_get_arrays(i)
		var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for j in range(points.size()):
			points[j]=(points[j]-anchor)*s+Vector3.UP*bounds.position.y
			normals[j]=(normals[j]/s).normalized()
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_TANGENT]=null
		var lods: Dictionary=FITTED_LODS.transformed(surfaces[i],s[s.max_axis_index()])
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
		var imported_mat: StandardMaterial3D=mesh.surface_get_material(i)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://hf1_tree.gdshader")
		mat.set_shader_parameter("diffuse_tex",imported_mat.albedo_texture)
		mat.set_shader_parameter("leaves",is_plant or i==1 or imported_mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or imported_mat.resource_name.to_lower().contains("foliage"))
		mat.set_shader_parameter("tree_height",original_height)
		mat.set_shader_parameter("base_y",bounds.position.y)
		mat.set_shader_parameter("plant",is_plant)
		mat.set_shader_parameter("deciduous",not is_plant and name.begins_with("maple"))
		result.surface_set_material(i,mat)
	fitted[cache_key]=result
	return result

func climate(wind: Vector2,reduce: bool,wet: float,snow: float) -> void:
	for mesh in fitted.values():
		for i in range(mesh.get_surface_count()):
			var mat: ShaderMaterial=mesh.surface_get_material(i)
			mat.set_shader_parameter("wind_vector",wind)
			mat.set_shader_parameter("motion_scale",0.0 if reduce else 1.0)
			mat.set_shader_parameter("wetness",wet)
			mat.set_shader_parameter("snow_cover",snow)
