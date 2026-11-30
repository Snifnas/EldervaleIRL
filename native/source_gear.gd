extends RefCounted
# Exact original browser per-item meshes, compressed individually inside slot packs.
static var cache: Dictionary={}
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
	if cache.size()>=128: cache.erase(cache.keys()[0])
	cache[name]=result
	return result

static func build(name: String,index: Dictionary,dye: String="") -> MeshInstance3D:
	var shape: ArrayMesh=mesh(name,index)
	if shape==null: return null
	var node:=MeshInstance3D.new()
	node.mesh=shape
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	var design: String=str(index.get(name,{}).get("design",""))
	var lower: String=name.to_lower()
	var metal: bool=design in ["sword","greatsword","dagger","cutlass","warhammer","halberd","spear","fullhelm","kiteshield","towershield","circlet","ring","spectacles"] and not ("wooden" in lower or "leather" in lower)
	var fabric: bool=design in ["hood","cap","toque","strawhat","tricorne","satchel","scarf"]
	material.roughness=0.42 if metal else 0.88 if fabric else 0.72
	material.metallic=0.52 if metal else 0.0
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	if not dye.is_empty(): material.albedo_color=Color.from_string(dye,Color.WHITE).lerp(Color.WHITE,0.35)
	node.material_override=material
	return node
