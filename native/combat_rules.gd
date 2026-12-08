extends RefCounted
# Exact original v56 combat math and v66 guardian attack patterns.
# Pure simulation: no network, rewards, input or rendering dependencies.
const RULES=preload("res://game_rules.gd")
const GEAR=preload("res://reward_gear.gd")
const SKIN_COMBAT=preload("res://skin_combat.gd")
const SKIN_RULES=preload("res://skin_rules.gd")
static var _skin_catalogue_cache: Dictionary={}

static func _skin_catalogue() -> Dictionary:
	if _skin_catalogue_cache.is_empty(): _skin_catalogue_cache=SKIN_RULES.load_catalog()
	return _skin_catalogue_cache
const PATTERNS={"alderwick":["core","armor","sweep"],"barleyfield":["sweep","lunge","core"],"market":["armor","parry","bolt"],"briarwood":["root","sweep","core"],"eastmere":["dive","tide","sweep"],"mossfen":["poison","root","summon"],"frostpine":["frost","core","frost"],"greywatch":["parry","sweep","armor"],"brickwright":["repair","pulse","core"],"amber":["illusion","root","illusion"],"tide":["tide","bolt","dive"],"verdant":["growth","root","pulse"],"crown":["stars","armor","frost","growth","core","tide"]}
const SHAPES={"mage":["bolt","bolt","poison"],"wolf":["pack","lunge","bite"],"fox":["lunge","bite","lunge"],"spider":["venom","lunge","venom"],"knight":["parry","sweep","parry"],"ghost":["bolt","root","bolt"],"golem":["core","armor","sweep"],"archer":["bolt","lunge","bolt"]}

static func catalog(c: Dictionary) -> Dictionary:
	return c.get("combat",{}).get("catalog",{})

static func definition(c: Dictionary,id: String) -> Dictionary:
	for d in catalog(c).get("all",[]):
		if d["id"]==id: return d
	return {}

static func mode(c: Dictionary,id: String) -> Dictionary:
	for m in catalog(c).get("modes",[]):
		if m["id"]==id: return m
	return {}

static func weapon(name: String) -> String:
	var lower: String=name.to_lower()
	for pair in [["bow","bow","crossbow"],["staff","staff","wand","sceptre"],["axe","axe","hammer","mace","maul","scythe"],["dagger","dagger","knife"]]:
		for word in pair.slice(1):
			if word in lower: return pair[0]
	return "sword"

static func _level(s: Dictionary,k: String) -> int:
	return RULES.level(float(s.get("xp",{}).get(k,0)))

static func _weight(i: Dictionary) -> float:
	return maxf(0,float(i.get("combatPower",i.get("l",0))))

static func stats(c: Dictionary,s: Dictionary,skin_catalogue: Dictionary={}) -> Dictionary:
	# Legacy equipment remains the default until a valid approved/owned native skin is selected.
	if not skin_catalogue.is_empty(): return SKIN_COMBAT.stats(skin_catalogue,s)
	var native_skins: Dictionary=_skin_catalogue()
	if SKIN_COMBAT.has_valid_equipped(native_skins,s): return SKIN_COMBAT.stats(native_skins,s)
	var gear: Dictionary=GEAR.equipped(c,s,s.get("equip",{}))
	var w: Dictionary=gear.get("weapon",{})
	var profile: Dictionary=c.get("relics",{}).get("profiles",{}).get(w.get("weaponClass"),{})
	var type: String=profile.get("type",weapon(w.get("n","")))
	var ranged: bool=type=="bow"
	var magic: bool=type=="staff"
	var skill: int=_level(s,"Ranged" if ranged else "Magic" if magic else "Attack")
	var power: int=_level(s,"Ranged" if ranged else "Magic" if magic else "Strength")
	var armor: float=0
	for k in ["shield","body","head","legs","hands","feet","cape","ring","neck"]:
		armor+=_weight(gear.get(k,{}))*(0.19 if k in ["body","shield"] else 0.075)
	var fx: Dictionary=GEAR.effects(c,s,gear,"")
	return {"max":roundi((38+_level(s,"Hitpoints")*3)*(1+float(fx.get("hp",0)))),"accuracy":(skill*1.6+_weight(w)*0.9+10)*(1+float(fx.get("precision",0))),"damage":roundi(7+power*0.68+_weight(w)*0.50),"def":_level(s,"Defence")*1.05+armor,"stamina":(60+_level(s,"Agility")*0.7)*(1+float(fx.get("stamina",0))),"prayer":25+_level(s,"Prayer")*0.75,"type":type,"weaponClass":w.get("weaponClass",type),"range":profile.get("range",5.5 if ranged or magic else 1.5 if type=="dagger" else 2.25),"cooldown":profile.get("cooldown",1.42 if type=="axe" else 0.62 if type=="dagger" else 1.05 if ranged else 1.20 if magic else 0.92),"style":profile.get("style","magic" if magic else "pierce" if ranged or type=="dagger" else "crush" if type=="axe" else "slash"),"heal":12+floori(_level(s,"Cooking")*0.32+_level(s,"Herblore")*0.18),"slayer":_level(s,"Slayer"),"resist":_level(s,"Magic")*0.18,"agility":_level(s,"Agility"),"fx":fx}

