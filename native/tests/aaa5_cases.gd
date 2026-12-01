extends RefCounted
static func run(model: Node3D) -> String:
	var face: Array=model.get("face_materials")
	var eyes: Array=model.get("blink_materials")
	if face.size()<3 or eyes.is_empty(): return "AAA5 missing separate facial surfaces"
	var types: Dictionary={}
	for mat in face:
		if not mat is ShaderMaterial: return "AAA5 wrong face material"
		types[int(mat.get_shader_parameter("kind"))]=true
		var shape: Vector4=mat.get_shader_parameter("anatomy")
		if not shape.is_finite() or minf(shape.x,minf(shape.y,shape.z))<0.0 or maxf(shape.x,maxf(shape.y,shape.z))>1.0: return "AAA5 invalid anatomical shape"
	if not types.has(1) or not types.has(2) or not types.has(3): return "AAA5 missing skin/eye/brow material"
	model.call("cloth_quality","classic",true)
	for mat in face:
		if float(mat.get_shader_parameter("detail"))!=0.0: return "AAA5 classic detail budget"
	for mat in eyes:
		if float(mat.get_shader_parameter("blink"))!=0.0 or Vector2(mat.get_shader_parameter("gaze"))!=Vector2.ZERO: return "AAA5 reduced motion eye reset"
	model.call("cloth_quality","high",false)
	for mat in face:
		if float(mat.get_shader_parameter("detail"))!=1.0: return "AAA5 detail restoration"
	return ""
