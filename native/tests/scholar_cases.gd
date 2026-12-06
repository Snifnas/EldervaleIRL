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
	if not _va1(c):
		push_error("VA1 quest regression")
		quit(1)
		return
	print("VA1_ARCHIVE_OK")
	if not _va3(c):
		push_error("VA3 dossier projection regression")
		quit(1)
		return
	print("VA3_DOSSIER_OK")
	if not _va4(c):
		push_error("VA4 submission projection regression")
		quit(1)
		return
	print("VA4_SUBMISSIONS_OK")
	if not _va5(c):
		push_error("VA5 graph summary regression")
		quit(1)
		return
	print("VA5_GRAPH_OK")
	if not _va7(c):
		push_error("VA7 branch progression regression")
		quit(1)
		return
	print("VA7_BRANCHES_OK")
	if not _sl2(c):
		push_error("SL2 reward regression")
		quit(1)
		return
	print("SL2_REWARDS_OK")
	if not _sl3(c):
		push_error("SL3 book regression")
		quit(1)
		return
	print("SL3_BOOK_OK")
	if not _sl4(c):
		push_error("SL4 library regression")
		quit(1)
		return
	print("SL4_LIBRARY_OK")
	if not _sl5(c):
		push_error("SL5 application/chronicle regression")
		quit(1)
		return
	print("SL5_EPILOGUE_OK")
	if not _sl6(c):
		push_error("SL6 cache/save regression")
		quit(1)
		return
	print("SL6_INTEGRATION_OK")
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
	return total==3400 and float(s["coins"])-gp_before==1800 and RULES.done(c,s,sublime.NAME) and s["questCompletions"].has(sublime.NAME) and int(s["inventory"].get(sublime.BOOK,0))==1 and sublime.claimed(s) and int(s["inventory"].get(sublime.PENDANT,0))==1 and int(s["inventory"].get(sublime.MANTLE,0))==1

