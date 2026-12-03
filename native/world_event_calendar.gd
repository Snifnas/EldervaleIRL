extends RefCounted
# WE1: UTC, deterministic, bounded, no simulation or reward side effects.
const DAY=86400
const EPOCH=1795996800 # 2026-11-30 00:00 UTC
const END=4102444800 # 2100-01-01 UTC
const HORIZON=14*DAY
const DEFINITIONS=[
	{"id":"roadward_visit","region":"alderwick","name":"The Roadward Visit","kind":"Merchant","offset":0,"period":7,"duration":3,"rumor":"Word of a travelling trader has reached Alderwick."},
	{"id":"roadside_whispers","region":"alderwick","name":"Roadside Whispers","kind":"Incident","offset":3,"period":7,"duration":2,"rumor":"Local travellers have been exchanging unusual stories."},
	{"id":"lantern_gathering","region":"alderwick","name":"The Lantern Gathering","kind":"Festival","offset":7,"period":28,"duration":7,"rumor":"Alderwick is expecting a gathering of lantern keepers."},
	{"id":"distant_lights","region":"alderwick","name":"Distant Lights","kind":"Phenomenon","offset":12,"period":28,"duration":2,"rumor":"A few villagers report lights beyond the road."}
]
static func occurrence(d: Dictionary,index: int) -> Dictionary:
	var start: int=EPOCH+(int(d["offset"])+index*int(d["period"]))*DAY
	var row: Dictionary=d.duplicate(true)
	row["start"]=start
	row["end"]=start+int(d["duration"])*DAY
	row["key"]=str(d["id"])+":"+str(start)
	return row

static func lookup(key: String) -> Dictionary:
	var parts: PackedStringArray=key.split(":")
	if parts.size()!=2 or not parts[1].is_valid_int(): return {}
	var stamp: int=int(parts[1])
	if stamp<EPOCH or stamp>=END: return {}
	for d in DEFINITIONS:
		if d["id"]!=parts[0]: continue
		var delta: int=stamp-EPOCH-int(d["offset"])*DAY
		var period: int=int(d["period"])*DAY
		if delta<0 or delta%period!=0: return {}
		var row: Dictionary=occurrence(d,floori(float(delta)/float(period)))
		return row if row["key"]==key else {}
	return {}

static func phase(row: Dictionary,now: int) -> String:
	if now<int(row["start"]): return "Upcoming"
	if now<int(row["end"]): return "Active"
	return "Ended"

static func calendar(now: int,regions: Array) -> Array:
	var result: Array=[]
	if now<EPOCH or now>=END: return result
	for d in DEFINITIONS:
		if not regions.has(d["region"]): continue
		var step: int=int(d["period"])*DAY
		var base: int=EPOCH+int(d["offset"])*DAY
		var first: int=maxi(0,floori(float(now-HORIZON-base-int(d["duration"])*DAY)/float(step)))
		var last: int=floori(float(now+HORIZON-base)/float(step))
		for i in range(first,last+1):
			var row: Dictionary=occurrence(d,i)
			if row["start"]>=END or row["end"]<=now-HORIZON: continue
			row["phase"]=phase(row,now)
			result.append(row)
	result.sort_custom(func(a: Dictionary,b: Dictionary): return a["start"]<b["start"] if a["start"]!=b["start"] else str(a["key"])<str(b["key"]))
	return result

static func utc(stamp: int) -> String:
	return Time.get_datetime_string_from_unix_time(stamp,true).left(16)+" UTC"
