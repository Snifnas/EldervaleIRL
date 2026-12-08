extends RefCounted
# Native quest domain. Stored inside the existing revision-checked account JSON.
# Never write generic quest indexes or change the shared browser catalogue.
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")
const REWARD=preload("res://progress_rewards.gd")
const QUEST=preload("res://quest_rules.gd")
const ROUTE="the-mentalist"
const NAME="The Scarlet Archive"
const FIELD="nativeMediaV1"
const SKILL="Thieving"
const XP: int=32
const GP: int=10
const INVESTIGATION=preload("res://media_investigation.gd")
const COLLECTIBLES=preload("res://media_collectibles.gd")
const KINDS=["media_accept","media_complete","media_theory_add","media_theory_edit","media_theory_delete","media_cosmetic"]

static func present(s: Dictionary) -> bool:
	return s.has(FIELD) and (not s[FIELD] is Dictionary or s[FIELD].has(ROUTE))

static func record(s: Dictionary) -> Dictionary:
	if not s.get(FIELD) is Dictionary: return {}
	var value: Variant=s[FIELD].get(ROUTE)
	return value if value is Dictionary else {}

static func owner(s: Dictionary) -> String:
	return str(s.get("name","")).strip_edges().to_lower()

static func valid_record(s: Dictionary) -> bool:
	var r: Dictionary=record(s)
	return not r.is_empty() and not owner(s).is_empty() and r.get("owner")==owner(s) and r.get("accepted_at") is String and not str(r.get("accepted_at","")).is_empty() and P.valid_state(C.get_route(ROUTE),r)

static func projection(s: Dictionary) -> Dictionary:
	if not valid_record(s): return {"ok":false}
	return P.view(C.get_route(ROUTE),record(s))

static func done(s: Dictionary) -> bool:
	return bool(projection(s).get("finished",false))

static func mutate(c: Dictionary,s: Dictionary,command: Dictionary,stamp: String,skin_catalogue: Dictionary={}) -> Dictionary:
	if command.get("route")!=ROUTE or owner(s).is_empty(): return {"ok":false,"reason":"unknown_media_route"}
	var route: Dictionary=C.get_route(ROUTE)
	var kind: String=str(command.get("kind",""))
	if kind=="media_accept":
		if present(s): return {"ok":false,"reason":"archive_already_accepted"}
		if s.has(FIELD) and not s[FIELD] is Dictionary: return {"ok":false,"reason":"invalid_archive_record"}
		var checkpoint: Variant=command.get("checkpoint","")
		if not checkpoint is String: return {"ok":false,"reason":"invalid_checkpoint"}
		var r: Dictionary=P.fresh(route)
		if not checkpoint.is_empty():
			if checkpoint!=C.suggested_checkpoint(owner(s),ROUTE): return {"ok":false,"reason":"invalid_checkpoint"}
			var proposal: Dictionary=P.archive(route,r,checkpoint)
			if not proposal.get("ok"): return {"ok":false,"reason":"invalid_checkpoint"}
			r=proposal["state"]
		r["owner"]=owner(s)
		r["accepted_at"]=stamp
		REWARD.obj(s,FIELD)[ROUTE]=r
		QUEST.adopt_idle(c,s,NAME)
		QUEST.message(s,"Quest accepted: "+NAME+".","system",stamp)
		return {"ok":true,"reward":{}}
	if kind=="media_cosmetic":
		var cosmetic_reason: String=COLLECTIBLES.toggle(s,command)
		return {"ok":true,"reward":{}} if cosmetic_reason.is_empty() else {"ok":false,"reason":cosmetic_reason}
	if kind in INVESTIGATION.KINDS:
		if not valid_record(s): return {"ok":false,"reason":"archive_not_available"}
		var reason: String=INVESTIGATION.mutate(record(s),projection(s),command,stamp)
		return {"ok":true,"reward":{}} if reason.is_empty() else {"ok":false,"reason":reason}
	if kind!="media_complete" or not valid_record(s): return {"ok":false,"reason":"archive_not_available"}
	if SKILL not in c.get("skills",[]): return {"ok":false,"reason":"unknown_skill"}
	var before: Dictionary=record(s)
	var view: Dictionary=P.view(route,before)
	var current: Dictionary=view["current"]
	if current.is_empty() or command.get("episode")!=current["id"]: return {"ok":false,"reason":"stale_episode"}
	var result: Dictionary=P.complete(route,before,current["id"],stamp)
	if not result.get("ok"): return {"ok":false,"reason":result.get("error","invalid_episode")}
	# Fixed low-effort reward: self-reported viewing; no minutes, effort,
	# gear multipliers, loot rolls, partial claims or arbitrary XP input.
	var new_record: Dictionary=result["state"]
	s[FIELD][ROUTE]=new_record
	var xp_award: Dictionary=REWARD.gain(c,s,SKILL,XP,stamp,true,skin_catalogue)
	var credited_xp: int=int(xp_award["total"])
	s["coins"]+=GP
	var label: String="The Mentalist · S%dE%02d · %s" % [current["season"],current["episode"],current["title"]]
	var media_record: Dictionary={"k":SKILL,"name":label,"m":current["minutes"],"credited":current["minutes"],"xp":credited_xp,"gp":GP,"t":stamp,"rewardEpoch":18,"effort":1,"media":ROUTE,"episode":current["id"]}
	if xp_award["bonus"]>0: media_record.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	s["log"].push_front(media_record)
	s["log"]=s["log"].slice(0,500)
	s["actionCount"]=maxi(s["log"].size(),REWARD.num(s.get("actionCount",0))+1)
	QUEST.message(s,"Viewing recorded: "+label+". +"+str(credited_xp)+" "+SKILL+" XP, +"+str(GP)+" coins.","system",stamp)
	var after: Dictionary=P.view(route,new_record)
	# Chapter rewards are deterministic derived entitlements, never repeatable grants.
	var season: int=int(current["season"])
	var chapter: Dictionary=after["chapters"][season-1]
	if chapter["status"]=="complete":
		QUEST.message(s,"ARCHIVE COLLECTIBLE: Chapter "+str(season)+" film canister.","rare",stamp)
		for collectible in COLLECTIBLES.earned(s):
			if collectible["chapter"]==season: QUEST.message(s,"COSMETIC UNLOCKED: "+str(collectible["name"])+".","rare",stamp)
		REWARD.milestone(c,s,"media:"+ROUTE+":chapter:"+str(season),"media",NAME+" · Chapter "+str(season),"Viewing chapter completed",stamp)
	if after["finished"]:
		if s.get("trackedQuest")==NAME: s["trackedQuest"]=null
		if s.get("followupQuest")==NAME: s["followupQuest"]=null
		QUEST.message(s,"COTTAGE EXHIBIT UNLOCKED: "+COLLECTIBLES.TROPHY+".","rare",stamp)
		REWARD.milestone(c,s,"media:"+ROUTE+":finished","media",NAME,"Series viewing quest complete",stamp)
	REWARD.unlocks(c,s,stamp)
	REWARD.diaries(c,s,stamp)
	var reward: Dictionary={"xp":credited_xp,"gp":GP,"credited":current["minutes"],"drop":null}
	if xp_award["bonus"]>0: reward.merge({"baseXp":xp_award["base"],"skinBonusXp":xp_award["bonus"],"skinId":xp_award["skinId"]},true)
	return {"ok":true,"reward":reward}
