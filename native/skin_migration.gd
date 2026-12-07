extends RefCounted
# SK5 pure migration/selection draft. The ordinary save contract still blocks all sidecar changes.
const RULES=preload("res://skin_rules.gd")
const COMBAT=preload("res://skin_combat.gd")
const SAVE=preload("res://save_contract.gd")

static func migrate(c: Dictionary,s: Dictionary) -> Dictionary:
	if not RULES.is_approved(c,c.get("base")): return {}
	if s.has("skinsV1"):
		var raw: Variant=s["skinsV1"]
		if not raw is Dictionary or raw.get("version")!=1 or not raw.get("owned") is Array or not raw.get("active") is String: return {}
		for id in raw["owned"]:
			if not id is String: return {}
		# Future or retired IDs remain in the original save untouched.
		return s.duplicate(true)
	var next: Dictionary=s.duplicate(true)
	next["skinsV1"]={"version":1,"owned":[c["base"]],"active":c["base"]}
	return next

static func candidate(c: Dictionary,game: Dictionary,previous: Dictionary,command: Dictionary,context: Dictionary) -> Dictionary:
	if context.get("inCombat")!=false or context.get("dead")!=false or context.get("pendingSave")!=false: return {}
	var s: Dictionary=migrate(c,previous)
	if s.is_empty(): return {}
	match command.get("kind"):
		"skin_migrate": return s
		"skin_claim_earned":
			var grants: Dictionary=COMBAT.grant_earned(c,game,s)
			return grants.get("state",{})
		"skin_select":
			if not command.get("id") is String: return {}
			var next: Dictionary=RULES.select(c,s,command["id"],context)
			if next.is_empty(): return {}
			var health: Variant=s.get("combatV56")
			if health is Dictionary and health.has("hp"):
				var hp: Variant=health["hp"]
				if not (hp is int or hp is float) or not is_finite(float(hp)) or float(hp)<=0: return {}
				var old: Dictionary=COMBAT.stats(c,s)
				var fresh: Dictionary=COMBAT.stats(c,next)
				if old.is_empty() or fresh.is_empty(): return {}
				if RULES.view(c,s)["active"]!=RULES.view(c,next)["active"]:
					next["combatV56"]["hp"]=COMBAT.swap_hp(float(hp),float(old["max"]),float(fresh["max"]))
			return next
	return {}

# The candidate must equal the deterministic reducer's entire result, not a UI-supplied patch.
# A separate fixture draft never enters the ordinary save journal/transport.
static func prepare_fixture(c: Dictionary,game: Dictionary,owner: String,revision: String,previous: Dictionary,proposed: Dictionary,command: Dictionary,context: Dictionary) -> Dictionary:
	if owner.is_empty() or not revision.begins_with("skin-fixture:") or not SAVE.valid_state(previous,game.get("skills",[])) or not SAVE.valid_state(proposed,game.get("skills",[])): return {}
	var expected: Dictionary=candidate(c,game,previous,command,context)
	if expected.is_empty() or not SAVE.same_json(expected,proposed) or SAVE.same_json(previous,proposed): return {}
	return {"owner":owner,"revision":revision,"previous":previous.duplicate(true),"state":proposed.duplicate(true),"fixtureOnly":true}
