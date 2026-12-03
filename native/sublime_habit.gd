extends RefCounted
# Native-only, owner-assigned, untimed real-life ritual.
const ID="sublime-glimpse"
const OWNER="nuninhooo"
const NAME="Glimpses of the Sublime"
const SKILL="Prayer"
const XP=5
const MAX_MEMORY=120
const MONTH_NAMES=["January","February","March","April","May","June","July","August","September","October","November","December"]
const DESCRIPTION="Give something ordinary your undivided attention for a few seconds. Notice its beauty or complexity without forcing a feeling."

static func augment(c: Dictionary) -> void:
	if not c.get("habits") is Array: return
	for habit in c["habits"]:
		if habit.get("id")==ID: return
	c["habits"].append({"id":ID,"owner":OWNER,"name":NAME,"skill":SKILL,"minimum":0,"xp":XP,"gp":0,"untimed":true,"description":DESCRIPTION})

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
		var index: int=month_index(str(key))
		if index>=12 and index<earliest: earliest=index
	return earliest
