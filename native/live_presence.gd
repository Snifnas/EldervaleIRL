extends RefCounted
# Exact browser season-15 public appearance payload, never a save payload.
const LAYOUT=29
const EXPANDED_LAYOUT=30
const LAYER_PREFIX="ae4:"
var layer_validator: Callable
const SECTORS=preload("res://world_sectors.gd")
const SKINS=preload("res://skin_rules.gd")
var skin_catalogue: Dictionary={}
const MAX_PEERS=96
const STALE_MS=15000
var peers: Dictionary={}
var roster: Dictionary={}
var local_id: String=""
var local_name: String=""
var catalog: Dictionary={}
var rooms: Dictionary={}

static func valid_name(name: Variant) -> bool:
	if not name is String or name.length()<3 or name.length()>24: return false
	for i in range(name.length()):
		var code: int=name.unicode_at(i)
		if not (code>=97 and code<=122 or code>=48 and code<=57 or code==95): return false
	return true

static func valid_id(id: Variant) -> bool:
	if not id is String or id.is_empty() or id.length()>64: return false
	for i in range(id.length()):
		var code: int=id.unicode_at(i)
		if not (code>=97 and code<=122 or code>=65 and code<=90 or code>=48 and code<=57 or code in [45,46,95]): return false
	return true

static func finite(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func configure(c: Dictionary,world: Dictionary,id: String,name: String) -> void:
	catalog=c
	local_id=id
	local_name=name
	rooms.clear()
	for room in world.get("rooms",[]):
		var key: String=str(room.get("id",""))
		if key.is_empty() or room.get("type")=="player-home": continue
		rooms[key]=room
	clear()

func clear() -> void:
	peers.clear()
	roster.clear()

func appearance(value: Variant) -> Dictionary:
	var result: Dictionary={}
	if not value is Dictionary: return result
	# Browser only sends original equipped item strings; strip local dye
	# wrapper for interoperable appearance (browser item lookup is exact).
	for slot in ["head","body","legs","feet","hands","weapon","shield","cape","neck","ring","ammo","tool"]:
		var item: Variant=value.get(slot)
		if not item is String or item.length()>150: continue
		if item.begins_with("~65:"):
			var parts: PackedStringArray=item.split(":",true,2)
			if parts.size()!=3: continue
			item=parts[2]
		if item.length()>=100: continue
		var definition: Dictionary=catalog.get("items",{}).get(item,{})
		if not definition.is_empty() and definition.get("slot")==slot: result[slot]=item
	return result

func configure_layers(validator: Callable) -> void:
	layer_validator=validator
	# Layout policy changes are session-local and old displayed points must
	# not survive a validator change.
	peers.clear()

static func is_expanded_room(room: Variant) -> bool:
	return room is String and room in ["ae4:annex","ae4:rookgate_walk","ae4:creek_walk"]

func valid_expanded_room(room: Variant,p: Vector2) -> bool:
	return is_expanded_room(room) and p.is_finite() and layer_validator.is_valid() and bool(layer_validator.call(str(room).trim_prefix(LAYER_PREFIX),p))

func valid_room(room: Variant,p: Vector2) -> bool:
	if room==null: return SECTORS.legacy_presence_contains(p)
	if not room is String or room.length()>80 or room=="private-home": return false
	var parts: PackedStringArray=room.split("#")
	if parts.size()!=2 or not rooms.has(parts[0]) or not parts[1].is_valid_int(): return false
	var floor_id: int=int(parts[1])
	var plans: Array=rooms[parts[0]].get("plans",[])
	if floor_id<0 or floor_id>=plans.size(): return false
	var plan: Dictionary=plans[floor_id]
	return absf(p.x)<=float(plan.get("w",0.0))*0.5+0.6 and absf(p.y)<=float(plan.get("d",0.0))*0.5+0.6

# Optional catalogue is set only by the explicit skin-mode controller.
func configure_skins(c: Dictionary) -> void:
	skin_catalogue=c.duplicate(true)
	peers.clear()

func outgoing(point: Vector2,heading: float,walking: bool,running: bool,equip: Dictionary,room: Variant,skin_id: Variant=null) -> Dictionary:
	if not valid_name(local_name) or not valid_id(local_id) or not point.is_finite() or not is_finite(heading): return {}
	var expanded: bool=is_expanded_room(room)
	if not (valid_expanded_room(room,point) if expanded else valid_room(room,point)): return {}
	var result: Dictionary={"id":local_id,"name":local_name,"layout":EXPANDED_LAYOUT if expanded else LAYOUT,"x":point.x,"z":point.y,"h":wrapf(heading,-PI,PI),"walk":walking,"run":running and walking,"equip":appearance(equip),"room":room}
	if SKINS.is_approved(skin_catalogue,skin_id): result["skinId"]=skin_id
	return result

func accept(payload: Variant,now: int) -> bool:
	if not payload is Dictionary: return false
	var id: Variant=payload.get("id")
	var name: Variant=payload.get("name")
	if not valid_id(id) or id==local_id or not valid_name(name) or name==local_name or (payload.get("layout")!=LAYOUT and payload.get("layout")!=EXPANDED_LAYOUT): return false
	# Roster consistency is not identity proof; the browser protocol trusts
	# client-advertised public usernames.
	if roster.get(id)!=name: return false
	if not finite(payload.get("x")) or not finite(payload.get("z")) or not finite(payload.get("h")): return false
	var p:=Vector2(float(payload["x"]),float(payload["z"]))
	var room: Variant=payload.get("room")
	if payload.get("layout")==EXPANDED_LAYOUT:
		if not valid_expanded_room(room,p): return false
	elif is_expanded_room(room) or not valid_room(room,p): return false
	if not peers.has(id) and peers.size()>=MAX_PEERS: return false
	var old: Dictionary=peers.get(id,{})
	var angle: float=wrapf(float(payload["h"]),-PI,PI)
	var jump: bool=old.is_empty() or old.get("room")!=room or old.get("point",p).distance_to(p)>8.0
	var reported_speed: float=0.0
	if not jump:
		var interval: float=maxf(0.10,float(now-int(old["seen"]))/1000.0)
		reported_speed=clampf(old["point"].distance_to(p)/interval,0.0,6.0)
		reported_speed=lerpf(float(old.get("speed",reported_speed)),reported_speed,0.65)
	var walk: bool=payload.get("walk",false) is bool and payload.get("walk",false)==true
	peers[id]={"id":id,"name":name,"room":room,"point":p,"heading":angle,"walk":walk,"run":walk and payload.get("run",false) is bool and payload.get("run",false)==true,"equip":appearance(payload.get("equip")),"speed":reported_speed if walk else 0.0,"display":p if jump else old["display"],"angle":angle if jump else old["angle"],"seen":now}
	if SKINS.is_approved(skin_catalogue,payload.get("skinId")): peers[id]["skinId"]=payload["skinId"]
	return true

func presence_state(raw: Variant) -> void:
	roster.clear()
	_add_roster(raw)

func presence_diff(raw: Variant) -> void:
	if not raw is Dictionary: return
	var leaves: Variant=raw.get("leaves",{})
	if leaves is Dictionary:
		for key in leaves:
			if not leaves[key] is Dictionary: continue
			var metas: Variant=leaves[key].get("metas",[])
			if not metas is Array: continue
			for meta in metas:
				if meta is Dictionary and valid_id(meta.get("id")):
					var id: String=meta["id"]
					roster.erase(id)
					peers.erase(id)
	_add_roster(raw.get("joins",{}))

func _add_roster(raw: Variant) -> void:
	if not raw is Dictionary: return
	for key in raw:
		if not raw[key] is Dictionary: continue
		var metas: Variant=raw[key].get("metas",[])
		if not metas is Array: continue
		for meta in metas:
			if roster.size()>=MAX_PEERS: return
			if meta is Dictionary and valid_id(meta.get("id")) and valid_name(meta.get("name")) and meta["id"]!=local_id and meta["name"]!=local_name:
				roster[meta["id"]]=meta["name"]

func leave(payload: Variant) -> void:
	if payload is Dictionary and valid_id(payload.get("id")): peers.erase(payload["id"])

func advance(dt: float,now: int) -> Array:
	var result: Array=[]
	var weight: float=1.0-exp(-maxf(0.0,minf(dt,0.25))*12.0)
	for id in peers.keys():
		var p: Dictionary=peers[id]
		var age: int=now-int(p["seen"])
		if age>STALE_MS or (roster.get(id)!=p["name"] and age>1500):
			peers.erase(id)
			continue
		var next: Vector2=p["display"].lerp(p["point"],weight)
		if is_expanded_room(p["room"]):
			if not valid_expanded_room(p["room"],p["point"]):
				peers.erase(id)
				continue
			# Reject interpolation across a creek bank, building, or deck edge.
			var old: Vector2=p["display"]
			var count: int=clampi(ceili(old.distance_to(next)/0.28),1,32)
			var safe: bool=true
			for i in range(1,count+1):
				if not valid_expanded_room(p["room"],old.lerp(next,float(i)/count)):
					safe=false
					break
			if not safe: next=p["point"]
		p["display"]=next
		p["angle"]=lerp_angle(p["angle"],p["heading"],weight)
		result.append(p)
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["seen"])>int(b["seen"]))
	var names: Dictionary={}
	var unique: Array=[]
	for p in result:
		if names.has(p["name"]): continue
		names[p["name"]]=true
		unique.append(p)
	return unique

func online_names() -> Array:
	var names: Dictionary={}
	for name in roster.values(): names[name]=true
	var result: Array=names.keys()
	result.sort()
	return result
