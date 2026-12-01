extends RefCounted
const FX=preload("res://level_up_fireworks.gd")

static func run() -> String:
	for profile in ["classic","balanced","high","ultra","cinematic"]:
		var outdoor: Dictionary=FX.plan(profile,false,false,0.0)
		var indoor: Dictionary=FX.plan(profile,true,false,0.0)
		var reduced: Dictionary=FX.plan(profile,false,true,0.0)
		if int(outdoor["rockets"])>3 or int(outdoor["budget"])>430 or int(outdoor["budget"])<=0: return "LV2 outdoor budget"
		if int(indoor["budget"])>=int(outdoor["budget"]) and profile!="classic": return "LV2 indoor budget"
		if float(outdoor["duration"])<7.0 or float(outdoor["duration"])<FX.BURST_AT[int(outdoor["rockets"])-1]+3.2: return "extended celebration tail"
		if reduced["rockets"]!=0 or reduced["budget"]!=0 or reduced["light"]!=0.0: return "LV2 reduced-motion budget"
		if float(FX.plan(profile,false,false,1.0)["light"])>=float(outdoor["light"]): return "LV2 day/night light scaling"
		for i in range(int(outdoor["rockets"])):
			var points: Array[Vector3]=FX.rocket_points(i,false)
			if FX.rocket_position(i,false,0.0).distance_to(points[0])>0.001 or FX.rocket_position(i,false,1.0).distance_to(points[1])>0.001: return "LV2 trajectory endpoints"
			for step in range(11):
				var t: float=float(step)/10.0
				var p: Vector3=FX.rocket_position(i,true,t)
				if not p.is_finite() or p.y>1.65 or Vector2(p.x,p.z).length()>0.60: return "LV2 indoor rocket bounds"
	return ""
