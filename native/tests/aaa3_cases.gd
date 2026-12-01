extends RefCounted
const TREES=preload("res://aaa3_trees.gd")
static func run() -> String:
	for species in ["oak","pine"]:
		for variant in range(3):
			var key: String=species+":"+str(variant)+":near"
			var parts: Array=TREES.geometry(key)
			if parts.size()!=2: return "AAA3 missing tree geometry "+key
			var total: int=0
			for mesh in parts:
				if not mesh is ArrayMesh or mesh.get_surface_count()!=1: return "AAA3 invalid surface "+key
				var bounds: AABB=mesh.get_aabb()
				if not bounds.size.is_finite() or not bounds.position.is_finite() or bounds.size.y<1.0 or bounds.size.y>5.0: return "AAA3 tree scale "+key
				var arrays: Array=mesh.surface_get_arrays(0)
				if arrays[Mesh.ARRAY_NORMAL].size()!=arrays[Mesh.ARRAY_VERTEX].size() or arrays[Mesh.ARRAY_TEX_UV].size()!=arrays[Mesh.ARRAY_VERTEX].size(): return "AAA3 missing normals or UVs"
				total+=mesh.surface_get_array_len(0)/3
			if total<2000 or total>TREES.LIMIT: return "AAA3 triangle budget "+key
			if TREES.geometry(key)[0]!=parts[0]: return "AAA3 mesh cache"
	if not TREES.lod("oak:0:near","high",5.0,false) or TREES.lod("oak:0:near","balanced",5.0,false) or TREES.lod("pine:1:near","ultra",40.0,true): return "AAA3 quality/distance LOD"
	if TREES.eligible("grass:0:near") or TREES.eligible("oak:6:near"): return "AAA3 source compatibility"
	return ""
