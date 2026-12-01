extends RefCounted
# Derived entitlement, independent of the legacy inventory/catalogue. A chapter
# must be covered AND contain a newly confirmed viewing, never archive-only.
const C=preload("res://media_catalog.gd")
const P=preload("res://media_progress.gd")
const FIELD="nativeMediaV1"
const ROUTE="the-mentalist"
const NAME="The Scarlet Archive"
const PREF="display_cosmetics_v1"
const WATCH="Observer's Timepiece"
const LENS="Lens of Discernment"
const MANTLE="Mentalist's Mantle"
const TROPHY="Silver Screen Trophy"
const DEFS=[
	{"id":"timepiece","name":WATCH,"slot":"watch","chapter":4,"rarity":"Rare","description":"A brass pocket watch with a fine chain, worn against the chest."},
	{"id":"lens","name":LENS,"slot":"head","chapter":5,"rarity":"Epic","description":"A precision brass monocle with a restrained blue optical glint."},
	{"id":"mantle","name":MANTLE,"slot":"cape","chapter":7,"rarity":"Legendary","description":"A deep burgundy mantle with woven trim and animated cloth."}
]

static func view(s: Dictionary) -> Dictionary:
	var field: Variant=s.get(FIELD)
	if not field is Dictionary: return {"ok":false}
	var r: Variant=field.get(ROUTE)
	if not r is Dictionary: return {"ok":false}
	var owner: String=str(s.get("name","")).strip_edges().to_lower()
	if owner.is_empty() or r.get("owner")!=owner or not r.get("accepted_at") is String or str(r.get("accepted_at","")).is_empty(): return {"ok":false}
	return P.view(C.get_route(ROUTE),r)

static func earned_chapters(s: Dictionary) -> Array:
	var v: Dictionary=view(s)
	var result: Array=[]
	if not v.get("ok"): return result
	var newly: Dictionary={}
	for row in v["history"]:
		if row["status"]=="viewed": newly[int(row["season"])]=true
	for chapter in v["chapters"]:
		var id: int=int(chapter["chapter"])
		if chapter["status"]=="complete" and newly.has(id): result.append(id)
	return result

static func earned(s: Dictionary) -> Array:
	var chapters: Array=earned_chapters(s)
	var result: Array=[]
	for item in DEFS:
		if chapters.has(item["chapter"]): result.append(item.duplicate(true))
	return result

static func trophy(s: Dictionary) -> bool:
	var v: Dictionary=view(s)
	return bool(v.get("finished",false)) and earned_chapters(s).has(7)

static func preferences(s: Dictionary) -> Dictionary:
	if not view(s).get("ok"): return {}
	var r: Dictionary=s[FIELD][ROUTE]
	var raw: Variant=r.get(PREF,{})
	return raw if raw is Dictionary else {}

static func active(s: Dictionary,id: String) -> bool:
	if preferences(s).get(id)!=true: return false
	for row in earned(s):
		if row["id"]==id: return true
	return false

static func toggle(s: Dictionary,command: Dictionary) -> String:
	if command.get("route")!=ROUTE or not command.get("enabled") is bool or not view(s).get("ok"): return "invalid_collectible"
	var id: String=str(command.get("id",""))
	var found: bool=false
	for row in earned(s):
		if row["id"]==id: found=true
	if not found: return "collectible_locked"
	var r: Dictionary=s[FIELD][ROUTE]
	if r.has(PREF) and not r[PREF] is Dictionary: return "invalid_cosmetic_preferences"
	var prefs: Dictionary=preferences(s).duplicate(true)
	prefs[id]=command["enabled"]
	r[PREF]=prefs
	return ""

static func visual(s: Dictionary,gear: Dictionary) -> Dictionary:
	# Presentation-only: actual equipment, collection and reward stats unchanged.
	var result: Dictionary=gear.duplicate(true)
	var prefs: Dictionary=preferences(s)
	if prefs.is_empty(): return result
	for item in earned(s):
		if prefs.get(item["id"])!=true: continue
		match item["id"]:
			"timepiece": result["_media_watch"]=true
			"lens": result["head"]=LENS
			"mantle": result["cape"]=MANTLE
	return result

static func costume() -> Dictionary:
	return {LENS:{"slot":"head","design":"spectacles","color":"#bca065"},MANTLE:{"slot":"cape","design":"cape","color":"#652839"}}
