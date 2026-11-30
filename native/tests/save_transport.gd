extends SceneTree
# Actual HTTP/PostgREST fixture: CI uses a disposable database, never Supabase prod.
const COORDINATOR = preload("res://save_coordinator.gd")
const TRANSPORT = preload("res://save_transport.gd")
const OWNER = "11111111-1111-4111-8111-111111111111"
const OTHER = "22222222-2222-4222-8222-222222222222"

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
	var blocked: Dictionary = await prod.patch({"owner": OWNER})
	if blocked.get("blocked") != true:
		_fail("production write gate missing")
		return
	print("Actual local PostgREST CAS, concurrent race, migration constraint, conflict, lost response and RLS fixtures passed")
	quit(0)
