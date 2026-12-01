extends RefCounted
const A=preload("res://aaa8_atmosphere.gd")
static func run() -> String:
	for period in [4,8,16]:
		var p:=Vector3(0.27,0.81,0.14)
		var v: float=A.periodic_noise(p,period,11)
		if v<0 or v>1 or absf(v-A.periodic_noise(p+Vector3.ONE,period,11))>0.00001: return "AAA8 periodic cloud noise"
	var texture: ImageTexture3D=A.texture()
	if texture==null or texture.get_width()!=32 or texture.get_depth()!=32 or A.texture()!=texture: return "AAA8 cloud texture cache"
	if A.smoke_budget("classic")!=0 or A.smoke_budget("cinematic")!=4: return "AAA8 smoke budget"
	if A.mist_density("fog",0.0,1.0,"high",false)<=0.0 or A.mist_density("fog",0.0,1.0,"ultra",true)!=0.0 or A.mist_density("clear",0.0,1.0,"ultra",false)!=0.0: return "AAA8 mist weather contract"
	return ""
