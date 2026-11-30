extends RefCounted
# Pure transport contract. Not connected to production write endpoints.
# An accepted command must preserve the complete original JSON, including unknown fields.
const MAX_BYTES=524288
static func valid_state(s: Variant,skills: Array) -> bool:
	if not s is Dictionary or s.get("version")!=1 or s.get("season")!=15: return false
	for key in ["xp","inventory","equip","quests","daily"]:
		if not s.get(key) is Dictionary: return false
	for key in ["log","messages","collection"]:
		if not s.get(key) is Array: return false
	for k in skills:
		var n: Variant=s["xp"].get(k)
		if not (n is float or n is int) or not is_finite(float(n)) or float(n)<0: return false
	var coins: Variant=s.get("coins")
	if not (coins is float or coins is int) or not is_finite(float(coins)) or float(coins)<0: return false
	return JSON.stringify(s, "", true, true).to_utf8_buffer().size()<MAX_BYTES

static func prepare(owner: String,revision: String,previous: Dictionary,next: Dictionary,skills: Array) -> Dictionary:
	if owner.is_empty() or revision.is_empty() or not valid_state(previous,skills) or not valid_state(next,skills): return {}
	# No top-level fields may silently disappear. Domain reducers must own explicit changes.
	for k in previous:
		if not next.has(k): return {}
	if previous.get("name")!=next.get("name") or previous.get("season")!=next.get("season") or previous.get("version")!=next.get("version"): return {}
	return {"owner":owner,"revision":revision,"previous":previous.duplicate(true),"state":next.duplicate(true)}

static func classify(draft: Dictionary,remote: Dictionary) -> String:
	if draft.is_empty() or remote.is_empty() or draft.get("owner")!=remote.get("owner"): return "invalid"
	if remote.get("state")==draft.get("state"): return "already_applied"
	if remote.get("revision")!=draft.get("revision"): return "conflict"
	if remote.get("state")!=draft.get("previous"): return "conflict"
	return "retry_same_revision"
