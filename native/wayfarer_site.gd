extends RefCounted
# Compact native-only plot, checked against exported colliders and adjacent rooms.
const ID="wayfarer-archive"
const TITLE="The Wayfarer's Archive"
const CENTRE=Vector2(-8.0,1.8)
const SIZE=Vector2(4.8,3.2)
const HALF=Vector2(2.55,1.75)
const DOOR=Vector2(-8.0,4.0)
const KEEPER=Vector2(-9.4,4.3)
const ROAD=Vector2(-3.0,4.0)
const SILAS=preload("res://wayfarer_chronicler.gd")
const ARCHIVE=preload("res://lantern_archive_site.gd")

static func overlap(row: Dictionary,half: Vector2,margin: float) -> bool:
	var d: Vector2=(Vector2(float(row.get("x",INF)),float(row.get("z",INF)))-CENTRE).abs()
	return d.x<HALF.x+half.x+margin and d.y<HALF.y+half.y+margin

static func blocked(data: Dictionary,p: Vector2) -> bool:
	for o in data.get("colliders",[]):
		var d: Vector2=(p-Vector2(float(o["x"]),float(o["z"]))).abs()
		if o.has("r"):
			if d.length()<float(o["r"])+0.19: return true
		elif d.x<float(o["w"])+0.19 and d.y<float(o["d"])+0.19: return true
	return false

static func can_install(data: Dictionary) -> bool:
	for row in data.get("rooms",[])+data.get("mapObjects",[]):
		if row.get("id")==ID or overlap(row,Vector2(float(row.get("w",0)),float(row.get("d",0)))*0.5,0.18): return false
	for row in data.get("colliders",[]):
		if overlap(row,Vector2(float(row.get("r",row.get("w",0))),float(row.get("r",row.get("d",0)))),0.18): return false
	for row in data.get("people",[]):
		if row.get("id")==ID or overlap(row,Vector2.ONE*0.35,0.25): return false
	if blocked(data,KEEPER): return false
	for i in range(26):
		if blocked(data,DOOR.lerp(ROAD,float(i)/25.0)): return false
	return true

static func item(kind: String,x: float,z: float,w: float,angle: float=0.0) -> Dictionary:
	return {"kind":kind,"x":x,"z":z,"w":w,"d":w,"angle":angle}

static func floor_plan() -> Dictionary:
	var items: Array=[
		item("Fireplace",-3.55,-2.8,1.65),
		item("Shelf_Large",3.55,-2.75,1.7),
		item("Table_RoundLarge",0,-1.10,1.45),
		item("Chair_1",-1.45,-1.10,0.62,PI*0.5),
		item("Chair_1",1.45,-1.10,0.62,-PI*0.5),
		item("Bench_1",-3.65,0.2,1.35,PI*0.5),
		item("Crate",3.65,1.9,0.8,0.1),
		item("Barrel",3.65,0.65,0.7),
		{"kind":"collection","x":0.0,"z":-3.40,"w":2.4,"d":0.55}
	]
	var blocks: Array=[]
	for row in items: blocks.append({"x":row["x"],"z":row["z"],"w":row["w"],"d":row["d"]})
	return {"f":0,"w":10.0,"d":8.0,"name":TITLE,"theme":TITLE,"material":"wood","blocks":blocks,"walls":[],"doors":[],"items":items,
		"rooms":[{"name":"Travel hall","x":-2.0,"z":1.8},{"name":"Chronicle collection","x":2.2,"z":-2.0}],
		"spawn":{"x":0.0,"z":3.35},"npc":{"x":-1.6,"z":1.3},
		"spots":[{"x":0.0,"z":-2.55,"label":"Chronicle shelf","action":"inspect","text":"Each confirmed chapter adds a bound travel journal. Future stories remain unrecorded until they are experienced."},{"x":0.0,"z":0.15,"label":"Travel table","action":"inspect","text":"Silas preserves the journeys of travellers who have explored distant worlds."},{"x":2.7,"z":0.65,"label":"Travel supplies","action":"inspect","text":"Weathered crates and supplies from journeys long since completed."}],
		"lights":[],"validation":{"unreachable":[]}}

static func room_record() -> Dictionary:
	return {"id":ID,"name":TITLE,"type":"library","gate":"alderwick","x":CENTRE.x,"z":CENTRE.y,"w":SIZE.x,"d":SIZE.y,"door":1,"native_wayfarer":true,"plans":[floor_plan()]}

static func install(data: Dictionary) -> bool:
	if not can_install(data): return false
	data["rooms"].append(room_record())
	data["colliders"].append({"x":CENTRE.x,"z":CENTRE.y,"w":HALF.x,"d":HALF.y,"native_id":ID})
	data["mapObjects"].append({"x":CENTRE.x,"z":CENTRE.y,"w":SIZE.x,"d":SIZE.y,"c":"#79573d","native_id":ID})
	data["people"].append(SILAS.person(KEEPER))
	data["groundLinks"].append(ARCHIVE.link(DOOR,ROAD))
	return true

static func exclude_nature(p: Vector2) -> bool:
	var d: Vector2=(p-CENTRE).abs()
	return (d.x<HALF.x+0.65 and d.y<HALF.y+0.65) or p.distance_to(Geometry2D.get_closest_point_to_segment(p,DOOR,ROAD))<0.6
