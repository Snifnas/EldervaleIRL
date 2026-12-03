extends RefCounted
# EX4: earned collection is a projection of confirmed evidence, never a second
# claim, inventory injection, or retroactive change to account progression.
const ENTRIES=[
	{"id":"refuge-register","room":"frontier-refuge","name":"The Refuge Register","category":"Manuscript","model":"Book1_Closed","width":0.21,"text":"From the surviving register: A bed for the stranger, water at the hearth, passage at first light. No charge entered. Three lines have been scraped away.","context":"The Unrecorded Refuge · surviving guest register"},
	{"id":"wayfarers-satchel","room":"frontier-refuge","name":"The Wayfarer's Satchel","category":"Artefact","model":"Bag","width":0.21,"text":"A small travelling bag found beside the register. Its faded cloth suggests long use rather than ceremonial value.","context":"The Unrecorded Refuge · everyday hospitality"},
	{"id":"memorial-ledger","room":"frontier-vault","name":"The Memorial Ledger","category":"Manuscript","model":"Parchment","width":0.24,"text":"From the ledger: The gate was kept, the hearth tended, the book opened. Let their work be remembered even when their names are not. Three spaces remain blank.","context":"The Nameless Vault · memorial record"},
	{"id":"stewards-hammer","room":"frontier-vault","name":"The Steward's Hammer","category":"Artefact","model":"Hammer_Small","width":0.20,"text":"A keeper's small repair hammer recovered near the memorial ledger. The ledger mentions a three-notch sign on the keeper's tools; the meaning remains unresolved.","context":"The Nameless Vault · keeper's possessions"},
	{"id":"observation-sheet","room":"frontier-observatory","name":"The Three-Point Observation","category":"Manuscript","model":"Parchment","width":0.19,"text":"From the observation sheet: Inner, middle, outer. The same alignment returned. The lights were present; the cause was not established. The final leaf is missing.","context":"The Buried Observatory · calibration archive"},
	{"id":"instrument-case","room":"frontier-observatory","name":"The Astronomer's Instrument Case","category":"Artefact","artist":"crate_a","width":0.23,"text":"A small instrument case recovered with the observation sheet. Its contents have vanished. The inventory describes a matching three-notch mark that may identify a workshop or a group, but neither explanation is established.","context":"The Buried Observatory · instrument storage"}
]
static func trophy_id(id: String) -> String:
	return "frontier:relic:"+id
static func definition(id: String) -> Dictionary:
	for row in ENTRIES:
		if row["id"]==id: return row
	return {}
static func evidence(s: Dictionary,room: String) -> Dictionary:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return {}
	var record: Variant=records.get("frontier:interior:"+room)
	return record if record is Dictionary and record.get("kind")=="exploration" else {}
static func earned(s: Dictionary,row: Dictionary) -> bool:
	return not row.is_empty() and not evidence(s,row["room"]).is_empty()
static func collection(s: Dictionary) -> Array:
	var result: Array=[]
	for row in ENTRIES:
		if not earned(s,row): continue
		var copy: Dictionary=row.duplicate(true)
		copy["date"]=str(evidence(s,row["room"]).get("t",""))
		result.append(copy)
	return result
static func for_room(room: String) -> Array:
	return ENTRIES.filter(func(row: Dictionary):return row["room"]==room)
static func trophies(s: Dictionary) -> Array:
	var result: Array=[]
	for row in collection(s):
		result.append({"id":trophy_id(row["id"]),"name":row["name"],"kind":"archaeology","relic":row["id"]})
	return result
static func complete(s: Dictionary) -> bool:
	return collection(s).size()==ENTRIES.size()
