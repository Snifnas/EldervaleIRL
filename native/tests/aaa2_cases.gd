extends RefCounted
const A=preload("res://aaa2_architecture.gd")
const HF2=preload("res://hf2_architecture_mesh.gd")
static func run() -> String:
	var bevel: ArrayMesh=HF2.chamfer(0.09)
	if bevel==null or bevel.get_surface_count()!=1: return "HF2 mesh missing"
	var arrays: Array=bevel.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	if vertices.size()!=132 or normals.size()!=vertices.size(): return "HF2 chamfer triangle count"
	for i in range(0,vertices.size(),3):
		var n: Vector3=normals[i]
		var cross: Vector3=(vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i])
		if cross.length_squared()<0.00000001 or cross.dot(n)>=0.0: return "HF2 degenerate or reversed face"
		if n.dot(vertices[i])<=0.0: return "HF2 inward face"
	if not bevel.get_aabb().size.is_equal_approx(Vector3.ONE): return "HF2 altered module bounds"
	if HF2.style("player-home")!=0 or HF2.style("cottage:test") not in [1,2]: return "HF2 style identity"
	var holes: Array[Rect2]=A.openings(5.4,true)
	var cells: Array[Rect2]=A.wall_cells(5.4,2.65,holes)
	var area: float=0.0
	for cell in cells:
		area+=cell.get_area()
		for hole in holes:
			if cell.intersects(hole): return "AAA2 blocked opening"
	var missing: float=0.0
	for hole in holes: missing+=hole.get_area()
	if absf(area+missing-5.4*2.65)>0.001: return "AAA2 wall area"
	var chunk: Dictionary={"kind":"objects","triangles":30,"aaa2Owners":[["home",2,12],["other",15,12]]}
	var data: Dictionary={"aaa2Owners":{"home":12,"other":12},"chunks":[chunk]}
	if A.valid_spans(data).size()!=2: return "AAA2 source ownership"
	var mask: PackedByteArray=A.removal_mask(chunk,{"home":true})
	for i in range(mask.size()):
		if bool(mask[i])!=(i>=2 and i<14): return "AAA2 removed unrelated mesh"
	if not A.valid_spans({"aaa2Owners":{"home":12},"chunks":[{"kind":"objects","triangles":30,"aaa2Owners":[["home",2,12],["home",5,12]]}]}).is_empty(): return "AAA2 overlapping ownership"
	if not A.valid_spans({}).is_empty(): return "AAA2 legacy fallback"
	return ""
