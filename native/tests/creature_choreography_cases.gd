extends RefCounted
const C=preload("res://creature_choreography.gd")
static func run() -> String:
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/combat/manifest.json"))
	if not raw is Dictionary: return "PC8 missing creature manifest"
	for asset in C.MOVES:
		if not raw["models"].has(asset): return "PC8 unknown source asset "+asset
		var clips: Array=raw["models"][asset]["clips"]
		for move in C.MOVES[asset]:
			var found: bool=false
			for wanted in C.MOVES[asset][move]:
				for clip in clips:
					if str(clip).to_lower()==str(wanted).to_lower() or str(clip).to_lower().ends_with("|"+str(wanted).to_lower()): found=true
			if not found: return "PC8 missing source clip "+asset+"/"+move
			var marker: float=C.contact(asset,move)
			if not is_equal_approx(C.wind_cursor(0.0,1.0,marker),marker) or C.wind_cursor(1.0,1.0,marker)!=0.0: return "PC8 contact alignment"
			if not is_equal_approx(C.recovery_cursor(0.63,0.63,marker),marker) or C.recovery_cursor(0.0,0.63,marker)!=1.0: return "PC8 recovery alignment"
	if C.surface("golem")!="stone" or C.surface("knight")!="metal" or C.surface("wolf")!="beast": return "PC7 material classification"
	if C.death_time(3.0,false)>1.25 or C.death_time(0.2,true)<0.65: return "PC8 death duration bounds"
	return ""
