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
	for name in ["maple0","maple1","fir"]:
		var mesh: ArrayMesh=bank.source(name)
		if mesh==null or mesh.get_surface_count()!=2:
			push_error("HF1 import failed: "+name)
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
	print("HF1 imported all artist trees and verified fit")
	quit(0)
