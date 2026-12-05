extends RefCounted
const C=preload("res://game_catalog.gd")
const P=preload("res://game_progress.gd")
const HAT="Frontier Wanderer's Hat"
const BUCKLE="Wayfarer's Buckle"
const MANTLE="Mantle of the Frontier"

static func entries(s: Dictionary,id: String) -> Array:
	if id!=C.RDR2 or not P.valid(s,id): return []
	var row: Dictionary=P.record(s,id)
	var result: Array=[]
	for def in C.COSMETICS:
		var entry: Dictionary=def.duplicate(true)
		entry["earned"]=P.earned_row(row,def["id"])
		entry["enabled"]=entry["earned"] and row.get("cosmetics",{}).get(def["id"],false)
		result.append(entry)
	return result

static func visual(s: Dictionary,gear: Dictionary) -> Dictionary:
	var result: Dictionary=gear.duplicate(true)
	for def in entries(s,C.RDR2):
		if not def["enabled"]: continue
		match def["id"]:
			"hat": result["head"]=HAT
			"buckle": result["_frontier_buckle"]=true
			"mantle": result["cape"]=MANTLE
	return result

static func costume() -> Dictionary:
	return {HAT:{"slot":"head","design":"frontier_hat","color":"#65503a"},MANTLE:{"slot":"cape","design":"cape","color":"#705c43"}}
