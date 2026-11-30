extends RefCounted
const COMBAT=preload("res://combat_progress.gd")
const SESSION=preload("res://combat_session.gd")
const SAVE=preload("res://save_contract.gd")
const COMMAND=preload("res://progress_commands.gd")
static func run(c: Dictionary) -> String:
	if c.get("combat",{}).get("legendSites",[]).size()!=5: return "Missing five original legend locations"
	var s: Dictionary=c["base"].duplicate(true)
	var stamp: String="2026-11-30T12:00:00.000Z"
	var unix: int=1796040000
	for k in s["xp"]: s["xp"][k]=200000000
	s["qp"]=999
	s["worldUnlocks"]={}
	for r in c["regions"]: s["worldUnlocks"][r["id"]]=true
	var base_xp: Dictionary=s["xp"].duplicate(true)
	for site in c["combat"]["legendSites"]:
		if COMBAT.site_visible(c,s,site,unix*1000): return "Locked legend leaked"
	s["quests"]["A Catalogue of Small Lives"]=1
	for stage in range(3):
		var visible: Array=[]
		for site in c["combat"]["legendSites"]:
			if COMBAT.site_visible(c,s,site,unix*1000): visible.append(site)
		if visible.size()!=1 or visible[0]["stage"]!=stage: return "Legend stage visibility mismatch"
		if COMBAT.record_observation(c,s,"moonlit-stag",stage+1,stamp).size()>0: return "Skipped stage accepted"
		var r: Dictionary=COMBAT.record_observation(c,s,"moonlit-stag",stage,stamp)
		if r.is_empty() or r["resolved"]!=(stage==2): return "Legend observation failed"
	if s["inventory"].get("Moonlit antler keepsake",0)!=1 or not COMBAT.record_observation(c,s,"moonlit-stag",2,stamp).is_empty(): return "Duplicate legend reward"
	if not SAVE.same_json(s["xp"],base_xp): return "Observation granted skill XP"
	s["quests"]["A Price for a Name"]=1
	COMBAT.state(s)["kills"]["market-1"]=1
	var session: RefCounted=SESSION.new()
	var mode: String=c["combat"]["catalog"]["modes"][2]["id"]
	if not session.call("start",c,s,"legend:wandering-treasury",mode,unix*1000,"practice:0",1234): return "Legend duel not available"
	if session.get("e")["def"]["name"]!="The Wandering Treasury": return "Wrong legend variant"
	var accepted: Dictionary=COMMAND.apply(c,s,{"kind":"bounty_accept","id":"market-1"},stamp,unix)
	if not accepted.get("ok",false): return "Bounty acceptance failed"
	var claim: Dictionary=COMMAND.apply(c,accepted["state"],{"kind":"bounty_claim","id":"market-1"},stamp,unix)
	if not claim.get("ok",false) or not SAVE.same_json(claim["state"]["xp"],base_xp): return "Bounty claim failed"
	if COMMAND.apply(c,claim["state"],{"kind":"bounty_claim","id":"market-1"},stamp,unix).get("ok",false): return "Duplicate bounty accepted"
	return ""
