extends RefCounted
# Self-reported external study habit. No third-party data or credentials.
const ID="diagnostic-ritual"
const OWNER="nuninhooo"
const NAME="The Diagnostic Ritual"
const SKILL="Magic"
const XP=30
const MAX_DIAGNOSIS=120
const MILESTONES=[[1,"First Clinical Insight"],[7,"The Inquiring Mind"],[30,"Clinical Scholar"],[90,"The Discerning Healer"],[365,"Keeper of the Clinical Atlas"]]
const D="https://doctordle.org/"
const A="https://next.amboss.com/us/"
const TEXT=preload("res://sublime_habit.gd")

static func valid(v: Variant) -> bool:
	if not v is Dictionary or v.get("puzzleDone")!=true or v.get("reviewDone")!=true: return false
	var dx: Variant=v.get("diagnosis")
	return TEXT.valid_memory(dx) and not str(dx).strip_edges().is_empty()

static func receipt(stamp: String,legacy: Variant=null) -> Dictionary:
	var record: Dictionary={"t":stamp,"minutes":0,"xp":XP,"gp":0,"untimed":true}
	if valid(legacy):
		record["diagnosis"]=str(legacy["diagnosis"]).strip_edges()
		record["puzzleDone"]=true
		record["reviewDone"]=true
	return record

static func valid_receipt(v: Variant) -> bool:
	if not v is Dictionary or v.get("untimed")!=true or v.get("minutes")!=0 or v.get("xp")!=XP or v.get("gp")!=0: return false
	return not (v.has("diagnosis") or v.has("puzzleDone") or v.has("reviewDone")) or valid(v)

static func dates(days: Dictionary) -> Array:
	var result: Array=[]
	for day in days:
		if day is String and not TEXT.receipt_day(day).is_empty() and valid_receipt(days[day]): result.append(day)
	result.sort()
	return result

static func record_milestones(s: Dictionary,days: Dictionary,today: String) -> Array:
	var completed: Array=dates(days)
	var records: Dictionary=s.get("milestones",{}) if s.get("milestones") is Dictionary else {}
	var fresh: Array=[]
	for tier in MILESTONES:
		var n: int=int(tier[0])
		if completed.size()<n: break
		var id: String="habit:"+ID+":"+str(n)
		if records.has(id): continue
		var day: String=str(completed[n-1])
		var stamp: Variant=days[day].get("t")
		if not stamp is String or TEXT.month_index(str(stamp).left(10))<0: stamp=TEXT.receipt_day(day)
		records[id]={"kind":"habitMilestone","name":tier[1],"detail":NAME+" · "+str(n)+" lifetime cases","t":stamp}
		if TEXT.receipt_day(day)==today: fresh.append(tier[1])
	s["milestones"]=records
	return fresh
