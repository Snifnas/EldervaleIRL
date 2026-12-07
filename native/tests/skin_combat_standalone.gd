extends SceneTree
const S=preload("res://skin_combat.gd")
const R=preload("res://skin_rules.gd")
const COMBAT=preload("res://combat_rules.gd")
const TIMING=preload("res://combat_timing.gd")

func _initialize() -> void:
	var cat: Dictionary=R.load_catalog()
	var legacy: Dictionary={"name":"fixture","xp":{},"inventory":{"Iron sword":1},"equip":{"weapon":"Iron sword"},"quests":{}}
	var empty_game: Dictionary={}
	var base: Dictionary=COMBAT.stats(empty_game,legacy,cat)
	var record: Dictionary={"id":"sentinel","status":"approved","combat":{"style":"sword","weapon":"fixture blade","shield":"fixture shield"},"boosts":{"hp":0.5,"damage":0.8,"defence":0.1,"xp":999,"guard":0.20},"perk":"fortitude","unlock":{"type":"boss","id":"fixture-boss"}}
	cat["skins"]["sentinel"]=record
	cat["skins"]["candidate"]={"id":"candidate","status":"candidate","unlock":{"type":"boss","id":"fixture-boss"}}
	var game: Dictionary={"combat":{"catalog":{"all":[{"id":"fixture-boss","boss":true}]}}}
	var state: Dictionary=legacy.duplicate(true)
	state["bossVictories"]={"fixture-boss":true}
	var unlocked: Dictionary=S.grant_earned(cat,game,state)
	var earned_state: Dictionary=unlocked.get("state",{})
	var selected: Dictionary=R.select(cat,earned_state,"sentinel",{"inCombat":false,"dead":false,"pendingSave":false})
	var stats: Dictionary=COMBAT.stats(game,selected,cat)
	var no_gear: Dictionary=selected.duplicate(true)
	no_gear["equip"]={}
	no_gear["inventory"]={}
	var fx: Dictionary=stats.get("fx",{})
	var ice: Dictionary=cat["skins"]["ice-warrior"]
	var frost: Dictionary=S.effects(ice)
	var checks: Array=[
		not R.is_approved(cat,"ice-warrior"),
		not R.view(cat,{"skinsV1":{"version":1,"owned":["ice-warrior"],"active":"ice-warrior"}})["owned"].has("ice-warrior"),
		is_equal_approx(float(frost.get("ward",0)),0.25),
		is_equal_approx(float(frost.get("guard",0)),0.10),
		is_equal_approx(float(frost.get("hp",0)),0.06),
		is_equal_approx(float(frost.get("damage",0)),0.05),
		base.get("type")=="unarmed",
		base.get("skinId")=="base-male",
		base.get("fx")=={},
		COMBAT.stats(empty_game,legacy).get("type")=="sword",
		S.earned(cat,game,legacy).is_empty(),
		unlocked.get("unlocked")==["sentinel"],
		earned_state.get("inventory")==legacy["inventory"],
		earned_state.get("xp")==legacy["xp"],
		S.grant_earned(cat,game,earned_state).get("unlocked")==[],
		R.view(cat,earned_state)["active"]=="base-male",
		stats.get("skinId")=="sentinel",
		stats.get("type")=="sword",
		is_equal_approx(float(fx.get("hp",0)),0.10),
		is_equal_approx(float(fx.get("damage",0)),0.15),
		is_equal_approx(float(fx.get("guard",0)),0.25),
		not fx.has("xp"),
		COMBAT.stats(game,no_gear,cat)==stats,
		S.swap_hp(20,40,44)==20,
		S.swap_hp(20,44,40)==18,
		S.swap_hp(0,40,44)==0,
		TIMING.attack_role("unarmed","heavy")=="unarmed_heavy",
		TIMING.attack_role("greatsword","special")=="greatsword_special"
	]
	for check in checks:
		if check!=true:
			push_error("SK3 combat fixture failed: "+str(checks))
			quit(1)
			return
	print("SK3_COMBAT_AND_UNLOCKS_OK")
	quit(0)
