extends RefCounted
# P3: browser inventory/economy/relic commands. Never contacts a server.
# All transactions operate on the caller's private candidate copy.
const RULES=preload("res://game_rules.gd")
const GEAR=preload("res://reward_gear.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")
const MEDIA_COLLECTIBLES=preload("res://media_collectibles.gd")
const PRESETS=["Adventurer","Guardian","Slayer","Scholar","Artisan","Wayfarer","Custom"]
const KINDS=["equip","unequip","sell","buy","material","forge","craft","socket","unsocket","salvage","store_preset","apply_preset","outfit","cosmetic","dye"]

static func _item(c: Dictionary,name: String) -> Dictionary:
	return c.get("items",{}).get(name,{})

static func _count(s: Dictionary,name: String) -> int:
	return REWARD.num(s.get("inventory",{}).get(name,0))

static func _side(s: Dictionary) -> Dictionary:
	return s.get("relicsV65",{})

static func _instance(s: Dictionary,name: String) -> Dictionary:
	return _side(s).get("instances",{}).get(name,{})

static func _fx(c: Dictionary,s: Dictionary) -> Dictionary:
	return GEAR.effects(c,s,GEAR.equipped(c,s,s.get("equip",{})),"")

static func _slots(c: Dictionary) -> Array:
	return c.get("relics",{}).get("slots",RULES.WEARABLE)

static func _valid(c: Dictionary,s: Dictionary,name: String) -> bool:
	return RULES.equip_eligibility(c,s,name).get("ok",false)

