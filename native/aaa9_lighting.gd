extends RefCounted
# Shared quality and illumination policy. Values are art-directed renderer
# multipliers, not claims of measured lux or physically calibrated exposure.
const ORDER=["classic","balanced","high","ultra","cinematic"]
const NAMES={"classic":"Low (Classic)","balanced":"Medium (Balanced)","high":"High","ultra":"Ultra","cinematic":"Cinematic"}
const DESCRIPTION={
	"classic":"Lightweight materials, reduced vegetation, no expensive global illumination or dynamic shadows.",
	"balanced":"Moderate detail and dynamic shadows, reduced render resolution.",
	"high":"Detailed materials and contact occlusion. Experimental effects add premium water, vegetation and indirect lighting on Forward+.",
	"ultra":"High detail and longer shadows. Experimental effects enable SDFGI and richer atmospheric volumes on Forward+.",
	"cinematic":"Maximum visual detail, large shadow atlas and increased render resolution. Most demanding preset."
}
static func description(quality: String,forward: bool) -> String:
	return str(DESCRIPTION.get(quality,DESCRIPTION["high"])) + ("" if forward else " Compatibility renderer: advanced GI, water and fog features unavailable.")

static func budget(quality: String) -> Dictionary:
	match quality:
		"classic": return {"ao_radius":0.65,"ao":0.0,"ssil_radius":0.8,"ssil":0.0,"gi":false,"sky":0.30,"ambient":0.39,"bias":0.060,"normal_bias":0.48,"lamp_shadows":0}
		"balanced": return {"ao_radius":0.65,"ao":0.0,"ssil_radius":0.8,"ssil":0.0,"gi":false,"sky":0.35,"ambient":0.36,"bias":0.040,"normal_bias":0.43,"lamp_shadows":0}
		"ultra": return {"ao_radius":0.62,"ao":1.65,"ssil_radius":2.5,"ssil":0.67,"gi":true,"sky":0.57,"ambient":0.24,"bias":0.023,"normal_bias":0.26,"lamp_shadows":1}
		"cinematic": return {"ao_radius":0.60,"ao":1.75,"ssil_radius":2.8,"ssil":0.72,"gi":true,"sky":0.60,"ambient":0.23,"bias":0.020,"normal_bias":0.23,"lamp_shadows":2}
	return {"ao_radius":0.70,"ao":1.5,"ssil_radius":1.65,"ssil":0.68,"gi":false,"sky":0.49,"ambient":0.32,"bias":0.029,"normal_bias":0.33,"lamp_shadows":1}

static func ambient_energy(quality: String,day: float,cloud: float,inside: bool,forward: bool) -> float:
	if inside: return 0.21 if forward and quality in ["high","ultra","cinematic"] else 0.30
	var tier: Dictionary=budget(quality)
	var base: float=float(tier["ambient"]) if forward else 0.35
	var d: float=clampf(day,0.0,1.0)
	var overcast: float=clampf(cloud,0.0,1.0)
	# Keep playable nights; the sky replaces some uniform fill in higher
	# presets rather than piling both sources on top of indirect bounce.
	return lerpf(0.23,base+0.12+overcast*0.13,d)

static func sun_energy(day: float,cloud: float,elevation: float) -> float:
	return clampf(day,0.0,1.0)*lerpf(2.15,0.69,pow(clampf(cloud,0.0,1.0),1.25))*smoothstep(-2.0,6.0,elevation)

static func sun_radius(cloud: float) -> float:
	return lerpf(0.53,2.1,smoothstep(0.15,0.96,cloud))

static func tree_shadow(quality: String,distance: int,canopy: bool,hero: bool,near_shadow: bool) -> bool:
	if quality=="classic": return false
	if canopy: return distance<=1 or quality in ["ultra","cinematic"]
	if hero and distance==0: return quality in ["high","ultra","cinematic"]
	return distance==0 and near_shadow and quality in ["ultra","cinematic"]
