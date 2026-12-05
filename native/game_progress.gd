extends RefCounted
# Pure, bounded, sequential self-reported progression. No clock or reward side effects.
const C=preload("res://game_catalog.gd")
const FIELD="nativeGamesV1"

static func owner(s: Dictionary) -> String:
	return str(s.get("name","")).strip_edges().to_lower()

static func stamp_ok(value: Variant) -> bool:
	return value is String and value.length()==24 and value.ends_with("Z") and value.substr(10,1)=="T" and value.substr(19,1)=="."

static func archive_ok(value: Variant,n: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floor(float(value)) and value>=0 and value<n

static func fresh(id: String,who: String,archived: Variant,stamp: String) -> Dictionary:
	var r: Dictionary=C.route(id)
	if r.is_empty() or who.is_empty() or not archive_ok(archived,r["steps"].size()) or not stamp_ok(stamp): return {}
	return {"owner":who,"version":r["version"],"accepted_at":stamp,"archived":int(archived),"completed":[]}

static func record(s: Dictionary,id: String) -> Dictionary:
	var field: Variant=s.get(FIELD,{})
	if not field is Dictionary: return {}
	var row: Variant=field.get(id,{})
	return row if row is Dictionary else {}

static func valid(s: Dictionary,id: String) -> bool:
	var r: Dictionary=C.route(id)
	var row: Dictionary=record(s,id)
	if r.is_empty() or row.size()!=5 or owner(s).is_empty() or row.get("owner")!=owner(s) or row.get("version")!=r["version"]: return false
	if not stamp_ok(row.get("accepted_at")) or not archive_ok(row.get("archived"),r["steps"].size()) or not row.get("completed") is Array: return false
	var start: int=int(row["archived"])
	var receipts: Array=row["completed"]
	if receipts.size()>r["steps"].size()-start: return false
	var last: String=row["accepted_at"]
	for i in range(receipts.size()):
		var rec: Variant=receipts[i]
		if not rec is Dictionary or rec.size()!=2 or rec.get("id")!=r["steps"][start+i]["id"] or not stamp_ok(rec.get("at")): return false
		if str(rec["at"])<last: return false
		last=rec["at"]
	return true

static func projection(s: Dictionary,id: String) -> Dictionary:
	if not valid(s,id): return {"ok":false}
	var r: Dictionary=C.route(id)
	var row: Dictionary=record(s,id)
	var archived: int=int(row["archived"])
	var count: int=archived+row["completed"].size()
	var n: int=r["steps"].size()
	var steps: Array=[]
	var current: Dictionary={}
	for i in range(n):
		if i>count:
			steps.append({"status":"locked"})
			continue
		var step: Dictionary={"id":r["steps"][i]["id"],"label":r["steps"][i]["label"],"status":"archived" if i<archived else ("completed" if i<count else "current")}
		if i>=archived and i<count: step["at"]=row["completed"][i-archived]["at"]
		if i==count:
			step["reward"]=C.reward(id,i)
			current=step.duplicate(true)
		steps.append(step)
	return {"ok":true,"id":id,"title":r["title"],"quest":r["quest"],"steps":steps,"current":current,"archived":archived,"covered":count,"total":n,"finished":count==n,"accepted_at":row["accepted_at"]}

static func case_earned(s: Dictionary,id: String) -> bool:
	return bool(projection(s,id).get("finished",false))

static func append(s: Dictionary,id: String,step_id: Variant,stamp: String) -> bool:
	var v: Dictionary=projection(s,id)
	var current: Dictionary=v.get("current",{})
	if current.is_empty() or step_id!=current["id"] or not stamp_ok(stamp): return false
	var row: Dictionary=record(s,id)
	var receipts: Array=row["completed"]
	var last: String=row["accepted_at"] if receipts.is_empty() else receipts[-1]["at"]
	if stamp<last: return false
	receipts.append({"id":step_id,"at":stamp})
	return true
