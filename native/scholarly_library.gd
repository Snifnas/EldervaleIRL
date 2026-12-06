extends RefCounted
# SL4: catalogue-backed, read-only projection of earned physical volumes.
# Add new editions by registering a definition and a model builder in library_art.
const SHEA=preload("res://scholar_catalog.gd")
const GREENE=preload("res://sublime_catalog.gd")
const SHEA_BOOK=preload("res://scholar_book.gd")
const GREENE_BOOK=preload("res://sublime_book.gd")
const SPHERE_ID="scholar:celestial-sphere"
const DEFINITIONS=[
	{"id":"scholar:shea","name":"Psychiatric Interviewing","author":"Shawn Christopher Shea","edition":"3rd edition · Concept Edition","quest":SHEA.NAME,"width":0.245,"height":0.306,"depth":0.110,"builder":"shea"},
	{"id":"scholar:greene","name":GREENE.BOOK,"author":"Robert Greene","edition":GREENE_BOOK.SOURCE,"quest":GREENE.NAME,"width":0.180,"height":0.252,"depth":0.095,"builder":"greene"}
]
const GAP=0.035

static func volumes(s: Dictionary) -> Array:
	var result: Array=[]
	for def in DEFINITIONS:
		var eligible: bool=SHEA.earned(s) if def["builder"]=="shea" else GREENE.earned(s) if def["builder"]=="greene" else false
		if not eligible: continue
		var row: Dictionary=def.duplicate(true)
		var receipt: Dictionary=s.get("questCompletions",{}).get(def["quest"],{})
		row["date"]=str(receipt.get("t",""))
		var xp: Dictionary={}
		if def["builder"]=="greene":
			for chapter in GREENE.ROWS:
				xp[chapter[4]]=int(xp.get(chapter[4],0))+int(chapter[6])
			for skill in GREENE.BONUS:
				xp[skill]=int(xp.get(skill,0))+int(GREENE.BONUS[skill])
		else:
			var recorded: Variant=receipt.get("xp",{})
			if recorded is Dictionary: xp=recorded.duplicate(true)
		row["xp"]=xp
		row["gp"]=receipt.get("gp",null)
		row["qp"]=receipt.get("qp",null)
		result.append(row)
	var archive=preload("res://veiled_archive_catalog.gd")
	var art=preload("res://veiled_archive_art.gd")
	for definition in [
		{"id":"veiled:folio","name":"Crimson Folio","quest":archive.ROWS[3][0],"width":0.20,"height":0.28,"depth":0.06},
		{"id":"veiled:codex","name":"Codex of Open Questions","quest":archive.BRANCH_ROWS[-1][2],"width":0.18,"height":0.24,"depth":0.045}
	]:
		if not art.earned(s,definition["quest"],definition["name"]): continue
		var copy: Dictionary=definition.duplicate(true)
		var receipt: Dictionary=s["questCompletions"][copy["quest"]]
		copy.merge({"author":"The Veiled Archive","edition":"Original in-world research volume","builder":"veiled","date":receipt["t"],"gp":receipt.get("gp",null),"qp":receipt.get("qp",null),"xp":{}},true)
		result.append(copy)
	return result

static func sphere(s: Dictionary) -> bool:
	return GREENE.claimed(s) and float(s.get("inventory",{}).get(GREENE.SPHERE,0))>=1

# Stable ordered fit: no resizing of real books or overlap. Excess volumes
# remain accessible in the journal until additional shelf bays are authored.
static func layout(rows: Array,width: float) -> Dictionary:
	var used: float=0.0
	var placed: Array=[]
	var overflow: Array=[]
	var capacity: float=maxf(0.0,width-2.0*GAP)
	for row in rows:
		var w: float=float(row.get("width",0.0))
		var needed: float=w+(GAP if not placed.is_empty() else 0.0)
		if w<=0.0 or used+needed>capacity:
			overflow.append(row.duplicate(true))
			continue
		used+=needed-w
		var copy: Dictionary=row.duplicate(true)
		copy["offset"]=used+w*0.5
		placed.append(copy)
		used+=w
	for row in placed: row["offset"]=float(row["offset"])-used*0.5
	return {"placed":placed,"overflow":overflow,"width":used}

static func layout_signature(rows: Array,has_sphere: bool) -> String:
	var keys:=PackedStringArray()
	for row in rows: keys.append(str(row["id"]))
	if has_sphere: keys.append(SPHERE_ID)
	return "|".join(keys)

static func signature(s: Dictionary,rows: Array=[]) -> String:
	var keys:=PackedStringArray()
	for row in (rows if not rows.is_empty() else volumes(s)):
		keys.append(str(row["id"]))
		if row["builder"]=="greene": keys.append(GREENE_BOOK.texture_signature())
		if row["builder"]=="shea":
			keys.append(str(FileAccess.get_modified_time(SHEA_BOOK.LOCAL_COVER)) if FileAccess.file_exists(SHEA_BOOK.LOCAL_COVER) else "missing")
			keys.append(str(str(s.get("scholarlyV1",{}).get("sheaCoverWebp","")).hash()))
	if sphere(s): keys.append(SPHERE_ID)
	return "|".join(keys)
