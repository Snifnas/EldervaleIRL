extends SceneTree
const M=preload("res://skin_migration.gd")
const R=preload("res://skin_rules.gd")
const S=preload("res://save_contract.gd")

func _initialize() -> void:
	var c: Dictionary=R.load_catalog()
	var old: Dictionary={"name":"fixture","version":1,"season":15,"xp":{},"inventory":{"Iron sword":1},"equip":{"weapon":"Iron sword"},"quests":{},"daily":{},"coins":100,"log":[],"messages":[],"collection":["Iron sword"],"discoveryEpoch":16,"rewardEpoch":18,"rewardRepairEpoch":18,"future":{"x":1}}
	var context: Dictionary={"inCombat":false,"dead":false,"pendingSave":false}
	var command: Dictionary={"kind":"skin_migrate"}
	var migrated: Dictionary=M.candidate(c,{},old,command,context)
	var draft: Dictionary=M.prepare_fixture(c,{},"fixture-owner","skin-fixture:1",old,migrated,command,context)
	var tampered: Dictionary=migrated.duplicate(true)
	tampered["coins"]=10000
	var future: Dictionary=migrated.duplicate(true)
	future["skinsV1"]["owned"].append("retired")
	future["skinsV1"]["active"]="retired"
	var checks: Array=[
		migrated.get("skinsV1",{}).get("active")=="base-male",
		M.migrate(c,migrated)==migrated,
		migrated.get("inventory")==old["inventory"],
		migrated.get("equip")==old["equip"],
		migrated.get("future")==old["future"],
		not draft.is_empty(),
		S.classify(draft,{"owner":"fixture-owner","revision":"skin-fixture:1","state":old})=="retry_same_revision",
		S.classify(draft,{"owner":"fixture-owner","revision":"skin-fixture:2","state":old})=="conflict",
		S.classify(draft,{"owner":"other","revision":"skin-fixture:1","state":old})=="invalid",
		S.classify(draft,{"owner":"fixture-owner","revision":"skin-fixture:2","state":migrated})=="already_applied",
		M.prepare_fixture(c,{},"fixture-owner","cloud:1",old,migrated,command,context).is_empty(),
		M.prepare_fixture(c,{},"fixture-owner","skin-fixture:1",old,tampered,command,context).is_empty(),
		S.prepare("fixture-owner","rev",migrated,old,[]).is_empty(),
		S.prepare("fixture-owner","rev",old,migrated,[]).is_empty(),
		M.migrate(c,future)==future,
		M.candidate(c,{},migrated,{"kind":"skin_select","id":"unknown"},context).is_empty(),
		M.candidate(c,{},old,command,{"inCombat":true,"dead":false,"pendingSave":false}).is_empty()
	]
	for check in checks:
		if check!=true:
			push_error("SK5 migration fixture failed: "+str(checks))
			quit(1)
			return
	print("SK5_MIGRATION_OK")
	quit(0)
