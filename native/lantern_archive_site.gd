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
	return {
		"f": 0,
		"w": 12,
		"d": 10,
		"name": "The Lantern Archive",
		"theme": "The Lantern Archive",
		"material": "wood",
		"blocks": [
			{
				"x": -2.15,
				"z": -4.55,
				"w": 5.5,
				"d": 0.38
			},
			{
				"x": -4.6,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -3.65,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -0.65,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": 0.3,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -4.6,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -3.65,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -0.65,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": 0.3,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -4.6,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -3.65,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -0.65,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": 0.3,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"x": -2.15,
				"z": 3.55,
				"w": 1.15,
				"d": 0.85
			},
			{
				"x": 5.28,
				"z": -2.8,
				"w": 0.82,
				"d": 2.7
			},
			{
				"x": 3.45,
				"z": -4.48,
				"w": 2.3,
				"d": 0.65
			},
			{
				"x": 4,
				"z": -1.8,
				"w": 1.25,
				"d": 0.68
			},
			{
				"x": 4.15,
				"z": 3.9,
				"w": 2.05,
				"d": 0.78
			},
			{
				"x": 5.05,
				"z": 1.65,
				"w": 0.93,
				"d": 0.95
			},
			{
				"x": 3.35,
				"z": 1.65,
				"w": 0.93,
				"d": 0.95
			},
			{
				"x": 5.52,
				"z": 3.55,
				"w": 0.24,
				"d": 2
			},
			{
				"x": 1.75,
				"z": -3.9,
				"w": 0.16,
				"d": 2.2
			},
			{
				"x": 1.75,
				"z": 0,
				"w": 0.16,
				"d": 2.5
			},
			{
				"x": 1.75,
				"z": 3.85,
				"w": 0.16,
				"d": 2.3
			},
			{
				"x": 2.7,
				"z": 0,
				"w": 1.9,
				"d": 0.16
			},
			{
				"x": 5.6,
				"z": 0,
				"w": 0.8,
				"d": 0.16
			}
		],
		"walls": [
			{
				"x": 1.75,
				"z": -3.9,
				"w": 0.16,
				"d": 2.2
			},
			{
				"x": 1.75,
				"z": 0,
				"w": 0.16,
				"d": 2.5
			},
			{
				"x": 1.75,
				"z": 3.85,
				"w": 0.16,
				"d": 2.3
			},
			{
				"x": 2.7,
				"z": 0,
				"w": 1.9,
				"d": 0.16
			},
			{
				"x": 5.6,
				"z": 0,
				"w": 0.8,
				"d": 0.16
			}
		],
		"doors": [],
		"items": [
			{
				"kind": "screen",
				"x": -2.15,
				"z": -4.55,
				"w": 5.5,
				"d": 0.38
			},
			{
				"kind": "seat",
				"x": -4.6,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -3.65,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -0.65,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": 0.3,
				"z": -1.9,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -4.6,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -3.65,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -0.65,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": 0.3,
				"z": -0.35,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -4.6,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -3.65,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": -0.65,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "seat",
				"x": 0.3,
				"z": 1.2,
				"w": 0.76,
				"d": 0.83
			},
			{
				"kind": "projector",
				"x": -2.15,
				"z": 3.55,
				"w": 1.15,
				"d": 0.85
			},
			{
				"kind": "reelcase",
				"x": 5.28,
				"z": -2.8,
				"w": 0.82,
				"d": 2.7
			},
			{
				"kind": "reelcase",
				"x": 3.45,
				"z": -4.48,
				"w": 2.3,
				"d": 0.65,
				"turn": true
			},
			{
				"kind": "catalogue",
				"x": 4,
				"z": -1.8,
				"w": 1.25,
				"d": 0.68
			},
			{
				"kind": "desk",
				"x": 4.15,
				"z": 3.9,
				"w": 2.05,
				"d": 0.78
			},
			{
				"kind": "armchair",
				"x": 5.05,
				"z": 1.65,
				"w": 0.93,
				"d": 0.95
			},
			{
				"kind": "armchair",
				"x": 3.35,
				"z": 1.65,
				"w": 0.93,
				"d": 0.95
			},
			{
				"kind": "board",
				"x": 5.52,
				"z": 3.55,
				"w": 0.24,
				"d": 2
			}
		],
		"rooms": [
			{
				"name": "Screening room",
				"x": -2.15,
				"z": 0
			},
			{
				"name": "Reel library",
				"x": 4,
				"z": -3.25
			},
			{
				"name": "Investigation study",
				"x": 4,
				"z": 2.85
			}
		],
		"spawn": {
			"x": -2.15,
			"z": 4.52
		},
		"npc": {
			"x": 0,
			"z": 3.8
		},
		"spots": [
			{
				"x": -2.15,
				"z": -3.25,
				"label": "Silver screen",
				"action": "inspect",
				"text": "A silent, original lantern-film leader. The archive never plays television episodes; watch those outside Eldervale."
			},
			{
				"x": -2.15,
				"z": 2.6,
				"label": "Projector · start / stop",
				"action": "archive_projector"
			},
			{
				"x": 4.25,
				"z": -2.85,
				"label": "Reel library",
				"action": "inspect",
				"text": "Numbered reels await their catalogue records. No future episode titles are displayed."
			},
			{
				"x": 4.2,
				"z": -0.85,
				"label": "Archive catalogue",
				"action": "inspect",
				"text": "Elias is indexing The Scarlet Archive. Viewing records will be available when quest progression is connected."
			},
			{
				"x": 4.15,
				"z": 2.8,
				"label": "Investigation desk",
				"action": "inspect",
				"text": "A quiet place for observations and theories. The personal theory journal will be added in a later pass."
			},
			{
				"x": 4.88,
				"z": 3.25,
				"label": "Evidence board",
				"action": "inspect",
				"text": "Blank cards and brass pins await your discoveries. Nothing is revealed ahead of your viewing progress."
			}
		],
		"lights": [],
		"validation": {
			"unreachable": []
		}
	}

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
