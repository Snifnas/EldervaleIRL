extends SceneTree
# Actual HTTP/PostgREST fixture: CI uses a disposable database, never Supabase prod.
const COORDINATOR = preload("res://save_coordinator.gd")
const TRANSPORT = preload("res://save_transport.gd")
const OWNER = "11111111-1111-4111-8111-111111111111"
const OTHER = "22222222-2222-4222-8222-222222222222"
const COMMAND_SESSION=preload("res://command_session.gd")
const SAVE=preload("res://save_contract.gd")
const RULES=preload("res://game_rules.gd")
const REDUCER=preload("res://progress_commands.gd")
const ECONOMY=preload("res://economy_commands.gd")

class MemoryJournal extends RefCounted:
	var draft: Dictionary = {}
	func load_for(owner: String) -> Dictionary:
		if draft.is_empty():
			return {"status": "absent"}
		return {"status": "ready", "draft": draft.duplicate(true)} if owner == draft["owner"] else {"status": "owner_mismatch"}
	func save(value: Dictionary) -> bool:
		if not draft.is_empty():
			return false
		draft = value.duplicate(true)
		return true
	func clear(owner: String, id: String) -> bool:
		if draft.get("owner") != owner or draft.get("id") != id:
			return false
		draft = {}
		return true

func _initialize() -> void:
	call_deferred("_test")

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

func _race_patch(api: Node, command: Dictionary, results: Array) -> void:
	results.append(await api.patch(command))

