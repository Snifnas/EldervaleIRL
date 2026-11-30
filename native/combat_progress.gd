extends RefCounted
# Combat v59 persistent domain. Only an encounter controller may call finish;
# it is deliberately not exposed as a generic progression command.
const COMBAT=preload("res://combat_rules.gd")
const LORE=preload("res://lore_rules.gd")
const RULES=preload("res://game_rules.gd")
const SAVE=preload("res://save_contract.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")

static func state(s: Dictionary,maximum: int=9999) -> Dictionary:
	var had: bool=s.get("combatV56") is Dictionary
	var c: Dictionary=REWARD.obj(s,"combatV56")
	for key in ["kills","seen","claims","challenges","cleared","respawn","bounties","mastery","studied","rareKills","legends","lootDay","lootFound"]:
		REWARD.obj(c,key)
	if not c.get("ledger") is Array: c["ledger"]=[]
	var hp: Variant=c.get("hp")
	var cap: int=maximum if had else mini(maximum,41)
	c["hp"]=clampf(float(hp),0,cap) if (hp is int or hp is float) and is_finite(float(hp)) else cap
	c["deaths"]=REWARD.num(c.get("deaths",0))
	c["seq"]=REWARD.num(c.get("seq",0))
	return c

static func known(s: Dictionary,n: String) -> bool:
	return n in s.get("collection",[]) or REWARD.num(s.get("inventory",{}).get(n,0))>0

static func _info(c: Dictionary,id: String) -> Dictionary:
	return c.get("combat",{}).get("progression",{}).get(id,{})

static func legend(c: Dictionary,id: String) -> Dictionary:
	for l in c.get("combat",{}).get("legends",[]):
		if l["id"]==id: return l
	return {}

static func legend_status(c: Dictionary,s: Dictionary,id: String) -> String:
	var l: Dictionary=legend(c,id)
	if l.is_empty(): return "unknown"
	var x: Dictionary=s.get("combatV56",{})
	if x.get("legends",{}).get(id,{}).get("resolved",false): return "resolved"
	if not QUEST.truthy(s.get("questCompletions",{}).get(l["require"])) and float(s.get("quests",{}).get(l["require"],0))<1: return "locked"
	if l["type"]=="duel" and REWARD.num(x.get("kills",{}).get(l["base"],0))==0: return "locked"
	return "active"

static func status(c: Dictionary,s: Dictionary,id: String,now: int) -> String:
	if id.begins_with("legend:"): return legend_status(c,s,id.trim_prefix("legend:"))
	var x: Dictionary=s.get("combatV56",{})
	var d: Dictionary=COMBAT.definition(c,id.trim_suffix("-rare"))
	if d.is_empty(): return "unknown"
	if d["boss"]: return "memory" if QUEST.truthy(s.get("bossVictories",{}).get(id)) else "active"
	if QUEST.truthy(x.get("cleared",{}).get(id)): return "cleared"
	if float(x.get("respawn",{}).get(id,0))>now: return "recovering"
	if id.ends_with("-rare") and REWARD.num(x.get("kills",{}).get(d["id"],0))==0: return "hidden"
	return "active"

static func secure(c: Dictionary,s: Dictionary,gate: String) -> Dictionary:
	for r in COMBAT.catalog(c).get("regions",[]):
		if r["gate"]!=gate: continue
		var n: int=int(QUEST.truthy(s.get("bossVictories",{}).get(r["boss"]["id"])))
		for d in r["enemies"]:
			if REWARD.num(s.get("combatV56",{}).get("kills",{}).get(d["id"],0))>0: n+=1
		return {"done":n,"total":4,"secured":n==4}
	return {"done":0,"total":0,"secured":false}

static func _base36(value: int) -> String:
	var n: int=maxi(0,value)
	var out: String=""
	while n>0:
		out="0123456789abcdefghijklmnopqrstuvwxyz".substr(n%36,1)+out
		@warning_ignore("integer_division")
		n=n/36
	return out if not out.is_empty() else "0"