func _sl2(c: Dictionary) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	var commands=preload("res://progress_commands.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=sublime.OWNER
	var stamp: String="2026-12-03T08:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	var claim: Dictionary={"kind":"sublime_claim"}
	if commands.apply(c,s,claim,stamp,unix).get("ok"): return false
	if sublime.dialogue(s)!=sublime.DIALOGUE[0]: return false
	s["quests"][sublime.NAME]=6
	if sublime.dialogue(s)!=sublime.DIALOGUE[6]: return false
	s["quests"][sublime.NAME]=13
	s["questCompletions"][sublime.NAME]={"item":sublime.BOOK,"t":stamp,"qp":3,"gp":1800,"xp":sublime.BONUS.duplicate(true)}
	s["inventory"][sublime.BOOK]=1
	var other: Dictionary=s.duplicate(true)
	other["name"]="other"
	if commands.apply(c,other,claim,stamp,unix).get("ok"): return false
	if not sublime.dialogue(other).is_empty(): return false
	if sublime.dialogue(s)!=sublime.FINALE: return false
	var result: Dictionary=commands.apply(c,s,claim,stamp,unix)
	if not result.get("ok"): return false
	var next: Dictionary=result["state"]
	if not sublime.claimed(next) or sublime.claimed(s): return false
	if not save.same_json(s["xp"],next["xp"]) or s["qp"]!=next["qp"] or s["coins"]!=next["coins"]: return false
	for item in sublime.REWARDS:
		if int(next["inventory"].get(item,0))!=1 or int(next["boundRewards"].get(item,0))!=1 or not next["collection"].has(item): return false
		if not ResourceLoader.exists(sublime.icon_path(item)): return false
	if not RULES.equip_eligibility(c,next,sublime.PENDANT).get("ok") or not RULES.equip_eligibility(c,next,sublime.MANTLE).get("ok"): return false
	if commands.apply(c,next,claim,stamp,unix).get("ok"): return false
	var restored: Variant=JSON.parse_string(save.browser_json(next))
	return restored is Dictionary and sublime.claimed(restored) and not commands.apply(c,restored,claim,stamp,unix).get("ok")

func _sl3(c: Dictionary) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	var art=preload("res://sublime_book.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=sublime.OWNER
	s["home"]={"claimed":true}
	var locked: Node3D=art.build(s,false)
	var hidden: bool=locked.get_child_count()==0
	locked.free()
	if not hidden or not HOME.sublime_exhibit(c,s).is_empty(): return false
	s["quests"][sublime.NAME]=13
	s["questCompletions"][sublime.NAME]={"item":sublime.BOOK,"t":"2026-12-03T08:00:00.000Z"}
	if HOME.sublime_exhibit(c,s).is_empty(): return false
	var model: Node3D=art.build(s,false)
	var second: Node3D=art.build(s,false)
	var book: Node3D=model.get_node_or_null("Paperback")
	var other: Node3D=second.get_node_or_null("Paperback")
	var ok: bool=book!=null and other!=null
	if ok:
		var front: MeshInstance3D=book.get_node("FrontCover")
		var back: MeshInstance3D=book.get_node("BackCover")
		var spine: MeshInstance3D=book.get_node("SpineCover")
		var bounds: AABB=front.get_aabb().merge(back.get_aabb()).merge(spine.get_aabb())
		ok=bounds.size.is_equal_approx(art.dimensions()) and front.mesh==other.get_node("FrontCover").mesh and front.material_override==other.get_node("FrontCover").material_override
		ok=ok and book.has_node("ForeEdge") and book.has_node("HeadEdge") and book.has_node("TailEdge")
	model.free()
	second.free()
	s["name"]="other"
	var foreign: Node3D=art.build(s,false)
	ok=ok and foreign.get_child_count()==0 and HOME.sublime_exhibit(c,s).is_empty()
	foreign.free()
	return ok

func _sl4(c: Dictionary) -> bool:
	var registry=preload("res://scholarly_library.gd")
	var sublime=preload("res://sublime_catalog.gd")
	var art=preload("res://celestial_sphere.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=sublime.OWNER
	s["home"]={"claimed":true}
	if not HOME.library(c,s).is_empty() or HOME.sphere_exhibit(c,s): return false
	s["quests"][SCHOLAR.NAME]=4
	s["questCompletions"][SCHOLAR.NAME]={"t":"2026-12-02T07:00:00.000Z","xp":{"Magic":2700,"Runecraft":600,"Thieving":360,"Defence":200}}
	s["quests"][sublime.NAME]=13
	s["questCompletions"][sublime.NAME]={"item":sublime.BOOK,"t":"2026-12-03T08:00:00.000Z","qp":3,"gp":1800}
	var original: Dictionary=s.duplicate(true)
	var rows: Array=HOME.library(c,s)
	if rows.size()!=2 or HOME.sphere_exhibit(c,s): return false
	var fit: Dictionary=registry.layout(rows,1.42)
	if fit["placed"].size()!=2 or not fit["overflow"].is_empty(): return false
	if registry.layout(rows,0.20)["overflow"].size()!=2: return false
	var left: Dictionary=fit["placed"][0]
	var right: Dictionary=fit["placed"][1]
	if float(right["offset"])-float(left["offset"])<(float(left["width"])+float(right["width"]))*0.5: return false
	var xp: int=0
	for amount in rows[1]["xp"].values(): xp+=int(amount)
	if xp!=3400 or not save.same_json(s,original): return false
	s["milestones"]={sublime.RECEIPT:{"name":sublime.ACHIEVEMENT}}
	s["inventory"][sublime.SPHERE]=1
	if not HOME.sphere_exhibit(c,s): return false
	var model: Node3D=art.build(s)
	var second: Node3D=art.build(s)
	var ok: bool=model.has_node("Armillary/Ring3/EngravedGraduations") and model.has_node("TurnedWalnutPlinth")
	if ok: ok=model.get_node("Armillary/Ring0/BevelledBand").mesh==second.get_node("Armillary/Ring0/BevelledBand").mesh
	model.free()
	second.free()
	s["home"]["claimed"]=false
	if not HOME.library(c,s).is_empty() or HOME.sphere_exhibit(c,s): return false
	s["home"]["claimed"]=true
	s["name"]="other"
	var foreign: Node3D=art.build(s)
	ok=ok and foreign.get_child_count()==0 and HOME.library(c,s).is_empty() and not HOME.sphere_exhibit(c,s)
	foreign.free()
	return ok

func _sl5(c: Dictionary) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	var commands=preload("res://progress_commands.gd")
	var chronicle=preload("res://life_chronicle.gd")
	var ceremony=preload("res://sublime_ceremony.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=sublime.OWNER
	var stamp: String="2026-12-03T08:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	for name in sublime.practice_names():
		if not QUEST.locked(c,s,name) or commands.apply(c,s,{"kind":"discover","quest":name},stamp,unix).get("ok"): return false
	s["quests"][sublime.NAME]=13
	# Progress alone cannot unlock an application.
	if not QUEST.locked(c,s,sublime.practice_names()[0]): return false
	s["questCompletions"][sublime.NAME]={"item":sublime.BOOK,"t":stamp}
	var before: Dictionary=s.duplicate(true)
	s["milestones"]={sublime.RECEIPT:{"name":sublime.ACHIEVEMENT}}
	var previous: Dictionary={"state":before,"username":sublime.OWNER,"revision":"a","practice":false}
	previous["state"]["quests"][sublime.NAME]=12
	var current: Dictionary={"state":s,"username":sublime.OWNER,"revision":"b","practice":false}
	if ceremony.event(previous,current,"confirmed","quest").is_empty(): return false
	if not ceremony.event(previous,current,"failed","quest").is_empty() or not ceremony.event(previous,current,"confirmed","refresh").is_empty() or not ceremony.event(current,current,"confirmed","quest").is_empty(): return false
	var xp_before: Dictionary=s["xp"].duplicate(true)
	var coins: float=float(s["coins"])
	var qp: float=float(s["qp"])
	var seals: int=int(s["inventory"].get("Masterwork Seal",0))
	for row in sublime.PRACTICES:
		var name: String=row[0]
		var start: Dictionary=commands.apply(c,s,{"kind":"discover","quest":name},stamp,unix)
		if not start.get("ok"): return false
		s=start["state"]
		var partial: Dictionary={"kind":"quest","quest":name,"step":0,"minutes":2,"effort":3,"finish":false}
		var part: Dictionary=commands.apply(c,s,partial,stamp,unix)
		if not part.get("ok") or part["reward"]["xp"]!=0: return false
		s=part["state"]
		var finish: Dictionary={"kind":"quest","quest":name,"step":0,"minutes":20,"effort":3,"finish":true,"xp":999999}
		var done: Dictionary=commands.apply(c,s,finish,stamp,unix)
		if not done.get("ok") or done["reward"]["xp"]!=row[3]: return false
		s=done["state"]
		if commands.apply(c,s,finish,stamp,unix).get("ok"): return false
	var total: float=0
	for skill in s["xp"]: total+=float(s["xp"][skill])-float(xp_before[skill])
	if total!=440 or s["coins"]!=coins or s["qp"]!=qp or int(s["inventory"].get("Masterwork Seal",0))!=seals or not sublime.all_practices_done(s): return false
	if not s["milestones"].has(sublime.EPILOGUE_RECEIPT): return false
	var projected: Array=chronicle.project(c,s)
	var ids: Array=[]
	for entry in projected:
		if str(entry["detail"]).begins_with("Application completed"): ids.append(entry["id"])
	if ids.size()!=5: return false
	s["log"]=[]
	var restored: Array=chronicle.project(c,s)
	for id in ids:
		if restored.filter(func(entry: Dictionary): return entry["id"]==id).size()!=1: return false
	return true

func _sl6(c: Dictionary) -> bool:
	var sublime=preload("res://sublime_catalog.gd")
	var render=preload("res://scholarly_render.gd")
	var history=preload("res://sublime_history.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=sublime.OWNER
	s["quests"][SCHOLAR.NAME]=4
	s["questCompletions"][SCHOLAR.NAME]={"xp":{"Magic":2700}}
	var first: Node3D=BOOK.build(s)
	var second: Node3D=BOOK.build(s)
	var left: Array=first.find_children("*","MeshInstance3D",true,false)
	var right: Array=second.find_children("*","MeshInstance3D",true,false)
	var ok: bool=left.size()>0 and left.size()==right.size()
	if ok:
		for i in range(left.size()):
			if left[i].mesh!=right[i].mesh or left[i].material_override!=right[i].material_override: ok=false
	first.free()
	second.free()
	if not ok or render.shrink_for(Vector2(640,320))!=1 or render.shrink_for(Vector2(3840,2160))!=4: return false
	var registry=preload("res://scholarly_library.gd")
	var rows: Array=registry.volumes(s)
	var key: String=registry.layout_signature(rows,false)
	rows[0]["date"]="irrelevant to physical layout"
	if key!=registry.layout_signature(rows,false) or key==registry.layout_signature(rows,true): return false
	var image:=Image.create(2048,1024,false,Image.FORMAT_RGB8)
	var texture: Texture2D=render.texture(image)
	if texture==null or texture.get_width()!=1536 or texture.get_height()!=768: return false
	s["quests"][sublime.NAME]=2
	var record: Dictionary={"quest":sublime.NAME,"step":0,"partial":false,"k":"Magic","xp":70,"name":"Preface","m":35,"t":"2026-12-03T08:00:00.000Z"}
	s["log"]=[record,{"quest":sublime.NAME,"step":1,"partial":true,"k":"Magic","xp":0,"name":"Partial","m":5,"t":record["t"]}]
	s["futureUnknown"]={"keep":[1,"test"]}
	var before: Dictionary=s.duplicate(true)
	history.recover(s,before)
	if not s.get(history.MARKER,false) or s[history.KEY][sublime.NAME].size()!=1: return false
	var recovered: Dictionary=s[history.KEY][sublime.NAME]["0"]
	if recovered["id"]!="activity:"+save.browser_json(record).sha256_text() or recovered["t"]!=record["t"]: return false
	if not save.same_json(s["xp"],before["xp"]) or not save.same_json(s["futureUnknown"],before["futureUnknown"]): return false
	var snapshot: Dictionary=s.duplicate(true)
	history.recover(s,before)
	if not save.same_json(s,snapshot): return false
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	return restored is Dictionary and save.same_json(restored,s)

func _va1(c: Dictionary) -> bool:
	var archive=preload("res://veiled_archive_catalog.gd")
	var commands=preload("res://progress_commands.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=archive.OWNER
	var count: int=c["questSites"].size()
	archive.augment(c)
	if c["questSites"].size()!=count or archive.ROWS.size()!=7: return false
	var offers: Array=QUEST.hub_offers(c,s,archive.ID)
	if offers.size()!=1 or offers[0]["name"]!=archive.ROWS[0][0]: return false
	var stamp: String="2026-12-06T15:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	var original: Dictionary=s.duplicate(true)
	var xp_before: float=float(s["xp"]["Magic"])
	var qp_before: float=float(s["qp"])
	var seals_before: int=int(s["inventory"].get("Masterwork Seal",0))
	if not QUEST.locked(c,s,archive.ROWS[1][0]): return false
	if commands.apply(c,s,{"kind":"discover","quest":archive.ROWS[1][0]},stamp,unix).get("ok"): return false
	var other: Dictionary=s.duplicate(true)
	other["name"]="another_player"
	if not QUEST.hub_offers(c,other,archive.ID).is_empty(): return false
	for i in range(archive.ROWS.size()):
		var row: Array=archive.ROWS[i]
		var name: String=row[0]
		var q: Dictionary=RULES.quest(c,name,archive.OWNER)
		if q.is_empty() or not RULES.quest(c,name,"another_player").is_empty(): return false
		if q["fixedReadingXp"]!=[row[2]] or q["reward"]!=row[5] or QUEST.locked(c,s,name): return false
		var discover: Dictionary=commands.apply(c,s,{"kind":"discover","quest":name},stamp,unix)
		if not discover.get("ok"): return false
		s=discover["state"]
		var partial: Dictionary=commands.apply(c,s,{"kind":"quest","quest":name,"step":0,"minutes":1,"effort":3,"finish":false},stamp,unix)
		if not partial.get("ok") or partial["reward"]["xp"]!=0: return false
		s=partial["state"]
		var finish: Dictionary={"kind":"quest","quest":name,"step":0,"minutes":1,"effort":3,"finish":true}
		var done: Dictionary=commands.apply(c,s,finish,stamp,unix)
		if not done.get("ok") or done["reward"]["xp"]!=row[2]: return false
		s=done["state"]
		if not RULES.done(c,s,name) or int(s["inventory"].get(row[5],0))!=1 or not s["questCompletions"].has(name): return false
		if commands.apply(c,s,finish,stamp,unix).get("ok"): return false
		if int(s["boundRewards"].get(row[5],0))!=1 or archive.earned_count(s)!=i+1: return false
		if not ResourceLoader.exists(archive.icon_path(row[5])): return false
		if row[6] in ["cape","ring"] and not RULES.equip_eligibility(c,s,row[5]).get("ok"): return false
	if int(s["inventory"].get("Masterwork Seal",0))-seals_before!=1 or archive.earned_titles(s).size()!=3: return false
	for title in archive.TITLE_ROWS:
		if not s["milestones"].has(title[1]) or s["milestones"][title[1]]["detail"]!="Title unlocked: "+title[3]: return false
	var replay: Dictionary=s.duplicate(true)
	preload("res://progress_rewards.gd").archive_rewards(c,replay,stamp)
	if not save.same_json(s,replay): return false
	print("VA6_REWARDS_OK")
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	return restored is Dictionary and save.same_json(s,restored) and float(s["xp"]["Magic"])-xp_before==660 and float(s["qp"])-qp_before==2 and not RULES.done(c,original,archive.ROWS[0][0])

func _va3(c: Dictionary) -> bool:
	var archive=preload("res://veiled_archive_catalog.gd")
	var reader=preload("res://veiled_archive_dossier.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=archive.OWNER
	var quest: String=archive.ROWS[0][0]
	s["veiledArchiveV1"]={"position":1872,"futureField":{"keep":true},"dossiers":{"jung-001":{"revision":3,"notes":{quest:"Private observation"},"claims":[{"quest":quest,"claim":"A disputed claim","classification":"Disputed","reference":"Source A, page 4","reasoning":"Source B contradicts it."}],"conclusion":"More evidence is needed."}}}
	var before: Dictionary=s.duplicate(true)
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	if not restored is Dictionary or not save.same_json(s,restored): return false
	var projected: Dictionary=reader.view(restored)
	if projected.is_empty() or projected["notes"].size()!=1 or projected["claims"].size()!=1: return false
	if projected["notes"][0]["body"]!="Private observation" or projected["claims"][0]["classification"]!="Disputed" or projected["conclusion"]!="More evidence is needed.": return false
	restored["name"]="another_player"
	if not reader.view(restored).is_empty(): return false
	return save.same_json(s,before)

func _va4(c: Dictionary) -> bool:
	var archive=preload("res://veiled_archive_catalog.gd")
	var reader=preload("res://veiled_archive_dossier.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=archive.OWNER
	s["veiledArchiveV1"]={"position":1872,"submissions":{"revision":3,"entries":[{"id":"s1","title":"Private documentary","type":"Documentary","status":"active","receipts":[{"step":0,"xp":60,"body":"An original observation"}]},{"id":"s2","title":"Pending article","type":"Article","status":"queued","receipts":[]}]}}
	var before: Dictionary=s.duplicate(true)
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	if not restored is Dictionary or not save.same_json(s,restored): return false
	var projected: Array=reader.submissions(restored)
	if projected.size()!=2 or projected[0]["completed"]!=1 or projected[1]["status"]!="queued": return false
	if projected[0].has("receipts") or projected[0].has("body"): return false
	restored["name"]="another_player"
	if not reader.submissions(restored).is_empty(): return false
	return save.same_json(s,before)

func _va5(c: Dictionary) -> bool:
	var archive=preload("res://veiled_archive_catalog.gd")
	var reader=preload("res://veiled_archive_dossier.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=archive.OWNER
	s["veiledArchiveV1"]={"graph":{"revision":2,"concepts":[{"id":"u1","title":"Symbolic reading","note":"Private question"}],"links":[{"id":"l2","from":"concept:u1","to":"concept:alchemy","relation":"Related to"}]}}
	var before: Dictionary=s.duplicate(true)
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	if not restored is Dictionary or not save.same_json(s,restored): return false
	var projected: Dictionary=reader.graph_summary(restored)
	if projected.is_empty() or projected["concepts"]!=["Symbolic reading"] or projected["saved_links"]!=1: return false
	restored["name"]="another_player"
	if not reader.graph_summary(restored).is_empty(): return false
	return save.same_json(s,before)

func _va7(c: Dictionary) -> bool:
	var archive=preload("res://veiled_archive_catalog.gd")
	var commands=preload("res://progress_commands.gd")
	var save=preload("res://save_contract.gd")
	var s: Dictionary=c["base"].duplicate(true)
	s["name"]=archive.OWNER
	var stamp: String="2026-12-06T15:00:00.000Z"
	var unix: int=int(Time.get_unix_time_from_datetime_string(stamp))
	var xp_before: float=float(s["xp"]["Magic"])
	var coins_before: float=float(s["coins"])
	var qp_before: float=float(s["qp"])
	var seals_before: int=int(s["inventory"].get("Masterwork Seal",0))
	if archive.BRANCH_ROWS.size()!=13: return false
	for row in archive.BRANCH_ROWS:
		if not QUEST.locked(c,s,row[2]): return false
		if not RULES.quest(c,row[2],"another_player").is_empty(): return false
	var first: String=archive.ROWS[0][0]
	var discover: Dictionary=commands.apply(c,s,{"kind":"discover","quest":first},stamp,unix)
	if not discover.get("ok"): return false
	var done: Dictionary=commands.apply(c,discover["state"],{"kind":"quest","quest":first,"step":0,"minutes":30,"effort":3,"finish":true},stamp,unix)
	if not done.get("ok"): return false
	s=done["state"]
	var available: int=0
	for row in archive.BRANCH_ROWS:
		if not QUEST.locked(c,s,row[2]): available+=1
	if available!=6: return false
	var final_name: String=archive.BRANCH_ROWS[-1][2]
	if not QUEST.locked(c,s,final_name): return false
	for i in range(archive.BRANCH_ROWS.size()-1):
		var row: Array=archive.BRANCH_ROWS[i]
		var name: String=row[2]
		var q: Dictionary=RULES.quest(c,name,archive.OWNER)
		if q.is_empty() or q["fixedReadingXp"]!=[row[4]] or q["reward"]!=row[6] or QUEST.locked(c,s,name): return false
		discover=commands.apply(c,s,{"kind":"discover","quest":name},stamp,unix)
		if not discover.get("ok"): return false
		var partial: Dictionary=commands.apply(c,discover["state"],{"kind":"quest","quest":name,"step":0,"minutes":10,"effort":3,"finish":false},stamp,unix)
		if not partial.get("ok") or partial["reward"]["xp"]!=0: return false
		var command: Dictionary={"kind":"quest","quest":name,"step":0,"minutes":30,"effort":3,"finish":true}
		done=commands.apply(c,partial["state"],command,stamp,unix)
		if not done.get("ok") or done["reward"]["xp"]!=row[4]: return false
		s=done["state"]
		if s["boundRewards"].get(row[6],0)!=1 or s["inventory"].get(row[6],0)!=1 or commands.apply(c,s,command,stamp,unix).get("ok"): return false
	if not QUEST.locked(c,s,final_name): return false
	for i in range(1,archive.ROWS.size()):
		var name: String=archive.ROWS[i][0]
		discover=commands.apply(c,s,{"kind":"discover","quest":name},stamp,unix)
		if not discover.get("ok"): return false
		done=commands.apply(c,discover["state"],{"kind":"quest","quest":name,"step":0,"minutes":30,"effort":3,"finish":true},stamp,unix)
		if not done.get("ok"): return false
		s=done["state"]
	if QUEST.locked(c,s,final_name): return false
	discover=commands.apply(c,s,{"kind":"discover","quest":final_name},stamp,unix)
	if not discover.get("ok"): return false
	done=commands.apply(c,discover["state"],{"kind":"quest","quest":final_name,"step":0,"minutes":30,"effort":3,"finish":true},stamp,unix)
	if not done.get("ok") or done["reward"]["xp"]!=90: return false
	s=done["state"]
	if s["inventory"].get("Codex of Open Questions",0)!=1 or s["boundRewards"].get("Codex of Open Questions",0)!=1: return false
	var restored: Variant=JSON.parse_string(save.browser_json(s))
	return restored is Dictionary and save.same_json(s,restored) and float(s["xp"]["Magic"])-xp_before==1590 and float(s["coins"])-coins_before==640 and float(s["qp"])-qp_before==2 and int(s["inventory"].get("Masterwork Seal",0))-seals_before==1
