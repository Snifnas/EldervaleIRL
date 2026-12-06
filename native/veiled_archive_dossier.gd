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
	if not notes is Dictionary or not claims is Array or claims.size()>40 or not conclusion is String or conclusion.length()>1800: return {}
	var result: Dictionary={"notes":[],"claims":[],"conclusion":conclusion}
	var names: Array[String]=[]
	for row in ARCHIVE.ROWS: names.append(row[0])
	for row in ARCHIVE.BRANCH_ROWS: names.append(row[2])
	for name in names:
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


# VA4 submissions are authored and completed in the companion. This projection
# exposes only the owner's saved case summaries; it never grants rewards.
static func submissions(s: Dictionary) -> Array:
	if str(s.get("name","")).to_lower()!=ARCHIVE.OWNER: return []
	var root: Variant=s.get("veiledArchiveV1",{})
	if not root is Dictionary: return []
	var store: Variant=root.get("submissions",{})
	if not store is Dictionary: return []
	var entries: Variant=store.get("entries",[])
	if not entries is Array or entries.size()>20: return []
	var result: Array=[]
	for entry in entries:
		if not entry is Dictionary: continue
		var title: Variant=entry.get("title","")
		var type: Variant=entry.get("type","")
		var status: Variant=entry.get("status","")
		var receipts: Variant=entry.get("receipts",[])
		if not title is String or title.is_empty() or title.length()>100: continue
		if type not in ["Documentary","Book","Article","Podcast","Lecture"]: continue
		if status not in ["queued","active","complete","retired"]: continue
		if not receipts is Array or receipts.size()>3: continue
		if status=="complete" and receipts.size()!=3: continue
		result.append({"title":title,"type":type,"status":status,"completed":receipts.size()})
	return result


# VA5: bounded account-private summary. Full interactive graph remains in companion.
static func graph_summary(s: Dictionary) -> Dictionary:
	if str(s.get("name","")).to_lower()!=ARCHIVE.OWNER: return {}
	var root: Variant=s.get("veiledArchiveV1",{})
	if not root is Dictionary: return {}
	var graph: Variant=root.get("graph",{})
	if not graph is Dictionary: return {}
	var concepts: Variant=graph.get("concepts",[])
	var links: Variant=graph.get("links",[])
	if not concepts is Array or concepts.size()>40 or not links is Array or links.size()>80: return {}
	var names: Array[String]=[]
	for concept in concepts:
		if not concept is Dictionary: continue
		var title: Variant=concept.get("title","")
		if title is String and not title.is_empty() and title.length()<=80:
			names.append(title)
	return {"concepts":names,"saved_links":links.size()}