static func allocate(c: Dictionary,s: Dictionary,site: Dictionary,mode: Dictionary,now: int) -> Dictionary:
	var d: Dictionary=COMBAT.definition(c,site.get("def",""))
	if d.is_empty() or COMBAT.mode(c,mode.get("id","")).is_empty() or not RULES.region(c,s,site.get("gate",d["gate"])): return {}
	if d["boss"] and not LORE.investigation(c,s,d["gate"])["allowed"]: return {}
	var x: Dictionary=state(s)
	x["seq"]+=1
	return {"id":"v59-"+str(int(x["seq"]))+"-"+_base36(now),"site":site["id"],"def":d["id"],"mode":mode["id"],"start":now,"damage":0,"food":0,"guards":0,"dodges":0,"practice":site.get("practice",false),"rare":site.get("rare",false),"legend":site.get("legend")}

static func _give(s: Dictionary,name: String,count: int) -> void:
	s["inventory"][name]=REWARD.num(s["inventory"].get(name,0))+count
	if name not in s["collection"]: s["collection"].append(name)

static func finish(c: Dictionary,s: Dictionary,e: Dictionary,run: Dictionary,now: int,roll: float,pick: float) -> Dictionary:
	var d: Dictionary=e["def"]
	var mode: Dictionary=e["mode"]
	var id: String=d["id"]
	var a: Dictionary=_info(c,id)
	if a.is_empty() or COMBAT.definition(c,id).is_empty() or COMBAT.mode(c,mode["id"]).is_empty(): return {}
	if d["boss"] and not LORE.investigation(c,s,d["gate"])["allowed"]: return {}
	var x: Dictionary=state(s)
	var rare: bool=e.get("rare",false)
	var practice: bool=run.get("practice",false)
	var legend_id: String=str(run["legend"]) if run.get("legend")!=null else ""
	if run.is_empty() or (practice and REWARD.num(x["kills"].get(id,0))==0) or run.get("def")!=id or run.get("mode")!=mode["id"] or run.get("rare")!=rare or run.get("finished",false) or e["hp"]>0 or run.get("site")!=e.get("site",{}).get("id"): return {}
	if not practice and not d["boss"] and status(c,s,run["site"],now)!="active": return {}
	if not legend_id.is_empty() and (legend_status(c,s,legend_id)!="active" or legend(c,legend_id).get("base")!=id or not rare): return {}
	for record in x["ledger"]:
		if record["id"]==run["id"]: return {}
	var key: String=id+(":rare" if rare and not d["boss"] else "")
	var first: bool=not QUEST.truthy(x["claims"].get(key)) and not (d["boss"] and QUEST.truthy(s.get("bossVictories",{}).get(id)))
	if practice and not d["boss"]: x["claims"][key]=true
	var claim_first: bool=not QUEST.truthy(x["claims"].get(key)) and not (d["boss"] and QUEST.truthy(s.get("bossVictories",{}).get(id)))
	x["seen"][id]=true
	x["kills"][id]=mini(999999,REWARD.num(x["kills"].get(id,0))+1)
	var challenge: Variant=null
	if d["boss"]:
		var challenge_set: Dictionary=REWARD.obj(x["challenges"],id)
		if not challenge_set.get(mode["id"],false): challenge=str(d["name"])+" · "+str(mode["name"])+" seal"
		challenge_set[mode["id"]]=true
		REWARD.obj(s,"bossVictories")[id]=true
	var reward_item: Variant=null
	var coins: int=0
	if claim_first:
		x["claims"][key]=true
		coins=(180 if id=="alderstone" else 100+int(d["lv"])*12) if d["boss"] else 8+int(d["lv"])*2
		reward_item=("Rare " if rare and not d["boss"] else "")+str(d["reward"])
	x["studied"][id]=true
	if rare: x["rareKills"][id]=REWARD.num(x["rareKills"].get(id,0))+1
	var mastery: bool=run["food"]==0 and float(run["damage"])<=maxf(3,floorf(float(d["atk"])*0.75)) and float(run["guards"])+float(run["dodges"])>0
	if mastery: x["mastery"][id]=true
	var loot: Array=[]
	if reward_item!=null: loot.append([reward_item,1])
	if challenge!=null: loot.append([challenge,1])
	var today: String=Time.get_date_string_from_unix_time(now/1000.0)
	if x["lootDay"].get("date")!=today: x["lootDay"]={"date":today,"count":0}
	var eligible: bool=not practice and (first or (not d["boss"] and REWARD.num(x["lootDay"].get("count",0))<12))
	if not d["boss"] and eligible:
		var wildlife: bool=a["type"]=="wildlife"
		var count: int=(1+int(roll<0.35) if wildlife else 3)+int(rare)
		loot.append([a["material"],count])
		if not known(s,a["unique"]) and (pick if wildlife else roll)<(0.35 if rare else 0.15): loot.append([a["unique"],1])
		if not first: coins=maxi(2,floori(float(d["lv"])*0.7))
		x["lootDay"]["count"]=REWARD.num(x["lootDay"].get("count",0))+1
	if not legend_id.is_empty():
		var l: Dictionary=legend(c,legend_id)
		x["legends"][legend_id]={"resolved":true,"stage":3}
		loot.append([l["reward"],1])
		coins+=20
	elif not practice and not d["boss"]:
		if a["type"]=="wildlife": x["respawn"][run["site"]]=now+(90 if rare else 30)*60000
		else:
			x["cleared"][run["site"]]=true
			x["cleared"][id]=true
	s["coins"]=REWARD.num(s["coins"])+coins
	for row in loot:
		_give(s,row[0],row[1])
		var found: Dictionary=REWARD.obj(x["lootFound"],id)
		found[row[0]]=REWARD.num(found.get(row[0],0))+row[1]
	var stamp: String=Time.get_datetime_string_from_unix_time(now/1000.0)+".%03dZ" % (now%1000)
	var record: Dictionary={"id":run["id"],"def":id,"name":d["name"],"gate":d["gate"],"mode":mode["name"],"t":stamp,"duration":maxi(0,roundi((now-float(run["start"]))/1000)),"damage":REWARD.num(run["damage"]),"food":REWARD.num(run["food"]),"coins":coins,"loot":loot,"first":claim_first,"rare":rare,"practice":practice,"legend":run.get("legend"),"mastery":mastery}
	x["ledger"].push_front(record)
	run["finished"]=true
	return {"record":record,"first":claim_first,"challenge":challenge,"item":reward_item,"coins":coins,"loot":loot,"mastery":mastery,"secured":secure(c,s,d["gate"])["secured"]}

