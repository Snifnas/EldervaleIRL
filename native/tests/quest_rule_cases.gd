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
	if not fa1.is_empty(): return fa1
	var fa2: String=_fa2_reputation(c,f)
	if not fa2.is_empty(): return fa2
	var fa3: String=_fa3_board(c,f)
	if not fa3.is_empty(): return fa3
	var fa4: String=_fa4_outdoor(c,f)
	if not fa4.is_empty(): return fa4
	var fa5: String=_fa5_indoor(c,f)
	if not fa5.is_empty(): return fa5
	var fa6: String=_fa6_pc(c,f)
	if not fa6.is_empty(): return fa6
	var fa7: String=_fa7_secrets(c,f)
	if not fa7.is_empty(): return fa7
	var fa8: String=_fa8_rewards(c,f)
	if not fa8.is_empty(): return fa8
	var fa9: String=_fa9_dialogue(c,f)
	return fa9 if not fa9.is_empty() else _fa10_optimisation(c,f)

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

static func _fa3_board(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var cat: Dictionary=c.duplicate(true)
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var names: Array=["FA3 Outdoor","FA3 PC","FA3 Secret","FA3 Locked","FA3 Done","FA3 Private","FA3 Region","FA3 Untagged"]
	for name in names:
		cat["quests"][name]={"steps":[["First objective","Magic",30],["Second objective","Magic",45]],"adventure":{"public":true,"environment":"Outdoors" if name=="FA3 Outdoor" else "PC","activity":"Knowledge"}}
		cat["questSites"].append({"hub":"fa3-fixture","q":name,"gate":"alderwick","chain":true,"name":"Fixture"})
	cat["quests"]["FA3 Secret"]["adventure"]["public"]=false
	cat["quests"]["FA3 Locked"]["prerequisites"]=["FA3 Outdoor"]
	cat["quests"]["FA3 Private"]["owner"]="other-account"
	cat["quests"]["FA3 Untagged"].erase("adventure")
	cat["regions"].append({"id":"fa3-locked-region","qp":999999})
	cat["questSites"][-2]["gate"]="fa3-locked-region"
	cat["questSites"].append({"hub":"fa3-fixture","q":"FA3 PC","gate":"alderwick"})
	s["quests"]["FA3 Done"]=2
	s["discoveredQuests"]["FA3 PC"]=true
	s["questMinutes"]["FA3 PC"]={"0":20}
	var before: Dictionary=s.duplicate(true)
	var rows: Array=board.filtered(board.entries(cat,s),"Any environment","Any activity",0,"FA3")
	# Fixture names are in the searchable title and the only two open public assignments.
	if rows.size()!=2: return "FA3 visibility/eligibility mismatch: "+str(rows)
	if rows[0]["name"]!="FA3 Outdoor" or rows[1]["name"]!="FA3 PC": return "FA3 deterministic order"
	if rows[1]["minutes"]!=10 or rows[1]["total"]!=55: return "FA3 remaining objective time"
	if board.filtered(rows,"PC","Knowledge",15,"","In progress").size()!=1: return "FA3 combined filter"
	if not board.filtered(rows,"Outdoors","Knowledge",15,"").is_empty(): return "FA3 duration filter"
	if board.filtered(rows,"Any environment","Any activity",0,"","New").size()!=1: return "FA3 new filter"
	if not SAVE.same_json(s,before): return "FA3 browse mutated state"
	if board.tags_for(c["quests"]["The Unfamiliar Turn"],"The Unfamiliar Turn")!=["Outdoors","Exploration"]: return "FA3 authored outdoors tag"
	return ""

static func _fa4_outdoor(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var names: Dictionary={}
	var rewards: Dictionary={}
	var hubs: Dictionary={}
	var before: Dictionary=s.duplicate(true)
	for site in c.get("questSites",[]):
		var meta: Variant=site.get("adventure")
		if not meta is Dictionary or meta.get("pack")!="FA4": continue
		var name: String=str(site["q"])
		var q: Dictionary=c["quests"][name]
		if names.has(name) or rewards.has(q["reward"]): return "FA4 duplicate identity"
		names[name]=true
		rewards[q["reward"]]=true
		hubs[site["hub"]]=true
		if q["steps"].size()!=2 or not q["prerequisites"].is_empty() or site.get("minHubRep",0)!=0: return "FA4 artificial gate"
		if board.tags_for(q,name)!=["Outdoors",meta["activity"]]: return "FA4 missing board metadata"
		if not c["items"].has(q["reward"]) or not c["items"][q["reward"]].get("rewardOnly",false): return "FA4 reward item missing"
		for step in q["steps"]:
			if not step[1] in c["skills"] or int(step[2])<5 or int(step[2])>45: return "FA4 invalid objective"
		if QUEST.locked(c,s,name): return "FA4 unexpectedly locked"
		var offered: bool=false
		for offer in QUEST.hub_offers(c,s,str(site["hub"])):
			if offer["name"]==name: offered=true
		if not offered: return "FA4 NPC does not offer "+name
	if names.size()!=50 or hubs.size()<10: return "FA4 catalogue coverage: "+str(names.size())+" / "+str(hubs.size())
	var found: Dictionary={}
	for row in board.filtered(board.entries(c,s),"Outdoors","Any activity",0,""):
		if names.has(row["name"]): found[row["name"]]=true
	if found.size()!=50: return "FA4 board coverage: "+str(found.size())
	var first: String="The Compass of Borrowed Streets"
	var next: Dictionary=QUEST.discover(c,s,first,"2026-12-05T13:00:00.000Z")
	if next.is_empty() or not QUEST.known(next,first) or not SAVE.same_json(s,before): return "FA4 discovery mutates original or fails"
	return ""

static func _fa5_indoor(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var names: Dictionary={}
	var rewards: Dictionary={}
	var hubs: Dictionary={}
	var before: Dictionary=s.duplicate(true)
	for site in c.get("questSites",[]):
		var meta: Variant=site.get("adventure")
		if not meta is Dictionary or meta.get("pack")!="FA5": continue
		var name: String=str(site["q"])
		var q: Dictionary=c["quests"][name]
		if names.has(name) or rewards.has(q["reward"]): return "FA5 duplicate identity"
		names[name]=true
		rewards[q["reward"]]=true
		hubs[site["hub"]]=true
		if q["steps"].size()!=2 or not q["prerequisites"].is_empty() or site.get("minHubRep",0)!=0: return "FA5 artificial gate"
		if board.tags_for(q,name)!=["Indoors",meta["activity"]]: return "FA5 missing board metadata"
		if not c["items"].has(q["reward"]) or not c["items"][q["reward"]].get("rewardOnly",false): return "FA5 reward item missing"
		for step in q["steps"]:
			if not step[1] in c["skills"] or int(step[2])<5 or int(step[2])>45: return "FA5 invalid objective"
		if QUEST.locked(c,s,name): return "FA5 unexpectedly locked"
		var offered: bool=false
		for offer in QUEST.hub_offers(c,s,str(site["hub"])):
			if offer["name"]==name: offered=true
		if not offered: return "FA5 NPC does not offer "+name
	if names.size()!=50 or hubs.size()<10: return "FA5 catalogue coverage: "+str(names.size())+" / "+str(hubs.size())
	var found: Dictionary={}
	for row in board.filtered(board.entries(c,s),"Indoors","Any activity",0,""):
		if names.has(row["name"]): found[row["name"]]=true
	if found.size()!=50: return "FA5 board coverage: "+str(found.size())
	var first: String="The Banquet of Contrasts"
	var next: Dictionary=QUEST.discover(c,s,first,"2026-12-05T13:00:00.000Z")
	if next.is_empty() or not QUEST.known(next,first) or not SAVE.same_json(s,before): return "FA5 discovery mutates original or fails"
	return ""

static func _fa6_pc(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var names: Dictionary={}
	var rewards: Dictionary={}
	var hubs: Dictionary={}
	var before: Dictionary=s.duplicate(true)
	for site in c.get("questSites",[]):
		var meta: Variant=site.get("adventure")
		if not meta is Dictionary or meta.get("pack")!="FA6": continue
		var name: String=str(site["q"])
		var q: Dictionary=c["quests"][name]
		if names.has(name) or rewards.has(q["reward"]): return "FA6 duplicate identity"
		names[name]=true
		rewards[q["reward"]]=true
		hubs[site["hub"]]=true
		if q["steps"].size()!=2 or not q["prerequisites"].is_empty() or site.get("minHubRep",0)!=0: return "FA6 artificial gate"
		if board.tags_for(q,name)!=["PC",meta["activity"]]: return "FA6 missing board metadata"
		if not c["items"].has(q["reward"]) or not c["items"][q["reward"]].get("rewardOnly",false): return "FA6 reward item missing"
		for step in q["steps"]:
			if not step[1] in c["skills"] or int(step[2])<5 or int(step[2])>45: return "FA6 invalid objective"
		if QUEST.locked(c,s,name): return "FA6 unexpectedly locked"
		var offered: bool=false
		for offer in QUEST.hub_offers(c,s,str(site["hub"])):
			if offer["name"]==name: offered=true
		if not offered: return "FA6 NPC does not offer "+name
	if names.size()!=50 or hubs.size()<10: return "FA6 catalogue coverage: "+str(names.size())+" / "+str(hubs.size())
	var found: Dictionary={}
	for row in board.filtered(board.entries(c,s),"PC","Any activity",0,""):
		if names.has(row["name"]): found[row["name"]]=true
	if found.size()!=50: return "FA6 board coverage: "+str(found.size())
	var first: String="The Bass Beneath the Fog"
	var next: Dictionary=QUEST.discover(c,s,first,"2026-12-05T13:00:00.000Z")
	if next.is_empty() or not QUEST.known(next,first) or not SAVE.same_json(s,before): return "FA6 discovery mutates original or fails"
	return ""

static func _fa7_secrets(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var names: Dictionary={}
	var rewards: Dictionary={}
	var landmark_ids: Dictionary={}
	for landmark in c.get("curiosities",[]): landmark_ids[landmark["id"]]=true
	for site in c.get("questSites",[]):
		var meta: Variant=site.get("adventure")
		if not meta is Dictionary or meta.get("pack")!="FA7": continue
		var name: String=str(site["q"])
		var q: Dictionary=c["quests"][name]
		if names.has(name) or rewards.has(q["reward"]): return "FA7 duplicate identity"
		names[name]=true
		rewards[q["reward"]]=true
		if q["steps"].size()!=2 or not q["prerequisites"].is_empty() or site.get("minHubRep",0)!=0: return "FA7 unrelated prerequisite"
		if meta.get("public")!=false or not board.tags_for(q,name).is_empty(): return "FA7 board spoiler"
		if not c["items"].has(q["reward"]) or not c["items"][q["reward"]].get("rewardOnly",false): return "FA7 missing reward"
		var ids: Array=site.get("secretClues",[])
		if ids.is_empty(): return "FA7 no clues"
		var state: Dictionary=s.duplicate(true)
		state["quests"].erase(name)
		state["discoveredQuests"].erase(name)
		for id in ids:
			if not landmark_ids.has(id): return "FA7 invalid clue"
			state["milestones"].erase("town:"+str(id))
		if not QUEST.locked(c,state,name) or QUEST.visible(c,state,site) or not QUEST.discover(c,state,name,"fixture").is_empty(): return "FA7 fresh quest revealed or accepted"
		for offer in QUEST.hub_offers(c,state,str(site["hub"])):
			if offer["name"]==name: return "FA7 NPC spoiler"
		for i in range(ids.size()):
			state["milestones"]["town:"+str(ids[i])]={"kind":"discovery","name":"Fixture","detail":"Clue","t":"2026-12-05T13:00:00.000Z"}
			if i<ids.size()-1 and not QUEST.locked(c,state,name): return "FA7 partial clues unlocked"
		var before: Dictionary=state.duplicate(true)
		if QUEST.locked(c,state,name) or not QUEST.visible(c,state,site): return "FA7 complete clues did not unlock"
		var offered: bool=false
		for offer in QUEST.hub_offers(c,state,str(site["hub"])):
			if offer["name"]==name: offered=true
		if not offered: return "FA7 keeper did not reveal assignment"
		var next: Dictionary=QUEST.discover(c,state,name,"2026-12-05T13:00:00.000Z")
		if next.is_empty() or not QUEST.known(next,name) or not SAVE.same_json(state,before): return "FA7 discovery failed or mutated input"
		for row in board.entries(c,next):
			if row["name"]==name: return "FA7 accepted secret leaked to board"
	if names.size()!=12: return "FA7 coverage: "+str(names.size())
	return ""

static func _fa8_rewards(c: Dictionary,f: Dictionary) -> String:
	var art=preload("res://adventure_trophy_art.gd")
	var home=preload("res://home_rules.gd")
	var command=preload("res://progress_commands.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var marks: Dictionary={}
	var families: Dictionary={}
	var extras: Dictionary={}
	for site in c.get("questSites",[]):
		var def: Dictionary=art.definition(site)
		if def.is_empty(): continue
		var name: String=str(site["q"])
		var q: Dictionary=c["quests"][name]
		if marks.has(def["mark"]) or def["reward"]!=q["reward"]: return "FA8 duplicate serial or wrong reward"
		marks[def["mark"]]=true
		families[def["family"]]=true
		if q.get("extra"):
			var item: Dictionary=c["items"].get(q["extra"],{})
			if not item.get("fa8",false) or not item.get("rewardOnly",false) or item.get("quest")!=name or int(item.get("b",0))>3: return "FA8 equipment balance or ownership"
			extras[name]=q["extra"]
		if not s["quests"].has(name): s["quests"][name]=0
	if marks.size()!=162 or extras.size()!=12 or families.size()!=10: return "FA8 coverage: "+str([marks.size(),extras.size(),families.size()])
	for family in families:
		var model: Node3D=art.build({"family":family,"mark":1,"reward":"Fixture","pack":"FA4"})
		if model==null or model.get_child_count()<10: return "FA8 sculpture missing "+str(family)
		for child in model.get_children():
			if child is MeshInstance3D and (child.mesh==null or not child.position.is_finite()): return "FA8 invalid sculpture geometry"
		model.free()
	var name: String="The Compass of Borrowed Streets"
	var item: String=extras[name]
	s["home"]={"claimed":true}
	s["quests"][name]=0
	s["collection"].erase(item)
	s["inventory"].erase(item)
	var stamp: String="2026-12-05T13:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp.substr(0,19)))
	var cmd: Dictionary={"kind":"fa8_claim","quest":name}
	if command.apply(c,s,cmd,stamp,unix).get("ok",false): return "FA8 unearned gear claim"
	for trophy in home.trophies(c,s):
		if trophy["id"]=="quest:"+name: return "FA8 unearned souvenir visible"
	s["quests"][name]=c["quests"][name]["steps"].size()
	var found: bool=false
	for trophy in home.trophies(c,s):
		if trophy["id"]=="quest:"+name and trophy.has("souvenir"): found=true
	if not found: return "FA8 completed souvenir missing"
	var before: Dictionary=s.duplicate(true)
	var result: Dictionary=command.apply(c,s,cmd,stamp,unix)
	if not result.get("ok",false): return "FA8 retrospective claim rejected"
	var next: Dictionary=result["state"]
	if not SAVE.same_json(s,before) or not SAVE.same_json(next["xp"],s["xp"]) or next["coins"]!=s["coins"] or next["qp"]!=s["qp"]: return "FA8 claim changed progression or original"
	if not next["collection"].has(item) or int(next["inventory"].get(item,0))!=1 or command.apply(c,next,cmd,stamp,unix).get("ok",false): return "FA8 duplicate or missing gear claim"
	return ""

static func _fa9_dialogue(c: Dictionary,f: Dictionary) -> String:
	var talk=preload("res://adventure_dialogue.gd")
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var count: int=0
	var voices: Dictionary={}
	for entry in c.get("questSites",[]):
		var meta: Variant=entry.get("adventure")
		if not meta is Dictionary or not str(meta.get("pack","")) in ["FA4","FA5","FA6","FA7"]: continue
		var name: String=str(entry["q"])
		var q: Dictionary=c["quests"][name]
		var voice: Dictionary=meta.get("dialogue",{})
		if voice.get("hook")!=q["description"] or str(voice.get("advice","")).is_empty() or not str(voice.get("finish","")).contains(q["reward"]): return "FA9 missing authored dialogue"
		if not entry.get("freeChoice",false) or not QUEST.next_chain(c,s,name).is_empty(): return "FA9 forced follow-up"
		var mins: int=talk.minutes(q)
		var factor: float=1.12 if mins>=55 else 1.0
		var rate: float=0.16 if mins>=55 else 0.12
		if mins<20 or mins>55 or int(q["qp"])!=1 or int(q["gp"])!=roundi(mins*0.8*factor+12): return "FA9 completion budget drift"
		var expected: Dictionary={}
		for step in q["steps"]: expected[step[1]]=int(expected.get(step[1],0))+roundi(float(step[2])*3.0*rate)
		if not SAVE.same_json(expected,q["bonus"]): return "FA9 XP bonus drift"
		voices[entry["hub"]]=voice["greeting"]
		count+=1
	if count!=162 or voices.size()<20: return "FA9 narrative coverage"
	var a: String="The Compass of Borrowed Streets"
	var b: String="The Quarter of Four Eras"
	s["discoveredQuests"][a]=true
	s["quests"][a]=1
	s["trackedQuest"]=a
	var before: Dictionary=s.duplicate(true)
	var entries: Array=QUEST.hub_offers(c,s,"original-6")
	var rows: Array=talk.offers(c,s,entries,"Open quests","")
	if rows.is_empty() or rows[0]["name"]!=a or not str(rows[0]["description"]).contains(c["quests"][a]["steps"][1][0]): return "FA9 tracked/next objective ordering"
	var match_rows: Array=talk.offers(c,s,entries,"New",b)
	if match_rows.size()!=1 or match_rows[0]["name"]!=b: return "FA9 search/status"
	if not SAVE.same_json(before,s): return "FA9 presentation mutated save"
	return ""

static func _fa10_optimisation(c: Dictionary,f: Dictionary) -> String:
	var board=preload("res://adventure_board.gd")
	var rules=preload("res://game_rules.gd")
	var talk=preload("res://adventure_dialogue.gd")
	var index: Dictionary=QUEST.site_index(c)
	for case in f["questGates"]:
		var s: Dictionary=case["state"]
		for name in index:
			if not SAVE.same_json(index[name],QUEST.site(c,name)) or QUEST.locked(c,s,name,index)!=QUEST.locked(c,s,name): return "FA10 indexed gate parity "+name
	for lv in range(2,100):
		var xp: float=rules.threshold(lv)
		if rules.level(xp)!=lv or rules.level(xp-1)!=lv-1: return "FA10 binary level boundary "+str(lv)
	var s: Dictionary=f["discovery"][0]["state"].duplicate(true)
	var before: Dictionary=s.duplicate(true)
	var rows: Array=board.entries(c,s)
	var expected: Array=[]
	var seen: Dictionary={}
	for entry in c.get("questSites",[]):
		var name: String=str(entry.get("q",""))
		if seen.has(name): continue
		var q: Dictionary=rules.quest(c,name,str(s.get("name","")))
		if q.is_empty() or board.tags_for(q,name).is_empty(): continue
		if not QUEST.visible(c,s,entry) or not QUEST.active(c,s,entry) or QUEST.locked(c,s,name) or not rules.region(c,s,entry.get("gate","alderwick")) or rules.done(c,s,name): continue
		var p: int=clampi(int(s.get("quests",{}).get(name,0)),0,q["steps"].size())
		if p>=q["steps"].size() or not q["steps"][p] is Array or q["steps"][p].size()<3: continue
		seen[name]=true
		expected.append(name)
	var names: Array=rows.map(func(row: Dictionary): return row["name"])
	names.sort()
	expected.sort()
	if names!=expected: return "FA10 board projection changed eligibility"
	for row in rows:
		if not row.has("search_text"): return "FA10 search index missing"
	var offers: Array=QUEST.hub_offers(c,s,"original-6")
	var prepared: Array=talk.offers(c,s,offers,"All","")
	if not SAVE.same_json(talk.filtered(prepared,"New","compass"),talk.offers(c,s,offers,"New","compass")): return "FA10 cached dialogue filter mismatch"
	var first: String="The Compass of Borrowed Streets"
	var second: String="The Quarter of Four Eras"
	var accepted: Dictionary=QUEST.discover(c,s,first,"2026-12-05T13:00:00.000Z")
	if accepted.is_empty(): return "FA10 first discovery failed"
	accepted=QUEST.discover(c,accepted,second,"2026-12-05T13:01:00.000Z")
	if accepted.is_empty() or not QUEST.known(accepted,first) or not QUEST.known(accepted,second): return "FA10 independent discoveries lost"
	var wire: Variant=JSON.parse_string(JSON.stringify(accepted))
	if not wire is Dictionary or not SAVE.same_json(accepted,wire) or not SAVE.same_json(s,before): return "FA10 persistence/preview changed data"
	print("FA10_OPTIMISATION_OK: indexed gate parity, 98 level boundaries, cached filters, ",rows.size()," public offers, two independent discoveries and save round-trip")
	return ""
