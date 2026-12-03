extends RefCounted
# EX2: independent, discovery-gated interiors. A plan is authored per room.
const EXP=preload("res://exploration_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const PUZZLES=preload("res://frontier_puzzles.gd")
const ROOMS=[
	{"id":"frontier-refuge","site":"wayfarers-cache","name":"The Unrecorded Refuge","type":"cave","w":10.0,"d":12.0,"detail":"A surviving refuge register lists travellers who were sheltered here without payment. A later hand removed three names from the register.","evidence":"Refuge register","props":[["Rock_Moss_4",-3.7,-3.9,1.9,0.2],["Rock_Moss_4",3.7,-3.6,1.7,1.1],["Bed_Single",-3.5,1.1,1.25,1.57],["Crate",3.4,1.5,0.8,0.4],["Table_RoundLarge",0,-3.6,1.6,0.0],["Bench_1",3.6,-0.5,1.5,1.57]],"spot":[0,-2.1]},
	{"id":"frontier-vault","site":"willow-testament","name":"The Nameless Vault","type":"vault","w":12.0,"d":10.0,"detail":"A preserved memorial ledger records the missing names as stewards rather than nobles. The entries use the same three-notch sign, but no explanation survives.","evidence":"Memorial ledger","props":[["Bookshelf",-4.65,-2.8,1.8,1.57],["Bookshelf",4.65,-2.8,1.8,-1.57],["Shelf_Large",-4.65,1.4,1.7,1.57],["Crate",4.3,1.7,1.0,0.0],["Table_RoundLarge",0,-2.8,1.8,0.0],["Bench_1",3.4,3.0,1.5,0.0]],"spot":[0,-1.3]},
	{"id":"frontier-observatory","site":"astronomers-deposit","name":"The Buried Observatory","type":"vault","w":10.0,"d":10.0,"detail":"A surviving observation sheet records the repeated three-point alignment. The text describes a deliberate experiment, but its final page was removed. It does not establish what produced the lights.","evidence":"Observation sheet","props":[["Shelf_Large",-3.8,-2.8,1.6,1.57],["Barrel",3.5,2.4,0.85,0.0],["Table_RoundLarge",0,-2.9,1.8,0.0],["Rock_Moss_4",3.8,-3.5,1.55,0.4],["Chair_1",-2.7,-0.4,0.8,0.4],["Crate",-3.6,2.4,0.9,0.2]],"spot":[0,-1.4]}
]
static func definition(id: String) -> Dictionary:
	for row in ROOMS:
		if row["id"]==id: return row
	return {}
static func for_site(site: String) -> Dictionary:
	for row in ROOMS:
		if row["site"]==site: return row
	return {}
static func accessible(c: Dictionary,s: Dictionary,row: Dictionary) -> bool:
	return not row.is_empty() and EXP.available(c,s,EXP.definition(row["site"])) and EXP.discovered(s,row["site"])
static func key(id: String) -> String:
	return "frontier:interior:"+id
static func recorded(s: Dictionary,id: String) -> bool:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return false
	var record: Variant=records.get(key(id))
	return not definition(id).is_empty() and record is Dictionary and record.get("kind")=="exploration"
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var id: String=str(cmd.get("id",""))
	var row: Dictionary=definition(id)
	if not accessible(c,s,row): return "hidden_room_locked"
	if cmd.get("evidence")!=row["evidence"]: return "hidden_evidence_unknown"
	if recorded(s,id): return "already_discovered"
	if not PUZZLES.released(s,id): return "hidden_mechanism_locked"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(id)): return "hidden_record_conflict"
	records[key(id)]={"kind":"exploration","name":row["name"]+" · "+row["evidence"],"detail":row["detail"],"t":stamp}
	return ""
