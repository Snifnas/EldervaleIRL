extends RefCounted
# Owner-assigned, untimed real-life ritual. Shared with the mobile companion.
const ID="sublime-glimpse"
const OWNER="nuninhooo"
const NAME="Glimpses of the Sublime"
const SKILL="Prayer"
const XP=5
const MAX_MEMORY=120
const CATEGORY="Moments of Wonder"
const MILESTONE_PREFIX="habit:sublime-glimpse:"
const MILESTONES=[[1,"The First Glimpse"],[7,"Eyes Unveiled"],[30,"Beyond the Ordinary"],[90,"The Art of Seeing"],[180,"A Life of Wonder"],[365,"Keeper of the Sublime"],[1000,"The Infinite Within"]]
const LANTERN_ID="wonder:lantern"
const LANTERN_NAME="Lantern of Wonder"
const MONTH_NAMES=["January","February","March","April","May","June","July","August","September","October","November","December"]
const DESCRIPTION="Give something ordinary your undivided attention for a few seconds. Notice its beauty or complexity without forcing a feeling."

static func augment(c: Dictionary) -> void:
	if not c.get("habits") is Array: return
	var source: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/habits-mc1.json"))
	if not source is Dictionary or source.get("version")!=1 or not source.get("habits") is Array:
		push_error("MC1 habit catalogue unavailable")
		return
	for definition in source["habits"]:
		if not definition is Dictionary: continue
		var found: bool=false
		for habit in c["habits"]:
			if habit.get("id")==definition.get("id"):
				habit.merge(definition,true)
				habit["description"]=habit.get("task","")
				found=true
				break
		if not found:
			var habit: Dictionary=definition.duplicate(true)
			habit["description"]=habit.get("task","")
			c["habits"].append(habit)

# Single-line plain text; reject rather than silently truncate user writing.
static func valid_memory(value: Variant) -> bool:
	if not value is String: return false
	var note: String=value
	if note.length()>MAX_MEMORY: return false
	for i in range(note.length()):
		var cp: int=note.unicode_at(i)
		if cp<32 or (cp>=127 and cp<=159) or cp in [8232,8233]: return false
	return true

# Calendar dates are civil dates, not a local-time timestamp calculation.
static func month_index(day: String) -> int:
	if day.length()!=10 or day.substr(4,1)!="-" or day.substr(7,1)!="-" or not day.left(4).is_valid_int() or not day.substr(5,2).is_valid_int() or not day.right(2).is_valid_int(): return -1
	var year: int=int(day.left(4))
	var month: int=int(day.substr(5,2))
	if year<1 or year>9999 or month<1 or month>12: return -1
	var index: int=year*12+month-1
	if int(day.right(2))<1 or int(day.right(2))>month_length(index): return -1
	return index

static func month_length(index: int) -> int:
	var year: int=floori(float(index)/12.0)
	var month: int=posmod(index,12)+1
	if month==2: return 29 if year%4==0 and (year%100!=0 or year%400==0) else 28
	return 30 if month in [4,6,9,11] else 31

static func month_prefix(index: int) -> String:
	return "%04d-%02d" % [floori(float(index)/12.0),posmod(index,12)+1]

static func month_title(index: int) -> String:
	return "%s %d" % [MONTH_NAMES[posmod(index,12)],floori(float(index)/12.0)]

static func weekday_offset(index: int) -> int:
	var first: int=int(Time.get_unix_time_from_datetime_string(month_prefix(index)+"-01T00:00:00"))
	var parts: Dictionary=Time.get_datetime_dict_from_unix_time(first)
	return posmod(int(parts["weekday"])+6,7)

static func earliest_month(days: Dictionary,current: int) -> int:
	var earliest: int=current
	for key in days:
		var index: int=month_index(receipt_day(str(key)))
		if index>=12 and index<earliest: earliest=index
	return earliest

static func receipts(s: Dictionary) -> Dictionary:
	if s.get("name")!=OWNER: return {}
	var habits: Variant=s.get("habitCompletions")
	if not habits is Dictionary: return {}
	var days: Variant=habits.get(ID)
	return days if days is Dictionary else {}

# Preserve the legacy first receipt key. Later receipts use a sortable ordinal.
static func receipt_day(key: String) -> String:
	var day: String=key.left(10)
	if month_index(day)<0: return ""
	if key==day: return day
	if key.length()!=20 or key.substr(10,1)!="#": return ""
	var suffix: String=key.substr(11)
	if not suffix.is_valid_int() or int(suffix)<2 or suffix!="%09d" % int(suffix): return ""
	return day

static func day_keys(days: Dictionary,day: String) -> Array:
	var keys: Array=[]
	for key in days:
		if key is String and receipt_day(key)==day: keys.append(key)
	keys.sort()
	return keys

static func next_key(days: Dictionary,day: String) -> String:
	var keys: Array=day_keys(days,day)
	if keys.is_empty(): return day
	var last: String=str(keys[-1])
	return day+"#%09d" % (2 if last==day else int(last.substr(11))+1)

static func recorded_dates(days: Dictionary) -> Array:
	var result: Array=[]
	for day in days:
		if not day is String or receipt_day(day).is_empty(): continue
		var rec: Variant=days[day]
		if not rec is Dictionary or rec.get("untimed")!=true or rec.get("minutes")!=0 or rec.get("xp")!=XP or rec.get("gp")!=0: continue
		result.append(day)
	result.sort()
	return result

static func count(s: Dictionary) -> int:
	return recorded_dates(receipts(s)).size()

static func milestone_id(threshold: int) -> String:
	return MILESTONE_PREFIX+str(threshold)

# Pure projection, including previously earned but not yet materialized awards.
# Dates are from real receipts, never the current clock.
static func earned_milestones(s: Dictionary) -> Array:
	var days: Dictionary=receipts(s)
	var dates: Array=recorded_dates(days)
	var result: Array=[]
	for tier in MILESTONES:
		var threshold: int=int(tier[0])
		if dates.size()<threshold: break
		var day: String=str(dates[threshold-1])
		var rec: Dictionary=days[day]
		var stamp: Variant=rec.get("t")
		if not stamp is String or str(stamp).length()<10 or month_index(str(stamp).left(10))<0: stamp=receipt_day(day)
		result.append({"id":milestone_id(threshold),"threshold":threshold,"kind":"habitMilestone","name":tier[1],"detail":NAME+" · "+str(threshold)+" lifetime moments","t":stamp,"day":receipt_day(day)})
	return result

# Called only from an accepted ritual claim; old achievements are recovered
# silently, without XP, gold, supplies, titles from other quests, or replays.
static func record_milestones(s: Dictionary,today: String) -> Array:
	var earned: Array=earned_milestones(s)
	if earned.is_empty(): return []
	var records: Dictionary=s.get("milestones",{}) if s.get("milestones") is Dictionary else {}
	var fresh: Array=[]
	for tier in earned:
		var id: String=tier["id"]
		if records.has(id): continue
		records[id]={"kind":tier["kind"],"name":tier["name"],"detail":tier["detail"],"t":tier["t"]}
		if tier["day"]==today: fresh.append(tier["name"])
	s["milestones"]=records
	return fresh

static func lantern_earned(s: Dictionary) -> bool:
	return count(s)>=7
