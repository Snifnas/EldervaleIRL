extends RefCounted
# WE5: temporary visual occurrence, permanent independent narrative.
const CAL=preload("res://world_event_calendar.gd")
const RULES=preload("res://game_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const TITLE="The Light Without a Flame"
const SITE="glass-orbit"
const STEPS=[
	["accept","star-watch","Hear Lyra's account","Lyra reports three pale lights near the old astronomical instrument. They were too low to be stars, and no smoke or footprints were found."],
	["inspect","glass-orbit","Examine the instrument","Three shallow notches in the copper ring align with the reported lights. There is no soot on the glass. The alignment is evidence, not proof of a cause."],
	["consult","lens-court","Consult Sable","Sable describes a similar pattern in an old lantern keeper's account. Reflected light could explain the appearance, but the account predates this instrument."],
	["inspect","mosaic","Examine the old mosaic","A pale tile carries the same three-notch pattern. It is older than the instrument and lies beneath a later restoration. A connection is plausible; its purpose remains unknown."],
	["resolve","star-watch","Record the unresolved phenomenon","Lyra preserves the observations and the competing explanations. Neither an ordinary reflection nor an unknown mechanism is established. The three-notch sign may matter again elsewhere in the realm."]
]
const HINTS=["Ask Lyra, the keeper of the night sky, about the lights.","Inspect the Pocket Planetarium.","Speak with Sable, the light archivist.","Inspect the Mosaic of Seasons.","Return to Lyra with your observations.","Account preserved. The origin of the lights remains uncertain."]
static func active(now: int) -> Dictionary:
	for row in CAL.calendar(now,["alderwick"]):
		if row["id"]=="distant_lights" and row["phase"]=="Active": return row
	return {}
static func key(i: int) -> String:
	return "frontier:phenomenon:distant_lights:"+str(i)
static func stage(s: Dictionary) -> int:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return 0
	for i in range(STEPS.size()):
		var rec: Variant=records.get(key(i))
		if not rec is Dictionary or rec.get("kind")!="phenomenon": return i
	return STEPS.size()
static func available(c: Dictionary,s: Dictionary,now: int) -> bool:
	return RULES.region(c,s,"alderwick") and (stage(s)>0 or (now>=CAL.EPOCH+12*CAL.DAY and now<CAL.END))
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String,now: int) -> String:
	if not available(c,s,now): return "phenomenon_unavailable"
	var step: int=stage(s)
	if step>=STEPS.size(): return "phenomenon_recorded"
	var row: Array=STEPS[step]
	if cmd.get("action")!=row[0] or cmd.get("source")!=row[1]: return "phenomenon_wrong_step"
	if row[0]=="inspect":
		var found: bool=false
		for site in c.get("curiosities",[]):
			if site.get("id")==row[1]: found=true;break
		if not found: return "phenomenon_site_unavailable"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(step)): return "phenomenon_record_conflict"
	records[key(step)]={"kind":"phenomenon","name":TITLE+" · "+row[2],"detail":row[3],"t":stamp}
	return ""
