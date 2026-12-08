extends RefCounted
# SK3: pure skin stats, named passive effects and earned-unlock projection.
# Native effects require a valid approved/owned skinsV1 selection; save migration remains separately gated.
const SKINS=preload("res://skin_rules.gd")
const LEVELS=preload("res://game_rules.gd")
const GEAR=preload("res://reward_gear.gd")
const PERKS={"fortitude":{"guard":0.12,"ward":0.10},"duelist":{"riposte":0.08},"relentless":{"combo":0.08},"swiftstep":{"dodge":0.10,"stamina":0.05},"shieldbreaker":{"break":0.20},"arcane_focus":{"precision":0.06,"resist":0.10},"steadfast":{"guardHeal":0.02},"frostbound":{"ward":0.25,"guard":0.10}}
# Deliberately excludes XP, economic multipliers and arbitrary user scripts.
const BOOSTS=["hp","precision","damage","stamina","guard","dodge","ward","resist","heal","heavy","special","riposte","combo","break","guardHeal"]
# type, range, cooldown, damage family. Distinct from the animation archetype.
const PROFILES={"unarmed":["unarmed",1.35,0.82,"crush"],"sword":["sword",2.25,0.92,"slash"],"dagger":["dagger",1.5,0.62,"pierce"],"axe":["axe",2.25,1.42,"crush"],"greatsword":["axe",2.5,1.42,"slash"],"hammer":["axe",2.25,1.42,"crush"],"polearm":["sword",2.8,1.12,"pierce"],"scythe":["axe",2.6,1.42,"slash"],"bow":["bow",5.5,1.05,"pierce"],"crossbow":["bow",5.5,1.35,"pierce"],"staff":["staff",5.5,1.20,"magic"]}

static func _number(v: Variant, maximum: float) -> float:
	if not (v is int or v is float) or not is_finite(float(v)):
		return 0.0
	return clampf(float(v),0.0,maximum)

static func _level(s: Dictionary,key: String) -> int:
	return LEVELS.level(float(s.get("xp",{}).get(key,0)))

const XP_SKILLS=["Attack","Strength","Defence","Hitpoints","Ranged","Prayer","Magic","Cooking","Woodcutting","Fletching","Fishing","Firemaking","Crafting","Smithing","Mining","Herblore","Agility","Thieving","Slayer","Farming","Runecraft","Hunter","Construction","Sailing"]

# Native selection is usable only after the future SK5 migration has persisted
# an approved, owned active ID. Missing/invalid state keeps legacy gear intact.
static func has_valid_equipped(catalogue: Dictionary,s: Dictionary) -> bool:
	var raw: Variant=s.get("skinsV1")
	if catalogue.get("schema")!=1 or not catalogue.get("skins") is Dictionary: return false
	if not raw is Dictionary or raw.get("version")!=1 or not raw.get("owned") is Array or not raw.get("active") is String: return false
	if not raw["owned"].has(catalogue.get("base")) or not raw["owned"].has(raw["active"]): return false
	for id in raw["owned"]:
		if not id is String: return false
	return SKINS.is_approved(catalogue,raw["active"])

# One non-stacking bonus per confirmed eligible reward. Candidates and the
# base skin are neutral until their native approval/equip gates are satisfied.
static func xp_award(catalogue: Dictionary,s: Dictionary,skill: String,amount: int) -> Dictionary:
	var base: int=maxi(0,amount)
	var neutral: Dictionary={"skinId":null,"base":base,"bonus":0,"total":base}
	if base<=0 or skill not in XP_SKILLS or not has_valid_equipped(catalogue,s): return neutral
	var record: Dictionary=SKINS.active_skin(catalogue,s)
	if record.is_empty() or record.get("xpRewardEnabled")!=true: return neutral
	var boosts: Variant=record.get("xpBoosts",{})
	if not boosts is Dictionary: return neutral
	var rate: Variant=boosts.get(skill)
	if not (rate is int or rate is float) or not is_finite(float(rate)) or float(rate)<=0.0: return neutral
	var percent: int=clampi(roundi(float(rate)*100.0),0,50)
	var bonus: int=floori(float(base)*float(percent)/100.0)
	return {"skinId":record["id"] if bonus>0 else null,"base":base,"bonus":bonus,"total":base+bonus}

static func cap_xp_award(award: Dictionary,current_xp: float) -> Dictionary:
	var base: int=maxi(0,int(award.get("base",0)))
	var bonus: int=maxi(0,int(award.get("bonus",0)))
	if not is_finite(current_xp): return {"skinId":null,"base":0,"bonus":0,"total":0}
	var room: int=maxi(0,floori(200000000.0-maxf(0.0,current_xp)))
	var base_credit: int=mini(base,room)
	var bonus_credit: int=mini(bonus,maxi(0,room-base_credit))
	return {"skinId":award.get("skinId") if bonus_credit>0 else null,"base":base_credit,"bonus":bonus_credit,"total":base_credit+bonus_credit}

