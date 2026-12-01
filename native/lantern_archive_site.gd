extends RefCounted
# I11.3 native extension. Coordinates are in the exported world's scaled space.
# Rooms use full extents; source collision records use half-extents.
const ID="lantern-archive"
const TITLE="The Lantern Archive"
const CENTRE=Vector2(-10.5,-17.0)
const SIZE=Vector2(5.4,4.5)
const COLLISION_HALF=Vector2(2.85,2.40)
const DOOR=Vector2(-10.5,-14.15)
const KEEPER=Vector2(-11.8,-13.7)
const PATH_POINTS=[DOOR,Vector2(-10.5,-13.6),Vector2(-2.5,-13.6),Vector2(0,-13.6)]
const VOSS=preload("res://lantern_archivist.gd")

static func collider() -> Dictionary:
	return {"x":CENTRE.x,"z":CENTRE.y,"w":COLLISION_HALF.x,"d":COLLISION_HALF.y,"native_id":ID}

static func _overlap(row: Dictionary,half: Vector2,margin: float) -> bool:
	var p:=Vector2(float(row.get("x",INF)),float(row.get("z",INF)))
	var delta: Vector2=(p-CENTRE).abs()
	return delta.x<half.x+COLLISION_HALF.x+margin and delta.y<half.y+COLLISION_HALF.y+margin

static func _blocked_original(data: Dictionary,p: Vector2) -> bool:
	for o in data.get("colliders",[]):
		var d: Vector2=(p-Vector2(float(o["x"]),float(o["z"]))).abs()
		if o.has("r"):
			if d.length()<float(o["r"])+0.19: return true
		elif d.x<float(o["w"])+0.19 and d.y<float(o["d"])+0.19: return true
	return false

static func can_install(data: Dictionary) -> bool:
	for row in data.get("rooms",[]):
		if row.get("id")==ID: return false
		if _overlap(row,Vector2(float(row["w"]),float(row["d"]))*0.5,0.18): return false
	for row in data.get("mapObjects",[]):
		if _overlap(row,Vector2(float(row.get("w",0)),float(row.get("d",0)))*0.5,0.18): return false
	for row in data.get("colliders",[]):
		var half:=Vector2(float(row.get("r",row.get("w",0))),float(row.get("r",row.get("d",0))))
		if _overlap(row,half,0.18): return false
	for row in data.get("people",[]):
		if row.get("id")==ID or _overlap(row,Vector2.ONE*0.35,0.25): return false
	for p in [DOOR,KEEPER]:
		if _blocked_original(data,p): return false
	for i in range(PATH_POINTS.size()-1):
		var a: Vector2=PATH_POINTS[i]
		var b: Vector2=PATH_POINTS[i+1]
		var steps: int=maxi(1,ceili(a.distance_to(b)/0.2))
		for j in range(steps+1):
			if _blocked_original(data,a.lerp(b,float(j)/steps)): return false
	return true

static func link(a: Vector2,b: Vector2) -> Dictionary:
	return {"ax":a.x,"az":a.y,"bx":b.x,"bz":b.y,"width":0.44,"cobble":1,"minX":minf(a.x,b.x)-1.0,"maxX":maxf(a.x,b.x)+1.0,"minZ":minf(a.y,b.y)-1.0,"maxZ":maxf(a.y,b.y)+1.0}

static func room_record() -> Dictionary:
	return {"id":ID,"name":TITLE,"type":"cinema","gate":"alderwick","x":CENTRE.x,"z":CENTRE.y,"w":SIZE.x,"d":SIZE.y,"door":1,"native_archive":true,"plans":[floor_plan()]}

static func floor_plan() -> Dictionary:
	# Functional introductory foyer until the dedicated screening room pass.
	var items: Array=[
		{"kind":"shelf","asset":"Bookshelf","x":-3.1,"z":-2.65,"w":1.2,"d":0.55,"width":1.2,"angle":0.0},
		{"kind":"desk","asset":"Table_RoundLarge","x":3.0,"z":-2.35,"w":1.3,"d":1.3,"width":1.3,"angle":0.0},
		{"kind":"bench","asset":"Bench_1","x":-3.15,"z":1.5,"w":0.65,"d":1.5,"width":1.35,"angle":PI*0.5}
	]
	var blocks: Array=[]
	for item in items: blocks.append({"x":item["x"],"z":item["z"],"w":item["w"],"d":item["d"]})
	return {"f":0,"w":9.0,"d":7.8,"name":"Archive foyer","theme":TITLE,"material":"wood","blocks":blocks,"walls":[],"doors":[],"items":items,"rooms":[{"name":"Archive foyer","x":0,"z":0}],"spawn":{"x":0,"z":2.95},"npc":{"x":0,"z":-1.6},"spots":[{"x":0,"z":-2.8,"label":"Archive notice","action":"inspect","text":"The screening room and reel library are being prepared. Elias can explain the collection."}],"lights":[],"validation":{"unreachable":[]}}

static func install(data: Dictionary) -> bool:
	if not can_install(data): return false
	data["rooms"].append(room_record())
	data["colliders"].append(collider())
	data["mapObjects"].append({"x":CENTRE.x,"z":CENTRE.y,"w":SIZE.x,"d":SIZE.y,"c":"#89525a","native_id":ID})
	var person: Dictionary=VOSS.person()
	person["x"]=KEEPER.x
	person["z"]=KEEPER.y
	data["people"].append(person)
	for i in range(PATH_POINTS.size()-1): data["groundLinks"].append(link(PATH_POINTS[i],PATH_POINTS[i+1]))
	return true

static func exclude_nature(p: Vector2) -> bool:
	var d: Vector2=(p-CENTRE).abs()
	if d.x<COLLISION_HALF.x+0.65 and d.y<COLLISION_HALF.y+0.65: return true
	for i in range(PATH_POINTS.size()-1):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,PATH_POINTS[i],PATH_POINTS[i+1]))<0.58: return true
	return false