static func damage(s: Dictionary,e: Dictionary,action: String,roll: float,spread: float,extra: float=0) -> int:
	var heavy: bool=action=="heavy"
	var special: bool=action=="special"
	var accuracy: float=clampf(0.79+(float(s["accuracy"])-float(e["def"])*1.5)/240+(-0.07 if heavy else 0.0),0.55,0.98)
	if roll>accuracy and not special: return 0
	var fx: Dictionary=s.get("fx",{})
	var v: float=float(s["damage"])*(1+minf(0.15,float(fx.get("damage",0))+(float(fx.get("heavy",0)) if heavy else float(fx.get("special",0)) if special else 0.0)+extra))*(1.65 if heavy else 2.05 if special else 1.0)*(1.23 if s["style"]==e["weak"] else 1.0)*(1+minf(0.15,float(s["slayer"])*0.0015))
	return maxi(1,roundi(v*(0.88+spread*0.24)*100/(100+float(e["def"])*0.65)))

static func incoming(s: Dictionary,e: Dictionary,m: Dictionary,guard: bool=false,prayer: bool=false,factor: float=1) -> int:
	var bolt: bool=e["mechanic"]=="bolt"
	return maxi(1,roundi(float(e["atk"])*float(m["damage"])*factor*100/(100+float(s["def"])*1.35+(float(s["resist"]) if bolt else 0.0))*(0.32 if guard else 1.0)*(0.64 if prayer else 1.0)*(1-float(s.get("fx",{}).get("resist",0)) if bolt else 1.0)))

static func new_enemy(d: Dictionary,m: Dictionary,rare: bool=false) -> Dictionary:
	var maximum: int=roundi(float(d["hp"])*float(m["hp"])*(1.35 if rare else 1.0))
	return {"def":d,"mode":m,"rare":rare,"max":maximum,"hp":maximum,"phase":1,"shield":0,"turn":0,"state":"idle","timer":0,"cool":0,"expose":0,"hit":0,"dead":0}

static func phase(e: Dictionary) -> bool:
	var ratio: float=float(e["hp"])/float(e["max"])
	var next: int=3 if ratio<=0.28 else 2 if ratio<=0.62 else 1
	var changed: bool=next>int(e["phase"])
	e["phase"]=maxi(int(e["phase"]),next)
	return changed

static func intent(c: Dictionary,e: Dictionary) -> Dictionary:
	var d: Dictionary=e["def"]
	var keys: Array=SHAPES.get(d["shape"],[d["mechanic"],"sweep","lunge"])
	var turn: int=int(e["turn"])
	var key: String=d["mechanic"] if turn%3==0 or (d["boss"] and e["phase"]>1) else keys[turn%3]
	if d["boss"] and PATTERNS.has(d["gate"]):
		var pattern: Array=PATTERNS[d["gate"]]
		key=pattern[turn%pattern.size()]
	var intents: Dictionary=catalog(c)["intents"]
	if not intents.has(key): key=d["mechanic"]
	var row: Array=intents[key]
	return {"key":key,"name":row[0],"desc":row[1],"kind":row[2],"wind":(1.35 if d["boss"] else 0.95)*float(e["mode"]["time"])/(1+(float(e["phase"])-1)*0.14),"radius":float(d["radius"])+(float(e["phase"])-1)*0.30}

