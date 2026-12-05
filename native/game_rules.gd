extends RefCounted
# Pure, deterministic rules ported from the exact browser revision in data/catalog.json.
# These functions never mutate the supplied state or contact the cloud.
const WEARABLE=["head","cape","neck","weapon","body","shield","hands","legs","ring","tool","feet","ammo"]

static func threshold(lvl: int) -> int:
	if lvl<=1: return 0
	var n: float=float(lvl-1)
	return roundi(100*n+7*n*n+0.025*n*n*n)

static func level(xp: float) -> int:
	# Monotonic thresholds: at most seven comparisons, rather than up to 98.
	var low: int=1
	var high: int=99
	while low<high:
		var mid: int=(low+high+1)>>1
		if xp>=threshold(mid): low=mid
		else: high=mid-1
	return low

static func quest(c: Dictionary,name: String,username: String="") -> Dictionary:
	var variant: Dictionary=c.get("questVariants",{}).get(username.to_lower(),{})
	var q: Dictionary=variant.get(name,c.get("quests",{}).get(name,{}))
	if q.has("owner") and str(q["owner"]).to_lower()!=username.to_lower(): return {}
	return q

static func done(c: Dictionary,s: Dictionary,name: String) -> bool:
	var q: Dictionary=quest(c,name,str(s.get("name","")))
	return not q.is_empty() and float(s.get("quests",{}).get(name,0))>=q.get("steps",[]).size()

static func region(c: Dictionary,s: Dictionary,id: String,visited: Array=[]) -> bool:
	if id=="alderwick": return true
	if s.get("worldUnlocks",{}).get(id,false): return true
	if visited.has(id): return false
	for r in c.get("regions",[]):
		if r["id"]!=id: continue
		if id=="brickwright" and c.get("personalQuestRequired",true):
			return done(c,s,str(c.get("brickwrightQuest","The Brickwright's Legacy")))
		var parent_id: String=str(r.get("parent",""))
		if r.get("parent")!=null and not parent_id.is_empty() and not region(c,s,parent_id,visited+[id]): return false
		if float(s.get("qp",0))<float(r.get("qp",0)): return false
		for k in r.get("levels",{}):
			if level(float(s.get("xp",{}).get(k,0)))<int(r["levels"][k]): return false
		return true
	return true

static func equip_eligibility(c: Dictionary,s: Dictionary,name: String) -> Dictionary:
	var i: Dictionary=c.get("items",{}).get(name,{})
	if i.is_empty() or not WEARABLE.has(i.get("slot","")) or i.get("cosmeticOnly",false): return {"ok":false,"earned":false,"scale":0.0,"why":"Not wearable equipment"}
	if float(s.get("inventory",{}).get(name,0))<=0: return {"ok":false,"earned":false,"scale":0.0,"why":"Not owned"}
	var earned: bool=false
	var reward_quests: Dictionary={}
	for raw in c.get("rawItems",[]):
		if raw.get("n")==name and raw.get("quest") is String:
			reward_quests[raw["quest"]]=true
	for qname in c.get("quests",{}):
		var q: Dictionary=quest(c,qname,str(s.get("name","")))
		var authored_reward: bool=q.get("reward")==name or reward_quests.has(qname)
		if (authored_reward or i.get("quest")==qname) and done(c,s,qname):
			earned=true
			break
	var k: String=str(i.get("skill",""))
	var need: int=maxi(1,int(i.get("level",1)))
	var lv: int=level(float(s.get("xp",{}).get(k,0))) if not k.is_empty() else need
	if not earned and not region(c,s,str(i.get("gate","alderwick"))):
		return {"ok":false,"earned":false,"scale":0.0,"why":"Unlock "+str(i.get("gate",""))}
	if not earned and not k.is_empty() and lv<need:
		return {"ok":false,"earned":false,"scale":0.0,"why":k+" "+str(need)+" required"}
	var scale: float=minf(1,0.4+0.6*maxi(0,lv)/float(need)) if earned and not k.is_empty() else 1.0
	return {"ok":true,"earned":earned,"scale":scale,"why":"Quest reward • full power at "+k+" "+str(need) if earned and scale<1 else "Ready to equip"}

static func reward_estimate(minutes: float,effort: int,extra: float,cap: float,bonus: float) -> Dictionary:
	if effort<1 or effort>3: return {}
	var credit: float=maxf(0,minf(minutes,minf(cap,180)))
	return {"credited":credit,"xp":roundi(credit*3.0*[0.0,1.0,1.2,1.45][effort]*extra*(1.0+minf(10,bonus)/100.0)),"gp":roundi(credit*0.9*[0.0,1.0,1.15,1.35][effort])}

static func _fnv(s: String) -> int:
	var h: int=2166136261
	for i in range(s.length()):
		h=((h^s.unicode_at(i))*16777619)&0xffffffff
	return h

