extends RefCounted
# Read-only projection, including durable records beyond the rolling log.
# No dates inferred from present-day XP, no new XP or quest rewards.
const RULES=preload("res://game_rules.gd")
const COMBAT=preload("res://combat_rules.gd")
const MEDIA=preload("res://media_quest.gd")
const GLIMPSE=preload("res://sublime_habit.gd")
const DIAGNOSTIC=preload("res://diagnostic_habit.gd")
static func dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}
static func arr(v: Variant) -> Array:
	return v if v is Array else []
static func date(v: Variant) -> String:
	if not v is String: return ""
	var t: String=v
	if t.length()<10 or t.substr(4,1)!="-" or t.substr(7,1)!="-" or not t.left(4).is_valid_int() or not t.substr(5,2).is_valid_int() or not t.substr(8,2).is_valid_int(): return ""
	if int(t.substr(5,2)) not in range(1,13) or int(t.substr(8,2)) not in range(1,32): return ""
	return t
static func add(rows: Dictionary,id: String,kind: String,name: String,stamp: Variant,detail: String,minutes: int=0,xp: int=0,skill: String="") -> void:
	if id.is_empty() or name.is_empty(): return
	var t: String=date(stamp)
	if rows.has(id) and (not str(rows[id]["t"]).is_empty() or t.is_empty()): return
	rows[id]={"id":id,"kind":kind,"name":name,"t":t,"detail":detail,"minutes":maxi(0,minutes),"xp":maxi(0,xp),"skill":skill}
