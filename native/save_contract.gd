extends RefCounted
# Pure transport contract. Not connected to production write endpoints.
# An accepted command must preserve the complete original JSON, including unknown fields.
const MAX_BYTES=524288
const MEDIA_GUARD=preload("res://media_save_guard.gd")
const GAME_GUARD=preload("res://game_save_guard.gd")
# JSON numbers are semantically equal across an integer-valued reducer and a
# Godot JSON parser (which represents JSON numbers as floats).
static func same_json(a: Variant, b: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	if (a is int or a is float) and (b is int or b is float):
		return is_finite(float(a)) and is_finite(float(b)) and float(a) == float(b)
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not k is String or not b.has(k) or not same_json(a[k], b[k], depth + 1):
				return false
		return true
	if a is Array:
		if a.size() != b.size():
			return false
		for i in range(a.size()):
			if not same_json(a[i], b[i], depth + 1):
				return false
		return true
	if a == null or a is String or a is bool:
		return a == b
	return false

static func valid_json(v: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	if v is Dictionary:
		for k in v:
			if not k is String or not valid_json(v[k], depth + 1):
				return false
		return true
	if v is Array:
		for x in v:
			if not valid_json(x, depth + 1):
				return false
		return true
	if v is int:
		return v >= -9007199254740991 and v <= 9007199254740991
	if v is float:
		return is_finite(v)
	return v == null or v is String or v is bool

# Godot's JSON parser stores integral JSON numbers as float. Its serializer
# writes 16.0, unlike browser JSON.stringify(16). PostgreSQL's live migration
# constraints compare state->>'discoveryEpoch' and 'rewardEpoch' as TEXT.
# Convert exactly representable integral doubles to ints before serialization.
static func browser_json_value(value: Variant) -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for key in value:
			result[key] = browser_json_value(value[key])
		return result
	if value is Array:
		var result: Array = []
		for element in value:
			result.append(browser_json_value(element))
		return result
	if value is float and is_finite(value) and absf(value) <= 9007199254740991.0 and value == floor(value):
		return int(value)
	return value

static func browser_json(value: Variant) -> String:
	if not valid_json(value):
		return ""
	return JSON.stringify(browser_json_value(value), "", true, true)

static func valid_state(s: Variant,skills: Array) -> bool:
	if not s is Dictionary or s.get("version")!=1 or s.get("season")!=15 or not valid_json(s): return false
	for key in ["xp","inventory","equip","quests","daily"]:
		if not s.get(key) is Dictionary: return false
	for key in ["log","messages","collection"]:
		if not s.get(key) is Array: return false
	for k in skills:
		var n: Variant=s["xp"].get(k)
		if not (n is float or n is int) or not is_finite(float(n)) or float(n)<0: return false
	var coins: Variant=s.get("coins")
	if not (coins is float or coins is int) or not is_finite(float(coins)) or float(coins)<0: return false
	return browser_json(s).to_utf8_buffer().size()<MAX_BYTES

static func prepare(owner: String,revision: String,previous: Dictionary,next: Dictionary,skills: Array) -> Dictionary:
	if owner.is_empty() or revision.is_empty() or not valid_state(previous,skills) or not valid_state(next,skills): return {}
	# No top-level fields may silently disappear. Domain reducers must own explicit changes.
	for k in previous:
		if not next.has(k): return {}
	if previous.get("name")!=next.get("name") or previous.get("season")!=next.get("season") or previous.get("version")!=next.get("version"): return {}
	# SK1: no ownership or active-skin writes until the authoritative reducer and cross-client cutover exist.
	if previous.has("skinsV1") != next.has("skinsV1") or not same_json(previous.get("skinsV1"),next.get("skinsV1")): return {}
	# Archive text and graph edits currently belong to the companion only.
	if not same_json(previous.get("veiledArchiveV1"),next.get("veiledArchiveV1")): return {}
	if not same_json(previous.get("nativeMediaV1"),next.get("nativeMediaV1")) and not MEDIA_GUARD.transition(previous,next): return {}
	if not same_json(previous.get("nativeGamesV1"),next.get("nativeGamesV1")) and not GAME_GUARD.transition(previous,next): return {}
	# Live constraints and the browser's historical one-time reward repair.
	# Refuse legacy mutations until their original migration is explicitly ported.
	for marker in {"discoveryEpoch": 16, "rewardEpoch": 18, "rewardRepairEpoch": 18}:
		var expected: int = {"discoveryEpoch": 16, "rewardEpoch": 18, "rewardRepairEpoch": 18}[marker]
		if previous.get(marker) != expected or next.get(marker) != expected: return {}
	return {"owner":owner,"revision":revision,"previous":previous.duplicate(true),"state":next.duplicate(true)}

static func classify(draft: Dictionary,remote: Dictionary) -> String:
	if draft.is_empty() or remote.is_empty() or draft.get("owner")!=remote.get("owner"): return "invalid"
	if same_json(remote.get("state"),draft.get("state")): return "already_applied"
	if remote.get("revision")!=draft.get("revision"): return "conflict"
	if not same_json(remote.get("state"),draft.get("previous")): return "conflict"
	return "retry_same_revision"
