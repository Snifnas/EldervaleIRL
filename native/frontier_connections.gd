extends RefCounted
# WE6: read-only historical synthesis. Never awards or writes progression.
const EXP=preload("res://exploration_rules.gd")
const ROOMS=preload("res://hidden_interiors.gd")
const INCIDENTS=preload("res://regional_incidents.gd")
const LIGHTS=preload("res://distant_lights.gd")
const FESTIVAL=preload("res://lantern_festival.gd")
const RULES=preload("res://game_rules.gd")
const THREADS=[
	{"id":"shelter","title":"The unrecorded shelters","sites":["wayfarers-cache","seed-tally","merchant-counterseal","foresters-boundary","winter-cache","pilgrims-hearth","last-waystation"],"rooms":["frontier-refuge"],"reading":"Separate accounts suggest that shelter and supplies were sometimes kept outside official ledgers. They do not establish a single organisation."},
	{"id":"stewards","title":"The unnamed stewards","sites":["willow-testament","watchmans-omission","menhir-testimony","ferrymans-account","garden-of-keepers"],"rooms":["frontier-vault"],"reading":"Missing names recur in records of different duties. The omissions could have several causes; shared authorship is unproven."},
	{"id":"alignment","title":"The three-notch alignment","sites":["astronomers-deposit","builders-mark","crystal-witness","beacon-register","emberwood-inventory"],"rooms":["frontier-observatory"],"reading":"The records support repeated observations and alignment marks, not a confirmed explanation of the lights."},
	{"id":"boundaries","title":"The changing boundaries","sites":["foresters-boundary","reedward-votive","menhir-testimony","ashward-wall"],"rooms":[],"reading":"The surviving records distinguish stewardship from ownership. They do not reconstruct the original borders."}
]
static func project(c: Dictionary,s: Dictionary) -> Array:
	var result: Array=[]
	for thread in THREADS:
		var sources: Array=[]
		for id in thread["sites"]:
			var site: Dictionary=EXP.definition(id)
			if EXP.available(c,s,site) and EXP.discovered(s,id):
				sources.append(site["name"])
		for id in thread["rooms"]:
			var room: Dictionary=ROOMS.definition(id)
			if ROOMS.accessible(c,s,room) and ROOMS.recorded(s,id):
				sources.append(room["name"]+" · "+room["evidence"])
		# Only recorded testimony can enter the board, never an upcoming event.
		if RULES.region(c,s,"alderwick"):
			if thread["id"]=="alignment" and LIGHTS.stage(s)>=2:
				sources.append(LIGHTS.TITLE+" · instrument observations")
			if thread["id"]=="shelter" and FESTIVAL.stage(s)>=3:
				sources.append(FESTIVAL.TITLE+" · oral tradition")
		if sources.is_empty(): continue
		result.append({"id":thread["id"],"title":thread["title"],"sources":sources,"reading":thread["reading"] if sources.size()>=2 else "One source is not enough to establish a connection."})
	return result

static func referral(c: Dictionary,s: Dictionary,hub: String,now: int) -> String:
	if not RULES.region(c,s,"alderwick"): return ""
	if hub=="star-watch" or hub=="lens-court":
		if EXP.discovered(s,"astronomers-deposit") and LIGHTS.available(c,s,now) and LIGHTS.stage(s)==0:
			return "Your observation record may be worth comparing with Lyra's account. Ask her about the lights."
		if LIGHTS.stage(s)>=2 and not EXP.discovered(s,"astronomers-deposit"):
			return "The village clock is not the only surviving astronomical record. Explore beyond its usual walking route."
	if hub in ["fox-fig","original-6"]:
		if EXP.discovered(s,"wayfarers-cache") and FESTIVAL.available(c,s,now) and FESTIVAL.stage(s)==0:
			return "Bess keeps an oral tradition about travellers sharing a light. Ask her about the gathering."
		if INCIDENTS.stage(s,"borrowed_hour")==4 and not EXP.discovered(s,"astronomers-deposit"):
			return "The clock case is settled, but the ground beyond the clock may preserve a different historical record."
	return ""