static func project(c: Dictionary,s: Dictionary) -> Array:
	var rows: Dictionary={}
	var habits: Dictionary={}
	for h in c.get("habits",[]): habits[str(h["id"])]=h
	# Wonder receipts are the authoritative source; keep notes out of the rolling log.
	var wonder_days: Dictionary=GLIMPSE.receipts(s)
	for day in GLIMPSE.recorded_dates(wonder_days):
		var rec: Dictionary=wonder_days[day]
		var memory: String=str(rec.get("memory",""))
		var detail: String=memory if GLIMPSE.valid_memory(memory) and not memory.is_empty() else "A quiet moment recorded"
		add(rows,"habit:"+GLIMPSE.ID+":"+str(day),GLIMPSE.CATEGORY,GLIMPSE.NAME,rec.get("t") if not date(rec.get("t")).is_empty() else GLIMPSE.receipt_day(str(day)),detail,0,int(rec.get("xp",0)),GLIMPSE.SKILL)
	for id in dict(s.get("habitCompletions")):
		if id==GLIMPSE.ID: continue
		var h: Dictionary=dict(habits.get(id))
		for day in dict(s["habitCompletions"][id]):
			if not s["habitCompletions"][id][day]: continue
			var rec: Dictionary=dict(s["habitCompletions"][id][day])
			if id==DIAGNOSTIC.ID and (s.get("name")!=DIAGNOSTIC.OWNER or not DIAGNOSTIC.valid_receipt(rec)): continue
			var detail: String="Recorded ritual"
			if id==DIAGNOSTIC.ID:
				var diagnosis: String=str(rec.get("diagnosis",""))
				detail="Clinical review" if diagnosis.is_empty() else diagnosis+" · AMBOSS reviewed"
				var note: Variant=rec.get("memory","")
				if GLIMPSE.valid_memory(note) and not str(note).is_empty(): detail+=" · "+str(note)
			add(rows,"habit:"+str(id)+":"+str(day),"Habit",str(h.get("name",id)),rec.get("t") if not date(rec.get("t")).is_empty() else str(day).left(10),detail,int(rec.get("minutes",0)),int(rec.get("xp",0)),str(h.get("skill","")))
	for name in dict(s.get("questCompletions")):
		if not s["questCompletions"][name]: continue
		var q: Dictionary=dict(s["questCompletions"][name])
		var detail: String="Quest completed"+(" · "+str(q["item"]) if q.get("item") else "")
		if name==preload("res://sublime_catalog.gd").NAME and preload("res://sublime_catalog.gd").earned(s): detail="Reading completed · Robert Greene · The Law of the Sublime · 13 objectives · 3,400 total XP · 1,800 gp · 3 QP"
		add(rows,"quest:"+str(name),"Quest",str(name),q.get("t"),detail)
	for key in dict(s.get("quests")):
		if RULES.done(c,s,str(key)): add(rows,"quest:"+str(key),"Quest",str(key),null,"Recovered completion; date not retained")
	for key in dict(s.get("milestones")):
		if str(key).begins_with(GLIMPSE.MILESTONE_PREFIX): continue
		var m: Dictionary=dict(s["milestones"][key])
		add(rows,"milestone:"+str(key),"Milestone",str(m.get("name",key)),m.get("t"),str(m.get("detail",m.get("kind",""))))
	for tier in GLIMPSE.earned_milestones(s):
		add(rows,"milestone:"+str(tier["id"]),"Milestone",str(tier["name"]),tier["t"],str(tier["detail"]))
	for rec in arr(dict(s.get("combatV56")).get("ledger")):
		if not rec is Dictionary or rec.get("practice",false): continue
		var id: String=str(rec.get("id",""))
		var d: Dictionary=COMBAT.definition(c,str(rec.get("def","")))
		if id.is_empty(): continue
		var boss: bool=bool(d.get("boss",false))
		add(rows,"combat:"+id,"Combat",str(rec.get("name",rec.get("def","Encounter"))),rec.get("t"),("Guardian defeated" if boss else "Encounter won")+" · "+str(rec.get("mode","")))
	for id in dict(s.get("bossVictories")):
		if not s["bossVictories"][id]: continue
		var found: bool=false
		for row in arr(dict(s.get("combatV56")).get("ledger")):
			if row is Dictionary and row.get("def")==id and not row.get("practice",false): found=true;break
		if not found:
			var d: Dictionary=COMBAT.definition(c,str(id))
			add(rows,"boss:"+str(id),"Combat",str(d.get("name",id)),null,"Guardian defeated; date not retained")
	var media: Dictionary=MEDIA.projection(s)
	for row in arr(media.get("history")):
		if not row is Dictionary: continue
		var title: String="The Mentalist · "+str(row.get("id","")).to_upper()+" · "+str(row.get("title",""))
		var archived: bool=row.get("status")=="archived"
		add(rows,"media:"+str(row.get("id","")),"Viewing",title,row.get("at"),"Earlier viewing, date not retained" if archived else "Episode recorded")
	for rec in arr(s.get("log")):
		if not rec is Dictionary: continue
		var kind: String="Study / practice"
		var id: String="activity:"+preload("res://save_contract.gd").browser_json(rec).sha256_text()
		if rec.has("habit"):
			if rec["habit"] in [GLIMPSE.ID,DIAGNOSTIC.ID]: continue # Receipt wins even if a rolling log is newer.
			kind="Habit"
			id="habit:"+str(rec["habit"])+":"+str(rec.get("habitDay",date(rec.get("t")).left(10)))
		elif rec.has("daily"):
			kind="Daily"
			id="daily:"+str(rec.get("dailyDay",date(rec.get("t")).left(10)))+":"+str(int(rec["daily"]))
		elif rec.has("media"):
			kind="Viewing"
			id="media:"+str(rec.get("episode",""))
		# Prefer the richer activity record for a duplicate durable source.
		if rows.has(id) and not date(rec.get("t")).is_empty(): rows.erase(id)
		add(rows,id,kind,str(rec.get("name","Activity")),rec.get("t"),"Partial session" if rec.get("partial",false) else "Recorded activity",int(rec.get("m",0)),int(rec.get("xp",0)),str(rec.get("k","")))
	# Restore completed Greene chapters and applications when the rolling log expires.
	var sublime=preload("res://sublime_catalog.gd")
	if str(s.get("name","")).to_lower()==sublime.OWNER:
		for quest in dict(s.get("sublimeChronicleV1")):
			if quest!=sublime.NAME and quest not in sublime.practice_names(): continue
			for step in dict(s["sublimeChronicleV1"][quest]):
				var rec: Dictionary=dict(s["sublimeChronicleV1"][quest][step])
				var id: String=str(rec.get("id",""))
				if not id.begins_with("activity:") or id.length()!=73 or not step is String or not str(step).is_valid_int() or int(step)<0 or int(step)>=int(s.get("quests",{}).get(quest,0)): continue
				if rows.has(id): rows.erase(id)
				add(rows,id,"Study / practice",str(rec.get("name",quest)),rec.get("t"),("Chapter completed · "+sublime.BOOK if quest==sublime.NAME else "Application completed · "+sublime.EPILOGUE),int(rec.get("m",0)),int(rec.get("xp",0)),str(rec.get("skill","")))
	for key in dict(s.get("daily")):
		if s["daily"][key] and str(key).contains(":"):
			add(rows,"daily:"+str(key),"Daily","Daily commission "+str(key).get_slice(":",1),str(key).get_slice(":",0),"Recovered completion")
	var result: Array=rows.values()
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["t"])>str(b["t"]) if a["t"]!=b["t"] else str(a["id"])<str(b["id"]))
	return result

