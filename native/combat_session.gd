extends RefCounted
# One encounter owns a private candidate; the world accepts snapshots only
# from this controller, never a generic grant-victory command.
const RULES=preload("res://combat_rules.gd")
const LEDGER=preload("res://combat_progress.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")
const SAVE=preload("res://save_contract.gd")
const TIMING=preload("res://combat_timing.gd")
const SKIN=preload("res://skin_combat.gd")
var skin_fixture_catalogue: Dictionary={}
var live: bool=false
var pending: Dictionary={}
var guard_time: float=0
var dodge_time: float=0
var ward_time: float=0
var cooldown: float=0
var food_cooldown: float=0
var status: String=""
var status_time: float=0
var attack_serial: int=0
var enemy_speed: float=0
var event_serial: int=0
var last_event: String=""
var events: Array=[]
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

var start_error: String="Encounter unavailable."

# A separately identified disposable encounter. Its state is never returned by snapshot().
func start_skin_fixture(catalog: Dictionary,previous: Dictionary,site_id: String,mode_id: String,now: int,revision: String,seed_value: int,skins: Dictionary) -> bool:
	if not revision.begins_with("skin-fixture:") or skins.is_empty() or not s.is_empty() or not e.is_empty(): return false
	if SKIN.stats(skins,previous).is_empty(): return false
	skin_fixture_catalogue=skins.duplicate(true)
	if start(catalog,previous,site_id,mode_id,now,revision,seed_value): return true
	skin_fixture_catalogue={}
	return false

func start(catalog: Dictionary,previous: Dictionary,site_id: String,mode_id: String,now: int,revision: String,seed_value: int) -> bool:
	start_error="Your character data is not ready. Refresh your account."
	if not e.is_empty() or not SAVE.valid_state(previous,catalog.get("skills",[])): return false
	start_error="This creature has no combat encounter."
	var site: Dictionary={}
	for row in LEDGER.sites(catalog):
		if row["id"]==site_id and not row.get("observe",false):
			site=row.duplicate(true)
			break
	if site.is_empty(): return false
	c=catalog
	s=previous.duplicate(true)
	original_xp=s["xp"].duplicate(true)
	var d: Dictionary=site.get("variant",RULES.definition(c,site["def"]))
	var m: Dictionary=RULES.mode(c,mode_id)
	if d.is_empty() or m.is_empty():
		start_error="Creature or difficulty definition is unavailable."
		return false
	if not LEDGER.site_visible(c,s,site,now):
		start_error="This rare variant unlocks after defeating the standard creature." if site.get("rare",false) and not site.has("legend") and LEDGER.status(c,s,site_id,now)=="hidden" else "This legendary challenge has its own discovery requirements." if site.has("legend") else "This creature is in a region you have not unlocked."
		return false
	if site.has("legend") and m["id"]!=RULES.catalog(c)["modes"][2]["id"]:
		start_error="This legendary challenge requires its authored difficulty."
		return false
	var status: String=LEDGER.status(c,s,site_id,now)
	if status=="cleared" or status=="recovering":
		if int(s.get("combatV56",{}).get("kills",{}).get(d["id"],0))<1:
			start_error="This creature is recovering. Try another creature."
			return false
		site["practice"]=true
	elif status not in ["active","memory"]:
		start_error="This creature is "+status+"."
		return false
	stats=RULES.stats(c,s,skin_fixture_catalogue)
	if stats.is_empty(): return false
	LEDGER.state(s,int(stats["max"]))
	run=LEDGER.allocate(c,s,site,m,now)
	if run.is_empty():
		start_error="Complete the region’s lore investigation before fighting its boss." if d.get("boss",false) else "Encounter could not be initialized. Refresh the character and try again."
		return false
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
	if run.get("legend")!=null:
		var legend: Dictionary=LEDGER.legend(c,run["legend"])
		REWARD.milestone(c,s,"legend:"+str(run["legend"]),"discovery",legend["name"],legend["reward"]+" · Legendary encounter complete",stamp)
	if d["boss"] and run["food"]==0: s["combatV56"]["challenges"][d["id"]]["noFood"]=true
	if r["secured"]:
		var title: String=d["gate"]
		for region in c.get("regions",[]):
			if region["id"]==d["gate"]: title=region["name"]
		REWARD.milestone(c,s,"security:"+str(d["gate"]),"discovery",title+" secured","All regional threats and the champion resolved",stamp)
	QUEST.message(s,"VICTORY: "+str(d["name"])+" · "+str(r["coins"])+" gp · "+", ".join(names),"rare",stamp)
	REWARD.diaries(c,s,stamp)
	if not skin_fixture_catalogue.is_empty() and not run.get("practice",false):
		var grants: Dictionary=SKIN.grant_earned(skin_fixture_catalogue,c,s)
		if not grants.is_empty():
			s=grants["state"]
			r["unlockedSkins"]=grants["unlocked"]
			for id in grants["unlocked"]:
				names.append("Skin unlocked: "+str(skin_fixture_catalogue["skins"][id].get("name",id)))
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
	pending.clear()
	if outcome.is_empty():
		outcome="Retreated"
		note="Encounter abandoned. No victory rewards."

