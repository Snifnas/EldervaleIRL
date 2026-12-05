extends RefCounted
# Client transport boundary; not server-side anti-cheat. One route acceptance or
# one appended receipt per transition, and exactly the corresponding economy delta.
const P=preload("res://game_progress.gd")
const C=preload("res://game_catalog.gd")

static func transition(before: Dictionary,after: Dictionary) -> bool:
	var a: Variant=before.get(P.FIELD,{})
	var b: Variant=after.get(P.FIELD)
	if not a is Dictionary or not b is Dictionary: return false
	for id in a:
		if not b.has(id): return false
	var changed: Array=[]
	for id in b:
		if not a.has(id) or a[id]!=b[id]: changed.append(id)
	if changed.size()!=1 or not changed[0] is String: return false
	var id: String=changed[0]
	if not P.valid(after,id): return false
	var next: Dictionary=b[id]
	var reward: Dictionary={"xp":{},"gp":0,"qp":0}
	if not a.has(id):
		if not next["completed"].is_empty() or not next.get("checkpoints",[]).is_empty(): return false
	else:
		if not P.valid(before,id): return false
		var prev: Dictionary=a[id]
		for key in ["owner","version","accepted_at","archived"]:
			if prev[key]!=next[key]: return false
		var old: Array=prev["completed"]
		var receipts: Array=next["completed"]
		var prior_points: Array=prev.get("checkpoints",[])
		var points: Array=next.get("checkpoints",[])
		if prev.has("checkpoints") and not next.has("checkpoints"): return false
		if receipts.size()==old.size()+1:
			if prior_points!=points: return false
			for i in range(old.size()):
				if old[i]!=receipts[i]: return false
			reward=C.reward(id,int(prev["archived"])+old.size())
			if reward.is_empty(): return false
		elif receipts==old and points.size()==prior_points.size()+1:
			for i in range(prior_points.size()):
				if prior_points[i]!=points[i]: return false
			var current: Dictionary=P.projection(before,id).get("current",{})
			if current.is_empty() or points[-1]["step"]!=current["id"]: return false
		else: return false
	if float(after.get("coins",0))-float(before.get("coins",0))!=float(reward["gp"]): return false
	if float(after.get("qp",0))-float(before.get("qp",0))!=float(reward["qp"]): return false
	for skill in before["xp"]:
		if not after["xp"].has(skill): return false
		var expected: float=minf(200000000,float(before["xp"][skill])+float(reward["xp"].get(skill,0))) if reward["xp"].has(skill) else float(before["xp"][skill])
		if float(after["xp"][skill])!=expected: return false
	for skill in after["xp"]:
		if not before["xp"].has(skill): return false
	return true