func _test() -> void:
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not c is Dictionary:
		_fail("catalogue missing")
		return
	var session: Dictionary = {"owner": OWNER, "token": OS.get_environment("ELDERVALE_FIXTURE_JWT")}
	if str(session["token"]).is_empty():
		_fail("fixture token missing")
		return
	var api = TRANSPORT.new()
	root.add_child(api)
	if not api.configure(TRANSPORT.LOCAL_FIXTURE_ENDPOINT, "", OWNER, func(): return session):
		_fail("fixture API configuration failed")
		return
	if api.configure(TRANSPORT.LOCAL_FIXTURE_ENDPOINT,"",OTHER,func(): return session):
		_fail("N2 transport owner could be rebound")
		return
	var disk := MemoryJournal.new()
	var a = COORDINATOR.new()
	var b = COORDINATOR.new()
	if not a.configure(OWNER, c["skills"], disk, api.read_row, api.patch) or not b.configure(OWNER, c["skills"], MemoryJournal.new(), api.read_row, api.patch):
		_fail("coordinator configuration failed")
		return
	if await a.refresh() != "confirmed" or await b.refresh() != "confirmed":
		_fail("fixture GET failed")
		return
	var original: Dictionary = a.snapshot()["state"]
	var one: Dictionary = original.duplicate(true)
	one["coins"] += 1
	var two: Dictionary = original.duplicate(true)
	two["coins"] += 2
	if not a.stage(one) or not b.stage(two):
		_fail("stage failed")
		return
	if await a.flush("2026-11-30T12:00:00.123456Z") != "confirmed":
		_fail("actual PATCH confirmation failed")
		return
	if await b.flush("2026-11-30T12:00:00.234567Z") != "conflict":
		_fail("stale second client not blocked")
		return
	# Simulate a lost HTTP acknowledgement after a real committed mutation.
	var lost = func(command: Dictionary):
		await api.patch(command)
		return {"ok": false, "code": 0}
	var r = COORDINATOR.new()
	if not r.configure(OWNER, c["skills"], disk, api.read_row, lost) or await r.refresh() != "confirmed":
		_fail("recovery client failed")
		return
	var third: Dictionary = r.snapshot()["state"]
	third["coins"] += 3
	if not r.stage(third) or await r.flush("2026-11-30T12:00:00.345678Z") != "already_applied" or not disk.draft.is_empty():
		_fail("lost response reconciliation failed")
		return
	var check: Dictionary = await api.read_row()
	if check["data"][0]["state"] != third or third["coins"] != original["coins"] + 4 or third.get("future") != original.get("future"):
		_fail("unexpected persisted state")
		return
	# Actual concurrent CAS requests sharing a base revision: exactly one must win.
	var race_base: Dictionary = check["data"][0]
	var left: Dictionary = third.duplicate(true)
	var right: Dictionary = third.duplicate(true)
	left["coins"] += 5
	right["coins"] += 6
	var races: Array = []
	call_deferred("_race_patch", api, {"owner": OWNER, "revision": race_base["updated_at"], "body": {"state": left, "updated_at": "2026-11-30T12:00:01.123456Z"}}, races)
	call_deferred("_race_patch", api, {"owner": OWNER, "revision": race_base["updated_at"], "body": {"state": right, "updated_at": "2026-11-30T12:00:01.234567Z"}}, races)
	var deadline: int = Time.get_ticks_msec() + 25000
	while races.size() < 2 and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout
	if races.size() != 2 or not races[0].get("ok") or not races[1].get("ok"):
		_fail("concurrent PATCH requests did not complete")
		return
	var changed: int = races[0]["data"].size() + races[1]["data"].size()
	if changed != 1:
		_fail("CAS allowed concurrent overwrites")
		return
	var after_race: Dictionary = await api.read_row()
	var actual: Dictionary = after_race["data"][0]
	if actual["state"] != left and actual["state"] != right:
		_fail("race winner state corrupted")
		return
	var invalid: Dictionary = actual["state"].duplicate(true)
	invalid["rewardEpoch"] = 17
	var forbidden: Dictionary = await api.patch({"owner": OWNER, "revision": actual["updated_at"], "body": {"state": invalid, "updated_at": "2026-11-30T12:00:02.123456Z"}})
	if forbidden.get("ok") == true:
		_fail("database accepted invalid reward migration marker")
		return
	var unchanged: Dictionary = await api.read_row()
	if unchanged["data"][0] != actual:
		_fail("failed constraint changed the character")
		return
	# RLS test: deliberately lie about owner in the client-side session descriptor
	# while retaining OWNER's signed JWT. PostgREST itself must block this access.
	var intruder = TRANSPORT.new()
	root.add_child(intruder)
	intruder.configure(TRANSPORT.LOCAL_FIXTURE_ENDPOINT, "", OTHER, func(): return {"owner": OTHER, "token": session["token"]})
	var denied: Dictionary = await intruder.read_row()
	if denied.get("ok") != true or denied.get("data") != []:
		_fail("cross-account RLS read was not blocked")
		return
	var attack: Dictionary = {"owner": OTHER, "revision": "2026-11-30T00:00:00Z", "body": {"state": third, "updated_at": "2026-11-30T12:01:00Z"}}
	var rejected: Dictionary = await intruder.patch(attack)
	if rejected.get("ok") != true or rejected.get("data") != []:
		_fail("cross-account RLS PATCH was not blocked")
		return
	var prod = TRANSPORT.new()
	root.add_child(prod)
	prod.configure(TRANSPORT.PRODUCTION_ENDPOINT, "", OWNER, func(): return session)
	var same_owner: Dictionary=attack.duplicate(true)
	same_owner["owner"]=OWNER
	var blocked: Dictionary = await prod.patch(same_owner)
	if blocked.get("blocked") != true:
		_fail("production write gate missing")
		return
	# Use an unconfigured adapter to test the low-level gate without any network.
	var unopened = TRANSPORT.new()
	for method in [HTTPClient.METHOD_PATCH, HTTPClient.METHOD_POST, HTTPClient.METHOD_DELETE, HTTPClient.METHOD_PUT]:
		var mutation_denied: Dictionary = await unopened._send(method, "/rest/v1/adventurers", "{}", true)
		if mutation_denied.get("blocked") != true:
			unopened.free()
			_fail("N8 low-level mutation gate missing")
			return
	unopened.free()
	print("N8_MUTATION_GATE_OK: production command and unconfigured low-level writes blocked")
	# Production endpoint must not even configure the domain command session.
	var disabled=COMMAND_SESSION.new()
	if disabled.configure_fixture(OWNER,c,MemoryJournal.new(),prod) or (await disabled.submit({"kind":"daily"},"")).get("status")!="disabled":
		_fail("N2 production command boundary missing")
		return
	var domain_failure: String=await _domain_cases(c,api,session)
	if not domain_failure.is_empty():
		_fail("N2: "+domain_failure)
		return
	print("Actual local PostgREST CAS, concurrent race, migration constraint, conflict, lost response and RLS fixtures passed")
	print("N2_DOMAIN_SAVE_OK: actual quest/daily/habit/equipment, stale command, offline restart, competing mobile-shaped write and explicit cloud conflict recovery")
	quit(0)

