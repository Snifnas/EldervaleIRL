extends SceneTree
const RULES=preload("res://game_rules.gd")
const SAVE=preload("res://save_contract.gd")
func _initialize() -> void:
	var life_failure: String=preload("res://tests/life_routine_cases.gd").run()
	if not life_failure.is_empty():
		push_error(life_failure)
		quit(1)
		return
	var pc8_failure: String=preload("res://tests/creature_choreography_cases.gd").run()
	if not pc8_failure.is_empty():
		push_error(pc8_failure)
		quit(1)
		return
	var pc10_failure: String=preload("res://tests/pc_performance_cases.gd").run()
	if not pc10_failure.is_empty():
		push_error(pc10_failure)
		quit(1)
		return
	var boss_failure: String=preload("res://tests/boss_choreography_cases.gd").run()
	if not boss_failure.is_empty():
		push_error(boss_failure)
		quit(1)
		return
	var perspective_failure: String=preload("res://tests/perspective_cases.gd").run()
	if not perspective_failure.is_empty():
		push_error(perspective_failure)
		quit(1)
		return
	call_deferred("_test")
func _fail(message: String) -> void:
	push_error(message)
	quit(1)
func _test() -> void:
	var c: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var f: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/rule_fixtures.json"))
	if not c is Dictionary or not f is Dictionary or c.get("sourceRevision")!=f.get("sourceRevision"):
		_fail("Missing or stale authoritative gameplay data")
		return
	if c["skills"].size()!=24 or c["dailyCatalogue"].size()!=720 or c["lore"]["clues"].size()!=227 or c["regions"].size()!=13:
		_fail("Gameplay catalogue coverage incomplete")
		return
	for site in c["questSites"]:
		if not c["quests"].has(site["q"]):
			_fail("Quest site without definition: "+str(site["q"]))
			return
	var count: int=0
	for case in f["daily"]:
		var state: Dictionary=case["state"]
		var before: Dictionary=state.duplicate(true)
		var actual: Array=RULES.daily_board(c,state,case["date"]).map(func(q: Dictionary):return q["key"])
		if actual!=case["expected"] or state!=before:
			_fail("Daily divergence "+str(case["date"])+" "+str(actual)+" vs "+str(case["expected"]))
			return
		count+=1
	for case in f["time"]:
		if RULES.lisbon_day(int(case["unix"]))!=case["day"]:
			_fail("Lisbon day divergence "+str(case))
			return
		count+=1
	for case in f["gear"]:
		var actual: Dictionary=RULES.equip_eligibility(c,case["state"],case["name"])
		var e: Dictionary=case["expected"]
		if actual["ok"]!=e["ok"] or actual["earned"]!=e["earned"] or absf(actual["scale"]-float(e["scale"]))>0.00001:
			_fail("Gear divergence "+str(case["name"])+" "+str(actual)+" vs "+str(e))
			return
		count+=1
	for case in f["regions"]:
		for gate in case["expected"]:
			if RULES.region(c,case["state"],gate)!=case["expected"][gate]:
				_fail("Region divergence "+str(gate))
				return
			count+=1
	for case in f["reward"]:
		var actual: Dictionary=RULES.reward_estimate(case["minutes"],int(case["effort"]),case["extra"],case["cap"],case["bonus"])
		for key in case["expected"]:
			if absf(float(actual[key])-float(case["expected"][key]))>0.00001:
				_fail("Reward calculation divergence "+str(case))
				return
		count+=1
	for i in range(1,100):
		if RULES.threshold(i)!=int(c["thresholds"][i]):
			_fail("Level threshold divergence "+str(i))
			return
		count+=1
	var original: Dictionary=c["base"].duplicate(true)
	original["unknown_future_field"]={"nested":[1,2,{"keep":true}]}
	var candidate: Dictionary=original.duplicate(true)
	candidate["coins"]+=1
	var draft: Dictionary=SAVE.prepare("fixture-owner","rev1",original,candidate,c["skills"])
	if draft.is_empty() or SAVE.classify(draft,{"owner":"fixture-owner","revision":"rev1","state":original})!="retry_same_revision" or SAVE.classify(draft,{"owner":"fixture-owner","revision":"rev2","state":candidate})!="already_applied" or SAVE.classify(draft,{"owner":"fixture-owner","revision":"rev2","state":original})!="conflict" or SAVE.classify(draft,{"owner":"other-owner","revision":"rev1","state":original})!="invalid":
		_fail("Save contract CAS/retry/owner classification failed")
		return
	var bad: Dictionary=candidate.duplicate(true)
	bad.erase("unknown_future_field")
	if not SAVE.prepare("fixture-owner","rev1",original,bad,c["skills"]).is_empty():
		_fail("Unknown field loss not rejected")
		return
	bad=candidate.duplicate(true)
	bad["xp"]["Magic"]=-1
	if not SAVE.prepare("fixture-owner","rev1",original,bad,c["skills"]).is_empty():
		_fail("Negative XP accepted")
		return
	bad=candidate.duplicate(true)
	bad["name"]="Different owner"
	if not SAVE.prepare("fixture-owner","rev1",original,bad,c["skills"]).is_empty():
		_fail("Identity change accepted")
		return
	bad=candidate.duplicate(true)
	bad["rewardEpoch"]=17
	if not SAVE.prepare("fixture-owner","rev1",original,bad,c["skills"]).is_empty():
		_fail("Historical migration marker changed")
		return
	bad=original.duplicate(true)
	bad["rewardRepairEpoch"]=0
	if not SAVE.prepare("fixture-owner","rev1",bad,candidate,c["skills"]).is_empty():
		_fail("Legacy save with incomplete reward repair accepted")
		return
	count+=9
	var store_failure: String = preload("res://tests/state_store_cases.gd").run(c)
	if not store_failure.is_empty():
		_fail("P1 state store: "+store_failure)
		return
	if not SAVE.same_json({"a": [1, {"b": 2.5}]}, {"a": [1.0, {"b": 2.5}]}) or SAVE.same_json({"a": true}, {"a": 1}) or SAVE.valid_json({"bad": Vector3.ZERO}):
		_fail("JSON semantic or type guard failed")
		return
	var numeric_wire: String = SAVE.browser_json({"discoveryEpoch": 16.0, "rewardEpoch": 18.0, "nested": [1.0, 0.125, -2.0, true]})
	if not numeric_wire.contains('"discoveryEpoch":16,') or not numeric_wire.contains('"rewardEpoch":18') or numeric_wire.contains("16.0") or not SAVE.same_json(JSON.parse_string(numeric_wire), {"discoveryEpoch": 16, "rewardEpoch": 18, "nested": [1, 0.125, -2, true]}):
		_fail("Browser JSON integer serialization diverged")
		return
	print("P1 state lifecycle fixtures passed")
	var quest_failure: String=preload("res://tests/quest_rule_cases.gd").run(c,f)
	if not quest_failure.is_empty():
		_fail("P2 browser quest parity: "+quest_failure)
		return
	print("P2 browser quest eligibility, discovery, tracking and reward gear fixtures passed")
	var lv5_failure: String=preload("res://tests/level_up_profile_cases.gd").run(c)
	if not lv5_failure.is_empty():
		_fail("LV5 presentation: "+lv5_failure)
		return
	var level_up_failure: String=preload("res://tests/level_up_cases.gd").run(c)
	if not level_up_failure.is_empty():
		_fail("LV1 level-up events: "+level_up_failure)
		return
	var progress_failure: String=preload("res://tests/progress_cases.gd").run(c,f)
	if not progress_failure.is_empty():
		_fail("P2 browser action reducer: "+progress_failure)
		return
	print("P2 browser action-submit state parity passed")
	var economy_failure: String=preload("res://tests/economy_cases.gd").run(c,f)
	if not economy_failure.is_empty():
		_fail("P3 browser economy parity: "+economy_failure)
		return
	print("P3 browser equipment/economy/recipe and relic fixtures passed: ",f["economy"].size())
	var all_gear: Dictionary=c["base"].duplicate(true)
	for skill in all_gear["xp"]: all_gear["xp"][skill]=200000000
	all_gear["worldUnlocks"]={}
	for region in c["regions"]: all_gear["worldUnlocks"][region["id"]]=true
	var checked_gear: int=0
	for name in c["items"]:
		var item: Dictionary=c["items"][name]
		if item.get("slot","") not in RULES.WEARABLE or item.get("cosmeticOnly",false): continue
		all_gear["inventory"][name]=1
		if not RULES.equip_eligibility(c,all_gear,name).get("ok",false):
			_fail("Owned, fully qualified gear rejected: "+str(name))
			return
		var trial: Dictionary=all_gear.duplicate(true)
		var failure: String=preload("res://economy_commands.gd").mutate(c,trial,{"kind":"equip","item":name},"2026-12-01T00:00:00.000Z")
		if not failure.is_empty() or trial["equip"].get(item["slot"])!=name:
			_fail("Eligible equipment did not equip: "+str(name)+" "+failure)
			return
		checked_gear+=1
	print("Eligible equipment sweep: ",checked_gear)
	var lore_failure: String=preload("res://tests/home_lore_cases.gd").run(c,f)
	if not lore_failure.is_empty():
		_fail("P3/P4 browser home and lore parity: "+lore_failure)
		return
	print("P3/P4 cottage and chronicle oracle fixtures passed")
	var combat_failure: String=preload("res://tests/combat_rule_cases.gd").run(c,f)
	if not combat_failure.is_empty():
		_fail("P5 browser combat parity: "+combat_failure)
		return
	print("P5 combat oracle: ",f["combat"].size()," enemy/difficulty/rarity profiles")
	var ledger_failure: String=preload("res://tests/combat_ledger_cases.gd").run(c,f)
	if not ledger_failure.is_empty():
		_fail("P5 combat ledger parity: "+ledger_failure)
		return
	print("P5 combat ledger: ",f["combatLedger"].size()," original species victory snapshots")
	var session_failure: String=preload("res://tests/combat_session_cases.gd").run(c)
	if not session_failure.is_empty():
		_fail("P5 tactical encounter: "+session_failure)
		return
	print("P5 tactical session isolation, first victory, rematch and boss gate passed")
	var timing_failure: String=preload("res://tests/combat_timing_cases.gd").run(c)
	if not timing_failure.is_empty():
		_fail("P5 live timing: "+timing_failure)
		return
	print("P5 fixed-step live timing, cancellation and single victory passed")
	var legendary_failure: String=preload("res://tests/combat_legend_cases.gd").run(c)
	if not legendary_failure.is_empty():
		_fail("P5 legendary encounters: "+legendary_failure)
		return
	print("P5 five original legend sites, sequential observations and one-time bounties passed")
	print("Browser oracle parity: ",count," checks, ",c["quests"].size()," quests, ",c["items"].size()," items, 720 daily commissions")
	quit(0)
