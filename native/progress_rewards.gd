extends RefCounted
# Exact reward-side domain rules; no scene, cloud or user-interface dependencies.
const RULES = preload("res://game_rules.gd")
const QUEST = preload("res://quest_rules.gd")
const GEAR = preload("res://reward_gear.gd")
const SKIN_COMBAT=preload("res://skin_combat.gd")
const SKIN_RULES=preload("res://skin_rules.gd")
static var _skin_catalogue_cache: Dictionary={}

static func _skin_catalogue() -> Dictionary:
	if _skin_catalogue_cache.is_empty(): _skin_catalogue_cache=SKIN_RULES.load_catalog()
	return _skin_catalogue_cache
const RARITY = ["Common","Uncommon","Rare","Very rare","Ultra rare"]
const CRESTS = [[1,"Initiate of Iron"],[5,"The First Forging"],[10,"Iron Apprentice"],[25,"Disciple of Strength"],[50,"Steel Resolve"],[100,"Iron Vanguard"],[250,"Master of the Forge"],[500,"Living Legend"]]

static func obj(s: Dictionary,key: String) -> Dictionary:
	if not s.get(key) is Dictionary:
		s[key]={}
	return s[key]

static func num(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return 0
	return maxi(0,floori(float(value)))

static func fmt(value: Variant) -> String:
	var raw: String=str(floori(float(value)))
	var out: String=""
	for i in range(raw.length()):
		if i>0 and (raw.length()-i)%3==0:
			out+=","
		out+=raw.substr(i,1)
	return out

static func relic_state(s: Dictionary) -> Dictionary:
	var q: Dictionary=obj(s,"relicsV65")
	if q.get("version")!=1:
		q={"version":1}
		s["relicsV65"]=q
	for k in ["instances","loadouts","outfits","cosmetics","seen","fav","materialCarry","conservation","pity","dyes"]:
		obj(q,k)
	q["clue"]=num(q.get("clue",0))
	return q

static func instance(s: Dictionary,name: String,stamp: Variant=null) -> Dictionary:
	var records: Dictionary=relic_state(s)["instances"]
	if not records.get(name) is Dictionary:
		records[name]={"id":"relic65:"+name,"obtained":stamp,"objectives":0,"bosses":0,"discoveries":0,"sockets":[],"engraving":""}
	return records[name]

static func give(c: Dictionary,s: Dictionary,name: String,stamp: String,count: int=1,relic_grant: bool=false) -> bool:
	var i: Dictionary=c.get("items",{}).get(name,{})
	if i.is_empty() or i.get("cosmeticOnly",false) or count<=0:
		return false
	s["inventory"][name]=(num(s["inventory"].get(name,0)) if relic_grant else float(s["inventory"].get(name,0)))+count
	if not s["collection"].has(name):
		s["collection"].append(name)
	if i.get("relic65",false) and i.get("slot") in c.get("relics",{}).get("slots",[]):
		var v: Dictionary=instance(s,name,stamp)
		if not v.get("obtained"):
			v["obtained"]=stamp
	return true

static func gain(c: Dictionary,s: Dictionary,skill: String,amount: int,stamp: String,eligible: bool=false,skin_catalogue: Dictionary={}) -> Dictionary:
	var old_xp: float=maxf(0.0,float(s["xp"][skill]))
	var old: int=RULES.level(old_xp)
	var award: Dictionary={"skinId":null,"base":maxi(0,amount),"bonus":0,"total":maxi(0,amount)}
	if eligible:
		var catalogue: Dictionary=_skin_catalogue() if skin_catalogue.is_empty() else skin_catalogue
		award=SKIN_COMBAT.xp_award(catalogue,s,skill,amount)
	var room: int=maxi(0,floori(200000000.0-old_xp))
	var base_credit: int=mini(int(award["base"]),room)
	var bonus_credit: int=mini(int(award["bonus"]),maxi(0,room-base_credit))
	var total: int=base_credit+bonus_credit
	s["xp"][skill]=minf(200000000.0,old_xp+float(total))
	var lv: int=RULES.level(float(s["xp"][skill]))
	if lv>old:
		QUEST.message(s,"Congratulations! Your "+skill+" level is now "+str(lv)+"!","level",stamp)
		if lv==99:
			give(c,s,skill+" cape",stamp)
			QUEST.message(s,"You have earned a Cape of Accomplishment!","rare",stamp)
	return {"skinId":award.get("skinId") if bonus_credit>0 else null,"base":base_credit,"bonus":bonus_credit,"total":total}

static func available(c: Dictionary,s: Dictionary,i: Dictionary) -> bool:
	return not i.is_empty() and not i.get("cosmeticOnly",false) and not i.get("rewardOnly",false) and RULES.region(c,s,i.get("gate","alderwick")) and (not i.get("skill") or RULES.level(float(s["xp"].get(i["skill"],0)))>=int(i.get("level",1)))

static func loot(c: Dictionary,s: Dictionary,skill: String,effort: int,minutes: float,stamp: String,roll: float,pick: float) -> String:
	if minutes<10:
		return ""
	var weight: float=1-exp(-minutes/45.0)
	var eff: float=[0.0,0.9,1.0,1.15][effort]
	var rarity: int=4 if roll<0.0005*eff*weight else 3 if roll<0.004*eff*weight else 2 if roll<0.022*eff*weight else 1 if roll<0.075*eff*weight else 0 if roll<0.25*weight else -1
	for r in range(rarity,-1,-1):
		var pool: Array=[]
		for raw in c.get("rawItems",[]):
			if raw.get("r")!=r or float(raw.get("l",99))>=99 or raw.get("k") not in [skill,""] or raw.get("n") in ["Ghostspeak amulet","Air talisman"]:
				continue
			var i: Dictionary=c["items"].get(raw["n"],{})
			if available(c,s,i):
				pool.append(raw["n"])
		if not pool.is_empty():
			var name: String=pool[mini(pool.size()-1,floori(pick*pool.size()))]
			give(c,s,name,stamp)
			QUEST.message(s,"You found "+name+" ("+RARITY[r]+").","rare" if r>=2 else "system",stamp)
			return name
	return ""

static func supplies(c: Dictionary,s: Dictionary,skill: String,credited: float,stamp: String) -> Variant:
	if credited<=0:
		return null
	var options: Array=[]
	for name in c.get("materials",{}).get(skill,[]):
		var i: Dictionary=c.get("items",{}).get(name,{})
		if not i.is_empty() and RULES.level(float(s["xp"][skill]))>=int(i.get("level",1)) and RULES.region(c,s,i.get("gate","alderwick")):
			options.append(name)
	if options.is_empty():
		return null
	var material: String=str(s.get("materialChoice",{}).get(skill,""))
	if material not in options:
		material=options[-1]
	var rate: float=maxf(20,30-float(GEAR.best_tool(c,s,skill).get("b",0))*2)
	var bank: Dictionary=obj(s,"materialMinutes")
	var total_minutes: float=clampf(float(bank.get(skill,0)),0,29)+credited
	var count: int=floori(total_minutes/rate)
	bank[skill]=fmod(total_minutes,rate)
	if count<=0:
		return null
	var q: Dictionary=relic_state(s)
	var fx: Dictionary=GEAR.effects(c,s,GEAR.skill_gear(c,s,skill),skill)
	var carry: int=num(q["materialCarry"].get(skill,0))+roundi(count*float(fx.get("materials",0))*100)
	var total: int=count+floori(carry/100.0)
	q["materialCarry"][skill]=carry%100
	give(c,s,material,stamp,total)
	QUEST.message(s,"Gathered "+str(total)+" × "+material+" through "+skill+" practice.","system",stamp)
	return {"name":material,"count":total}

static func reward(c: Dictionary,s: Dictionary,skill: String,name: String,minutes: int,effort: int,extra: float,cap: float,meta: Dictionary,stamp: String,roll: float,pick: float,skin_catalogue: Dictionary={}) -> Dictionary:
	var result: Dictionary=RULES.reward_estimate(minutes,effort,extra,cap,GEAR.bonus(c,s,skill))
	var xp_award: Dictionary=gain(c,s,skill,int(result["xp"]),stamp,true,skin_catalogue)
	result["xp"]=xp_award["total"]
	if xp_award["bonus"]>0:
		result["baseXp"]=xp_award["base"]
		result["skinBonusXp"]=xp_award["bonus"]
		result["skinId"]=xp_award["skinId"]
	s["coins"]+=result["gp"]
	result["drop"]=loot(c,s,skill,effort,result["credited"],stamp,roll,pick)
	result["supply"]=supplies(c,s,skill,result["credited"],stamp)
	if result["credited"]>0:
		var record: Dictionary={"k":skill,"name":name,"m":minutes,"credited":result["credited"],"xp":result["xp"],"gp":result["gp"],"drop":result["drop"],"supply":result["supply"],"t":stamp,"rewardEpoch":18,"effort":effort}
		if result.get("skinBonusXp",0)>0: record.merge({"baseXp":result["baseXp"],"skinBonusXp":result["skinBonusXp"],"skinId":result["skinId"]},true)
		record.merge(meta,true)
		s["log"].push_front(record)
	s["log"]=s["log"].slice(0,500)
	QUEST.message(s,"You logged "+name+". +"+fmt(result["xp"])+" "+skill+" XP, +"+str(int(result["gp"]))+" coins.","system",stamp)
	return result

# Fixed reading rewards are paid once on the current chapter's explicit completion.
# Partial sessions still record their capped time; they cannot farm XP, coins or loot.
static func reading_reward(c: Dictionary,s: Dictionary,skill: String,title: String,minutes: int,effort: int,cap: float,meta: Dictionary,stamp: String,xp: int,skin_catalogue: Dictionary={}) -> Dictionary:
	var credited: float=maxf(0,minf(float(minutes),minf(cap,180.0)))
	var result: Dictionary={"credited":credited,"xp":xp,"gp":0,"drop":"","supply":null}
	if xp>0:
		var xp_award: Dictionary=gain(c,s,skill,xp,stamp,true,skin_catalogue)
		result["xp"]=xp_award["total"]
		if xp_award["bonus"]>0:
			result["baseXp"]=xp_award["base"]
			result["skinBonusXp"]=xp_award["bonus"]
			result["skinId"]=xp_award["skinId"]
	if credited>0 or not meta.get("partial",false):
		var record: Dictionary={"k":skill,"name":title,"m":minutes,"credited":credited,"xp":result["xp"],"gp":0,"drop":"","supply":null,"t":stamp,"rewardEpoch":18,"effort":effort}
		if result.get("skinBonusXp",0)>0: record.merge({"baseXp":result["baseXp"],"skinBonusXp":result["skinBonusXp"],"skinId":result["skinId"]},true)
		record.merge(meta,true)
		s["log"].push_front(record)
		s["log"]=s["log"].slice(0,500)
	QUEST.message(s,("Application recorded: " if meta.get("sublimePractice",false) else "Reading recorded: ")+title+" · +"+str(xp)+" "+skill+" XP.","system",stamp)
	return result

static func objective(c: Dictionary,s: Dictionary,id: String,skill: String,minutes: float,rare: bool,stamp: String) -> void:
	if minutes<10 or id.is_empty() or skill.is_empty():
		return
	var q: Dictionary=relic_state(s)
	if q["seen"].has(id):
		return
	q["seen"][id]=true
	var gear: Dictionary=GEAR.skill_gear(c,s,skill)
	var fx: Dictionary=GEAR.effects(c,s,gear,skill)
	give(c,s,"Artisan Mark",stamp,1,true)
	give(c,s,"Reclaimed Alloy",stamp,1,true)
	var family: String="Fortune"
	for group in [["Ember","Attack","Strength","Slayer","Firemaking"],["Frost","Mining","Smithing","Fishing","Sailing"],["Vitality","Hitpoints","Herblore","Farming","Cooking"],["Ward","Defence","Prayer","Magic"],["Precision","Ranged","Agility","Hunter","Fletching"]]:
		if skill in group.slice(1):
			family=group[0]
			break
	give(c,s,family+" Essence",stamp,1,true)
	q["pity"][skill]=0 if rare else num(q["pity"].get(skill,0))+1
	if q["pity"][skill]>=15:
		give(c,s,"Relic Fragment",stamp,1,true)
		q["pity"][skill]=0
	if float(fx.get("clue",0))>0:
		q["clue"]+=1
		if q["clue"]>=5:
			give(c,s,"Relic Fragment",stamp,1,true)
			q["clue"]=0
	for i in gear.values():
		if not i.get("relic65",false):
			continue
		var matching: bool=i.get("skill")==skill
		for set in c.get("relics",{}).get("sets",[]):
			if set["id"]==i.get("set") and skill in set["skills"]:
				matching=true
		if matching:
			var v: Dictionary=instance(s,i["n"])
			v["objectives"]=mini(100000,num(v.get("objectives",0))+1)

static func milestone(c: Dictionary,s: Dictionary,id: String,kind: String,name: String,detail: String,stamp: Variant) -> bool:
	var records: Dictionary=obj(s,"milestones")
	if records.has(id):
		return false
	records[id]={"kind":kind,"name":name,"detail":detail,"t":stamp}
	var q: Dictionary=relic_state(s)
	if kind in ["boss","discovery"] and not q["seen"].has("event:"+id):
		q["seen"]["event:"+id]=true
		for i in GEAR.equipped(c,s,s.get("equip",{})).values():
			if i.get("relic65",false):
				var v: Dictionary=instance(s,i["n"])
				var key: String="bosses" if kind=="boss" else "discoveries"
				v[key]=mini(10000,num(v.get(key,0))+1)
	return true

static func unlocks(c: Dictionary,s: Dictionary,stamp: String) -> void:
	var regions: Dictionary=obj(s,"worldUnlocks")
	for r in c.get("regions",[]):
		var id: String=r["id"]
		if id=="alderwick" or regions.get(id,false) or not RULES.region(c,s,id):
			continue
		regions[id]=true
		var item: String=str(r["reward"]) if r.get("reward") else ""
		milestone(c,s,"region:"+id,"region",r["name"],"Unlocked · "+item if not item.is_empty() else "Unlocked",stamp)
		if not item.is_empty() and not s["collection"].has(item):
			give(c,s,item,stamp)
		QUEST.message(s,"AREA UNLOCKED: "+str(r["name"])+"! "+("You earned "+item+"." if not item.is_empty() else ""),"rare",stamp)

# New and legacy SL1 completions share the same explicit once-only receipt.
static func sublime_rewards(c: Dictionary,s: Dictionary,stamp: String) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	if not sublime.earned(s) or sublime.claimed(s): return false
	for name in sublime.REWARDS:
		if not c.get("items",{}).has(name): return false
	for name in sublime.REWARDS:
		if num(s["inventory"].get(name,0))==0: give(c,s,name,stamp)
		if not s["collection"].has(name): s["collection"].append(name)
		obj(s,"boundRewards")[name]=1
	obj(s,"boundRewards")[sublime.BOOK]=1
	var completed_at: String=str(s["questCompletions"][sublime.NAME]["t"])
	milestone(c,s,sublime.RECEIPT,"achievement",sublime.ACHIEVEMENT,"Title unlocked: "+sublime.TITLE,completed_at)
	QUEST.message(s,"ACHIEVEMENT: "+sublime.ACHIEVEMENT+" · "+sublime.TITLE+". Three scholarly rewards earned.","rare",stamp)
	return true

# VA6: once-only title entitlements from contiguous canonical quest receipts.
static func archive_rewards(c: Dictionary,s: Dictionary,stamp: String) -> void:
	var archive=preload("res://veiled_archive_catalog.gd")
	var count: int=archive.earned_count(s)
	for i in range(count):
		var item: String=archive.ROWS[i][5]
		if num(s["inventory"].get(item,0))==0: give(c,s,item,stamp)
		if not s["collection"].has(item): s["collection"].append(item)
		obj(s,"boundRewards")[item]=1
	for row in archive.earned_titles(s):
		var earned_at: String=str(s["questCompletions"][archive.ROWS[int(row[0])-1][0]]["t"])
		if milestone(c,s,row[1],"achievement",row[2],"Title unlocked: "+row[3],earned_at):
			QUEST.message(s,"ARCHIVE TITLE UNLOCKED: "+row[3]+".","rare",stamp)

static func finish_quest(c: Dictionary,s: Dictionary,name: String,q: Dictionary,stamp: String) -> void:
	if not RULES.done(c,s,name) or obj(s,"questCompletions").has(name):
		return
	var was_tracked: bool=s.get("trackedQuest")==name or (not s.get("trackedQuest") and (not s.get("followupQuest") or s.get("followupQuest")==name))
	if s.get("trackedQuest")==name:
		s["trackedQuest"]=null
	var next: String=QUEST.next_chain(c,s,name)
	if was_tracked:
		s["followupQuest"]=null if next.is_empty() else next
		if not next.is_empty() and QUEST.known(s,next):
			s["trackedQuest"]=next
			s["followupQuest"]=null
	s["qp"]+=q["qp"]
	s["coins"]+=q["gp"]
	var item: String=q["reward"]
	if not s["inventory"].get(item,0):
		give(c,s,item,stamp)
		if float(c["items"].get(item,{}).get("v",0))>float(q["gp"])*3:
			obj(s,"boundRewards")[item]=1
	# Browser bonus insertion order is objective order, not alphabetical JSON keys.
	var bonus: Dictionary=q["bonus"]
	var seen: Dictionary={}
	var total: int=0
	for step in q["steps"]:
		var skill: String=step[1]
		if seen.has(skill):
			continue
		seen[skill]=true
		var amount: int=int(bonus[skill])
		gain(c,s,skill,amount,stamp)
		total+=amount
	if q.get("extra") and not s["collection"].has(q["extra"]):
		give(c,s,q["extra"],stamp)
		QUEST.message(s,"QUEST RELIC EARNED: "+str(q["extra"])+".","rare",stamp)
	s["questCompletions"][name]={"t":stamp,"qp":q["qp"],"gp":q["gp"],"xp":bonus.duplicate(true),"item":item}
	var sublime=preload("res://sublime_catalog.gd")
	if not q.get("sublimePractice",false) and (not q.get("veiledArchive",false) or name==preload("res://veiled_archive_catalog.gd").ROWS[-1][0]): give(c,s,"Masterwork Seal",stamp,1,true)
	if q.get("veiledArchive",false):
		obj(s,"boundRewards")[item]=1
		archive_rewards(c,s,stamp)
	if name==sublime.NAME: sublime_rewards(c,s,stamp)
	if q.get("sublimePractice",false):
		obj(s,"boundRewards")[item]=1
		if sublime.all_practices_done(s):
			if milestone(c,s,sublime.EPILOGUE_RECEIPT,"achievement",sublime.EPILOGUE,"Five original applications completed · no further rewards",stamp):
				QUEST.message(s,"ACHIEVEMENT: "+sublime.EPILOGUE+".","rare",stamp)
	QUEST.message(s,"QUEST COMPLETE: "+name+"! "+str(int(q["qp"]))+" QP, "+fmt(q["gp"])+" gp, "+fmt(total)+" bonus XP and "+item+".","level",stamp)

static func _truth_count(d: Dictionary) -> int:
	var n: int=0
	for v in d.values():
		if v==true:
			n+=1
	return n

static func diaries(c: Dictionary,s: Dictionary,stamp: String) -> void:
	var max_level: int=1
	for xp in s["xp"].values():
		max_level=maxi(max_level,RULES.level(float(xp)))
	var completed: int=0
	for name in c.get("quests",{}):
		if RULES.done(c,s,name):
			completed+=1
	var unlocked: int=0
	for r in c.get("regions",[]):
		if RULES.region(c,s,r["id"]):
			unlocked+=1
	var kills: int=0
	for value in s.get("combatV56",{}).get("kills",{}).values():
		kills+=num(value)
	var victories: int=0
	for value in s.get("bossVictories",{}).values():
		if value:
			victories+=1
	var actions: int=maxi(s["log"].size(),num(s.get("actionCount",0)))
	var daily: int=_truth_count(s["daily"])
	var unique: Dictionary={}
	for item in s["collection"]:
		unique[item]=true
	var values: Dictionary={"beast-first":kills,"champion-five":victories,"champion-all":victories,"first-action":actions,"ten-actions":actions,"hundred-actions":actions,"first-quest":completed,"five-quests":completed,"ten-quests":completed,"three-regions":unlocked,"all-regions":unlocked,"seven-dailies":daily,"thirty-dailies":daily,"level-25":max_level,"level-50":max_level,"level-99":max_level,"collection-30":unique.size(),"collection-100":unique.size(),"lego":int(RULES.done(c,s,c.get("brickwrightQuest","")))}
	var records: Dictionary=obj(s,"diaries")
	for d in c.get("diaries",[]):
		if not records.get(d["id"]) and int(values.get(d["id"],0))>=int(d["target"]):
			records[d["id"]]=stamp

static func habit_crests(c: Dictionary,s: Dictionary,h: Dictionary) -> void:
	if h["id"]!="gym-strength":
		return
	var records: Dictionary=s.get("habitCompletions",{}).get(h["id"],{})
	var dates: Array=[]
	for day in records:
		if day is String and day.length()==10 and records[day] is Dictionary:
			var unix: int=int(Time.get_unix_time_from_datetime_string(day+"T12:00:00"))
			if Time.get_date_string_from_unix_time(unix)==day:
				dates.append(day)
	dates.sort()
	for crest in CRESTS:
		if dates.size()<int(crest[0]):
			continue
		var id: String="habit:v60:"+str(h["id"])+":"+str(crest[0])
		var stamp: Variant=records[dates[int(crest[0])-1]].get("t")
		milestone(c,s,id,"habitMilestone",crest[1],str(h["name"])+" · "+str(crest[0])+" lifetime sessions",stamp)
