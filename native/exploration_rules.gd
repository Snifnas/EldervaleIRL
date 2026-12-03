extends RefCounted
# EX1: deterministic, authored secret-site registry. No random loot or XP.
const RULES=preload("res://game_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const SITES=[
	{"id":"wayfarers-cache","name":"The Wayfarer's Cache","region":"alderwick","anchor":"moon-door","model":"Crate","width":0.55,"hint":"Beyond the door that leads nowhere, a traveller left something small away from the path.","detail":"An old travel box contains a weathered note. It describes a place of shelter that was never entered in the village's accounts. A three-notch mark has been pressed into its wax seal."},
	{"id":"willow-testament","name":"The Willow Testament","region":"alderwick","anchor":"garden","model":"Rock_Moss_4","width":0.75,"hint":"A quiet seat beneath the willow is not the only memorial in the vicinity. Look away from the road.","detail":"Under the moss of a low stone, a short inscription remembers ordinary people omitted from the official histories. Three names have been deliberately left blank."},
	{"id":"astronomers-deposit","name":"The Astronomer's Deposit","region":"alderwick","anchor":"clock","model":"Barrel","width":0.50,"hint":"Near the clock that cannot tell time, a small container preserves an astronomer’s record. Look beyond the usual walking route.","detail":"A sealed container protects a folded observation sheet. Three short strokes identify a repeated alignment. The ink is faded; the observer's name is missing."}
]
static func definition(id: String) -> Dictionary:
	for row in SITES:
		if row["id"]==id: return row
	return {}
static func key(id: String) -> String:
	return "frontier:exploration:"+id
static func discovered(s: Dictionary,id: String) -> bool:
	if definition(id).is_empty(): return false
	var records: Variant=s.get("milestones",{})
	if not records is Dictionary: return false
	var record: Variant=records.get(key(id))
	return record is Dictionary and record.get("kind")=="exploration"
static func available(c: Dictionary,s: Dictionary,row: Dictionary) -> bool:
	return not row.is_empty() and RULES.region(c,s,row["region"])
static func mutate(c: Dictionary,s: Dictionary,cmd: Dictionary,stamp: String) -> String:
	var id: String=str(cmd.get("id",""))
	var row: Dictionary=definition(id)
	if not available(c,s,row): return "exploration_unavailable"
	if discovered(s,id): return "already_discovered"
	var records: Dictionary=REWARD.obj(s,"milestones")
	if records.has(key(id)): return "exploration_record_conflict"
	records[key(id)]={"kind":"exploration","name":row["name"],"detail":row["detail"],"t":stamp}
	return ""
# The registry is resolved against authored collision and region data once per world.
# No random coordinates or user-specific layouts: the atlas and interaction use the
# exact same resolved rows. Fail closed if a source-world change invalidates a site.
static func layout(world: Node3D) -> Array:
	var result: Array=[]
	var data: Dictionary=world.get("data")
	for row in SITES:
		var anchor: Vector2=Vector2.INF
		for item in data.get("curiosities",[]):
			if item.get("id")==row["anchor"] and item.get("placed",false):
				anchor=Vector2(float(item["x"]),float(item["z"]))
				break
		if not anchor.is_finite(): continue
		var point: Vector2=_locate(world,data,row,anchor,result)
		if not point.is_finite(): continue
		var site: Dictionary=row.duplicate(true)
		site["point"]=point
		result.append(site)
	return result
static func _locate(world: Node3D,data: Dictionary,row: Dictionary,anchor: Vector2,prior: Array) -> Vector2:
	for radius in [4.5,6.0,7.5,9.0,10.5,12.0,14.0]:
		for i in range(24):
			var angle: float=TAU*float(i)/24.0
			var p: Vector2=anchor+Vector2(cos(angle),sin(angle))*float(radius)
			if world.call("gate",p)!=row["region"] or not world.call("walkable",p) or float(world.call("road_distance",p.x,p.y))<1.4: continue
			var clear: bool=true
			for j in range(8):
				var corner: Vector2=p+Vector2(cos(TAU*float(j)/8.0),sin(TAU*float(j)/8.0))*1.2
				if world.call("gate",corner)!=row["region"] or not world.call("walkable",corner): clear=false;break
			if not clear: continue
			for item in data.get("curiosities",[]):
				if p.distance_to(Vector2(float(item["x"]),float(item["z"])))<3.6: clear=false;break
			if not clear: continue
			for npc in data.get("people",[]):
				if p.distance_to(Vector2(float(npc["x"]),float(npc["z"])))<3.0: clear=false;break
			if not clear: continue
			for room in data.get("rooms",[]):
				var door:=Vector2(float(room["x"]),float(room["z"])+float(room["door"])*(float(room["d"])*0.5+0.6))
				if p.distance_to(door)<3.0: clear=false;break
			if not clear: continue
			for site in prior:
				if p.distance_to(site["point"])<5.0: clear=false;break
			if clear: return p
	return Vector2.INF