static func room_record(row: Dictionary) -> Dictionary:
	var blocks: Array=[]
	var props: Array=[]
	for item in row["props"]:
		var size: float=float(item[3])
		# Conservative square clearances; the actual artist props fit within these.
		blocks.append({"x":item[1],"z":item[2],"w":size+0.12,"d":size+0.12})
		props.append({"kind":item[0],"x":item[1],"z":item[2],"w":size,"d":size,"turn":false,"angle":item[4]})
	var spot: Array=row["spot"]
	var plan: Dictionary={"f":0,"w":row["w"],"d":row["d"],"name":row["name"],"theme":row["name"],"material":"stone","blocks":blocks,"walls":[],"doors":[],"items":props,"rooms":[{"name":row["name"],"x":0,"z":0}],"spawn":{"x":0,"z":float(row["d"])*0.5-0.8},"npc":{"x":0,"z":0},"lights":[],"spots":[{"x":spot[0],"z":spot[1],"label":row["evidence"],"action":"frontier_evidence","text":row["detail"]}]}
	plan["spots"].append_array(PUZZLES.spots(row["id"]))
	plan["spots"].append_array(passage_spots(row["id"]))
	var mechanism: Dictionary=PUZZLES.definition(row["id"])
	if not mechanism.is_empty():
		var p: Array=mechanism["point"]
		blocks.append({"x":float(p[0])-0.75,"z":p[1],"w":0.70,"d":0.70})
	return {"id":row["id"],"name":row["name"],"type":row["type"],"gate":"alderwick","frontier_hidden":true,"w":row["w"],"d":row["d"],"plans":[plan]}

# EX8: routes are derived from confirmed evidence at BOTH ends. No new save keys.
const PASSAGES=[
	{"id":"stewards-passage","name":"The Stewards' Passage","a":"frontier-refuge","b":"frontier-vault","a_point":[0,2.4],"b_point":[-2.0,2.8],"length":10.0},
	{"id":"survey-passage","name":"The Survey Passage","a":"frontier-vault","b":"frontier-observatory","a_point":[2.0,2.8],"b_point":[0,2.2],"length":12.0}
]
static func passage(id: String) -> Dictionary:
	for link in PASSAGES:
		if link["id"]==id: return link
	return {}
static func other_end(link: Dictionary,from: String) -> String:
	if from==link.get("a"): return str(link["b"])
	if from==link.get("b"): return str(link["a"])
	return ""
static func passage_open(c: Dictionary,s: Dictionary,link: Dictionary) -> bool:
	if link.is_empty(): return false
	for id in [link["a"],link["b"]]:
		if not accessible(c,s,definition(id)) or not recorded(s,id): return false
	return true
static func passage_spots(id: String) -> Array:
	var result: Array=[]
	for link in PASSAGES:
		var point: Array=[]
		if id==link["a"]: point=link["a_point"]
		elif id==link["b"]: point=link["b_point"]
		if point.is_empty(): continue
		result.append({"x":point[0],"z":point[1],"label":"Sealed passage","action":"frontier_passage","passage":link["id"]})
	return result
static func corridor(link: Dictionary,from: String) -> Dictionary:
	var to: String=other_end(link,from)
	if to.is_empty(): return {}
	var length: float=float(link["length"])
	var end: float=length*0.5-1.0
	var plan: Dictionary={"f":0,"w":3.4,"d":length,"name":link["name"],"theme":link["name"],"material":"stone","blocks":[],"walls":[],"doors":[],"items":[],"rooms":[{"name":link["name"],"x":0,"z":0}],"spawn":{"x":0,"z":end-1.3},"npc":{"x":0,"z":0},"lights":[],"spots":[{"x":0,"z":end,"label":"Return to previous chamber","action":"frontier_passage_exit","target":from},{"x":0,"z":-end,"label":"Continue to next chamber","action":"frontier_passage_exit","target":to}]}
	return {"id":link["id"],"name":link["name"],"type":"vault","gate":"alderwick","frontier_hidden":true,"frontier_passage":true,"from":from,"to":to,"w":3.4,"d":length,"plans":[plan]}
static func passage_valid(c: Dictionary,s: Dictionary,source: Dictionary) -> bool:
	if not source.get("frontier_passage",false): return false
	var link: Dictionary=passage(str(source.get("id","")))
	var from: String=str(source.get("from",""))
	return passage_open(c,s,link) and not from.is_empty() and other_end(link,from)==source.get("to")
