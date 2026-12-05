extends RefCounted
const QUEST = preload("res://quest_rules.gd")
const GEAR = preload("res://reward_gear.gd")
const SAVE = preload("res://save_contract.gd")
static func run(c: Dictionary,f: Dictionary) -> String:
	if f.get("questGates",[]).size()!=4 or f.get("discovery",[]).size()<5 or f.get("bonuses",[]).size()!=3:
		return "Missing browser quest and reward oracles"
	for case in f["questGates"]:
		var s: Dictionary=case["state"]
		if QUEST.chapter(c,s)!=int(case["chapter"]):
			return "Lore chapter differs"
		for name in case["expected"]:
			var entry: Dictionary=QUEST.site(c,name)
			var actual: Array=[QUEST.known(s,name),QUEST.locked(c,s,name),QUEST.visible(c,s,entry),QUEST.active(c,s,entry),QUEST.trackable(c,s,name),QUEST.trackable(c,s,name,false)]
			if actual!=case["expected"][name]:
				return "Quest predicate differs: "+name+" "+str(actual)+" vs "+str(case["expected"][name])
	for case in f["discovery"]:
		var before: Dictionary=case["state"].duplicate(true)
		var actual: Dictionary=QUEST.discover(c,case["state"],case["name"],case["stamp"]) if case["command"]=="discover" else QUEST.track(c,case["state"],case["name"],case["toggle"])
		if not SAVE.same_json(actual,case["expected"]) or not SAVE.same_json(before,case["state"]):
			return "Quest discovery/tracking mutation differs: "+case["name"]
		if case["command"]=="discover" and not QUEST.discover(c,actual,case["name"],case["stamp"]).is_empty():
			return "Duplicate discovery accepted"
		if not QUEST.discover(c,before,"unknown quest", "fixture").is_empty():
			return "Unknown quest accepted"
	for case in f["bonuses"]:
		var s: Dictionary=case["state"]
		for k in case["expected"]:
			var e: Dictionary=case["expected"][k]
			var fx: Dictionary=GEAR.effects(c,s,GEAR.skill_gear(c,s,k),k)
			if absf(GEAR.bonus(c,s,k)-float(e["bonus"]))>0.00001 or GEAR.best_tool(c,s,k).get("n","")!=e["tool"]:
				return "Reward equipment/toolbelt differs: "+k+" "+str(GEAR.bonus(c,s,k))+" vs "+str(e)
			for key in ["xp","materials","clue"]:
				if absf(float(fx.get(key,0))-float(e["effects"].get(key,0)))>0.00001:
					return "Reward equipment effect differs: "+k+" "+key
	var fa1: String=_fa1_offers(c,f)
	return fa1 if not fa1.is_empty() else _fa2_reputation(c,f)