func fixture_snapshot() -> Dictionary:
	if skin_fixture_catalogue.is_empty() or not base_revision.begins_with("skin-fixture:") or s.is_empty() or not SAVE.same_json(s["xp"],original_xp): return {}
	return s.duplicate(true)

func snapshot() -> Dictionary:
	if not skin_fixture_catalogue.is_empty(): return {}
	if s.is_empty() or not SAVE.same_json(s["xp"],original_xp): return {}
	return s.duplicate(true)

func begin_live() -> void:
	live=true
	e["x"]=e["site"]["x"]
	e["z"]=e["site"]["z"]
	e["state"]="idle"
	e["timer"]=0
	e["shield"]=0
	e.erase("intent")
	note="Approach and attack. Read the telegraphs."

func enemy_position() -> Vector2:
	return Vector2(e.get("x",0),e.get("z",0))

func site_position() -> Vector2:
	return Vector2(e["site"]["x"],e["site"]["z"])

func cancel_motion() -> void:
	pending.clear()

func _event(kind: String,damage: int=0,source: String="player") -> void:
	event_serial+=1
	last_event=kind
	var intent: Dictionary=e.get("intent",{})
	events.append({"serial":event_serial,"kind":kind,"damage":damage,"enemy":enemy_position(),"type":stats.get("type","sword"),"action":pending.get("action",""),"travel":maxf(0.0,float(pending.get("contact",0))-float(pending.get("release",0))),"source":source,"intent":str(intent.get("kind","")),"phase":int(e.get("phase",1)),"attack_id":attack_serial})
	if events.size()>64: events.pop_front()

func drain_events() -> Array:
	var batch: Array=events
	events=[]
	return batch

func can_live_action(action: String) -> bool:
	if not live or not can_action(action): return false
	match action:
		"attack","heavy","special": return cooldown<=0.0 and pending.is_empty()
		"guard": return guard_time<=0.0
		"dodge": return dodge_time<=0.0
		"prayer": return ward_time<=0.0
		"food": return food_cooldown<=0.0
	return false

func live_action(action: String,p: Vector2,line: Callable) -> bool:
	if not can_live_action(action): return false
	match action:
		"guard":
			if not can_action(action): return false
			stamina-=8*(1-float(stats["fx"].get("guard",0)))
			run["guards"]+=1
			if not pending.get("impacted",false): cancel_motion()
			guard_time=1.5
			note="Guard raised."
			_event("guard")
			return true
		"dodge":
			if not can_action(action): return false
			stamina-=13*(1-float(stats["fx"].get("dodge",0)))
			run["dodges"]+=1
			if not pending.get("impacted",false): cancel_motion()
			dodge_time=0.70
			note="Evasive step."
			_event("dodge")
			return true
		"prayer":
			if not can_action(action): return false
			energy-=8
			ward_time=6
			note="Protective ward."
			_event("ward")
			return true
		"food":
			if food_cooldown>0 or not can_action(action): return false
			if LEDGER.consume(c,s,foods()[0],stats)<=0: return false
			run["food"]+=1
			food_cooldown=2
			note="Recovered health."
			_event("heal")
			return true
	if action not in ["attack","heavy","special"] or not can_action(action): return false
	if cooldown>0 or not pending.is_empty(): return false
	if p.distance_to(enemy_position())>float(stats["range"])+float(e["def"]["size"])*0.20:
		note="Move closer to attack."
		return false
	if not line.call(p,enemy_position()):
		note="Target obstructed."
		return false
	if action=="heavy": stamina-=12
	if action=="special": charge=0
	else: charge=mini(3,charge+1)
	pending=TIMING.plan(stats["type"],action,float(stats["cooldown"]))
	pending["runId"]=run["id"]
	if not skin_fixture_catalogue.is_empty(): pending["animationRole"]=TIMING.attack_role(str(stats["weaponClass"]),action)
	cooldown=pending["total"]
	note="Preparing "+action+"…"
	_event("prepare")
	return true

func _move_enemy(goal: Vector2,dt: float,speed: float,mode: String,walkable: Callable,safe: Callable) -> void:
	var p: Vector2=enemy_position()
	var direction: Vector2=goal-p
	if direction.length()<0.09:
		enemy_speed=0
		if mode!="recover": e["state"]="idle"
		return
	enemy_speed=lerpf(enemy_speed,speed,1-exp(-dt*9))
	var distance: float=minf(direction.length(),dt*enemy_speed)
	for angle in [0.0,0.5,-0.5,1.2,-1.2]:
		var next: Vector2=p+direction.normalized().rotated(angle)*distance
		if next.distance_to(site_position())>9 or safe.call(next) or not walkable.call(next): continue
		e["x"]=next.x
		e["z"]=next.y
		e["heading"]=atan2(next.x-p.x,next.y-p.y)
		e["state"]=mode
		return
	enemy_speed=0
	if mode!="recover": e["state"]="idle"

