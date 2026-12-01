extends RefCounted
# Exact original browser per-item meshes, compressed individually inside slot packs.
static var cache: Dictionary={}
const PBR=preload("res://pbr_library.gd")
static var finishes: Dictionary={}

static func finish_profile(name: String,design: String) -> Dictionary:
	var lower: String=name.to_lower()
	var metal: bool=design in ["sword","greatsword","dagger","cutlass","scimitar","warhammer","halberd","spear","axe","fullhelm","greathelm","openhelm","kiteshield","kite","towershield","pick","pickaxe","hammer","scythe","circlet","ring","spectacles","mace"] and not ("wooden" in lower or "leather" in lower or "training" in lower)
	var fabric: bool=design in ["hood","cap","toque","strawhat","tricorne","satchel","scarf"]
	var crystal: bool=design=="crystalstaff" or "crystal" in lower
	var warm_metal: bool=metal and ("bronze" in lower or "gold" in lower or "copper" in lower or "brass" in lower or "dragon" in lower)
	var grade: float=0.68 if "iron" in lower or "black" in lower else 0.23 if "steel" in lower or "rune" in lower else 0.45
	var layer: String="iron" if metal else "leather" if "leather" in lower or design=="satchel" else "linen" if fabric else "timber"
	return {"metal":metal,"fabric":fabric,"crystal":crystal,"warm_metal":warm_metal,"layer":layer,"grade":grade}

static func finish(name: String,design: String,dye: String) -> ShaderMaterial:
	var profile: Dictionary=finish_profile(name,design)
	var key: String=str(profile)+":"+dye
	if finishes.has(key): return finishes[key]
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/source_gear_finish.gdshader")
	for flag in ["metal","fabric","crystal","warm_metal"]: mat.set_shader_parameter(flag,profile[flag])
	mat.set_shader_parameter("metal_grade",profile["grade"])
	var tint: Color=Color.WHITE if dye.is_empty() else Color.from_string(dye,Color.WHITE).lerp(Color.WHITE,0.35)
	mat.set_shader_parameter("dye_tint",tint)
	var photos: Dictionary=PBR.get_bundle()
	if not photos.is_empty() and photos["names"].has(profile["layer"]):
		mat.set_shader_parameter("has_photos",true)
		mat.set_shader_parameter("layer",float(photos["names"][profile["layer"]]))
		mat.set_shader_parameter("photo_albedo",photos["textures"][0])
		mat.set_shader_parameter("photo_surface",photos["textures"][2])
	if finishes.size()>=96: finishes.erase(finishes.keys()[0])
	finishes[key]=mat
	return mat
static func smooth_normals(vertices: PackedVector3Array,normals: PackedVector3Array,colors: PackedColorArray) -> PackedVector3Array:
	# The original exporter supplies triangle soup. Weld only the shading
	# across identical quantised positions and pigment, not actual geometry.
	# Preserve hard bevels and material boundaries; cap work on large packs.
	if vertices.size()!=normals.size() or vertices.size()!=colors.size() or vertices.size()>60000: return normals
	var groups: Dictionary={}
	for i in range(vertices.size()):
		var point:=Vector3i((vertices[i]*8192.0).round())
		if not groups.has(point): groups[point]=[]
		groups[point].append(i)
	var result: PackedVector3Array=normals.duplicate()
	for group in groups.values():
		if group.size()<2 or group.size()>32: continue
		for i in group:
			var n: Vector3=normals[i]
			if n.length_squared()<0.5: continue
			var sum: Vector3=Vector3.ZERO
			for j in group:
				# 30 degrees: sharp facets remain sharp, curved surfaces blend.
				if n.dot(normals[j])<0.866: continue
				var a: Color=colors[i]
				var b: Color=colors[j]
				if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>0.035: continue
				sum+=normals[j]
			if sum.length_squared()>0.1: result[i]=sum.normalized()
	return result

static func mesh(name: String,index: Dictionary) -> ArrayMesh:
	if cache.has(name): return cache[name]
	var entry: Variant=index.get(name)
	if not entry is Dictionary: return null
	var slot: String=entry["slot"]
	if slot not in ["weapon","shield","head","neck","ring","tool","ammo"]: return null
	var f:=FileAccess.open("res://data/gear-"+slot+".bin",FileAccess.READ)
	if f==null: return null
	var start: int=int(entry["offset"])
	var length: int=int(entry["length"])
	var count: int=int(entry["count"])
	if count<3 or count%3!=0 or count>300000 or start<0 or length<1 or start+length>f.get_length(): return null
	f.seek(start)
	var bytes: PackedByteArray=f.get_buffer(length).decompress_dynamic(count*9,FileAccess.COMPRESSION_GZIP)
	if bytes.size()!=count*9: return null
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,count,3):
		for j in [0,2,1]:
			var o: int=(i+j)*9
			st.set_color(Color8(bytes[o+6],bytes[o+7],bytes[o+8]))
			st.add_vertex(Vector3(bytes.decode_s16(o),bytes.decode_s16(o+2),bytes.decode_s16(o+4))/8192.0)
	st.generate_normals()
	var result: ArrayMesh=st.commit()
	if result!=null and count<=60000:
		var arrays: Array=result.surface_get_arrays(0)
		arrays[Mesh.ARRAY_NORMAL]=smooth_normals(arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_NORMAL],arrays[Mesh.ARRAY_COLOR])
		var smoothed:=ArrayMesh.new()
		smoothed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result=smoothed
	if cache.size()>=128: cache.erase(cache.keys()[0])
	cache[name]=result
	return result

static func build(name: String,index: Dictionary,dye: String="") -> MeshInstance3D:
	var shape: ArrayMesh=mesh(name,index)
	if shape==null: return null
	var node:=MeshInstance3D.new()
	node.mesh=shape
	node.material_override=finish(name,str(index.get(name,{}).get("design","")),dye)
	return node
