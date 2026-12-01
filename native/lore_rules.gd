extends RefCounted
# Exact Unwritten Age evidence predicates and regional investigation gates.
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const KINDS=["lore_read","lore_affiliation","lore_review","lore_cipher","lore_traveller","lore_ending"]

static func regions(c: Dictionary) -> Array:
	return c.get("lore",{}).get("catalog",{}).get("regions",[])

static func region(c: Dictionary,gate: String) -> Dictionary:
	for r in regions(c):
		if r.get("g")==gate: return r
	return {}

static func visible(c: Dictionary,s: Dictionary,gate: String) -> bool:
	return not region(c,gate).is_empty() and RULES.region(c,s,gate) and (gate!="crown" or QUEST.chapter(c,s)>=4)

static func resolved(c: Dictionary,s: Dictionary,gate: String) -> bool:
	var r: Dictionary=region(c,gate)
	if r.is_empty() or not QUEST.boss(s,gate): return false
	for q in r["q"]:
		if not RULES.done(c,s,q[0]): return false
	return true

static func town(s: Dictionary,id: String) -> bool:
	return QUEST.truthy(s.get("milestones",{}).get("town:"+id,false))

static func evidence(c: Dictionary,s: Dictionary) -> Array:
	var result: Array=[]
	var act: int=QUEST.chapter(c,s)
	for clue in c.get("lore",{}).get("clues",[]):
		var gate: String=clue["gate"]
		if not RULES.region(c,s,gate) or (gate=="crown" and act<4): continue
		var ok: bool=true
		for req in clue.get("req",[]):
			var value: String=str(req[1])
			match str(req[0]):
				"quest": ok=RULES.done(c,s,value)
				"boss": ok=QUEST.boss(s,value)
				"town": ok=town(s,value)
				"traveller": ok=town(s,"lore-traveller-"+str(int(req[1]))) or act>int(req[1])
				_: ok=RULES.region(c,s,value)
			if not ok: break
		if ok: result.append(clue)
	return result

static func score(c: Dictionary,s: Dictionary,faction: int) -> int:
	var n: int=0
	for q in c.get("lore",{}).get("quests",[]):
		if q.get("f")==faction and RULES.done(c,s,q["name"]): n+=1
	return n

static func investigation(c: Dictionary,s: Dictionary,gate: String) -> Dictionary:
	var r: Dictionary=region(c,gate)
	var out: Dictionary=c.get("lore",{}).get("chapters",{}).get(gate,{}).duplicate(true)
	if r.is_empty() or out.is_empty(): return {"allowed":false,"missing":[],"total":0,"done":0,"visible":false}
	var missing: Array=[]
	for q in r["q"]:
		if not RULES.done(c,s,q[0]): missing.append(q[0])
	var is_visible: bool=visible(c,s,gate)
	var reviewed: bool=s.get("chronicle66",{}).get("reviewed",{}).get(gate)==true
	out.merge({"visible":is_visible,"missing":missing,"total":r["q"].size(),"done":r["q"].size()-missing.size(),"reviewed":reviewed,"allowed":is_visible and missing.is_empty() and reviewed,"won":QUEST.boss(s,gate)},true)
	return out

static func ending(s: Dictionary) -> String:
	return str(s.get("milestones",{}).get("lore:v58:ending",{}).get("detail","")).split(" · ")[0]

static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var kind: String=cmd.get("kind","")
	var id: String=str(cmd.get("id",""))
	var lc: Dictionary=c.get("lore",{}).get("catalog",{})
	match kind:
		"lore_review":
			var x: Dictionary=investigation(c,s,id)
			if not x.get("visible",false) or not x["missing"].is_empty() or x.get("reviewed",false): return "investigation_unavailable"
			REWARD.obj(REWARD.obj(s,"chronicle66"),"reviewed")[id]=true
		"lore_read":
			for clue in evidence(c,s):
				if clue["id"]==id and clue["kind"]=="Testimony":
					REWARD.obj(REWARD.obj(s,"loreV58"),"read")[id]=true
					return ""
			return "record_unavailable"
		"lore_affiliation":
			for f in lc.get("factions",[]):
				if f[0]==id:
					REWARD.obj(s,"loreV58")["affiliation"]=id
					return ""
			return "unknown_faction"
		"lore_cipher":
			for cipher in lc.get("ciphers",[]):
				if cipher[0]!=id: continue
				var found: bool=false
				for clue in evidence(c,s):
					if clue["id"]==cipher[2]: found=true
				if not found: return "cipher_unavailable"
				var regex:=RegEx.new()
				regex.compile("\\s+")
				var answer: String=regex.sub(str(cmd.get("answer","")).strip_edges().to_upper(),"",true)
				if answer!=cipher[5]: return "incorrect_answer"
				if not REWARD.milestone(c,s,"town:lore-cipher-"+id,"discovery","Decoded inscription · "+str(cipher[5]),cipher[6],stamp): return "already_discovered"
				return ""
			return "unknown_cipher"
		"lore_traveller":
			var act: int=QUEST.chapter(c,s)
			var travellers: Array=lc.get("travellers",[])
			if id!=str(act) or act>=travellers.size() or not visible(c,s,travellers[act][0]): return "traveller_unavailable"
			var t: Array=travellers[act]
			if not REWARD.milestone(c,s,"town:lore-traveller-"+id,"discovery",t[2],t[3],stamp): return "already_discovered"
		"lore_ending":
			if QUEST.chapter(c,s)!=5 or not ending(s).is_empty() or cmd.get("confirmed")!=true: return "ending_unavailable"
			for d in lc.get("decisions",[]):
				if d[0]==id:
					if not REWARD.milestone(c,s,"lore:v58:ending","discovery","The Unwritten Age",id+" · "+str(d[1]),stamp): return "already_recorded"
					return ""
			return "unknown_ending"
		_: return "unsupported_command"
	return ""

static func grant_mantles(c: Dictionary,s: Dictionary,stamp: String) -> void:
	var factions: Array=c.get("lore",{}).get("catalog",{}).get("factions",[])
	for i in range(factions.size()):
		var name: String=str(factions[i][1])+" mantle"
		if score(c,s,i)>=4 and not s["collection"].has(name):
			REWARD.give(c,s,name,stamp)
			QUEST.message(s,"FACTION MANTLE EARNED: "+name,"system",stamp)
