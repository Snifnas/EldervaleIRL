extends RefCounted
const DIRECTOR=preload("res://level_up_director.gd")
const RULES=preload("res://game_rules.gd")

static func _snapshot(state: Dictionary,revision: String,practice: bool=false) -> Dictionary:
	return {"username":state["name"],"state":state.duplicate(true),"revision":revision,"practice":practice}

static func run(c: Dictionary) -> String:
	var skills: Array=c["skills"]
	var before: Dictionary=c["base"].duplicate(true)
	before["name"]="lv1_fixture"
	before["xp"]["Strength"]=RULES.threshold(24)
	before["xp"]["Magic"]=RULES.threshold(89)
	before["xp"]["Prayer"]=RULES.threshold(99)
	var after: Dictionary=before.duplicate(true)
	after["xp"]["Strength"]=RULES.threshold(26)+5
	after["xp"]["Magic"]=RULES.threshold(99)
	after["xp"]["Prayer"]=RULES.threshold(99)+100
	after["inventory"]["Magic cape"]=1
	var events: Array[Dictionary]=DIRECTOR.transitions(before,after,skills)
	if events.size()!=2: return "Expected exactly two crossing skills"
	var by_skill: Dictionary={}
	for e in events: by_skill[e["skill"]]=e
	var strength: Dictionary=by_skill["Strength"]
	var magic: Dictionary=by_skill["Magic"]
	if strength["from_level"]!=24 or strength["to_level"]!=26 or strength["levels_gained"]!=2 or strength["milestones"]!=[25] or strength["tier"]!="major": return "Multi-level milestone aggregation"
	if strength["xp_gained"]!=float(after["xp"]["Strength"]-before["xp"]["Strength"]) or strength["next_level_progress"]<=0.0 or strength["next_level_progress"]>=1.0: return "XP payload"
	if magic["tier"]!="mastery" or magic["to_level"]!=99 or magic["next_level_progress"]!=1.0 or magic["earned_cape"]!="Magic cape" or magic["milestones"].size()!=10: return "Mastery payload"
	if not DIRECTOR.transitions(after,after,skills).is_empty() or not DIRECTOR.transitions(after,before,skills).is_empty(): return "Refresh or XP decrease produced event"
	var invalid: Dictionary=after.duplicate(true)
	invalid["xp"]["Strength"]="999999"
	invalid["xp"].erase("Magic")
	if not DIRECTOR.transitions(before,invalid,skills).is_empty(): return "Invalid/missing XP produced event"
	var d= DIRECTOR.new()
	var observed: Array=[]
	d.levels_earned.connect(func(batch: Array): observed.append(batch))
	var a: Dictionary=_snapshot(before,"r1")
	var b: Dictionary=_snapshot(after,"r2")
	for status in ["pending","conflict","failed",""]:
		if not d.accept(a,b,skills,status,"quest").is_empty(): return "Unconfirmed save produced event"
	if not d.accept(a,_snapshot(after,"r1"),skills,"confirmed","quest").is_empty(): return "Unchanged revision produced event"
	var wrong: Dictionary=b.duplicate(true)
	wrong["username"]="different"
	if not d.accept(a,wrong,skills,"confirmed","quest").is_empty(): return "Identity mismatch produced event"
	if d.accept(a,b,skills,"confirmed","quest").size()!=2 or observed.size()!=1 or observed[0].size()!=2: return "Confirmed batch not emitted once"
	if not d.accept(a,b,skills,"already_applied","quest").is_empty() or observed.size()!=1: return "Duplicate revision replayed"
	var next: Dictionary=after.duplicate(true)
	next["xp"]["Strength"]=RULES.threshold(27)
	next["worldUnlocks"]={"lv3_fixture":true}
	var c_snap: Dictionary=_snapshot(next,"r3")
	var recovered: Array[Dictionary]=d.accept(b,c_snap,skills,"already_applied","habit",{"regions":[{"id":"lv3_fixture","name":"Fixture Valley"}]})
	if recovered.size()!=1 or recovered[0]["source"]!="habit" or recovered[0]["event_id"].is_empty() or observed.size()!=2: return "Verified retry or next transaction suppressed"
	if recovered[0].get("unlocked_regions",[])!=["Fixture Valley"]: return "Confirmed region label missing"
	var practice= DIRECTOR.new()
	if not practice.accept(a,b,skills,"practice","combat").is_empty(): return "Cloud snapshot accepted as practice"
	var pa: Dictionary=_snapshot(before,"practice:0",true)
	var pb: Dictionary=_snapshot(after,"practice:1",true)
	if practice.accept(pa,pb,skills,"practice","combat").size()!=2 or not practice.accept(pa,pb,skills,"practice","combat").is_empty(): return "Practice reward or deduplication failed"
	var plain: Dictionary=before.duplicate(true)
	plain["xp"]["Strength"]+=1
	if not DIRECTOR.transitions(before,plain,skills).is_empty(): return "XP without level crossing produced event"
	return ""