func _check_defeat() -> bool:
	if hp()>0: return false
	cancel_motion()
	s["combatV56"]["deaths"]+=1
	s["combatV56"]["hp"]=stats["max"]
	outcome="Defeat"
	note="Returned to safety; earned progress remains intact."
	_event("defeat")
	return true

# Fixed 30 Hz caller. Every contact is consumed once, even when it misses.
func live_step(dt: float,p: Vector2,walkable: Callable,line: Callable,safe: Callable,now: int) -> void:
	if not live or not outcome.is_empty(): return
	if safe.call(p) or p.distance_to(site_position())>13:
		retreat()
		note="Returned to safety / left enemy territory."
		return
	guard_time=maxf(0,guard_time-dt)
	dodge_time=maxf(0,dodge_time-dt)
	ward_time=maxf(0,ward_time-dt)
	cooldown=maxf(0,cooldown-dt)
	food_cooldown=maxf(0,food_cooldown-dt)
	stamina=minf(stats["stamina"],stamina+dt*5)
	e["hit"]=maxf(0,float(e["hit"])-dt)
	e["expose"]=maxf(0,float(e["expose"])-dt)
	if status_time>0:
		var old: float=status_time
		status_time=maxf(0,status_time-dt)
		if status=="poison" and floori(old)!=floori(status_time):
			_hurt(2)
			if _check_defeat(): return
		if status_time==0: status=""
	if not pending.is_empty():
		if pending.get("runId")!=run["id"]: cancel_motion()
		else:
			for event in TIMING.advance(pending,dt):
				if event=="release": _event("release")
				elif event=="impact":
					if p.distance_to(enemy_position())>float(stats["range"])+float(e["def"]["size"])*0.20 or not line.call(p,enemy_position()):
						note="Attack missed: target out of reach."
						_event("miss")
						continue
					var old_phase: int=int(e["phase"])
					var old_state: String=str(e["state"])
					var hit: Dictionary=RULES.strike(e,stats,pending["action"],rng.randf(),rng.randf())
					if bool(e["def"]["boss"]) and int(e["phase"])>old_phase and int(e["hp"])>0: _event("phase",0,"enemy")
					if old_state=="windup" and e["state"]=="recover": _event("interrupt",0,"enemy")
					note="Parried. Use a heavy strike." if hit["reflected"] else "Hit for "+str(hit["damage"]) if hit["damage"]>0 else "Miss or shield absorbed the strike."
					_event("hit" if hit["damage"]>0 else "block",int(hit["damage"]))
					if hit["reflected"]: _hurt(RULES.incoming(stats,e["def"],e["mode"],false,false,0.35))
					if _check_defeat(): return
					if e["hp"]<=0:
						cancel_motion()
						if not _award(now):
							outcome="Invalidated"
							note="Encounter no longer eligible."
						_event("victory")
						return
				elif event=="end": cancel_motion()
	if e["state"]=="windup":
		e["timer"]-=dt
		if e["timer"]<=0:
			var avoided: bool=dodge_time>0 or not line.call(p,enemy_position())
			_event("enemy_release",0,"enemy")
			var impact: Dictionary=RULES.resolve(e,stats,p,guard_time>0,ward_time>0,avoided)
			if impact["status"]!=null:
				status=impact["status"]
				status_time=(5.0 if status=="poison" else 3.0)*(1-float(stats["fx"].get("ward",0)))
			_hurt(impact["hurt"])
			note="Took "+str(impact["hurt"])+" damage." if impact["hurt"]>0 else "Attack avoided."
			var feedback: String="take" if impact["hurt"]>0 else "block" if not avoided and (guard_time>0 or ward_time>0) else "evade"
			_event(feedback,int(impact["hurt"]),"enemy")
			if _check_defeat(): return
			if impact["heal"]>0: s["combatV56"]["hp"]=minf(stats["max"],hp()+impact["heal"])
	elif e["state"]=="recover":
		e["timer"]-=dt
		if e["def"]["shape"] in ["archer","mage"] and p.distance_to(enemy_position())<3.2 and e["timer"]>0.15:
			_move_enemy(enemy_position()*2-p,dt,0.85,"recover",walkable,safe)
		if e["timer"]<=0: e["state"]="idle"
	else:
		var attack_range: float=4.2 if e["def"]["mechanic"] in ["bolt","frost","stars","tide"] else float(e["def"]["radius"])*0.88
		if p.distance_to(enemy_position())>attack_range or not line.call(p,enemy_position()):
			_move_enemy(p,dt,float(e["def"]["speed"])*(1.2 if e["phase"]==3 else 1.0),"chase",walkable,safe)
		else:
			if e["def"]["shape"] in ["wolf","fox","spider"] and int(e["turn"])%3==1 and e.get("circleTurn",-1)!=e["turn"]:
				e["circleTurn"]=e["turn"]
				var offset: Vector2=enemy_position()-p
				_move_enemy(p+Vector2(offset.y,-offset.x),dt*2,float(e["def"]["speed"]),"chase",walkable,safe)
			RULES.begin(c,e,p)
			attack_serial+=1
			var offset: Vector2=p-enemy_position()
			e["heading"]=atan2(offset.x,offset.y)
			enemy_speed=0
			_event("windup",0,"enemy")
