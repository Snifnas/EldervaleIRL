extends RefCounted
## AE13: bounded, fail-closed data contracts. JSON is content, never code.
const RESIDENTS="res://data/ae_residents.json"
const DISCOVERIES="res://data/ae_discoveries.json"
const MAX_RESIDENTS: int=48
const MAX_DISCOVERIES: int=32
const WEST:=Rect2(-191.625,-98,93.625,196)
const THREADS=["shelter","boundaries","stewards","alignment"]
const PROP_IDS=["FrontierHearth","FrontierWall","FrontierGate","Crate","Barrel","Bench_1"]
static var resident_cache: Dictionary={}
static var discovery_cache: Dictionary={}

static func _read(path: String) -> Dictionary:
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	return raw if raw is Dictionary else {}

static func _text(value: Variant,max_length: int) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length()<=max_length

static func _id(value: Variant,prefix: String) -> bool:
	if not _text(value,80) or not value.begins_with(prefix): return false
	var tail: String=value.substr(prefix.length())
	if tail.is_empty(): return false
	for c in tail:
		if c not in "abcdefghijklmnopqrstuvwxyz0123456789_": return false
	return true

static func _number(value: Variant,lo: float,hi: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=lo and float(value)<=hi

static func normalize_residents(raw: Dictionary) -> Dictionary:
	var errors: Array[String]=[]
	var rows: Array=[]
	var seen: Dictionary={}
	var plots: Dictionary={}
	var input: Variant=raw.get("residents")
	if raw.get("schema")!=1 or raw.get("sector")!="western_annex" or not input is Array or input.is_empty() or input.size()>MAX_RESIDENTS:
		return {"rows":[],"errors":["invalid residents header/count"]}
	for item in input:
		if not item is Dictionary:
			errors.append("resident must be object")
			continue
		var id: Variant=item.get("id")
		var plot: Variant=item.get("plot")
		var color: Variant=item.get("color")
		if not _id(id,"ae9:") or seen.has(id) or not _id(plot,"") or plots.has(plot) or not _text(item.get("name"),80) or not _text(item.get("role"),100) or not _text(item.get("intro"),800) or not color is String or color.length()!=7 or not color.begins_with("#") or not Color.html_is_valid(color):
			errors.append("invalid or duplicate resident: "+str(id))
			continue
		seen[id]=true
		plots[plot]=true
		rows.append({"id":id,"plot":plot,"name":item.name,"role":item.role,"intro":item.intro,"color":color})
	return {"rows":rows if errors.is_empty() else [],"errors":errors}

static func normalize_discoveries(raw: Dictionary,residents: Array) -> Dictionary:
	var errors: Array[String]=[]
	var rows: Array=[]
	var seen: Dictionary={}
	var input: Variant=raw.get("sites")
	var hints: Variant=raw.get("hints")
	if raw.get("schema")!=1 or raw.get("sector")!="western_annex" or not input is Array or input.is_empty() or input.size()>MAX_DISCOVERIES or not hints is Dictionary:
		return {"rows":[],"hints":{},"errors":["invalid discovery header/count"]}
	for item in input:
		if not item is Dictionary:
			errors.append("discovery must be object")
			continue
		var id: Variant=item.get("id")
		var anchor: Variant=item.get("anchor")
		var props: Variant=item.get("props")
		if not _id(id,"ae10:") or seen.has(id) or item.get("thread") not in THREADS or not _text(item.get("name"),100) or not _text(item.get("hint"),400) or not _text(item.get("detail"),1600) or not _number(item.get("radius"),2.0,12.0) or not anchor is Array or anchor.size()!=2 or not _number(anchor[0],WEST.position.x,WEST.end.x) or not _number(anchor[1],WEST.position.y,WEST.end.y) or not props is Array or props.size()!=2:
			errors.append("invalid or duplicate discovery: "+str(id))
			continue
		var p:=Vector2(float(anchor[0]),float(anchor[1]))
		if not WEST.grow(-float(item.radius)).has_point(p):
			errors.append("discovery survey exceeds annex: "+str(id))
			continue
		var valid: bool=true
		for prop in props:
			if not prop is Array or prop.size()!=2 or prop[0] not in PROP_IDS or not _number(prop[1],0.25,3.0): valid=false
		if not valid:
			errors.append("invalid artist prop: "+str(id))
			continue
		seen[id]=true
		var row: Dictionary=item.duplicate(true)
		row.anchor=p
		rows.append(row)
	var people: Dictionary={}
	for row in residents: people[row.id]=true
	for id in hints:
		if not people.has(id) or not seen.has(hints[id]): errors.append("invalid hint relationship: "+str(id))
	return {"rows":rows if errors.is_empty() else [],"hints":hints.duplicate() if errors.is_empty() else {},"errors":errors}

static func residents() -> Dictionary:
	if resident_cache.is_empty(): resident_cache=normalize_residents(_read(RESIDENTS))
	return resident_cache.duplicate(true)

static func discoveries() -> Dictionary:
	if discovery_cache.is_empty(): discovery_cache=normalize_discoveries(_read(DISCOVERIES),residents().rows)
	return discovery_cache.duplicate(true)

static func resident_count() -> int:
	return residents().rows.size()

static func discovery_count() -> int:
	return discoveries().rows.size()