static func display_day(row: Dictionary) -> String:
	var id: String=str(row.get("id",""))
	if id.begins_with("habit:"+GLIMPSE.ID+":") or id.begins_with("habit:"+DIAGNOSTIC.ID+":"): return GLIMPSE.receipt_day(id.get_slice(":",2))
	return str(row.get("t","")).left(10)

static func filtered(rows: Array,kind: String,query: String) -> Array:
	var search: String=query.strip_edges().to_lower()
	return rows.filter(func(row: Dictionary): return (kind=="All" or row["kind"]==kind) and (search.is_empty() or (str(row["name"])+" "+str(row["detail"])+" "+str(row["skill"])+" "+str(row["t"])+" "+display_day(row)).to_lower().contains(search)))

# Local lifetime archive is independent of the capped account activity log.
# Confirmed snapshots only. New authoritative projections supersede old copies.
const ARCHIVE_MAX_BYTES=8388608
static func merge(archive: Array,current: Array) -> Array:
	var index: Dictionary={}
	for row in archive:
		if row is Dictionary and row.has_all(["id","kind","name","t","detail","minutes","xp","skill"]):
			if row["id"] is String and row["kind"] is String and row["name"] is String and row["t"] is String and row["detail"] is String and row["skill"] is String and (row["minutes"] is int or row["minutes"] is float) and (row["xp"] is int or row["xp"] is float): index[row["id"]]=row
	for row in current:
		if row is Dictionary and row.has("id"):
			var id: String=str(row["id"])
			if not index.has(id) or not str(row.get("t","")).is_empty(): index[id]=row
	var result: Array=index.values()
	result.sort_custom(func(a: Dictionary,b: Dictionary): return str(a["t"])>str(b["t"]) if a["t"]!=b["t"] else str(a["id"])<str(b["id"]))
	return result

static func archive_path(owner: String) -> String:
	return "user://life-chronicle-"+owner.sha256_text()+".json"

static func load_archive(owner: String) -> Dictionary:
	if owner.is_empty(): return {"ok":false,"rows":[]}
	var path: String=archive_path(owner)
	if not FileAccess.file_exists(path): return {"ok":true,"rows":[]}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>ARCHIVE_MAX_BYTES: return {"ok":false,"rows":[]}
	var parsed: Variant=JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or parsed.get("schema")!=1 or not parsed.get("rows") is Array: return {"ok":false,"rows":[]}
	return {"ok":true,"rows":merge(parsed["rows"],[])}

# Personal memory text remains in the account receipt, not the unencrypted
# local lifetime archive. Current projections restore it while signed in.
static func archive_rows(rows: Array) -> Array:
	var result: Array=[]
	for row in rows:
		if row is Dictionary and str(row.get("id","")).begins_with("habit:"+GLIMPSE.ID+":"):
			var copy: Dictionary=row.duplicate(true)
			copy["kind"]=GLIMPSE.CATEGORY
			copy["name"]=GLIMPSE.NAME
			copy["detail"]="A quiet moment recorded"
			result.append(copy)
		elif row is Dictionary and str(row.get("id","")).begins_with("habit:"+DIAGNOSTIC.ID+":"):
			var copy: Dictionary=row.duplicate(true)
			copy["detail"]="Clinical review"
			result.append(copy)
		else: result.append(row)
	return result

static func save_archive(owner: String,rows: Array) -> bool:
	if owner.is_empty(): return false
	var raw: String=JSON.stringify({"schema":1,"rows":archive_rows(rows)})
	if raw.to_utf8_buffer().size()>ARCHIVE_MAX_BYTES: return false
	var path: String=archive_path(owner)
	var file:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null: return false
	file.store_string(raw)
	file.flush()
	var error: Error=file.get_error()
	file.close()
	if error!=OK: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
