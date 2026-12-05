extends RefCounted
# FA9: presentation-only projections. Never change eligibility, progress or save.
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const STATUSES=["Open quests","New","In progress","Completed","All"]
const PAGE_SIZE=6

static func minutes(q: Dictionary) -> int:
	var total: int=0
	for step in q.get("steps",[]):
		if step is Array and step.size()>=3: total+=maxi(0,int(step[2]))
	return total

static func dialogue(q: Dictionary,s: Dictionary,name: String,status: String) -> String:
	var meta: Variant=q.get("adventure")
	var copy: Dictionary=meta.get("dialogue",{}) if meta is Dictionary else {}
	if copy.is_empty(): return str(q.get("description",""))
	if status=="completed": return str(copy.get("finish",""))
	if status=="in_progress":
		var steps: Array=q.get("steps",[])
		var index: int=clampi(int(s.get("quests",{}).get(name,0)),0,maxi(0,steps.size()-1))
		var objective: String=str(steps[index][0]) if not steps.is_empty() and steps[index] is Array and not steps[index].is_empty() else ""
		return "%s\n\nNext: %s" % [str(copy.get("advice","")),objective]
	var hook: String=str(copy.get("hook",""))
	return hook+"\n\n"+str(copy.get("advice",""))

static func offers(c: Dictionary,s: Dictionary,available: Array,filter: String,query: String) -> Array:
	var result: Array=[]
	for offer in available:
		var name: String=str(offer["name"])
		var status: String=str(offer["status"])
		var q: Dictionary=RULES.quest(c,name,str(s.get("name","")))
		if q.is_empty(): continue
		var meta: Variant=q.get("adventure")
		var environment: String=str(meta.get("environment","")) if meta is Dictionary else ""
		var activity: String=str(meta.get("activity","")) if meta is Dictionary else ""
		var search: String=(name+" "+environment+" "+activity+" "+str(q.get("description",""))).to_lower()
		var rank: int=0 if s.get("trackedQuest")==name and status=="in_progress" else 1 if status=="in_progress" else 2 if status=="available" else 3
		result.append({"name":name,"status":status,"rank":rank,"search_text":search,"description":dialogue(q,s,name,status),"environment":environment,"activity":activity,"minutes":minutes(q),"reward":str(q.get("reward","")),"secret":meta is Dictionary and meta.get("public",true)==false})
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["rank"])<int(b["rank"]) if a["rank"]!=b["rank"] else str(a["name"]).naturalnocasecmp_to(str(b["name"]))<0)
	return filtered(result,filter,query)

static func filtered(rows: Array,filter: String,query: String) -> Array:
	var result: Array=[]
	var needle: String=query.strip_edges().to_lower()
	for row in rows:
		var status: String=str(row["status"])
		if filter=="Open quests" and status=="completed": continue
		if filter=="New" and status!="available": continue
		if filter=="In progress" and status!="in_progress": continue
		if filter=="Completed" and status!="completed": continue
		if not needle.is_empty() and not str(row["search_text"]).contains(needle): continue
		result.append(row)
	return result