static func _fa1_offers(c: Dictionary,f: Dictionary) -> String:
	var cat: Dictionary=c.duplicate(true)
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var hub: String="fa1-fixture"
	var names: Array=["FA1 A","FA1 B","FA1 C","FA1 Done","FA1 Locked","FA1 Personal","FA1 Region","FA1 Story"]
	for name in names:
		cat["quests"][name]={"steps":[{}]}
		cat["questSites"].append({"hub":hub,"q":name,"gate":"alderwick","chain":false,"name":"Fixture"})
		s.get("quests",{}).erase(name)
		s.get("discoveredQuests",{}).erase(name)
	cat["quests"]["FA1 Locked"]["prerequisites"]=["FA1 A"]
	cat["quests"]["FA1 Story"]["prerequisites"]=["FA1 Done"]
	cat["questSites"][-3]["personal"]=true
	cat["personalQuestRequired"]=false
	cat["questSites"][-2]["gate"]="fa1-locked-region"
	cat["regions"].append({"id":"fa1-locked-region","qp":999999})
	cat["questSites"].append({"hub":hub,"q":"FA1 A","gate":"alderwick"})
	s["discoveredQuests"]["FA1 A"]=true
	s["discoveredQuests"]["FA1 Done"]=true
	s["quests"]["FA1 Done"]=1
	s["trackedQuest"]="FA1 A"
	s["followupQuest"]=null
	var before: Dictionary=s.duplicate(true)
	var offers: Array=QUEST.hub_offers(cat,s,hub)
	var expected: Array=[{"name":"FA1 A","status":"in_progress"},{"name":"FA1 B","status":"available"},{"name":"FA1 C","status":"available"},{"name":"FA1 Done","status":"completed"},{"name":"FA1 Story","status":"available"}]
	if offers!=expected or not SAVE.same_json(s,before): return "FA1 independent offers/gates/deduplication differ: "+str(offers)
	if QUEST.hub_offers(cat,s,hub,"",true)!=[expected[0],expected[3]]: return "FA1 visitor may only revisit known quests"
	if QUEST.hub_offers(cat,s,"fa1-empty","FA1 B")!=[expected[1]]: return "FA1 fallback offer differs"
	var next: Dictionary=QUEST.discover(cat,s,"FA1 C", "2026-12-05T13:00:00.000Z")
	if next.is_empty() or not QUEST.known(next,"FA1 A") or not QUEST.known(next,"FA1 C") or next.get("trackedQuest")!="FA1 A": return "FA1 parallel discovery lost progress or tracking"
	if not SAVE.same_json(s,before): return "FA1 mutated original snapshot"
	return ""

static func _fa2_reputation(c: Dictionary,f: Dictionary) -> String:
	var cat: Dictionary=c.duplicate(true)
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var hub: String="fa2-fixture"
	for name in ["FA2 A","FA2 B","FA2 C","FA2 Capstone","FA2 Story"]:
		cat["quests"][name]={"steps":[{}]}
		cat["questSites"].append({"hub":hub,"q":name,"gate":"alderwick","chain":true,"name":"Fixture"})
	cat["questSites"][-2]["minHubRep"]=2
	cat["quests"]["FA2 Story"]["prerequisites"]=["FA2 B"]
	cat["questSites"].append({"hub":hub,"q":"FA2 A","gate":"alderwick"})
	var before: Dictionary=s.duplicate(true)
	if QUEST.hub_reputation(cat,s,hub)!=0 or not QUEST.locked(cat,s,"FA2 Capstone"): return "FA2 fresh reputation gate"
	if QUEST.locked(cat,s,"FA2 C"): return "FA2 independent assignment blocked"
	if not QUEST.discover(cat,s,"FA2 Capstone","fixture").is_empty(): return "FA2 locked discovery bypass"
	s["quests"]["FA2 A"]=1
	if QUEST.hub_reputation(cat,s,hub)!=1 or not QUEST.locked(cat,s,"FA2 Capstone"): return "FA2 duplicate completion counted"
	s["quests"]["FA2 C"]=1
	if QUEST.hub_reputation(cat,s,hub)!=2 or QUEST.locked(cat,s,"FA2 Capstone"): return "FA2 alternative path blocked"
	if not QUEST.locked(cat,s,"FA2 Story"): return "FA2 explicit prerequisite bypass"
	before=s.duplicate(true)
	var next: Dictionary=QUEST.discover(cat,s,"FA2 Capstone","fixture")
	if next.is_empty() or not QUEST.known(next,"FA2 Capstone") or not SAVE.same_json(s,before): return "FA2 discovery or snapshot mutation"
	s["discoveredQuests"]["FA2 Capstone"]=true
	s["quests"].erase("FA2 C")
	if QUEST.locked(cat,s,"FA2 Capstone"): return "FA2 grandfathered accepted quest blocked"
	if not c["quests"]["The Midnight Pantry"].get("prerequisites",[]).is_empty(): return "FA2 standalone authored dependency remains"
	if not c["quests"]["The Trial of the Missing Ring"].get("prerequisites",[]).has("The Unreliable Narrator"): return "FA2 ring story dependency lost"
	if int(QUEST.site(c,"A Puzzle for the Ages").get("minHubRep",0))!=2: return "FA2 reputation metadata missing"
	return ""
