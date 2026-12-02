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
	print("Scholar catalog, owner gates, prerequisites and book mesh passed")
	quit()