static func effects(record: Dictionary) -> Dictionary:
	var out: Dictionary={}
	var boosts: Variant=record.get("boosts",{})
	if boosts is Dictionary:
		for key in BOOSTS:
			var value: float=_number(boosts.get(key),float(GEAR.EFFECT_CAPS[key]))
			if value>0.0: out[key]=value
	var perk: Variant=record.get("perk")
	if perk is String and PERKS.has(perk):
		for key in PERKS[perk]:
			out[key]=minf(float(GEAR.EFFECT_CAPS[key]),float(out.get(key,0))+float(PERKS[perk][key]))
	return out

static func stats(catalogue: Dictionary,s: Dictionary) -> Dictionary:
	var record: Dictionary=SKINS.active_skin(catalogue,s)
	if record.is_empty() or not record.get("combat") is Dictionary:
		return {}
	var combat: Dictionary=record["combat"]
	var archetype: String=str(combat.get("style",""))
	if not PROFILES.has(archetype): return {}
	if (archetype=="unarmed")!=(combat.get("weapon")==null): return {}
	var profile: Array=PROFILES[archetype]
	var ranged: bool=profile[0]=="bow"
	var magic: bool=profile[0]=="staff"
	var skill: int=_level(s,"Ranged" if ranged else "Magic" if magic else "Attack")
	var power: int=_level(s,"Ranged" if ranged else "Magic" if magic else "Strength")
	var fx: Dictionary=effects(record)
	var boosts: Variant=record.get("boosts",{})
	var defense: float=_number(boosts.get("defence"),0.15) if boosts is Dictionary else 0.0
	return {"skinId":record["id"],"skinPerk":record.get("perk"),"max":roundi((38+_level(s,"Hitpoints")*3)*(1+float(fx.get("hp",0)))),"accuracy":(skill*1.6+10)*(1+float(fx.get("precision",0))),"damage":roundi(7+power*0.68),"def":_level(s,"Defence")*1.05*(1+defense),"stamina":(60+_level(s,"Agility")*0.7)*(1+float(fx.get("stamina",0))),"prayer":25+_level(s,"Prayer")*0.75,"type":profile[0],"weaponClass":archetype,"range":profile[1],"cooldown":profile[2],"style":profile[3],"heal":12+floori(_level(s,"Cooking")*0.32+_level(s,"Herblore")*0.18),"slayer":_level(s,"Slayer"),"resist":_level(s,"Magic")*0.18,"agility":_level(s,"Agility"),"fx":fx}

# Changing skin cannot restore HP, including after switching back or while dead.
static func swap_hp(current: float, old_max: float,new_max: float) -> int:
	if not is_finite(current) or not is_finite(old_max) or not is_finite(new_max) or old_max<=0 or new_max<=0: return 0
	if current<=0: return 0
	return maxi(0,floori(minf(minf(current,new_max),current/old_max*new_max)))

# Unlock only from confirmed progression evidence, never a caller-provided event.
# Existing earned records and inventory stay intact. The catalogue is author-owned.
static func earned(catalogue: Dictionary,game: Dictionary,s: Dictionary) -> Array:
	var result: Array=[]
	var owned: Array=SKINS.view(catalogue,s)["owned"]
	if not catalogue.get("skins") is Dictionary: return result
	for id in catalogue["skins"]:
		if owned.has(id) or not SKINS.is_approved(catalogue,id): continue
		var record: Dictionary=catalogue["skins"][id]
		var unlock: Variant=record.get("unlock")
		if not unlock is Dictionary or not unlock.get("id") is String: continue
		var key: String=unlock["id"]
		match unlock.get("type"):
			"quest":
				var receipts: Variant=s.get("questCompletions",{})
				if receipts is Dictionary and receipts.get(key) is Dictionary and LEVELS.done(game,s,key): result.append(id)
			"boss":
				var victories: Variant=s.get("bossVictories",{})
				if not victories is Dictionary or victories.get(key)!=true: continue
				for d in game.get("combat",{}).get("catalog",{}).get("all",[]):
					if d.get("id")==key and d.get("boss")==true:
						result.append(id)
						break
	result.sort()
	return result

# Fixture/domain reducer only. Caller must commit via a future authorized transition.
static func grant_earned(catalogue: Dictionary,game: Dictionary,s: Dictionary) -> Dictionary:
	var result: Dictionary=s.duplicate(true)
	var unlocks: Array=earned(catalogue,game,s)
	if unlocks.is_empty(): return {"state":result,"unlocked":[]}
	var raw: Variant=s.get("skinsV1",{"version":1,"owned":[],"active":catalogue.get("base")})
	if not raw is Dictionary or raw.get("version")!=1 or not raw.get("owned") is Array: return {}
	for id in raw["owned"]:
		if not id is String: return {}
	var next: Dictionary=raw.duplicate(true)
	var owned: Array=[catalogue["base"]]
	for id in next["owned"]+unlocks:
		if not owned.has(id): owned.append(id)
	next["owned"]=owned
	next["active"]=SKINS.view(catalogue,s)["active"]
	result["skinsV1"]=next
	return {"state":result,"unlocked":unlocks}
