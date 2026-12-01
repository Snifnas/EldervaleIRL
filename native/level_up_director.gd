extends RefCounted
# LV1: presentation-only, transaction-scoped level transitions.
# Never connect to generic snapshot refresh or derive events from chat messages.
# Subscribers (LV2+) receive one batch per accepted local transaction.
signal levels_earned(events: Array[Dictionary])
const RULES=preload("res://game_rules.gd")
const HISTORY_LIMIT: int=256
var _seen: Dictionary={}
var _order: Array[String]=[]

static func _valid_xp(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and float(value)<=200000000.0

static func _milestones(from_level: int,to_level: int) -> Array[int]:
	var out: Array[int]=[]
	for lv in range(from_level+1,to_level+1):
		if lv==99 or lv in [25,50,75] or lv%10==0 or lv>=90:
			out.append(lv)
	return out

static func _tier(milestones: Array[int]) -> String:
	if 99 in milestones: return "mastery"
	if 90 in milestones or (not milestones.is_empty() and milestones[-1]>=90): return "elite"
	for lv in milestones:
		if lv in [25,50,75]: return "major"
	return "milestone" if not milestones.is_empty() else "normal"

# Pure calculation. A multi-level jump produces one event, with all crossed
# milestones; a multi-skill grant produces one event per skill in catalogue order.
static func transitions(before: Dictionary,after: Dictionary,skills: Array) -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	var old_xp: Variant=before.get("xp")
	var new_xp: Variant=after.get("xp")
	if not old_xp is Dictionary or not new_xp is Dictionary: return out
	var visited: Dictionary={}
	for raw_skill in skills:
		if not raw_skill is String or raw_skill.is_empty() or visited.has(raw_skill): continue
		var skill: String=raw_skill
		visited[skill]=true
		var a: Variant=old_xp.get(skill)
		var b: Variant=new_xp.get(skill)
		if not _valid_xp(a) or not _valid_xp(b) or float(b)<=float(a): continue
		var from_level: int=RULES.level(float(a))
		var to_level: int=RULES.level(float(b))
		if to_level<=from_level: continue
		var crossed: Array[int]=_milestones(from_level,to_level)
		var floor_xp: int=RULES.threshold(to_level)
		var next_xp: int=RULES.threshold(to_level+1) if to_level<99 else floor_xp
		var progress: float=1.0 if to_level==99 else clampf((float(b)-floor_xp)/float(next_xp-floor_xp),0.0,1.0)
		var cape: String=skill+" cape"
		var old_inventory: Dictionary=before.get("inventory",{}) if before.get("inventory") is Dictionary else {}
		var new_inventory: Dictionary=after.get("inventory",{}) if after.get("inventory") is Dictionary else {}
		var earned_cape: String=cape if to_level==99 and not old_inventory.get(cape,0) and new_inventory.get(cape,0) else ""
		out.append({"skill":skill,"from_level":from_level,"to_level":to_level,"levels_gained":to_level-from_level,
			"xp_before":float(a),"xp_after":float(b),"xp_gained":float(b)-float(a),
			"level_floor_xp":floor_xp,"next_level_xp":next_xp,"next_level_progress":progress,
			"milestones":crossed,"tier":_tier(crossed),"earned_cape":earned_cape})
	return out

# Call only after a locally initiated mutation was applied. Cloud callers must
# first verify the returned confirmed snapshot belongs to their candidate.
# Ordinary login, remote refresh, recovery and combat rehearsal never call this.
func accept(before: Dictionary,after: Dictionary,skills: Array,status: String,source: String,catalog: Dictionary={}) -> Array[Dictionary]:
	var empty: Array[Dictionary]=[]
	if status not in ["confirmed","already_applied","practice"] or source.is_empty(): return empty
	var practice: bool=status=="practice"
	if bool(before.get("practice",false))!=practice or bool(after.get("practice",false))!=practice: return empty
	var previous: Variant=before.get("state")
	var current: Variant=after.get("state")
	if not previous is Dictionary or not current is Dictionary: return empty
	var name: String=str(previous.get("name",""))
	if name.is_empty() or current.get("name")!=name or before.get("username")!=name or after.get("username")!=name: return empty
	var old_revision: String=str(before.get("revision",""))
	var revision: String=str(after.get("revision",""))
	if old_revision.is_empty() or revision.is_empty() or old_revision==revision: return empty
	# Practice revisions are local counters; cloud revisions are server timestamps.
	var key: String=JSON.stringify([name,practice,revision])
	if _seen.has(key): return empty
	_seen[key]=true
	_order.append(key)
	if _order.size()>HISTORY_LIMIT:
		_seen.erase(_order.pop_front())
	var events: Array[Dictionary]=transitions(previous,current,skills)
	# Region labels come only from confirmed newly recorded unlocks; never
	# infer an equipment grant merely because its level threshold was met.
	if not events.is_empty():
		var unlocked: Array[String]=[]
		for region in catalog.get("regions",[]):
			var id: String=str(region.get("id",""))
			if not id.is_empty() and not previous.get("worldUnlocks",{}).get(id,false) and current.get("worldUnlocks",{}).get(id,false):
				unlocked.append(str(region.get("name",id)))
		events[0]["unlocked_regions"]=unlocked
	for event in events:
		event["event_id"]=JSON.stringify([name,practice,revision,event["skill"]]).sha256_text()
		event["revision"]=revision
		event["source"]=source
		event["practice"]=practice
	if not events.is_empty(): levels_earned.emit(events.duplicate(true))
	return events
