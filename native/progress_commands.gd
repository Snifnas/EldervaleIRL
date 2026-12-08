extends RefCounted
# Commands are domain-specific, never arbitrary XP. The caller supplies one
# confirmed snapshot, trusted local clock, and two frozen random rolls.
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const SAVE=preload("res://save_contract.gd")
const ECONOMY=preload("res://economy_commands.gd")
const ROADWARD=preload("res://roadward_merchant.gd")
const INCIDENTS=preload("res://regional_incidents.gd")
const FESTIVAL=preload("res://lantern_festival.gd")
const PHENOMENON=preload("res://distant_lights.gd")
const EXPLORATION=preload("res://exploration_rules.gd")
const RARE_FRONTIER=preload("res://rare_frontier.gd")
const HIDDEN=preload("res://hidden_interiors.gd")
const PUZZLES=preload("res://frontier_puzzles.gd")
const HOME=preload("res://home_rules.gd")
const LORE=preload("res://lore_rules.gd")
const COMBAT=preload("res://combat_progress.gd")
const COMBAT_RULES=preload("res://combat_rules.gd")
const MEDIA=preload("res://media_quest.gd")
const GAMES=preload("res://game_quest.gd")
const GLIMPSE=preload("res://sublime_habit.gd")
const DIAGNOSTIC=preload("res://diagnostic_habit.gd")
const SKIN_RULES=preload("res://skin_rules.gd")

static func reject(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

static func _integer(v: Variant,lo: int,hi: int) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)==floor(float(v)) and float(v)>=lo and float(v)<=hi

static func _valid_stamp(stamp: String,unix: int) -> bool:
	return stamp.length()==24 and stamp.ends_with("Z") and stamp.substr(0,19)==Time.get_datetime_string_from_unix_time(unix)

static func _result(c: Dictionary,before: Dictionary,s: Dictionary,reward: Dictionary={}) -> Dictionary:
	preload("res://sublime_history.gd").recover(s,before)
	if SAVE.prepare("domain-fixture","revision",before,s,c.get("skills",[])).is_empty():
		return reject("invalid_candidate")
	return {"ok":true,"state":s,"reward":reward}

static func pin(c: Dictionary,s: Dictionary,date: String) -> Array:
	var board: Array=RULES.daily_board(c,s,date)
	if board.size()!=3:
		return []
	var daily: Dictionary=REWARD.obj(s,"daily66")
	var days: Dictionary=REWARD.obj(daily,"days")
	REWARD.obj(daily,"prefs")
	if not SAVE.same_json(days.get(date),board):
		days[date]=board.duplicate(true)
		var now: int=int(Time.get_unix_time_from_datetime_string(date+"T00:00:00"))
		for d in days.keys():
			if d is String and d.length()==10 and now-int(Time.get_unix_time_from_datetime_string(d+"T00:00:00"))>60*86400:
				days.erase(d)
	return board

