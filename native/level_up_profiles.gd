extends RefCounted
# LV5 authored visual signatures. Primary/accent, texture family, angular
# engraving count, burst spread, downward acceleration, ascent twist.
const SKILLS={
	"Attack":["#ffb45c","#ef7045","streak",18,180.0,-1.7,1.9],
	"Strength":["#ffd16a","#e68936","ember",16,150.0,-1.8,1.4],
	"Defence":["#a8c9ea","#7a95c8","crystal",12,110.0,-0.8,1.1],
	"Hitpoints":["#ffb3af","#ea647e","mote",20,165.0,-0.45,1.2],
	"Ranged":["#bfdc8a","#8baa51","streak",28,100.0,-1.4,2.4],
	"Prayer":["#fff4cf","#d9c9a5","star",12,135.0,0.12,0.9],
	"Magic":["#d4afff","#9171f3","star",24,180.0,-0.22,2.7],
	"Cooking":["#ffd8a1","#d98c60","mote",14,125.0,0.20,1.0],
	"Woodcutting":["#9ed0a1","#648e61","leaf",18,145.0,-0.9,1.6],
	"Fletching":["#bde6c5","#81c8a1","streak",30,85.0,-0.75,2.9],
	"Fishing":["#a3e6ee","#5cb9dd","droplet",20,170.0,-1.5,1.3],
	"Firemaking":["#ffab60","#ef5839","ember",22,180.0,0.25,2.2],
	"Crafting":["#f5c2a2","#cf91b7","crystal",32,165.0,-0.65,1.8],
	"Smithing":["#eab993","#b99280","streak",26,145.0,-2.0,1.5],
	"Mining":["#c2d4eb","#839bb6","crystal",16,150.0,-1.8,1.0],
	"Herblore":["#b6f0b2","#63c89e","leaf",24,130.0,-0.28,2.0],
	"Agility":["#a8e7f2","#7c9eee","streak",36,100.0,-0.45,3.0],
	"Thieving":["#cbb5de","#a07bc7","mote",10,145.0,-0.5,2.5],
	"Slayer":["#f4a1a1","#b75c6e","ember",20,175.0,-1.3,1.7],
	"Farming":["#d3e99b","#85c477","leaf",12,160.0,-0.8,1.3],
	"Runecraft":["#b2c8ff","#648fda","star",30,155.0,-0.12,2.4],
	"Hunter":["#e3cf9b","#b78c60","leaf",14,115.0,-0.85,1.8],
	"Construction":["#e6bb86","#c39b6c","crystal",8,125.0,-1.6,1.2],
	"Sailing":["#9ce5df","#4cb7c3","droplet",26,155.0,-1.0,2.1]
}
const TIERS=["normal","milestone","major","elite","mastery"]
const GOLD=Color("#ffc96b")
const FALLBACK=["#ffc96b","#ff9d3e","streak",24,180.0,-1.15,1.6]

static func skill(name: String) -> Dictionary:
	var p: Array=SKILLS.get(name,FALLBACK)
	return {"primary":Color(p[0]),"accent":Color(p[1]),"shape":p[2],"marks":int(p[3]),"spread":float(p[4]),"gravity":float(p[5]),"twist":float(p[6])}

static func tier_rank(tier: String) -> int:
	return maxi(0,TIERS.find(tier))

static func lead(events: Array[Dictionary]) -> Dictionary:
	var best: Dictionary={}
	for e in events:
		if best.is_empty() or tier_rank(str(e.get("tier","normal")))>tier_rank(str(best.get("tier","normal"))):
			best=e
	return best

static func tier(events: Array[Dictionary]) -> String:
	return TIERS[tier_rank(str(lead(events).get("tier","normal")))]

static func duration(tier_name: String) -> float:
	return 9.5 if tier_name=="mastery" else 7.0

static func heading(tier_name: String) -> String:
	match tier_name:
		"mastery": return "CAPE OF MASTERY"
		"elite": return "ELITE SKILL LEVEL"
		"major": return "MAJOR MILESTONE"
		"milestone": return "SKILL MILESTONE"
		_: return "SKILL LEVEL UP"
