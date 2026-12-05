extends RefCounted
# Internal route definitions. UI consumes game_progress.projection, not raw future rows.
const RDR2="red-dead-redemption-2"
const SKILLS=["Ranged","Agility","Thieving"]
const ROUTES={
	RDR2:{"id":RDR2,"title":"Red Dead Redemption 2","quest":"The Last Frontier","version":1,"steps":[
		{"id":"ch1","label":"Chapter 1","xp":80,"gp":20},
		{"id":"ch2","label":"Chapter 2","xp":260,"gp":65},
		{"id":"ch3","label":"Chapter 3","xp":240,"gp":60},
		{"id":"ch4","label":"Chapter 4","xp":260,"gp":65},
		{"id":"ch5","label":"Chapter 5","xp":100,"gp":25},
		{"id":"ch6","label":"Chapter 6","xp":300,"gp":75},
		{"id":"ep1","label":"Epilogue I","xp":160,"gp":40},
		{"id":"ep2","label":"Epilogue II","xp":200,"gp":50}
	],"final":{"xp":200,"gp":100,"qp":2},"achievement":"Beyond the Frontier","title_reward":"Worldwalker","case_id":"rdr2-case"}
}

static func route(id: String) -> Dictionary:
	return ROUTES.get(id,{}).duplicate(true)

static func reward(id: String,index: int) -> Dictionary:
	var r: Dictionary=route(id)
	if r.is_empty() or index<0 or index>=r["steps"].size(): return {}
	var row: Dictionary=r["steps"][index]
	var xp: int=int(row["xp"])
	var gp: int=int(row["gp"])
	var qp: int=0
	if index==r["steps"].size()-1:
		xp+=int(r["final"]["xp"])
		gp+=int(r["final"]["gp"])
		qp=int(r["final"]["qp"])
	return {"xp":{"Ranged":int(xp/2.0),"Agility":int(xp/4.0),"Thieving":int(xp/4.0)},"gp":gp,"qp":qp}

static func quest_route(name: String) -> String:
	for id in ROUTES:
		if ROUTES[id]["quest"]==name: return id
	return ""

const COSMETICS=[
	{"id":"hat","step":"ch2","name":"Frontier Wanderer's Hat","slot":"head","rarity":"Rare","description":"Weathered felt, a curved brim and a stitched leather band."},
	{"id":"buckle","step":"ch4","name":"Wayfarer's Buckle","slot":"waist","rarity":"Epic","description":"A small engraved brass compass set into an aged leather belt."},
	{"id":"mantle","step":"ch6","name":"Mantle of the Frontier","slot":"cape","rarity":"Epic","description":"Dust-brown woven cloth with muted brass compass embroidery."}
]
