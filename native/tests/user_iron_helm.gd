extends SceneTree
const HELM=preload("res://user_iron_helm.gd")
func _initialize() -> void:
	var face:=AABB(Vector3(-0.08,-0.09,-0.07),Vector3(0.16,0.18,0.14))
	var shell:=AABB(Vector3(-0.11,-0.13,-0.12),Vector3(0.22,0.27,0.24))
	assert(HELM.fit_bounds(shell,face))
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
	assert(HELM.build(HELM.ITEM,face,"#ff0000")==null)
	print("USER_IRON_HELM_GATE_OK")
	quit()
