extends RefCounted
# Derived evidence: no additional save fields for unlocked clues.
# Only selected episodes already covered by the spoiler-safe projection qualify.
const RECAPS=preload("res://media_recaps.gd")
const TOPICS=["Jane","Lisbon","Darcy","Red John","Cho","Rigsby","Van Pelt","Lorelei","Kirkland","Visualize","Volker","LaRoche","FBI","CBI","Abbott","Peterson","Pike","Flynn","Stiles"]
const MAX_NOTES: int=24
const MAX_TITLE: int=80
const MAX_BODY: int=1000
const MAX_LINKS: int=4
const KINDS=["media_theory_add","media_theory_edit","media_theory_delete"]
const FIELD="theory_v1"

static func evidence(view: Dictionary) -> Array:
	var result: Array=[]
	if not view.get("ok"): return result
	for row in view.get("history",[]):
		var id: String=str(row["id"])
		var note: String=str(RECAPS.NOTES.get(id,""))
		var topics: Array[String]=[]
		for topic in TOPICS:
			if not note.is_empty() and note.to_lower().contains(topic.to_lower()): topics.append(topic)
		result.append({"id":id,"season":row["season"],"episode":row["episode"],"title":row["title"],"status":row["status"],"text":note,"topics":topics})
	return result

static func related(cards: Array,id: String) -> Array:
	var selected: Dictionary={}
	for row in cards:
		if row["id"]==id: selected=row
	if selected.is_empty(): return []
	var result: Array=[]
	for row in cards:
		if row["id"]==id: continue
		var shared: Array=[]
		for topic in selected["topics"]:
			# Jane is almost universal and not a useful relationship.
			if topic!="Jane" and row["topics"].has(topic): shared.append(topic)
		if not shared.is_empty(): result.append({"id":row["id"],"title":row["title"],"topics":shared})
	result.reverse()
	return result.slice(0,8)

static func frontier(view: Dictionary) -> String:
	var rows: Array=view.get("history",[])
	return "" if rows.is_empty() else str(rows[-1]["id"])

static func _text_ok(value: Variant,limit: int) -> bool:
	return value is String and not value.strip_edges().is_empty() and value.length()<=limit

static func _stamp_ok(value: Variant) -> bool:
	return value is String and value.length()==24 and value.ends_with("Z")

static func _integer(value: Variant,lo: int,hi: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floor(float(value)) and value>=lo and value<=hi

static func _ids(cards: Array) -> Dictionary:
	var ids: Dictionary={}
	for card in cards: ids[card["id"]]=true
	return ids

static func _links_ok(value: Variant,ids: Dictionary) -> bool:
	if not value is Array or value.size()>MAX_LINKS: return false
	var seen: Dictionary={}
	for id in value:
		if not id is String or not ids.has(id) or seen.has(id): return false
		seen[id]=true
	return true

static func fresh() -> Dictionary:
	return {"version":1,"serial":0,"notes":[]}

static func valid(book: Variant,view: Dictionary) -> bool:
	if not view.get("ok") or not book is Dictionary or book.get("version")!=1 or not _integer(book.get("serial"),0,1000000): return false
	if not book.get("notes") is Array or book["notes"].size()>MAX_NOTES: return false
	var ids: Dictionary=_ids(evidence(view))
	var seen: Dictionary={}
	for row in book["notes"]:
		if not row is Dictionary or not _integer(row.get("id"),1,int(book["serial"])) or seen.has(int(row["id"])): return false
		if not _text_ok(row.get("title"),MAX_TITLE) or not _text_ok(row.get("body"),MAX_BODY): return false
		if not _stamp_ok(row.get("created")) or not _stamp_ok(row.get("updated")) or str(row["updated"])<str(row["created"]): return false
		if not row.get("frontier") is String or (not row["frontier"].is_empty() and not ids.has(row["frontier"])): return false
		if not row.get("revision") is String or not _integer(row.get("edit_count"),1,1000000): return false
		if row["revision"]!=str(int(row["id"]))+":"+str(int(row["edit_count"])): return false
		if not _links_ok(row.get("links"),ids) or not _integer(row.get("confidence"),0,3): return false
		var original: Variant=row.get("original")
		if not original is Dictionary or not _text_ok(original.get("title"),MAX_TITLE) or not _text_ok(original.get("body"),MAX_BODY): return false
		if not _links_ok(original.get("links"),ids) or not _integer(original.get("confidence"),0,3): return false
		for linked in original["links"]:
			if str(row["frontier"]).is_empty() or str(linked)>str(row["frontier"]): return false
		seen[int(row["id"])]=true
	return true

static func read(record: Dictionary,view: Dictionary) -> Dictionary:
	var book: Variant=record.get(FIELD,fresh())
	if not valid(book,view): return {"ok":false,"notes":[]}
	return {"ok":true,"notes":book["notes"].duplicate(true),"serial":int(book["serial"])}

# Mutates only a candidate record after validation; caller commits using the
# normal revision-checked save pipeline. No XP, GP or activity log entries.
static func mutate(record: Dictionary,view: Dictionary,command: Dictionary,stamp: String) -> String:
	var book: Variant=record.get(FIELD,fresh())
	if not valid(book,view) or not _stamp_ok(stamp): return "invalid_theory_journal"
	var next: Dictionary=book.duplicate(true)
	var kind: String=str(command.get("kind",""))
	var index: int=-1
	if kind!="media_theory_add":
		if not _integer(command.get("id"),1,int(next["serial"])): return "unknown_theory"
		for i in range(next["notes"].size()):
			if int(next["notes"][i]["id"])==int(command["id"]): index=i
		if index<0: return "unknown_theory"
		if command.get("revision")!=next["notes"][index]["revision"]: return "stale_theory"
	if kind=="media_theory_delete":
		next["notes"].remove_at(index)
	elif kind in ["media_theory_add","media_theory_edit"]:
		var title: Variant=command.get("title")
		var body: Variant=command.get("body")
		var confidence: Variant=command.get("confidence",0)
		var links: Variant=command.get("links",[])
		if not _text_ok(title,MAX_TITLE) or not _text_ok(body,MAX_BODY) or not _links_ok(links,_ids(evidence(view))) or not _integer(confidence,0,3): return "invalid_theory"
		if kind=="media_theory_add":
			if next["notes"].size()>=MAX_NOTES or int(next["serial"])>=1000000: return "theory_limit"
			next["serial"]=int(next["serial"])+1
			var new_id: int=next["serial"]
			next["notes"].push_front({"id":new_id,"created":stamp,"updated":stamp,"frontier":frontier(view),"revision":str(new_id)+":1","edit_count":1,"title":title.strip_edges(),"body":body.strip_edges(),"confidence":int(confidence),"links":links.duplicate(),"original":{"title":title.strip_edges(),"body":body.strip_edges(),"confidence":int(confidence),"links":links.duplicate()}})
		else:
			var row: Dictionary=next["notes"][index]
			if stamp<str(row["updated"]) or int(row["edit_count"])>=1000000: return "stale_theory"
			row["title"]=title.strip_edges()
			row["body"]=body.strip_edges()
			row["confidence"]=int(confidence)
			row["links"]=links.duplicate()
			row["updated"]=stamp
			row["edit_count"]=int(row["edit_count"])+1
			row["revision"]=str(int(row["id"]))+":"+str(int(row["edit_count"]))
	else: return "unknown_theory_command"
	if not valid(next,view): return "invalid_theory_journal"
	record[FIELD]=next
	return ""
