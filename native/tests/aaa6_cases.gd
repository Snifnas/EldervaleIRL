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
	return ""
