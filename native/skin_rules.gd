extends RefCounted
# SK1: pure rules. No production state mutation or model loading.
const CATALOG_PATH = "res://data/skins-v1.json"

static func load_catalog() -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	return raw if raw is Dictionary else {}

static func is_approved(c: Dictionary, id: Variant) -> bool:
	if not id is String or c.get("schema") != 1 or not c.get("skins") is Dictionary:
		return false
	var entry: Variant = c["skins"].get(id)
	return entry is Dictionary and entry.get("id") == id and entry.get("status") == "approved"

static func view(c: Dictionary, state: Dictionary) -> Dictionary:
	var base: Variant = c.get("base")
	if not is_approved(c, base):
		return {"owned": [], "active": null}
	var owned: Array = [base]
	var raw: Variant = state.get("skinsV1")
	var active: Variant = base
	if raw is Dictionary and raw.get("version") == 1 and raw.get("owned") is Array:
		for id in raw["owned"]:
			if is_approved(c, id) and not owned.has(id):
				owned.append(id)
		if owned.has(raw.get("active")):
			active = raw["active"]
	return {"owned": owned, "active": active}

# Context must come from the trusted game controller, not user-entered values.
# Empty result means rejected. Legacy and unknown state fields remain intact.
static func select(c: Dictionary, state: Dictionary, id: String, context: Dictionary) -> Dictionary:
	if context.get("inCombat") != false or context.get("dead") != false or context.get("pendingSave") != false:
		return {}
	if not view(c, state)["owned"].has(id):
		return {}
	var raw: Variant = state.get("skinsV1", {"version":1,"owned":[]})
	if not raw is Dictionary or raw.get("version") != 1 or not raw.get("owned") is Array:
		return {}
	for old_id in raw["owned"]:
		if not old_id is String:
			return {}
	var result: Dictionary = state.duplicate(true)
	var next: Dictionary = raw.duplicate(true)
	var owned: Array = [c["base"]]
	for old_id in next["owned"]:
		if not owned.has(old_id):
			owned.append(old_id)
	next["owned"] = owned
	next["active"] = id
	result["skinsV1"] = next
	return result

static func active_skin(c: Dictionary, state: Dictionary) -> Dictionary:
	var id: Variant = view(c, state)["active"]
	return c["skins"][id].duplicate(true) if id != null else {}
