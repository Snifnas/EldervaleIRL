extends RefCounted
# WE3: one-time narrative cases; calendar introduces cases, never expires them.
const CAL=preload("res://world_event_calendar.gd")
const RULES=preload("res://game_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const CASES=[
	{"id":"borrowed_hour","name":"The Borrowed Hour","hub":"clockwork","witness":"Tavi","region":"alderwick","intro":"A courier missed a delivery after trusting the village clock. Tavi suspects somebody moved its hands deliberately.","sites":["clock","mason-mark"],"hints":["Examine the Unfinished Clock.","Compare its maker's mark with the Mason's Signature."],"evidence":["The hands are fixed; the dial is a commemorative piece, not a working clock. A scratched double chisel mark identifies its maker.","The same double mark is carved in a tile commemorating unfinished work. The courier mistook a memorial for a public timepiece."],"ending":"Tavi confirms the clock was never intended to tell time. The courier receives an apology and a proper route schedule. A mistaken assumption, not sabotage."},
	{"id":"missing_letter","name":"The Letter Without an Address","hub":"deadletters","witness":"Nim","region":"alderwick","intro":"Nim has received a letter with no address, just a drawing of a chest and a bird. Its sender seems to have disappeared.","sites":["postal-bird","archive-chest"],"hints":["Inspect the Pigeon Post.","Look for the chest of catalogued ordinary objects."],"evidence":["The bird emblem matches the drawing. A docket records a delivery to the local chronicler, not an unknown destination.","A museum inventory lists the letter as a donated keepsake. The sender was retiring and asked that it be preserved, not delivered."],"ending":"Nim closes the missing delivery report. The letter was a keepsake intended for the archive; no traveller was missing."},
	{"id":"false_north","name":"The Compass That Lied","hub":"map-folly","witness":"Pell","region":"alderwick","intro":"Two visitors returned from the same road with completely different directions. Pell wants to know whether the signs are being tampered with.","sites":["weather-vane","glass-orbit"],"hints":["Study the Indecisive Weathercock.","Compare its directions with the Pocket Planetarium."],"evidence":["The vane has decorative pointers facing several directions; its mechanism has no reliable north indicator.","The planetarium has a fixed orientation and an explanatory plate. Its reference direction confirms the vane was misread, not turned."],"ending":"Pell adds a warning to his maps: ornamental direction markers are not navigational instruments. The road is safe; the reports were sincere but mistaken."}
]
static func definition(id: String) -> Dictionary:
	for d in CASES:
		if d["id"]==id: return d
	return {}
static func introduced(d: Dictionary,now: int) -> bool:
	for i in range(CASES.size()):
		if CASES[i]["id"]==d.get("id"): return now>=CAL.EPOCH+(3+7*i)*CAL.DAY and now<CAL.END
	return false
static func key(id: String,step: int) -> String:
	return "frontier:incident:"+id+":"+str(step)
static func stage(s: Dictionary,id: String) -> int:
	if definition(id).is_empty(): return 0
	var milestones: Variant=s.get("milestones",{})
	if not milestones is Dictionary: return 0
	for i in range(4):
		var rec: Variant=milestones.get(key(id,i))
		if not rec is Dictionary or rec.get("kind")!="incident": return i
	return 4
static func available(c: Dictionary,s: Dictionary,d: Dictionary,now: int) -> bool:
	return not d.is_empty() and RULES.region(c,s,d["region"]) and (stage(s,d["id"])>0 or introduced(d,now))
static func for_witness(c: Dictionary,s: Dictionary,hub: String,now: int) -> Array:
	var result: Array=[]
	for d in CASES:
		if d["hub"]==hub and available(c,s,d,now): result.append(d)
	return result
# A local rumour points toward an available case without disclosing evidence.
static func rumor(c: Dictionary,s: Dictionary,now: int) -> String:
	for d in CASES:
		var step: int=stage(s,d["id"])
		if available(c,s,d,now) and step<4:
			return str(d["witness"])+" has been asking about "+str(d["name"]).to_lower()+". You might hear more from them."
	return ""

static func at_site(c: Dictionary,s: Dictionary,site: String,now: int) -> Array:
	var out: Array=[]
	for d in CASES:
		var step: int=stage(s,d["id"])
		if available(c,s,d,now) and step in [1,2] and d["sites"][step-1]==site: out.append(d)
	return out
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String,now: int) -> String:
	var id: String=str(cmd.get("id",""))
	var d: Dictionary=definition(id)
	if not available(c,s,d,now): return "incident_unavailable"
	var step: int=stage(s,id)
	if step>=4: return "incident_resolved"
	var action: String=str(cmd.get("action",""))
	var detail: String=""
	if step==0 and action=="accept" and cmd.get("source")==d["hub"]:
		detail=d["intro"]
	elif step in [1,2] and action=="inspect" and cmd.get("source")==d["sites"][step-1]:
		var exists: bool=false
		for site in c.get("curiosities",[]):
			if site.get("id")==cmd.get("source"): exists=true;break
		if not exists: return "incident_site_unavailable"
		detail=d["evidence"][step-1]
	elif step==3 and action=="resolve" and cmd.get("source")==d["hub"]:
		detail=d["ending"]
	else: return "incident_wrong_step"
	# Narrative milestones only: no skill XP, coins, quest points or relic attunement.
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(id,step)): return "incident_record_conflict"
	var label: String="Opened" if step==0 else "Resolved" if step==3 else "Evidence "+str(step)
	records[key(id,step)]={"kind":"incident","name":d["name"]+" · "+label,"detail":detail,"t":stamp}
	return ""
