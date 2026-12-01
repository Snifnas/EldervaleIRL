extends RefCounted
const SITE=preload("res://lantern_archive_site.gd")

static func run() -> String:
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/world.json"))
	if not raw is Dictionary: return "I11.3 source map unavailable"
	var data: Dictionary=raw
	var count: int=data["rooms"].size()
	if not SITE.can_install(data) or not SITE.install(data): return "I11.3 archive plot obstructed"
	if data["rooms"].size()!=count+1 or SITE.install(data): return "I11.3 duplicate archive site"
	var room: Dictionary=data["rooms"][-1]
	if room["id"]!=SITE.ID or Vector2(room["x"],room["z"]+room["d"]*0.5+0.6).distance_to(SITE.DOOR)>0.001: return "I11.3 doorway mismatch"
	var person: Dictionary=data["people"][-1]
	if person["id"]!=SITE.ID or Vector2(person["x"],person["z"])!=SITE.KEEPER: return "I11.3 permanent NPC location"
	if not SITE.exclude_nature(SITE.CENTRE) or not SITE.exclude_nature(SITE.DOOR) or SITE.exclude_nature(Vector2(50,50)): return "I11.3 vegetation clearance"
	var plan: Dictionary=room["plans"][0]
	if plan["items"].size()!=21 or plan["spots"].is_empty() or not plan["validation"]["unreachable"].is_empty(): return "I11.4 interior plan"
	return ""
