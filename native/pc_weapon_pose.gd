extends RefCounted
# Presentation families are separate from the authoritative combat stats.
const EXTRA=["greatsword","hammer","polearm","crossbow","unarmed","scythe"]
const FAMILIES=["sword","axe","dagger","bow","cast","greatsword","hammer","polearm","crossbow","unarmed","scythe"]
static func family(name: String,design: String,type: String) -> String:
	var n: String=name.to_lower()
	var d: String=design.to_lower()
	if name.is_empty(): return "unarmed"
	if d=="crossbow" or "crossbow" in n: return "crossbow"
	if d in ["greatsword","twohandedsword","two-handed sword"] or "greatsword" in n or "2h sword" in n: return "greatsword"
	if d in ["spear","halberd","pike"] or "spear" in n or "halberd" in n or "pike" in n: return "polearm"
	if d=="scythe" or "scythe" in n: return "scythe"
	if d in ["warhammer","hammer","mace","maul"] or "hammer" in n or "mace" in n or "maul" in n: return "hammer"
	return {"staff":"cast","bow":"bow","axe":"axe","dagger":"dagger","sword":"sword"}.get(type,"sword")

static func role(f: String,action: String) -> String:
	if f=="sword" and action=="heavy": return "heavy"
	return f if action=="attack" else f+("_heavy" if action=="heavy" else "_special")

static func resolve(name: String,design: String,type: String,action: String,clips: Dictionary) -> String:
	var f: String=family(name,design,type)
	var wanted: String=role(f,action)
	if clips.has(wanted): return wanted
	var base: String={"greatsword":"sword","polearm":"sword","hammer":"axe","scythe":"axe","crossbow":"bow","unarmed":"sword"}.get(f,f)
	var fallback: String=role(base,action)
	if clips.has(fallback): return fallback
	if clips.has(base): return base
	return role("sword",action) if clips.has(role("sword",action)) else "sword"

static func is_attack(value: String) -> bool:
	return value=="heavy" or value.split("_")[0] in FAMILIES

# Camera-relative ready position; existing arm skeleton and gear remain visible.
# Targets are reach-clamped by the existing two-bone IK solver.
static func ready_offset(f: String,side: String,guard: bool) -> Vector3:
	var x: float=0.25 if side=="r" else -0.25
	if guard: return Vector3(x*0.72,-0.28,-0.30)
	match f:
		"bow": return Vector3(x,-0.35,-0.36 if side=="l" else -0.24)
		"crossbow","polearm","greatsword","hammer","scythe": return Vector3(x*0.85,-0.37,-0.37)
		"cast": return Vector3(x,-0.34,-0.33)
		"unarmed","dagger": return Vector3(x,-0.32,-0.33)
	return Vector3(x,-0.42,-0.33)
