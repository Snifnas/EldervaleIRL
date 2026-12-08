extends RefCounted
# VG1 domain reducer; only progress_commands calls this on an isolated candidate.
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")
const KINDS=["game_accept","game_complete","game_checkpoint","game_review","game_cosmetic"]

static func reject(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

static func mutate(c: Dictionary,s: Dictionary,command: Dictionary,stamp: String,skin_catalogue: Dictionary={}) -> Dictionary:
	var id: String=str(command.get("route",""))
	var r: Dictionary=C.route(id)
	if r.is_empty() or P.owner(s).is_empty(): return reject("unknown_game")
	var field: Variant=s.get(P.FIELD,{})
	if not field is Dictionary: return reject("invalid_game_state")
	if command.get("kind")=="game_accept":
		if field.has(id): return reject("game_already_accepted")
		# Explicit self-reported resume, never inferred from an account or paid retroactively.
		var archived: Variant=command.get("archived",0)
		if archived!=0 and command.get("confirm_archive")!=true: return reject("game_archive_confirmation_required")
		var fresh: Dictionary=P.fresh(id,P.owner(s),archived,stamp)
		if fresh.is_empty(): return reject("invalid_game_checkpoint")
		field[id]=fresh
		s[P.FIELD]=field
		QUEST.adopt_idle(c,s,str(r["quest"]))
		QUEST.message(s,"Quest accepted: "+str(r["quest"])+".","system",stamp)
		return {"ok":true,"reward":{}}
	if command.get("kind")=="game_cosmetic":
		if not P.cosmetic_toggle(s,id,command.get("id"),command.get("enabled")): return reject("invalid_game_cosmetic")
		return {"ok":true,"reward":{}}
	if command.get("kind")=="game_review":
		if not P.review(s,id,command.get("rating"),command.get("text"),command.get("revision"),stamp): return reject("invalid_game_review")
		return {"ok":true,"reward":{}}
	if command.get("kind")=="game_checkpoint":
		if not P.mark(s,id,command.get("step"),command.get("marker"),stamp): return reject("invalid_game_landmark")
		QUEST.message(s,"Story landmark recorded. No additional reward.","system",stamp)
		return {"ok":true,"reward":{}}
	if command.get("kind")!="game_complete": return reject("unknown_game_command")
	var v: Dictionary=P.projection(s,id)
	if not v.get("ok"): return reject("game_unavailable")
	var current: Dictionary=v["current"]
	if current.is_empty() or command.get("step")!=current["id"]: return reject("stale_game_checkpoint")
	for skill in C.SKILLS:
		if skill not in c.get("skills",[]): return reject("unknown_skill")
	var budget: Dictionary=current["reward"]
	if not P.append(s,id,command.get("step"),stamp): return reject("invalid_game_completion")
	var actual: Dictionary={}
	var base_xp: Dictionary={}
	var skin_bonus: Dictionary={}
	var skin_ids: Dictionary={}
	var total: int=0
	for skill in C.SKILLS:
		var award: Dictionary=REWARD.gain(c,s,skill,int(budget["xp"][skill]),stamp,true,skin_catalogue)
		actual[skill]=int(award["total"])
		base_xp[skill]=int(award["base"])
		if award["bonus"]>0:
			skin_bonus[skill]=int(award["bonus"])
			skin_ids[skill]=award["skinId"]
		total+=int(actual[skill])
	s["coins"]+=budget["gp"]
	s["qp"]+=budget["qp"]
	var label: String=str(r["title"])+" · "+str(current["label"])
	# One activity receipt, no fabricated playtime or gear/effort modifiers.
	var game_record: Dictionary={"k":"Ranged","name":label,"m":0,"credited":0,"xp":actual["Ranged"],"xpBreakdown":actual,"totalXp":total,"gp":budget["gp"],"t":stamp,"rewardEpoch":18,"effort":1,"game":id,"step":current["id"]}
	if not skin_bonus.is_empty(): game_record.merge({"baseXpBreakdown":base_xp,"skinBonusXpBreakdown":skin_bonus,"skinIds":skin_ids},true)
	s["log"].push_front(game_record)
	s["log"]=s["log"].slice(0,500)
	s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
	REWARD.milestone(c,s,"game:"+id+":"+str(current["id"]),"game",label,"Story milestone completed",stamp)
	QUEST.message(s,label+" completed. +"+str(total)+" XP, +"+str(budget["gp"])+" coins.","system",stamp)
	if id==C.RDR2:
		for def in C.COSMETICS:
			if def["step"]==current["id"]: QUEST.message(s,"Cosmetic earned: "+str(def["name"])+". Equip in Gaming Chronicles.","rare",stamp)
	if P.case_earned(s,id):
		if s.get("trackedQuest")==r["quest"]: s["trackedQuest"]=null
		if s.get("followupQuest")==r["quest"]: s["followupQuest"]=null
		REWARD.milestone(c,s,"game:"+id+":finished","achievement",r["achievement"],"Title unlocked: "+str(r["title_reward"]),stamp)
		QUEST.message(s,"QUEST COMPLETE: "+str(r["quest"])+". Collection entitlement earned.","rare",stamp)
	REWARD.unlocks(c,s,stamp)
	REWARD.diaries(c,s,stamp)
	var reward: Dictionary={"xp":total,"xpBreakdown":actual,"gp":budget["gp"],"qp":budget["qp"],"credited":0,"drop":null}
	if not skin_bonus.is_empty(): reward.merge({"baseXpBreakdown":base_xp,"skinBonusXpBreakdown":skin_bonus,"skinIds":skin_ids},true)
	return {"ok":true,"reward":reward}