static func _day_number(date: String) -> int:
	return floori(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400.0)

static func _last_sunday(year: int,month: int) -> int:
	var end: int=int(Time.get_unix_time_from_datetime_string("%04d-%02d-31T01:00:00" % [year,month]))
	var weekday: int=Time.get_datetime_dict_from_unix_time(end)["weekday"]
	return end-weekday*86400

static func lisbon_day(unix: int) -> String:
	# Current EU rule: UTC+1 from 01:00 UTC last Sunday March to last Sunday October.
	var utc: Dictionary=Time.get_datetime_dict_from_unix_time(unix)
	var year: int=utc["year"]
	var shifted: int=unix+(3600 if unix>=_last_sunday(year,3) and unix<_last_sunday(year,10) else 0)
	return Time.get_date_string_from_unix_time(shifted)

static func _valid_daily(q: Variant,skills: Array) -> bool:
	if not q is Dictionary: return false
	var id: int=int(q.get("id",0))
	return id>=1 and id<=3 and skills.has(q.get("k","")) and q.get("name") is String and str(q["name"]).length()<=350 and q.get("min")==[10,25,40][id-1]

static func _legacy_daily(c: Dictionary,date: String) -> Array:
	var result: Array=[]
	var n: int=_day_number(date)
	var skills: Array=c.get("skillRows",[])
	for j in range(3):
		var p: int=posmod(n*17+j*23,72)
		var i: int=p%24
		var v: int=floori(p/24.0)
		var skill: Array=skills[i]
		var key: String=str(skill[0])+":legacy:"+str(j*3+v)
		for q in c["dailyCatalogue"]:
			if q["key"]!=key: continue
			var copy: Dictionary={"id":j+1,"key":q["key"],"k":q["k"],"icon":q["icon"],"title":"Village commission","name":q["task"],"task":q["task"],"min":[10,25,40][j],"tier":j,"category":q["category"],"alternative":"Use a safe accessible alternative.","rare":false}
			result.append(copy)
			break
	return result

static func daily_board(c: Dictionary,s: Dictionary,date: String) -> Array:
	if c.get("dailyCatalogue",[]).is_empty(): return []
	var days: Dictionary=s.get("daily66",{}).get("days",{})
	var old: Variant=days.get(date,[])
	if old is Array and old.size()==3:
		var ids: Array=[]
		var valid: bool=true
		for q in old:
			if not _valid_daily(q,c.get("skills",[])) or ids.has(q.get("id")):
				valid=false
				break
			ids.append(q["id"])
		if valid: return old.duplicate(true)
	for id in range(1,4):
		if s.get("daily",{}).get(date+":"+str(id),false): return _legacy_daily(c,date)
	for event in s.get("log",[]):
		if event is Dictionary and event.get("dailyDay")==date: return _legacy_daily(c,date)
	var n: int=_day_number(date)
	var recent: Dictionary={}
	for d in days:
		if str(d)<date and n-_day_number(str(d))<=45 and days[d] is Array:
			for q in days[d]:
				if q is Dictionary: recent[q.get("key","")]=true
	var prefs: Dictionary=s.get("daily66",{}).get("prefs",{})
	var pool: Array=c["dailyCatalogue"]
	var used: Dictionary={}
	var result: Array=[]
	var order: Dictionary={}
	for i in range(pool.size()): order[pool[i]["key"]]=i
	for j in range(3):
		var candidates: Array=[]
		var fallback: Array=[]
		for q in pool:
			if int(q["tier"])!=j or used.has(q["k"]): continue
			fallback.append(q)
			if prefs.get("indoor",false) and q.get("outside",false): continue
			if prefs.get("lowDemand",false) and q.get("physical",false): continue
			candidates.append(q)
		if candidates.is_empty(): candidates=fallback
		var fresh: Array=candidates.filter(func(q: Dictionary):return not recent.has(q["key"]))
		if not fresh.is_empty(): candidates=fresh
		if candidates.is_empty(): return []
		var block: int=floori(n/240.0)
		var suffix: String=":"+str(block)+":"+str(j)
		candidates.sort_custom(func(a: Dictionary,b: Dictionary):
			var h1: int=_fnv(str(a["key"])+suffix)
			var h2: int=_fnv(str(b["key"])+suffix)
			return order[a["key"]]<order[b["key"]] if h1==h2 else h1<h2)
		var chosen: Dictionary=candidates[posmod(n,240)%candidates.size()]
		if j==2 and posmod(n,14)==0:
			var rare: Array=candidates.filter(func(q: Dictionary):return bool(q.get("rare",false)))
			if not rare.is_empty(): chosen=rare[_fnv(date)%rare.size()]
		used[chosen["k"]]=true
		var copy: Dictionary=chosen.duplicate(true)
		copy["id"]=j+1
		result.append(copy)
	return result
