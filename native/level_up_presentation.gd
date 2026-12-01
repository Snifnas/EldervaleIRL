extends RefCounted
const MODES=["full","subtle","off"]
const QUALITY=["classic","balanced","high","ultra","cinematic"]
static func mode(value: Variant) -> String:
	return str(value) if value in MODES else "full"
static func quality(requested: String,scale: float,slow_windows: int) -> String:
	var index: int=maxi(0,QUALITY.find(requested))
	if scale<0.82 or slow_windows>=2: index=maxi(0,index-1)
	if scale<0.72 or slow_windows>=4: index=maxi(0,index-1)
	return QUALITY[index]
static func visual(requested: String,reduced: bool) -> String:
	if mode(requested)=="off": return "off"
	if reduced or mode(requested)=="subtle": return "subtle"
	return "full"
