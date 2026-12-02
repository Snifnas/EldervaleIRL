extends RefCounted
const A=preload("res://aaa2_architecture.gd")
static func run() -> String:
	var chunk: Dictionary={"kind":"objects","triangles":30,"aaa2Owners":[["home",2,12],["other",15,12]]}
	var data: Dictionary={"aaa2Owners":{"home":12,"other":12},"chunks":[chunk]}
	if A.valid_spans(data).size()!=2: return "HF2 source ownership"
	var mask: PackedByteArray=A.removal_mask(chunk,{"home":true})
	for i in range(mask.size()):
		if bool(mask[i])!=(i>=2 and i<14): return "HF2 removed unrelated mesh"
	if not A.valid_spans({"aaa2Owners":{"home":12},"chunks":[{"kind":"objects","triangles":30,"aaa2Owners":[["home",2,12],["home",5,12]]}]}).is_empty(): return "HF2 overlapping ownership"
	if not A.valid_spans({"aaa2Owners":{"home":12},"chunks":[{"kind":"objects","triangles":30,"aaa2Owners":[["home",2.5,12]]}]}).is_empty(): return "HF2 fractional ownership"
	if not A.valid_spans({}).is_empty(): return "HF2 absent source ownership"
	var architecture: Node3D=A.new()
	architecture.call("build",architecture,{"rooms":[{"id":"missing"}]}, {}, {})
	var errors: Array=architecture.call("coverage_errors",[{"id":"missing"}])
	var built: Dictionary=architecture.get("buildings")
	var rejected: bool=errors.size()==1 and built.is_empty() and architecture.get_child_count()==0
	architecture.free()
	if not rejected: return "HF2 missing ownership spawned a substitute"
	return ""
