extends RefCounted
# EX9: ambient, repeatable opportunities; observations are permanent.
# Weather is presentation-controlled, so this is not a competitive reward gate.
const EXP=preload("res://exploration_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const ENCOUNTERS=[
	{"id":"dusk-traveller","site":"pilgrims-hearth","name":"The Traveller at Dusk","kind":"traveller","condition":"twilight","hint":"Return to the Pilgrim's Hearth around dawn or dusk.","detail":"A solitary traveller tends the forgotten resting place. They explain that some of the old shelters were maintained by people who never put their names in the register.","person":{"id":"frontier-dusk-traveller","name":"The Hearthkeeper","role":"retired traveller","body":"Frostpine study robe","color":"#6c6854"}},
	{"id":"mist-deer","site":"emberwood-inventory","name":"The Deer in the Mist","kind":"creature","creature":"amber-0","condition":"mist","hint":"Return to the Emberwood Inventory in fog or rain.","detail":"A quiet deer stands beside the old salvage ground. Its presence suggests the former settlement has become a refuge for wildlife; no pursuit or combat is necessary."},
	{"id":"reed-lights","site":"reedward-votive","name":"The Reed Lights","kind":"lights","condition":"dark","hint":"Return to the Reedward Votive after dark in clear or cloudy weather.","detail":"Three faint lights hang close to the wetland marker. They may be reflections, insects or an unfamiliar optical effect. The sighting does not establish a supernatural cause."}
]
static func definition(id: String) -> Dictionary:
	for row in ENCOUNTERS:
		if row["id"]==id: return row
	return {}
static func key(id: String) -> String:
	return "frontier:rare:"+id
static func recorded(s: Dictionary,id: String) -> bool:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return false
	var record: Variant=records.get(key(id))
	return not definition(id).is_empty() and record is Dictionary and record.get("kind")=="exploration"
static func eligible(c: Dictionary,s: Dictionary,row: Dictionary) -> bool:
	if row.is_empty(): return false
	var site: Dictionary=EXP.definition(row["site"])
	return EXP.available(c,s,site) and EXP.discovered(s,row["site"])
static func matches(row: Dictionary,time: String,weather: String,daylight: float) -> bool:
	if not is_finite(daylight) or daylight<0.0 or daylight>1.0: return false
	match str(row.get("condition","")):
		"twilight": return time in ["dawn","dusk"] or (time=="live" and daylight>=0.15 and daylight<=0.55)
		"mist": return weather in ["fog","rain"]
		"dark": return (time=="night" or (time=="live" and daylight<0.15)) and weather in ["clear","cloudy"]
	return false
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var id: String=str(cmd.get("id",""))
	var row: Dictionary=definition(id)
	if not eligible(c,s,row) or cmd.get("site")!=row.get("site"): return "rare_encounter_unavailable"
	if recorded(s,id): return "already_discovered"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(id)): return "rare_record_conflict"
	records[key(id)]={"kind":"exploration","name":row["name"],"detail":row["detail"],"t":stamp}
	return ""
# Pick a deterministic walkable offset from the old discovery, not its prop.
static func locate(world: Node3D,site: Dictionary) -> Vector2:
	var origin: Vector2=site["point"]
	for radius in [3.4,4.0,4.6]:
		for i in range(16):
			var angle: float=TAU*float(i)/16.0
			var p: Vector2=origin+Vector2(cos(angle),sin(angle))*float(radius)
			if world.call("gate",p)!=site["region"] or not world.call("physical_walkable",p) or world.call("bridge",p): continue
			if float(world.call("road_distance",p.x,p.y))<1.0: continue
			var clear: bool=true
			for j in range(8):
				var edge: Vector2=p+Vector2(cos(TAU*float(j)/8.0),sin(TAU*float(j)/8.0))*0.85
				if world.call("gate",edge)!=site["region"] or not world.call("physical_walkable",edge) or absf(float(world.call("walk_height",edge))-float(world.call("walk_height",p)))>0.25: clear=false;break
			if not clear: continue
			for other in world.get("exploration_sites"):
				if p.distance_to(other["point"])<2.8: clear=false;break
				for prop in other.get("dressing",[]):
					if p.distance_to(prop["point"])<float(prop["width"])*0.72+1.0: clear=false;break
				if not clear: break
			if not clear: continue
			for npc in world.get("data").get("people",[]):
				if p.distance_to(Vector2(float(npc["x"]),float(npc["z"])))<2.5: clear=false;break
			if clear: return p
	return Vector2.INF
