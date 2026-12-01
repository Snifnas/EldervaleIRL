extends RefCounted
const FIT=preload("res://fitted_gear.gd")
const SOURCE=preload("res://source_gear.gd")
static func run() -> String:
	if FIT.classify({},"body","Iron platebody")!="plate" or FIT.classify({"design":"brigandine"},"body","Sentinel armour")!="brigandine": return "AAA6 armour construction"
	if FIT.construction("plate")!=2 or FIT.construction("brigandine")!=1 or FIT.construction("glove")!=3: return "AAA6 material families"
	var peak: float=FIT.armour_relief(Vector3(0,1.22,0.13),"plate")
	if peak<0.003 or peak>0.0061: return "AAA6 plate relief budget"
	for point in [Vector3(0,1.5,0.13),Vector3(0.21,1.22,0.13),Vector3(0,1.22,-0.12),Vector3(0,0.96,0.13)]:
		if absf(FIT.armour_relief(point,"plate"))>0.00001: return "AAA6 relief at exposed seam"
	if FIT.armour_relief(Vector3(0,1.22,0.13),"coat")!=0.0: return "AAA6 displaced cloth"
	if not SOURCE.finish_profile("Iron pickaxe","pick")["metal"] or not SOURCE.finish_profile("Iron kiteshield","kite")["metal"]: return "AAA6 source material classification"
	if float(SOURCE.finish_profile("Steel sword","sword")["grade"])>=float(SOURCE.finish_profile("Iron sword","sword")["grade"]): return "AAA6 metal grade differentiation"
	var a: ShaderMaterial=SOURCE.finish("Steel sword","sword","")
	if a!=SOURCE.finish("Steel sword","sword","") or a==SOURCE.finish("Iron sword","sword",""): return "AAA6 finish cache"
	var points:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
	var normals:=PackedVector3Array([Vector3.UP,Vector3(0,0.98,0.20).normalized(),Vector3.RIGHT,Vector3.UP])
	var colors:=PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.BLACK])
	var smoothed: PackedVector3Array=SOURCE.smooth_normals(points,normals,colors)
	if smoothed[0].distance_to(normals[0])<0.03 or smoothed[0].distance_to(smoothed[1])>0.001: return "AAA6 curved normal smoothing"
	if smoothed[2]!=normals[2] or smoothed[3]!=normals[3]: return "AAA6 hard edge or pigment boundary lost"
	var rest: PackedFloat32Array=FIT.rest_channel(PackedVector3Array([Vector3(-0.2,1.3,0.1),Vector3(0.3,0.4,-0.5)]))
	if rest.size()!=6 or absf(rest[0]+0.2)>0.00001 or absf(rest[1]-1.3)>0.00001 or absf(rest[5]+0.5)>0.00001: return "Stability: armour rest coordinate packing"
	var fixture:=ArrayMesh.new()
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array([Vector3(-0.06,1.12,0.12),Vector3(0.06,1.12,0.12),Vector3(0,1.35,0.12)])
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.UP])
	arrays[Mesh.ARRAY_BONES]=PackedInt32Array([0,1,0,0,0,1,0,0,0,1,0,0])
	arrays[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array([0.75,0.25,0,0,0.75,0.25,0,0,0.75,0.25,0,0])
	arrays[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2])
	fixture.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node:=MeshInstance3D.new()
	node.mesh=fixture
	if not FIT.apply(node,"plate",{},Color.GRAY,"Iron platebody"):
		node.free()
		return "Stability: fitted armour fixture failed"
	var baked: Array=node.mesh.surface_get_arrays(0)
	var material: ShaderMaterial=node.mesh.surface_get_material(0) as ShaderMaterial
	var valid: bool=material!=null and bool(material.get_shader_parameter("has_rest")) and baked[Mesh.ARRAY_CUSTOM0]==FIT.rest_channel(vertices) and baked[Mesh.ARRAY_BONES]==arrays[Mesh.ARRAY_BONES] and baked[Mesh.ARRAY_INDEX]==arrays[Mesh.ARRAY_INDEX]
	node.free()
	if not valid: return "Stability: immutable armour attributes or skin indices changed"
	return ""
