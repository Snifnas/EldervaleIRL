extends SceneTree
const SCHOLAR=preload("res://scholar_catalog.gd")
const BOOK=preload("res://scholar_book.gd")
const RULES=preload("res://game_rules.gd")
const QUEST=preload("res://quest_rules.gd")
const HOME=preload("res://home_rules.gd")
func _initialize() -> void:
	var c: Dictionary=SCHOLAR.load_catalog()
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=SCHOLAR.OWNER
	s["home"]={"claimed":true}
	var initial: int=c["questSites"].size()
	SCHOLAR.augment(c)
	assert(c["questSites"].size()==initial)
	assert(RULES.quest(c,SCHOLAR.NAME,"another_player").is_empty())
	assert(QUEST.locked(c,s,SCHOLAR.CASES[0][0]))
	assert(HOME.scholarly_exhibit(c,s).is_empty())
	s["quests"][SCHOLAR.NAME]=4
	s["questCompletions"]={SCHOLAR.NAME:{"xp":{"Magic":2700,"Runecraft":600,"Thieving":360,"Defence":200}}}
	assert(SCHOLAR.earned(s))
	assert(not HOME.scholarly_exhibit(c,s).is_empty())
	assert(not QUEST.locked(c,s,SCHOLAR.CASES[0][0]))
	assert(QUEST.locked(c,s,SCHOLAR.CASES[1][0]))
	assert(SCHOLAR.next_case(s)==SCHOLAR.CASES[0][0])
	var model: Node3D=BOOK.build(s)
	assert(model.get_child_count()>1)
	model.free()
	assert(_sublime(c))
	print("Scholar catalog, owner gates, prerequisites and book mesh passed")

	quit()

func _sublime(c: Dictionary) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	var commands=preload("res://progress_commands.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=SCHOLAR.OWNER
	var q: Dictionary=RULES.quest(c,sublime.NAME,s["name"])
	if q.get("steps",[]).size()!=13 or QUEST.locked(c,s,sublime.NAME): return false
	if not RULES.quest(c,sublime.NAME,"other_player").is_empty(): return false
	var sims: String=""
	for entry in c["questSites"]:
		var other: String=str(entry.get("q",""))
		if entry.get("hub")=="mind" and other!=sublime.NAME and other!=SCHOLAR.NAME and entry.get("line")!=SCHOLAR.LINE and QUEST.active(c,s,entry) and not QUEST.locked(c,s,other):
			sims=other
			break
	if sims.is_empty(): return false
	var stamp: String="2026-12-03T07:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	s=QUEST.discover(c,s,sims,stamp)
	if s.is_empty(): return false
	var original: Dictionary=s.duplicate(true)
	var start: Dictionary=commands.apply(c,s,{"kind":"discover","quest":sublime.NAME},stamp,unix)
	if not start.get("ok") or not save.same_json(s,original): return false
	s=start["state"]
	if not QUEST.known(s,sims) or not QUEST.known(s,sublime.NAME) or s.get("trackedQuest")!=sims: return false
	var invalid: Dictionary={"kind":"quest","quest":sublime.NAME,"step":1,"minutes":30,"effort":2,"finish":true}
	if commands.apply(c,s,invalid,stamp,unix).get("ok"): return false
	var partial: Dictionary={"kind":"quest","quest":sublime.NAME,"step":0,"minutes":15,"effort":3,"finish":false}
	var recorded: Dictionary=commands.apply(c,s,partial,stamp,unix)
	if not recorded.get("ok") or recorded["reward"]["xp"]!=0: return false
	s=recorded["state"]
	if s["questMinutes"][sublime.NAME]["0"]!=15 or s["quests"].get(sublime.NAME,0)!=0: return false
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	if not restored is Dictionary or not save.same_json(restored,s): return false
	s=restored
	var xp_before: Dictionary=s["xp"].duplicate(true)
	var gp_before: float=float(s["coins"])
	var completion: Dictionary={}
	for i in range(13):
		completion={"kind":"quest","quest":sublime.NAME,"step":i,"minutes":1,"effort":3,"finish":true,"xp":999999}
		var result: Dictionary=commands.apply(c,s,completion,stamp,unix)
		if not result.get("ok") or result["reward"]["xp"]!=q["fixedReadingXp"][i]: return false
		s=result["state"]
		if commands.apply(c,s,completion,stamp,unix).get("ok"): return false
		if s.get("trackedQuest")!=sims or not QUEST.known(s,sims) or s["quests"].get(sims,0)!=original["quests"].get(sims,0): return false
	var total: float=0
	for skill in s["xp"]: total+=float(s["xp"][skill])-float(xp_before[skill])
	return total==3400 and float(s["coins"])-gp_before==1800 and RULES.done(c,s,sublime.NAME) and s["questCompletions"].has(sublime.NAME) and int(s["inventory"].get(sublime.BOOK,0))==1
