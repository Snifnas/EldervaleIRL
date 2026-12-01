extends RefCounted
const A=preload("res://aaa2_architecture.gd")
static func run() -> String:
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
