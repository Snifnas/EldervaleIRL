extends SceneTree
const R = preload("res://skin_rules.gd")
func _initialize() -> void:
	var c: Dictionary = R.load_catalog()
	var legacy: Dictionary = {"xp":{"Attack":123},"inventory":{"Iron sword":1},"equip":{"weapon":"Iron sword"}}
	var good: Dictionary = {"inCombat":false,"dead":false,"pendingSave":false}
	var sample: Dictionary = c.duplicate(true)
	if not c.has("skins"):
		push_error("Missing skin catalogue")
		quit(1)
		return
	sample["skins"]["knight"] = {"id":"knight","status":"approved"}
	sample["skins"]["candidate"] = {"id":"candidate","status":"candidate"}
	var selected: Dictionary = R.select(c,legacy,"base-male",good)
	var existing: Dictionary = {"skinsV1":{"version":1,"owned":["knight"],"active":"base-male"}}
	var future: Dictionary = {"skinsV1":{"version":1,"owned":["future"],"active":"future","extra":5}}
	var retained: Dictionary = R.select(c,future,"base-male",good)
	var checks: Array = [
		R.view(c,legacy) == {"owned":["base-male"],"active":"base-male"},
		selected.get("inventory") == legacy["inventory"],
		selected.get("xp") == legacy["xp"],
		not legacy.has("skinsV1"),
		R.select(sample,legacy,"knight",good).is_empty(),
		R.select(sample,{"skinsV1":{"version":1,"owned":["candidate"]}},"candidate",good).is_empty(),
		R.select(sample,existing,"knight",good).get("skinsV1",{}).get("active") == "knight",
		R.select(c,{"skinsV1":{"version":2,"owned":[]}},"base-male",good).is_empty(),
		retained.get("skinsV1",{}).get("owned") == ["base-male","future"],
		retained.get("skinsV1",{}).get("extra") == 5,
		R.active_skin(c,future).get("id") == "base-male"
	]
	for flag in good:
		var blocked: Dictionary = good.duplicate()
		blocked[flag] = true
		checks.append(R.select(c,legacy,"base-male",blocked).is_empty())
	for check in checks:
		if check != true:
			push_error("SK1 skin rules failure: " + str(checks))
			quit(1)
			return
	print("SK1 skin rules passed")
	quit(0)
