extends SceneTree
const HELM=preload("res://user_iron_helm.gd")
func _initialize() -> void:
	var face:=AABB(Vector3(-0.08,-0.09,-0.07),Vector3(0.16,0.18,0.14))
	var shell:=AABB(Vector3(-0.11,-0.13,-0.12),Vector3(0.22,0.27,0.24))
	assert(HELM.fit_bounds(shell,face))
	var attachment: Transform3D=HELM.fitted_attachment(Vector3(0,1.66,0))
	assert(attachment.basis.get_scale().is_equal_approx(Vector3(0.86,0.93,0.90)))
	assert(attachment.origin.is_equal_approx(Vector3(0,1.664,0)))
	assert(not HELM.fit_bounds(AABB(Vector3(-0.39,-0.49,-0.36),Vector3(0.78,0.98,0.72)),face))
	assert(not HELM.fit_bounds(AABB(Vector3(1,1,1),shell.size),face))
	assert(not HELM.approved({}))
	var entry: Dictionary={"schema":1,"status":"approved","item":HELM.ITEM,"rig":"legacy-modular","source_sha256":HELM.SOURCE_SHA,"asset_sha256":"a".repeat(64),"triangles":20000}
	assert(HELM.approved(entry))
	entry["triangles"]=4957874
	assert(not HELM.approved(entry))
	entry["triangles"]=20000
	entry["rig"]="tripo"
	assert(not HELM.approved(entry))
	assert(HELM.build("Rune full helm",face)==null)
	var legacy_face:=AABB(Vector3(-0.24366571,1.51504135,-0.13114609),Vector3(0.48733139,0.29528368,0.24631520))
	assert(HELM.fit_bounds(AABB(Vector3(-0.11954,-0.11986,-0.11885),Vector3(0.23896,0.28424,0.25976)),legacy_face))
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(HELM.MANIFEST))
	if HELM.approved(raw):
		var actual: Node3D=HELM.build(HELM.ITEM,legacy_face)
		assert(actual!=null and actual.name=="UserIronFullHelm")
		var colored: Node3D=HELM.build(HELM.ITEM,legacy_face,"#ff0000")
		assert(colored!=null)
		var plain_part: MeshInstance3D=actual.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		var dyed_part: MeshInstance3D=colored.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		assert(plain_part.get_active_material(0)!=dyed_part.get_active_material(0))
		assert((plain_part.get_active_material(0) as StandardMaterial3D).albedo_texture==(dyed_part.get_active_material(0) as StandardMaterial3D).albedo_texture)
		actual.free()
		colored.free()
	print("USER_IRON_HELM_GATE_OK")
	quit()
