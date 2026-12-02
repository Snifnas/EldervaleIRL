extends SceneTree
const HF=preload("res://hf1_trees.gd")
func _initialize() -> void:
	call_deferred("_check")
func _check() -> void:
	var bank=HF.new()
	if not bank.available():
		push_error("HF1 missing validated asset bank")
		quit(1)
		return
	for name in ["maple0","maple1","fir","noel"]:
		var mesh: ArrayMesh=bank.source(name)
		if mesh==null or mesh.get_surface_count()!=2:
			push_error("HF1 import failed: "+name)
			quit(1)
			return
	for name in bank.manifest.get("plants",{}):
		if bank.source(name)==null:
			push_error("HF1 required artist mesh import failed: "+str(name))
			quit(1)
			return
	for key in ["grass:0:near","grass:1:near","grass:2:near","flowers:0:near","fern:0:near","bush:0:near"]:
		if not bank.eligible(key) or bank.source(HF.variant(key)+"_far")==null:
			push_error("HF1 required authored LOD missing: "+key)
			quit(1)
			return
	var original:=BoxMesh.new()
	original.size=Vector3(3.0,4.0,3.0)
	var fitted: ArrayMesh=bank.fit("oak:0:near",[original])
	if fitted==null or absf(fitted.get_aabb().size.y-4.0)>0.025 or fitted.get_aabb().size.x>3.37:
		push_error("HF1 fit contract failed")
		quit(1)
		return
	if HF.allowed(9,24,1.0,false,"high") or HF.allowed(2,1,1.0,false,"high") or not HF.allowed(3,24,12.0,false,"balanced"):
		push_error("HF1 instance cap failed")
		quit(1)
		return
	if not HF.allowed(12,32,8.0,false,"balanced",true) or HF.allowed(17,32,8.0,false,"balanced",true) or HF.allowed(12,32,20.0,false,"balanced",true):
		push_error("HF1 plant instance cap failed")
		quit(1)
		return
	print("HF1 imported all available artist assets and verified fit")
	quit(0)
