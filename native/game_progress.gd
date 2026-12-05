extends RefCounted
# Pure, bounded, sequential self-reported progression. No clock or reward side effects.
const C=preload("res://game_catalog.gd")
const FIELD="nativeGamesV1"
const STORY=preload("res://rdr2_story.gd")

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
	if r.is_empty() or row.size()<5 or row.size()>8 or owner(s).is_empty() or row.get("owner")!=owner(s) or row.get("version")!=r["version"]: return false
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
	for key in row:
		if key not in ["owner","version","accepted_at","archived","completed","checkpoints","review","cosmetics"]: return false
	var points: Variant=row.get("checkpoints",[])
	if not points is Array or points.size()>64: return false
	if id!=C.RDR2 and not points.is_empty(): return false
	var seen: Dictionary={}
	var point_last: String=row["accepted_at"]
	var frontier: int=start+receipts.size()
	for point in points:
		if not point is Dictionary or point.size()!=3 or not point.get("step") is String or not point.get("id") is String or not stamp_ok(point.get("at")): return false
		var ix: int=-1
		for j in range(r["steps"].size()):
			if r["steps"][j]["id"]==point["step"]: ix=j
		if ix<start or ix>frontier or not STORY.has_mission(point["step"],point["id"]): return false
		var key: String=point["step"]+":"+point["id"]
		if seen.has(key) or str(point["at"])<point_last: return false
		var earliest: String=row["accepted_at"] if ix==start else receipts[ix-start-1]["at"]
		if str(point["at"])<earliest or (ix<frontier and str(point["at"])>str(receipts[ix-start]["at"])): return false
		seen[key]=true
		point_last=point["at"]
	if row.has("review"):
		if frontier!=r["steps"].size() or not review_valid(row["review"],last): return false
	if row.has("cosmetics"):
		var prefs: Variant=row["cosmetics"]
		if id!=C.RDR2 or not prefs is Dictionary or prefs.size()>C.COSMETICS.size(): return false
		for key in prefs:
			if not prefs[key] is bool or not earned_row(row,key): return false
	return true

static func review_valid(value: Variant,finished_at: String) -> bool:
	if not value is Dictionary or value.size()!=4: return false
	var rating: Variant=value.get("rating")
	var revision: Variant=value.get("revision")
	var note: Variant=value.get("text")
	return (rating is int or rating is float) and rating>=1 and rating<=10 and rating==floor(rating) and (revision is int or revision is float) and revision>=1 and revision<=1000 and revision==floor(revision) and note is String and note.length()<=2000 and note==note.strip_edges() and stamp_ok(value.get("at")) and str(value["at"])>=finished_at

static func review(s: Dictionary,id: String,rating: Variant,note: Variant,revision: Variant,stamp: String) -> bool:
	if not case_earned(s,id) or not note is String or note.length()>2000: return false
	var row: Dictionary=record(s,id)
	var prior: Dictionary=row.get("review",{})
	var old_revision: int=int(prior.get("revision",0))
	if revision!=old_revision or (not prior.is_empty() and stamp<str(prior["at"])): return false
	var next: Dictionary={"rating":rating,"text":note.strip_edges(),"revision":old_revision+1,"at":stamp}
	if not review_valid(next,row["completed"][-1]["at"]): return false
	row["review"]=next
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
		if id==C.RDR2 and i<count:
			step["story"]=STORY.covered(step["id"])
			step["checkpoints"]=[]
			for point in row.get("checkpoints",[]):
				if point["step"]==step["id"]: step["checkpoints"].append(point.duplicate(true))
		if i==count:
			if id==C.RDR2: step["story"]=STORY.current(step["id"],row.get("checkpoints",[]))
			step["reward"]=C.reward(id,i)
			current=step.duplicate(true)
		steps.append(step)
	return {"ok":true,"id":id,"title":r["title"],"quest":r["quest"],"steps":steps,"current":current,"archived":archived,"covered":count,"total":n,"finished":count==n,"accepted_at":row["accepted_at"],"review":row.get("review",{}).duplicate(true)}

static func completed_count(s: Dictionary,id: String) -> int:
	return record(s,id)["completed"].size() if valid(s,id) else 0

static func case_earned(s: Dictionary,id: String) -> bool:
	if not valid(s,id): return false
	var row: Dictionary=record(s,id)
	return int(row["archived"])+row["completed"].size()==C.route(id)["steps"].size()

static func append(s: Dictionary,id: String,step_id: Variant,stamp: String) -> bool:
	var v: Dictionary=projection(s,id)
	var current: Dictionary=v.get("current",{})
	if current.is_empty() or step_id!=current["id"] or not stamp_ok(stamp): return false
	var row: Dictionary=record(s,id)
	var receipts: Array=row["completed"]
	var last: String=row["accepted_at"] if receipts.is_empty() else receipts[-1]["at"]
	var points: Array=row.get("checkpoints",[])
	if stamp<last or (not points.is_empty() and stamp<str(points[-1]["at"])): return false
	receipts.append({"id":step_id,"at":stamp})
	return true

static func mark(s: Dictionary,id: String,step_id: Variant,marker: Variant,stamp: String) -> bool:
	var v: Dictionary=projection(s,id)
	var current: Dictionary=v.get("current",{})
	if id!=C.RDR2 or current.is_empty() or step_id!=current["id"] or not STORY.has_mission(str(step_id),marker) or not stamp_ok(stamp): return false
	var row: Dictionary=record(s,id)
	var points: Array=row.get("checkpoints",[]).duplicate(true)
	var receipts: Array=row["completed"]
	var last: String=row["accepted_at"] if receipts.is_empty() else receipts[-1]["at"]
	if stamp<last or (not points.is_empty() and stamp<str(points[-1]["at"])): return false
	for point in points:
		if point["step"]==step_id and point["id"]==marker: return false
	points.append({"step":step_id,"id":marker,"at":stamp})
	row["checkpoints"]=points
	return true

static func earned_row(row: Dictionary,cosmetic: Variant) -> bool:
	for def in C.COSMETICS:
		if def["id"]!=cosmetic: continue
		for receipt in row.get("completed",[]):
			if receipt["id"]==def["step"]: return true
	return false

static func cosmetic_toggle(s: Dictionary,id: String,cosmetic: Variant,enabled: Variant) -> bool:
	if id!=C.RDR2 or not enabled is bool or not valid(s,id): return false
	var row: Dictionary=record(s,id)
	if not earned_row(row,cosmetic): return false
	var prefs: Dictionary=row.get("cosmetics",{}).duplicate(true)
	if bool(prefs.get(cosmetic,false))==enabled: return false
	prefs[cosmetic]=enabled
	row["cosmetics"]=prefs
	return true