static func apply(c: Dictionary,before: Dictionary,command: Dictionary,stamp: String,unix: int,roll: float=0.99,pick: float=0.5,skin_catalogue: Dictionary={}) -> Dictionary:
	if not SAVE.valid_state(before,c.get("skills",[])) or not _valid_stamp(stamp,unix) or not is_finite(roll) or not is_finite(pick) or roll<0 or roll>=1 or pick<0 or pick>=1:
		return reject("invalid_context")
	if before.get("discoveryEpoch")!=16 or before.get("rewardEpoch")!=18 or before.get("rewardRepairEpoch")!=18 or not before.has("qp"):
		return reject("legacy_repair_required")
	var kind: String=str(command.get("kind",""))
	var s: Dictionary=before.duplicate(true)
	var skins: Dictionary=skin_catalogue
	var day: String=RULES.lisbon_day(unix)
	if kind=="habit_note":
		if command.get("id")!=DIAGNOSTIC.ID or s.get("name")!=DIAGNOSTIC.OWNER: return reject("habit_unavailable")
		if command.get("day")!=day: return reject("day_changed")
		var assigned: bool=false
		for h in c.get("habits",[]):
			if h.get("id")==DIAGNOSTIC.ID and h.get("owner")==DIAGNOSTIC.OWNER and h.get("clinical")==true:
				assigned=true
				break
		if not assigned: return reject("habit_unavailable")
		var note: Variant=command.get("memory")
		if not GLIMPSE.valid_memory(note) or str(note).strip_edges().is_empty(): return reject("invalid_memory")
		var receipt_key: String=str(command.get("receiptKey",day))
		if GLIMPSE.receipt_day(receipt_key)!=day: return reject("day_changed")
		var rec: Variant=s.get("habitCompletions",{}).get(DIAGNOSTIC.ID,{}).get(receipt_key)
		if not DIAGNOSTIC.valid_receipt(rec): return reject("habit_unavailable")
		if rec.has("memory"): return reject("already_completed")
		rec["memory"]=str(note).strip_edges()
		# No new activity, reward, or milestone; preserve the original receipt.
		if SAVE.prepare("domain-fixture","revision",before,s,c.get("skills",[])).is_empty(): return reject("invalid_candidate")
		return {"ok":true,"state":s,"reward":{}}
	if kind in GAMES.KINDS:
		var game_result: Dictionary=GAMES.mutate(c,s,command,stamp,skins)
		if not game_result.get("ok"): return reject(str(game_result.get("reason","game_unavailable")))
		return _result(c,before,s,game_result.get("reward",{}))
	if kind in MEDIA.KINDS:
		var media_result: Dictionary=MEDIA.mutate(c,s,command,stamp,skins)
		if not media_result.get("ok"): return reject(str(media_result.get("reason","media_unavailable")))
		return _result(c,before,s,media_result.get("reward",{}))
	if kind in ["bounty_accept","bounty_claim","security_claim"]:
		var id: String=str(command.get("id",""))
		if kind=="security_claim":
			if not RULES.region(c,s,id) or COMBAT.claim_region(c,s,id).is_empty(): return reject("security_unavailable")
		else:
			var d: Dictionary=COMBAT_RULES.definition(c,id)
			if d.is_empty() or d["boss"] or not RULES.region(c,s,d["gate"]): return reject("bounty_unavailable")
			var result: Dictionary=COMBAT.bounty(c,s,id,"accept" if kind=="bounty_accept" else "claim")
			if result.is_empty(): return reject("bounty_unavailable")
			if kind=="bounty_claim":
				REWARD.milestone(c,s,"bounty:"+id,"discovery",result["title"],"Contract turned in · "+str(result["gp"])+" gp",stamp)
				if id=="market-2":
					REWARD.milestone(c,s,"town:merchant-restored","discovery","The Merchant's Restored Name","The recovered ledger restores the trader’s name.",stamp)
		REWARD.diaries(c,s,stamp)
		return _result(c,before,s)
	if kind in HOME.KINDS or kind in LORE.KINDS:
		var reason: String=HOME.mutate(c,s,command,stamp) if kind in HOME.KINDS else LORE.mutate(c,s,command,stamp)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="frontier_puzzle":
		var id: String=str(command.get("id",""))
		if not HIDDEN.accessible(c,s,HIDDEN.definition(id)): return reject("hidden_room_locked")
		var reason: String=PUZZLES.record(s,id,command.get("attempt"),stamp)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="hidden_evidence":
		var reason: String=HIDDEN.mutate(c,s,command,stamp)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="rare_observation":
		var reason: String=RARE_FRONTIER.mutate(c,s,command,stamp)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="exploration":
		var reason: String=EXPLORATION.mutate(c,s,command,stamp)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="phenomenon":
		var reason: String=PHENOMENON.mutate(c,s,command,stamp,unix)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="festival":
		var reason: String=FESTIVAL.mutate(c,s,command,stamp,unix)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="incident":
		var reason: String=INCIDENTS.mutate(c,s,command,stamp,unix)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind=="roadward_buy":
		var reason: String=ROADWARD.buy(c,s,command,stamp,unix)
		if not reason.is_empty(): return reject(reason)
		return _result(c,before,s)
	if kind in ECONOMY.KINDS:
		var reason: String=ECONOMY.mutate(c,s,command,stamp)
		if not reason.is_empty(): return reject(reason)
		REWARD.diaries(c,s,stamp)
		return _result(c,before,s)
	if kind=="fa8_claim":
		var name: String=str(command.get("quest",""))
		var q: Dictionary=RULES.quest(c,name,str(s.get("name","")))
		var item: String=str(q.get("extra",""))
		var gear: Dictionary=c.get("items",{}).get(item,{})
		if not gear.get("fa8",false) or gear.get("quest")!=name or not RULES.done(c,s,name) or s.get("collection",[]).has(item): return reject("adventure_reward_unavailable")
		if not REWARD.give(c,s,item,stamp): return reject("adventure_reward_unavailable")
		QUEST.message(s,"QUEST RELIC EARNED: "+item+".","rare",stamp)
		return _result(c,before,s)
	if kind=="sublime_claim":
		if not REWARD.sublime_rewards(c,s,stamp): return reject("sublime_rewards_unavailable")
		return _result(c,before,s)
	if kind=="discover":
		s=QUEST.discover(c,before,str(command.get("quest","")),stamp)
		return _result(c,before,s) if not s.is_empty() else reject("quest_unavailable")
	if kind=="interior_secret":
		var world_data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
		if not world_data is Dictionary: return reject("interior_unavailable")
		for room in world_data.get("rooms",[]):
			if room["id"]!=command.get("room"): continue
			var floors: Array=room.get("plans",[])
			if not RULES.region(c,s,room.get("gate","alderwick")) or not _integer(command.get("floor"),0,floors.size()-1): return reject("interior_unavailable")
			if room.get("type")=="player-home" and not HOME.state(c,s)["claimed"]: return reject("cottage_unclaimed")
			var floor: int=int(command["floor"])
			for spot in floors[floor].get("spots",[]):
				if spot.get("action")!="secret": continue
				var id: String="interior:"+str(room["id"])+":"+str(floor)
				if not REWARD.milestone(c,s,id,"discovery",str(room["name"])+" · Hidden detail",str(spot["text"]),stamp): return reject("already_discovered")
				return _result(c,before,s)
		return reject("interior_unavailable")
	if kind=="curiosity":
		var id: String=str(command.get("id",""))
		for item in c.get("curiosities",[]):
			if item.get("id")!=id:
				continue
			if not REWARD.milestone(c,s,"town:"+id,"discovery",item["name"],item["text"],stamp):
				return reject("already_discovered")
			QUEST.message(s,"ALDERWICK DISCOVERY: "+str(item["name"]),"rare",stamp)
			return _result(c,before,s)
		return reject("unknown_curiosity")
	if kind=="track":
		s=QUEST.track(c,before,str(command.get("quest","")),bool(command.get("toggle",false)))
		return _result(c,before,s) if not s.is_empty() else reject("quest_unavailable")
	if kind=="pin_daily" or kind=="daily_preferences":
		if command.get("day")!=day or pin(c,s,day).size()!=3:
			return reject("day_changed")
		if kind=="daily_preferences":
			var key: String=str(command.get("key",""))
			if key not in ["indoor","lowDemand"] or not command.get("enabled") is bool:
				return reject("invalid_preference")
			s["daily66"]["prefs"][key]=command["enabled"]
		return _result(c,before,s)
	if kind not in ["quest","daily","habit"]:
		return reject("unsupported_command")
	# Momentary rituals are self-reported, not fabricated minute-based sessions.
	if kind=="habit" and command.get("id")==DIAGNOSTIC.ID:
		return _diagnostic(c,before,s,command,day,stamp,skins)
	if kind=="habit" and command.get("id")==GLIMPSE.ID:
		return _glimpse(c,before,s,command,day,stamp,skins)
	if not _integer(command.get("minutes"),1,720):
		return reject("invalid_minutes")
	var minutes: int=int(command["minutes"])
	if kind=="habit":
		if command.get("day")!=day:
			return reject("day_changed")
		var h: Dictionary={}
		for candidate in c.get("habits",[]):
			if candidate["id"]==command.get("id") and candidate["owner"]==s.get("name"):
				h=candidate
				break
		if h.is_empty() or minutes<int(h["minimum"]):
			return reject("habit_unavailable")
		var history: Dictionary=REWARD.obj(REWARD.obj(s,"habitCompletions"),h["id"])
		if history.has(day):
			return reject("already_completed")
		var xp_award: Dictionary=REWARD.gain(c,s,h["skill"],int(h["xp"]),stamp,true,skins)
		history[day]={"t":stamp,"minutes":minutes,"xp":h["xp"],"gp":h["gp"]}
		if xp_award["bonus"]>0: history[day].merge({"creditedXp":xp_award["total"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
		s["coins"]+=h["gp"]
		REWARD.objective(c,s,"habit:"+str(h["id"])+":"+day,h["skill"],minutes,false,stamp)
		var habit_record: Dictionary={"k":h["skill"],"name":str(h["name"])+" · Gym session","m":minutes,"credited":minutes,"xp":xp_award["total"],"gp":h["gp"],"t":stamp,"rewardEpoch":18,"habit":h["id"],"habitDay":day}
		if xp_award["bonus"]>0: habit_record.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
		s["log"].push_front(habit_record)
		s["log"]=s["log"].slice(0,500)
		s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
		QUEST.message(s,"Habit complete: "+str(h["name"])+". +"+str(int(xp_award["total"]))+" "+str(h["skill"])+" XP, +"+str(int(h["gp"]))+" coins.","level",stamp)
		REWARD.habit_crests(c,s,h)
		REWARD.unlocks(c,s,stamp)
		REWARD.diaries(c,s,stamp)
		var habit_reward: Dictionary={"xp":xp_award["total"],"gp":h["gp"],"credited":minutes,"drop":null}
		if xp_award["bonus"]>0: habit_reward.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
		return _result(c,before,s,habit_reward)
	if not _integer(command.get("effort"),1,3):
		return reject("invalid_effort")
	var effort: int=int(command["effort"])
	var skill: String=""
	var title: String=""
	var cap: float=0
	var extra: float=1
	var meta: Dictionary={}
	var quest_name: String=""
	var q: Dictionary={}
	var step_index: int=0
	var prior: float=0
	var finish: bool=true
	var daily: Dictionary={}
	if kind=="quest":
		quest_name=str(command.get("quest",""))
		q=RULES.quest(c,quest_name,str(s.get("name","")))
		if q.is_empty() or not QUEST.known(s,quest_name) or QUEST.locked(c,s,quest_name) or RULES.done(c,s,quest_name):
			return reject("quest_unavailable")
		if not _integer(command.get("step"),0,q["steps"].size()-1) or not command.get("finish") is bool:
			return reject("invalid_objective")
		step_index=int(command["step"])
		if s["quests"].get(quest_name,0)!=step_index or s.get("questCompletions",{}).has(quest_name):
			return reject("stale_objective")
		var step: Array=q["steps"][step_index]
		skill=step[1]
		title=step[0]
		prior=maxf(0,float(s.get("questMinutes",{}).get(quest_name,{}).get(str(step_index),0)))
		cap=maxf(0,ceilf(float(step[2])*1.5)-prior)
		finish=command["finish"]
		if not finish and cap<=0:
			return reject("cap_reached")
		meta={"quest":quest_name,"step":step_index,"partial":not finish}
		if q.get("sublimePractice",false): meta["sublimePractice"]=true
		if q.get("veiledArchive",false): effort=1
	else:
		if command.get("day")!=day:
			return reject("day_changed")
		var board: Array=pin(c,s,day)
		for entry in board:
			if entry["id"]==command.get("id"):
				daily=entry
				break
		if daily.is_empty() or daily.get("key")!=command.get("key") or minutes<int(daily["min"]):
			return reject("daily_unavailable")
		if s["daily"].get(day+":"+str(int(daily["id"])),false):
			return reject("already_completed")
		skill=daily["k"]
		title=daily["name"]
		cap=ceilf(float(daily["min"])*1.5)
		extra=1.15
		meta={"daily":int(daily["id"]),"dailyDay":day}
	if skill not in c["skills"]:
		return reject("unknown_skill")
	var result: Dictionary={}
	if kind=="quest" and q.has("fixedReadingXp"):
		# Catalogue-owned budget; client minutes, effort and gear cannot inflate chapter XP.
		result=REWARD.reading_reward(c,s,skill,title,minutes,effort,cap,meta,stamp,int(q["fixedReadingXp"][step_index]) if finish else 0,skins)
	else:
		result=REWARD.reward(c,s,skill,title,minutes,effort,extra,cap,meta,stamp,roll,pick,skins)
	if result["credited"]>0:
		s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
	if kind=="daily":
		s["daily"][day+":"+str(int(daily["id"]))]=true
		if daily.get("rare",false):
			REWARD.give(c,s,"Relic Fragment",stamp)
			QUEST.message(s,"RARE COMMISSION: Relic Fragment earned.","rare",stamp)
		QUEST.message(s,"Daily challenge complete!","level",stamp)
	else:
		REWARD.obj(REWARD.obj(s,"questMinutes"),quest_name)[str(step_index)]=prior+result["credited"]
		QUEST.adopt_idle(c,s,quest_name)
		if finish:
			s["quests"][quest_name]=step_index+1
			if q.has("fixedReadingXp") and not s["log"].is_empty():
				var sublime=preload("res://sublime_catalog.gd")
				if quest_name==sublime.NAME or q.get("sublimePractice",false):
					# Same stable identity as the rolling log, retained after its 500-row cap.
					var record: Dictionary=s["log"][0]
					var digest: String=SAVE.browser_json(record).sha256_text()
					var durable: Dictionary=REWARD.obj(REWARD.obj(s,"sublimeChronicleV1"),quest_name)
					durable[str(step_index)]={"id":"activity:"+digest,"t":stamp,"name":title,"m":minutes,"xp":result["xp"],"skill":skill}
			if RULES.done(c,s,quest_name):
				REWARD.finish_quest(c,s,quest_name,q,stamp)
				LORE.grant_mantles(c,s,stamp)
	if kind=="daily" or finish:
		var id: String="quest:"+quest_name+":"+str(step_index) if kind=="quest" else "daily:"+day+":"+str(int(daily["id"]))
		var credited: float=prior+result["credited"] if kind=="quest" else result["credited"]
		var rarity: int=int(c["items"].get(result["drop"],{}).get("rarity",0))
		if not q.get("sublimePractice",false) and not q.get("veiledArchive",false): REWARD.objective(c,s,id,skill,credited,not str(result["drop"]).is_empty() and rarity>=2,stamp)
	REWARD.unlocks(c,s,stamp)
	REWARD.diaries(c,s,stamp)
	return _result(c,before,s,result)

static func _glimpse(c: Dictionary,before: Dictionary,s: Dictionary,command: Dictionary,day: String,stamp: String,skin_catalogue: Dictionary={}) -> Dictionary:
	if command.get("day")!=day: return reject("day_changed")
	if s.get("name")!=GLIMPSE.OWNER: return reject("habit_unavailable")
	var assigned: bool=false
	for h in c.get("habits",[]):
		if h.get("id")==GLIMPSE.ID and h.get("owner")==GLIMPSE.OWNER and h.get("untimed")==true:
			assigned=true
			break
	if not assigned or GLIMPSE.SKILL not in c.get("skills",[]): return reject("habit_unavailable")
	if command.has("minutes") and not _integer(command["minutes"],0,0): return reject("invalid_minutes")
	var history: Dictionary=REWARD.obj(REWARD.obj(s,"habitCompletions"),GLIMPSE.ID)
	var receipt_key: String=str(command.get("receiptKey",day))
	if history.has(receipt_key): return reject("already_completed")
	if receipt_key!=GLIMPSE.next_key(history,day): return reject("stale_habit_receipt")
	var raw: Variant=command.get("memory","")
	if not GLIMPSE.valid_memory(raw): return reject("invalid_memory")
	var memory: String=str(raw).strip_edges()
	var receipt: Dictionary={"t":stamp,"minutes":0,"xp":GLIMPSE.XP,"gp":0,"untimed":true}
	if not memory.is_empty(): receipt["memory"]=memory
	history[receipt_key]=receipt
	var xp_award: Dictionary=REWARD.gain(c,s,GLIMPSE.SKILL,GLIMPSE.XP,stamp,true,skin_catalogue)
	# No credited time, objective materials, random loot or gym crests.
	var log_record: Dictionary={"k":GLIMPSE.SKILL,"name":GLIMPSE.NAME,"m":0,"credited":0,"xp":xp_award["total"],"gp":0,"t":stamp,"rewardEpoch":18,"habit":GLIMPSE.ID,"habitDay":day,"habitReceipt":receipt_key}
	if xp_award["bonus"]>0: log_record.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	s["log"].push_front(log_record)
	s["log"]=s["log"].slice(0,500)
	s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
	QUEST.message(s,"A moment of wonder recorded. +"+str(xp_award["total"])+" Prayer XP.","level",stamp)
	for title in GLIMPSE.record_milestones(s,day):
		QUEST.message(s,"Moment of wonder milestone: "+str(title)+".","system",stamp)
	REWARD.unlocks(c,s,stamp)
	var reward: Dictionary={"xp":xp_award["total"],"gp":0,"credited":0,"drop":null}
	if xp_award["bonus"]>0: reward.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	return _result(c,before,s,reward)

static func _diagnostic(c: Dictionary,before: Dictionary,s: Dictionary,command: Dictionary,day: String,stamp: String,skin_catalogue: Dictionary={}) -> Dictionary:
	if command.get("day")!=day: return reject("day_changed")
	if s.get("name")!=DIAGNOSTIC.OWNER: return reject("habit_unavailable")
	var assigned: bool=false
	for h in c.get("habits",[]):
		if h.get("id")==DIAGNOSTIC.ID and h.get("owner")==DIAGNOSTIC.OWNER and h.get("clinical")==true:
			assigned=true
			break
	if not assigned or DIAGNOSTIC.SKILL not in c.get("skills",[]): return reject("habit_unavailable")
	if command.has("minutes") and not _integer(command["minutes"],0,0): return reject("invalid_minutes")
	var history: Dictionary=REWARD.obj(REWARD.obj(s,"habitCompletions"),DIAGNOSTIC.ID)
	var receipt_key: String=str(command.get("receiptKey",day))
	if history.has(receipt_key): return reject("already_completed")
	if receipt_key!=GLIMPSE.next_key(history,day): return reject("stale_habit_receipt")
	var payload: Variant=command.get("clinical")
	# New clients self-attest with one action; old structured clients remain compatible.
	if command.has("clinical") and not DIAGNOSTIC.valid(payload): return reject("incomplete_clinical_review")
	history[receipt_key]=DIAGNOSTIC.receipt(stamp,payload)
	var xp_award: Dictionary=REWARD.gain(c,s,DIAGNOSTIC.SKILL,DIAGNOSTIC.XP,stamp,true,skin_catalogue)
	var log_record: Dictionary={"k":DIAGNOSTIC.SKILL,"name":DIAGNOSTIC.NAME,"m":0,"credited":0,"xp":xp_award["total"],"gp":0,"t":stamp,"rewardEpoch":18,"habit":DIAGNOSTIC.ID,"habitDay":day,"habitReceipt":receipt_key}
	if xp_award["bonus"]>0: log_record.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	s["log"].push_front(log_record)
	s["log"]=s["log"].slice(0,500)
	s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
	QUEST.message(s,"Diagnostic ritual complete. +"+str(xp_award["total"])+" Magic XP.","level",stamp)
	for title in DIAGNOSTIC.record_milestones(s,history,day):
		QUEST.message(s,"Clinical study milestone: "+str(title)+".","system",stamp)
	REWARD.unlocks(c,s,stamp)
	var reward: Dictionary={"xp":xp_award["total"],"gp":0,"credited":0,"drop":null}
	if xp_award["bonus"]>0: reward.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	return _result(c,before,s,reward)

# Isolated SK3 quest/reward handoff. Never pass this projection to the live save coordinator.
static func apply_skin_fixture(c: Dictionary,before: Dictionary,command: Dictionary,stamp: String,unix: int,revision: String,skins: Dictionary,roll: float=0.99,pick: float=0.5) -> Dictionary:
	if not revision.begins_with("skin-fixture:") or skins.is_empty(): return reject("fixture_only")
	var ordinary: Dictionary=apply(c,before,command,stamp,unix,roll,pick)
	if not ordinary.get("ok",false): return ordinary
	var grants: Dictionary=preload("res://skin_combat.gd").grant_earned(skins,c,ordinary["state"])
	if grants.is_empty(): return reject("invalid_skin_state")
	return {"ok":true,"fixtureOnly":true,"state":grants["state"],"reward":ordinary.get("reward",{}),"unlockedSkins":grants["unlocked"]}