func _domain_cases(source_catalog: Dictionary,api: Node,session: Dictionary) -> String:
	# All fixture commands use an artificial account and a private copy of
	# the catalogue. Never give the real owner's habit to another live user.
	var c: Dictionary=source_catalog.duplicate(true)
	var habits: Array=c.get("habits",[])
	if habits.is_empty(): return "original habit definition missing"
	var habit: Dictionary=habits[0].duplicate(true)
	habit["owner"]="fixture_0"
	habit["id"]="n2-fixture-habit"
	c["habits"]=[habit]
	var disk:=MemoryJournal.new()
	var client=COMMAND_SESSION.new()
	if not client.configure_fixture(OWNER,c,disk,api) or await client.refresh()!="confirmed": return "domain client initial read"
	var start: Dictionary=client.snapshot()
	var original_future: Variant=start["state"].get("future")
	var unix: int=int(Time.get_unix_time_from_system())
	var day: String=RULES.lisbon_day(unix)
	var stamp: String=Time.get_datetime_string_from_unix_time(unix)+".000Z"
	var quest: String=""
	var objective: Dictionary={}
	# Select a genuinely eligible source quest, rather than fabricating a
	# quest definition or modifying the database's progression records.
	for site in c.get("questSites",[]):
		var name: String=str(site["q"])
		var discovery: Dictionary=REDUCER.apply(c,start["state"],{"kind":"discover","quest":name},stamp,unix)
		if not discovery.get("ok",false): continue
		var q: Dictionary=RULES.quest(c,name,"fixture_0")
		if q.get("steps",[]).is_empty(): continue
		var command: Dictionary={"kind":"quest","quest":name,"step":0,"minutes":clampi(int(q["steps"][0][2]),1,720),"effort":2,"finish":true}
		if REDUCER.apply(c,discovery["state"],command,stamp,unix).get("ok",false):
			quest=name
			objective=command
			break
	if quest.is_empty(): return "no eligible quest fixture"
	var result: Dictionary=await client.submit({"kind":"discover","quest":quest},start["revision"])
	if not result["confirmed"]: return "quest discovery not confirmed: "+str(result["status"])
	var discovered: Dictionary=client.snapshot()
	if not bool(discovered["state"].get("discoveredQuests",{}).get(quest,false)): return "quest discovery not persisted"
	result=await client.submit(objective,start["revision"])
	if result["reason"]!="stale_snapshot": return "stale UI revision accepted"
	result=await client.submit(objective,discovered["revision"])
	if not result["confirmed"]: return "quest objective not confirmed: "+str(result["status"])
	var after_quest: Dictionary=client.snapshot()
	if int(after_quest["state"]["quests"].get(quest,0))!=1 or not disk.draft.is_empty(): return "quest objective not recorded once"
	result=await client.submit(objective,after_quest["revision"])
	if result["status"]!="rejected": return "duplicate quest objective accepted"
	var board: Array=RULES.daily_board(c,after_quest["state"],day)
	if board.size()!=3: return "daily board unavailable"
	var tasks: Array=[]
	for entry in board:
		tasks.append({"kind":"daily","id":entry["id"],"key":entry["key"],"day":day,"minutes":int(entry["min"]),"effort":2})
	result=await client.submit(tasks[0],after_quest["revision"])
	if not result["confirmed"]: return "daily not confirmed: "+str(result["status"])
	var after_daily: Dictionary=client.snapshot()
	var daily_key: String=day+":"+str(int(tasks[0]["id"]))
	if not bool(after_daily["state"]["daily"].get(daily_key,false)): return "daily not persisted"
	result=await client.submit(tasks[0],after_daily["revision"])
	if result["reason"]!="already_completed": return "duplicate daily accepted"
	var habit_command: Dictionary={"kind":"habit","id":habit["id"],"day":day,"minutes":int(habit["minimum"])}
	result=await client.submit(habit_command,after_daily["revision"])
	if not result["confirmed"]: return "habit not confirmed: "+str(result["status"])+" "+str(result["reason"])
	var after_habit: Dictionary=client.snapshot()
	if not after_habit["state"].get("habitCompletions",{}).get(habit["id"],{}).has(day): return "habit not persisted"
	result=await client.submit(habit_command,after_habit["revision"])
	if result["reason"]!="already_completed": return "duplicate habit accepted"
	# Equip or unequip actual owned gear; economy transactions grant no XP.
	var gear_command: Dictionary={}
	for name in after_habit["state"]["inventory"]:
		var item: Dictionary=c.get("items",{}).get(name,{})
		if RULES.equip_eligibility(c,after_habit["state"],name).get("ok",false) and after_habit["state"]["equip"].get(item.get("slot",""))!=name:
			gear_command={"kind":"equip","item":name}
			break
	if gear_command.is_empty():
		for slot in after_habit["state"]["equip"]:
			var equipped: Variant=after_habit["state"]["equip"][slot]
			if equipped is String and c.get("items",{}).has(equipped):
				gear_command={"kind":"unequip","item":equipped}
				break
	if gear_command.is_empty():
		for name in c.get("items",{}):
			if ECONOMY.buyable(c,after_habit["state"],name,"alderwick"):
				gear_command={"kind":"buy","merchant":"alderwick","item":name}
				break
	if gear_command.is_empty(): return "no eligible equipment transaction"
	var expected_gear: Dictionary=REDUCER.apply(c,after_habit["state"],gear_command,stamp,unix)
	if not expected_gear.get("ok",false): return "equipment fixture invalid"
	result=await client.submit(gear_command,after_habit["revision"])
	if not result["confirmed"]: return "equipment transaction not confirmed"
	var after_gear: Dictionary=client.snapshot()
	if not SAVE.same_json(after_gear["state"]["xp"],after_habit["state"]["xp"]): return "equipment transaction granted XP"
	if not SAVE.same_json(after_gear["state"]["equip"],expected_gear["state"]["equip"]) or not SAVE.same_json(after_gear["state"]["inventory"],expected_gear["state"]["inventory"]) or after_gear["state"]["coins"]!=expected_gear["state"]["coins"]: return "equipment transaction differs"
	# A disconnected client must not publish the staged candidate or its reward.
	var saved_token: String=session["token"]
	session["token"]=""
	result=await client.submit(tasks[1],after_gear["revision"])
	session["token"]=saved_token
	if result["status"]!="offline" or result["confirmed"] or not result["reward"].is_empty() or disk.draft.is_empty(): return "offline stage or reward isolation failed"
	var pending_id: String=disk.draft["id"]
	var frozen: Dictionary=disk.draft["state"].duplicate(true)
	var remote: Dictionary=await api.call("read_row")
	if not SAVE.same_json(remote["data"][0]["state"],after_gear["state"]): return "offline command mutated database"
	# Recreate the controller to simulate a process restart. The exact
	# candidate, including the original random reward roll, survives.
	var restarted=COMMAND_SESSION.new()
	if not restarted.configure_fixture(OWNER,c,disk,api) or await restarted.refresh()!="retry_same_revision": return "restart reconciliation failed"
	if restarted.pending_info().get("id")!=pending_id or not SAVE.same_json(restarted.snapshot()["state"],after_gear["state"]): return "unconfirmed candidate leaked on restart"
	result=await restarted.retry_pending(pending_id)
	if not result["confirmed"] or not result["reward"].is_empty() or not disk.draft.is_empty() or not SAVE.same_json(restarted.snapshot()["state"],frozen): return "exact offline retry or reward dedup failed"
	var before_conflict: Dictionary=restarted.snapshot()
	# Mimic the companion's actual full JSON compare-and-swap. It modifies
	# an unrelated future field; native must not overwrite that revision.
	var mobile: Dictionary=before_conflict["state"].duplicate(true)
	mobile["future"]["mobileFixture"]=true
	var mobile_stamp: String=Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system())+2)+".123456Z"
	var mobile_result: Dictionary=await api.call("patch",{"owner":OWNER,"revision":before_conflict["revision"],"body":{"state":mobile,"updated_at":mobile_stamp}})
	if not mobile_result.get("ok",false) or mobile_result.get("data",[]).size()!=1: return "competing mobile-shaped write failed"
	result=await restarted.submit(tasks[2],before_conflict["revision"])
	if result["status"]!="conflict" or result["confirmed"] or not result["reward"].is_empty() or not restarted.snapshot().is_empty(): return "competing write did not block native"
	var conflict_id: String=restarted.pending_info()["id"]
	if await restarted.use_cloud("wrong-id")!="invalid" or disk.draft.is_empty(): return "unrelated draft discarded"
	if await restarted.use_cloud(conflict_id)!="discarded" or not disk.draft.is_empty(): return "explicit cloud conflict resolution failed"
	var final_snapshot: Dictionary=restarted.snapshot()
	if not SAVE.same_json(final_snapshot["state"],mobile) or not SAVE.same_json(final_snapshot["state"]["future"]["nested"],original_future["nested"]): return "cloud resolution lost competing or unknown data"
	var last_daily_key: String=day+":"+str(int(tasks[2]["id"]))
	if final_snapshot["state"]["daily"].has(last_daily_key): return "discarded daily awarded"
	result=await restarted.submit({"kind":"grant_xp","skill":"Magic","minutes":100},final_snapshot["revision"])
	if result["status"]!="rejected": return "arbitrary XP command accepted"
	var check: Dictionary=await api.call("read_row")
	if not SAVE.same_json(check["data"][0]["state"],final_snapshot["state"]): return "final persisted state differs"
	# Lose the acknowledgement of a real domain mutation, not just a coin
	# increment. A fresh GET must confirm the exact frozen candidate.
	var lost_disk:=MemoryJournal.new()
	var lost_client=COORDINATOR.new()
	var lost_patch=func(command: Dictionary):
		await api.call("patch",command)
		return {"ok":false,"code":0}
	if not lost_client.configure(OWNER,c["skills"],lost_disk,Callable(api,"read_row"),lost_patch) or await lost_client.refresh()!="confirmed": return "lost-domain client initialization"
	var lost_candidate: Dictionary=REDUCER.apply(c,lost_client.snapshot()["state"],tasks[2],stamp,unix,0.2,0.5)
	if not lost_candidate.get("ok",false) or not lost_client.stage(lost_candidate["state"]): return "lost-domain staging"
	var lost_stamp: String=Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system())+4)+".345678Z"
	if await lost_client.flush(lost_stamp)!="already_applied" or not lost_disk.draft.is_empty(): return "lost-domain acknowledgement reconciliation"
	if not SAVE.same_json(lost_client.snapshot()["state"],lost_candidate["state"]): return "lost-domain candidate differs"
	if REDUCER.apply(c,lost_client.snapshot()["state"],tasks[2],stamp,unix).get("ok",false): return "lost-domain daily could be rewarded twice"
	check=await api.call("read_row")
	if not SAVE.same_json(check["data"][0]["state"],lost_candidate["state"]): return "lost-domain persisted state differs"
	return ""
