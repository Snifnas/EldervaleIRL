extends RefCounted
# P2 reward dependencies: original v65/v66 eligible and scaled gear, toolbelt,
# sockets, sets, outfits and only the reward-relevant effects. No equip mutation.
const RULES = preload("res://game_rules.gd")
const SLOTS = ["head","cape","neck","weapon","body","shield","hands","legs","ring","tool","feet","ammo"]
const EFFECT_CAPS = {"xp":6.0,"move":0.12,"sense":14.0,"clue":1.0,"forge":0.15,"conserve":0.15,"recipe":1.0,"guard":0.25,"ward":0.35,"riposte":0.15,"resist":0.30,"special":0.15,"control":1.0,"precision":0.12,"stamina":0.15,"heavy":0.15,"materials":0.20,"heal":0.15,"dodge":0.20,"damage":0.15,"shop":0.05,"guardHeal":0.04,"inscription":1.0,"break":0.35,"combo":0.15,"hp":0.10}

static func scaled(c: Dictionary, s: Dictionary, item: Dictionary) -> Dictionary:
	var check: Dictionary = RULES.equip_eligibility(c,s,str(item.get("n","")))
	if not check.get("ok",false):
		return {}
	var out: Dictionary = item.duplicate(true)
	var scale: float = float(check["scale"])
	if scale < 1:
		out["b"] = floorf(float(item.get("b",0))*scale*100)/100
		out["l"] = maxi(1,floori(float(item.get("l",1))*scale))
		out["level"] = out["l"]
		var fx: Dictionary = out.get("effects",{})
		for key in fx:
			if key not in ["control","recipe","inscription","clue"]:
				fx[key] = float(fx[key])*scale
	return out

static func equipped(c: Dictionary,s: Dictionary,eq: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot in c.get("relics",{}).get("slots",SLOTS):
		var item: Dictionary = c.get("items",{}).get(eq.get(slot,""),{})
		if item.is_empty() or item.get("slot") != slot:
			continue
		var resolved: Dictionary = scaled(c,s,item)
		if not resolved.is_empty():
			out[slot] = resolved
	return out

static func set_counts(gear: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for item in gear.values():
		var id: Variant = item.get("set")
		if id is String and not id.is_empty():
			counts[id] = int(counts.get(id,0))+1
	return counts

static func _add(out: Dictionary, fx: Dictionary) -> void:
	for key in EFFECT_CAPS:
		var v: Variant = fx.get(key)
		if (v is float or v is int) and is_finite(float(v)):
			out[key] = minf(float(EFFECT_CAPS[key]),float(out.get(key,0))+maxf(0,float(v)))

static func _socket_ok(slot: String, rune: Dictionary) -> bool:
	match rune.get("category"):
		"weapon": return slot == "weapon"
		"armor": return slot in ["body","head","shield","legs","hands","feet","cape"]
		_: return slot in ["tool","ring","neck","cape","hands"]

static func effects(c: Dictionary,s: Dictionary,gear: Dictionary,skill: String) -> Dictionary:
	var out: Dictionary = {}
	var families: Dictionary = {}
	var relics: Dictionary = c.get("relics",{})
	for slot in gear:
		var i: Dictionary = gear[slot]
		_add(out,i.get("effects",{}))
		var instance: Dictionary = s.get("relicsV65",{}).get("instances",{}).get(i["n"],{})
		if slot=="weapon" and i.get("relic65",false) and float(instance.get("objectives",0))>=50:
			_add(out,{"damage":0.025})
		var sockets: Variant = instance.get("sockets",[])
		if not sockets is Array:
			continue
		for n in sockets.slice(0,maxi(0,int(i.get("sockets",0)))):
			var rune: Dictionary = relics.get("runes",{}).get(n,{})
			if rune.is_empty() or not _socket_ok(slot,rune) or families.has(rune.get("family")):
				continue
			families[rune.get("family")] = true
			_add(out,rune.get("effect",{}))
	var counts: Dictionary = set_counts(gear)
	for set in relics.get("sets",[]):
		for b in set.get("bonuses",[]):
			if int(counts.get(set["id"],0)) < int(b["count"]):
				continue
			var fx: Dictionary = b.get("effect",{}).duplicate(true)
			if not skill in set.get("skills",[]):
				fx.erase("xp")
			_add(out,fx)
	return out

static func _score(c: Dictionary,s: Dictionary,gear: Dictionary,skill: String) -> float:
	var result: float = float(effects(c,s,gear,skill).get("xp",0))
	for slot in gear:
		if slot != "tool" and gear[slot].get("skill") == skill:
			result += maxf(0,float(gear[slot].get("b",0)))
	return result

static func skill_gear(c: Dictionary,s: Dictionary,skill: String) -> Dictionary:
	var actual: Dictionary = equipped(c,s,s.get("equip",{}))
	var preset: Variant = s.get("relicsV65",{}).get("outfits",{}).get(skill)
	if not preset is Dictionary:
		return actual
	var candidate: Dictionary = equipped(c,s,preset)
	if candidate.size()!=preset.size():
		return actual
	return candidate if _score(c,s,candidate,skill)>_score(c,s,actual,skill) else actual

static func best_tool(c: Dictionary,s: Dictionary,skill: String) -> Dictionary:
	var best: Dictionary = {}
	var rank: Array = []
	for raw in c.get("rawItems",[]):
		if raw.get("s")!="tool" or raw.get("k")!=skill:
			continue
		var i: Dictionary = scaled(c,s,c.get("items",{}).get(raw["n"],{}))
		if i.is_empty():
			continue
		var key: Array = [float(i.get("b",0)),int(i["n"]==s.get("equip",{}).get("tool")),float(i.get("l",1)),float(i.get("r",0)),float(i.get("v",0))]
		var wins: bool = rank.is_empty()
		for j in range(rank.size()):
			if key[j] != rank[j]:
				wins = key[j]>rank[j]
				break
		if wins:
			best=i
			rank=key
	return best

static func bonus(c: Dictionary,s: Dictionary,skill: String) -> float:
	return _score(c,s,skill_gear(c,s,skill),skill)+float(best_tool(c,s,skill).get("b",0))
