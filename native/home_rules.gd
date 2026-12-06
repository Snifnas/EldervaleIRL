extends RefCounted
# Account-owned cottage. Preserve non-owned future fields in existing saves.
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const LORE=preload("res://lore_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const MEDIA_COLLECTIBLES=preload("res://media_collectibles.gd")
const SCHOLAR=preload("res://scholar_catalog.gd")
const KINDS=["home_claim","home_purchase","home_equip","home_display"]
const HABIT_TROPHIES=[[1,"Iron Initiate crest"],[5,"First Forging crest"],[10,"Iron Apprentice crest"],[25,"Disciple of Strength crest"],[50,"Steel Resolve crest"],[100,"Iron Vanguard crest"],[250,"Master of the Forge crest"],[500,"Living Legend crest"]]

static func state(c: Dictionary,s: Dictionary) -> Dictionary:
	var raw: Variant=s.get("home")
	var h: Dictionary=raw.duplicate(true) if raw is Dictionary else {}
	h["claimed"]=h.get("claimed")==true
	if not h.get("claimedAt") is String: h["claimedAt"]=null
	var owned: Dictionary=REWARD.obj(h,"owned")
	var equipped: Dictionary=REWARD.obj(h,"equipped")
	var displays: Dictionary=REWARD.obj(h,"displays")
	for row in c.get("home",{}).get("furniture",[]):
		var id: String=row[0]
		var list: Array=[0]
		var prior: Variant=owned.get(id,[])
		if prior is Array:
			for n in prior:
				if (n is float or n is int) and float(n)==floor(float(n)) and n>0 and n<row[2].size() and not list.has(n): list.append(int(n))
		owned[id]=list
		equipped[id]=int(equipped[id]) if list.has(equipped.get(id)) else 0
	for row in c.get("home",{}).get("mounts",[]):
		var val: Variant=displays.get(row[0])
		if not val is String or val.length()>=250: displays.erase(row[0])
	return h

static func quest_count(c: Dictionary,s: Dictionary) -> int:
	var count: int=0
	for name in c.get("quests",{}):
		if RULES.done(c,s,name) and QUEST.visible(c,s,QUEST.site(c,name)): count+=1
	return count

static func trophies(c: Dictionary,s: Dictionary) -> Array:
	var list: Array=[]
	for name in c.get("quests",{}):
		if not RULES.done(c,s,name): continue
		var entry: Dictionary=QUEST.site(c,name)
		if QUEST.visible(c,s,entry):
			var trophy: Dictionary={"id":"quest:"+name,"name":name,"kind":"quest"}
			var souvenir: Dictionary=preload("res://adventure_trophy_art.gd").definition(entry)
			if not souvenir.is_empty(): trophy["souvenir"]=souvenir
			list.append(trophy)
	for d in c.get("diaries",[]):
		if s.get("diaries",{}).get(d["id"]): list.append({"id":"diary:"+str(d["id"]),"name":d["name"],"kind":"diary"})
	for r in c.get("regions",[]):
		if r["id"]!="alderwick" and RULES.region(c,s,r["id"]): list.append({"id":"region:"+str(r["id"]),"name":r["name"],"kind":"region"})
	var used: Dictionary={}
	for name in s.get("collection",[]):
		var i: Dictionary=c.get("items",{}).get(name,{})
		if not used.has(name) and (i.get("slot") in ["weapon","shield","head","body","cape","tool","ring","neck","hands","feet","legs"] or (i.get("slot")=="material" and str(name) in ["Animated coin chest trophy","Rare Animated coin chest trophy","Cursed merchant trophy","Rare Cursed merchant trophy","Clockwork spider trophy","Rare Clockwork spider trophy","Clay imp trophy","Rare Clay imp trophy","Mossling trophy","Rare Mossling trophy","Cutpurse trophy","Rare Cutpurse trophy"])):
			used[name]=true
			list.append({"id":"item:"+str(name),"name":name,"kind":"item"})
	for clue in LORE.evidence(c,s):
		if clue["kind"] in ["Evidence","Artefact","Inscription"]: list.append({"id":"lore:"+str(clue["id"]),"name":clue["title"],"kind":"discovery"})
	for habit in c.get("habits",[]):
		if habit["id"]!="gym-strength" or habit["owner"]!=s.get("name"): continue
		for crest in HABIT_TROPHIES:
			var id: String="habit:v60:gym-strength:"+str(crest[0])
			if s.get("milestones",{}).get(id): list.append({"id":id,"name":crest[1],"kind":"habit"})
	var festival=preload("res://lantern_festival.gd")
	if festival.earned(s): list.append({"id":festival.TROPHY_ID,"name":festival.TROPHY_NAME,"kind":"festival"})
	list.append_array(preload("res://frontier_relics.gd").trophies(s))
	return list

static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var h: Dictionary=state(c,s)
	var kind: String=cmd["kind"]
	var id: String=str(cmd.get("id",""))
	if kind=="home_claim":
		if h["claimed"] or quest_count(c,s)<1: return "cottage_unavailable"
		h["claimed"]=true
		h["claimedAt"]=stamp
		s["home"]=h
		REWARD.milestone(c,s,"home:deed","home","A home in Alderwick","Claimed the village cottage",stamp)
		QUEST.message(s,"HOME UNLOCKED: Your own cottage in Alderwick.","level",stamp)
		return ""
	if not h["claimed"]: return "cottage_unclaimed"
	if kind=="home_display":
		var value: String=str(cmd.get("value",""))
		var unlocked: bool=false
		for mount in c.get("home",{}).get("mounts",[]):
			if mount[0]==id and quest_count(c,s)>=int(mount[2]): unlocked=true
		if not unlocked: return "display_locked"
		if not value.is_empty():
			var found: bool=false
			for trophy in trophies(c,s):
				if trophy["id"]==value: found=true
			if not found: return "unknown_trophy"
			h["displays"][id]=value
		else: h["displays"].erase(id)
		s["home"]=h
		return ""
	for row in c.get("home",{}).get("furniture",[]):
		if row[0]!=id: continue
		var raw: Variant=cmd.get("tier")
		if not (raw is int or raw is float) or float(raw)!=floor(float(raw)) or raw<0 or raw>=row[2].size(): return "unknown_furnishing"
		var n: int=int(raw)
		var v: Array=row[2][n]
		if kind=="home_equip":
			if not h["owned"][id].has(n): return "not_owned"
		elif kind=="home_purchase":
			if n<1 or h["owned"][id].has(n) or RULES.level(float(s["xp"].get("Construction",0)))<int(v[2]) or s["coins"]<v[1]: return "furnishing_unavailable"
			s["coins"]-=v[1]
			h["owned"][id].append(n)
		else: return "unsupported_command"
		h["equipped"][id]=n
		s["home"]=h
		if kind=="home_purchase":
			REWARD.milestone(c,s,"home:furniture:"+id+":"+str(n),"home",v[0],"Furnished your cottage · "+str(int(v[1]))+" gp",stamp)
		return ""
	return "unknown_furnishing"

# Dedicated cosmetic exhibit. Derive from existing progress, including old
# saves; never mint a second reward, mutate state or occupy a saved mount.
static func botanical_exhibit(c: Dictionary,s: Dictionary) -> Dictionary:
	if not state(c,s)["claimed"]: return {}
	var quest_name: String=str(c.get("brickwrightQuest",""))
	if quest_name.is_empty(): return {}
	var account: String=str(s.get("name","")).to_lower()
	var variants: Dictionary=c.get("questVariants",{}).get(account,{})
	if not variants.has(quest_name): return {}
	var q: Dictionary=variants[quest_name]
	if q.get("steps",[]).is_empty() or not RULES.done(c,s,quest_name): return {}
	return {"id":"botanical:"+quest_name,"name":"Japanese Maple Bonsai","quest":quest_name}

static func media_exhibit(c: Dictionary,s: Dictionary) -> Dictionary:
	if not state(c,s)["claimed"] or not MEDIA_COLLECTIBLES.trophy(s): return {}
	return {"id":"media:the-mentalist:projector","name":MEDIA_COLLECTIBLES.TROPHY,"quest":"The Scarlet Archive"}

static func scholarly_exhibit(c: Dictionary,s: Dictionary) -> Dictionary:
	if not state(c,s)["claimed"] or not SCHOLAR.earned(s): return {}
	return {"id":"scholar:shea","name":SCHOLAR.BOOK,"quest":SCHOLAR.NAME}

static func sublime_exhibit(c: Dictionary,s: Dictionary) -> Dictionary:
	var sublime=preload("res://sublime_catalog.gd")
	if not state(c,s)["claimed"] or not sublime.earned(s): return {}
	return {"id":"scholar:greene","name":sublime.BOOK,"quest":sublime.NAME}

static func library(c: Dictionary,s: Dictionary) -> Array:
	if not state(c,s)["claimed"]: return []
	return preload("res://scholarly_library.gd").volumes(s)

static func sphere_exhibit(c: Dictionary,s: Dictionary) -> bool:
	return state(c,s)["claimed"] and preload("res://scholarly_library.gd").sphere(s)

static func wonder_exhibit(c: Dictionary,s: Dictionary) -> Dictionary:
	var glimpse=preload("res://sublime_habit.gd")
	if not state(c,s)["claimed"]: return {}
	var total: int=glimpse.count(s)
	if total<7: return {}
	return {"id":glimpse.LANTERN_ID,"name":glimpse.LANTERN_NAME,"count":total}

# Display only trophies actually earned, at unlocked mounts.
static func displays(c: Dictionary,s: Dictionary) -> Array:
	var h: Dictionary=state(c,s)
	if not h["claimed"]: return []
	var count: int=quest_count(c,s)
	var earned: Dictionary={}
	for trophy in trophies(c,s): earned[trophy["id"]]=trophy
	var result: Array=[]
	for mount in c.get("home",{}).get("mounts",[]):
		var id: String=str(mount[0])
		var trophy: Dictionary=earned.get(h["displays"].get(id,""),{}) if count>=int(mount[2]) else {}
		result.append({"id":id,"unlocked":count>=int(mount[2]),"trophy":trophy})
	return result
