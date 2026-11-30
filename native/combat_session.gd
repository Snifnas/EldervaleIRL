extends RefCounted
# One encounter owns a private candidate; the world accepts snapshots only
# from this controller, never a generic grant-victory command.
const RULES=preload("res://combat_rules.gd")
const LEDGER=preload("res://combat_progress.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")
const SAVE=preload("res://save_contract.gd")
var c: Dictionary={}
var s: Dictionary={}
var e: Dictionary={}
var stats: Dictionary={}
var run: Dictionary={}
var stamina: float=0
var energy: float=0
var charge: int=0
var outcome: String=""
var note: String=""
var result: Dictionary={}
var base_revision: String=""
var rng:=RandomNumberGenerator.new()
var original_xp: Dictionary={}

func start(catalog: Dictionary,previous: Dictionary,site_id: String,mode_id: String,now: int,revision: String,seed_value: int) -> bool:
	if not e.is_empty() or not SAVE.valid_state(previous,catalog.get("skills",[])): return false
	var site: Dictionary={}
	for row in catalog.get("combat",{}).get("sites",[]):
		if row["id"]==site_id:
			site=row.duplicate(true)
			break
	if site.is_empty(): return false
	c=catalog
	s=previous.duplicate(true)
	original_xp=s["xp"].duplicate(true)
	var d: Dictionary=RULES.definition(c,site["def"])
	var m: Dictionary=RULES.mode(c,mode_id)
	if d.is_empty() or m.is_empty(): return false
	var status: String=LEDGER.status(c,s,site_id,now)
	if status=="cleared" or status=="recovering":
		if int(s.get("combatV56",{}).get("kills",{}).get(d["id"],0))<1: return false
		site["practice"]=true
	elif status not in ["active","memory"]: return false
	stats=RULES.stats(c,s)
	LEDGER.state(s,int(stats["max"]))
	run=LEDGER.allocate(c,s,site,m,now)
	if run.is_empty(): return false
	e=RULES.new_enemy(d,m,site.get("rare",false))
	e["site"]=site
	e["x"]=0
	e["z"]=0
	var x: Dictionary=LEDGER.state(s,int(stats["max"]))
	x["seen"][d["id"]]=true
	x["studied"][d["id"]]=true
	stamina=stats["stamina"]
	energy=stats["prayer"]
	base_revision=revision
	rng.seed=seed_value
	RULES.begin(c,e,Vector2.ZERO)
	note="Read the intent. Choose an action."
	return true

func hp() -> float:
	return float(s.get("combatV56",{}).get("hp",0))

func foods() -> Array:
	var available: Array=[]
	for name in s.get("inventory",{}):
		var i: Dictionary=c.get("items",{}).get(name,{})
		if i.get("slot")=="food" and s["inventory"][name]>0: available.append(name)
	available.sort_custom(func(a: String,b: String): return float(c["items"][a].get("l",0))>float(c["items"][b].get("l",0)))
	return available

func can_action(action: String) -> bool:
	if e.is_empty() or not outcome.is_empty(): return false
	match action:
		"attack": return true
		"heavy": return stamina>=12
		"guard": return stamina>=8*(1-float(stats["fx"].get("guard",0)))
		"dodge": return stamina>=13*(1-float(stats["fx"].get("dodge",0)))
		"prayer": return energy>=8
		"special": return charge>=3
		"food": return hp()<float(stats["max"]) and not foods().is_empty()
	return false

func _hurt(n: int) -> void:
	run["damage"]+=n
	s["combatV56"]["hp"]=maxf(0,hp()-n)