static func consume(c: Dictionary,s: Dictionary,name: String,stats: Dictionary) -> int:
	var item: Dictionary=c.get("items",{}).get(name,{})
	var x: Dictionary=state(s,int(stats["max"]))
	if item.get("slot")!="food" or REWARD.num(s["inventory"].get(name,0))<1 or x["hp"]>=stats["max"]: return 0
	var heal: int=roundi(float(item.get("heal",int(stats["heal"])+floori(float(item.get("l",0))*0.35)))*(1+float(stats.get("fx",{}).get("heal",0))))
	var amount: int=mini(int(stats["max"]-x["hp"]),heal)
	s["inventory"][name]-=1
	x["hp"]+=amount
	return amount

static func bounty(c: Dictionary,s: Dictionary,id: String,action: String) -> Dictionary:
	var d: Dictionary=COMBAT.definition(c,id)
	var a: Dictionary=_info(c,id)
	if d.is_empty() or a.is_empty() or d["boss"]: return {}
	var x: Dictionary=state(s)
	var b: Dictionary=x["bounties"].get(id,{})
	if action=="accept" and not b.get("accepted",false):
		b["accepted"]=true
		x["bounties"][id]=b
		return b
	if action=="claim" and b.get("accepted",false) and not b.get("claimed",false) and REWARD.num(x["kills"].get(id,0))>0:
		b["claimed"]=true
		var gp: int=12+int(d["lv"])
		s["coins"]=REWARD.num(s["coins"])+gp
		return {"gp":gp,"title":a["title"]}
	return {}

