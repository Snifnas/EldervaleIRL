extends RefCounted
# Bounded one-time backfill from real retained SL1–SL5 records. No rewards.
const C=preload("res://sublime_catalog.gd")
const SAVE=preload("res://save_contract.gd")
const KEY="sublimeChronicleV1"
const MARKER="sublimeChronicleRepairV1"

static func recover(s: Dictionary,before: Dictionary) -> void:
	if str(s.get("name","")).to_lower()!=C.OWNER or s.get(MARKER)==true: return
	if int(s.get("quests",{}).get(C.NAME,0))<=0: return
	if s.has(KEY) and not s[KEY] is Dictionary: return
	if s.has(MARKER) and not s[MARKER] is bool: return
	var history: Dictionary=s.get(KEY,{})
	for record in before.get("log",[]).slice(0,500):
		if not record is Dictionary or record.get("quest")!=C.NAME or record.get("partial",false): continue
		var step: Variant=record.get("step")
		if not (step is int or step is float) or float(step)!=floorf(float(step)): continue
		var n: int=int(step)
		if n<0 or n>=C.ROWS.size() or n>=int(before.get("quests",{}).get(C.NAME,0)): continue
		if not record.get("t") is String or str(record["t"]).is_empty() or record.get("k")!=C.ROWS[n][4] or record.get("xp")!=C.ROWS[n][6]: continue
		if not record.get("m") is int and not record.get("m") is float: continue
		if not record.get("name") is String: continue
		if history.has(C.NAME) and not history[C.NAME] is Dictionary: return
		var chapters: Dictionary=history.get(C.NAME,{})
		if not chapters.has(str(n)):
			chapters[str(n)]={"id":"activity:"+SAVE.browser_json(record).sha256_text(),"t":record["t"],"name":record["name"],"m":record["m"],"xp":record["xp"],"skill":record["k"]}
		history[C.NAME]=chapters
	s[KEY]=history
	s[MARKER]=true