static func _index(value: Variant,size: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floor(float(value)) and value>=0 and value<size

static func _protected(s: Dictionary,name: String) -> int:
	var v: Dictionary=_instance(s,name)
	if REWARD.num(v.get("objectives",0))>0 or not str(v.get("engraving","")).is_empty():
		return 1
	for rune in v.get("sockets",[]):
		if rune:
			return 1
	return 0

static func sellable(c: Dictionary,s: Dictionary,name: String) -> bool:
	var i: Dictionary=_item(c,name)
	if i.is_empty() or i.get("rewardOnly",false) or i.get("cosmeticOnly",false):
		return false
	var minimum: int=maxi(REWARD.num(s.get("boundRewards",{}).get(name,0)),maxi(_protected(s,name),int(s.get("equip",{}).get(i.get("slot"))==name)))
	return _count(s,name)>minimum

static func merchant(c: Dictionary,gate: String) -> Dictionary:
	for m in c.get("merchants",[]):
		if m.get("id")==gate:
			return m
	return {}

static func merchant_gate(i: Dictionary) -> String:
	return str(i.get("shop",i.get("gate","alderwick")))

static func secured(c: Dictionary,s: Dictionary,gate: String) -> bool:
	for r in c.get("combat",{}).get("catalog",{}).get("regions",[]):
		if r.get("gate")!=gate:
			continue
		var done: int=int(bool(s.get("bossVictories",{}).get(r.get("boss",{}).get("id"),false)))
		for enemy in r.get("enemies",[]):
			if REWARD.num(s.get("combatV56",{}).get("kills",{}).get(enemy["id"],0))>0:
				done+=1
		return done==4
	return false

static func price(c: Dictionary,s: Dictionary,name: String) -> int:
	var i: Dictionary=_item(c,name)
	var discount: float=minf(0.15,(0.10 if secured(c,s,merchant_gate(i)) else 0.0)+float(_fx(c,s).get("shop",0)))
	return maxi(1,ceili(float(i.get("v",0))*(1-discount)))

static func buyable(c: Dictionary,s: Dictionary,name: String,gate: String) -> bool:
	var i: Dictionary=_item(c,name)
	return not i.is_empty() and not merchant(c,gate).is_empty() and merchant_gate(i)==gate and int(i.get("level",1))<99 and REWARD.available(c,s,i) and RULES.region(c,s,gate) and float(s["coins"])>=price(c,s,name)

static func materials(c: Dictionary,s: Dictionary,skill: String) -> Array:
	var result: Array=[]
	for name in c.get("materials",{}).get(skill,[]):
		var i: Dictionary=_item(c,name)
		if not i.is_empty() and RULES.level(float(s.get("xp",{}).get(skill,0)))>=int(i.get("level",1)) and RULES.region(c,s,i["gate"]):
			result.append(name)
	return result

static func craft_cost(c: Dictionary,s: Dictionary,r: Dictionary) -> int:
	return maxi(1,ceili(float(r["gp"])*(1-float(_fx(c,s).get("forge",0)))))

static func craft_reason(c: Dictionary,s: Dictionary,r: Dictionary) -> String:
	var i: Dictionary=_item(c,str(r.get("out","")))
	if i.is_empty():
		return "Unknown item"
	if not RULES.region(c,s,r["gate"]):
		return "Unlock "+str(r["gate"])
	if RULES.level(float(s["xp"].get(r["k"],0)))<int(r["l"]):
		return str(r["k"])+" "+str(int(r["l"]))+" required"
	if i["slot"]!="material" and _count(s,i["n"])>0:
		return "Already owned"
	var previous: String=str(r["requires"]) if r.get("requires") else ""
	var alternate: String=str(r["alternative"]) if r.get("alternative") else ""
	if not previous.is_empty() and _count(s,previous)==0 and (alternate.is_empty() or _count(s,alternate)==0):
		return "Requires "+previous+(" or "+alternate if not alternate.is_empty() else "")
	if r.get("master",false) and not _fx(c,s).get("recipe",0) and REWARD.num(_instance(s,previous if _count(s,previous)>0 else alternate).get("objectives",0))<25:
		return "Equip a master artisan or attune the previous weapon to rank III"
	var cost: int=craft_cost(c,s,r)
	if float(s["coins"])<cost:
		return "Need "+str(cost)+" gp"
	for n in r.get("materials",{}):
		if _count(s,n)<int(r["materials"][n]):
			return "Need "+str(int(r["materials"][n]))+" × "+n
	return ""

static func visual(c: Dictionary,s: Dictionary,with_dyes: bool=true) -> Dictionary:
	var result: Dictionary=s.get("equip",{}).duplicate(true)
	var q: Dictionary=_side(s)
	for slot in q.get("cosmetics",{}):
		var n: String=str(q["cosmetics"][slot])
		if slot=="head" and n=="hide":
			result.erase("head")
			continue
		var i: Dictionary=_item(c,n)
		var worn: Dictionary=_item(c,str(result.get(slot,"")))
		if i.get("slot")==slot and s.get("collection",[]).has(n) and (slot!="weapon" or (not worn.is_empty() and i.get("design")==worn.get("design"))):
			result[slot]=n
	if with_dyes:
		for slot in q.get("dyes",{}):
			var dye: String=str(q["dyes"][slot])
			if result.get(slot) and c.get("relics",{}).get("dyes",{}).has(dye) and slot in _slots(c):
				result[slot]="~65:"+dye+":"+str(result[slot])
	return preload("res://game_collectibles.gd").visual(s,MEDIA_COLLECTIBLES.visual(s,result))

static func _gear_names(gear: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for slot in gear:
		result[slot]=gear[slot]["n"]
	return result

static func _deduct(s: Dictionary,name: String,quantity: int) -> void:
	s["inventory"][name]=_count(s,name)-quantity

static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var kind: String=str(cmd.get("kind",""))
	var name: String=str(cmd.get("item",""))
	var i: Dictionary=_item(c,name)
	var slot: String=str(cmd.get("slot",i.get("slot","")))
	var q: Dictionary
	match kind:
		"equip":
			var eligibility: Dictionary=RULES.equip_eligibility(c,s,name)
			if not eligibility.get("ok",false): return str(eligibility.get("why","Equipment unavailable"))
			s["equip"][i["slot"]]=name
			QUEST.message(s,"You equipped "+name+".","system",stamp)
		"unequip":
			if i.is_empty() or s["equip"].get(i["slot"])!=name: return "not_equipped"
			s["equip"].erase(i["slot"])
		"sell":
			if not sellable(c,s,name): return "item_protected"
			_deduct(s,name,1)
			s["coins"]+=floori(float(i.get("v",0))*0.45)
		"buy":
			var gate: String=str(cmd.get("merchant",""))
			if not buyable(c,s,name,gate): return "purchase_unavailable"
			var cost: int=price(c,s,name)
			s["coins"]-=cost
			REWARD.give(c,s,name,stamp)
			QUEST.message(s,"Bought "+name+" from "+str(merchant(c,gate)["name"])+" for "+REWARD.fmt(cost)+" gp.","system",stamp)
		"material":
			var skill: String=str(cmd.get("skill",""))
			if name not in materials(c,s,skill): return "material_unavailable"
			REWARD.obj(s,"materialChoice")[skill]=name
		"forge","craft":
			var recipes: Array=c.get("forge",[]) if kind=="forge" else c.get("relics",{}).get("recipes",[])
			if not _index(cmd.get("id"),recipes.size()): return "unknown_recipe"
			var r: Dictionary=recipes[int(cmd["id"])]
			if kind=="forge":
				var out: Dictionary=_item(c,r["out"])
				if out.is_empty() or out.get("rewardOnly",false) or RULES.level(float(s["xp"].get(r["k"],0)))<int(r["l"]) or not RULES.region(c,s,out["gate"]) or s["coins"]<r["gp"]:
					return "forge_unavailable"
				for n in r["materials"]:
					if _count(s,n)<int(r["materials"][n]): return "missing_material"
				for n in r["materials"]: _deduct(s,n,int(r["materials"][n]))
				s["coins"]-=r["gp"]
				REWARD.give(c,s,r["out"],stamp)
				QUEST.message(s,"Forged "+str(r["out"])+" at the workshop.","system",stamp)
			else:
				var reason: String=craft_reason(c,s,r)
				if not reason.is_empty(): return reason
				q=REWARD.relic_state(s)
				var fx: Dictionary=_fx(c,s)
				var previous: String=""
				if r.get("requires"):
					previous=str(r["requires"]) if _count(s,str(r["requires"]))>0 else str(r.get("alternative",""))
				var old: Dictionary=_instance(s,previous).duplicate(true)
				for n in r["materials"]:
					var count: int=int(r["materials"][n])
					var carry: int=REWARD.num(q["conservation"].get(n,0))+roundi(count*float(fx.get("conserve",0))*100)
					var saved: int=maxi(0,mini(count-1,floori(carry/100.0)))
					q["conservation"][n]=carry%100
					_deduct(s,n,count-saved)
				s["coins"]-=craft_cost(c,s,r)
				REWARD.give(c,s,r["out"],stamp,1,true)
				if not previous.is_empty():
					_deduct(s,previous,1)
					if not old.is_empty():
						old["id"]=old.get("id","relic65:"+previous)
						old["upgraded"]=stamp
						old["sockets"]=old.get("sockets",[]).duplicate(true)
						q["instances"][r["out"]]=old
						q["instances"].erase(previous)
					if s["equip"].get("weapon")==previous: s["equip"]["weapon"]=r["out"]
					for bucket in ["loadouts","outfits"]:
						for p in q[bucket].values():
							if p is Dictionary and p.get("weapon")==previous: p["weapon"]=r["out"]
		"socket","unsocket":
			if not _valid(c,s,name) or not _index(cmd.get("index"),int(i.get("sockets",0))): return "socket_unavailable"
			var idx: int=int(cmd["index"])
			var runes: Dictionary=c.get("relics",{}).get("runes",{})
			var rune_name: String=str(cmd.get("rune",""))
			var sockets: Array=_instance(s,name).get("sockets",[]).duplicate(true)
			if kind=="socket":
				var rune: Dictionary=runes.get(rune_name,{})
				if rune.is_empty() or not GEAR._socket_ok(i["slot"],rune) or _count(s,rune_name)<1 or s["coins"]<20+int(rune["tier"])*10: return "rune_unavailable"
				if idx<sockets.size() and sockets[idx]: return "socket_occupied"
				for n in sockets:
					if n and runes.get(n,{}).get("family")==rune["family"]: return "rune_family_duplicate"
				var v: Dictionary=REWARD.instance(s,name)
				sockets.resize(maxi(sockets.size(),idx+1))
				sockets[idx]=rune_name
				v["sockets"]=sockets
				_deduct(s,rune_name,1)
				s["coins"]-=20+int(rune["tier"])*10
			else:
				if idx>=sockets.size() or not sockets[idx] or not runes.has(sockets[idx]) or s["coins"]<15: return "rune_unavailable"
				rune_name=sockets[idx]
				sockets[idx]=null
				s["coins"]-=15
				REWARD.instance(s,name)["sockets"]=sockets
				REWARD.give(c,s,rune_name,stamp,1,true)
		"salvage":
			if i.is_empty() or i.get("rewardOnly",false) or i.get("slot") not in _slots(c) or _count(s,name)<=maxi(1,maxi(REWARD.num(s.get("boundRewards",{}).get(name,0)),_protected(s,name))): return "item_protected"
			_deduct(s,name,1)
			REWARD.give(c,s,"Reclaimed Alloy",stamp,1+mini(3,int(i["rarity"])),true)
		"store_preset","apply_preset":
			var preset: String=str(cmd.get("name",""))
			if preset not in PRESETS: return "unknown_preset"
			if kind=="store_preset":
				REWARD.relic_state(s)["loadouts"][preset]=_gear_names(GEAR.equipped(c,s,s["equip"]))
			else:
				var saved: Variant=_side(s).get("loadouts",{}).get(preset)
				if not saved is Dictionary: return "missing_preset"
				var eligible: Dictionary=GEAR.equipped(c,s,saved)
				if eligible.size()!=saved.size(): return "preset_unavailable"
				s["equip"]=_gear_names(eligible)
		"outfit":
			var skill: String=str(cmd.get("skill",""))
			if skill not in c["skills"]: return "unknown_skill"
			q=REWARD.relic_state(s)
			if cmd.get("clear",false): q["outfits"].erase(skill)
			else:
				var worn: Dictionary=_gear_names(GEAR.equipped(c,s,s["equip"]))
				worn.erase("tool")
				q["outfits"][skill]=worn
		"cosmetic":
			if slot not in _slots(c): return "unknown_slot"
			q=REWARD.relic_state(s)
			if name.is_empty(): q["cosmetics"].erase(slot)
			elif slot=="head" and name=="hide": q["cosmetics"]["head"]="hide"
			else:
				var worn: Dictionary=_item(c,str(s["equip"].get(slot,"")))
				if i.is_empty() or i.get("cosmeticOnly",false) or i.get("slot")!=slot or not s["collection"].has(name) or (slot=="weapon" and (worn.is_empty() or worn.get("design")!=i.get("design"))): return "cosmetic_unavailable"
				q["cosmetics"][slot]=name
		"dye":
			if slot not in _slots(c): return "unknown_slot"
			q=REWARD.relic_state(s)
			if name.is_empty(): q["dyes"].erase(slot)
			else:
				if not c.get("relics",{}).get("dyes",{}).has(name) or not visual(c,s).get(slot) or s["coins"]<30 or _count(s,"Artisan Mark")<1 or q["dyes"].get(slot)==name: return "dye_unavailable"
				s["coins"]-=30
				_deduct(s,"Artisan Mark",1)
				q["dyes"][slot]=name
		_: return "unsupported_command"
	return ""
