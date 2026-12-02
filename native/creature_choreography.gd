extends RefCounted
# Exact authored clip names from the checked-in combat source manifest.
# Unknown mechanics deliberately resolve to the original source attack.
const MOVES={
	"wolf":{"lunge":["Gallop_Jump"],"pack":["Attack"],"bite":["Attack"]},
	"fox":{"lunge":["Gallop_Jump"],"bite":["Attack"]},
	"deer":{"sweep":["Attack_Kick"],"lunge":["Attack_Headbutt"]},
	"spider":{"venom":["WebSpit"],"lunge":["Strike"],"bite":["Bite"]},
	"wasp":{"dive":["Dive"],"lunge":["Dive"],"poison":["Sting"]},
	"centipede":{"dive":["Burrow"],"root":["Emerge"],"lunge":["Bite"]},
	"wizard":{"bolt":["Spell1"],"poison":["Spell2"],"sweep":["Staff_Attack"]},
	"ranger":{"bolt":["Bow_Shoot"],"lunge":["Punch"],"sweep":["Bow_Shoot"]},
	"warrior":{"sweep":["Sword_Attack2"],"lunge":["Sword_Attack"],"parry":["Idle_Weapon"]},
	"knight":{"sweep":["Run_swordAttack"],"lunge":["swordAttackJump"],"parry":["Idle_swordLeft"]},
	"ghost":{"bolt":["Headbutt"],"root":["Punch"],"lunge":["Headbutt"]},
	"golem":{"core":["Headbutt"],"sweep":["Punch"],"armor":["Yes"]},
	"golem2":{"core":["Headbutt"],"sweep":["Punch"],"armor":["Yes"],"bolt":["Headbutt"]},
	"dragon":{"sweep":["Dragon_Attack2"],"lunge":["2H_Melee_Attack_Chop"]},
	"field-scarecrow":{"lunge":["Special"],"core":["Special"],"sweep":["Attack"]},
	"field-stone-golem":{"core":["Roar"],"armor":["Roar"],"sweep":["Attack"]},
	"field-bog-monster":{"poison":["Roar"],"root":["Roar"],"lunge":["Attack"]},
	"field-gargoyle":{"dive":["Attack"],"armor":["Roar"],"sweep":["Attack"]},
	"field-antler-wraith":{"illusion":["Roar"],"lunge":["Attack"],"root":["Roar"]},
	"field-deep-lurker":{"dive":["Attack"],"tide":["Roar"],"sweep":["Attack"]},
	"field-horned-demon":{"sweep":["Attack"],"core":["Roar"],"lunge":["Attack"]},
	"field-lava-brute":{"core":["Roar"],"sweep":["Attack"],"lunge":["Attack"]},
	"field-forest-treant":{"root":["roar"],"growth":["roar"],"sweep":["attack"]},
	"plant":{"growth":["Wave"],"root":["Weapon"],"pulse":["Punch"]},
	"mushroom":{"poison":["Bite_Front"],"root":["Jump"]},
	"fish":{"tide":["Weapon"],"sweep":["Punch"]},
	"field-crab":{"sweep":["Snap"],"armor":["Snap"]},
	"field-wild-boar":{"lunge":["Tusk strike"],"sweep":["Tusk strike"]},
	"field-mimic":{"sweep":["Bite"],"lunge":["Bite"]}
}
static func contact(asset: String,key: String) -> float:
	if asset=="ranger" and key=="bolt": return 0.54
	if asset in ["wolf","fox","spider","wasp","field-wild-boar"]: return 0.46
	if asset in ["golem","golem2","field-stone-golem","field-lava-brute"]: return 0.62
	return 0.52
static func wind_cursor(timer: float,wind: float,marker: float) -> float:
	return clampf(1.0-maxf(timer,0.0)/maxf(wind,0.001),0.0,1.0)*marker
static func recovery_cursor(timer: float,duration: float,marker: float) -> float:
	return lerpf(marker,1.0,clampf(1.0-timer/maxf(duration,0.001),0.0,1.0))
static func death_time(length: float,boss: bool) -> float:
	return clampf(length,0.65,1.8 if boss else 1.25)
static func surface(shape: String) -> String:
	if shape in ["golem","gargoyle","elemental"]: return "stone"
	if shape in ["knight","automaton","mimic","crab"]: return "metal"
	if shape in ["wolf","fox","boar","rat","stag","dragon","spider"]: return "beast"
	return "sword"
static func impact_color(material: String,blocked: bool=false) -> Color:
	if blocked: return Color("#bde5ff")
	match material:
		"stone": return Color("#c4b8a1")
		"metal": return Color("#ffe4ac")
		"beast": return Color("#d8ad92")
		_: return Color("#ffe4ac")
