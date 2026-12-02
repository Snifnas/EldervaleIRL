extends RefCounted
const A=preload("res://aaa14_polish.gd")
static func run() -> String:
	if not A.woody_part("oak:1",true,[0.2,0.2,0.2],0.0) or not A.woody_part("pine:1",false,[0.24,0.14,0.07],0.0): return "AAA14 trunk/branch classification"
	if A.woody_part("oak:1",false,[0.10,0.28,0.06],0.0) or A.woody_part("oak:1",true,[0.3,0.12,0.06],0.4) or A.woody_part("rock:1",true,[0.2,0.1,0.05],0.0): return "AAA14 foliage/material boundaries"
	var p:=PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
	var n:=PackedVector3Array([Vector3.UP,Vector3(0,0.98,0.2).normalized(),Vector3.RIGHT])
	var smooth: PackedVector3Array=A.smooth_wood(p,n)
	if smooth[0].distance_to(smooth[1])>0.001 or smooth[0].distance_to(n[0])<0.03 or smooth[2]!=n[2]: return "AAA14 shallow-angle normal blending"
	if A.smooth_wood(p,PackedVector3Array()).size()!=0: return "AAA14 malformed geometry fallback"
	return ""
