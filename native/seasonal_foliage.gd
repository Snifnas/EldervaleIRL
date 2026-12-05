extends RefCounted
# SE1: continuous art-directed northern Portuguese phenology, independent of weather.
const RULES=preload("res://game_rules.gd")
# month coordinate (Jan=1), pigment, retained canopy, dryness, ground litter.
const KEYS=[
	[1.0,1.0,0.025,1.0,0.65],[2.0,1.0,0.02,1.0,0.35],
	[3.0,0.35,0.08,0.3,0.12],[4.0,0.0,0.62,0.0,0.02],
	[5.0,0.0,1.0,0.0,0.0],[9.0,0.0,1.0,0.0,0.0],
	[10.0,0.62,0.91,0.14,0.12],[11.0,0.95,0.62,0.48,0.60],
	[12.0,1.0,0.24,0.90,1.0],[13.0,1.0,0.025,1.0,0.65]]
static func valid_date(date: String) -> bool:
	var a:=date.split("-")
	if a.size()!=3 or a[0].length()!=4 or a[1].length()!=2 or a[2].length()!=2: return false
	for part in a:
		if not part.is_valid_int(): return false
	var y:=int(a[0])
	var m:=int(a[1])
	var d:=int(a[2])
	return y>=1 and m>=1 and m<=12 and d>=1 and d<=month_days(y,m)

static func month_days(y: int,m: int) -> int:
	if m==2: return 29 if y%4==0 and (y%100!=0 or y%400==0) else 28
	return 30 if m in [4,6,9,11] else 31

static func sample_date(date: String) -> Vector4:
	if not valid_date(date): return Vector4(0,1,0,0)
	var a:=date.split("-")
	var y:=int(a[0])
	var m:=int(a[1])
	var d:=int(a[2])
	var t:=float(m)+float(d-1)/float(month_days(y,m))
	for i in range(KEYS.size()-1):
		var lo: Array=KEYS[i]
		var hi: Array=KEYS[i+1]
		if t<=float(hi[0]):
			var f: float=smoothstep(float(lo[0]),float(hi[0]),t)
			return Vector4(lerpf(lo[1],hi[1],f),lerpf(lo[2],hi[2],f),lerpf(lo[3],hi[3],f),lerpf(lo[4],hi[4],f))
	return Vector4(1,0.025,1,0.65)

static func live_date() -> String:
	return RULES.lisbon_day(int(Time.get_unix_time_from_system()))

