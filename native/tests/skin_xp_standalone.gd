extends SceneTree
const SKIN=preload("res://skin_combat.gd")
const SKIN_RULES=preload("res://skin_rules.gd")
const COMBAT=preload("res://combat_rules.gd")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _initialize() -> void:
	var catalogue: Dictionary=SKIN_RULES.load_catalog()
	if catalogue.is_empty() or catalogue.get("base")!="base-male":
		_fail("Native skin catalogue unavailable")
		return
	catalogue=catalogue.duplicate(true)
	catalogue["skins"]["fixture-xp"]={
		"id":"fixture-xp","name":"Fixture XP","rarity":"rare","status":"approved",
		"nativeModel":"res://assets/generated/avatar.glb",
		"combat":{"style":"sword","weapon":"Fixture blade","shield":null},
		"boosts":{"damage":0.50,"precision":0.20,"defence":0.20},
		"xpBoosts":{"Agility":0.25,"Prayer":0.15,"Mining":2.0},
		"xpRewardEnabled":true,"perk":null,
		"unlock":{"type":"shop","priceGP":1000}
	}
	var state: Dictionary={"xp":{"Attack":10000,"Strength":10000,"Defence":10000,"Hitpoints":10000,"Ranged":10000,"Prayer":10000,"Magic":10000,"Agility":10000},"skinsV1":{"version":1,"owned":["base-male","fixture-xp"],"active":"fixture-xp"}}
	if not SKIN.has_valid_equipped(catalogue,state):
		_fail("Approved owned native skin was not recognised")
		return
	var a: Dictionary=SKIN.xp_award(catalogue,state,"Agility",800)
	if a!={"skinId":"fixture-xp","base":800,"bonus":200,"total":1000}:
		_fail("Agility XP bonus mismatch: "+str(a))
		return
	if SKIN.xp_award(catalogue,state,"Prayer",100).get("total")!=115:
		_fail("Prayer XP bonus mismatch")
		return
	if SKIN.xp_award(catalogue,state,"Prayer",5).get("bonus")!=0:
		_fail("Small reward must use floor rounding")
		return
	var capped: Dictionary=SKIN.xp_award(catalogue,state,"Mining",800)
	if capped.get("total")!=1200 or capped.get("bonus")!=400:
		_fail("XP percentage must be capped at 50 percent")
		return
	if SKIN.xp_award(catalogue,state,"Unknown",800).get("total")!=800 or SKIN.xp_award(catalogue,state,"Agility",0).get("total")!=0:
		_fail("Unknown skill or zero reward received a bonus")
		return
	var full: Dictionary=SKIN.cap_xp_award(a,1000000.0)
	if full!={"skinId":"fixture-xp","base":800,"bonus":200,"total":1000}:
		_fail("XP cap changed a reward below cap")
		return
	var nearly: Dictionary=SKIN.cap_xp_award(a,199999950.0)
	if nearly!={"skinId":null,"base":50,"bonus":0,"total":50}:
		_fail("XP ceiling must preserve base before bonus")
		return
	if SKIN.cap_xp_award(a,200000000.0).get("total")!=0:
		_fail("XP ceiling exceeded")
		return
	var unowned: Dictionary=state.duplicate(true)
	unowned["skinsV1"]["owned"]=["base-male"]
	if SKIN.xp_award(catalogue,unowned,"Agility",800).get("total")!=800:
		_fail("Unowned skin granted XP")
		return
	var malformed: Dictionary=state.duplicate(true)
	malformed["skinsV1"]["owned"]="fixture-xp"
	if SKIN.xp_award(catalogue,malformed,"Agility",800).get("total")!=800:
		_fail("Malformed ownership granted XP")
		return
	var candidate: Dictionary=catalogue.duplicate(true)
	candidate["skins"]["fixture-xp"]["status"]="candidate"
	if SKIN.xp_award(candidate,state,"Agility",800).get("total")!=800:
		_fail("Unapproved native candidate granted XP")
		return
	var disabled: Dictionary=catalogue.duplicate(true)
	disabled["skins"]["fixture-xp"]["xpRewardEnabled"]=false
	if SKIN.xp_award(disabled,state,"Agility",800).get("total")!=800:
		_fail("Disabled skin XP reward was applied")
		return
	var base_state: Dictionary={"xp":state["xp"].duplicate(true),"skinsV1":{"version":1,"owned":["base-male"],"active":"base-male"},"equip":{"weapon":"Fixture blade"}}
	if SKIN.xp_award(catalogue,base_state,"Agility",800).get("total")!=800:
		_fail("Base skin must not grant an XP bonus")
		return
	# A valid migrated native selection uses skin stats and never adds legacy gear.
	var with_gear: Dictionary=state.duplicate(true)
	with_gear["equip"]={"weapon":"Fixture blade","body":"Fixture armour"}
	var skin_stats: Dictionary=COMBAT.stats({"items":{"Fixture blade":{"n":"Fixture blade","slot":"weapon","l":99,"b":100},"Fixture armour":{"n":"Fixture armour","slot":"body","l":99,"b":100}},"relics":{"slots":["weapon","body"]}},with_gear,catalogue)
	var no_gear_stats: Dictionary=COMBAT.stats({},state,catalogue)
	if skin_stats.get("skinId")!="fixture-xp" or skin_stats.get("damage")!=no_gear_stats.get("damage") or skin_stats.get("fx",{}).get("damage")!=0.15:
		_fail("Skin combat stats stacked legacy gear or exceeded effect caps")
		return
	var native_base: Dictionary=COMBAT.stats({},base_state)
	if native_base.get("skinId")!="base-male" or native_base.get("type")!="unarmed":
		_fail("Approved migrated base skin did not select the unarmed baseline")
		return
	var legacy: Dictionary=base_state.duplicate(true)
	legacy.erase("skinsV1")
	var legacy_stats: Dictionary=COMBAT.stats({},legacy)
	if legacy_stats.has("skinId"):
		_fail("Legacy save unexpectedly switched to skin combat")
		return
	print("AI6_NATIVE_SKIN_XP_COMBAT_OK")
	quit(0)
