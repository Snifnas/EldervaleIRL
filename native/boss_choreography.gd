extends RefCounted
# Presentation only: never changes radius, origin, phase, timer or damage.
# Each profile names real source clips; unavailable variants use the source attack.
const MARKED=["charge","bolt","poison","root","stars","tide","frost","core","illusion"]
const PROFILES={
	"alderwick":{"title":"Stone covenant","color":"#f2bd78","weight":0.68,"moves":{"core":["Roar","Headbutt"],"armor":["Roar","Headbutt"],"sweep":["Attack","Punch"]}},
	"barleyfield":{"title":"Harvest's reckoning","color":"#e6ac58","weight":0.62,"moves":{"sweep":["Attack"],"lunge":["Special","Attack"],"core":["Special"]}},
	"market":{"title":"Gilded hunger","color":"#e6bf78","weight":0.48,"moves":{"armor":["Bite"],"parry":["Bite"],"bolt":["Bite"]}},
	"briarwood":{"title":"Ancient roots","color":"#93cb83","weight":0.64,"moves":{"root":["Roar"],"sweep":["Attack"],"core":["Roar","Attack"]}},
	"eastmere":{"title":"Depths awakened","color":"#83cbd2","weight":0.56,"moves":{"dive":["Burrow","Dive"],"tide":["Emerge","Threat"],"sweep":["Bite","Strike"]}},
	"mossfen":{"title":"Spore bloom","color":"#aac875","weight":0.58,"moves":{"poison":["Weapon","Punch"],"root":["Duck","Weapon"],"summon":["Wave","Jump"]}},
	"frostpine":{"title":"Winter's oath","color":"#a8defa","weight":0.61,"moves":{"frost":["swordAttackJump"],"core":["Run_swordAttack"]}},
	"greywatch":{"title":"The iron oath","color":"#c4b8aa","weight":0.53,"moves":{"parry":["Idle_swordLeft","Idle_swordRight"],"sweep":["Run_swordAttack"],"armor":["swordAttackJump"]}},
	"brickwright":{"title":"Forged resolve","color":"#eba875","weight":0.65,"moves":{"repair":["Roar","Yes"],"pulse":["Headbutt","Roar"],"core":["Punch","Attack"]}},
	"amber":{"title":"Mirage of antlers","color":"#dfafdf","weight":0.55,"moves":{"illusion":["Attack_Kick"],"root":["Attack_Headbutt"]}},
	"tide":{"title":"Drowned covenant","color":"#7bbbdc","weight":0.57,"moves":{"tide":["Skeleton_Attack"],"bolt":["Skeleton_Attack"],"dive":["Skeleton_Spawn","Skeleton_Attack"]}},
	"verdant":{"title":"Living heart","color":"#9dd49b","weight":0.66,"moves":{"growth":["Wave","Jump"],"root":["Weapon"],"pulse":["Punch"]}},
	"crown":{"title":"Astral dominion","color":"#c6b7ff","weight":0.70,"moves":{"stars":["Headbutt"],"armor":["Yes","Headbutt"],"frost":["Punch"],"growth":["No","Headbutt"],"core":["Headbutt"],"tide":["Punch"]}}
}
const MOTIFS={"core":1,"stars":1,"bolt":1,"charge":2,"lunge":2,"sweep":2,"dive":2,"poison":3,"root":3,"frost":3,"tide":4,"illusion":4,"armor":5,"parry":5,"repair":5,"growth":5,"summon":5,"pulse":5}
static func profile(gate: String) -> Dictionary:
	return PROFILES.get(gate,{"title":"Guardian","color":"#e6ad78","weight":0.56,"moves":{}})
static func candidates(gate: String,kind: String,key: String="") -> Array:
	var moves: Dictionary=profile(gate)["moves"]
	return moves.get(key,moves.get(kind,[]))
static func marked(kind: String) -> bool:
	return kind in MARKED
static func center(intent: Dictionary,enemy: Vector2) -> Vector2:
	return Vector2(float(intent.get("x",enemy.x)),float(intent.get("z",enemy.y))) if marked(str(intent.get("kind",""))) else enemy
static func motif(kind: String) -> int:
	return int(MOTIFS.get(kind,0))
static func advice(kind: String) -> String:
	if kind in ["pulse","repair","growth","summon","armor","parry"]: return "Heavy strike"
	if marked(kind): return "Leave marked area"
	return "Move away or guard"
static func wind_phase(timer: float,wind: float,contact: float,phase: int) -> float:
	var p: float=clampf(1.0-maxf(timer,0.0)/maxf(wind,0.001),0.0,1.0)
	# Increasing urgency without moving the actual contact frame.
	var exponent: float=1.35+0.12*float(clampi(phase,1,3)-1)
	return clampf(contact,0.25,0.85)*pow(p,exponent)
static func recovery_phase(timer: float,contact: float) -> float:
	return lerpf(clampf(contact,0.25,0.85),1.0,clampf(1.0-timer,0.0,1.0))
