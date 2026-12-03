extends RefCounted
# WE4: scheduled presentation; permanent tradition once first introduced.
const CAL=preload("res://world_event_calendar.gd")
const RULES=preload("res://game_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const TITLE="The Lantern Gathering"
const TROPHY_ID="festival:lantern-programme"
const TROPHY_NAME="Lantern Gathering programme"
const MUSIC=["lanterns","home","victories"]
const STEPS=[
	["accept","fox-fig","Join the tradition","Bess explains that the lanterns honour the small things people have finished, repaired or learned since the last gathering."],
	["inspect","lantern","Read the old lantern","The inscription asks visitors to remember a small accomplishment without turning it into another obligation."],
	["listen","resonance","Hear Liora's story","Liora recalls how the gathering began with a single tune and a few travellers sharing a light."],
	["finish","fox-fig","Receive the keepsake","Bess gives you a printed programme to remember the gathering. It is a record of the tradition, not a reward for attending on a particular date."]
]
const HINTS=["Speak to Bess at the Fox and Fig.","Inspect the old lantern near Alderwick's curiosities.","Speak with Maestra Liora about the gathering.","Return to Bess for your keepsake.","Tradition completed. Your programme can be displayed at home."]
static func active(now: int) -> Dictionary:
	for row in CAL.calendar(now,["alderwick"]):
		if row["id"]=="lantern_gathering" and row["phase"]=="Active": return row
	return {}
static func key(i: int) -> String:
	return "frontier:festival:lantern:"+str(i)
static func stage(s: Dictionary) -> int:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return 0
	for i in range(STEPS.size()):
		var record: Variant=records.get(key(i))
		if not record is Dictionary or record.get("kind")!="festival": return i
	return STEPS.size()
static func available(c: Dictionary,s: Dictionary,now: int) -> bool:
	return RULES.region(c,s,"alderwick") and (stage(s)>0 or (now>=CAL.EPOCH+7*CAL.DAY and now<CAL.END))
static func earned(s: Dictionary) -> bool:
	return stage(s)==STEPS.size()
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String,now: int) -> String:
	if not available(c,s,now): return "festival_unavailable"
	var step: int=stage(s)
	if step>=STEPS.size(): return "festival_complete"
	var row: Array=STEPS[step]
	if cmd.get("action")!=row[0] or cmd.get("source")!=row[1]: return "festival_wrong_step"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(step)): return "festival_record_conflict"
	records[key(step)]={"kind":"festival","name":TITLE+" · "+row[2],"detail":row[3],"t":stamp}
	return ""
static func playlist(options: Array,recent: Array) -> Array:
	var pool: Array=options.filter(func(t: Dictionary):return t.get("id") in MUSIC)
	if pool.is_empty(): return options
	var unseen: Array=pool.filter(func(t: Dictionary):return t.get("id") not in recent)
	if not unseen.is_empty(): return unseen
	return pool
