extends RefCounted
# VA3: read-only projection of the companion's private case file.
# No mutations, network requests, rewards, or source fetching.
const ARCHIVE=preload("res://veiled_archive_catalog.gd")
const ID="jung-001"
const CLASSES=["Unclassified","Documented","Theoretical","Interpretative","Speculative","Disputed"]

static func view(s: Dictionary) -> Dictionary:
	if str(s.get("name","")).to_lower()!=ARCHIVE.OWNER: return {}
	var root: Variant=s.get("veiledArchiveV1",{})
	if not root is Dictionary: return {}
	var cases: Variant=root.get("dossiers",{})
	if not cases is Dictionary: return {}
	var d: Variant=cases.get(ID,{})
	if not d is Dictionary: return {}
	var notes: Variant=d.get("notes",{})
	var claims: Variant=d.get("claims",[])
	var conclusion: Variant=d.get("conclusion","")
	if not notes is Dictionary or not claims is Array or claims.size()>20 or not conclusion is String or conclusion.length()>1800: return {}
	var result: Dictionary={"notes":[],"claims":[],"conclusion":conclusion}
	for row in ARCHIVE.ROWS:
		var name: String=row[0]
		var note: Variant=notes.get(name,"")
		if note is String and not note.is_empty() and note.length()<=1200:
			result["notes"].append({"quest":name,"body":note})
	for c in claims:
		if not c is Dictionary: continue
		var claim: Variant=c.get("claim")
		var classification: Variant=c.get("classification")
		if not claim is String or claim.length()>400 or classification not in CLASSES: continue
		var reference: Variant=c.get("reference","")
		var reasoning: Variant=c.get("reasoning","")
		result["claims"].append({"claim":claim,"classification":classification,"quest":str(c.get("quest","")).left(100),"reference":reference.left(240) if reference is String else "","reasoning":reasoning.left(600) if reasoning is String else ""})
	return result