static func claim_region(c: Dictionary,s: Dictionary,gate: String) -> Dictionary:
	var x: Dictionary=state(s)
	var key: String="region:"+gate
	if not secure(c,s,gate)["secured"] or x["bounties"].get(key,{}).get("claimed",false): return {}
	for r in COMBAT.catalog(c)["regions"]:
		if r["gate"]!=gate: continue
		x["bounties"][key]={"claimed":true}
		var n: String="Warden seal · "+gate
		var gp: int=40+int(r["lv"])
		s["coins"]=REWARD.num(s["coins"])+gp
		_give(s,n,1)
		return {"n":n,"gp":gp}
	return {}

static func craft(c: Dictionary,s: Dictionary,id: String) -> bool:
	var a: Dictionary=_info(c,id)
	if a.is_empty() or a["type"]=="boss" or REWARD.num(s["inventory"].get(a["material"],0))<3 or known(s,a["unique"]): return false
	state(s)
	s["inventory"][a["material"]]-=3
	_give(s,a["unique"],1)
	return true

static func salvage(c: Dictionary,s: Dictionary,id: String) -> int:
	var a: Dictionary=_info(c,id)
	if a.is_empty() or a["type"]=="boss": return 0
	var count: int=REWARD.num(s["inventory"].get(a["material"],0))
	if count<=(0 if known(s,a["unique"]) else 3): return 0
	s["inventory"][a["material"]]-=1
	var gp: int=maxi(1,floori(float(COMBAT.definition(c,id)["lv"])*0.08))
	s["coins"]=REWARD.num(s["coins"])+gp
	return gp

static func observe(c: Dictionary,s: Dictionary,id: String,stage: int) -> Dictionary:
	var l: Dictionary=legend(c,id)
	if l.is_empty() or l["type"]!="observe" or legend_status(c,s,id)!="active" or clampi(REWARD.num(s.get("combatV56",{}).get("legends",{}).get(id,{}).get("stage",0)),0,2)!=stage: return {}
	var x: Dictionary=state(s)
	x["legends"][id]={"stage":stage+1,"resolved":stage==2}
	if stage==2: _give(s,l["reward"],1)
	return {"resolved":stage==2,"body":l["stages"][stage],"reward":l["reward"] if stage==2 else null}

static func sites(c: Dictionary) -> Array:
	return c.get("combat",{}).get("sites",[])+c.get("combat",{}).get("legendSites",[])

static func site_visible(c: Dictionary,s: Dictionary,site: Dictionary,now: int) -> bool:
	if not RULES.region(c,s,site["gate"]): return false
	if site.has("legend"):
		if legend_status(c,s,site["legend"])!="active": return false
		return not site.get("observe",false) or int(site.get("stage",0))==clampi(REWARD.num(s.get("combatV56",{}).get("legends",{}).get(site["legend"],{}).get("stage",0)),0,2)
	return status(c,s,site["id"],now)!="hidden"

static func record_observation(c: Dictionary,s: Dictionary,id: String,stage: int,stamp: String) -> Dictionary:
	var l: Dictionary=legend(c,id)
	if l.is_empty() or not RULES.region(c,s,l["gate"]): return {}
	var r: Dictionary=observe(c,s,id,stage)
	if r.is_empty(): return {}
	if r["resolved"]:
		REWARD.milestone(c,s,"legend:"+id,"discovery",l["name"],str(r["reward"])+" · Peaceful observation complete",stamp)
	else:
		REWARD.milestone(c,s,"legend:"+id+":"+str(stage),"discovery",l["name"],r["body"],stamp)
	return r