static func begin(c: Dictionary,e: Dictionary,p: Vector2) -> Dictionary:
	var a: Dictionary=intent(c,e)
	e["state"]="windup"
	e["timer"]=a["wind"]
	e["intent"]=a.duplicate(true)
	e["intent"]["x"]=p.x
	e["intent"]["z"]=p.y
	if a["kind"] in ["armor","dive","summon","repair","growth","illusion"]:
		e["shield"]=maxi(int(e["shield"]),roundi(float(e["max"])*(0.10 if e["def"]["boss"] else 0.08)))
	return a

static func strike(e: Dictionary,s: Dictionary,action: String,roll: float,spread: float) -> Dictionary:
	var fx: Dictionary=s.get("fx",{})
	var extra: float=(float(fx.get("riposte",0)) if e.get("relicRiposte",false) else 0.0)+(float(fx.get("combo",0)) if int(e.get("relicHits",0))%3==2 else 0.0)
	var d: int=damage(s,e["def"],action,roll,spread,extra)
	if e["state"]=="windup" and e.get("intent",{}).get("kind")=="parry" and action!="heavy":
		return {"damage":0,"reflected":true}
	if e["shield"]>0:
		var absorb: int=mini(int(e["shield"]),roundi(d*(2 if action=="heavy" else 1)*(1+float(fx.get("break",0)))))
		e["shield"]-=absorb
		d=maxi(0,d-ceili(absorb/2.0) if action=="heavy" else d-absorb)
	if e["expose"]>0: d=roundi(d*1.4)
	e["hp"]=maxi(0,int(e["hp"])-d)
	if d>0:
		e["relicHits"]=int(e.get("relicHits",0))+1
		e["relicRiposte"]=false
	if d>0 and action=="special" and fx.get("control",0)>0 and not e["def"]["boss"] and e["state"]=="windup":
		e["state"]="recover";e["timer"]=0.85;e["expose"]=0.6;e["shield"]=0
	if action=="heavy" and e["state"]=="windup" and e.get("intent",{}).get("kind") in ["pulse","repair","growth","summon","armor"]:
		e["state"]="recover";e["timer"]=0.9;e["expose"]=1.5;e["shield"]=0
	phase(e)
	e["hit"]=0.24
	return {"damage":d,"reflected":false}

static func resolve(e: Dictionary,s: Dictionary,p: Vector2,guard: bool,prayer: bool,dodge: bool) -> Dictionary:
	var a: Dictionary=e["intent"]
	var close: bool=p.distance_to(Vector2(e["x"],e["z"]))<=float(a["radius"])
	var marked: bool=p.distance_to(Vector2(a["x"],a["z"]))<=float(a["radius"])
	var hit: bool=marked if a["kind"] in ["charge","bolt","poison","root","stars","tide","frost","core","illusion"] else close
	var hurt: int=incoming(s,e["def"],e["mode"],guard,prayer,1.1+(float(e["phase"])-1)*0.16 if e["def"]["boss"] else 1.0) if hit and not dodge else 0
	if a["kind"] in ["repair","growth"] and e["shield"]>0:
		e["hp"]=mini(int(e["max"]),int(e["hp"])+roundi(float(e["max"])*0.075))
	e["shield"]=0
	e["state"]="recover"
	e["timer"]=1.0 if e["def"]["boss"] else 0.63
	e["expose"]=2.4 if a["kind"] in ["core","dive","illusion"] else 0.6
	var fx: Dictionary=s.get("fx",{})
	var heal: int=maxi(1,floori(float(s["max"])*float(fx.get("guardHeal",0)))) if guard and hurt>0 and fx.get("guardHeal",0)>0 and int(e["turn"])%3==0 else 0
	if guard and hurt>0 and fx.get("riposte",0)>0: e["relicRiposte"]=true
	e["turn"]+=1
	return {"hurt":hurt,"heal":heal,"status":a["kind"] if hurt>0 and not guard and not prayer and a["kind"] in ["poison","frost","root"] else null}
