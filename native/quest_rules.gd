extends RefCounted
# P2 pure quest eligibility and discovery/tracking reducers from browser main.
# No production writes. Commands return a complete candidate or an error.
const RULES = preload("res://game_rules.gd")
const GEAR = preload("res://reward_gear.gd")
const SAVE = preload("res://save_contract.gd")
const MEDIA_VIEW=preload("res://media_collectibles.gd")
const GAMES=preload("res://game_catalog.gd")
const GAME_PROGRESS=preload("res://game_progress.gd")

static func site(c: Dictionary,name: String) -> Dictionary:
	for s in c.get("questSites",[]):
		if s.get("q")==name:
			return s
	return {}

# FA10: a local first-site index preserves source order, including duplicates.
static func site_index(c: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for entry in c.get("questSites",[]):
		var name: String=str(entry.get("q",""))
		if not result.has(name): result[name]=entry
	return result

static func known(s: Dictionary,name: String) -> bool:
	if name==MEDIA_VIEW.NAME: return bool(MEDIA_VIEW.view(s).get("ok",false))
	var route: String=GAMES.quest_route(name)
	if not route.is_empty(): return GAME_PROGRESS.valid(s,route)
	return s.get("discoveredQuests",{}).get(name)==true

# JS truthiness for persisted browser records (including object-valued milestones).
static func truthy(value: Variant) -> bool:
	if value==null: return false
	if value is bool: return value
	if value is int or value is float: return value!=0
	if value is String: return not value.is_empty()
	return value is Dictionary or value is Array

static func boss(s: Dictionary,gate: String) -> bool:
	var id: String = "alderstone" if gate=="alderwick" else gate+"-boss"
	return truthy(s.get("bossVictories",{}).get(id,false)) or truthy(s.get("milestones",{}).get("combat:"+id,false)) or (gate=="alderwick" and truthy(s.get("milestones",{}).get("boss:alderstone",false)))

static func chapter(c: Dictionary,s: Dictionary) -> int:
	for act in range(5):
		for region in c.get("lore",{}).get("catalog",{}).get("regions",[]):
			if int(region["a"])!=act:
				continue
			if not boss(s,region["g"]):
				return act
			for q in region["q"]:
				if not RULES.done(c,s,q[0]):
					return act
	return 5

# FA2: derive reputation from actual completed quests, never from visits, XP or a new save counter.
static func hub_reputation(c: Dictionary,s: Dictionary,hub: String,exclude: String="") -> int:
	if hub.is_empty(): return 0
	var completed: Dictionary={}
	for entry in c.get("questSites",[]):
		var name: String=str(entry.get("q",""))
		if entry.get("hub")!=hub or name.is_empty() or name==exclude or completed.has(name): continue
		if entry.get("personal",false) and not c.get("personalQuestRequired",true): continue
		if RULES.done(c,s,name): completed[name]=true
	return completed.size()

static func locked(c: Dictionary,s: Dictionary,name: String,index: Dictionary={}) -> bool:
	var q: Dictionary = RULES.quest(c,name,str(s.get("name","")))
	if q.is_empty():
		return true
	var entry: Dictionary=index.get(name,{}) if not index.is_empty() else site(c,name)
	# FA7: a hidden commission needs every authored curiosity receipt.
	if not known(s,name) and not RULES.done(c,s,name):
		for clue in entry.get("secretClues",[]):
			if not truthy(s.get("milestones",{}).get("town:"+str(clue))): return true
	var minimum: int=int(entry.get("minHubRep",0))
	if minimum>0 and not known(s,name) and not RULES.done(c,s,name) and hub_reputation(c,s,str(entry.get("hub","")),name)<minimum: return true
	if q.get("sublimePractice",false) and not preload("res://sublime_catalog.gd").earned(s): return true
	if not known(s,name):
		for requirement in c.get("relics",{}).get("quests",[]):
			if requirement.get("name")!=name:
				continue
			if requirement.get("fragment",false):
				if int(s.get("inventory",{}).get("Relic Fragment",0))<=0:
					return true
			elif int(GEAR.set_counts(GEAR.equipped(c,s,s.get("equip",{}))).get(requirement.get("set"),0))<int(requirement.get("count",0)):
				return true
	for lore in c.get("lore",{}).get("quests",[]):
		if lore.get("name")!=name:
			continue
		var gate: String=lore["g"]
		if not RULES.region(c,s,gate) or (gate=="crown" and chapter(c,s)<4):
			return true
		for prerequisite in lore.get("pre",[]):
			if not RULES.done(c,s,prerequisite):
				return true
		if lore.get("town") and not s.get("milestones",{}).has("town:"+str(lore["town"])):
			return true
		var count: int=0
		if int(lore.get("minRep",0))>0:
			for other in c["lore"]["quests"]:
				if other.get("f")==lore.get("f") and RULES.done(c,s,other["name"]):
					count+=1
			if count<int(lore["minRep"]):
				return true
	for pre in q.get("prerequisites",[]):
		if not RULES.done(c,s,pre):
			return true
	return false

static func visible(c: Dictionary,s: Dictionary,entry: Dictionary) -> bool:
	if entry.is_empty() or (entry.get("personal",false) and not c.get("personalQuestRequired",true)):
		return false
	var name: String=entry.get("q","")
	return not RULES.quest(c,name,str(s.get("name",""))).is_empty() and (not entry.get("chain",false) or known(s,name) or not locked(c,s,name))

static func active(c: Dictionary,s: Dictionary,entry: Dictionary) -> bool:
	if not visible(c,s,entry):
		return false
	var name: String=entry["q"]
	return (not RULES.done(c,s,name) or not known(s,name)) and (not entry.get("chain",false) or not locked(c,s,name))

static func trackable(c: Dictionary,s: Dictionary,name: String,require_known: bool=true) -> bool:
	if name==MEDIA_VIEW.NAME:
		var view: Dictionary=MEDIA_VIEW.view(s)
		return bool(view.get("ok",false)) and not bool(view.get("finished",false))
	var route: String=GAMES.quest_route(name)
	if not route.is_empty():
		var game: Dictionary=GAME_PROGRESS.projection(s,route)
		return bool(game.get("ok",false)) and not bool(game.get("finished",false))
	var entry: Dictionary=site(c,name)
	return not entry.is_empty() and visible(c,s,entry) and RULES.region(c,s,entry.get("gate","alderwick")) and (not require_known or known(s,name)) and not RULES.done(c,s,name) and not locked(c,s,name)

static func target(c: Dictionary,s: Dictionary) -> String:
	var name: String=str(s.get("trackedQuest","")) if s.get("trackedQuest")!=null else ""
	if trackable(c,s,name):
		return name
	name=str(s.get("followupQuest","")) if s.get("followupQuest")!=null else ""
	return name if trackable(c,s,name,false) else ""

static func adopt_idle(c: Dictionary,s: Dictionary,name: String) -> bool:
	if not trackable(c,s,name):
		return false
	var current: String=target(c,s)
	if (not current.is_empty() and current!=name) or s.get("trackedQuest")==name:
		return false
	s["trackedQuest"]=name
	s["followupQuest"]=null
	return true

static func next_chain(c: Dictionary,s: Dictionary,name: String) -> String:
	var entry: Dictionary=site(c,name)
	if not entry.get("line"):
		return ""
	var candidates: Array=[]
	for a in c.get("questSites",[]):
		if a.get("line")!=entry["line"] or a.get("q")==name or not RULES.region(c,s,a.get("gate","alderwick")) or not active(c,s,a) or RULES.done(c,s,a["q"]):
			continue
		candidates.append(a)
	for same_kind in [true,false]:
		for a in candidates:
			var q: Dictionary=RULES.quest(c,a["q"],str(s.get("name","")))
			if (not same_kind or a.get("everyday")==entry.get("everyday")) and name in q.get("prerequisites",[]):
				return a["q"]
	if not entry.get("freeChoice",false):
		for candidate in candidates:
			if not candidate.get("freeChoice",false): return candidate["q"]
	return ""

static func message(s: Dictionary,line: String,kind: String,stamp: String) -> void:
	s["messages"].append({"t":line,"c":kind,"at":stamp})
	s["messages"]=s["messages"].slice(maxi(0,s["messages"].size()-50))

static func discover(c: Dictionary,previous: Dictionary,name: String,stamp: String) -> Dictionary:
	var entry: Dictionary=site(c,name)
	if not SAVE.valid_state(previous,c.get("skills",[])) or previous.get("discoveryEpoch")!=16 or not active(c,previous,entry) or known(previous,name) or not RULES.region(c,previous,entry.get("gate","alderwick")):
		return {}
	var s: Dictionary=previous.duplicate(true)
	if not s.get("discoveredQuests") is Dictionary:
		s["discoveredQuests"]={}
	s["discoveredQuests"][name]=true
	adopt_idle(c,s,name)
	message(s,"QUEST DISCOVERED: "+name+" at "+str(entry.get("name",""))+".","level",stamp)
	return s

static func track(c: Dictionary,previous: Dictionary,name: String,toggle: bool=false) -> Dictionary:
	if not SAVE.valid_state(previous,c.get("skills",[])) or previous.get("discoveryEpoch")!=16:
		return {}
	if not name.is_empty() and not trackable(c,previous,name):
		return {}
	var s: Dictionary=previous.duplicate(true)
	s["trackedQuest"]=null if name.is_empty() or (toggle and s.get("trackedQuest")==name) else name
	s["followupQuest"]=null
	return s

# Resolve the currently relevant quest from the original hub's authored order.
static func hub_target(c: Dictionary,s: Dictionary,hub: String,fallback: String="") -> String:
	var entries: Array=[]
	for entry in c.get("questSites",[]):
		if entry.get("hub")==hub and visible(c,s,entry):
			entries.append(entry)
	if entries.is_empty():
		return fallback if visible(c,s,site(c,fallback)) else ""
	var eligible: Array=[]
	for entry in entries:
		if not locked(c,s,entry["q"]) and not RULES.done(c,s,entry["q"]):
			eligible.append(entry)
	for tier in range(6):
		for entry in eligible:
			if not RULES.region(c,s,entry.get("gate","alderwick")):
				continue
			var name: String=entry["q"]
			if (tier==0 and s.get("trackedQuest")==name) or (tier==1 and s.get("followupQuest")==name) or (tier==2 and known(s,name)) or (tier==3 and not entry.get("chain",false)) or (tier==4 and entry.get("everyday",false)) or tier==5:
				return name
	if not eligible.is_empty():
		return eligible[0]["q"]
	var last_complete: String=""
	for entry in entries:
		if RULES.done(c,s,entry["q"]):
			last_complete=entry["q"]
			if not known(s,entry["q"]) and not locked(c,s,entry["q"]):
				return entry["q"]
	return last_complete if not last_complete.is_empty() else entries[0]["q"]

# FA1: enumerate every legitimate offer instead of choosing one authored index.
# The preferred target is presentation only; discovery and tracking stay independent.
static func hub_offers(c: Dictionary,s: Dictionary,hub: String,fallback: String="",visiting: bool=false) -> Array:
	var entries: Array=[]
	for entry in c.get("questSites",[]):
		if entry.get("hub")==hub and not hub.is_empty():
			entries.append(entry)
	if entries.is_empty() and not fallback.is_empty():
		entries.append(site(c,fallback))
	var seen: Dictionary={}
	var offers: Array=[]
	var index: Dictionary=site_index(c)
	for entry in entries:
		var name: String=str(entry.get("q",""))
		if name.is_empty() or seen.has(name) or (entry.get("personal",false) and not c.get("personalQuestRequired",true)): continue
		var discovered: bool=known(s,name)
		if visiting and not discovered: continue
		if not RULES.region(c,s,entry.get("gate","alderwick")) or locked(c,s,name,index): continue
		var status: String="available"
		if discovered:
			status="completed" if RULES.done(c,s,name) else "in_progress"
		seen[name]=true
		offers.append({"name":name,"status":status})
	return offers
