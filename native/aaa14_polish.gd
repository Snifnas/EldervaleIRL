extends RefCounted
# Small material/geometry corrections for the original asset bank. No new
# renderer effects, new texture allocations or gameplay geometry changes.
static func woody_part(key: String,first: bool,color: Array,alpha: float) -> bool:
	var species: String=key.get_slice(":",0)
	if species not in ["oak","pine","birch","willow","tree"] or alpha>0.0 or color.size()<3: return false
	var r: float=float(color[0])
	var g: float=float(color[1])
	var b: float=float(color[2])
	# Brown or grey-brown branches on tree templates only; green opaque
	# crown lobes must never acquire bark. Retain the first neutral trunk.
	return (r>g*1.10 and g>b*0.83) or (first and r>=g*0.87 and b<=r*1.18)

static func smooth_wood(vertices: PackedVector3Array,normals: PackedVector3Array) -> PackedVector3Array:
	if vertices.size()!=normals.size() or vertices.size()>24000: return normals
	var groups: Dictionary={}
	for i in range(vertices.size()):
		var point:=Vector3i((vertices[i]*4096.0).round())
		if not groups.has(point): groups[point]=[]
		groups[point].append(i)
	var result: PackedVector3Array=normals.duplicate()
	for group in groups.values():
		if group.size()<2 or group.size()>32: continue
		for i in group:
			var n: Vector3=normals[i].normalized()
			if n.length_squared()<0.5: continue
			var sum: Vector3=Vector3.ZERO
			for j in group:
				var candidate: Vector3=normals[j].normalized()
				# Preserve end caps, sharp branch junctions and intentionally
				# hard surfaces. Only average existing shallow-angle normals.
				if n.dot(candidate)>0.88: sum+=candidate
			if sum.length_squared()>0.01: result[i]=sum.normalized()
	return result

static func well_height(scale_value: float) -> float:
	# Authored height difference from water (0.18) to cap (0.61);
	# the exporter expands the world horizontally, not the height.
	return 0.43 if scale_value>0.0 else 0.0