func _award(now: int) -> bool:
	var r: Dictionary=LEDGER.finish(c,s,e,run,now,rng.randf(),rng.randf())
	if r.is_empty(): return false
	var stamp: String=r["record"]["t"]
	var names: PackedStringArray=[]
	for row in r["loot"]:
		names.append(str(row[1])+" × "+str(row[0]))
		var item: Dictionary=c.get("items",{}).get(row[0],{})
		if item.get("relic65",false) and item.get("slot") in c.get("relics",{}).get("slots",[]):
			var inst: Dictionary=REWARD.instance(s,row[0],stamp)
			if not inst.get("obtained"): inst["obtained"]=stamp
	var d: Dictionary=e["def"]
	if r["first"]: REWARD.milestone(c,s,"combat:"+str(d["id"])+(":rare" if e["rare"] else ""),"boss" if d["boss"] else "combat",d["name"]," · ".join(names)+" · "+str(r["coins"])+" gp",stamp)
	if r["challenge"]!=null: REWARD.milestone(c,s,"challenge:"+str(d["id"])+":"+str(e["mode"]["id"]),"boss",str(d["name"])+" · "+str(e["mode"]["name"]),r["challenge"],stamp)
	if d["boss"] and run["food"]==0: s["combatV56"]["challenges"][d["id"]]["noFood"]=true
	if r["secured"]:
		var title: String=d["gate"]
		for region in c.get("regions",[]):
			if region["id"]==d["gate"]: title=region["name"]
		REWARD.milestone(c,s,"security:"+str(d["gate"]),"discovery",title+" secured","All regional threats and the champion resolved",stamp)
	QUEST.message(s,"VICTORY: "+str(d["name"])+" · "+str(r["coins"])+" gp · "+", ".join(names),"rare",stamp)
	REWARD.diaries(c,s,stamp)
	result=r
	outcome="Victory"
	note="Victory recorded · "+str(r["coins"])+" gp · "+", ".join(names)
	return true

func turn(action: String,now: int) -> bool:
	if not can_action(action): return false
	var before: int=int(e["hp"])
	var guarded: bool=false
	var ward: bool=false
	var evade: bool=false
	var hit: int=0
	match action:
		"food":
			if LEDGER.consume(c,s,foods()[0],stats)<=0: return false
			run["food"]+=1
		"guard":
			stamina-=8*(1-float(stats["fx"].get("guard",0)))
			run["guards"]+=1
			guarded=true
			charge=mini(3,charge+1)
		"dodge":
			stamina-=13*(1-float(stats["fx"].get("dodge",0)))
			run["dodges"]+=1
			evade=true
		"prayer":
			energy-=8
			ward=true
			guarded=true
		_:
			if action=="heavy": stamina-=12
			if action=="special": charge=0
			else: charge=mini(3,charge+1)
			var strike: Dictionary=RULES.strike(e,stats,action,rng.randf(),rng.randf())
			if strike["reflected"]: _hurt(RULES.incoming(stats,e["def"],e["mode"],false,false,0.35))
	if e["hp"]<=0 and hp()>0:
		if not _award(now):
			outcome="Invalidated"
			note="Encounter no longer eligible."
		return true
	if e["state"]=="windup":
		var impact: Dictionary=RULES.resolve(e,stats,Vector2.ZERO,guarded,ward,evade)
		hit=impact["hurt"]
		_hurt(hit)
		if hp()>0 and impact["heal"]>0: s["combatV56"]["hp"]=minf(stats["max"],hp()+impact["heal"])
	if hp()<=0:
		s["combatV56"]["deaths"]+=1
		s["combatV56"]["hp"]=stats["max"]
		outcome="Defeat"
		note="Returned to safety; earned progress remains intact."
		return true
	stamina=minf(stats["stamina"],stamina+9)
	e["expose"]=maxf(0,float(e["expose"])-0.4)
	note=("Dealt "+str(before-int(e["hp"]))+". " if before>int(e["hp"]) else "")+("Took "+str(hit)+"." if hit>0 else "Attack avoided or interrupted.")
	RULES.begin(c,e,Vector2.ZERO)
	return true

func retreat() -> void:
	if outcome.is_empty():
		outcome="Retreated"
		note="Encounter abandoned. No victory rewards."

func snapshot() -> Dictionary:
	if s.is_empty() or not SAVE.same_json(s["xp"],original_xp): return {}
	return s.duplicate(true)
