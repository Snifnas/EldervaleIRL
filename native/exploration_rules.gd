extends RefCounted
# EX1: deterministic, authored secret-site registry. No random loot or XP.
const RULES=preload("res://game_rules.gd")
const REWARD=preload("res://progress_rewards.gd")
const ENVIRONMENT=preload("res://frontier_environment.gd")
const SITES=[
	{"id":"wayfarers-cache","name":"The Wayfarer's Cache","region":"alderwick","anchor":"moon-door","model":"Crate","width":0.55,"hint":"Beyond the door that leads nowhere, a traveller left something small away from the path.","detail":"An old travel box contains a weathered note. It describes a place of shelter that was never entered in the village's accounts. A three-notch mark has been pressed into its wax seal."},
	{"id":"willow-testament","name":"The Willow Testament","region":"alderwick","anchor":"garden","model":"Rock_Moss_4","width":0.75,"hint":"A quiet seat beneath the willow is not the only memorial in the vicinity. Look away from the road.","detail":"Under the moss of a low stone, a short inscription remembers ordinary people omitted from the official histories. Three names have been deliberately left blank."},
	{"id":"astronomers-deposit","name":"The Astronomer's Deposit","region":"alderwick","anchor":"clock","model":"Barrel","width":0.50,"hint":"Near the clock that cannot tell time, a small container preserves an astronomer’s record. Look beyond the usual walking route.","detail":"A sealed container protects a folded observation sheet. Three short strokes identify a repeated alignment. The ink is faded; the observer's name is missing."},
	{"id":"seed-tally","name":"The Uncounted Harvest","region":"barleyfield","landmark":"Barleyfield","model":"Bag","width":0.42,"hint":"Look beyond the glasshouse fields for a small seed bag left apart from the harvest.","detail":"A seed tally records a reserve set aside for households that could not pay. Three entries have no recipient names. The village's official yield therefore omits part of the harvest."},
	{"id":"merchant-counterseal","name":"The Missing Counterseal","region":"market","landmark":"Copperleaf Market","model":"Crate","width":0.4,"hint":"Search the quiet edges of the market, away from the busiest stalls.","detail":"A trade counterseal bears a scratched-out tariff and a notation for goods delivered without a buyer. The record suggests a parallel system of exchange, but does not identify its organisers."},
	{"id":"foresters-boundary","name":"The Forester's Boundary","region":"briarwood","landmark":"Briarwood","model":"Rock_Moss_4","width":0.65,"hint":"Beyond the western woodland path, look for a low boundary stone.","detail":"A boundary inscription distinguishes timber reserved for communal shelter from timber sold to merchants. The old division does not agree with the present forest boundary."},
	{"id":"ferrymans-account","name":"The Ferryman's Account","region":"eastmere","landmark":"Eastmere","model":"Barrel","width":0.47,"hint":"Look around the quieter ground beyond the Eastmere chart house.","detail":"A waterproof container holds an account of crossings made after the last scheduled ferry. Three crossings have no passenger names; no conclusion about their purpose is yet justified."},
	{"id":"reedward-votive","name":"The Reedward Votive","region":"mossfen","landmark":"Mossfen","model":"Rock_Moss_4","width":0.58,"hint":"Explore the land away from Mossfen's main route for a weathered marker.","detail":"A votive inscription records water levels and a warning to leave the reed beds undisturbed. Its dates suggest the old wetland boundary was deliberately maintained."},
	{"id":"winter-cache","name":"The Winter Cache","region":"frostpine","landmark":"Frostpine Reach","model":"Crate","width":0.5,"hint":"Look away from the northern highland road, near the old reach.","detail":"A winter supply box contains an inventory of blankets and lamp fuel. The same three-notch accounting mark appears beside the last allocation."},
	{"id":"watchmans-omission","name":"The Watchman's Omission","region":"greywatch","landmark":"Greywatch Keep","model":"Bag","width":0.42,"hint":"Search the open ground around the keep, away from its entrance.","detail":"A watch report records an order to leave the gate open for a single unnamed arrival. The next report contradicts it. Neither witness establishes which order was obeyed."},
	{"id":"builders-mark","name":"The Builder's Mark","region":"brickwright","landmark":"Brickwright Workshop","model":"Rock_Moss_4","width":0.3,"hint":"Look along the workshop's outer edge, for a small discarded masonry sample.","detail":"A masonry sample preserves three trial marks rather than a finished signature. A workshop note describes the marks as tests of alignment, complicating their presumed symbolic meaning.","fixed":[-23,16.05],"clearance":0.35,"near_margin":2.5,"road_margin":-100},
	{"id":"emberwood-inventory","name":"The Emberwood Inventory","region":"amber","landmark":"Emberwood Ruins","model":"Crate","width":0.55,"hint":"Search the outskirts of Emberwood Ruins, not the ruin's centre.","detail":"A weathered inventory lists tools salvaged after an earlier settlement was abandoned. One entry describes a portable instrument case sent east; the destination has been erased."},
	{"id":"crystal-witness","name":"The Crystal Witness","region":"crown","landmark":"Crownspire Crystal Circle","model":"Rock_Moss_4","width":0.7,"hint":"Look beyond the crystal circle for a low stone, separate from the monument.","detail":"A dated observation compares reflected light with distant signals. Its author explicitly records uncertainty about the source, contradicting later confident accounts."},
	{"id":"beacon-register","name":"The Beacon Register","region":"tide","landmark":"Stormglass Beacon","model":"Barrel","width":0.46,"hint":"Explore the ground beyond the beacon, where a supply container might have survived.","detail":"A beacon register records three intervals of darkness during otherwise clear weather. The keeper notes that the light could have been obscured rather than extinguished."},
	{"id":"menhir-testimony","name":"The Menhir Testimony","region":"verdant","landmark":"The Emerald Menhirs","model":"Rock_Moss_4","width":0.65,"hint":"Look around the outer grounds of the Emerald Menhirs for a lesser stone.","detail":"A small inscription remembers the people who maintained the monuments rather than their builders. Three responsibilities match the Alderwick memorial, but the names remain unknown."},
	{"id":"pilgrims-hearth","name":"The Pilgrim's Hearth","fallback":[-40.4,-17.2],"region":"alderwick","landmark":"The Wishing Basin","model":"Crate","width":0.65,"clearance":3,"near_margin":5,"road_margin":2.8,"forgotten":true,"hint":"Beyond the old wishing basin, seek traces of a hearth away from the maintained roads.","detail":"A surviving hearth and a small supply station preserve evidence of an informal place of rest. A tally inside the crate distinguishes firewood from gifts left anonymously."},
	{"id":"ashward-wall","name":"The Ashward Wall","region":"amber","landmark":"Amberfall Terraces","model":"Crate","width":0.6,"clearance":3,"near_margin":5,"road_margin":2.8,"forgotten":true,"hint":"Beyond Amberfall's terraces, search the unmaintained ground for an isolated stretch of masonry.","detail":"A broken frontier wall stands apart from the later terraces. An inventory records tools moved out before the road was abandoned; there is no record of an attack."},
	{"id":"last-waystation","name":"The Last Waystation","region":"tide","landmark":"The Tideward Arch","model":"Crate","width":0.6,"clearance":3,"near_margin":5,"road_margin":2.8,"forgotten":true,"hint":"Explore the quiet ground beyond the Tideward Arch for a former travellers' stop.","detail":"A surviving stone gateway and provisioning remnants mark a route no longer maintained. The old inventory suggests shelter remained available after the official road closed."},
	{"id":"garden-of-keepers","name":"The Garden of the Keepers","region":"verdant","landmark":"Verdant Lotus Court","model":"Crate","width":0.6,"clearance":3,"near_margin":5,"road_margin":2.8,"forgotten":true,"hint":"Search beyond the Lotus Court for the remains of a smaller resting place.","detail":"An isolated wall and worn seating mark a place used by the monument keepers. A supply record remembers their work, but offers no names or titles."}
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
static func region_name(c: Dictionary,id: String) -> String:
	for region in c.get("regions",[]):
		if region["id"]==id: return str(region["name"])
	return id.capitalize()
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
		if row.has("fixed"):
			anchor=Vector2(float(row["fixed"][0]),float(row["fixed"][1]))
		elif row.has("landmark"):
			for landmark in data.get("landmarks",[]):
				if landmark[0]==row["landmark"]:
					anchor=Vector2(float(landmark[1]),float(landmark[2]))
					break
		else:
			for item in data.get("curiosities",[]):
				if item.get("id")==row.get("anchor") and item.get("placed",false):
					anchor=Vector2(float(item["x"]),float(item["z"]))
					break
		if not anchor.is_finite(): continue
		var point: Vector2=_locate(world,data,row,anchor,result)
		if not point.is_finite() and row.has("fallback"):
			var fallback:=Vector2(row.fallback[0],row.fallback[1])
			point=_locate(world,data,row,fallback,result,true)
		if not point.is_finite(): continue
		var site: Dictionary=row.duplicate(true)
		site["point"]=point
		site["dressing"]=ENVIRONMENT.dressing(world,site)
		result.append(site)
	return result
static func _locate(world: Node3D,data: Dictionary,row: Dictionary,anchor: Vector2,prior: Array,exact: bool=false) -> Vector2:
	var radii: Array=[0.0] if row.has("fixed") else [4.5,6.0,7.5,9.0,10.5,12.0,14.0,16.0,18.0,20.0]
	if row.get("forgotten",false): radii=[6.0,8.0,10.0,12.0,14.0,16.0,18.0,20.0,23.0,26.0,30.0,34.0]
	if exact: radii=[0.0]
	var clearance: float=float(row.get("clearance",1.2))
	var margin: float=float(row.get("near_margin",3.0))
	for radius in radii:
		for i in range(1 if radius==0.0 else 24):
			var angle: float=TAU*float(i)/24.0
			var p: Vector2=anchor+Vector2(cos(angle),sin(angle))*float(radius)
			if world.call("gate",p)!=row["region"] or not world.call("physical_walkable",p) or float(world.call("road_distance",p.x,p.y))<float(row.get("road_margin",1.4)): continue
			var clear: bool=true
			for j in range(8):
				var corner: Vector2=p+Vector2(cos(TAU*float(j)/8.0),sin(TAU*float(j)/8.0))*clearance
				if world.call("gate",corner)!=row["region"] or not world.call("physical_walkable",corner): clear=false;break
			if not clear: continue
			for item in data.get("curiosities",[]):
				if p.distance_to(Vector2(float(item["x"]),float(item["z"])))<3.6: clear=false;break
			if not clear: continue
			for npc in data.get("people",[]):
				if p.distance_to(Vector2(float(npc["x"]),float(npc["z"])))<margin: clear=false;break
			if not clear: continue
			for room in data.get("rooms",[]):
				var door:=Vector2(float(room["x"]),float(room["z"])+float(room["door"])*(float(room["d"])*0.5+0.6))
				if p.distance_to(door)<margin: clear=false;break
			if not clear: continue
			for site in prior:
				if p.distance_to(site["point"])<(7.0 if row.get("forgotten",false) else 5.0): clear=false;break
			if clear and row.get("forgotten",false):
				var candidate: Dictionary=row.duplicate()
				candidate["point"]=p
				var decorations: Array=ENVIRONMENT.dressing(world,candidate)
				if decorations.size()!=ENVIRONMENT.definition(row["id"]).get("props",[]).size(): continue
				if not ENVIRONMENT.approachable(world,candidate,decorations): continue
			if clear: return p
	return Vector2.INF
