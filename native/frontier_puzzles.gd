extends RefCounted
# EX3: explicit, bounded puzzle solutions. Each input is symbolic, not a reward.
const REWARD=preload("res://progress_rewards.gd")
const PUZZLES={
	"frontier-refuge":{"name":"The Traveller's Sequence","mode":"sequence","labels":["Shelter","Water","Road"],"answer":[0,1,2],"clue":"A traveller's duties were carved into the refuge bench: first shelter the stranger, then give water, only then ask where the road leads.","hint":"Inspect the worn bench before setting the three seals.","success":"The refuge's three seals align. The register compartment releases.","point":[-2.0,2.0],"clue_point":[2.0,0.5]},
	"frontier-vault":{"name":"The Three Stewards","mode":"dials","labels":["Keeper of the gate","Keeper of the hearth","Keeper of the book"],"options":["Dawn","Noon","Dusk"],"answer":[2,0,1],"clue":"On the memorial shelf: the hearth was lit at dawn; the book was opened at noon; the gate was closed at dusk.","hint":"Read the memorial shelf to match each steward with a time.","success":"The three memorial dials settle into their original positions. The ledger is released.","point":[-2.0,1.0],"clue_point":[2.0,0.0]},
	"frontier-observatory":{"name":"The Repeated Alignment","mode":"dials","labels":["Inner ring","Middle ring","Outer ring"],"options":["North","East","South","West"],"answer":[1,3,0],"clue":"A surviving calibration note reads: inner ring faces sunrise; middle ring faces sunset; outer ring faces the fixed northern star.","hint":"Read the calibration note before aligning the rings.","success":"The instrument's rings align with the three notches. A concealed observation sheet is released.","point":[-1.6,1.1],"clue_point":[2.0,-0.5]}
}
static func definition(id: String) -> Dictionary:
	return PUZZLES.get(id,{})
static func key(id: String) -> String:
	return "frontier:puzzle:"+id
static func solved(s: Dictionary,id: String) -> bool:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return false
	var record: Variant=records.get(key(id))
	return not definition(id).is_empty() and record is Dictionary and record.get("kind")=="puzzle"
# Existing EX2 evidence is grandfathered: never take away an earned record.
static func released(s: Dictionary,id: String) -> bool:
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return false
	var evidence: Variant=records.get("frontier:interior:"+id)
	return solved(s,id) or (not definition(id).is_empty() and evidence is Dictionary and evidence.get("kind")=="exploration")
static func correct(id: String,attempt: Variant) -> bool:
	var row: Dictionary=definition(id)
	if row.is_empty() or not attempt is Array or attempt.size()!=3: return false
	for i in range(3):
		var value: Variant=attempt[i]
		if not (value is int or value is float) or not is_finite(float(value)) or float(value)!=float(row["answer"][i]): return false
	return true
static func record(s: Dictionary,id: String,attempt: Variant,stamp: String) -> String:
	var row: Dictionary=definition(id)
	if row.is_empty(): return "unknown_puzzle"
	if solved(s,id): return "puzzle_already_solved"
	if not correct(id,attempt): return "puzzle_incorrect"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(id)): return "puzzle_record_conflict"
	records[key(id)]={"kind":"puzzle","name":row["name"],"detail":row["success"],"t":stamp}
	return ""
static func spots(id: String) -> Array:
	var row: Dictionary=definition(id)
	if row.is_empty(): return []
	return [{"x":row["clue_point"][0],"z":row["clue_point"][1],"label":"Environmental inscription","action":"frontier_clue","text":row["clue"]},{"x":row["point"][0],"z":row["point"][1],"label":row["name"],"action":"frontier_puzzle"}]
