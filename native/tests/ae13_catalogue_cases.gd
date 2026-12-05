extends SceneTree
const CATALOGUE=preload("res://ae13_catalogue.gd")

func _initialize() -> void:
	var people: Dictionary=CATALOGUE.residents()
	var sites: Dictionary=CATALOGUE.discoveries()
	var problem: String=check(people,sites)
	if not problem.is_empty():
		push_error("AE13: "+problem)
		quit(1)
		return
	print("AE13_CATALOGUE_OK")
	quit(0)

static func check(people: Dictionary,sites: Dictionary) -> String:
	if not people.errors.is_empty() or people.rows.size()<6: return "resident manifest "+str(people.errors)
	if not sites.errors.is_empty() or sites.rows.size()<4: return "discovery manifest "+str(sites.errors)
	if people.rows[0].id!="ae9:collegium_keeper" or people.rows[0].plot!="scholars_rise_01": return "stable resident identity"
	if sites.rows[0].id!="ae10:survey_refuge" or sites.rows[0].anchor!=Vector2(-178,-47): return "stable discovery identity"
	var raw: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE.RESIDENTS))
	raw.residents.append(raw.residents[0])
	var invalid: Dictionary=CATALOGUE.normalize_residents(raw)
	if invalid.errors.is_empty() or not invalid.rows.is_empty(): return "duplicate resident accepted"
	raw=JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE.DISCOVERIES))
	raw.sites[0].anchor=[0,0]
	invalid=CATALOGUE.normalize_discoveries(raw,people.rows)
	if invalid.errors.is_empty() or not invalid.rows.is_empty(): return "out of bounds site accepted"
	raw=JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE.DISCOVERIES))
	raw.hints["ae9:unknown"]="ae10:survey_refuge"
	invalid=CATALOGUE.normalize_discoveries(raw,people.rows)
	if invalid.errors.is_empty() or not invalid.rows.is_empty(): return "dangling hint accepted"
	people.rows.clear()
	sites.rows.clear()
	if CATALOGUE.resident_count()<6 or CATALOGUE.discovery_count()<4: return "cache mutation"
	return ""
