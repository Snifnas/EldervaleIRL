extends RefCounted
# FA10: spatial systems need a physical footprint, not one row per quest.
# Preserve first occurrence and exact geometry; never remove quest records.
# Geometry consumers already convert positions to Vector2.
static func shape(row: Dictionary) -> Array:
	return [float(row.get("w",0.0)),float(row.get("d",0.0)),float(row.get("r",0.0)),row.has("r"),row.has("w") and row.has("d"),row.has("gate") and row.has("rare")]

static func unique(rows: Array,placed_only: bool=true) -> Array:
	var result: Array=[]
	var seen: Dictionary={}
	for row in rows:
		if not row is Dictionary or not row.has("x") or not row.has("z"): continue
		if placed_only and not row.get("placed",true): continue
		var point:=Vector2(float(row["x"]),float(row["z"]))
		if not point.is_finite(): continue
		var footprint: Array=shape(row)
		if not seen.has(point): seen[point]=[]
		if footprint in seen[point]: continue
		seen[point].append(footprint)
		result.append(row)
	return result
