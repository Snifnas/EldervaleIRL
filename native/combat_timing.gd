extends RefCounted
# Exact v61 source timing contract: release, contact, recovery; once each.
static func plan(type: String,action: String,cooldown: float) -> Dictionary:
	var base: Array={"bow":[0.50,0.24,1.04],"staff":[0.55,0.28,1.18],"axe":[0.53,0.0,1.38],"dagger":[0.24,0.0,0.62],"sword":[0.34,0.0,0.92],"unarmed":[0.26,0.0,0.82]}.get(type,[0.34,0.0,0.92])
	var factor: float=1.42 if action=="heavy" else 1.22 if action=="special" else 1.0
	return {"type":type,"action":action,"release":float(base[0])*factor,"contact":float(base[0])*factor+float(base[1]),"total":maxf(cooldown*factor,float(base[2])*factor),"elapsed":0.0}

static func advance(p: Dictionary,dt: float) -> Array:
	if p.is_empty() or p.get("cancelled",false) or p.get("done",false): return []
	p["elapsed"]+=maxf(0,dt)
	var events: Array=[]
	if not p.get("released",false) and p["elapsed"]>=p["release"]:
		p["released"]=true
		events.append("release")
	if not p.get("impacted",false) and p["elapsed"]>=p["contact"]:
		p["impacted"]=true
		events.append("impact")
	if p["elapsed"]>=p["total"]:
		p["done"]=true
		events.append("end")
	return events

# Presentation mapping: the authored contact/release pose is at 45% of
# the clip, regardless of weapon cooldown, heavy multiplier or travel time.
static func pose_phase(plan: Dictionary,elapsed: float) -> float:
	var release: float=maxf(0.001,float(plan.get("release",0.45)))
	var total: float=maxf(release+0.001,float(plan.get("total",1.0)))
	var t: float=clampf(elapsed,0.0,total)
	if t<=release: return 0.45*t/release
	return 0.45+0.55*(t-release)/(total-release)

# Exact clip choice per weapon/action, with legacy fallback handled by avatar.
static func attack_role(type: String,action: String) -> String:
	var family: String={"bow":"bow","staff":"cast","axe":"axe","dagger":"dagger","unarmed":"unarmed","greatsword":"greatsword","hammer":"hammer","polearm":"polearm","crossbow":"crossbow","scythe":"scythe"}.get(type,"sword")
	if action=="attack": return family
	if family=="sword" and action=="heavy": return "heavy"
	return family+("_heavy" if action=="heavy" else "_special")
